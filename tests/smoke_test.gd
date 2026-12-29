extends SceneTree
## Headless smoke test for Phase 1 Foundation.
## Run with: godot --headless --path . --script res://tests/smoke_test.gd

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
	# 1. Verify centralized InputMap actions
	var required_actions: Array[StringName] = [
		&"move_forward", &"move_backward", &"move_left", &"move_right",
		&"jump", &"sprint", &"dor_grapple", &"patang_glide",
		&"attack", &"dodge", &"interact", &"pause", &"camera_aim",
	]
	for act in required_actions:
		_assert(InputMap.has_action(act), "InputMap has action '%s'" % String(act))

	# 2. Verify Audio buses
	var expected_buses: Array[String] = ["Master", "Music", "VoiceOver", "Dialogue", "SFX", "Ambience"]
	for b in expected_buses:
		_assert(AudioServer.get_bus_index(b) != -1, "AudioServer has bus '%s'" % b)

	# 3. Verify DistrictRegistry includes Varanasi, Lucknow, and Noida
	var registry := root.get_node_or_null("DistrictRegistry")
	_assert(registry != null, "DistrictRegistry autoload is present")
	if registry != null:
		for did in [&"varanasi", &"lucknow", &"noida"]:
			_assert(registry.has_district(did), "DistrictRegistry contains '%s'" % String(did))
			var info: Dictionary = registry.get_district(did)
			var scene_path: String = info.get("scene_path", "")
			_assert(ResourceLoader.exists(scene_path), "District scene exists: %s" % scene_path)

	# 4. Verify core scenes load and instantiate cleanly
	var core_scenes: Array[String] = [
		"res://scenes/main/Main.tscn",
		"res://scenes/loading/LoadingCinematic.tscn",
		"res://scenes/world/TestGround.tscn",
	]
	for path in core_scenes:
		var packed := load(path) as PackedScene
		_assert(packed != null, "Loaded PackedScene: %s" % path)
		if packed != null:
			var inst := packed.instantiate()
			_assert(inst != null, "Instantiated scene: %s" % path)
			if inst != null:
				inst.free()

	if _failures.is_empty():
		print("ALL PHASE 1 SMOKE TESTS PASSED.")
		quit(0)
	else:
		printerr("PHASE 1 SMOKE TESTS FAILED (%d failures)." % _failures.size())
		quit(1)
