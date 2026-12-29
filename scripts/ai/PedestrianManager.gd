class_name PedestrianManager
extends Node
## Capped, pooled pedestrian spawner to minimize allocations and GC churn on Android.

@export var max_active_citizens: int = 6
@export var citizen_scene: PackedScene

var active_citizens: Array[CitizenNPC] = []
var _pool: Array[CitizenNPC] = []
var _pool_parent: Node3D = null


func spawn_capped_citizens(parent: Node3D, center: Vector3, count: int) -> void:
	clear_citizens()
	if citizen_scene == null or parent == null:
		return
	_pool_parent = parent
	var target_count := mini(count, max_active_citizens)
	for i in range(target_count):
		var npc := _acquire_citizen(parent)
		if npc == null:
			continue
		var angle := (TAU / float(maxi(1, target_count))) * float(i)
		var start := center + Vector3(cos(angle) * 6.0, 0.5, sin(angle) * 6.0)
		var wp1 := center + Vector3(cos(angle + 0.8) * 10.0, 0.5, sin(angle + 0.8) * 10.0)
		var wp2 := center + Vector3(cos(angle - 0.8) * 10.0, 0.5, sin(angle - 0.8) * 10.0)
		npc.global_position = start
		npc.visible = true
		npc.process_mode = Node.PROCESS_MODE_INHERIT
		npc.set_waypoints([wp1, wp2, start])
		active_citizens.append(npc)


func _acquire_citizen(parent: Node3D) -> CitizenNPC:
	while not _pool.is_empty():
		var reused := _pool.pop_back() as CitizenNPC
		if is_instance_valid(reused):
			if reused.get_parent() != parent:
				if reused.get_parent() != null:
					reused.get_parent().remove_child(reused)
				parent.add_child(reused)
			return reused
	var created := citizen_scene.instantiate() as CitizenNPC
	if created != null:
		parent.add_child(created)
	return created


func clear_citizens() -> void:
	for npc in active_citizens:
		if is_instance_valid(npc):
			npc.visible = false
			npc.process_mode = Node.PROCESS_MODE_DISABLED
			npc.velocity = Vector3.ZERO
			if not _pool.has(npc):
				_pool.append(npc)
	active_citizens.clear()


func get_pool_size() -> int:
	var valid := 0
	for npc in _pool:
		if is_instance_valid(npc):
			valid += 1
	return valid


func release_pool() -> void:
	clear_citizens()
	for npc in _pool:
		if is_instance_valid(npc):
			npc.queue_free()
	_pool.clear()
	_pool_parent = null
