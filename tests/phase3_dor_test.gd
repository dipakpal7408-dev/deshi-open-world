extends SceneTree
## Headless tests for Phase 3 (Dor Shakti Powers & Flow Combo).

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
	var player_scene := load("res://scenes/player/Veerjaal.tscn") as PackedScene
	_assert(player_scene != null, "Veerjaal.tscn loaded")
	var player := player_scene.instantiate() as VeerjaalController
	_assert(player != null, "Veerjaal instantiates")
	if player != null:
		root.add_child(player)
		_assert(player.dor != null, "Veerjaal has DorShaktiComponent")
		_assert(player.flow != null, "Veerjaal has FlowComboComponent")

		# 1. Test FlowComboComponent
		if player.flow != null:
			_assert(not player.flow.is_golden_trail_active(), "Golden trail initially off")
			player.flow.register_chain_action(&"dor_swing", 25.0)
			player.flow.register_chain_action(&"patang_glide", 25.0)
			_assert(player.flow.is_golden_trail_active(), "Golden trail activates >= 40 flow")
			_assert(player.flow.get_speed_multiplier() > 1.0, "Flow grants speed multiplier > 1.0")
			player.flow.reset_flow()
			_assert(is_equal_approx(player.flow.flow_meter, 0.0), "Flow resets cleanly")

		# 2. Test DorShaktiComponent attach, swing physics, release & cooldown
		if player.dor != null:
			# Invalid target (none) should fail gracefully
			player.dor.has_valid_target = false
			_assert(not player.dor.try_attach(), "Dor rejects invalid target")

			# Out-of-range target should fail gracefully
			player.dor.has_valid_target = true
			player.dor.current_target_pos = Vector3(0, 100, 0)
			_assert(not player.dor.try_attach(), "Dor rejects out-of-range target")

			# Valid target within range
			player.dor.current_target_pos = Vector3(0, 10, -6)
			_assert(player.dor.try_attach(), "Dor attaches to valid target")
			_assert(player.dor.is_swinging, "Dor is_swinging == true after attach")

			# Swing physics keeps speed bounded
			var v := player.dor.apply_swing_physics(Vector3(0, -10, -10), Vector3.FORWARD, 24.0, 0.016)
			_assert(v.length() <= player.dor.max_swing_speed + 0.01, "Swing velocity respects max_swing_speed")

			# Release applies upward boost and starts cooldown
			var boost := player.dor.release(true)
			_assert(not player.dor.is_swinging, "Dor is_swinging == false after release")
			_assert(boost.y > 0.0, "Dor release provides upward arc boost")
			_assert(player.dor.cooldown_remaining > 0.0, "Dor cooldown starts on release")
			_assert(not player.dor.try_attach(), "Dor cannot reattach during cooldown")

		player.queue_free()

	if _failures.is_empty():
		print("ALL PHASE 3 DOR SHAKTI TESTS PASSED.")
		quit(0)
	else:
		printerr("PHASE 3 DOR SHAKTI TESTS FAILED (%d failures)." % _failures.size())
		quit(1)
