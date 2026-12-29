extends Node3D
## Threaded loading cinematic skeleton (V2 Section 6).
## Uses ResourceLoader.load_threaded_request and load_threaded_get_status for real progress.
## No fake percentage, no forced waiting; narration is skippable.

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
@onready var _lightning_light: DirectionalLight3D = %LightningLight

var _target_scene: String = ""
var _load_started: bool = false
var _load_finished: bool = false
var _loaded_resource: PackedScene = null
var _subtitle_timer: float = 0.0
var _lightning_timer: float = 1.8
var _progress_array: Array = [0.0]


func _ready() -> void:
	_target_scene = GameManager.pending_target_scene
	if _target_scene.is_empty():
		_target_scene = GameManager.TEST_GROUND_PATH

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

	_start_threaded_load()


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
		_skyline_pivot.rotation.y += delta * 0.08
	if _lightning_light != null:
		_lightning_timer -= delta
		if _lightning_timer <= 0.0:
			_lightning_light.light_energy = 2.6
			_lightning_timer = randf_range(2.2, 5.0)
		else:
			_lightning_light.light_energy = lerpf(_lightning_light.light_energy, 0.15, delta * 8.0)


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
