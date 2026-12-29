class_name VeerjaalController
extends CharacterBody3D
## Player controller for VEERJAAL (Phase 2).
## Implements responsive movement, sprint, coyote time (0.10s), jump buffer (0.15s),
## camera-relative facing, animation state machine updates, and health/respawn.

signal respawn_triggered(spawn_position: Vector3)

@export var walk_speed: float = 5.5
@export var sprint_speed: float = 9.8
@export var acceleration: float = 28.0
@export var air_acceleration: float = 12.0
@export var jump_velocity: float = 8.8
@export var gravity: float = 24.0
@export var turn_speed: float = 14.0
@export var coyote_time: float = 0.10
@export var jump_buffer_time: float = 0.15
@export var fall_respawn_y: float = -25.0

@export var camera_path: NodePath

@onready var _visual_root: Node3D = %BodyRoot
@onready var _animator: VeerjaalRigAnimator = %VeerjaalRigAnimator
@onready var health: HealthComponent = %HealthComponent

var _camera: ThirdPersonCamera = null
var _spawn_position: Vector3 = Vector3.ZERO
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _was_on_floor: bool = true
var _touch_move_vector: Vector2 = Vector2.ZERO
var _touch_sprint: bool = false


func _ready() -> void:
	_spawn_position = global_position
	if not camera_path.is_empty():
		_camera = get_node_or_null(camera_path) as ThirdPersonCamera
	if health != null:
		health.died.connect(_on_died)


func set_camera_rig(cam: ThirdPersonCamera) -> void:
	_camera = cam


func set_spawn_point(pos: Vector3) -> void:
	_spawn_position = pos


func set_touch_move_vector(vec: Vector2) -> void:
	_touch_move_vector = vec.limit_length(1.0)


func set_touch_sprint(active: bool) -> void:
	_touch_sprint = active


func trigger_jump_input() -> void:
	_jump_buffer_timer = jump_buffer_time


func _physics_process(delta: float) -> void:
	if global_position.y < fall_respawn_y:
		respawn()
		return

	var on_floor := is_on_floor()
	if on_floor:
		_coyote_timer = coyote_time
		if not _was_on_floor and _animator != null:
			_animator.trigger_land()
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)
		velocity.y -= gravity * delta

	if Input.is_action_just_pressed(&"jump"):
		_jump_buffer_timer = jump_buffer_time
	else:
		_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)

	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0:
		velocity.y = jump_velocity
		_coyote_timer = 0.0
		_jump_buffer_timer = 0.0

	var input_vec := Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_backward")
	if _touch_move_vector.length_squared() > input_vec.length_squared():
		input_vec = _touch_move_vector

	var move_dir := Vector3.ZERO
	if input_vec.length_squared() > 0.001:
		var cam_basis := _camera.get_camera_basis_xz() if _camera != null else Basis.IDENTITY
		move_dir = (cam_basis * Vector3(input_vec.x, 0.0, input_vec.y)).normalized()

	var is_sprinting := Input.is_action_pressed(&"sprint") or _touch_sprint
	var target_speed := (sprint_speed if is_sprinting else walk_speed) * input_vec.length()
	var accel := acceleration if on_floor else air_acceleration

	var horiz_vel := Vector3(velocity.x, 0.0, velocity.z)
	horiz_vel = horiz_vel.move_toward(move_dir * target_speed, accel * delta)
	velocity.x = horiz_vel.x
	velocity.z = horiz_vel.z

	if move_dir.length_squared() > 0.01 and _visual_root != null:
		var target_yaw := atan2(move_dir.x, move_dir.z)
		_visual_root.rotation.y = lerp_angle(_visual_root.rotation.y, target_yaw, clampf(turn_speed * delta, 0.0, 1.0))

	move_and_slide()
	_was_on_floor = on_floor

	if _animator != null:
		_animator.update_locomotion(horiz_vel.length(), sprint_speed, is_on_floor(), velocity.y, delta)


func respawn() -> void:
	velocity = Vector3.ZERO
	global_position = _spawn_position
	_coyote_timer = 0.0
	_jump_buffer_timer = 0.0
	if health != null:
		health.reset_for_respawn()
	respawn_triggered.emit(_spawn_position)


func _on_died() -> void:
	respawn()
