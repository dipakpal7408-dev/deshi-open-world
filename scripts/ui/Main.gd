extends Control
## Entry scene for DESI OPEN WORLD: UTTAR PRADESH (Phase 1).
## Lets the developer/tester launch into the TestGround or inspect district targets
## (Varanasi, Lucknow, Noida) via the threaded loading screen.

@onready var _title_label: Label = %TitleLabel
@onready var _district_info_label: Label = %DistrictInfoLabel
@onready var _district_buttons: HBoxContainer = %DistrictButtons
@onready var _enter_button: Button = %EnterTestGroundButton


func _ready() -> void:
	if _title_label != null:
		_title_label.text = GameManager.GAME_TITLE
	if _enter_button != null:
		_enter_button.pressed.connect(_on_enter_pressed)
	_populate_district_buttons()
	_refresh_district_info()


func _populate_district_buttons() -> void:
	if _district_buttons == null:
		return
	for child in _district_buttons.get_children():
		child.queue_free()
	for district in DistrictRegistry.get_all_districts():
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


func _on_enter_pressed() -> void:
	GameManager.request_scene_with_loading(GameManager.TEST_GROUND_PATH)
