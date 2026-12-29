class_name RunawayKite
extends Node3D
## Runaway patang (kite) collectible for the Rooftop Kite Chase signature event (V2 Section 2).

signal collected(kite: RunawayKite)

@export var bob_amplitude: float = 0.45
@export var bob_speed: float = 2.4
@export var spin_speed: float = 1.6
@export var collect_radius: float = 2.8

var is_collected: bool = false
var _base_y: float = 0.0
var _time: float = 0.0


func _ready() -> void:
	add_to_group(&"patang_collectible")
	_base_y = position.y


func _process(delta: float) -> void:
	if is_collected:
		return
	_time += delta
	position.y = _base_y + sin(_time * bob_speed) * bob_amplitude
	rotation.y += spin_speed * delta


func try_collect(actor_pos: Vector3) -> bool:
	if is_collected:
		return false
	if global_position.distance_to(actor_pos) <= collect_radius:
		is_collected = true
		visible = false
		collected.emit(self)
		return true
	return false
