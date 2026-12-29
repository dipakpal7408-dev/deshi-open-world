class_name HealthComponent
extends Node
## Modular health, damage, and respawn state component for VEERJAAL and actors.

signal health_changed(current: float, maximum: float)
signal damaged(amount: float)
signal died
signal respawned

@export var max_health: float = 100.0
@export var invulnerability_duration: float = 0.5

var current_health: float = 100.0
var is_dead: bool = false
var _invuln_timer: float = 0.0


func _ready() -> void:
	current_health = max_health
	health_changed.emit(current_health, max_health)


func _process(delta: float) -> void:
	if _invuln_timer > 0.0:
		_invuln_timer = maxf(0.0, _invuln_timer - delta)


func take_damage(amount: float) -> bool:
	if is_dead or amount <= 0.0 or _invuln_timer > 0.0:
		return false
	current_health = maxf(0.0, current_health - amount)
	_invuln_timer = invulnerability_duration
	damaged.emit(amount)
	health_changed.emit(current_health, max_health)
	if current_health <= 0.0:
		is_dead = true
		died.emit()
	return true


func heal(amount: float) -> void:
	if is_dead or amount <= 0.0:
		return
	current_health = minf(max_health, current_health + amount)
	health_changed.emit(current_health, max_health)


func reset_for_respawn() -> void:
	is_dead = false
	_invuln_timer = invulnerability_duration
	current_health = max_health
	health_changed.emit(current_health, max_health)
	respawned.emit()
