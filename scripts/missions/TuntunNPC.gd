class_name TuntunNPC
extends Node3D
## Tuntun mission-giver NPC. Detects VEERJAAL within interaction range and emits
## interaction prompts + dialogue when triggered.

signal player_nearby_changed(is_nearby: bool)
signal interacted(npc: TuntunNPC)

@export var interaction_radius: float = 3.5

var _player_nearby: bool = false
var _player: Node3D = null


func _process(_delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		for n in get_tree().get_nodes_in_group(&"player"):
			if n is Node3D:
				_player = n as Node3D
				break
	if _player == null:
		return

	var now_near := global_position.distance_to(_player.global_position) <= interaction_radius
	if now_near != _player_nearby:
		_player_nearby = now_near
		player_nearby_changed.emit(_player_nearby)

	if _player_nearby and Input.is_action_just_pressed(&"interact"):
		interacted.emit(self)


func trigger_interact() -> void:
	if _player_nearby:
		interacted.emit(self)
