extends SceneTree
## Headless automated verification for the BGMI/Free Fire-inspired mobile + mouse Controls & HUD upgrade.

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
	# 1. SettingsManager touch_sensitivity persistence & clamping
	var cfg := root.get_node_or_null("SettingsManager")
	_assert(cfg != null, "SettingsManager autoload present")
	if cfg != null:
		cfg.set_value("touch_sensitivity", 0.009, false)
		_assert(is_equal_approx(float(cfg.get_value("touch_sensitivity")), 0.009), "SettingsManager stores touch_sensitivity")
		cfg.set_value("touch_sensitivity", 99.0, false)
		_assert(float(cfg.get_value("touch_sensitivity")) <= 0.015, "touch_sensitivity clamped to safe max")
		cfg.restore_defaults(false)

	# 2. SettingsMenu Control settings UI
	var sm_scene := load("res://scenes/ui/SettingsMenu.tscn") as PackedScene
	_assert(sm_scene != null, "SettingsMenu.tscn loads")
	if sm_scene != null:
		var sm := sm_scene.instantiate() as Control
		root.add_child(sm)
		await process_frame
		var tabs := sm.get_node_or_null("%SettingsTabs") as TabContainer
		_assert(tabs != null and tabs.get_tab_count() == 6, "SettingsMenu retains all 6 tabs")
		_assert(sm.get_node_or_null("%TouchSensSlider") is HSlider, "TouchSensSlider present in Controls tab")
		_assert(sm.get_node_or_null("%OpenHudEditorButton") is Button, "OpenHudEditorButton present in Controls tab")
		sm.queue_free()
		await process_frame

	# 3. Full World.tscn integration checks (controls, camera, minimap, HUD, vehicle context)
	var world_scene := load("res://scenes/world/World.tscn") as PackedScene
	_assert(world_scene != null, "World.tscn loads")
	if world_scene != null:
		var w := world_scene.instantiate() as Node3D
		root.add_child(w)
		await process_frame
		await process_frame

		_assert(w.get_node_or_null("%PlayerStatusLabel") is Label, "PlayerStatusLabel present in World HUD")
		_assert(w.get_node_or_null("%SpeedFillBar") is ProgressBar, "SpeedFillBar present inside SpeedometerPanel")
		_assert(w.get_node_or_null("%ContextActionButton") is Button, "Clickable ContextActionButton present")
		_assert(w.get_node_or_null("%MinimapWidget") is MinimapWidget, "MinimapWidget present")

		var cam := w.get_node_or_null("%ThirdPersonCamera") as ThirdPersonCamera
		_assert(cam != null, "ThirdPersonCamera present")
		if cam != null:
			var arm := cam.get_node_or_null("%SpringArm3D") as SpringArm3D
			_assert(arm != null and arm.shape != null and arm.margin > 0.1 and arm.collision_mask == 1, "SpringArm3D anti-clipping shape, margin & mask active")
			cam.apply_look_delta(Vector2(10.0, 0.0))
			_assert(cam.get_yaw() >= -PI and cam.get_yaw() <= PI, "360-degree camera yaw wraps cleanly within [-PI, PI]")
			if cfg != null:
				cfg.set_value("touch_sensitivity", 0.011, false)
				_assert(is_equal_approx(cam.touch_sensitivity, 0.011), "ThirdPersonCamera syncs touch_sensitivity from SettingsManager")
				cfg.restore_defaults(false)

		var tc := w.get_node_or_null("%TouchControls") as TouchControls
		var player := w.get_node_or_null("%Veerjaal") as VeerjaalController
		var bike := w.get_node_or_null("%DesiMotorcycle") as VehicleController
		_assert(tc != null and player != null and bike != null, "TouchControls, Veerjaal & DesiMotorcycle present")

		if tc != null and player != null and bike != null:
			# Verify every action button has a HudIconDraw child
			var btn_names: Array[String] = [
				"%TouchJumpButton", "%TouchSprintButton", "%TouchCrouchButton",
				"%TouchDorButton", "%TouchGlideButton", "%TouchAttackButton",
				"%TouchDodgeButton", "%TouchHornButton", "%TouchUseButton",
			]
			var all_icons_ok := true
			for bn in btn_names:
				var b := tc.get_node_or_null(bn)
				if b == null or not (b.get_node_or_null("Icon") is HudIconDraw):
					all_icons_ok = false
					push_error("Missing HudIconDraw on " + bn)
			_assert(all_icons_ok, "All 9 touch buttons include procedural HudIconDraw vector icons")

			# Verify dynamic vehicle context switching (near vs driving)
			tc.set_vehicle_context(true, false, "ENTER")
			var use_lbl := tc.get_node_or_null("%TouchUseButton/Lbl") as Label
			var horn_btn := tc.get_node_or_null("%TouchHornButton") as Button
			_assert(use_lbl != null and use_lbl.text == "ENTER", "Near vehicle switches USE button to ENTER")
			_assert(horn_btn != null and not horn_btn.visible, "HORN button hidden when not driving")

			tc.set_vehicle_context(false, true, "EXIT")
			var jump_lbl := tc.get_node_or_null("%TouchJumpButton/Lbl") as Label
			_assert(use_lbl != null and use_lbl.text == "EXIT", "In vehicle switches USE button to EXIT")
			_assert(jump_lbl != null and jump_lbl.text == "BRAKE", "In vehicle switches JUMP button to BRAKE")
			_assert(horn_btn != null and horn_btn.visible, "HORN button visible while driving")

			# Verify Edit HUD panel & sliders & joystick drag reset/save
			tc.set_edit_mode(true)
			_assert(tc.is_edit_mode, "TouchControls enters Edit Mode")
			_assert(tc.get_node_or_null("%HudEditPanel") != null and (tc.get_node_or_null("%HudEditPanel") as Control).visible, "HudEditPanel visible in Edit Mode")
			_assert(tc.get_node_or_null("%HudSizeSlider") is HSlider, "HudSizeSlider present in Edit Panel")
			_assert(tc.get_node_or_null("%HudOpacitySlider") is HSlider, "HudOpacitySlider present in Edit Panel")
			tc.reset_custom_layout()
			tc.set_edit_mode(false)
			_assert(not tc.is_edit_mode, "TouchControls exits Edit Mode cleanly")

			# Verify joystick vector routes to real player controller
			player.set_touch_move_vector(Vector2(0.0, -0.8))
			_assert(player.get_touch_move_vector().y < -0.7, "Virtual joystick vector reaches VeerjaalController")
			player.set_touch_move_vector(Vector2.ZERO)

		w.queue_free()
		await process_frame

	StylizedMaterialKit.clear_cache()

	if _failures.is_empty():
		print("ALL CONTROLS & HUD UPGRADE TESTS PASSED.")
		quit(0)
	else:
		printerr("CONTROLS & HUD UPGRADE TESTS FAILED (%d failures)." % _failures.size())
		quit(1)
