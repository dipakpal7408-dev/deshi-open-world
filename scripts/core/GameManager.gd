extends Node
## Global game coordinator for scene transitions, phase metadata, and safe error handling.

signal transition_requested(target_scene_path: String)

const GAME_TITLE: String = "DESI OPEN WORLD: UTTAR PRADESH"
const HERO_NAME: String = "VEERJAAL"
const LOADING_SCENE_PATH: String = "res://scenes/loading/LoadingCinematic.tscn"
const WORLD_SCENE_PATH: String = "res://scenes/world/World.tscn"
const TEST_GROUND_PATH: String = "res://scenes/world/TestGround.tscn"
const MAX_LOG_ENTRIES: int = 64

var pending_target_scene: String = WORLD_SCENE_PATH
var pending_load_save: bool = false
var _diagnostic_log: Array[Dictionary] = []


func log_event(level: StringName, source: String, message: String) -> void:
	var entry := {
		"level": String(level),
		"source": source,
		"message": message,
		"time_sec": int(Time.get_unix_time_from_system()),
	}
	_diagnostic_log.append(entry)
	if _diagnostic_log.size() > MAX_LOG_ENTRIES:
		_diagnostic_log.pop_front()
	if level == &"error":
		push_error("[%s] %s" % [source, message])
	elif level == &"warn":
		push_warning("[%s] %s" % [source, message])


func get_recent_logs() -> Array[Dictionary]:
	return _diagnostic_log.duplicate()


func request_scene_with_loading(target_scene_path: String) -> void:
	if target_scene_path.is_empty() or not ResourceLoader.exists(target_scene_path):
		log_event(&"error", "GameManager", "Target scene does not exist: %s" % target_scene_path)
		return
	pending_target_scene = target_scene_path
	transition_requested.emit(target_scene_path)
	var err := get_tree().change_scene_to_file(LOADING_SCENE_PATH)
	if err != OK:
		log_event(&"error", "GameManager", "Failed to open loading scene (err=%d)" % err)


func start_new_game() -> void:
	pending_load_save = false
	request_scene_with_loading(WORLD_SCENE_PATH)


func continue_game() -> void:
	pending_load_save = true
	request_scene_with_loading(WORLD_SCENE_PATH)
