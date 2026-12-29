class_name WantedSystem
extends Node
## Three-level fictional police/wanted system (Section 7):
## 0 = NONE, 1 = INVESTIGATION, 2 = ACTIVE_PURSUIT, 3 = HIGH_INTENSITY_PURSUIT.
## Wanted level rises ONLY from defined game events, never randomly.

signal wanted_level_changed(level: int, label: String)

enum WantedLevel { NONE = 0, INVESTIGATION = 1, ACTIVE_PURSUIT = 2, HIGH_INTENSITY = 3 }

const DEFINED_EVENTS: Dictionary = {
	&"property_damage": 1,
	&"reckless_driving": 1,
	&"civilian_disturbance": 2,
	&"patrol_evasion": 1,
}

@export var decay_seconds_per_level: float = 12.0
@export var max_patrol_units: int = 3

var current_level: int = WantedLevel.NONE
var _decay_timer: float = 0.0


func _process(delta: float) -> void:
	if current_level <= WantedLevel.NONE:
		return
	_decay_timer -= delta
	if _decay_timer <= 0.0:
		set_wanted_level(current_level - 1)


func report_defined_event(event_id: StringName) -> bool:
	if not DEFINED_EVENTS.has(event_id):
		return false
	var inc: int = int(DEFINED_EVENTS[event_id])
	set_wanted_level(mini(WantedLevel.HIGH_INTENSITY, current_level + inc))
	return true


func set_wanted_level(level: int) -> void:
	var clamped := clampi(level, WantedLevel.NONE, WantedLevel.HIGH_INTENSITY)
	if clamped == current_level:
		_decay_timer = decay_seconds_per_level
		return
	current_level = clamped
	_decay_timer = decay_seconds_per_level if current_level > 0 else 0.0
	wanted_level_changed.emit(current_level, get_level_label())


func clear_wanted() -> void:
	set_wanted_level(WantedLevel.NONE)


func get_level_label() -> String:
	match current_level:
		WantedLevel.INVESTIGATION:
			return "Wanted 1: Investigation"
		WantedLevel.ACTIVE_PURSUIT:
			return "Wanted 2: Active Pursuit"
		WantedLevel.HIGH_INTENSITY:
			return "Wanted 3: High-Intensity Pursuit"
		_:
			return "Wanted: Clear"
