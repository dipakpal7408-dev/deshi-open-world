extends SceneTree
## Headless tests for Phase 6 (Missions, Tuntun NPC, Boss, and Validated Atomic Save/Load).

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
	# 1. Test MissionManager (3 story + 1 boss)
	var mm := MissionManager.new()
	_assert(MissionManager.MISSIONS.size() == 4, "MissionManager has 3 story missions + 1 boss")
	var m1 := mm.start_next_mission()
	_assert(m1.get("id") == &"mission_01_ghat_patang", "First mission is mission_01_ghat_patang")
	mm.register_enemy_defeated(false)
	_assert(mm.completed_missions.has(&"mission_01_ghat_patang"), "First mission completes on 1 enemy defeat")
	_assert(mm.start_mission(&"mission_04_boss_kaal_net"), "Boss mission starts")
	mm.register_enemy_defeated(false)
	_assert(not mm.completed_missions.has(&"mission_04_boss_kaal_net"), "Boss mission ignores non-boss defeat")
	mm.register_enemy_defeated(true)
	_assert(mm.completed_missions.has(&"mission_04_boss_kaal_net"), "Boss mission completes on boss defeat")
	mm.free()

	# 2. Test SaveManager validation, atomic save, and corrupted save fallback
	var sm := root.get_node_or_null("SaveManager")
	_assert(sm != null, "SaveManager autoload is present")
	if sm != null:
		var test_slot := "test_slot_phase6"
		sm.delete_save(test_slot)
		var payload := {
			"schema_version": 1,
			"active_district": "lucknow",
			"mohalla_trust": 72.5,
			"completed_missions": ["mission_01_ghat_patang"],
			"active_mission_id": "",
			"player_health": 88.0,
		}
		_assert(sm.save_game(payload, test_slot), "SaveManager saves valid payload")
		var loaded: Dictionary = sm.load_game(test_slot)
		_assert(loaded.get("active_district") == "lucknow", "Loaded active_district == 'lucknow'")
		_assert(is_equal_approx(float(loaded.get("mohalla_trust", 0.0)), 72.5), "Loaded mohalla_trust == 72.5")
		_assert(loaded.get("completed_missions", []).has("mission_01_ghat_patang"), "Loaded completed_missions preserved")

		# Corrupt primary file and verify safe fallback to defaults
		var f := FileAccess.open(sm.get_save_path(test_slot), FileAccess.WRITE)
		if f != null:
			f.store_string("{corrupted_json!!")
			f.close()
		var recovered: Dictionary = sm.load_game(test_slot)
		_assert(int(recovered.get("schema_version", 0)) == 1, "Corrupted save falls back safely to valid schema v1")
		_assert(sm.validate_save_dict({"schema_version": 999}).is_empty(), "Rejects invalid schema_version")
		sm.delete_save(test_slot)

	# 3. Test World.tscn has MissionManager and TuntunNPC
	var world_scene := load("res://scenes/world/World.tscn") as PackedScene
	var world := world_scene.instantiate() as WorldManager
	if world != null:
		root.add_child(world)
		_assert(world.get_node_or_null("%MissionManager") != null, "World has MissionManager")
		_assert(world.get_node_or_null("%Tuntun") != null, "World has TuntunNPC")
		_assert(world.save_current_state(), "World saves current state")
		var sm2 := root.get_node_or_null("SaveManager")
		if sm2 != null:
			sm2.delete_save("slot_0")
		world.queue_free()

	if _failures.is_empty():
		print("ALL PHASE 6 MISSIONS & SAVE TESTS PASSED.")
		quit(0)
	else:
		printerr("PHASE 6 MISSIONS & SAVE TESTS FAILED (%d failures)." % _failures.size())
		quit(1)
