extends SceneTree
## Headless tests for Phase 10 (Expansion & QA: all 5 districts unlocked, Compact Car & SUV,
## Boss encounter actor, Sheru collectible hinting, Side Missions, and basic security/budget sanity).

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
	# 1. All 5 districts unlocked & have spawn, nav, anchors, lamps, kites
	var world_scene := load("res://scenes/world/World.tscn") as PackedScene
	var world := world_scene.instantiate() as WorldManager
	_assert(world != null, "World.tscn instantiates")
	if world != null:
		root.add_child(world)
		for did in [&"varanasi", &"lucknow", &"noida", &"industrial", &"residential"]:
			var ok := world.load_district(did)
			_assert(ok, "District '%s' loads cleanly" % String(did))
			var reg := root.get_node_or_null("DistrictRegistry")
			_assert(reg != null and bool(reg.get_district(did).get("unlocked", false)), "District '%s' is unlocked" % String(did))
			if world.active_district != null:
				_assert(world.active_district.player_spawn != null, "District '%s' has PlayerSpawn" % String(did))
				_assert(world.active_district.nav_region != null, "District '%s' has NavigationRegion3D" % String(did))
				var kite_count := 0
				for c in world.active_district.get_children():
					if c is RunawayKite:
						kite_count += 1
				_assert(kite_count >= 3, "District '%s' has >= 3 RunawayKites" % String(did))

		# 2. Verify all 3 vehicle types
		for vpath in [
			"res://scenes/vehicles/DesiMotorcycle.tscn",
			"res://scenes/vehicles/DesiCompactCar.tscn",
			"res://scenes/vehicles/DesiSUV.tscn",
		]:
			var vp := load(vpath) as PackedScene
			_assert(vp != null, "Vehicle scene loads: %s" % vpath)
			if vp != null:
				var v := vp.instantiate() as VehicleController
				_assert(v != null, "Vehicle instantiates as VehicleController: %s" % vpath)
				if v != null:
					root.add_child(v)
					v.apply_drive_input(1.0, 0.2, false, 0.1)
					_assert(v.velocity.length() > 0.05, "Vehicle drives forward: %s" % vpath)
					v.free()

		# 3. Verify Boss actor
		var boss_scene := load("res://scenes/enemies/EnemyBossKaalNet.tscn") as PackedScene
		_assert(boss_scene != null, "EnemyBossKaalNet.tscn loads")
		if boss_scene != null:
			var boss := boss_scene.instantiate() as EnemyAI
			_assert(boss != null and boss.is_boss and boss.max_health >= 200.0, "Boss actor has is_boss=true and HP >= 200")
			if boss != null:
				boss.free()

		# 4. Verify Sheru collectible hinting
		var sheru := world.get_node_or_null("%Sheru") as SheruAI
		_assert(sheru != null, "Sheru present in World")
		if sheru != null:
			world.load_district(&"varanasi")
			sheru.global_position = Vector3(-12, 13, 2)
			var spotted := sheru.find_nearest_collectible()
			_assert(spotted != null, "Sheru detects nearby uncollected RunawayKite")

		# 5. Verify side missions + main missions total = 8
		var mm := world.get_node_or_null("%MissionManager") as MissionManager
		_assert(mm != null and mm.get_all_mission_count() == 8, "MissionManager has 4 main + 4 side missions (8 total)")
		if mm != null:
			_assert(mm.start_side_mission(&"side_01_kite_chase"), "Side mission 'side_01_kite_chase' starts")

		# 6. Verify extra vehicle spawns alongside DesiMotorcycle
		_assert(get_nodes_in_group(&"vehicles").size() >= 2, "World spawns >= 2 drivable vehicles per district")

		world.queue_free()

	if _failures.is_empty():
		print("ALL PHASE 10 EXPANSION & QA TESTS PASSED.")
		quit(0)
	else:
		printerr("PHASE 10 TESTS FAILED (%d failures)." % _failures.size())
		quit(1)
