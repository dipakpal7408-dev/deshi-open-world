extends SceneTree
## Headless tests for Phase 8 (SettingsManager, SettingsMenu, PauseMenu, CreditsPanel,
## Main Menu New/Continue/Settings/Credits/Exit, World HUD/Pause/Compass/Touch Layout).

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
	# 1. SettingsManager autoload & persistence
	var cfg := root.get_node_or_null("SettingsManager")
	_assert(cfg != null, "SettingsManager autoload is present")
	if cfg != null:
		var test_path := "user://test_settings_phase8.json"
		for p in [test_path, test_path + ".bak", test_path + ".tmp"]:
			if FileAccess.file_exists(p):
				DirAccess.remove_absolute(p)

		cfg.restore_defaults(false)
		_assert(cfg.get_value("difficulty") == "Normal", "Default difficulty is Normal")
		_assert(is_equal_approx(cfg.get_difficulty_damage_multiplier(), 1.0), "Normal damage multiplier is 1.0")

		cfg.set_value("difficulty", "Hard", false)
		_assert(cfg.get_difficulty_damage_multiplier() > 1.2, "Hard difficulty raises damage multiplier")

		cfg.set_value("graphics_preset", "Low", false)
		_assert(int(cfg.get_value("fps_cap")) == 30, "Low preset sets FPS cap to 30")
		_assert(not bool(cfg.get_value("shadows_enabled")), "Low preset disables shadows")
		_assert(Engine.max_fps == 30, "Engine.max_fps updated to 30")

		cfg.set_value("master_volume", 0.5, false)
		cfg.set_value("master_mute", true, false)
		_assert(AudioServer.is_bus_mute(0), "Master mute updates AudioServer bus 0")

		# Keybind remapping
		_assert(cfg.set_action_keycode(&"jump", KEY_J, false), "Keybind remapping accepts valid action/key")
		_assert(cfg.get_action_key_label(&"jump") == "J", "Remapped jump key label is J")

		# Atomic save & reload
		_assert(cfg.save_settings(test_path), "SettingsManager saves atomically")
		cfg.restore_defaults(false)
		var reloaded: Dictionary = cfg.load_settings(test_path)
		_assert(reloaded.get("difficulty") == "Hard", "Reloaded difficulty == Hard")
		_assert(String(reloaded.get("graphics_preset")) == "Low", "Reloaded graphics_preset == Low")
		_assert(int(reloaded.get("keybinds", {}).get("jump", 0)) == KEY_J, "Reloaded jump keybind == KEY_J")

		# Validation rejects bad schema
		_assert(cfg.validate_settings_dict({"schema_version": 42}).is_empty(), "Rejects invalid settings schema_version")

		# Corrupted file falls back safely
		var f := FileAccess.open(test_path, FileAccess.WRITE)
		if f != null:
			f.store_string("{bad json")
			f.close()
		var fallback: Dictionary = cfg.load_settings(test_path)
		_assert(int(fallback.get("schema_version", 0)) == 1, "Corrupted settings JSON falls back to schema v1 defaults")

		for p in [test_path, test_path + ".bak", test_path + ".tmp"]:
			if FileAccess.file_exists(p):
				DirAccess.remove_absolute(p)
		cfg.restore_defaults(false)

	# 2. SettingsMenu with all 6 tabs
	var settings_scene := load("res://scenes/ui/SettingsMenu.tscn") as PackedScene
	_assert(settings_scene != null, "SettingsMenu.tscn loaded")
	if settings_scene != null:
		var sm_ui := settings_scene.instantiate() as SettingsMenu
		_assert(sm_ui != null, "SettingsMenu instantiates")
		if sm_ui != null:
			root.add_child(sm_ui)
			var tabs := sm_ui.get_node_or_null("%SettingsTabs") as TabContainer
			_assert(tabs != null and tabs.get_tab_count() == 6, "SettingsMenu has all 6 tabs")
			sm_ui.free()

	# 3. CreditsPanel
	var credits_scene := load("res://scenes/ui/CreditsPanel.tscn") as PackedScene
	_assert(credits_scene != null, "CreditsPanel.tscn loaded")
	if credits_scene != null:
		var cp := credits_scene.instantiate()
		_assert(cp != null, "CreditsPanel instantiates")
		if cp != null:
			cp.free()

	# 4. Main menu buttons & Continue state
	var sav := root.get_node_or_null("SaveManager")
	if sav != null:
		sav.delete_save("slot_0")
	var main_scene := load("res://scenes/main/Main.tscn") as PackedScene
	if main_scene != null:
		var main_inst := main_scene.instantiate()
		root.add_child(main_inst)
		var cont_btn := main_inst.get_node_or_null("%ContinueButton") as Button
		_assert(cont_btn != null and cont_btn.disabled, "Continue button disabled with no save")
		_assert(main_inst.get_node_or_null("%NewGameButton") != null, "Main menu has NewGameButton")
		_assert(main_inst.get_node_or_null("%SettingsButton") != null, "Main menu has SettingsButton")
		_assert(main_inst.get_node_or_null("%CreditsButton") != null, "Main menu has CreditsButton")
		_assert(main_inst.get_node_or_null("%ExitButton") != null, "Main menu has ExitButton")
		main_inst.free()

	# 5. World HUD, PauseMenu, and TouchControls layout mirroring
	var world_scene := load("res://scenes/world/World.tscn") as PackedScene
	if world_scene != null:
		var world := world_scene.instantiate() as WorldManager
		_assert(world != null, "World.tscn instantiates")
		if world != null:
			root.add_child(world)
			var pause_menu := world.get_node_or_null("%PauseMenu") as PauseMenu
			_assert(pause_menu != null, "World has PauseMenu")
			_assert(world.get_node_or_null("%CompassLabel") != null, "World has CompassLabel")
			_assert(world.get_node_or_null("%InteractPromptLabel") != null, "World has InteractPromptLabel")
			_assert(world.get_node_or_null("%DorCooldownBar") != null, "World has DorCooldownBar")
			_assert(world.get_node_or_null("%ToastLabel") != null, "World has ToastLabel")

			if pause_menu != null:
				world.toggle_pause()
				_assert(paused and pause_menu.visible, "toggle_pause pauses game and shows PauseMenu")
				world.toggle_pause()
				_assert(not paused and not pause_menu.visible, "toggle_pause resumes game and hides PauseMenu")

			var touch := world.get_node_or_null("%TouchControls") as TouchControls
			_assert(touch != null, "World has TouchControls")
			if touch != null:
				touch.apply_layout(1.2, 0.6, true)
				_assert(touch.is_left_handed, "TouchControls mirrors to left-handed layout")
				_assert(touch.get_node_or_null("%TouchUseButton") != null, "TouchControls has USE [F] button")

			world.queue_free()

	if _failures.is_empty():
		print("ALL PHASE 8 UI & SETTINGS TESTS PASSED.")
		quit(0)
	else:
		printerr("PHASE 8 UI & SETTINGS TESTS FAILED (%d failures)." % _failures.size())
		quit(1)
