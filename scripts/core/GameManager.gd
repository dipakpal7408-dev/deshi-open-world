extends Node
## Global game coordinator for scene transitions, phase metadata, and safe error handling.

signal transition_requested(target_scene_path: String)

const GAME_TITLE: String = "DESI OPEN WORLD: UTTAR PRADESH"
const HERO_NAME: String = "VEERJAAL"
const LOADING_SCENE_PATH: String = "res://scenes/loading/LoadingCinematic.tscn"
const WORLD_SCENE_PATH: String = "res://scenes/world/World.tscn"
const TEST_GROUND_PATH: String = "res://scenes/world/TestGround.tscn"

var pending_target_scene: String = WORLD_SCENE_PATH
var pending_load_save: bool = false


func request_scene_with_loading(target_scene_path: String) -> void:
	if target_scene_path.is_empty() or not ResourceLoader.exists(target_scene_path):
		push_error("GameManager: Target scene does not exist: %s" % target_scene_path)
		return
	pending_target_scene = target_scene_path
	transition_requested.emit(target_scene_path)
	var err := get_tree().change_scene_to_file(LOADING_SCENE_PATH)
	if err != OK:
		push_error("GameManager: Failed to open loading scene (err=%d)" % err)


func start_new_game() -> void:
	pending_load_save = false
	request_scene_with_loading(WORLD_SCENE_PATH)


func continue_game() -> void:
	pending_load_save = true
	request_scene_with_loading(WORLD_SCENE_PATH)
