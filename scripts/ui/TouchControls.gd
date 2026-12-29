class_name TouchControls
extends CanvasLayer
## Customizable Android touch HUD: virtual joystick, look pad, and action cluster
## (JUMP, SPRINT, DOR, GLIDE, ATK, DODGE, USE). Honors SettingsManager scale, opacity, and handedness.

signal interact_pressed

@export var player_path: NodePath
@export var camera_path: NodePath
@export var joystick_radius: float = 64.0

@onready var _joystick_base: Control = %JoystickBase
@onready var _joystick_knob: Control = %JoystickKnob
@onready var _action_cluster: Control = %ActionCluster
@onready var _jump_btn: Button = %TouchJumpButton
@onready var _sprint_btn: Button = %TouchSprintButton
@onready var _dor_btn: Button = %TouchDorButton
@onready var _glide_btn: Button = %TouchGlideButton
@onready var _atk_btn: Button = %TouchAttackButton
@onready var _dodge_btn: Button = %TouchDodgeButton
@onready var _use_btn: Button = %TouchUseButton
@onready var _look_pad: Control = %LookPad

var _player: VeerjaalController = null
var _camera: ThirdPersonCamera = null
var _joy_touch_id: int = -1
var _look_touch_id: int = -1
var is_left_handed: bool = false


func _ready() -> void:
	_player = get_node_or_null(player_path) as VeerjaalController
	_camera = get_node_or_null(camera_path) as ThirdPersonCamera
	if _jump_btn != null:
		_jump_btn.button_down.connect(func() -> void:
			if _player != null:
				_player.trigger_jump_input()
		)
	if _sprint_btn != null:
		_sprint_btn.toggled.connect(func(pressed: bool) -> void:
			if _player != null:
				_player.set_touch_sprint(pressed)
		)
	if _dor_btn != null:
		_dor_btn.button_down.connect(func() -> void:
			if _player != null:
				_player.trigger_dor_input()
		)
	if _glide_btn != null:
		_glide_btn.button_down.connect(func() -> void:
			if _player != null:
				_player.set_touch_glide(true)
		)
		_glide_btn.button_up.connect(func() -> void:
			if _player != null:
				_player.set_touch_glide(false)
		)
	if _atk_btn != null:
		_atk_btn.button_down.connect(func() -> void:
			if _player != null:
				_player.trigger_attack_input()
		)
	if _dodge_btn != null:
		_dodge_btn.button_down.connect(func() -> void:
			if _player != null:
				_player.trigger_dodge_input()
		)
	if _use_btn != null:
		_use_btn.button_down.connect(func() -> void:
			interact_pressed.emit()
		)

	_sync_from_settings()
	var sm := get_node_or_null("/root/SettingsManager")
	if sm != null and sm.has_signal(&"settings_changed"):
		sm.settings_changed.connect(_sync_from_settings)

	visible = DisplayServer.is_touchscreen_available()


func _sync_from_settings() -> void:
	var sm := get_node_or_null("/root/SettingsManager")
	if sm == null:
		return
	apply_layout(
		float(sm.get_value("touch_scale", 1.0)),
		float(sm.get_value("touch_opacity", 0.85)),
		bool(sm.get_value("left_handed", false))
	)


func apply_layout(scale_factor: float, opacity: float, left_handed: bool) -> void:
	var clamped_scale := clampf(scale_factor, 0.75, 1.35)
	var clamped_alpha := clampf(opacity, 0.3, 1.0)
	is_left_handed = left_handed

	if _joystick_base != null:
		_joystick_base.modulate.a = clamped_alpha
		_joystick_base.scale = Vector2(clamped_scale, clamped_scale)
		if left_handed:
			_joystick_base.anchor_left = 1.0
			_joystick_base.anchor_right = 1.0
			_joystick_base.offset_left = -196.0
			_joystick_base.offset_right = -36.0
		else:
			_joystick_base.anchor_left = 0.0
			_joystick_base.anchor_right = 0.0
			_joystick_base.offset_left = 36.0
			_joystick_base.offset_right = 196.0

	if _action_cluster != null:
		_action_cluster.modulate.a = clamped_alpha
		_action_cluster.scale = Vector2(clamped_scale, clamped_scale)
		if left_handed:
			_action_cluster.anchor_left = 0.0
			_action_cluster.anchor_right = 0.0
			_action_cluster.offset_left = 36.0
			_action_cluster.offset_right = 276.0
		else:
			_action_cluster.anchor_left = 1.0
			_action_cluster.anchor_right = 1.0
			_action_cluster.offset_left = -276.0
			_action_cluster.offset_right = -36.0


func bind_targets(player: VeerjaalController, camera: ThirdPersonCamera) -> void:
	_player = player
	_camera = camera


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		_handle_touch(event as InputEventScreenTouch)
	elif event is InputEventScreenDrag:
		_handle_drag(event as InputEventScreenDrag)


func _handle_touch(ev: InputEventScreenTouch) -> void:
	if ev.pressed:
		if _joystick_base != null and _joystick_base.get_global_rect().has_point(ev.position) and _joy_touch_id == -1:
			_joy_touch_id = ev.index
			_update_joystick(ev.position)
		elif _look_pad != null and _look_pad.get_global_rect().has_point(ev.position) and _look_touch_id == -1:
			_look_touch_id = ev.index
	else:
		if ev.index == _joy_touch_id:
			_joy_touch_id = -1
			_reset_joystick()
		elif ev.index == _look_touch_id:
			_look_touch_id = -1


func _handle_drag(ev: InputEventScreenDrag) -> void:
	if ev.index == _joy_touch_id:
		_update_joystick(ev.position)
	elif ev.index == _look_touch_id and _camera != null:
		_camera.apply_look_delta(ev.relative * _camera.touch_sensitivity)


func _update_joystick(touch_pos: Vector2) -> void:
	if _joystick_base == null or _joystick_knob == null:
		return
	var center := _joystick_base.global_position + _joystick_base.size * 0.5
	var offset := (touch_pos - center).limit_length(joystick_radius)
	_joystick_knob.position = (_joystick_base.size * 0.5) + offset - (_joystick_knob.size * 0.5)
	if _player != null:
		_player.set_touch_move_vector(offset / joystick_radius)


func _reset_joystick() -> void:
	if _joystick_base != null and _joystick_knob != null:
		_joystick_knob.position = (_joystick_base.size * 0.5) - (_joystick_knob.size * 0.5)
	if _player != null:
		_player.set_touch_move_vector(Vector2.ZERO)
