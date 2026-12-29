class_name TouchControls
extends CanvasLayer
## BGMI/Free Fire-style customizable Android touch HUD:
## virtual joystick, look pad, circular action cluster (JUMP, SPRINT, CROUCH, DOR, GLIDE, ATK, DODGE, USE, HORN),
## and drag-to-reposition Edit Mode persisted via SettingsManager.

signal interact_pressed
signal horn_pressed

@export var player_path: NodePath
@export var camera_path: NodePath
@export var joystick_radius: float = 64.0

@onready var _joystick_base: Control = %JoystickBase
@onready var _joystick_knob: Control = %JoystickKnob
@onready var _action_cluster: Control = %ActionCluster
@onready var _jump_btn: Button = %TouchJumpButton
@onready var _sprint_btn: Button = %TouchSprintButton
@onready var _crouch_btn: Button = %TouchCrouchButton
@onready var _dor_btn: Button = %TouchDorButton
@onready var _glide_btn: Button = %TouchGlideButton
@onready var _atk_btn: Button = %TouchAttackButton
@onready var _dodge_btn: Button = %TouchDodgeButton
@onready var _use_btn: Button = %TouchUseButton
@onready var _horn_btn: Button = %TouchHornButton
@onready var _edit_bar: HBoxContainer = %HudEditBar
@onready var _edit_save_btn: Button = %HudEditSaveButton
@onready var _edit_reset_btn: Button = %HudEditResetButton
@onready var _look_pad: Control = %LookPad

var _player: VeerjaalController = null
var _camera: ThirdPersonCamera = null
var _joy_touch_id: int = -1
var _look_touch_id: int = -1
var is_left_handed: bool = false
var is_edit_mode: bool = false
var _dragging_btn: Control = null
var _drag_offset: Vector2 = Vector2.ZERO
var _default_positions: Dictionary = {}
var _customizable_controls: Array[Control] = []


func _ready() -> void:
	_player = get_node_or_null(player_path) as VeerjaalController
	_camera = get_node_or_null(camera_path) as ThirdPersonCamera

	_customizable_controls = [
		_jump_btn, _sprint_btn, _crouch_btn, _dor_btn,
		_glide_btn, _atk_btn, _dodge_btn, _use_btn, _horn_btn,
	]
	for ctrl in _customizable_controls:
		if ctrl != null:
			_default_positions[ctrl.name] = ctrl.position

	if _jump_btn != null:
		_jump_btn.button_down.connect(func() -> void:
			if not is_edit_mode and _player != null:
				_player.trigger_jump_input()
		)
	if _sprint_btn != null:
		_sprint_btn.toggled.connect(func(pressed: bool) -> void:
			if not is_edit_mode and _player != null:
				_player.set_touch_sprint(pressed)
		)
	if _crouch_btn != null:
		_crouch_btn.button_down.connect(func() -> void:
			if not is_edit_mode and _player != null:
				_player.toggle_crouch()
		)
	if _dor_btn != null:
		_dor_btn.button_down.connect(func() -> void:
			if not is_edit_mode and _player != null:
				_player.trigger_dor_input()
		)
	if _glide_btn != null:
		_glide_btn.button_down.connect(func() -> void:
			if not is_edit_mode and _player != null:
				_player.set_touch_glide(true)
		)
		_glide_btn.button_up.connect(func() -> void:
			if _player != null:
				_player.set_touch_glide(false)
		)
	if _atk_btn != null:
		_atk_btn.button_down.connect(func() -> void:
			if not is_edit_mode and _player != null:
				_player.trigger_attack_input()
		)
	if _dodge_btn != null:
		_dodge_btn.button_down.connect(func() -> void:
			if not is_edit_mode and _player != null:
				_player.trigger_dodge_input()
		)
	if _use_btn != null:
		_use_btn.button_down.connect(func() -> void:
			if not is_edit_mode:
				interact_pressed.emit()
		)
	if _horn_btn != null:
		_horn_btn.button_down.connect(func() -> void:
			if not is_edit_mode:
				horn_pressed.emit()
		)
	if _edit_save_btn != null:
		_edit_save_btn.pressed.connect(save_custom_layout_and_exit)
	if _edit_reset_btn != null:
		_edit_reset_btn.pressed.connect(reset_custom_layout)
	if _edit_bar != null:
		_edit_bar.visible = false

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
	_apply_saved_offsets(sm.get_value("custom_hud_offsets", {}))


func set_edit_mode(enabled: bool) -> void:
	is_edit_mode = enabled
	_dragging_btn = null
	if _edit_bar != null:
		_edit_bar.visible = enabled
	if enabled:
		visible = true


func save_custom_layout_and_exit() -> void:
	var offsets: Dictionary = {}
	for ctrl in _customizable_controls:
		if ctrl != null and _default_positions.has(ctrl.name):
			var def_p: Vector2 = _default_positions[ctrl.name]
			var delta := ctrl.position - def_p
			offsets[ctrl.name] = [delta.x, delta.y]
	var sm := get_node_or_null("/root/SettingsManager")
	if sm != null:
		sm.set_value("custom_hud_offsets", offsets)
	set_edit_mode(false)


func reset_custom_layout() -> void:
	for ctrl in _customizable_controls:
		if ctrl != null and _default_positions.has(ctrl.name):
			ctrl.position = _default_positions[ctrl.name]
	var sm := get_node_or_null("/root/SettingsManager")
	if sm != null:
		sm.set_value("custom_hud_offsets", {})


func _apply_saved_offsets(offsets: Variant) -> void:
	if not (offsets is Dictionary):
		return
	var d := offsets as Dictionary
	for ctrl in _customizable_controls:
		if ctrl != null and d.has(ctrl.name) and _default_positions.has(ctrl.name):
			var arr: Variant = d[ctrl.name]
			if arr is Array and (arr as Array).size() == 2:
				var def_p: Vector2 = _default_positions[ctrl.name]
				ctrl.position = def_p + Vector2(float(arr[0]), float(arr[1]))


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
			_action_cluster.offset_right = 336.0
		else:
			_action_cluster.anchor_left = 1.0
			_action_cluster.anchor_right = 1.0
			_action_cluster.offset_left = -336.0
			_action_cluster.offset_right = -36.0


func bind_targets(player: VeerjaalController, camera: ThirdPersonCamera) -> void:
	_player = player
	_camera = camera


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if is_edit_mode:
		_handle_edit_drag(event)
		return
	if event is InputEventScreenTouch:
		_handle_touch(event as InputEventScreenTouch)
	elif event is InputEventScreenDrag:
		_handle_drag(event as InputEventScreenDrag)


func _handle_edit_drag(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			for ctrl in _customizable_controls:
				if ctrl != null and ctrl.get_global_rect().has_point(st.position):
					_dragging_btn = ctrl
					_drag_offset = ctrl.global_position - st.position
					break
		else:
			_dragging_btn = null
	elif event is InputEventScreenDrag and _dragging_btn != null and _action_cluster != null:
		var sd := event as InputEventScreenDrag
		var local_pos := (sd.position + _drag_offset) - _action_cluster.global_position
		_dragging_btn.position = local_pos.clamp(Vector2(-120, -120), Vector2(260, 320))
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				for ctrl in _customizable_controls:
					if ctrl != null and ctrl.get_global_rect().has_point(mb.position):
						_dragging_btn = ctrl
						_drag_offset = ctrl.global_position - mb.position
						break
			else:
				_dragging_btn = null
	elif event is InputEventMouseMotion and _dragging_btn != null and _action_cluster != null:
		var mm := event as InputEventMouseMotion
		var local_pos := (mm.position + _drag_offset) - _action_cluster.global_position
		_dragging_btn.position = local_pos.clamp(Vector2(-120, -120), Vector2(260, 320))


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
