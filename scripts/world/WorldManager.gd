class_name WorldManager
extends Node3D
## Coordinates active district streaming/loading, player spawning, camera/touch binding,
## Mohalla Trust progression, and district travel between Varanasi, Lucknow, and Noida.

signal district_loaded(district_id: StringName)
signal mohalla_trust_changed(trust_percent: float)

@onready var _district_container: Node3D = %DistrictContainer
@onready var _enemy_container: Node3D = %EnemyContainer
@onready var _patrol_container: Node3D = %PatrolContainer
@onready var _mission_manager: MissionManager = %MissionManager
@onready var _wanted_system: WantedSystem = %WantedSystem
@onready var _tuntun: TuntunNPC = %Tuntun
@onready var _motorcycle: VehicleController = %DesiMotorcycle
@onready var _player: VeerjaalController = %Veerjaal
@onready var _sheru: SheruAI = %Sheru
@onready var _ped_manager: PedestrianManager = %PedestrianManager
@onready var _camera: ThirdPersonCamera = %ThirdPersonCamera
@onready var _touch_controls: TouchControls = %TouchControls
@onready var _district_label: Label = %DistrictLabel
@onready var _mission_banner: Label = %MissionBannerLabel
@onready var _wanted_label: Label = %WantedLabel
@onready var _speed_label: Label = %SpeedLabel
@onready var _trust_bar: ProgressBar = %MohallaTrustBar
@onready var _health_bar: ProgressBar = %HealthBar
@onready var _flow_bar: ProgressBar = %FlowBar
@onready var _dor_status_label: Label = %DorStatusLabel
@onready var _district_switch_row: HBoxContainer = %DistrictSwitchRow
@onready var _toggle_touch_btn: Button = %ToggleTouchButton
@onready var _save_btn: Button = %SaveButton
@onready var _back_btn: Button = %BackToMenuButton

var active_district: DistrictBase = null
var mohalla_trust: float = 25.0


func _get_registry() -> Node:
	return get_node_or_null("/root/DistrictRegistry")


func _get_game_manager() -> Node:
	return get_node_or_null("/root/GameManager")


func _get_save_manager() -> Node:
	return get_node_or_null("/root/SaveManager")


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
	}
	return sm.save_game(data)


func _ready() -> void:
	if _player != null and _camera != null:
		_player.set_camera_rig(_camera)
		_camera.set_follow_target(_player)
		if _touch_controls != null:
			_touch_controls.bind_targets(_player, _camera)

	if _player != null and _player.health != null:
		_player.health.health_changed.connect(_on_health_changed)
		_on_health_changed(_player.health.current_health, _player.health.max_health)

	if _player != null and _player.flow != null:
		_player.flow.flow_changed.connect(_on_flow_changed)

	if _player != null and _player.dor != null:
		_player.dor.target_updated.connect(_on_dor_target_updated)

	if _toggle_touch_btn != null and _touch_controls != null:
		_toggle_touch_btn.pressed.connect(func() -> void:
			_touch_controls.visible = not _touch_controls.visible
		)
	if _save_btn != null:
		_save_btn.pressed.connect(func() -> void:
			var ok := save_current_state()
			if _mission_banner != null:
				_mission_banner.text = "Game Saved!" if ok else "Save Failed!"
		)
	if _back_btn != null:
		_back_btn.pressed.connect(_on_back_pressed)

	if _tuntun != null:
		_tuntun.player_nearby_changed.connect(func(near: bool) -> void:
			if near and _mission_banner != null and _mission_manager != null and _mission_manager.active_mission_id == &"":
				_mission_banner.text = "Press [F] to talk to Tuntun"
		)
		_tuntun.interacted.connect(func(_npc: TuntunNPC) -> void:
			if _mission_manager != null:
				var m := _mission_manager.start_next_mission()
				if m.is_empty() and _mission_banner != null:
					_mission_banner.text = "All Phase 6 Missions Complete! Thank you, Veerjaal!"
		)

	if _mission_manager != null:
		_mission_manager.mission_started.connect(func(m: Dictionary) -> void:
			if _mission_banner != null:
				_mission_banner.text = "%s: %s" % [m["title"], m["objective_text"]]
		)
		_mission_manager.objective_updated.connect(func(_id: StringName, text: String) -> void:
			if _mission_banner != null:
				_mission_banner.text = text
		)
		_mission_manager.mission_completed.connect(func(_id: StringName, reward: float) -> void:
			set_mohalla_trust(mohalla_trust + reward)
			save_current_state()
			if _mission_banner != null:
				_mission_banner.text = "Mission Complete! (+%.0f%% Mohalla Trust) — Saved" % reward
		)

	if _wanted_system != null:
		_wanted_system.wanted_level_changed.connect(_on_wanted_level_changed)
	if _motorcycle != null:
		_motorcycle.speed_changed.connect(func(kmh: float) -> void:
			if _speed_label != null:
				_speed_label.text = "%.0f km/h" % kmh if _motorcycle.is_occupied else ""
		)

	_build_district_switch_buttons()
	var reg := _get_registry()
	var start_id: StringName = reg.active_district_id if reg != null else &"varanasi"
	load_district(start_id)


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
		if _ped_manager != null:
			_ped_manager.spawn_capped_citizens(_district_container, spawn_pos + Vector3(0.0, 0.0, -8.0), 4)
		_spawn_district_enemies(spawn_pos)
	if _camera != null and _player != null:
		_camera.set_follow_target(_player)

	if _district_label != null:
		_district_label.text = "%s — %s" % [info["display_name"], info["subtitle"]]

	set_mohalla_trust(mohalla_trust)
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


func _build_district_switch_buttons() -> void:
	var reg := _get_registry()
	if _district_switch_row == null or reg == null:
		return
	for child in _district_switch_row.get_children():
		child.queue_free()
	for info in reg.get_all_districts():
		var btn := Button.new()
		btn.text = String(info["display_name"]).replace("-Inspired District", "")
		var did: StringName = info["id"]
		btn.pressed.connect(func() -> void:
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
		_dor_status_label.text = "Dor: [E/RMB] Ready" if has_valid else "Dor: Aim at Rooftop/Pylon"


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"interact") and _motorcycle != null and _player != null:
		if _motorcycle.can_enter(_player):
			_motorcycle.enter_vehicle(_player, _camera)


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


func _on_back_pressed() -> void:
	if _camera != null:
		_camera.set_mouse_capture(false)
	get_tree().change_scene_to_file("res://scenes/main/Main.tscn")
