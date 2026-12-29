extends SceneTree
## Headless tests for Phase 5 (Combat, Enemies, Sheru Companion, Capped Citizens).

var _failures: Array[String] = []


func _init() -> void:
	call_deferred(&"_run_tests")


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
		push_error("FAIL: " + msg)
	else:
		print("PASS: " + msg)


func _run_tests() -> void:
	var world_scene := load("res://scenes/world/World.tscn") as PackedScene
	var world := world_scene.instantiate() as WorldManager
	_assert(world != null, "World.tscn instantiates")
	if world != null:
		root.add_child(world)
		var player := world.get_node_or_null("%Veerjaal") as VeerjaalController
		var sheru := world.get_node_or_null("%Sheru") as SheruAI
		var ped_mgr := world.get_node_or_null("%PedestrianManager") as PedestrianManager
		var enemy_container := world.get_node_or_null("%EnemyContainer")

		_assert(player != null and player.combat != null, "Veerjaal has CombatComponent")
		_assert(sheru != null, "Sheru companion is present in World")
		_assert(ped_mgr != null, "PedestrianManager is present in World")
		_assert(ped_mgr != null and ped_mgr.active_citizens.size() <= ped_mgr.max_active_citizens, "Pedestrians are capped <= max_active_citizens")
		_assert(enemy_container != null and enemy_container.get_child_count() >= 2, "Both enemy types spawned in district")

		# Test melee combat & enemy defeat
		if player != null and player.combat != null and enemy_container != null and enemy_container.get_child_count() > 0:
			var enemy := enemy_container.get_child(0) as EnemyAI
			_assert(enemy != null, "Enemy is EnemyAI")
			if enemy != null:
				enemy.global_position = player.global_position + Vector3(0, 0, -1.5)
				player.combat.try_attack(Vector3.FORWARD)
				_assert(enemy.current_health < enemy.max_health, "Player melee attack damages enemy")
				enemy.take_combat_damage(500.0, player.global_position)
				_assert(enemy.is_defeated(), "Enemy enters DEFEATED state at 0 HP")

		# Test dodge invulnerability
		if player != null and player.combat != null:
			_assert(player.combat.try_dodge(Vector3.RIGHT, Vector3.FORWARD), "Player dodge starts")
			_assert(player.combat.is_invulnerable, "Player is invulnerable during dodge")

		world.queue_free()

	if _failures.is_empty():
		print("ALL PHASE 5 COMBAT & AI TESTS PASSED.")
		quit(0)
	else:
		printerr("PHASE 5 COMBAT & AI TESTS FAILED (%d failures)." % _failures.size())
		quit(1)
