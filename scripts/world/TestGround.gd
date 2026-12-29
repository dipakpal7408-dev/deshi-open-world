extends Node3D
## Phase 1 TestGround scene controller.
## Provides a clean orbit/fly preview camera over the Varanasi rooftop test block
## and district preview beacons for Varanasi, Lucknow, and Noida.

@onready var _camera_pivot: Node3D = %CameraPivot
@onready var _district_banner: Label = %DistrictBannerLabel
@onready var _back_button: Button = %BackToMenuButton

var _orbit_angle: float = 0.0
const ORBIT_SPEED: float = 0.25


func _ready() -> void:
	if _back_button != null:
		_back_button.pressed.connect(_on_back_pressed)
	_update_banner()


func _process(delta: float) -> void:
	var input_dir := Input.get_axis(&"move_left", &"move_right")
	if absf(input_dir) > 0.05:
		_orbit_angle += input_dir * 1.4 * delta
	else:
		_orbit_angle += ORBIT_SPEED * delta

	if _camera_pivot != null:
		_camera_pivot.rotation.y = _orbit_angle


func _update_banner() -> void:
	if _district_banner == null:
		return
	var info := DistrictRegistry.get_district(DistrictRegistry.active_district_id)
	if not info.is_empty():
		_district_banner.text = "Active District: %s (%s)" % [
			info["display_name"], info["subtitle"]
		]


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/main/Main.tscn")
