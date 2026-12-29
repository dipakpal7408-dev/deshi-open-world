class_name TouchControls
extends CanvasLayer
## BGMI/Free Fire-inspired customizable mobile + mouse open-world touch HUD.
## Supports smooth touch & mouse virtual joystick, unobstructed 360-degree camera look,
## spring button press animations, procedural vector icons, dynamic vehicle ENTER/EXIT/BRAKE/HORN
## context switching, and full drag-to-reposition + size/opacity HUD editor persisted in SettingsManager.

signal interact_pressed
signal horn_pressed
signal brake_changed(active: bool)
signal edit_mode_changed(active: bool)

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
@onready var _edit_panel: Control = %HudEditPanel
@onready var _edit_bar: HBoxContainer = %HudEditBar
@onready var _edit_save_btn: Button = %HudEditSaveButton
@onready var _edit_reset_btn: Button = %HudEditResetButton
@onready var _size_slider: HSlider = %HudSizeSlider
@onready var _opacity_slider: HSlider = %HudOpacitySlider
@onready var _look_pad: Control = %LookPad

var _player: VeerjaalController = null
var _camera: ThirdPersonCamera = null
var _joy_touch_id: int = -1
var _look_touch_id: int = -1
var _mouse_joy_active: bool = false
var _mouse_look_active: bool = false
var is_left_handed: bool = false
var is_edit_mode: bool = false
var is_driving_context: bool = false
var _dragging_ctrl: Control = null
var _dragging_joy: bool = false
var _drag_offset: Vector2 = Vector2.ZERO
var _default_positions: Dictionary = {}
var _joy_default_pos: Vector2 = Vector2.ZERO
var _customizable_controls: Array[Control] = []
var _all_buttons: Array[Button] = []
var _pending_scale: float = 1.0
var _pending_opacity: float = 0.85


func _ready() -> void:
	_player = get_node_or_null(player_path) as VeerjaalController
	_camera = get_node_or_null(camera_path) as ThirdPersonCamera

	_all_buttons = [
		_jump_btn, _sprint_btn, _crouch_btn, _dor_btn,
		_glide_btn, _atk_btn, _dodge_btn, _use_btn, _horn_btn,
	]
	_customizable_controls = [
		_jump_btn, _sprint_btn, _crouch_btn, _dor_btn,
		_glide_btn, _atk_btn, _dodge_btn, _use_btn, _horn_btn,
	]
	for ctrl in _customizable_controls:
		if ctrl != null:
			_default_positions[ctrl.name] = ctrl.position
			ctrl.pivot_offset = ctrl.size * 0.5
			_wire_press_animation(ctrl as Button)
	if _joystick_base != null:
		_joy_default_pos = _joystick_base.position
		_default_positions[_joystick_base.name] = _joystick_base.position

	if _jump_btn != null:
		_jump_btn.button_down.connect(func() -> void:
			if is_edit_mode:
				return
			if is_driving_context:
				brake_changed.emit(true)
			elif _player != null:
				_player.trigger_jump_input()
		)
		_jump_btn.button_up.connect(func() -> void:
			if is_driving_context:
				brake_changed.emit(false)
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
	if _size_slider != null:
		_size_slider.value_changed.connect(func(v: float) -> void:
			_pending_scale = v
			apply_layout(_pending_scale, _pending_opacity, is_left_handed)
		)
	if _opacity_slider != null:
		_opacity_slider.value_changed.connect(func(v: float) -> void:
			_pending_opacity = v
			apply_layout(_pending_scale, _pending_opacity, is_left_handed)
		)
	if _edit_panel != null:
		_edit_panel.visible = false

	_sync_from_settings()
	var sm := get_node_or_null("/root/SettingsManager")
	if sm != null and sm.has_signal(&"settings_changed"):
		sm.settings_changed.connect(_sync_from_settings)

	visible = DisplayServer.is_touchscreen_available()
	_notify_camera_touch_state()


func _wire_press_animation(btn: Button) -> void:
	if btn == null:
		return
	btn.button_down.connect(func() -> void:
		if not is_edit_mode:
			_tween_btn_scale(btn, Vector2(0.88, 0.88), 0.06)
	)
	btn.button_up.connect(func() -> void:
		_tween_btn_scale(btn, Vector2.ONE, 0.12)
	)
	btn.mouse_exited.connect(func() -> void:
		_tween_btn_scale(btn, Vector2.ONE, 0.12)
	)


func _tween_btn_scale(btn: Control, target: Vector2, dur: float) -> void:
	if not is_inside_tree() or btn == null:
		return
	var tw := btn.create_tween()
	tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(btn, "scale", target, dur)


func _notify_camera_touch_state() -> void:
	if _camera != null and _camera.has_method(&"set_touch_ui_active"):
		_camera.set_touch_ui_active(visible)


func set_touch_visible(show_ui: bool) -> void:
	visible = show_ui
	if not show_ui:
		_reset_joystick()
		_joy_touch_id = -1
		_look_touch_id = -1
		_mouse_joy_active = false
		_mouse_look_active = false
	_notify_camera_touch_state()


func set_vehicle_context(near_vehicle: bool, in_vehicle: bool, prompt_short: String = "") -> void:
	is_driving_context = in_vehicle
	if is_edit_mode:
		return
	if _horn_btn != null:
		_horn_btn.visible = in_vehicle
	for b in [_atk_btn, _crouch_btn, _dor_btn, _glide_btn, _dodge_btn, _sprint_btn]:
		if b != null:
			b.modulate.a = 0.25 if in_vehicle else 1.0
			b.disabled = in_vehicle
	_set_btn_visual(_jump_btn, &"brake" if in_vehicle else &"jump", "BRAKE" if in_vehicle else "JUMP")
	if in_vehicle:
		_set_btn_visual(_use_btn, &"vehicle_exit", "EXIT")
	elif near_vehicle:
		_set_btn_visual(_use_btn, &"vehicle_enter", "ENTER")
	else:
		_set_btn_visual(_use_btn, &"interact", prompt_short if not prompt_short.is_empty() else "USE [F]")


func _set_btn_visual(btn: Button, icon_id: StringName, text_val: String) -> void:
	if btn == null:
		return
	var ic := btn.get_node_or_null("Icon") as HudIconDraw
	if ic != null:
		ic.icon_name = icon_id
	var lbl := btn.get_node_or_null("Lbl") as Label
	if lbl != null:
		lbl.text = text_val


func _sync_from_settings() -> void:
	var sm := get_node_or_null("/root/SettingsManager")
	if sm == null:
		return
	_pending_scale = float(sm.get_value("touch_scale", 1.0))
	_pending_opacity = float(sm.get_value("touch_opacity", 0.85))
	if _size_slider != null:
		_size_slider.set_value_no_signal(_pending_scale)
	if _opacity_slider != null:
		_opacity_slider.set_value_no_signal(_pending_opacity)
	apply_layout(_pending_scale, _pending_opacity, bool(sm.get_value("left_handed", false)))
	_apply_saved_offsets(sm.get_value("custom_hud_offsets", {}))


func set_edit_mode(enabled: bool) -> void:
	is_edit_mode = enabled
	_dragging_ctrl = null
	_dragging_joy = false
	_reset_joystick()
	if _edit_panel != null:
		_edit_panel.visible = enabled
	if _edit_bar != null:
		_edit_bar.visible = enabled
	if enabled:
		visible = true
		if _horn_btn != null:
			_horn_btn.visible = true
		for b in _all_buttons:
			if b != null:
				b.modulate.a = 1.0
				b.disabled = false
	else:
		set_vehicle_context(false, is_driving_context)
	_notify_camera_touch_state()
	edit_mode_changed.emit(enabled)


func save_custom_layout_and_exit() -> void:
	var offsets: Dictionary = {}
	for ctrl in _customizable_controls:
		if ctrl != null and _default_positions.has(ctrl.name):
			var def_p: Vector2 = _default_positions[ctrl.name]
			var delta := ctrl.position - def_p
			offsets[ctrl.name] = [delta.x, delta.y]
	if _joystick_base != null:
		var jd := _joystick_base.position - _joy_default_pos
		offsets["JoystickBase"] = [jd.x, jd.y]
	var sm := get_node_or_null("/root/SettingsManager")
	if sm != null:
		sm.set_value("touch_scale", _pending_scale, false)
		sm.set_value("touch_opacity", _pending_opacity, false)
		sm.set_value("custom_hud_offsets", offsets, true)
	set_edit_mode(false)


func reset_custom_layout() -> void:
	for ctrl in _customizable_controls:
		if ctrl != null and _default_positions.has(ctrl.name):
			ctrl.position = _default_positions[ctrl.name]
	if _joystick_base != null:
		_joystick_base.position = _joy_default_pos
	_pending_scale = 1.0
	_pending_opacity = 0.85
	if _size_slider != null:
		_size_slider.set_value_no_signal(1.0)
	if _opacity_slider != null:
		_opacity_slider.set_value_no_signal(0.85)
	var sm := get_node_or_null("/root/SettingsManager")
	if sm != null:
		sm.set_value("touch_scale", 1.0, false)
		sm.set_value("touch_opacity", 0.85, false)
		sm.set_value("custom_hud_offsets", {}, true)
	apply_layout(1.0, 0.85, is_left_handed)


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
	if _joystick_base != null and d.has("JoystickBase"):
		var jarr: Variant = d["JoystickBase"]
		if jarr is Array and (jarr as Array).size() == 2:
			_joystick_base.position = _joy_default_pos + Vector2(float(jarr[0]), float(jarr[1]))


func apply_layout(scale_factor: float, opacity: float, left_handed: bool) -> void:
	var clamped_scale := clampf(scale_factor, 0.75, 1.35)
	var clamped_alpha := clampf(opacity, 0.3, 1.0)
	is_left_handed = left_handed

	if _joystick_base != null:
		_joystick_base.modulate.a = clamped_alpha
		_joystick_base.pivot_offset = _joystick_base.size * 0.5
		_joystick_base.scale = Vector2(clamped_scale, clamped_scale)
		if left_handed:
			_joystick_base.anchor_left = 1.0
			_joystick_base.anchor_right = 1.0
			_joystick_base.offset_left = -208.0
			_joystick_base.offset_right = -36.0
		else:
			_joystick_base.anchor_left = 0.0
			_joystick_base.anchor_right = 0.0
			_joystick_base.offset_left = 36.0
			_joystick_base.offset_right = 208.0

	if _action_cluster != null:
		_action_cluster.modulate.a = clamped_alpha
		_action_cluster.pivot_offset = _action_cluster.size
		_action_cluster.scale = Vector2(clamped_scale, clamped_scale)
		if left_handed:
			_action_cluster.anchor_left = 0.0
			_action_cluster.anchor_right = 0.0
			_action_cluster.offset_left = 24.0
			_action_cluster.offset_right = 352.0
		else:
			_action_cluster.anchor_left = 1.0
			_action_cluster.anchor_right = 1.0
			_action_cluster.offset_left = -352.0
			_action_cluster.offset_right = -24.0


func bind_targets(player: VeerjaalController, camera: ThirdPersonCamera) -> void:
	_player = player
	_camera = camera
	_notify_camera_touch_state()


func _is_point_on_interactive_ui(pos: Vector2) -> bool:
	for b in _all_buttons:
		if b != null and b.visible and b.get_global_rect().has_point(pos):
			return true
	if _edit_panel != null and _edit_panel.visible and _edit_panel.get_global_rect().has_point(pos):
		return true
	# Protect top HUD bar area (first 92 px) so HUD clicks don't trigger camera rotation
	if pos.y < 92.0:
		return true
	return false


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
	elif event is InputEventMouseButton:
		_handle_mouse_button(event as InputEventMouseButton)
	elif event is InputEventMouseMotion:
		_handle_mouse_motion(event as InputEventMouseMotion)


func _handle_edit_drag(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			_pick_edit_target(st.position)
		else:
			_dragging_ctrl = null
	elif event is InputEventScreenDrag and _dragging_ctrl != null:
		_move_edit_target((event as InputEventScreenDrag).position)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_pick_edit_target(mb.position)
			else:
				_dragging_ctrl = null
	elif event is InputEventMouseMotion and _dragging_ctrl != null:
		_move_edit_target((event as InputEventMouseMotion).position)


func _pick_edit_target(pos: Vector2) -> void:
	if _edit_panel != null and _edit_panel.visible and _edit_panel.get_global_rect().has_point(pos):
		return
	if _joystick_base != null and _joystick_base.get_global_rect().has_point(pos):
		_dragging_ctrl = _joystick_base
		_dragging_joy = true
		_drag_offset = _joystick_base.global_position - pos
		return
	for ctrl in _customizable_controls:
		if ctrl != null and ctrl.visible and ctrl.get_global_rect().has_point(pos):
			_dragging_ctrl = ctrl
			_dragging_joy = false
			_drag_offset = ctrl.global_position - pos
			return


func _move_edit_target(pos: Vector2) -> void:
	if _dragging_ctrl == null:
		return
	if _dragging_joy:
		var vp_size := _look_pad.size if _look_pad != null else Vector2(1280, 720)
		var target := pos + _drag_offset
		_dragging_ctrl.global_position = target.clamp(Vector2(8, 96), vp_size - _dragging_ctrl.size - Vector2(8, 8))
		return
	if _action_cluster == null:
		return
	var local_pos := (pos + _drag_offset) - _action_cluster.global_position
	_dragging_ctrl.position = local_pos.clamp(Vector2(-140, -140), Vector2(280, 320))


func _handle_touch(ev: InputEventScreenTouch) -> void:
	if ev.pressed:
		if _joystick_base != null and _joystick_base.get_global_rect().has_point(ev.position) and _joy_touch_id == -1:
			_joy_touch_id = ev.index
			_update_joystick(ev.position)
		elif not _is_point_on_interactive_ui(ev.position) and _look_touch_id == -1:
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


func _handle_mouse_button(mb: InputEventMouseButton) -> void:
	if mb.button_index != MOUSE_BUTTON_LEFT:
		return
	if mb.pressed:
		if _joystick_base != null and _joystick_base.get_global_rect().has_point(mb.position):
			_mouse_joy_active = true
			_update_joystick(mb.position)
		elif not _is_point_on_interactive_ui(mb.position):
			_mouse_look_active = true
	else:
		if _mouse_joy_active:
			_mouse_joy_active = false
			_reset_joystick()
		_mouse_look_active = false


func _handle_mouse_motion(mm: InputEventMouseMotion) -> void:
	if _mouse_joy_active:
		_update_joystick(mm.position)
	elif _mouse_look_active and _camera != null:
		_camera.apply_look_delta(mm.relative * _camera.touch_sensitivity)


func _update_joystick(touch_pos: Vector2) -> void:
	if _joystick_base == null or _joystick_knob == null:
		return
	var center := _joystick_base.global_position + (_joystick_base.size * _joystick_base.scale) * 0.5
	var eff_radius := joystick_radius * _joystick_base.scale.x
	var offset := (touch_pos - center).limit_length(eff_radius)
	var local_offset := offset / maxf(_joystick_base.scale.x, 0.01)
	_joystick_knob.position = (_joystick_base.size * 0.5) + local_offset - (_joystick_knob.size * 0.5)
	if _player != null:
		_player.set_touch_move_vector(offset / maxf(eff_radius, 1.0))


func _reset_joystick() -> void:
	if _joystick_base != null and _joystick_knob != null:
		_joystick_knob.position = (_joystick_base.size * 0.5) - (_joystick_knob.size * 0.5)
	if _player != null:
		_player.set_touch_move_vector(Vector2.ZERO)
