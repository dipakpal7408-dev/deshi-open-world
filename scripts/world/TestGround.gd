extends Node3D
## Phase 2 TestGround scene controller.
## Spawns VEERJAAL with ThirdPersonCamera, TouchControls toggle, and live Health HUD.

@onready var _player: VeerjaalController = %Veerjaal
@onready var _camera: ThirdPersonCamera = %ThirdPersonCamera
@onready var _touch_controls: TouchControls = %TouchControls
@onready var _district_banner: Label = %DistrictBannerLabel
@onready var _health_bar: ProgressBar = %HealthBar
@onready var _flow_bar: ProgressBar = %FlowBar
@onready var _dor_status_label: Label = %DorStatusLabel
@onready var _toggle_touch_btn: Button = %ToggleTouchButton
@onready var _damage_test_btn: Button = %TestDamageButton
@onready var _back_button: Button = %BackToMenuButton


func _ready() -> void:
	if _player != null and _camera != null:
		_player.set_camera_rig(_camera)
		_camera.set_follow_target(_player)
		if _touch_controls != null:
			_touch_controls.bind_targets(_player, _camera)

	if _player != null and _player.health != null:
		_player.health.health_changed.connect(_on_health_changed)
		_on_health_changed(_player.health.current_health, _player.health.max_health)

	if _player != null and _player.flow != null:
		_player.flow.flow_changed.connect(_on_flow_changed)
		_on_flow_changed(_player.flow.flow_meter, _player.flow.combo_count, _player.flow.is_golden_trail_active())

	if _player != null and _player.dor != null:
		_player.dor.target_updated.connect(_on_dor_target_updated)

	if _toggle_touch_btn != null and _touch_controls != null:
		_toggle_touch_btn.pressed.connect(func() -> void:
			_touch_controls.visible = not _touch_controls.visible
		)
	if _damage_test_btn != null and _player != null and _player.health != null:
		_damage_test_btn.pressed.connect(func() -> void:
			_player.health.take_damage(25.0)
		)
	if _back_button != null:
		_back_button.pressed.connect(_on_back_pressed)

	_update_banner()


func _on_health_changed(current: float, maximum: float) -> void:
	if _health_bar != null:
		_health_bar.max_value = maximum
		_health_bar.value = current


func _on_flow_changed(meter: float, combo: int, golden_active: bool) -> void:
	if _flow_bar != null:
		_flow_bar.value = meter
	if _dor_status_label != null and combo > 0:
		_dor_status_label.text = "Flow x%d %s" % [combo, "(GOLDEN)" if golden_active else ""]


func _on_dor_target_updated(has_valid: bool, _pos: Vector3) -> void:
	if _dor_status_label != null and (_player == null or _player.flow == null or _player.flow.combo_count == 0):
		_dor_status_label.text = "Dor: [E/RMB] Ready" if has_valid else "Dor: Aim at Pylon"


func _update_banner() -> void:
	if _district_banner == null:
		return
	var info := DistrictRegistry.get_district(DistrictRegistry.active_district_id)
	if not info.is_empty():
		_district_banner.text = "Active District: %s (%s)" % [
			info["display_name"], info["subtitle"]
		]


func _on_back_pressed() -> void:
	if _camera != null:
		_camera.set_mouse_capture(false)
	get_tree().change_scene_to_file("res://scenes/main/Main.tscn")
