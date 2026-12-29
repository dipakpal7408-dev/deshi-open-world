class_name VeerjaalController
extends CharacterBody3D
## Player controller for VEERJAAL (Phases 2 & 3).
## Supports movement, sprint, coyote time (0.10s), jump buffer (0.15s),
## Dor Shakti grappling/swinging, Patang Glide, Flow Combo, and health/respawn.

signal respawn_triggered(spawn_position: Vector3)

@export var walk_speed: float = 5.5
@export var sprint_speed: float = 9.8
@export var crouch_speed: float = 3.1
@export var acceleration: float = 28.0
@export var air_acceleration: float = 12.0
@export var glide_max_fall_speed: float = 3.2
@export var glide_air_speed: float = 10.5
@export var jump_velocity: float = 8.8
@export var gravity: float = 24.0
@export var turn_speed: float = 14.0
@export var coyote_time: float = 0.10
@export var jump_buffer_time: float = 0.15
@export var fall_respawn_y: float = -25.0

@export var camera_path: NodePath

@onready var _visual_root: Node3D = %BodyRoot
@onready var _col_shape: CollisionShape3D = get_node_or_null("CollisionShape3D") as CollisionShape3D
@onready var _animator: VeerjaalRigAnimator = %VeerjaalRigAnimator
@onready var _dor_origin: Node3D = %DorOrigin
@onready var _dor_line: MeshInstance3D = %DorLineMesh
@onready var _patang_mesh: Node3D = %PatangGliderMesh
@onready var _golden_trail: GPUParticles3D = %GoldenTrailParticles
@onready var health: HealthComponent = %HealthComponent
@onready var dor: DorShaktiComponent = %DorShaktiComponent
@onready var flow: FlowComboComponent = %FlowComboComponent
@onready var combat: CombatComponent = %CombatComponent

var _camera: ThirdPersonCamera = null
var _spawn_position: Vector3 = Vector3.ZERO
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _footstep_timer: float = 0.0
var _was_on_floor: bool = true
var _is_gliding: bool = false
var is_crouching: bool = false
var _touch_move_vector: Vector2 = Vector2.ZERO
var _touch_sprint: bool = false
var _touch_glide: bool = false
var _dust_particles: GPUParticles3D = null
var _hero_rim_light: OmniLight3D = null


func _ready() -> void:
	add_to_group(&"player")
	_spawn_position = global_position
	_build_hero_vfx()
	if not camera_path.is_empty():
		_camera = get_node_or_null(camera_path) as ThirdPersonCamera
	if health != null:
		health.died.connect(_on_died)
	if dor != null:
		dor.setup(self, _camera, _dor_origin, _dor_line)
		dor.dor_attached.connect(func(_pos: Vector3) -> void:
			if flow != null:
				flow.register_chain_action(&"dor_swing", 20.0)
		)
	if combat != null:
		combat.setup(self)
	if flow != null:
		flow.flow_changed.connect(_on_flow_changed)
	if _patang_mesh != null:
		_patang_mesh.visible = false
	if _golden_trail != null:
		_golden_trail.emitting = false


func _build_hero_vfx() -> void:
	# Saffron/golden silhouette rim light (shadowless, short-range, mobile-friendly)
	_hero_rim_light = OmniLight3D.new()
	_hero_rim_light.name = "HeroRimLight"
	_hero_rim_light.position = Vector3(-0.75, 1.65, -0.65)
	_hero_rim_light.light_color = Color(1.0, 0.76, 0.34, 1.0)
	_hero_rim_light.light_energy = 0.45
	_hero_rim_light.omni_range = 3.2
	_hero_rim_light.shadow_enabled = false
	add_child(_hero_rim_light)

	# Reused low-poly footstep / jump / landing dust puff emitter
	_dust_particles = GPUParticles3D.new()
	_dust_particles.name = "FootDustParticles"
	_dust_particles.position = Vector3(0.0, 0.08, 0.0)
	_dust_particles.amount = 8
	_dust_particles.lifetime = 0.45
	_dust_particles.one_shot = true
	_dust_particles.explosiveness = 0.85
	_dust_particles.emitting = false
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.0, 0.6, 0.0)
	pm.spread = 65.0
	pm.initial_velocity_min = 0.9
	pm.initial_velocity_max = 2.2
	pm.gravity = Vector3(0.0, -2.5, 0.0)
	_dust_particles.process_material = pm
	var puff := SphereMesh.new()
	puff.radius = 0.09
	puff.height = 0.16
	puff.radial_segments = 6
	puff.rings = 3
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.84, 0.74, 0.56, 0.55)
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puff.material = pmat
	_dust_particles.draw_pass_1 = puff
	add_child(_dust_particles)


func emit_foot_dust() -> void:
	if _dust_particles != null:
		_dust_particles.restart()


func set_wind_strength(strength: float) -> void:
	if _animator != null:
		_animator.set_wind_strength(strength)


func set_camera_rig(cam: ThirdPersonCamera) -> void:
	_camera = cam
	if dor != null:
		dor.setup(self, _camera, _dor_origin, _dor_line)


func set_spawn_point(pos: Vector3) -> void:
	_spawn_position = pos


func set_touch_move_vector(vec: Vector2) -> void:
	_touch_move_vector = vec.limit_length(1.0)


func get_touch_move_vector() -> Vector2:
	return _touch_move_vector


func set_touch_sprint(active: bool) -> void:
	_touch_sprint = active


func set_touch_glide(active: bool) -> void:
	_touch_glide = active


func toggle_crouch() -> void:
	set_crouching(not is_crouching)


func set_crouching(active: bool) -> void:
	if is_crouching == active:
		return
	is_crouching = active
	if _col_shape != null and _col_shape.shape is CapsuleShape3D:
		var cap := _col_shape.shape as CapsuleShape3D
		cap.height = 1.18 if active else 1.8
		_col_shape.position.y = 0.59 if active else 0.9
	if _camera != null:
		_camera.set_crouch_offset(active)
	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		am.play_sfx(&"crouch")


func get_speed_kmh() -> float:
	return Vector2(velocity.x, velocity.z).length() * 3.6


func trigger_jump_input() -> void:
	if is_crouching:
		set_crouching(false)
	if dor != null and dor.is_swinging:
		velocity += dor.release(true)
		var am := get_node_or_null("/root/AudioManager")
		if am != null:
			am.play_sfx(&"dor_release")
		return
	_jump_buffer_timer = jump_buffer_time


func trigger_dor_input() -> void:
	if dor == null:
		return
	if dor.is_swinging:
		velocity += dor.release(true)
		var am := get_node_or_null("/root/AudioManager")
		if am != null:
			am.play_sfx(&"dor_release")
	else:
		dor.try_attach()


func trigger_attack_input() -> void:
	if combat == null:
		return
	var facing := _visual_root.global_transform.basis.z if _visual_root != null else Vector3.FORWARD
	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		am.play_sfx(&"melee_swing")
	combat.try_attack(facing)


func trigger_dodge_input() -> void:
	if combat == null:
		return
	var facing := _visual_root.global_transform.basis.z if _visual_root != null else Vector3.FORWARD
	combat.try_dodge(Vector3(velocity.x, 0.0, velocity.z), facing)


func _physics_process(delta: float) -> void:
	if global_position.y < fall_respawn_y:
		respawn()
		return

	if Input.is_action_just_pressed(&"dor_grapple"):
		trigger_dor_input()
	if Input.is_action_just_pressed(&"attack"):
		trigger_attack_input()
	if Input.is_action_just_pressed(&"dodge"):
		trigger_dodge_input()
	if Input.is_action_just_pressed(&"crouch"):
		toggle_crouch()

	if combat != null and combat.is_dodging:
		var dv := combat.get_dodge_velocity()
		velocity.x = dv.x
		velocity.z = dv.z
		if not is_on_floor():
			velocity.y -= gravity * delta
		move_and_slide()
		return

	var input_vec := Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_backward")
	if _touch_move_vector.length_squared() > input_vec.length_squared():
		input_vec = _touch_move_vector

	var move_dir := Vector3.ZERO
	if input_vec.length_squared() > 0.001:
		var cam_basis := _camera.get_camera_basis_xz() if _camera != null else Basis.IDENTITY
		move_dir = (cam_basis * Vector3(input_vec.x, 0.0, input_vec.y)).normalized()

	# Dor Shakti Swinging State
	if dor != null and dor.is_swinging:
		set_crouching(false)
		_set_gliding(false)
		if Input.is_action_just_pressed(&"jump"):
			velocity += dor.release(true)
			var am_dr := get_node_or_null("/root/AudioManager")
			if am_dr != null:
				am_dr.play_sfx(&"dor_release")
		else:
			velocity = dor.apply_swing_physics(velocity, move_dir, gravity, delta)
			_face_direction(Vector3(velocity.x, 0.0, velocity.z), delta)
			move_and_slide()
			_was_on_floor = is_on_floor()
			if _animator != null:
				_animator.update_locomotion(Vector2(velocity.x, velocity.z).length(), sprint_speed, false, velocity.y, delta)
			return

	var on_floor := is_on_floor()
	if on_floor:
		_coyote_timer = coyote_time
		_set_gliding(false)
		if not _was_on_floor:
			if _animator != null:
				_animator.trigger_land()
			emit_foot_dust()
			var am_l := get_node_or_null("/root/AudioManager")
			if am_l != null:
				am_l.play_sfx(&"land")
			if flow != null and flow.combo_count > 0:
				flow.register_chain_action(&"clean_land", 10.0)
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)
		var wants_glide := Input.is_action_pressed(&"patang_glide") or _touch_glide
		if wants_glide and velocity.y < 0.0:
			set_crouching(false)
			if not _is_gliding and flow != null:
				flow.register_chain_action(&"patang_glide", 14.0)
			_set_gliding(true)
			velocity.y = maxf(velocity.y - gravity * 0.35 * delta, -glide_max_fall_speed)
		else:
			_set_gliding(false)
			velocity.y -= gravity * delta

	if Input.is_action_just_pressed(&"jump"):
		_jump_buffer_timer = jump_buffer_time
	else:
		_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)

	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0:
		set_crouching(false)
		velocity.y = jump_velocity
		_coyote_timer = 0.0
		_jump_buffer_timer = 0.0
		emit_foot_dust()
		var am_j := get_node_or_null("/root/AudioManager")
		if am_j != null:
			am_j.play_sfx(&"jump")

	var flow_mult := flow.get_speed_multiplier() if flow != null else 1.0
	var is_sprinting := (Input.is_action_pressed(&"sprint") or _touch_sprint) and not is_crouching
	var base_speed := glide_air_speed if _is_gliding else (crouch_speed if is_crouching else (sprint_speed if is_sprinting else walk_speed))
	var target_speed := base_speed * flow_mult * input_vec.length()
	var accel := acceleration if on_floor else (air_acceleration * (1.4 if _is_gliding else 1.0))

	var horiz_vel := Vector3(velocity.x, 0.0, velocity.z)
	horiz_vel = horiz_vel.move_toward(move_dir * target_speed, accel * delta)
	velocity.x = horiz_vel.x
	velocity.z = horiz_vel.z

	_face_direction(move_dir, delta)
	move_and_slide()
	_was_on_floor = on_floor

	# Footstep cadence SFX
	var h_speed := horiz_vel.length()
	if is_on_floor() and h_speed > 0.8:
		var interval := 0.28 if is_sprinting else (0.58 if is_crouching else 0.44)
		_footstep_timer -= delta
		if _footstep_timer <= 0.0:
			_footstep_timer = interval
			var am_f := get_node_or_null("/root/AudioManager")
			if am_f != null:
				am_f.play_sfx(&"footstep_run" if is_sprinting else &"footstep_walk")
	else:
		_footstep_timer = 0.08

	if _animator != null:
		_animator.update_locomotion(h_speed, sprint_speed, is_on_floor(), velocity.y, delta, is_crouching)


func _set_gliding(active: bool) -> void:
	_is_gliding = active
	if _patang_mesh != null:
		_patang_mesh.visible = active
	if _golden_trail != null:
		var flow_active := flow != null and flow.combo_count >= 2
		_golden_trail.emitting = active or flow_active


func _face_direction(dir: Vector3, delta: float) -> void:
	if dir.length_squared() > 0.01 and _visual_root != null:
		var target_yaw := atan2(dir.x, dir.z)
		_visual_root.rotation.y = lerp_angle(_visual_root.rotation.y, target_yaw, clampf(turn_speed * delta, 0.0, 1.0))


func _on_flow_changed(_meter: float, _combo: int, golden_active: bool) -> void:
	if _golden_trail != null:
		_golden_trail.emitting = golden_active


func respawn() -> void:
	if dor != null and dor.is_swinging:
		dor.release(false)
	_set_gliding(false)
	velocity = Vector3.ZERO
	global_position = _spawn_position
	_coyote_timer = 0.0
	_jump_buffer_timer = 0.0
	if flow != null:
		flow.reset_flow()
	if health != null:
		health.reset_for_respawn()
	respawn_triggered.emit(_spawn_position)


func _on_died() -> void:
	respawn()
