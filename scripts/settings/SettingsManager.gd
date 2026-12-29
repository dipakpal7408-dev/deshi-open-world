extends Node
## Centralized settings, accessibility, audio, graphics, controls, and key-remapping manager.
## Persists validated JSON to user://settings.json with schema versioning, atomic write, and .bak recovery.
## Every setting here is wired to a real Godot API or gameplay parameter (no fake controls).

signal settings_changed
signal gamepad_connection_changed(device: int, connected: bool, device_name: String)

const SETTINGS_SCHEMA_VERSION: int = 1
const SETTINGS_PATH: String = "user://settings.json"
const SETTINGS_BACKUP_PATH: String = "user://settings.json.bak"

const GRAPHICS_PRESETS: Array[String] = ["Low", "Medium", "High", "Ultra"]
const DIFFICULTIES: Array[String] = ["Easy", "Normal", "Hard"]
const FPS_CAP_OPTIONS: Array[int] = [0, 30, 60, 120]
const COLOR_MODES: Array[String] = ["Standard", "Deuteranopia", "Protanopia", "Tritanopia"]

const REMAPPABLE_ACTIONS: Array[StringName] = [
	&"move_forward",
	&"move_backward",
	&"move_left",
	&"move_right",
	&"jump",
	&"sprint",
	&"crouch",
	&"dor_grapple",
	&"patang_glide",
	&"attack",
	&"dodge",
	&"interact",
	&"horn",
	&"camera_aim",
]

const AUDIO_BUS_SETTING_MAP: Dictionary = {
	"master_volume": &"Master",
	"music_volume": &"Music",
	"voice_over_volume": &"VoiceOver",
	"dialogue_volume": &"Dialogue",
	"sfx_volume": &"SFX",
	"ambience_volume": &"Ambience",
}

var settings: Dictionary = {}
var _default_action_keycodes: Dictionary = {}
var connected_gamepad_name: String = ""


func _ready() -> void:
	_capture_default_keybinds()
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	_refresh_connected_gamepad()
	load_settings()
	apply_global_settings()


func _capture_default_keybinds() -> void:
	_default_action_keycodes.clear()
	for action in REMAPPABLE_ACTIONS:
		if not InputMap.has_action(action):
			continue
		for ev in InputMap.action_get_events(action):
			if ev is InputEventKey:
				_default_action_keycodes[String(action)] = int((ev as InputEventKey).keycode)
				break


func create_default_settings() -> Dictionary:
	return {
		"schema_version": SETTINGS_SCHEMA_VERSION,
		# Graphics
		"graphics_preset": "Medium",
		"resolution_scale": 0.85,
		"fullscreen": false,
		"fps_cap": 60,
		"vsync": true,
		"shadows_enabled": true,
		"shadow_distance": 45.0,
		"view_distance": 185.0,
		"particle_quality": 0.8,
		"volumetric_shafts": true,
		"wet_reflections": true,
		"glow_enabled": true,
		"occlusion_culling": true,
		"brightness": 1.0,
		"motion_blur": true,
		# Audio
		"master_volume": 1.0,
		"music_volume": 0.85,
		"voice_over_volume": 1.0,
		"dialogue_volume": 1.0,
		"sfx_volume": 0.9,
		"ambience_volume": 0.75,
		"master_mute": false,
		# Gameplay
		"difficulty": "Normal",
		"mouse_sensitivity": 0.0028,
		"touch_sensitivity": 0.005,
		"invert_y": false,
		"aim_assist": true,
		"auto_save": true,
		"show_hud": true,
		"subtitles_enabled": true,
		"interaction_assist": true,
		# Accessibility
		"text_scale": 1.0,
		"high_contrast": false,
		"reduced_camera_shake": false,
		"vibration_enabled": true,
		"color_mode": "Standard",
		# Controls
		"touch_scale": 1.0,
		"touch_opacity": 0.85,
		"left_handed": false,
		"gamepad_deadzone": 0.15,
		"custom_hud_offsets": {},
		"keybinds": _default_action_keycodes.duplicate(),
	}


func validate_settings_dict(raw: Variant) -> Dictionary:
	if not (raw is Dictionary):
		return {}
	var d := (raw as Dictionary).duplicate(true)
	if not d.has("schema_version") or int(d.get("schema_version", -1)) == 0:
		# Backward-compatible migration from legacy unversioned settings
		d["schema_version"] = SETTINGS_SCHEMA_VERSION
	if int(d.get("schema_version", -1)) != SETTINGS_SCHEMA_VERSION:
		return {}

	var out := create_default_settings()

	var preset := String(d.get("graphics_preset", out["graphics_preset"]))
	if preset in GRAPHICS_PRESETS:
		out["graphics_preset"] = preset
	out["resolution_scale"] = clampf(float(d.get("resolution_scale", 1.0)), 0.5, 1.0)
	out["fullscreen"] = bool(d.get("fullscreen", false))
	var fps_val := int(d.get("fps_cap", 60))
	out["fps_cap"] = fps_val if fps_val in FPS_CAP_OPTIONS else 60
	out["vsync"] = bool(d.get("vsync", true))
	out["shadows_enabled"] = bool(d.get("shadows_enabled", true))
	out["shadow_distance"] = clampf(float(d.get("shadow_distance", out["shadow_distance"])), 0.0, 160.0)
	out["view_distance"] = clampf(float(d.get("view_distance", out["view_distance"])), 80.0, 500.0)
	out["particle_quality"] = clampf(float(d.get("particle_quality", out["particle_quality"])), 0.2, 1.0)
	out["volumetric_shafts"] = bool(d.get("volumetric_shafts", out["volumetric_shafts"]))
	out["wet_reflections"] = bool(d.get("wet_reflections", out["wet_reflections"]))
	out["glow_enabled"] = bool(d.get("glow_enabled", out["glow_enabled"]))
	out["occlusion_culling"] = bool(d.get("occlusion_culling", out["occlusion_culling"]))
	out["brightness"] = clampf(float(d.get("brightness", 1.0)), 0.5, 1.5)
	out["motion_blur"] = bool(d.get("motion_blur", true))

	for key in AUDIO_BUS_SETTING_MAP.keys():
		out[key] = clampf(float(d.get(key, out[key])), 0.0, 1.0)
	out["master_mute"] = bool(d.get("master_mute", false))

	var diff := String(d.get("difficulty", out["difficulty"]))
	if diff in DIFFICULTIES:
		out["difficulty"] = diff
	out["mouse_sensitivity"] = clampf(float(d.get("mouse_sensitivity", 0.0028)), 0.0005, 0.01)
	out["touch_sensitivity"] = clampf(float(d.get("touch_sensitivity", 0.005)), 0.001, 0.015)
	out["invert_y"] = bool(d.get("invert_y", false))
	out["aim_assist"] = bool(d.get("aim_assist", true))
	out["auto_save"] = bool(d.get("auto_save", true))
	out["show_hud"] = bool(d.get("show_hud", true))
	out["subtitles_enabled"] = bool(d.get("subtitles_enabled", true))
	out["interaction_assist"] = bool(d.get("interaction_assist", true))

	out["text_scale"] = clampf(float(d.get("text_scale", 1.0)), 0.85, 1.4)
	out["high_contrast"] = bool(d.get("high_contrast", false))
	out["reduced_camera_shake"] = bool(d.get("reduced_camera_shake", false))
	out["vibration_enabled"] = bool(d.get("vibration_enabled", true))
	var cm := String(d.get("color_mode", "Standard"))
	if cm in COLOR_MODES:
		out["color_mode"] = cm

	out["touch_scale"] = clampf(float(d.get("touch_scale", 1.0)), 0.75, 1.35)
	out["touch_opacity"] = clampf(float(d.get("touch_opacity", 0.85)), 0.3, 1.0)
	out["left_handed"] = bool(d.get("left_handed", false))
	out["gamepad_deadzone"] = clampf(float(d.get("gamepad_deadzone", 0.15)), 0.05, 0.45)

	var clean_hud: Dictionary = {}
	var raw_hud: Variant = d.get("custom_hud_offsets", {})
	if raw_hud is Dictionary:
		for k in (raw_hud as Dictionary).keys():
			var v: Variant = raw_hud[k]
			if v is Array and (v as Array).size() == 2:
				clean_hud[String(k)] = [clampf(float(v[0]), -600.0, 600.0), clampf(float(v[1]), -400.0, 400.0)]
	out["custom_hud_offsets"] = clean_hud

	var valid_binds: Dictionary = _default_action_keycodes.duplicate()
	var raw_binds: Variant = d.get("keybinds", {})
	if raw_binds is Dictionary:
		for act_key in (raw_binds as Dictionary).keys():
			var act_name := StringName(act_key)
			if act_name in REMAPPABLE_ACTIONS:
				var kc := int(raw_binds[act_key])
				if kc > 0:
					valid_binds[String(act_name)] = kc
	out["keybinds"] = valid_binds
	return out


func load_settings(path: String = SETTINGS_PATH) -> Dictionary:
	var backup_path := path + ".bak"
	var tmp_path := path + ".tmp"
	if FileAccess.file_exists(tmp_path):
		DirAccess.remove_absolute(tmp_path)
	var recovered_from_bak := false
	for candidate in [path, backup_path]:
		if not FileAccess.file_exists(candidate):
			continue
		var f := FileAccess.open(candidate, FileAccess.READ)
		if f == null:
			continue
		var text := f.get_as_text()
		f.close()
		var parsed: Variant = JSON.parse_string(text)
		var validated := validate_settings_dict(parsed)
		if not validated.is_empty():
			settings = validated
			if candidate == backup_path:
				recovered_from_bak = true
			if recovered_from_bak:
				var gm := get_node_or_null("/root/GameManager")
				if gm != null and gm.has_method(&"log_event"):
					gm.call(&"log_event", &"warn", "SettingsManager", "Recovered settings from backup (.bak).")
				save_settings(path)
			return settings
	settings = create_default_settings()
	return settings


func save_settings(path: String = SETTINGS_PATH) -> bool:
	var validated := validate_settings_dict(settings)
	if validated.is_empty():
		return false
	settings = validated
	var backup_path := path + ".bak"
	var tmp_path := path + ".tmp"
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(path, backup_path)
	var f := FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(settings, "\t"))
	f.flush()
	f.close()
	var err := DirAccess.rename_absolute(tmp_path, path)
	return err == OK


func get_value(key: String, default_value: Variant = null) -> Variant:
	return settings.get(key, default_value)


func set_value(key: String, value: Variant, auto_persist: bool = true) -> void:
	settings[key] = value
	if key == "graphics_preset":
		_apply_preset_values(String(value))
	settings = validate_settings_dict(settings)
	if settings.is_empty():
		settings = create_default_settings()
	apply_global_settings()
	if auto_persist:
		save_settings()
	settings_changed.emit()


func _apply_preset_values(preset: String) -> void:
	match preset:
		"Low":
			settings["resolution_scale"] = 0.7
			settings["shadows_enabled"] = false
			settings["shadow_distance"] = 0.0
			settings["view_distance"] = 115.0
			settings["particle_quality"] = 0.45
			settings["volumetric_shafts"] = false
			settings["wet_reflections"] = false
			settings["glow_enabled"] = false
			settings["occlusion_culling"] = false
			settings["motion_blur"] = false
			settings["fps_cap"] = 30
		"Medium":
			settings["resolution_scale"] = 0.85
			settings["shadows_enabled"] = true
			settings["shadow_distance"] = 45.0
			settings["view_distance"] = 185.0
			settings["particle_quality"] = 0.8
			settings["volumetric_shafts"] = true
			settings["wet_reflections"] = true
			settings["glow_enabled"] = true
			settings["occlusion_culling"] = true
			settings["motion_blur"] = true
			settings["fps_cap"] = 60
		"High":
			settings["resolution_scale"] = 1.0
			settings["shadows_enabled"] = true
			settings["shadow_distance"] = 90.0
			settings["view_distance"] = 290.0
			settings["particle_quality"] = 1.0
			settings["volumetric_shafts"] = true
			settings["wet_reflections"] = true
			settings["glow_enabled"] = true
			settings["occlusion_culling"] = true
			settings["motion_blur"] = true
			settings["fps_cap"] = 60
		"Ultra":
			settings["resolution_scale"] = 1.0
			settings["shadows_enabled"] = true
			settings["shadow_distance"] = 130.0
			settings["view_distance"] = 380.0
			settings["particle_quality"] = 1.0
			settings["volumetric_shafts"] = true
			settings["wet_reflections"] = true
			settings["glow_enabled"] = true
			settings["occlusion_culling"] = true
			settings["motion_blur"] = true
			settings["fps_cap"] = 120


func set_action_keycode(action: StringName, keycode: int, auto_persist: bool = true) -> bool:
	if not (action in REMAPPABLE_ACTIONS) or keycode <= 0 or not InputMap.has_action(action):
		return false
	# Remove existing keyboard bindings while preserving mouse and gamepad events
	var preserved: Array[InputEvent] = []
	for ev in InputMap.action_get_events(action):
		if not (ev is InputEventKey):
			preserved.append(ev)
	InputMap.action_erase_events(action)
	var new_key := InputEventKey.new()
	new_key.keycode = keycode as Key
	InputMap.action_add_event(action, new_key)
	for ev in preserved:
		InputMap.action_add_event(action, ev)

	var binds: Dictionary = settings.get("keybinds", {})
	binds[String(action)] = keycode
	settings["keybinds"] = binds
	if auto_persist:
		save_settings()
	settings_changed.emit()
	return true


func get_action_key_label(action: StringName) -> String:
	var binds: Dictionary = settings.get("keybinds", {})
	var kc := int(binds.get(String(action), 0))
	if kc > 0:
		return OS.get_keycode_string(kc as Key)
	return "Unbound"


func restore_defaults(auto_persist: bool = true) -> void:
	settings = create_default_settings()
	for action_str in _default_action_keycodes.keys():
		var action := StringName(action_str)
		var kc := int(_default_action_keycodes[action_str])
		set_action_keycode(action, kc, false)
	apply_global_settings()
	if auto_persist:
		save_settings()
	settings_changed.emit()


func apply_global_settings() -> void:
	if settings.is_empty():
		settings = create_default_settings()

	# Audio buses
	for setting_key in AUDIO_BUS_SETTING_MAP.keys():
		var bus_name: StringName = AUDIO_BUS_SETTING_MAP[setting_key]
		var idx := AudioServer.get_bus_index(bus_name)
		if idx != -1:
			var linear := clampf(float(settings.get(setting_key, 1.0)), 0.0, 1.0)
			AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(linear, 0.0001)))
			if idx == 0:
				AudioServer.set_bus_mute(0, bool(settings.get("master_mute", false)) or linear <= 0.001)

	# FPS cap
	Engine.max_fps = int(settings.get("fps_cap", 60))

	# Display settings (skip window mode mutations in headless/dummy mode)
	if DisplayServer.get_name() != "headless":
		var want_vsync := bool(settings.get("vsync", true))
		DisplayServer.window_set_vsync_mode(
			DisplayServer.VSYNC_ENABLED if want_vsync else DisplayServer.VSYNC_DISABLED
		)
		if OS.has_feature("pc"):
			var want_fs := bool(settings.get("fullscreen", false))
			var target_mode := DisplayServer.WINDOW_MODE_FULLSCREEN if want_fs else DisplayServer.WINDOW_MODE_WINDOWED
			if DisplayServer.window_get_mode() != target_mode:
				DisplayServer.window_set_mode(target_mode)

	# Viewport 3D scaling & occlusion culling
	var vp := get_viewport()
	if vp != null:
		vp.scaling_3d_scale = clampf(float(settings.get("resolution_scale", 1.0)), 0.5, 1.0)
		vp.use_occlusion_culling = bool(settings.get("occlusion_culling", true))

	# Reflection shader budget scaling
	StylizedMaterialKit.set_reflections_enabled(bool(settings.get("wet_reflections", true)))

	# Gamepad deadzone on movement actions
	var dz := clampf(float(settings.get("gamepad_deadzone", 0.15)), 0.05, 0.45)
	for move_act in [&"move_forward", &"move_backward", &"move_left", &"move_right"]:
		if InputMap.has_action(move_act):
			InputMap.action_set_deadzone(move_act, dz)

	# Apply saved keybinds
	var binds: Dictionary = settings.get("keybinds", {})
	for act_str in binds.keys():
		var act := StringName(act_str)
		var kc := int(binds[act_str])
		if act in REMAPPABLE_ACTIONS and kc > 0 and InputMap.has_action(act):
			var preserved: Array[InputEvent] = []
			for ev in InputMap.action_get_events(act):
				if not (ev is InputEventKey):
					preserved.append(ev)
			InputMap.action_erase_events(act)
			var key_ev := InputEventKey.new()
			key_ev.keycode = kc as Key
			InputMap.action_add_event(act, key_ev)
			for ev in preserved:
				InputMap.action_add_event(act, ev)


func apply_to_scene(root_node: Node) -> void:
	if root_node == null:
		return
	var shadows_on := bool(settings.get("shadows_enabled", true))
	var shadow_dist := clampf(float(settings.get("shadow_distance", 45.0)), 0.0, 160.0)
	var view_dist := clampf(float(settings.get("view_distance", 185.0)), 80.0, 500.0)
	var glow_on := bool(settings.get("glow_enabled", true))
	var preset := String(settings.get("graphics_preset", "Medium"))
	var brightness := clampf(float(settings.get("brightness", 1.0)), 0.5, 1.5)
	var color_mode := String(settings.get("color_mode", "Standard"))
	var contrast := 1.15 if bool(settings.get("high_contrast", false)) else 1.0
	var sat := 1.0
	match color_mode:
		"Deuteranopia":
			sat = 1.25
		"Protanopia":
			sat = 1.2
		"Tritanopia":
			sat = 1.18

	_apply_scene_recursive(root_node, shadows_on, shadow_dist, view_dist, glow_on, preset, brightness, contrast, sat)


func _apply_scene_recursive(node: Node, shadows_on: bool, shadow_dist: float, view_dist: float, glow_on: bool, preset: String, brightness: float, contrast: float, sat: float) -> void:
	if node is DirectionalLight3D:
		var dl := node as DirectionalLight3D
		dl.shadow_enabled = shadows_on
		dl.directional_shadow_max_distance = shadow_dist
		if preset in ["High", "Ultra"]:
			dl.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		else:
			dl.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	elif node is Camera3D:
		(node as Camera3D).far = view_dist
	elif node is WorldEnvironment:
		var env := (node as WorldEnvironment).environment
		if env != null:
			env.glow_enabled = glow_on
			env.adjustment_enabled = true
			env.adjustment_brightness = brightness
			env.adjustment_contrast = contrast
			env.adjustment_saturation = sat
	for child in node.get_children():
		_apply_scene_recursive(child, shadows_on, shadow_dist, view_dist, glow_on, preset, brightness, contrast, sat)


func get_difficulty_damage_multiplier() -> float:
	match String(settings.get("difficulty", "Normal")):
		"Easy":
			return 0.65
		"Hard":
			return 1.45
		_:
			return 1.0


func trigger_vibration(duration_ms: int = 40) -> void:
	if bool(settings.get("vibration_enabled", true)) and DisplayServer.is_touchscreen_available():
		Input.vibrate_handheld(duration_ms)


func get_connected_gamepad_status() -> String:
	if connected_gamepad_name.is_empty():
		return "No Gamepad Detected"
	return "Gamepad Connected: %s" % connected_gamepad_name


func _refresh_connected_gamepad() -> void:
	var pads := Input.get_connected_joypads()
	if pads.is_empty():
		connected_gamepad_name = ""
	else:
		connected_gamepad_name = Input.get_joy_name(pads[0])


func _on_joy_connection_changed(device: int, connected: bool) -> void:
	_refresh_connected_gamepad()
	var dname := Input.get_joy_name(device) if connected else ""
	gamepad_connection_changed.emit(device, connected, dname)
