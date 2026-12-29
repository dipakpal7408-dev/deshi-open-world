class_name ThirdPersonCamera
extends Node3D
## Smooth third-person action camera with SpringArm3D collision, mouse/gamepad/touch look,
## sensitivity, Y-inversion, and aim zoom.

@export var follow_target_path: NodePath
@export var follow_smooth_speed: float = 12.0
@export var mouse_sensitivity: float = 0.0028
@export var gamepad_sensitivity: float = 2.4
@export var gamepad_deadzone: float = 0.15
@export var touch_sensitivity: float = 0.005
@export var invert_y: bool = false
@export var reduced_camera_shake: bool = false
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
var _shake_strength: float = 0.0
var _target_height_offset: float = 1.45
var _vehicle_mode: bool = false
var _touch_ui_active: bool = false
var _manual_look_timer: float = 0.0
var _excluded_rids: Array[RID] = []


func _ready() -> void:
	if not follow_target_path.is_empty():
		_follow_target = get_node_or_null(follow_target_path) as Node3D
	if _spring_arm != null:
		_spring_arm.spring_length = default_arm_length
		_spring_arm.margin = 0.16
		_spring_arm.collision_mask = 1
	_sync_from_settings()
	var sm := get_node_or_null("/root/SettingsManager")
	if sm != null and sm.has_signal(&"settings_changed"):
		sm.settings_changed.connect(_sync_from_settings)
	_apply_rotation()


func set_crouch_offset(crouching: bool) -> void:
	_target_height_offset = 0.92 if crouching else 1.45


func set_vehicle_mode(enabled: bool) -> void:
	_vehicle_mode = enabled


func set_touch_ui_active(active: bool) -> void:
	_touch_ui_active = active
	if active and _mouse_captured:
		set_mouse_capture(false)


func _sync_from_settings() -> void:
	var sm := get_node_or_null("/root/SettingsManager")
	if sm == null:
		return
	mouse_sensitivity = float(sm.get_value("mouse_sensitivity", mouse_sensitivity))
	touch_sensitivity = float(sm.get_value("touch_sensitivity", touch_sensitivity))
	invert_y = bool(sm.get_value("invert_y", invert_y))
	gamepad_deadzone = float(sm.get_value("gamepad_deadzone", gamepad_deadzone))
	reduced_camera_shake = bool(sm.get_value("reduced_camera_shake", reduced_camera_shake))


func apply_shake(strength: float) -> void:
	var scale := 0.2 if reduced_camera_shake else 1.0
	_shake_strength = maxf(_shake_strength, clampf(strength * scale, 0.0, 0.35))


func set_follow_target(target: Node3D) -> void:
	if _spring_arm != null:
		for rid in _excluded_rids:
			_spring_arm.remove_excluded_object(rid)
		_excluded_rids.clear()
	_follow_target = target
	if _follow_target != null:
		global_position = _follow_target.global_position + Vector3(0.0, _target_height_offset, 0.0)
		if _spring_arm != null and _follow_target is CollisionObject3D:
			var r := (_follow_target as CollisionObject3D).get_rid()
			_spring_arm.add_excluded_object(r)
			_excluded_rids.append(r)


func set_mouse_capture(enabled: bool) -> void:
	_mouse_captured = enabled
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if enabled else Input.MOUSE_MODE_VISIBLE


func apply_look_delta(delta_xy: Vector2) -> void:
	if delta_xy.length_squared() > 0.00001:
		_manual_look_timer = 1.6
	_yaw = wrapf(_yaw - delta_xy.x, -PI, PI)
	var y_sign: float = 1.0 if invert_y else -1.0
	_pitch = clampf(
		_pitch + delta_xy.y * y_sign,
		deg_to_rad(min_pitch_deg),
		deg_to_rad(max_pitch_deg)
	)
	_apply_rotation()


func get_yaw() -> float:
	return _yaw


func get_camera_basis_xz() -> Basis:
	return Basis(Vector3.UP, _yaw)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and _mouse_captured:
		apply_look_delta(event.relative * mouse_sensitivity)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not _mouse_captured and not _touch_ui_active and not DisplayServer.is_touchscreen_available():
			if get_viewport() == null or get_viewport().gui_get_hovered_control() == null:
				set_mouse_capture(true)
	elif event.is_action_pressed(&"pause") and _mouse_captured:
		set_mouse_capture(false)


func _physics_process(delta: float) -> void:
	if _manual_look_timer > 0.0:
		_manual_look_timer = maxf(0.0, _manual_look_timer - delta)

	if _follow_target != null:
		var height := 1.65 if _vehicle_mode else _target_height_offset
		var desired_pos := _follow_target.global_position + Vector3(0.0, height, 0.0)
		global_position = global_position.lerp(desired_pos, clampf(follow_smooth_speed * delta, 0.0, 1.0))
		# Smooth auto-align behind moving vehicle when user isn't orbiting camera
		if _vehicle_mode and _manual_look_timer <= 0.0:
			_yaw = lerp_angle(_yaw, _follow_target.rotation.y, clampf(3.2 * delta, 0.0, 1.0))
			_apply_rotation()

	# Gamepad right-stick look
	var joy_x := Input.get_joy_axis(0, JOY_AXIS_RIGHT_X)
	var joy_y := Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
	if absf(joy_x) > gamepad_deadzone or absf(joy_y) > gamepad_deadzone:
		apply_look_delta(Vector2(joy_x, joy_y) * gamepad_sensitivity * delta)

	# Decay camera shake cleanly
	if _camera != null:
		if _shake_strength > 0.002:
			_camera.h_offset = randf_range(-_shake_strength, _shake_strength)
			_camera.v_offset = randf_range(-_shake_strength, _shake_strength)
			_shake_strength = lerpf(_shake_strength, 0.0, clampf(10.0 * delta, 0.0, 1.0))
		else:
			_camera.h_offset = 0.0
			_camera.v_offset = 0.0
			_shake_strength = 0.0

	# Aim zoom / vehicle wide view
	var is_aiming := Input.is_action_pressed(&"camera_aim") and not _vehicle_mode
	if _spring_arm != null:
		var base_len := 7.0 if _vehicle_mode else default_arm_length
		var target_len := aim_arm_length if is_aiming else base_len
		_spring_arm.spring_length = lerpf(_spring_arm.spring_length, target_len, clampf(10.0 * delta, 0.0, 1.0))
	if _camera != null:
		var base_fov := 72.0 if _vehicle_mode else default_fov
		var target_fov := aim_fov if is_aiming else base_fov
		_camera.fov = lerpf(_camera.fov, target_fov, clampf(10.0 * delta, 0.0, 1.0))


func _apply_rotation() -> void:
	rotation.y = _yaw
	if _pitch_pivot != null:
		_pitch_pivot.rotation.x = _pitch
