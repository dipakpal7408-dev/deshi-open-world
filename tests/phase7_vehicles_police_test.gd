extends SceneTree
## Headless tests for Phase 7 (Vehicles & Fictional Police/Wanted System).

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
		var bike := world.get_node_or_null("%DesiMotorcycle") as VehicleController
		var player := world.get_node_or_null("%Veerjaal") as VeerjaalController
		var cam := world.get_node_or_null("%ThirdPersonCamera") as ThirdPersonCamera
		var wanted := world.get_node_or_null("%WantedSystem") as WantedSystem
		var patrol_container := world.get_node_or_null("%PatrolContainer")

		_assert(bike != null, "DesiMotorcycle is present in World")
		if bike != null and player != null:
			bike.global_position = player.global_position + Vector3(1.5, 0.0, 0.0)
			_assert(bike.can_enter(player), "Player can enter DesiMotorcycle when nearby")
			_assert(bike.enter_vehicle(player, cam), "Player enters DesiMotorcycle")
			_assert(bike.is_occupied and not player.visible, "Vehicle occupied and player hidden")
			bike.apply_drive_input(1.0, 0.5, false, 0.1)
			_assert(bike.velocity.length() > 0.1, "Vehicle accelerates on throttle input")
			bike.exit_vehicle()
			_assert(not bike.is_occupied and player.visible, "Player exits DesiMotorcycle cleanly")

		_assert(wanted != null, "WantedSystem is present in World")
		if wanted != null:
			_assert(wanted.current_level == WantedSystem.WantedLevel.NONE, "Wanted starts at NONE")
			_assert(not wanted.report_defined_event(&"unknown_random_event"), "Wanted rejects undefined events")
			_assert(wanted.report_defined_event(&"reckless_driving"), "Wanted rises on defined event")
			_assert(wanted.current_level == WantedSystem.WantedLevel.INVESTIGATION, "Wanted level is INVESTIGATION (1)")
			_assert(patrol_container != null and patrol_container.get_child_count() == 1, "1 FictionalPatrolUnit spawned at Wanted 1")
			wanted.report_defined_event(&"civilian_disturbance")
			_assert(wanted.current_level == WantedSystem.WantedLevel.HIGH_INTENSITY, "Wanted rises to HIGH_INTENSITY (3)")
			wanted.clear_wanted()
			_assert(wanted.current_level == WantedSystem.WantedLevel.NONE, "Wanted clears to NONE")

		world.queue_free()

	if _failures.is_empty():
		print("ALL PHASE 7 VEHICLES & POLICE TESTS PASSED.")
		quit(0)
	else:
		printerr("PHASE 7 VEHICLES & POLICE TESTS FAILED (%d failures)." % _failures.size())
		quit(1)
