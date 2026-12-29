class_name MissionManager
extends Node
## Data-driven mission manager for 3 story missions + 1 boss encounter.
## Tracks objectives, checkpoints, rewards, and save/load state.

signal mission_started(mission: Dictionary)
signal objective_updated(mission_id: StringName, text: String)
signal mission_completed(mission_id: StringName, reward_trust: float)

const MISSIONS: Array[Dictionary] = [
	{
		"id": &"mission_01_ghat_patang",
		"title": "Ghat Kite Rescue",
		"district": &"varanasi",
		"dialogue": "Veerjaal! A rogue gang is blocking the ghat rooftops. Defeat 1 Brawler to restore calm!",
		"objective_text": "Defeat the Ghat Brawler (0/1)",
		"type": &"defeat_enemies",
		"target_count": 1,
		"reward_trust": 25.0,
	},
	{
		"id": &"mission_02_chowk_shadow",
		"title": "Lucknow Chowk Alert",
		"district": &"lucknow",
		"dialogue": "Tuntun: Trouble near the Heritage Arch in Lucknow! Neutralize 2 Enforcers.",
		"objective_text": "Defeat Chowk Threats (0/2)",
		"type": &"defeat_enemies",
		"target_count": 2,
		"reward_trust": 25.0,
	},
	{
		"id": &"mission_03_skyline_signal",
		"title": "Noida Skyline Signal",
		"district": &"noida",
		"dialogue": "Tuntun: Check the Noida Expressway flyover and clear the squad (0/2)!",
		"objective_text": "Clear Noida Expressway Threats (0/2)",
		"type": &"defeat_enemies",
		"target_count": 2,
		"reward_trust": 25.0,
	},
	{
		"id": &"mission_04_boss_kaal_net",
		"title": "Boss: Kaal-Net Lieutenant",
		"district": &"varanasi",
		"dialogue": "Tuntun: The Syndicate Lieutenant has arrived! Defeat the Boss to protect the city!",
		"objective_text": "Defeat Syndicate Boss (0/1)",
		"type": &"defeat_boss",
		"target_count": 1,
		"reward_trust": 35.0,
	},
]

const SIDE_MISSIONS: Array[Dictionary] = [
	{
		"id": &"side_01_kite_chase",
		"title": "Rooftop Kite Chase",
		"district": &"varanasi",
		"objective_text": "Catch runaway kites over the rooftops!",
		"type": &"collect_kites",
		"target_count": 3,
		"reward_trust": 15.0,
	},
	{
		"id": &"side_02_diya_night",
		"title": "Evening Diya Festival",
		"district": &"varanasi",
		"objective_text": "Switch atmosphere to Evening Diya Festival (non-combat).",
		"type": &"signature_event",
		"target_count": 1,
		"reward_trust": 15.0,
	},
	{
		"id": &"side_03_industrial_sweep",
		"title": "Industrial Depot Check",
		"district": &"industrial",
		"objective_text": "Clear threats near the Industrial warehouses (0/2)",
		"type": &"defeat_enemies",
		"target_count": 2,
		"reward_trust": 20.0,
	},
	{
		"id": &"side_04_residential_patrol",
		"title": "Community Park Patrol",
		"district": &"residential",
		"objective_text": "Collect kites around the Residential park (safe zone).",
		"type": &"collect_kites",
		"target_count": 2,
		"reward_trust": 15.0,
	},
]

var active_mission_id: StringName = &""
var completed_missions: Array[StringName] = []
var current_progress: int = 0


func get_next_available_mission() -> Dictionary:
	for m in MISSIONS:
		if not completed_missions.has(m["id"]):
			return m
	return {}


func start_mission(mission_id: StringName) -> bool:
	for m in MISSIONS:
		if m["id"] == mission_id:
			active_mission_id = mission_id
			current_progress = 0
			mission_started.emit(m)
			objective_updated.emit(mission_id, m["objective_text"])
			return true
	return false


func start_next_mission() -> Dictionary:
	var next_m := get_next_available_mission()
	if next_m.is_empty():
		return {}
	start_mission(next_m["id"])
	return next_m


func register_enemy_defeated(is_boss: bool = false) -> void:
	if active_mission_id == &"":
		return
	var m := get_mission_dict(active_mission_id)
	if m.is_empty():
		return
	if m["type"] == &"defeat_boss" and not is_boss:
		return
	current_progress += 1
	var target: int = m["target_count"]
	if current_progress >= target:
		var done_id := active_mission_id
		if not completed_missions.has(done_id):
			completed_missions.append(done_id)
		active_mission_id = &""
		current_progress = 0
		mission_completed.emit(done_id, float(m["reward_trust"]))
	else:
		objective_updated.emit(active_mission_id, "%s (%d/%d)" % [m["title"], current_progress, target])


func get_mission_dict(mission_id: StringName) -> Dictionary:
	for m in MISSIONS:
		if m["id"] == mission_id:
			return m
	for m in SIDE_MISSIONS:
		if m["id"] == mission_id:
			return m
	return {}


func start_side_mission(side_id: StringName) -> bool:
	for m in SIDE_MISSIONS:
		if m["id"] == side_id:
			active_mission_id = side_id
			current_progress = 0
			mission_started.emit(m)
			objective_updated.emit(side_id, m["objective_text"])
			return true
	return false


func get_all_mission_count() -> int:
	return MISSIONS.size() + SIDE_MISSIONS.size()


func to_save_array() -> Array[String]:
	var arr: Array[String] = []
	for mid in completed_missions:
		arr.append(String(mid))
	return arr


func load_from_save(completed: Array, active_id: String) -> void:
	completed_missions.clear()
	for mid in completed:
		completed_missions.append(StringName(mid))
	active_mission_id = StringName(active_id)
	current_progress = 0
