class_name PauseMenu
extends CanvasLayer
## In-game Pause Menu (Resume, Settings, Restart Checkpoint, Save Game, Main Menu).
## Uses PROCESS_MODE_ALWAYS so buttons stay active while get_tree().paused = true.

signal resumed
signal restart_checkpoint_requested
signal save_requested
signal main_menu_requested
signal open_hud_editor_requested

@onready var _resume_btn: Button = %ResumeButton
@onready var _settings_btn: Button = %PauseSettingsButton
@onready var _restart_btn: Button = %RestartCheckpointButton
@onready var _save_btn: Button = %PauseSaveButton
@onready var _menu_btn: Button = %PauseMainMenuButton
@onready var _status_label: Label = %PauseStatusLabel
@onready var _settings_menu: SettingsMenu = %PauseSettingsMenu


func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	if _resume_btn != null:
		_resume_btn.pressed.connect(close_pause)
	if _settings_btn != null and _settings_menu != null:
		_settings_btn.pressed.connect(func() -> void:
			_settings_menu.open_menu()
		)
		_settings_menu.open_hud_editor_requested.connect(func() -> void:
			close_pause()
			open_hud_editor_requested.emit()
		)
	if _restart_btn != null:
		_restart_btn.pressed.connect(func() -> void:
			close_pause()
			restart_checkpoint_requested.emit()
		)
	if _save_btn != null:
		_save_btn.pressed.connect(func() -> void:
			save_requested.emit()
		)
	if _menu_btn != null:
		_menu_btn.pressed.connect(func() -> void:
			close_pause()
			main_menu_requested.emit()
		)


func open_pause() -> void:
	visible = true
	if _status_label != null:
		_status_label.text = ""
	get_tree().paused = true
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method(&"set_world_paused"):
		am.call(&"set_world_paused", true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close_pause() -> void:
	if _settings_menu != null and _settings_menu.visible:
		_settings_menu.visible = false
	visible = false
	get_tree().paused = false
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method(&"set_world_paused"):
		am.call(&"set_world_paused", false)
	resumed.emit()


func close_settings_if_open() -> bool:
	if _settings_menu != null and _settings_menu.visible:
		_settings_menu.close_menu()
		return true
	return false


func set_status(msg: String) -> void:
	if _status_label != null:
		_status_label.text = msg


func is_settings_open() -> bool:
	return _settings_menu != null and _settings_menu.visible
