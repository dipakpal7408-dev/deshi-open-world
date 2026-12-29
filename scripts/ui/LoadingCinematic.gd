extends Node3D
## Original in-game loading cinematic (Section 10 & V2 Section 6).
## Features VEERJAAL on a stormy rooftop, distant mysterious silhouette, rain, lightning,
## optional licensed Hindi VO/music hooks, and real ResourceLoader threaded progress.

const NARRATION_LINES: Array[String] = [
	"एक शहर... जो कभी सोता नहीं था। आज उसकी गलियाँ ख़ामोश हैं।",
	"घाटों के दीये बुझ रहे हैं... और अँधेरे में कोई अपनी चाल चल चुका है।",
	"लेकिन एक डोर अभी टूटी नहीं है। जब उम्मीद हारने लगे...",
	"तब आसमान में एक नाम गूँजता है — वीरजाल! अब खेल शुरू होता है..."
]

@onready var _dor_progress: ProgressBar = %DorProgressBar
@onready var _status_label: Label = %StatusLabel
@onready var _subtitle_label: Label = %SubtitleLabel
@onready var _skip_button: Button = %SkipButton
@onready var _skyline_pivot: Node3D = %SkylinePivot
@onready var _camera: Camera3D = %Camera3D
@onready var _hero: Node3D = %VeerjaalHero
@onready var _lightning_light: DirectionalLight3D = %LightningLight

var _target_scene: String = ""
var _load_started: bool = false
var _load_finished: bool = false
var _loaded_resource: PackedScene = null
var _subtitle_timer: float = 0.0
var _lightning_timer: float = 1.6
var _cam_start_z: float = 8.2
var _progress_array: Array = [0.0]


func _ready() -> void:
	_target_scene = GameManager.pending_target_scene
	if _target_scene.is_empty():
		_target_scene = GameManager.WORLD_SCENE_PATH

	if _hero != null:
		_hero.set_physics_process(false)
		_hero.set_process(false)
	if _camera != null:
		_cam_start_z = _camera.position.z

	if _skip_button != null:
		_skip_button.pressed.connect(_on_skip_pressed)
		_skip_button.disabled = true

	var sm := get_node_or_null("/root/SettingsManager")
	if sm != null:
		if _subtitle_label != null:
			_subtitle_label.visible = bool(sm.get_value("subtitles_enabled", true))
			var tscale := float(sm.get_value("text_scale", 1.0))
			_subtitle_label.add_theme_font_size_override(&"font_size", int(round(18.0 * tscale)))
		sm.apply_to_scene(self)

	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		am.play_optional_music(&"suspense_music")
		am.play_optional_vo(&"loading_vo_hi")

	_start_threaded_load()


func _exit_tree() -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		am.stop_voice_over()


func _start_threaded_load() -> void:
	if not ResourceLoader.exists(_target_scene):
		_status_label.text = "Error: Scene not found (%s)" % _target_scene
		return
	var err := ResourceLoader.load_threaded_request(_target_scene, "PackedScene", true)
	if err != OK:
		_status_label.text = "Error starting threaded load (code %d)" % err
		return
	_load_started = true


func _process(delta: float) -> void:
	_animate_backdrop(delta)
	_update_subtitles(delta)

	if not _load_started or _load_finished:
		return

	var status := ResourceLoader.load_threaded_get_status(_target_scene, _progress_array)
	var pct := clampf(float(_progress_array[0]) * 100.0, 0.0, 100.0)

	match status:
		ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_dor_progress.value = pct
			_status_label.text = "Loading %s... %.0f%%" % [_target_scene.get_file(), pct]
		ResourceLoader.THREAD_LOAD_LOADED:
			_dor_progress.value = 100.0
			_loaded_resource = ResourceLoader.load_threaded_get(_target_scene) as PackedScene
			_load_finished = true
			_status_label.text = "Ready"
			if _skip_button != null:
				_skip_button.disabled = false
			_complete_transition()
		ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_load_finished = true
			_status_label.text = "Load failed for %s" % _target_scene


func _animate_backdrop(delta: float) -> void:
	if _skyline_pivot != null:
		_skyline_pivot.rotation.y += delta * 0.035
	if _camera != null:
		_camera.position.z = lerpf(_camera.position.z, maxf(5.4, _cam_start_z - 2.6), delta * 0.25)
	if _lightning_light != null:
		_lightning_timer -= delta
		if _lightning_timer <= 0.0:
			_lightning_light.light_energy = 2.8
			_lightning_timer = randf_range(2.2, 4.8)
		else:
			_lightning_light.light_energy = lerpf(_lightning_light.light_energy, 0.24, delta * 8.0)


func _update_subtitles(delta: float) -> void:
	if _subtitle_label == null:
		return
	_subtitle_timer += delta
	var idx: int = mini(int(_subtitle_timer / 3.2), NARRATION_LINES.size() - 1)
	_subtitle_label.text = NARRATION_LINES[idx]


func _on_skip_pressed() -> void:
	if _load_finished and _loaded_resource != null:
		_complete_transition()


func _complete_transition() -> void:
	if _loaded_resource == null:
		return
	var err := get_tree().change_scene_to_packed(_loaded_resource)
	if err != OK:
		push_error("LoadingCinematic: Failed to switch to loaded scene (err=%d)" % err)
