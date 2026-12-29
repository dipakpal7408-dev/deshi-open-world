class_name FlowComboComponent
extends Node
## Tracks VEERJAAL's Flow Combo meter (swing, patang glide, and landing chains).
## Higher flow grants a speed bonus and activates the golden dor trail.

signal flow_changed(meter: float, combo_count: int, golden_trail_active: bool)

@export var max_flow: float = 100.0
@export var decay_per_second: float = 8.0
@export var decay_delay: float = 3.0
@export var golden_threshold: float = 40.0
@export var max_speed_bonus: float = 0.25

var flow_meter: float = 0.0
var combo_count: int = 0
var _decay_pause_timer: float = 0.0
var _last_action: StringName = &""


func _process(delta: float) -> void:
	if flow_meter <= 0.0:
		return
	if _decay_pause_timer > 0.0:
		_decay_pause_timer = maxf(0.0, _decay_pause_timer - delta)
		return
	var prev_golden := is_golden_trail_active()
	flow_meter = maxf(0.0, flow_meter - decay_per_second * delta)
	if flow_meter <= 0.0:
		combo_count = 0
		_last_action = &""
	if prev_golden != is_golden_trail_active() or flow_meter == 0.0:
		flow_changed.emit(flow_meter, combo_count, is_golden_trail_active())


func register_chain_action(action_name: StringName, gain: float = 18.0) -> void:
	var multiplier: float = 1.25 if action_name != _last_action else 0.75
	_last_action = action_name
	combo_count += 1
	flow_meter = minf(max_flow, flow_meter + gain * multiplier)
	_decay_pause_timer = decay_delay
	flow_changed.emit(flow_meter, combo_count, is_golden_trail_active())


func is_golden_trail_active() -> bool:
	return flow_meter >= golden_threshold


func get_speed_multiplier() -> float:
	return 1.0 + (flow_meter / max_flow) * max_speed_bonus


func reset_flow() -> void:
	flow_meter = 0.0
	combo_count = 0
	_last_action = &""
	flow_changed.emit(0.0, 0, false)
