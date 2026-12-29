class_name WorldManager
extends Node3D
## Coordinates active district streaming/loading, player spawning, camera/touch binding,
## Mohalla Trust progression, navigation compass, interaction prompt, pause/settings sync,
## save/continue, and district travel between Varanasi, Lucknow, and Noida.

signal district_loaded(district_id: StringName)
signal mohalla_trust_changed(trust_percent: float)

@onready var _district_container: Node3D = %DistrictContainer
@onready var _enemy_container: Node3D = %EnemyContainer
@onready var _patrol_container: Node3D = %PatrolContainer
@onready var _mission_manager: MissionManager = %MissionManager
@onready var _wanted_system: WantedSystem = %WantedSystem
@onready var _atmosphere: AtmosphereController = %AtmosphereController
@onready var _tuntun: TuntunNPC = %Tuntun
@onready var _motorcycle: VehicleController = %DesiMotorcycle
@onready var _player: VeerjaalController = %Veerjaal
@onready var _sheru: SheruAI = %Sheru
@onready var _ped_manager: PedestrianManager = %PedestrianManager
@onready var _camera: ThirdPersonCamera = %ThirdPersonCamera
@onready var _touch_controls: TouchControls = %TouchControls
@onready var _hud_layer: CanvasLayer = %HUD
@onready var _pause_menu: PauseMenu = %PauseMenu
@onready var _district_label: Label = %DistrictLabel
@onready var _compass_label: Label = %CompassLabel
@onready var _mission_banner: Label = %MissionBannerLabel
@onready var _interact_prompt: Label = %InteractPromptLabel
@onready var _toast_label: Label = %ToastLabel
@onready var _wanted_label: Label = %WantedLabel
@onready var _speed_label: Label = %SpeedLabel
@onready var _speed_fill_bar: ProgressBar = %SpeedFillBar
@onready var _gear_label: Label = %GearLabel
@onready var _speedo_panel: Control = %SpeedometerPanel
@onready var _player_status_label: Label = %PlayerStatusLabel
@onready var _context_action_btn: Button = %ContextActionButton
@onready var _minimap: MinimapWidget = %MinimapWidget
@onready var _motion_blur_rect: ColorRect = %MotionBlurRect
@onready var _trust_bar: ProgressBar = %MohallaTrustBar
@onready var _health_bar: ProgressBar = %HealthBar
@onready var _flow_bar: ProgressBar = %FlowBar
@onready var _dor_cooldown_bar: ProgressBar = %DorCooldownBar
@onready var _dor_status_label: Label = %DorStatusLabel
@onready var _district_switch_row: HBoxContainer = %DistrictSwitchRow
@onready var _edit_hud_btn: Button = %EditHudButton
@onready var _toggle_touch_btn: Button = %ToggleTouchButton
@onready var _mood_btn: Button = %MoodButton
@onready var _save_btn: Button = %SaveButton
@onready var _pause_btn: Button = %PauseButton
@onready var _back_btn: Button = %BackToMenuButton

var active_district: DistrictBase = null
var mohalla_trust: float = 25.0
var kites_caught: int = 0
var _toast_timer: float = 0.0
var _tuntun_nearby: bool = false
var _extra_vehicle: VehicleController = null
var _motion_blur_enabled: bool = true


func _get_registry() -> Node:
	return get_node_or_null("/root/DistrictRegistry")


func _get_game_manager() -> Node:
	return get_node_or_null("/root/GameManager")


func _get_save_manager() -> Node:
	return get_node_or_null("/root/SaveManager")


func _get_settings_manager() -> Node:
	return get_node_or_null("/root/SettingsManager")


func save_current_state() -> bool:
	var sm := _get_save_manager()
	var reg := _get_registry()
	if sm == null:
		return false
	var data := {
		"schema_version": 1,
		"active_district": String(reg.active_district_id) if reg != null else "varanasi",
		"mohalla_trust": mohalla_trust,
		"completed_missions": _mission_manager.to_save_array() if _mission_manager != null else [],
		"active_mission_id": String(_mission_manager.active_mission_id) if _mission_manager != null else "",
		"player_health": _player.health.current_health if (_player != null and _player.health != null) else 100.0,
		"kites_caught": kites_caught,
		"mood_index": _atmosphere.current_mood_index if _atmosphere != null else 0,
	}
	var ok: bool = bool(sm.save_game(data))
	show_toast("Game Saved!" if ok else "Save Failed!")
	return ok


func show_toast(message: String, duration: float = 2.4) -> void:
	if _toast_label == null:
		return
	_toast_label.text = message
	_toast_label.visible = true
	_toast_timer = duration


func _play_ui_click() -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		am.play_sfx(&"ui_click")


func _update_speedometer(veh: VehicleController, kmh: float) -> void:
	var show_gauge := veh != null and veh.is_occupied
	if _speedo_panel != null:
		_speedo_panel.visible = show_gauge
	if _speed_label != null:
		_speed_label.text = "%.0f" % kmh if show_gauge else ""
	if _speed_fill_bar != null:
		_speed_fill_bar.value = clampf(kmh, 0.0, _speed_fill_bar.max_value) if show_gauge else 0.0
	if _gear_label != null and show_gauge:
		_gear_label.text = "GEAR: %s" % veh.get_gear_label()


func _ready() -> void:
	if _player != null and _camera != null:
		_player.set_camera_rig(_camera)
		_camera.set_follow_target(_player)
		if _minimap != null:
			_minimap.bind_player(_player, _camera)
		if _touch_controls != null:
			_touch_controls.bind_targets(_player, _camera)
			_touch_controls.interact_pressed.connect(_perform_interact)
			_touch_controls.brake_changed.connect(func(braking: bool) -> void:
				var veh := _find_occupied_vehicle()
				if veh != null:
					veh.set_touch_brake(braking)
			)
			_touch_controls.horn_pressed.connect(func() -> void:
				var veh := _find_occupied_vehicle()
				if veh != null:
					veh.honk_horn()
			)
	if _context_action_btn != null:
		_context_action_btn.pressed.connect(func() -> void:
			_play_ui_click()
			_perform_interact()
		)

	if _player != null and _player.health != null:
		_player.health.health_changed.connect(_on_health_changed)
		_on_health_changed(_player.health.current_health, _player.health.max_health)

	if _player != null and _player.flow != null:
		_player.flow.flow_changed.connect(_on_flow_changed)

	if _player != null and _player.dor != null:
		_player.dor.target_updated.connect(_on_dor_target_updated)
		_player.dor.cooldown_updated.connect(_on_dor_cooldown_updated)
		_player.dor.dor_attached.connect(func(_pos: Vector3) -> void:
			var am := get_node_or_null("/root/AudioManager")
			if am != null:
				am.play_sfx(&"dor_attach")
		)

	if _edit_hud_btn != null and _touch_controls != null:
		_edit_hud_btn.pressed.connect(func() -> void:
			_play_ui_click()
			if not _touch_controls.visible:
				_touch_controls.visible = true
			_touch_controls.set_edit_mode(not _touch_controls.is_edit_mode)
		)
	if _toggle_touch_btn != null and _touch_controls != null:
		_toggle_touch_btn.pressed.connect(func() -> void:
			_play_ui_click()
			_touch_controls.set_touch_visible(not _touch_controls.visible)
		)
	if _mood_btn != null and _atmosphere != null:
		_atmosphere.mood_changed.connect(func(mood_id: StringName, label: String) -> void:
			var short_lbl := label.split(" (")[0].replace("Evening Diya Festival", "Diya Fest").replace("Golden Hour", "Golden Hr").replace("Monsoon Night", "Monsoon").replace("Dawn Sunrise", "Sunrise")
			_mood_btn.text = short_lbl
			var am := get_node_or_null("/root/AudioManager")
			if am != null and mood_id == &"dusk_diya":
				am.play_sfx(&"diya_chime")
		)
		_mood_btn.pressed.connect(func() -> void:
			_play_ui_click()
			_atmosphere.cycle_next_mood()
			show_toast("Atmosphere: %s" % _atmosphere.get_current_mood_label())
		)
	if _save_btn != null:
		_save_btn.pressed.connect(func() -> void:
			_play_ui_click()
			save_current_state()
		)
	if _pause_btn != null:
		_pause_btn.pressed.connect(func() -> void:
			_play_ui_click()
			toggle_pause()
		)
	if _back_btn != null:
		_back_btn.pressed.connect(func() -> void:
			_play_ui_click()
			_on_back_pressed()
		)

	if _pause_menu != null:
		_pause_menu.restart_checkpoint_requested.connect(func() -> void:
			if _player != null:
				_player.respawn()
				show_toast("Respawned at Checkpoint")
		)
		_pause_menu.save_requested.connect(func() -> void:
			var ok := save_current_state()
			_pause_menu.set_status("Game Saved!" if ok else "Save Failed!")
		)
		_pause_menu.main_menu_requested.connect(_on_back_pressed)
		_pause_menu.open_hud_editor_requested.connect(func() -> void:
			if _touch_controls != null:
				_touch_controls.set_edit_mode(true)
		)

	if _tuntun != null:
		_tuntun.player_nearby_changed.connect(func(near: bool) -> void:
			_tuntun_nearby = near
			if near and _mission_banner != null and _mission_manager != null and _mission_manager.active_mission_id == &"":
				_mission_banner.text = "Press [F] to talk to Tuntun"
		)
		_tuntun.interacted.connect(func(_npc: TuntunNPC) -> void:
			if _mission_manager != null:
				var m := _mission_manager.start_next_mission()
				if m.is_empty() and _mission_banner != null:
					_mission_banner.text = "All Story & Boss Missions Complete! Thank you, Veerjaal!"
		)

	if _mission_manager != null:
		_mission_manager.mission_started.connect(func(m: Dictionary) -> void:
			if _mission_banner != null:
				_mission_banner.text = "%s: %s" % [m["title"], m["objective_text"]]
			if m.get("type") == &"defeat_boss" and _player != null:
				_spawn_boss_enemy(_player.global_position)
		)
		_mission_manager.objective_updated.connect(func(_id: StringName, text: String) -> void:
			if _mission_banner != null:
				_mission_banner.text = text
		)
		_mission_manager.mission_completed.connect(func(_id: StringName, reward: float) -> void:
			set_mohalla_trust(mohalla_trust + reward)
			var am := get_node_or_null("/root/AudioManager")
			if am != null:
				am.play_sfx(&"mission_complete")
			var cfg := _get_settings_manager()
			var auto_save_on: bool = true if cfg == null else bool(cfg.get_value("auto_save", true))
			if auto_save_on:
				save_current_state()
			if _mission_banner != null:
				_mission_banner.text = "Mission Complete! (+%.0f%% Mohalla Trust)%s" % [
					reward, " — Auto-Saved" if auto_save_on else ""
				]
		)

	if _wanted_system != null:
		_wanted_system.wanted_level_changed.connect(_on_wanted_level_changed)
	if _sheru != null:
		_sheru.collectible_spotted.connect(func(_pos: Vector3) -> void:
			show_toast("Sheru spotted a runaway kite nearby!", 2.6)
		)
	if _motorcycle != null:
		_motorcycle.speed_changed.connect(func(kmh: float) -> void:
			if _motorcycle.is_occupied:
				_update_speedometer(_motorcycle, kmh)
		)
		_motorcycle.driver_exited.connect(func(_v: VehicleController) -> void:
			_update_speedometer(null, 0.0)
		)

	var cfg_mgr := _get_settings_manager()
	if cfg_mgr != null and cfg_mgr.has_signal(&"settings_changed"):
		cfg_mgr.settings_changed.connect(_apply_user_settings)

	_build_district_switch_buttons()
	var reg := _get_registry()
	var gm := _get_game_manager()
	var start_id: StringName = reg.active_district_id if reg != null else &"varanasi"

	# Restore save if launched via Continue on Main Menu
	var loaded_hp: float = -1.0
	var loaded_mood: int = -1
	if gm != null and bool(gm.get("pending_load_save")):
		gm.pending_load_save = false
		var sm := _get_save_manager()
		if sm != null and bool(sm.has_save("slot_0")):
			var saved: Dictionary = sm.load_game("slot_0")
			start_id = StringName(saved.get("active_district", String(start_id)))
			mohalla_trust = float(saved.get("mohalla_trust", mohalla_trust))
			loaded_hp = float(saved.get("player_health", 100.0))
			kites_caught = maxi(0, int(saved.get("kites_caught", kites_caught)))
			loaded_mood = int(saved.get("mood_index", -1))
			if _mission_manager != null:
				_mission_manager.load_from_save(
					saved.get("completed_missions", []),
					String(saved.get("active_mission_id", ""))
				)
			show_toast("Save Restored (%s)" % String(start_id).capitalize())

	load_district(start_id)
	if loaded_mood >= 0 and _atmosphere != null:
		_atmosphere.apply_mood(loaded_mood)
	if loaded_hp > 0.0 and _player != null and _player.health != null:
		_player.health.current_health = clampf(loaded_hp, 1.0, _player.health.max_health)
		_on_health_changed(_player.health.current_health, _player.health.max_health)
	_apply_user_settings()
	var am_start := get_node_or_null("/root/AudioManager")
	if am_start != null:
		am_start.play_optional_ambience(&"city_ambience")


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and _toast_label != null:
			_toast_label.visible = false
	_check_runaway_kites()
	_update_compass_and_prompt()
	_update_motion_blur(delta)
	if _atmosphere != null:
		var raining := _atmosphere.is_raining()
		if _player != null:
			_player.set_wind_strength(_atmosphere.get_wind_strength())
		for node in get_tree().get_nodes_in_group(&"vehicles"):
			if node is VehicleController:
				(node as VehicleController).set_wet_road_spray(raining)


func _update_motion_blur(delta: float) -> void:
	if _motion_blur_rect == null or not _motion_blur_enabled:
		return
	var mat := _motion_blur_rect.material as ShaderMaterial
	if mat == null:
		return
	var spd_kmh := 0.0
	var veh := _find_occupied_vehicle()
	if veh != null:
		spd_kmh = Vector2(veh.velocity.x, veh.velocity.z).length() * 3.6
	elif _player != null:
		spd_kmh = _player.get_speed_kmh()
	var target_blur := clampf((spd_kmh - 24.0) / 56.0, 0.0, 0.85)
	var cur := float(mat.get_shader_parameter("blur_strength"))
	mat.set_shader_parameter("blur_strength", lerpf(cur, target_blur, clampf(8.0 * delta, 0.0, 1.0)))


func _check_runaway_kites() -> void:
	if _player == null or not is_inside_tree():
		return
	var ppos := _player.global_position + Vector3(0.0, 1.0, 0.0)
	for node in get_tree().get_nodes_in_group(&"patang_collectible"):
		if node is RunawayKite:
			var kite := node as RunawayKite
			if kite.try_collect(ppos):
				kites_caught += 1
				set_mohalla_trust(mohalla_trust + 5.0)
				if _player.flow != null:
					_player.flow.register_chain_action(&"kite_catch", 25.0)
				var am := get_node_or_null("/root/AudioManager")
				if am != null:
					am.play_sfx(&"kite_catch")
				show_toast("Runaway Kite Caught! (#%d) +5%% Trust" % kites_caught)


func _update_compass_and_prompt() -> void:
	if _player == null:
		return

	# Interaction prompt & dynamic vehicle context across any vehicle in group & Tuntun
	var cfg := _get_settings_manager()
	var show_assist: bool = true if cfg == null else bool(cfg.get_value("interaction_assist", true))
	var active_veh := _find_occupied_vehicle()
	var nearby_veh := _find_nearby_vehicle() if active_veh == null else null
	var prompt_text := ""
	var btn_text := ""
	var touch_short := ""
	if active_veh != null:
		prompt_text = "[F] Exit %s" % active_veh.name
		btn_text = "EXIT %s" % active_veh.name.to_upper()
		touch_short = "EXIT"
	elif nearby_veh != null:
		prompt_text = "[F] Drive %s" % nearby_veh.name
		btn_text = "ENTER %s" % nearby_veh.name.to_upper()
		touch_short = "ENTER"
	elif _tuntun_nearby:
		prompt_text = "[F] Talk to Tuntun"
		btn_text = "TALK: TUNTUN"
		touch_short = "TALK"
	if _interact_prompt != null:
		_interact_prompt.visible = show_assist and not prompt_text.is_empty()
		_interact_prompt.text = prompt_text
	if _context_action_btn != null:
		_context_action_btn.visible = show_assist and not btn_text.is_empty()
		_context_action_btn.text = btn_text
	if _touch_controls != null:
		_touch_controls.set_vehicle_context(nearby_veh != null, active_veh != null, touch_short)
	if _player_status_label != null:
		if active_veh != null:
			_player_status_label.text = "STATUS: DRIVING"
		elif _player.dor != null and _player.dor.is_swinging:
			_player_status_label.text = "STATUS: DOR SWING"
		elif _player.is_crouching:
			_player_status_label.text = "STATUS: CROUCH"
		elif _player.get_speed_kmh() > 26.0:
			_player_status_label.text = "STATUS: SPRINT"
		elif not _player.is_on_floor():
			_player_status_label.text = "STATUS: AIRBORNE"
		else:
			_player_status_label.text = "STATUS: ON FOOT"

	# Navigation compass toward active objective or Tuntun
	if _compass_label == null:
		return
	var target_node: Node3D = null
	var target_name := "Tuntun"
	if _mission_manager != null and _mission_manager.active_mission_id != &"" and _enemy_container != null:
		for child in _enemy_container.get_children():
			if child is EnemyAI and not (child as EnemyAI).is_defeated():
				target_node = child as Node3D
				target_name = "Threat"
				break
	if target_node == null and _tuntun != null:
		target_node = _tuntun
		target_name = "Tuntun"
	if target_node != null:
		var delta_v := target_node.global_position - _player.global_position
		var dist := Vector2(delta_v.x, delta_v.z).length()
		var dir_str := _cardinal_from_vec(delta_v)
		_compass_label.text = "NAV: %s %.0fm — %s" % [dir_str, dist, target_name]
	else:
		_compass_label.text = "NAV: Explore District"


func _cardinal_from_vec(v: Vector3) -> String:
	var angle_deg := rad_to_deg(atan2(v.x, -v.z))
	if angle_deg < 0.0:
		angle_deg += 360.0
	var dirs: Array[String] = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
	var idx := int(round(angle_deg / 45.0)) % 8
	return dirs[idx]


func _apply_user_settings() -> void:
	var cfg := _get_settings_manager()
	if cfg == null:
		return
	if _hud_layer != null:
		_hud_layer.visible = bool(cfg.get_value("show_hud", true))
	_motion_blur_enabled = bool(cfg.get_value("motion_blur", true))
	if _motion_blur_rect != null:
		_motion_blur_rect.visible = _motion_blur_enabled
	var tscale := float(cfg.get_value("text_scale", 1.0))
	if _mission_banner != null:
		_mission_banner.add_theme_font_size_override(&"font_size", int(round(15.0 * tscale)))
	if _interact_prompt != null:
		_interact_prompt.add_theme_font_size_override(&"font_size", int(round(17.0 * tscale)))
	if active_district != null:
		cfg.apply_to_scene(active_district)
	if _camera != null:
		cfg.apply_to_scene(_camera)
	if _atmosphere != null:
		_atmosphere.apply_graphics_quality(cfg)


func toggle_pause() -> void:
	if _pause_menu == null:
		return
	if _pause_menu.visible:
		if _pause_menu.is_settings_open():
			_pause_menu.close_settings_if_open()
			return
		_pause_menu.close_pause()
	else:
		_pause_menu.open_pause()


func load_district(district_id: StringName) -> bool:
	var reg := _get_registry()
	if reg == null:
		return false
	var info: Dictionary = reg.get_district(district_id)
	if info.is_empty():
		push_error("WorldManager: Unknown district '%s'" % String(district_id))
		return false

	var scene_path: String = info.get("scene_path", "")
	if not ResourceLoader.exists(scene_path):
		push_error("WorldManager: Missing district scene '%s'" % scene_path)
		return false

	for child in _district_container.get_children():
		child.queue_free()

	var packed := load(scene_path) as PackedScene
	if packed == null:
		return false

	var instance := packed.instantiate() as DistrictBase
	if instance == null:
		push_error("WorldManager: District root must extend DistrictBase (%s)" % scene_path)
		return false

	_district_container.add_child(instance)
	active_district = instance
	reg.set_active_district(district_id)

	if _player != null:
		var spawn_pos := instance.get_spawn_position()
		_player.global_position = spawn_pos
		_player.set_spawn_point(spawn_pos)
		_player.velocity = Vector3.ZERO
		if _sheru != null:
			_sheru.global_position = spawn_pos + Vector3(1.8, 0.2, 1.8)
			_sheru.set_follow_target(_player)
		if _tuntun != null:
			_tuntun.global_position = spawn_pos + Vector3(-2.5, 0.1, -2.5)
		if _motorcycle != null:
			_motorcycle.global_position = spawn_pos + Vector3(3.5, 0.3, 2.0)
		_spawn_district_extra_vehicle(district_id, spawn_pos)
		if _ped_manager != null:
			_ped_manager.spawn_capped_citizens(_district_container, spawn_pos + Vector3(0.0, 0.0, -8.0), 4)
		_spawn_district_enemies(spawn_pos)
	if _camera != null and _player != null:
		_camera.set_follow_target(_player)
	if _minimap != null and _player != null:
		_minimap.bind_player(_player, _camera)

	if _district_label != null:
		_district_label.text = "%s — %s" % [info["display_name"], info["subtitle"]]

	set_mohalla_trust(mohalla_trust)
	var cfg := _get_settings_manager()
	if _atmosphere != null:
		_atmosphere.bind_district(instance, _player)
		if cfg != null:
			_atmosphere.apply_graphics_quality(cfg)
	if cfg != null:
		cfg.apply_to_scene(instance)
		if _camera != null:
			cfg.apply_to_scene(_camera)
	district_loaded.emit(district_id)
	return true


func set_mohalla_trust(percent: float) -> void:
	mohalla_trust = clampf(percent, 0.0, 100.0)
	if _trust_bar != null:
		_trust_bar.value = mohalla_trust
	if active_district != null:
		active_district.apply_mohalla_trust(mohalla_trust / 100.0)
	mohalla_trust_changed.emit(mohalla_trust)


func _spawn_district_enemies(spawn_pos: Vector3) -> void:
	if _enemy_container == null:
		return
	for child in _enemy_container.get_children():
		child.queue_free()

	var brawler_scene := load("res://scenes/enemies/EnemyBrawler.tscn") as PackedScene
	var enforcer_scene := load("res://scenes/enemies/EnemyEnforcer.tscn") as PackedScene
	if brawler_scene != null:
		var brawler := brawler_scene.instantiate() as EnemyAI
		if brawler != null:
			_enemy_container.add_child(brawler)
			brawler.global_position = spawn_pos + Vector3(4.0, 0.2, -5.0)
			brawler.defeated.connect(func(_e: EnemyAI) -> void:
				set_mohalla_trust(mohalla_trust + 15.0)
				if _mission_manager != null:
					_mission_manager.register_enemy_defeated(false)
			)
	if enforcer_scene != null:
		var enforcer := enforcer_scene.instantiate() as EnemyAI
		if enforcer != null:
			_enemy_container.add_child(enforcer)
			enforcer.global_position = spawn_pos + Vector3(-5.0, 0.2, -9.0)
			enforcer.defeated.connect(func(_e: EnemyAI) -> void:
				set_mohalla_trust(mohalla_trust + 20.0)
				if _mission_manager != null:
					_mission_manager.register_enemy_defeated(false)
			)


func _spawn_boss_enemy(spawn_pos: Vector3) -> void:
	if _enemy_container == null:
		return
	var boss_scene := load("res://scenes/enemies/EnemyBossKaalNet.tscn") as PackedScene
	if boss_scene == null:
		return
	var boss := boss_scene.instantiate() as EnemyAI
	if boss != null:
		_enemy_container.add_child(boss)
		boss.global_position = spawn_pos + Vector3(0.0, 0.3, -12.0)
		boss.defeated.connect(func(_e: EnemyAI) -> void:
			set_mohalla_trust(mohalla_trust + 35.0)
			if _mission_manager != null:
				_mission_manager.register_enemy_defeated(true)
		)
		show_toast("WARNING: Kaal-Net Boss Arrived!", 3.2)


func _spawn_district_extra_vehicle(district_id: StringName, spawn_pos: Vector3) -> void:
	if _extra_vehicle != null and is_instance_valid(_extra_vehicle):
		_extra_vehicle.queue_free()
		_extra_vehicle = null
	var scene_path := "res://scenes/vehicles/DesiCompactCar.tscn"
	if district_id in [&"noida", &"industrial"]:
		scene_path = "res://scenes/vehicles/DesiSUV.tscn"
	var packed := load(scene_path) as PackedScene
	if packed == null:
		return
	var veh := packed.instantiate() as VehicleController
	if veh != null:
		add_child(veh)
		veh.global_position = spawn_pos + Vector3(-6.0, 0.35, 3.0)
		veh.speed_changed.connect(func(kmh: float) -> void:
			if veh.is_occupied:
				_update_speedometer(veh, kmh)
		)
		veh.driver_exited.connect(func(_v: VehicleController) -> void:
			_update_speedometer(null, 0.0)
		)
		_extra_vehicle = veh


func _find_occupied_vehicle() -> VehicleController:
	if not is_inside_tree():
		return null
	for node in get_tree().get_nodes_in_group(&"vehicles"):
		if node is VehicleController and (node as VehicleController).is_occupied:
			return node as VehicleController
	return null


func _find_nearby_vehicle() -> VehicleController:
	if _player == null or not is_inside_tree():
		return null
	for node in get_tree().get_nodes_in_group(&"vehicles"):
		if node is VehicleController and (node as VehicleController).can_enter(_player):
			return node as VehicleController
	return null


func _build_district_switch_buttons() -> void:
	var reg := _get_registry()
	if _district_switch_row == null or reg == null:
		return
	for child in _district_switch_row.get_children():
		child.queue_free()
	for info in reg.get_all_districts():
		if not bool(info.get("unlocked", false)):
			continue
		var btn := Button.new()
		btn.text = String(info["display_name"]).replace("-Inspired District", "").replace(" District", "")
		btn.add_theme_font_size_override(&"font_size", 12)
		var did: StringName = info["id"]
		btn.pressed.connect(func() -> void:
			_play_ui_click()
			var r := _get_registry()
			var gm := _get_game_manager()
			if r != null and gm != null and did != r.active_district_id:
				r.set_active_district(did)
				gm.request_scene_with_loading(gm.WORLD_SCENE_PATH)
		)
		_district_switch_row.add_child(btn)


func _on_health_changed(current: float, maximum: float) -> void:
	if _health_bar != null:
		_health_bar.max_value = maximum
		_health_bar.value = current


func _on_flow_changed(meter: float, combo: int, golden_active: bool) -> void:
	if _flow_bar != null:
		_flow_bar.value = meter
	if _dor_status_label != null and combo > 0:
		_dor_status_label.text = "Flow x%d %s" % [combo, "(GOLDEN)" if golden_active else ""]


func _on_dor_target_updated(has_valid: bool, _pos: Vector3) -> void:
	if _dor_status_label != null and (_player == null or _player.flow == null or _player.flow.combo_count == 0):
		_dor_status_label.text = "Dor: [E/RMB] Ready" if has_valid else "Dor: Aim"


func _on_dor_cooldown_updated(remaining: float, total: float) -> void:
	if _dor_cooldown_bar == null:
		return
	var ready_ratio := 1.0 if total <= 0.001 else clampf(1.0 - (remaining / total), 0.0, 1.0)
	_dor_cooldown_bar.value = ready_ratio * 100.0


func _perform_interact() -> void:
	var occupied := _find_occupied_vehicle()
	if occupied != null:
		occupied.exit_vehicle()
		return
	var nearby := _find_nearby_vehicle()
	if nearby != null and _player != null:
		nearby.enter_vehicle(_player, _camera)
		return
	if _tuntun != null and _tuntun_nearby:
		_tuntun.trigger_interact()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause"):
		toggle_pause()
		return
	if event.is_action_pressed(&"interact"):
		_perform_interact()


func _on_wanted_level_changed(level: int, label_text: String) -> void:
	if _wanted_label != null:
		_wanted_label.text = label_text
	if _patrol_container == null:
		return
	for child in _patrol_container.get_children():
		child.queue_free()
	if level <= 0 or _player == null:
		return
	var patrol_scene := load("res://scenes/police/FictionalPatrolUnit.tscn") as PackedScene
	if patrol_scene == null:
		return
	var count := mini(level, _wanted_system.max_patrol_units)
	for i in range(count):
		var unit := patrol_scene.instantiate() as FictionalPatrolUnit
		if unit != null:
			_patrol_container.add_child(unit)
			unit.global_position = _player.global_position + Vector3(12.0 + float(i) * 3.0, 0.4, 8.0)
			unit.set_wanted_context(_player, level)


func _exit_tree() -> void:
	if _ped_manager != null:
		_ped_manager.release_pool()


func _on_back_pressed() -> void:
	get_tree().paused = false
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method(&"stop_all_world_loops"):
		am.call(&"set_world_paused", false)
		am.call(&"stop_all_world_loops")
	if _camera != null:
		_camera.set_mouse_capture(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://scenes/main/Main.tscn")
