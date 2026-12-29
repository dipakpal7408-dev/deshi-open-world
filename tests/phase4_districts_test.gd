extends SceneTree
## Headless tests for Phase 4 (WorldManager + Varanasi, Lucknow, and Noida districts).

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
	_assert(world_scene != null, "World.tscn loaded")
	var world := world_scene.instantiate() as WorldManager
	_assert(world != null, "World.tscn instantiates as WorldManager")
	if world != null:
		root.add_child(world)
		for did in [&"varanasi", &"lucknow", &"noida"]:
			var ok := world.load_district(did)
			_assert(ok, "WorldManager loaded district '%s'" % String(did))
			if ok and world.active_district != null:
				_assert(world.active_district.player_spawn != null, "District '%s' has PlayerSpawn" % String(did))
				_assert(world.active_district.nav_region != null, "District '%s' has NavigationRegion3D" % String(did))
				_assert(get_nodes_in_group(&"dor_attachable").size() >= 2, "District '%s' has >= 2 dor_attachable anchors" % String(did))
		world.set_mohalla_trust(80.0)
		_assert(is_equal_approx(world.mohalla_trust, 80.0), "Mohalla trust updates to 80%")
		world.queue_free()

	if _failures.is_empty():
		print("ALL PHASE 4 DISTRICT TESTS PASSED.")
		quit(0)
	else:
		printerr("PHASE 4 DISTRICT TESTS FAILED (%d failures)." % _failures.size())
		quit(1)
