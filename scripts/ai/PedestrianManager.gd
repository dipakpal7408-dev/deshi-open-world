class_name PedestrianManager
extends Node
## Capped and pooled pedestrian spawner to enforce mobile performance budgets.

@export var max_active_citizens: int = 6
@export var citizen_scene: PackedScene

var active_citizens: Array[CitizenNPC] = []


func spawn_capped_citizens(parent: Node3D, center: Vector3, count: int) -> void:
	clear_citizens()
	if citizen_scene == null or parent == null:
		return
	var target_count := mini(count, max_active_citizens)
	for i in range(target_count):
		var npc := citizen_scene.instantiate() as CitizenNPC
		if npc == null:
			continue
		var angle := (TAU / float(maxi(1, target_count))) * float(i)
		var start := center + Vector3(cos(angle) * 6.0, 0.5, sin(angle) * 6.0)
		var wp1 := center + Vector3(cos(angle + 0.8) * 10.0, 0.5, sin(angle + 0.8) * 10.0)
		var wp2 := center + Vector3(cos(angle - 0.8) * 10.0, 0.5, sin(angle - 0.8) * 10.0)
		parent.add_child(npc)
		npc.global_position = start
		npc.set_waypoints([wp1, wp2, start])
		active_citizens.append(npc)


func clear_citizens() -> void:
	for npc in active_citizens:
		if is_instance_valid(npc):
			npc.queue_free()
	active_citizens.clear()
