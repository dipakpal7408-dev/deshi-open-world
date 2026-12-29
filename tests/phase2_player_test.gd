extends SceneTree
## Headless tests for Phase 2 (Player: VEERJAAL, ThirdPersonCamera, HealthComponent, TouchControls).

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
	# 1. Instantiate Veerjaal scene inside root so _ready() runs
	var player_scene := load("res://scenes/player/Veerjaal.tscn") as PackedScene
	_assert(player_scene != null, "Veerjaal.tscn loaded")
	if player_scene != null:
		var player := player_scene.instantiate() as VeerjaalController
		_assert(player != null, "Veerjaal.tscn instantiates as VeerjaalController")
		if player != null:
			root.add_child(player)
			_assert(is_equal_approx(player.coyote_time, 0.10), "Coyote time is 0.10s")
			_assert(is_equal_approx(player.jump_buffer_time, 0.15), "Jump buffer time is 0.15s")
			_assert(player.health != null, "Veerjaal has HealthComponent")

			var anim_player := player.get_node_or_null("AnimationPlayer") as AnimationPlayer
			_assert(anim_player != null, "Veerjaal has AnimationPlayer")
			if anim_player != null:
				for clip in [&"idle", &"walk", &"run", &"jump", &"fall", &"land"]:
					_assert(anim_player.has_animation(clip), "AnimationPlayer has clip '%s'" % String(clip))

			var anim_tree := player.get_node_or_null("AnimationTree") as AnimationTree
			_assert(anim_tree != null and anim_tree.active, "AnimationTree is present and active")

			for part_path in ["%Head", "%HairCrown", "%EyeL", "%EyeR", "%BrowL", "%BrowR", "%Nose", "%Mouth", "%HandL", "%HandR", "%FootL", "%FootR"]:
				_assert(player.get_node_or_null(part_path) != null, "Veerjaal has articulated part: %s" % part_path)

			# Test HealthComponent damage + death + respawn
			if player.health != null:
				player.health.invulnerability_duration = 0.0
				player.health.take_damage(40.0)
				_assert(is_equal_approx(player.health.current_health, 60.0), "Health drops to 60 after 40 damage")
				player.health.take_damage(60.0)
				_assert(is_equal_approx(player.health.current_health, 100.0) and not player.health.is_dead, "Player auto-respawns with 100 HP on death")

			player.queue_free()

	# 2. Instantiate ThirdPersonCamera & TouchControls
	for path in ["res://scenes/camera/ThirdPersonCamera.tscn", "res://scenes/ui/TouchControls.tscn", "res://scenes/world/TestGround.tscn"]:
		var packed := load(path) as PackedScene
		_assert(packed != null, "Loaded %s" % path)
		if packed != null:
			var inst := packed.instantiate()
			_assert(inst != null, "Instantiated %s" % path)
			if inst != null:
				inst.free()

	if _failures.is_empty():
		print("ALL PHASE 2 PLAYER TESTS PASSED.")
		quit(0)
	else:
		printerr("PHASE 2 PLAYER TESTS FAILED (%d failures)." % _failures.size())
		quit(1)
