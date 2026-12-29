extends SceneTree
## Headless tests for Phase 9 (LoadingCinematic upgrade, AudioManager, AtmosphereController,
## RunawayKite collectibles, expanded Varanasi/Lucknow/Noida & Industrial/Residential district slots).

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
	# 1. AudioManager autoload & original synthesized SFX
	var am := root.get_node_or_null("AudioManager")
	_assert(am != null, "AudioManager autoload is present")
	if am != null:
		for sfx_id in [&"ui_click", &"dor_attach", &"kite_catch", &"mission_complete", &"diya_chime"]:
			_assert(am.play_sfx(sfx_id), "AudioManager plays SFX '%s'" % String(sfx_id))
		_assert(not am.play_optional_vo(&"loading_vo_hi"), "Missing optional Hindi VO fails gracefully without crashing")

	# 2. All 5 modular UP districts registered & loadable
	var reg := root.get_node_or_null("DistrictRegistry")
	_assert(reg != null, "DistrictRegistry present")
	if reg != null:
		for did in [&"varanasi", &"lucknow", &"noida", &"industrial", &"residential"]:
			_assert(reg.has_district(did), "DistrictRegistry contains '%s'" % String(did))
			var info: Dictionary = reg.get_district(did)
			var packed := load(String(info.get("scene_path", ""))) as PackedScene
			_assert(packed != null, "District scene loads: %s" % String(did))

	# 3. LoadingCinematic includes VEERJAAL, KaalNetSilhouette, and StormRain
	var load_scene := load("res://scenes/loading/LoadingCinematic.tscn") as PackedScene
	_assert(load_scene != null, "LoadingCinematic.tscn loaded")
	if load_scene != null:
		var lc := load_scene.instantiate()
		root.add_child(lc)
		_assert(lc.get_node_or_null("%VeerjaalHero") != null, "LoadingCinematic displays VEERJAAL hero")
		_assert(lc.get_node_or_null("%KaalNetSilhouette") != null, "LoadingCinematic displays original KaalNetSilhouette")
		_assert(lc.get_node_or_null("%StormRain") != null, "LoadingCinematic has StormRain particles")
		lc.free()

	# 4. RunawayKite collection
	var kite_scene := load("res://scenes/world/RunawayKite.tscn") as PackedScene
	_assert(kite_scene != null, "RunawayKite.tscn loaded")
	if kite_scene != null:
		var kite := kite_scene.instantiate() as RunawayKite
		root.add_child(kite)
		kite.global_position = Vector3(5, 5, 5)
		_assert(not kite.try_collect(Vector3(20, 5, 5)), "RunawayKite ignores far player")
		_assert(kite.try_collect(Vector3(5.5, 5, 5)), "RunawayKite collects when nearby")
		_assert(kite.is_collected and not kite.visible, "RunawayKite hides after collection")
		kite.free()

	# 5. World + AtmosphereController + expanded districts + kites
	var world_scene := load("res://scenes/world/World.tscn") as PackedScene
	var world := world_scene.instantiate() as WorldManager
	if world != null:
		root.add_child(world)
		var atmos := world.get_node_or_null("%AtmosphereController") as AtmosphereController
		_assert(atmos != null, "World has AtmosphereController")
		if atmos != null:
			atmos.apply_mood(AtmosphereController.Mood.DUSK_DIYA)
			_assert(atmos.get_current_mood_label().find("Diya") != -1, "Dusk/Diya mood applied")
			_assert(not atmos.is_raining(), "No rain during Evening Diya Festival")
			atmos.apply_mood(AtmosphereController.Mood.MONSOON_NIGHT)
			_assert(atmos.is_raining(), "Rain enabled during Monsoon Night")
			atmos.apply_mood(AtmosphereController.Mood.CLEAR_DAY)
			_assert(not atmos.is_raining(), "Rain stopped during Clear Day")
			atmos.apply_mood(AtmosphereController.Mood.GOLDEN_HOUR)

		for did in [&"varanasi", &"lucknow", &"noida"]:
			world.load_district(did)
			var kite_count := 0
			if world.active_district != null:
				for c in world.active_district.get_children():
					if c is RunawayKite:
						kite_count += 1
			_assert(kite_count >= 3, "Expanded district '%s' has >= 3 RunawayKites" % String(did))

		world.queue_free()

	if _failures.is_empty():
		print("ALL PHASE 9 ATMOSPHERE, AUDIO & DISTRICT TESTS PASSED.")
		quit(0)
	else:
		printerr("PHASE 9 TESTS FAILED (%d failures)." % _failures.size())
		quit(1)
