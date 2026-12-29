extends Node
## Validated, atomic save/load system with backward-compatible migration,
## optional SHA-256 integrity verification, .bak auto-recovery, and safe error logging.

signal save_completed(slot_id: String, ok: bool)
signal load_completed(slot_id: String, ok: bool)
signal save_recovered_from_backup(slot_id: String)

const SAVE_SCHEMA_VERSION: int = 1
const SAVE_DIR: String = "user://saves"
const ALLOWED_DISTRICTS: Array[String] = ["varanasi", "lucknow", "noida", "industrial", "residential"]


func _log(level: StringName, message: String) -> void:
	var gm := get_node_or_null("/root/GameManager")
	if gm != null and gm.has_method(&"log_event"):
		gm.call(&"log_event", level, "SaveManager", message)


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
		"kites_caught": 0,
		"mood_index": 0,
	}


func _compute_payload_checksum(d: Dictionary) -> String:
	var canonical := "%d|%s|%.3f|%.3f|%s|%s|%d|%d" % [
		int(d.get("schema_version", SAVE_SCHEMA_VERSION)),
		String(d.get("active_district", "varanasi")),
		float(d.get("mohalla_trust", 25.0)),
		float(d.get("player_health", 100.0)),
		String(d.get("active_mission_id", "")),
		",".join(PackedStringArray(d.get("completed_missions", []))),
		int(d.get("kites_caught", 0)),
		int(d.get("mood_index", 0)),
	]
	return canonical.sha256_text().substr(0, 16)


func migrate_save_dict(raw: Variant) -> Dictionary:
	## Upgrades legacy saves (missing schema_version or schema_version == 0) to v1
	## without discarding player progress. Rejects unknown future schemas.
	if not (raw is Dictionary):
		return {}
	var d := (raw as Dictionary).duplicate(true)
	if not d.has("schema_version") or int(d.get("schema_version", -1)) == 0:
		# Legacy pre-versioned save: preserve all known progress fields
		d["schema_version"] = SAVE_SCHEMA_VERSION
		if d.has("district") and not d.has("active_district"):
			d["active_district"] = d["district"]
		if d.has("trust") and not d.has("mohalla_trust"):
			d["mohalla_trust"] = d["trust"]
		if d.has("health") and not d.has("player_health"):
			d["player_health"] = d["health"]
	return d


func validate_save_dict(data: Variant) -> Dictionary:
	var migrated := migrate_save_dict(data)
	if migrated.is_empty():
		return {}
	if int(migrated.get("schema_version", -1)) != SAVE_SCHEMA_VERSION:
		return {}

	var district := String(migrated.get("active_district", "varanasi")).to_lower()
	if not (district in ALLOWED_DISTRICTS):
		district = "varanasi"

	var trust := clampf(float(migrated.get("mohalla_trust", 25.0)), 0.0, 100.0)
	var hp := clampf(float(migrated.get("player_health", 100.0)), 1.0, 100.0)
	var kites := maxi(0, int(migrated.get("kites_caught", 0)))
	var mood_idx := clampi(int(migrated.get("mood_index", 0)), 0, 4)

	var completed: Array[String] = []
	var raw_completed: Variant = migrated.get("completed_missions", [])
	if raw_completed is Array:
		for item in raw_completed:
			if item is String and not (item as String).is_empty():
				var s := item as String
				if not completed.has(s):
					completed.append(s)

	var active_mission := String(migrated.get("active_mission_id", ""))
	var out := {
		"schema_version": SAVE_SCHEMA_VERSION,
		"active_district": district,
		"mohalla_trust": trust,
		"completed_missions": completed,
		"active_mission_id": active_mission,
		"player_health": hp,
		"kites_caught": kites,
		"mood_index": mood_idx,
	}

	# Optional checksum check: old saves without checksum remain 100% compatible.
	if migrated.has("integrity_checksum"):
		var recorded := String(migrated.get("integrity_checksum", ""))
		if not recorded.is_empty() and recorded != _compute_payload_checksum(out):
			_log(&"warn", "Save checksum mismatch detected — rejecting altered payload for recovery.")
			return {}
	return out


func save_game(data: Dictionary, slot_id: String = "slot_0") -> bool:
	var clean_input := data.duplicate(true)
	clean_input.erase("integrity_checksum")
	var validated := validate_save_dict(clean_input)
	if validated.is_empty():
		_log(&"error", "Refused to save invalid payload for slot '%s'." % slot_id)
		save_completed.emit(slot_id, false)
		return false

	validated["integrity_checksum"] = _compute_payload_checksum(validated)
	validated["saved_at"] = int(Time.get_unix_time_from_system())

	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	var target_path := get_save_path(slot_id)
	var backup_path := get_backup_path(slot_id)

	if FileAccess.file_exists(target_path):
		# Only rotate primary to .bak if primary itself parses validly (don't overwrite good .bak with corrupt primary!)
		if _try_read_valid(target_path).size() > 0:
			DirAccess.copy_absolute(target_path, backup_path)

	var ok := _write_atomic(target_path, validated)
	save_completed.emit(slot_id, ok)
	return ok


func _write_atomic(target_path: String, validated: Dictionary) -> bool:
	var tmp_path := target_path + ".tmp"
	var file := FileAccess.open(tmp_path, FileAccess.WRITE)
	if file == null:
		_log(&"error", "Failed to open temp save file '%s'." % tmp_path)
		return false
	file.store_string(JSON.stringify(validated, "\t"))
	file.flush()
	file.close()

	var err := DirAccess.rename_absolute(tmp_path, target_path)
	if err != OK:
		if FileAccess.file_exists(tmp_path):
			DirAccess.remove_absolute(tmp_path)
		_log(&"error", "Atomic rename failed for '%s' (err=%d)." % [target_path, err])
		return false
	return true


func _try_read_valid(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var text := file.get_as_text()
	file.close()
	if text.strip_edges().is_empty():
		return {}
	var parsed: Variant = JSON.parse_string(text)
	return validate_save_dict(parsed)


func load_game(slot_id: String = "slot_0") -> Dictionary:
	var primary_path := get_save_path(slot_id)
	var backup_path := get_backup_path(slot_id)
	var tmp_path := primary_path + ".tmp"
	if FileAccess.file_exists(tmp_path):
		DirAccess.remove_absolute(tmp_path)

	var primary := _try_read_valid(primary_path)
	if not primary.is_empty():
		load_completed.emit(slot_id, true)
		return primary

	var backup := _try_read_valid(backup_path)
	if not backup.is_empty():
		_log(&"warn", "Recovered slot '%s' from backup file (.bak)." % slot_id)
		# Self-heal primary save directly without rotating/overwriting the valid .bak
		var heal := backup.duplicate(true)
		heal["integrity_checksum"] = _compute_payload_checksum(backup)
		heal["saved_at"] = int(Time.get_unix_time_from_system())
		_write_atomic(primary_path, heal)
		save_recovered_from_backup.emit(slot_id)
		load_completed.emit(slot_id, true)
		return backup

	load_completed.emit(slot_id, false)
	return create_default_save()


func delete_save(slot_id: String = "slot_0") -> void:
	for path in [get_save_path(slot_id), get_backup_path(slot_id), get_save_path(slot_id) + ".tmp"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
