class_name SettingsMenu
extends Control
## Complete 6-tab Settings & Controller Center (Section 9):
## Graphics, Audio, Gameplay, Accessibility, Controls (with key remapping & gamepad detection), Data.
## Every visible control is wired directly to SettingsManager / SaveManager (zero fake controls).

signal closed
signal open_hud_editor_requested

@onready var _tab_container: TabContainer = %SettingsTabs
@onready var _close_btn: Button = %SettingsCloseButton

# Graphics
@onready var _preset_opt: OptionButton = %PresetOption
@onready var _res_slider: HSlider = %ResScaleSlider
@onready var _res_val: Label = %ResScaleValue
@onready var _fullscreen_chk: CheckButton = %FullscreenCheck
@onready var _fps_opt: OptionButton = %FpsCapOption
@onready var _vsync_chk: CheckButton = %VsyncCheck
@onready var _shadows_chk: CheckButton = %ShadowsCheck
@onready var _motion_blur_chk: CheckButton = %MotionBlurCheck
@onready var _brightness_slider: HSlider = %BrightnessSlider
@onready var _brightness_val: Label = %BrightnessValue

# Audio
@onready var _master_slider: HSlider = %MasterVolumeSlider
@onready var _music_slider: HSlider = %MusicVolumeSlider
@onready var _vo_slider: HSlider = %VoiceOverVolumeSlider
@onready var _dialogue_slider: HSlider = %DialogueVolumeSlider
@onready var _sfx_slider: HSlider = %SfxVolumeSlider
@onready var _ambience_slider: HSlider = %AmbienceVolumeSlider
@onready var _mute_chk: CheckButton = %MasterMuteCheck

# Gameplay
@onready var _difficulty_opt: OptionButton = %DifficultyOption
@onready var _sens_slider: HSlider = %MouseSensSlider
@onready var _sens_val: Label = %MouseSensValue
@onready var _invert_y_chk: CheckButton = %InvertYCheck
@onready var _aim_assist_chk: CheckButton = %AimAssistCheck
@onready var _autosave_chk: CheckButton = %AutoSaveCheck
@onready var _show_hud_chk: CheckButton = %ShowHudCheck
@onready var _subtitles_chk: CheckButton = %SubtitlesCheck
@onready var _interact_assist_chk: CheckButton = %InteractAssistCheck

# Accessibility
@onready var _text_scale_slider: HSlider = %TextScaleSlider
@onready var _text_scale_val: Label = %TextScaleValue
@onready var _high_contrast_chk: CheckButton = %HighContrastCheck
@onready var _reduced_shake_chk: CheckButton = %ReducedShakeCheck
@onready var _vibration_chk: CheckButton = %VibrationCheck
@onready var _color_mode_opt: OptionButton = %ColorModeOption

# Controls
@onready var _gamepad_label: Label = %GamepadStatusLabel
@onready var _touch_scale_slider: HSlider = %TouchScaleSlider
@onready var _touch_opacity_slider: HSlider = %TouchOpacitySlider
@onready var _left_handed_chk: CheckButton = %LeftHandedCheck
@onready var _touch_sens_slider: HSlider = %TouchSensSlider
@onready var _touch_sens_val: Label = %TouchSensValue
@onready var _open_hud_editor_btn: Button = %OpenHudEditorButton
@onready var _deadzone_slider: HSlider = %DeadzoneSlider
@onready var _deadzone_val: Label = %DeadzoneValue
@onready var _keybind_list: VBoxContainer = %KeybindList

# Data
@onready var _save_summary_label: Label = %SaveSummaryLabel
@onready var _restore_defaults_btn: Button = %RestoreDefaultsButton
@onready var _delete_save_btn: Button = %DeleteSaveButton
@onready var _confirm_dialog: ConfirmationDialog = %ConfirmDialog

var _pending_confirm_action: StringName = &""
var _rebinding_action: StringName = &""
var _rebind_buttons: Dictionary = {}


func _get_settings_mgr() -> Node:
	return get_node_or_null("/root/SettingsManager")


func _get_save_mgr() -> Node:
	return get_node_or_null("/root/SaveManager")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_populate_options()
	_connect_signals()
	_build_keybind_rows()
	_refresh_ui_from_settings()
	var sm := _get_settings_mgr()
	if sm != null and sm.has_signal(&"gamepad_connection_changed"):
		sm.gamepad_connection_changed.connect(func(_d: int, _c: bool, _n: String) -> void:
			_refresh_gamepad_status()
		)


func open_menu() -> void:
	_refresh_ui_from_settings()
	_refresh_save_summary()
	_refresh_gamepad_status()
	visible = true


func close_menu() -> void:
	_rebinding_action = &""
	visible = false
	closed.emit()


func _populate_options() -> void:
	if _preset_opt != null:
		_preset_opt.clear()
		for p in ["Low", "Medium", "High", "Ultra"]:
			_preset_opt.add_item(p)
	if _fps_opt != null:
		_fps_opt.clear()
		for item in ["Unlimited", "30 FPS", "60 FPS", "120 FPS"]:
			_fps_opt.add_item(item)
	if _difficulty_opt != null:
		_difficulty_opt.clear()
		for d in ["Easy", "Normal", "Hard"]:
			_difficulty_opt.add_item(d)
	if _color_mode_opt != null:
		_color_mode_opt.clear()
		for c in ["Standard", "Deuteranopia", "Protanopia", "Tritanopia"]:
			_color_mode_opt.add_item(c)


func _connect_signals() -> void:
	if _close_btn != null:
		_close_btn.pressed.connect(close_menu)

	# Graphics
	if _preset_opt != null:
		_preset_opt.item_selected.connect(func(idx: int) -> void:
			var sm := _get_settings_mgr()
			if sm != null:
				sm.set_value("graphics_preset", _preset_opt.get_item_text(idx))
				_refresh_ui_from_settings()
		)
	if _res_slider != null:
		_res_slider.value_changed.connect(func(v: float) -> void:
			if _res_val != null:
				_res_val.text = "%d%%" % int(round(v * 100.0))
			_set_setting("resolution_scale", v)
		)
	if _fullscreen_chk != null:
		_fullscreen_chk.toggled.connect(func(on: bool) -> void: _set_setting("fullscreen", on))
	if _fps_opt != null:
		_fps_opt.item_selected.connect(func(idx: int) -> void:
			var caps: Array[int] = [0, 30, 60, 120]
			_set_setting("fps_cap", caps[clampi(idx, 0, caps.size() - 1)])
		)
	if _vsync_chk != null:
		_vsync_chk.toggled.connect(func(on: bool) -> void: _set_setting("vsync", on))
	if _shadows_chk != null:
		_shadows_chk.toggled.connect(func(on: bool) -> void: _set_setting("shadows_enabled", on))
	if _motion_blur_chk != null:
		_motion_blur_chk.toggled.connect(func(on: bool) -> void: _set_setting("motion_blur", on))
	if _brightness_slider != null:
		_brightness_slider.value_changed.connect(func(v: float) -> void:
			if _brightness_val != null:
				_brightness_val.text = "%d%%" % int(round(v * 100.0))
			_set_setting("brightness", v)
		)

	# Audio
	_bind_audio_slider(_master_slider, "master_volume")
	_bind_audio_slider(_music_slider, "music_volume")
	_bind_audio_slider(_vo_slider, "voice_over_volume")
	_bind_audio_slider(_dialogue_slider, "dialogue_volume")
	_bind_audio_slider(_sfx_slider, "sfx_volume")
	_bind_audio_slider(_ambience_slider, "ambience_volume")
	if _mute_chk != null:
		_mute_chk.toggled.connect(func(on: bool) -> void: _set_setting("master_mute", on))

	# Gameplay
	if _difficulty_opt != null:
		_difficulty_opt.item_selected.connect(func(idx: int) -> void:
			_set_setting("difficulty", _difficulty_opt.get_item_text(idx))
		)
	if _sens_slider != null:
		_sens_slider.value_changed.connect(func(v: float) -> void:
			if _sens_val != null:
				_sens_val.text = "%.4f" % v
			_set_setting("mouse_sensitivity", v)
		)
	if _invert_y_chk != null:
		_invert_y_chk.toggled.connect(func(on: bool) -> void: _set_setting("invert_y", on))
	if _aim_assist_chk != null:
		_aim_assist_chk.toggled.connect(func(on: bool) -> void: _set_setting("aim_assist", on))
	if _autosave_chk != null:
		_autosave_chk.toggled.connect(func(on: bool) -> void: _set_setting("auto_save", on))
	if _show_hud_chk != null:
		_show_hud_chk.toggled.connect(func(on: bool) -> void: _set_setting("show_hud", on))
	if _subtitles_chk != null:
		_subtitles_chk.toggled.connect(func(on: bool) -> void: _set_setting("subtitles_enabled", on))
	if _interact_assist_chk != null:
		_interact_assist_chk.toggled.connect(func(on: bool) -> void: _set_setting("interaction_assist", on))

	# Accessibility
	if _text_scale_slider != null:
		_text_scale_slider.value_changed.connect(func(v: float) -> void:
			if _text_scale_val != null:
				_text_scale_val.text = "%d%%" % int(round(v * 100.0))
			_set_setting("text_scale", v)
		)
	if _high_contrast_chk != null:
		_high_contrast_chk.toggled.connect(func(on: bool) -> void: _set_setting("high_contrast", on))
	if _reduced_shake_chk != null:
		_reduced_shake_chk.toggled.connect(func(on: bool) -> void: _set_setting("reduced_camera_shake", on))
	if _vibration_chk != null:
		_vibration_chk.toggled.connect(func(on: bool) -> void: _set_setting("vibration_enabled", on))
	if _color_mode_opt != null:
		_color_mode_opt.item_selected.connect(func(idx: int) -> void:
			_set_setting("color_mode", _color_mode_opt.get_item_text(idx))
		)

	# Controls
	if _touch_scale_slider != null:
		_touch_scale_slider.value_changed.connect(func(v: float) -> void: _set_setting("touch_scale", v))
	if _touch_opacity_slider != null:
		_touch_opacity_slider.value_changed.connect(func(v: float) -> void: _set_setting("touch_opacity", v))
	if _left_handed_chk != null:
		_left_handed_chk.toggled.connect(func(on: bool) -> void: _set_setting("left_handed", on))
	if _touch_sens_slider != null:
		_touch_sens_slider.value_changed.connect(func(v: float) -> void:
			if _touch_sens_val != null:
				_touch_sens_val.text = "%.4f" % v
			_set_setting("touch_sensitivity", v)
		)
	if _open_hud_editor_btn != null:
		_open_hud_editor_btn.pressed.connect(func() -> void:
			close_menu()
			open_hud_editor_requested.emit()
		)
	if _deadzone_slider != null:
		_deadzone_slider.value_changed.connect(func(v: float) -> void:
			if _deadzone_val != null:
				_deadzone_val.text = "%.2f" % v
			_set_setting("gamepad_deadzone", v)
		)

	# Data destructive actions with confirmation
	if _restore_defaults_btn != null:
		_restore_defaults_btn.pressed.connect(func() -> void:
			_prompt_confirm(&"restore_defaults", "Reset all settings and key bindings to defaults?")
		)
	if _delete_save_btn != null:
		_delete_save_btn.pressed.connect(func() -> void:
			_prompt_confirm(&"delete_save", "Delete local save slot? This cannot be undone.")
		)
	if _confirm_dialog != null:
		_confirm_dialog.confirmed.connect(_on_confirmed_action)


func _bind_audio_slider(slider: HSlider, key: String) -> void:
	if slider != null:
		slider.value_changed.connect(func(v: float) -> void: _set_setting(key, v))


func _set_setting(key: String, value: Variant) -> void:
	var sm := _get_settings_mgr()
	if sm != null:
		sm.set_value(key, value)


func _prompt_confirm(action_id: StringName, message: String) -> void:
	_pending_confirm_action = action_id
	if _confirm_dialog != null:
		_confirm_dialog.dialog_text = message
		_confirm_dialog.popup_centered()


func _on_confirmed_action() -> void:
	if _pending_confirm_action == &"restore_defaults":
		var sm := _get_settings_mgr()
		if sm != null:
			sm.restore_defaults()
		_refresh_ui_from_settings()
	elif _pending_confirm_action == &"delete_save":
		var sav := _get_save_mgr()
		if sav != null:
			sav.delete_save("slot_0")
		_refresh_save_summary()
	_pending_confirm_action = &""


func _build_keybind_rows() -> void:
	if _keybind_list == null:
		return
	for c in _keybind_list.get_children():
		c.queue_free()
	_rebind_buttons.clear()
	var sm := _get_settings_mgr()
	if sm == null:
		return
	for action in sm.REMAPPABLE_ACTIONS:
		var row := HBoxContainer.new()
		var lbl := Label.new()
		lbl.text = String(action).replace("_", " ").capitalize()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(140, 32)
		btn.text = sm.get_action_key_label(action)
		var act_name: StringName = action
		btn.pressed.connect(func() -> void:
			_rebinding_action = act_name
			btn.text = "Press a key..."
		)
		row.add_child(lbl)
		row.add_child(btn)
		_keybind_list.add_child(row)
		_rebind_buttons[act_name] = btn


func _input(event: InputEvent) -> void:
	if _rebinding_action == &"" or not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kev := event as InputEventKey
		if kev.keycode == KEY_ESCAPE:
			_rebinding_action = &""
			_refresh_keybind_labels()
		else:
			var sm := _get_settings_mgr()
			if sm != null:
				sm.set_action_keycode(_rebinding_action, int(kev.keycode))
			_rebinding_action = &""
			_refresh_keybind_labels()
		get_viewport().set_input_as_handled()


func _refresh_keybind_labels() -> void:
	var sm := _get_settings_mgr()
	if sm == null:
		return
	for act_name in _rebind_buttons.keys():
		var btn: Button = _rebind_buttons[act_name]
		if btn != null:
			btn.text = sm.get_action_key_label(act_name)


func _refresh_gamepad_status() -> void:
	var sm := _get_settings_mgr()
	if _gamepad_label != null and sm != null:
		_gamepad_label.text = sm.get_connected_gamepad_status()


func _refresh_save_summary() -> void:
	if _save_summary_label == null:
		return
	var sav := _get_save_mgr()
	if sav == null or not sav.has_save("slot_0"):
		_save_summary_label.text = "Save Slot 0: Empty (no local save yet)."
		return
	var data: Dictionary = sav.load_game("slot_0")
	var completed: Array = data.get("completed_missions", [])
	_save_summary_label.text = "Save Slot 0: District=%s | Mohalla Trust=%.0f%% | Missions Done=%d" % [
		String(data.get("active_district", "varanasi")).capitalize(),
		float(data.get("mohalla_trust", 25.0)),
		completed.size(),
	]


func _refresh_ui_from_settings() -> void:
	var sm := _get_settings_mgr()
	if sm == null:
		return
	var preset := String(sm.get_value("graphics_preset", "Medium"))
	if _preset_opt != null:
		for i in range(_preset_opt.item_count):
			if _preset_opt.get_item_text(i) == preset:
				_preset_opt.select(i)
				break
	if _res_slider != null:
		var rs := float(sm.get_value("resolution_scale", 1.0))
		_res_slider.set_value_no_signal(rs)
		if _res_val != null:
			_res_val.text = "%d%%" % int(round(rs * 100.0))
	if _fullscreen_chk != null:
		_fullscreen_chk.set_pressed_no_signal(bool(sm.get_value("fullscreen", false)))
		_fullscreen_chk.visible = OS.has_feature("pc")
	if _fps_opt != null:
		var cap := int(sm.get_value("fps_cap", 60))
		var idx := [0, 30, 60, 120].find(cap)
		_fps_opt.select(maxi(0, idx))
	if _vsync_chk != null:
		_vsync_chk.set_pressed_no_signal(bool(sm.get_value("vsync", true)))
	if _shadows_chk != null:
		_shadows_chk.set_pressed_no_signal(bool(sm.get_value("shadows_enabled", true)))
	if _motion_blur_chk != null:
		_motion_blur_chk.set_pressed_no_signal(bool(sm.get_value("motion_blur", true)))
	if _brightness_slider != null:
		var br := float(sm.get_value("brightness", 1.0))
		_brightness_slider.set_value_no_signal(br)
		if _brightness_val != null:
			_brightness_val.text = "%d%%" % int(round(br * 100.0))

	if _master_slider != null: _master_slider.set_value_no_signal(float(sm.get_value("master_volume", 1.0)))
	if _music_slider != null: _music_slider.set_value_no_signal(float(sm.get_value("music_volume", 0.85)))
	if _vo_slider != null: _vo_slider.set_value_no_signal(float(sm.get_value("voice_over_volume", 1.0)))
	if _dialogue_slider != null: _dialogue_slider.set_value_no_signal(float(sm.get_value("dialogue_volume", 1.0)))
	if _sfx_slider != null: _sfx_slider.set_value_no_signal(float(sm.get_value("sfx_volume", 0.9)))
	if _ambience_slider != null: _ambience_slider.set_value_no_signal(float(sm.get_value("ambience_volume", 0.75)))
	if _mute_chk != null: _mute_chk.set_pressed_no_signal(bool(sm.get_value("master_mute", false)))

	var diff := String(sm.get_value("difficulty", "Normal"))
	if _difficulty_opt != null:
		for i in range(_difficulty_opt.item_count):
			if _difficulty_opt.get_item_text(i) == diff:
				_difficulty_opt.select(i)
				break
	if _sens_slider != null:
		var sv := float(sm.get_value("mouse_sensitivity", 0.0028))
		_sens_slider.set_value_no_signal(sv)
		if _sens_val != null:
			_sens_val.text = "%.4f" % sv
	if _invert_y_chk != null: _invert_y_chk.set_pressed_no_signal(bool(sm.get_value("invert_y", false)))
	if _aim_assist_chk != null: _aim_assist_chk.set_pressed_no_signal(bool(sm.get_value("aim_assist", true)))
	if _autosave_chk != null: _autosave_chk.set_pressed_no_signal(bool(sm.get_value("auto_save", true)))
	if _show_hud_chk != null: _show_hud_chk.set_pressed_no_signal(bool(sm.get_value("show_hud", true)))
	if _subtitles_chk != null: _subtitles_chk.set_pressed_no_signal(bool(sm.get_value("subtitles_enabled", true)))
	if _interact_assist_chk != null: _interact_assist_chk.set_pressed_no_signal(bool(sm.get_value("interaction_assist", true)))

	if _text_scale_slider != null:
		var ts := float(sm.get_value("text_scale", 1.0))
		_text_scale_slider.set_value_no_signal(ts)
		if _text_scale_val != null:
			_text_scale_val.text = "%d%%" % int(round(ts * 100.0))
	if _high_contrast_chk != null: _high_contrast_chk.set_pressed_no_signal(bool(sm.get_value("high_contrast", false)))
	if _reduced_shake_chk != null: _reduced_shake_chk.set_pressed_no_signal(bool(sm.get_value("reduced_camera_shake", false)))
	if _vibration_chk != null: _vibration_chk.set_pressed_no_signal(bool(sm.get_value("vibration_enabled", true)))
	var cm := String(sm.get_value("color_mode", "Standard"))
	if _color_mode_opt != null:
		for i in range(_color_mode_opt.item_count):
			if _color_mode_opt.get_item_text(i) == cm:
				_color_mode_opt.select(i)
				break

	if _touch_scale_slider != null: _touch_scale_slider.set_value_no_signal(float(sm.get_value("touch_scale", 1.0)))
	if _touch_opacity_slider != null: _touch_opacity_slider.set_value_no_signal(float(sm.get_value("touch_opacity", 0.85)))
	if _left_handed_chk != null: _left_handed_chk.set_pressed_no_signal(bool(sm.get_value("left_handed", false)))
	if _touch_sens_slider != null:
		var tsv := float(sm.get_value("touch_sensitivity", 0.005))
		_touch_sens_slider.set_value_no_signal(tsv)
		if _touch_sens_val != null:
			_touch_sens_val.text = "%.4f" % tsv
	if _deadzone_slider != null:
		var dz := float(sm.get_value("gamepad_deadzone", 0.15))
		_deadzone_slider.set_value_no_signal(dz)
		if _deadzone_val != null:
			_deadzone_val.text = "%.2f" % dz
	_refresh_keybind_labels()
	_refresh_gamepad_status()
	_refresh_save_summary()
