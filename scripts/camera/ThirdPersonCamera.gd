class_name ThirdPersonCamera
extends Node3D
## Smooth third-person action camera with SpringArm3D collision, mouse/gamepad/touch look,
## sensitivity, Y-inversion, and aim zoom.

@export var follow_target_path: NodePath
@export var follow_smooth_speed: float = 12.0
@export var mouse_sensitivity: float = 0.0028
@export var gamepad_sensitivity: float = 2.4
@export var touch_sensitivity: float = 0.005
@export var invert_y: bool = false
@export var min_pitch_deg: float = -45.0
@export var max_pitch_deg: float = 65.0
@export var default_arm_length: float = 5.2
@export var aim_arm_length: float = 3.0
@export var default_fov: float = 65.0
@export var aim_fov: float = 50.0

@onready var _pitch_pivot: Node3D = %PitchPivot
@onready var _spring_arm: SpringArm3D = %SpringArm3D
@onready var _camera: Camera3D = %Camera3D

var _yaw: float = 0.0
var _pitch: float = -0.25
var _follow_target: Node3D = null
var _mouse_captured: bool = false


func _ready() -> void:
	if not follow_target_path.is_empty():
		_follow_target = get_node_or_null(follow_target_path) as Node3D
	if _spring_arm != null:
		_spring_arm.spring_length = default_arm_length
	_apply_rotation()


func set_follow_target(target: Node3D) -> void:
	_follow_target = target
	if _follow_target != null:
		global_position = _follow_target.global_position + Vector3(0.0, 1.45, 0.0)


func set_mouse_capture(enabled: bool) -> void:
	_mouse_captured = enabled
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if enabled else Input.MOUSE_MODE_VISIBLE


func apply_look_delta(delta_xy: Vector2) -> void:
	_yaw -= delta_xy.x
	var y_sign: float = 1.0 if invert_y else -1.0
	_pitch = clampf(
		_pitch + delta_xy.y * y_sign,
		deg_to_rad(min_pitch_deg),
		deg_to_rad(max_pitch_deg)
	)
	_apply_rotation()


func get_camera_basis_xz() -> Basis:
	return Basis(Vector3.UP, _yaw)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and _mouse_captured:
		apply_look_delta(event.relative * mouse_sensitivity)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not _mouse_captured and not DisplayServer.is_touchscreen_available():
			set_mouse_capture(true)
	elif event.is_action_pressed(&"pause") and _mouse_captured:
		set_mouse_capture(false)


func _physics_process(delta: float) -> void:
	if _follow_target != null:
		var desired_pos := _follow_target.global_position + Vector3(0.0, 1.45, 0.0)
		global_position = global_position.lerp(desired_pos, clampf(follow_smooth_speed * delta, 0.0, 1.0))

	# Gamepad right-stick look
	var joy_x := Input.get_joy_axis(0, JOY_AXIS_RIGHT_X)
	var joy_y := Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
	if absf(joy_x) > 0.15 or absf(joy_y) > 0.15:
		apply_look_delta(Vector2(joy_x, joy_y) * gamepad_sensitivity * delta)

	# Aim zoom
	var is_aiming := Input.is_action_pressed(&"camera_aim")
	if _spring_arm != null:
		var target_len := aim_arm_length if is_aiming else default_arm_length
		_spring_arm.spring_length = lerpf(_spring_arm.spring_length, target_len, clampf(10.0 * delta, 0.0, 1.0))
	if _camera != null:
		var target_fov := aim_fov if is_aiming else default_fov
		_camera.fov = lerpf(_camera.fov, target_fov, clampf(10.0 * delta, 0.0, 1.0))


func _apply_rotation() -> void:
	rotation.y = _yaw
	if _pitch_pivot != null:
		_pitch_pivot.rotation.x = _pitch
