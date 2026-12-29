extends Node3D
## Original in-game loading cinematic featuring VEERJAAL on a stormy rooftop,
## branded title & logo, rotating gameplay tips, optional Hindi VO & suspense music,
## real ResourceLoader threaded progress, fade transition, and Retry/Menu fallback.

const NARRATION_LINES: Array[String] = [
	"एक शहर... जो कभी सोता नहीं था। आज उसकी गलियाँ ख़ामोश हैं।",
	"घाटों के दीये बुझ रहे हैं... और अँधेरे में कोई अपनी चाल चल चुका है।",
	"लेकिन एक डोर अभी टूटी नहीं है। जब उम्मीद हारने लगे...",
	"तब आसमान में एक नाम गूँजता है — वीरजाल! अब खेल शुरू होता है..."
]

const LOADING_TIPS: Array[String] = [
	"TIP: Press [E] or Right-Click near rooftops to swing with Dor Shakti!",
	"TIP: Hold [Q] in mid-air to deploy Patang Glide across ghats and avenues.",
	"TIP: Press [X] to crouch & sneak, [H] to honk your vehicle horn.",
	"TIP: Tap [Edit HUD] on mobile to drag touch buttons into a BGMI-style layout.",
	"TIP: Increase Mohalla Trust by completing missions and catching runaway kites.",
	"TIP: Low/Medium/High graphics presets keep FPS balanced on Android and PC."
]

@onready var _dor_progress: ProgressBar = %DorProgressBar
@onready var _status_label: Label = %StatusLabel
@onready var _subtitle_label: Label = %SubtitleLabel
@onready var _tip_label: Label = %TipLabel
@onready var _title_label: Label = %TitleLabel
@onready var _skip_button: Button = %SkipButton
@onready var _retry_button: Button = %RetryButton
@onready var _menu_button: Button = %MenuButton
@onready var _fade_overlay: ColorRect = %FadeOverlay
@onready var _skyline_pivot: Node3D = %SkylinePivot
@onready var _camera: Camera3D = %Camera3D
@onready var _hero: Node3D = %VeerjaalHero
@onready var _lightning_light: DirectionalLight3D = %LightningLight

var _target_scene: String = ""
var _load_started: bool = false
var _load_finished: bool = false
var _transitioning: bool = false
var _fade_alpha: float = 0.0
var _display_pct: float = 0.0
var _loaded_resource: PackedScene = null
var _subtitle_timer: float = 0.0
var _tip_timer: float = 0.0
var _lightning_timer: float = 1.6
var _cam_start_z: float = 8.2
var _progress_array: Array = [0.0]


func _ready() -> void:
	_target_scene = GameManager.pending_target_scene
	if _target_scene.is_empty():
		_target_scene = GameManager.WORLD_SCENE_PATH

	if _title_label != null:
		_title_label.text = GameManager.GAME_TITLE
	if _hero != null:
		_hero.set_physics_process(false)
		_hero.set_process(false)
	if _camera != null:
		_cam_start_z = _camera.position.z
	if _tip_label != null:
		_tip_label.text = LOADING_TIPS[0]

	if _skip_button != null:
		_skip_button.pressed.connect(_on_skip_pressed)
		_skip_button.disabled = true
	if _retry_button != null:
		_retry_button.pressed.connect(func() -> void:
			_retry_button.visible = false
			if _menu_button != null:
				_menu_button.visible = false
			_load_finished = false
			_display_pct = 0.0
			_start_threaded_load()
		)
	if _menu_button != null:
		_menu_button.pressed.connect(func() -> void:
			get_tree().change_scene_to_file("res://scenes/main/Main.tscn")
		)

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
		_show_load_error("Error: Scene not found (%s)" % _target_scene)
		return
	var err := ResourceLoader.load_threaded_request(_target_scene, "PackedScene", true)
	if err != OK:
		_show_load_error("Error starting threaded load (code %d)" % err)
		return
	_load_started = true


func _show_load_error(msg: String) -> void:
	_load_finished = true
	if _status_label != null:
		_status_label.text = msg
	if _retry_button != null:
		_retry_button.visible = true
	if _menu_button != null:
		_menu_button.visible = true
	var gm := get_node_or_null("/root/GameManager")
	if gm != null and gm.has_method(&"log_event"):
		gm.call(&"log_event", &"error", "LoadingCinematic", msg)


func _process(delta: float) -> void:
	_animate_backdrop(delta)
	_update_subtitles_and_tips(delta)

	if _transitioning:
		_fade_alpha = minf(1.0, _fade_alpha + delta * 3.8)
		if _fade_overlay != null:
			_fade_overlay.color.a = _fade_alpha
		if _fade_alpha >= 1.0 or DisplayServer.get_name() == "headless":
			_switch_to_loaded()
		return

	if not _load_started or _load_finished:
		return

	var status := ResourceLoader.load_threaded_get_status(_target_scene, _progress_array)
	var pct := clampf(float(_progress_array[0]) * 100.0, 0.0, 100.0)
	_display_pct = lerpf(_display_pct, pct, clampf(delta * 10.0, 0.0, 1.0))

	match status:
		ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			if _dor_progress != null:
				_dor_progress.value = _display_pct
			if _status_label != null:
				_status_label.text = "Loading %s... %.0f%%" % [_target_scene.get_file(), pct]
		ResourceLoader.THREAD_LOAD_LOADED:
			if _dor_progress != null:
				_dor_progress.value = 100.0
			_loaded_resource = ResourceLoader.load_threaded_get(_target_scene) as PackedScene
			_load_finished = true
			if _status_label != null:
				_status_label.text = "Ready"
			if _skip_button != null:
				_skip_button.disabled = false
			_begin_transition()
		ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_show_load_error("Load failed for %s" % _target_scene)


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


func _update_subtitles_and_tips(delta: float) -> void:
	if _subtitle_label != null:
		_subtitle_timer += delta
		var idx: int = mini(int(_subtitle_timer / 3.2), NARRATION_LINES.size() - 1)
		_subtitle_label.text = NARRATION_LINES[idx]
	if _tip_label != null:
		_tip_timer += delta
		var tidx: int = int(_tip_timer / 4.2) % LOADING_TIPS.size()
		_tip_label.text = LOADING_TIPS[tidx]


func _on_skip_pressed() -> void:
	if _load_finished and _loaded_resource != null:
		_switch_to_loaded()


func _begin_transition() -> void:
	if _loaded_resource == null:
		return
	if DisplayServer.get_name() == "headless":
		_switch_to_loaded()
		return
	_transitioning = true


func _switch_to_loaded() -> void:
	if _loaded_resource == null:
		return
	var target := _loaded_resource
	_loaded_resource = null
	var err := get_tree().change_scene_to_packed(target)
	if err != OK:
		_show_load_error("Failed to switch to loaded scene (err=%d)" % err)
