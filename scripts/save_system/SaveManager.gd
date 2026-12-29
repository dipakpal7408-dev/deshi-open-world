extends Node
## Validated, atomic save/load system (Section 12 security requirements).
## Uses strict JSON schema validation, range checks, atomic temp-file writes, and .bak recovery.

signal save_completed(slot_id: String, ok: bool)
signal load_completed(slot_id: String, ok: bool)

const SAVE_SCHEMA_VERSION: int = 1
const SAVE_DIR: String = "user://saves"


func get_save_path(slot_id: String = "slot_0") -> String:
	return "%s/%s.json" % [SAVE_DIR, slot_id.validate_filename()]


func get_backup_path(slot_id: String = "slot_0") -> String:
	return "%s/%s.json.bak" % [SAVE_DIR, slot_id.validate_filename()]


func has_save(slot_id: String = "slot_0") -> bool:
	return FileAccess.file_exists(get_save_path(slot_id)) or FileAccess.file_exists(get_backup_path(slot_id))


func create_default_save() -> Dictionary:
	return {
		"schema_version": SAVE_SCHEMA_VERSION,
		"active_district": "varanasi",
		"mohalla_trust": 25.0,
		"completed_missions": [],
		"active_mission_id": "",
		"player_health": 100.0,
	}


func validate_save_dict(data: Variant) -> Dictionary:
	if not (data is Dictionary):
		return {}
	var d := data as Dictionary
	if int(d.get("schema_version", -1)) != SAVE_SCHEMA_VERSION:
		return {}

	var district := String(d.get("active_district", "varanasi"))
	if not (district in ["varanasi", "lucknow", "noida", "industrial", "residential"]):
		district = "varanasi"

	var trust := clampf(float(d.get("mohalla_trust", 25.0)), 0.0, 100.0)
	var hp := clampf(float(d.get("player_health", 100.0)), 1.0, 100.0)

	var completed: Array[String] = []
	var raw_completed: Variant = d.get("completed_missions", [])
	if raw_completed is Array:
		for item in raw_completed:
			if item is String and not (item as String).is_empty():
				completed.append(item)

	var active_mission := String(d.get("active_mission_id", ""))
	return {
		"schema_version": SAVE_SCHEMA_VERSION,
		"active_district": district,
		"mohalla_trust": trust,
		"completed_missions": completed,
		"active_mission_id": active_mission,
		"player_health": hp,
	}


func save_game(data: Dictionary, slot_id: String = "slot_0") -> bool:
	var validated := validate_save_dict(data)
	if validated.is_empty():
		save_completed.emit(slot_id, false)
		return false

	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	var target_path := get_save_path(slot_id)
	var backup_path := get_backup_path(slot_id)
	var tmp_path := target_path + ".tmp"

	if FileAccess.file_exists(target_path):
		DirAccess.copy_absolute(target_path, backup_path)

	var file := FileAccess.open(tmp_path, FileAccess.WRITE)
	if file == null:
		save_completed.emit(slot_id, false)
		return false
	file.store_string(JSON.stringify(validated, "\t"))
	file.flush()
	file.close()

	var err := DirAccess.rename_absolute(tmp_path, target_path)
	if err != OK:
		save_completed.emit(slot_id, false)
		return false

	save_completed.emit(slot_id, true)
	return true


func load_game(slot_id: String = "slot_0") -> Dictionary:
	for path in [get_save_path(slot_id), get_backup_path(slot_id)]:
		if not FileAccess.file_exists(path):
			continue
		var file := FileAccess.open(path, FileAccess.READ)
		if file == null:
			continue
		var text := file.get_as_text()
		file.close()
		var parsed: Variant = JSON.parse_string(text)
		var validated := validate_save_dict(parsed)
		if not validated.is_empty():
			load_completed.emit(slot_id, true)
			return validated

	load_completed.emit(slot_id, false)
	return create_default_save()


func delete_save(slot_id: String = "slot_0") -> void:
	for path in [get_save_path(slot_id), get_backup_path(slot_id)]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
