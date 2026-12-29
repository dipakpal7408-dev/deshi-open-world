extends Control
## Main Menu for DESI OPEN WORLD: UTTAR PRADESH (Phase 8).
## Supports New Game, Continue (wired to SaveManager), Settings, Credits, Exit (PC),
## and district selection (Varanasi, Lucknow, Noida).

@onready var _title_label: Label = %TitleLabel
@onready var _district_info_label: Label = %DistrictInfoLabel
@onready var _district_buttons: HBoxContainer = %DistrictButtons
@onready var _new_game_btn: Button = %NewGameButton
@onready var _continue_btn: Button = %ContinueButton
@onready var _settings_btn: Button = %SettingsButton
@onready var _credits_btn: Button = %CreditsButton
@onready var _exit_btn: Button = %ExitButton
@onready var _settings_menu: SettingsMenu = %SettingsMenu
@onready var _credits_panel: CreditsPanel = %CreditsPanel


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if _title_label != null:
		_title_label.text = GameManager.GAME_TITLE
	if _new_game_btn != null:
		_new_game_btn.pressed.connect(_on_new_game_pressed)
	if _continue_btn != null:
		_continue_btn.pressed.connect(_on_continue_pressed)
	if _settings_btn != null and _settings_menu != null:
		_settings_btn.pressed.connect(func() -> void:
			_settings_menu.open_menu()
		)
		_settings_menu.closed.connect(_refresh_continue_button)
	if _credits_btn != null and _credits_panel != null:
		_credits_btn.pressed.connect(func() -> void:
			_credits_panel.visible = true
		)
	if _exit_btn != null:
		_exit_btn.visible = OS.has_feature("pc")
		_exit_btn.pressed.connect(func() -> void:
			get_tree().quit()
		)

	_populate_district_buttons()
	_refresh_district_info()
	_refresh_continue_button()


func _populate_district_buttons() -> void:
	if _district_buttons == null:
		return
	for child in _district_buttons.get_children():
		child.queue_free()
	for district in DistrictRegistry.get_all_districts():
		if not bool(district.get("unlocked", false)):
			continue
		var btn := Button.new()
		btn.text = String(district["display_name"]).replace("-Inspired District", "")
		var did: StringName = district["id"]
		btn.pressed.connect(func() -> void:
			DistrictRegistry.set_active_district(did)
			_refresh_district_info()
		)
		_district_buttons.add_child(btn)


func _refresh_district_info() -> void:
	if _district_info_label == null:
		return
	var info := DistrictRegistry.get_district(DistrictRegistry.active_district_id)
	if info.is_empty():
		return
	_district_info_label.text = "%s — %s\nTarget: %s | Size: %dx%dm" % [
		info["display_name"],
		info["subtitle"],
		info["phase_target"],
		int(info["approx_size_m"].x),
		int(info["approx_size_m"].y),
	]


func _refresh_continue_button() -> void:
	if _continue_btn == null:
		return
	var sm := get_node_or_null("/root/SaveManager")
	var has_save: bool = sm != null and bool(sm.has_save("slot_0"))
	_continue_btn.disabled = not has_save
	if has_save:
		var data: Dictionary = sm.load_game("slot_0")
		var d_name := String(data.get("active_district", "varanasi")).capitalize()
		var trust := int(round(float(data.get("mohalla_trust", 25.0))))
		_continue_btn.text = "Continue (%s • %d%% Trust)" % [d_name, trust]
	else:
		_continue_btn.text = "Continue"


func _on_new_game_pressed() -> void:
	GameManager.start_new_game()


func _on_continue_pressed() -> void:
	GameManager.continue_game()
