extends SceneTree
## Headless automated verification for Stage 1 (Save migration, integrity, recovery, Settings presets,
## diagnostic logging, Loading screen, Android touch driving) and Stage 2 (Distance culling,
## object pooling, market/parkour/road instancing, graphics quality gating, CI safety).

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
	# 1. Stage 1: Backward-compatible SaveManager migration, checksum & backup self-healing
	var sav := root.get_node_or_null("SaveManager")
	_assert(sav != null, "SaveManager autoload present")
	if sav != null:
		var slot := "test_stage1_compat"
		sav.delete_save(slot)

		# Legacy unversioned save migrates without losing progress
		var legacy := {"district": "noida", "trust": 64.0, "health": 77.0, "completed_missions": ["mission_01_ghat_patang"]}
		var migrated: Dictionary = sav.validate_save_dict(legacy)
		_assert(int(migrated.get("schema_version", 0)) == 1, "Legacy unversioned save migrates to v1")
		_assert(String(migrated.get("active_district")) == "noida", "Legacy save preserves district 'noida'")
		_assert(is_equal_approx(float(migrated.get("mohalla_trust", 0.0)), 64.0), "Legacy save preserves mohalla_trust 64")
		_assert(is_equal_approx(float(migrated.get("player_health", 0.0)), 77.0), "Legacy save preserves player_health 77")

		# Pre-checksum v1 save loads cleanly
		var old_v1 := {"schema_version": 1, "active_district": "lucknow", "mohalla_trust": 50.0, "completed_missions": [], "player_health": 90.0}
		_assert(not sav.validate_save_dict(old_v1).is_empty(), "Pre-checksum v1 save remains compatible")

		# Save valid -> save updated (creates .bak) -> tamper primary -> recover from .bak
		_assert(sav.save_game({"schema_version": 1, "active_district": "varanasi", "mohalla_trust": 81.0, "completed_missions": ["m1"], "player_health": 95.0, "kites_caught": 3, "mood_index": 2}, slot), "Save writes with checksum")
		_assert(sav.save_game({"schema_version": 1, "active_district": "lucknow", "mohalla_trust": 85.0, "completed_missions": ["m1", "m2"], "player_health": 99.0, "kites_caught": 4, "mood_index": 3}, slot), "Second save creates .bak")
		var tampered_text := FileAccess.get_file_as_string(sav.get_save_path(slot)).replace("lucknow", "noida")
		var tf := FileAccess.open(sav.get_save_path(slot), FileAccess.WRITE)
		if tf != null:
			tf.store_string(tampered_text)
			tf.close()
		var recovered: Dictionary = sav.load_game(slot)
		_assert(String(recovered.get("active_district")) == "varanasi", "Tampered save auto-recovers valid .bak ('varanasi')")
		_assert(int(recovered.get("kites_caught", 0)) == 3, "Recovered save preserves kites_caught")
		sav.delete_save(slot)

	# 2. Stage 1: SettingsManager presets & legacy migration
	var cfg := root.get_node_or_null("SettingsManager")
	_assert(cfg != null, "SettingsManager autoload present")
	if cfg != null:
		var legacy_cfg: Dictionary = cfg.validate_settings_dict({"graphics_preset": "High"})
		_assert(int(legacy_cfg.get("schema_version", 0)) == 1, "Legacy unversioned settings migrate cleanly")

		cfg.set_value("graphics_preset", "Low", false)
		_assert(not bool(cfg.get_value("volumetric_shafts")), "Low preset disables volumetric shafts")
		_assert(not bool(cfg.get_value("wet_reflections")), "Low preset disables wet reflections")
		_assert(not bool(cfg.get_value("motion_blur")), "Low preset disables motion blur")
		_assert(not bool(cfg.get_value("glow_enabled")), "Low preset disables glow")
		_assert(float(cfg.get_value("view_distance")) <= 120.0, "Low preset limits view_distance <= 120m")

		cfg.set_value("graphics_preset", "High", false)
		_assert(bool(cfg.get_value("volumetric_shafts")), "High preset enables volumetric shafts")
		_assert(bool(cfg.get_value("wet_reflections")), "High preset enables wet reflections")
		_assert(float(cfg.get_value("view_distance")) >= 280.0, "High preset expands view_distance >= 280m")
		cfg.restore_defaults(false)

	# 3. Stage 1: GameManager bounded diagnostic logging
	var gm := root.get_node_or_null("GameManager")
	_assert(gm != null, "GameManager autoload present")
	if gm != null:
		gm.log_event(&"info", "Test", "diagnostic ping")
		_assert(gm.get_recent_logs().size() >= 1, "GameManager diagnostic logger records events")

	# 4. Stage 1: Branded LoadingCinematic UI checks
	var loading_scene := load("res://scenes/loading/LoadingCinematic.tscn") as PackedScene
	_assert(loading_scene != null, "LoadingCinematic.tscn loads")
	if loading_scene != null:
		var lc := loading_scene.instantiate()
		_assert(lc.get_node_or_null("%LogoRect") is TextureRect, "LoadingCinematic has LogoRect")
		_assert(lc.get_node_or_null("%TitleLabel") is Label, "LoadingCinematic has TitleLabel")
		_assert(lc.get_node_or_null("%TipLabel") is Label, "LoadingCinematic has TipLabel")
		_assert(lc.get_node_or_null("%FadeOverlay") is ColorRect, "LoadingCinematic has FadeOverlay")
		_assert(lc.get_node_or_null("%RetryButton") is Button, "LoadingCinematic has RetryButton")
		_assert(lc.get_node_or_null("%MenuButton") is Button, "LoadingCinematic has MenuButton")
		lc.free()

	# 5. Stage 2: Object pooling in PedestrianManager
	var pm := PedestrianManager.new()
	pm.citizen_scene = load("res://scenes/npcs/CitizenNPC.tscn") as PackedScene
	var holder := Node3D.new()
	root.add_child(holder)
	pm.spawn_capped_citizens(holder, Vector3.ZERO, 3)
	var first_npc := pm.active_citizens[0]
	pm.clear_citizens()
	_assert(pm.get_pool_size() == 3, "PedestrianManager returns 3 NPCs to pool")
	pm.spawn_capped_citizens(holder, Vector3.ZERO, 3)
	_assert(pm.active_citizens.has(first_npc), "PedestrianManager reuses pooled CitizenNPC instance")
	pm.release_pool()
	holder.free()
	pm.free()

	# 6. Stage 2: Distance culling & new market/tank/road instancing across all 5 districts
	var districts: Array[String] = [
		"res://scenes/world/districts/VaranasiDistrict.tscn",
		"res://scenes/world/districts/LucknowDistrict.tscn",
		"res://scenes/world/districts/NoidaDistrict.tscn",
		"res://scenes/world/districts/IndustrialDistrict.tscn",
		"res://scenes/world/districts/ResidentialDistrict.tscn",
	]
	for dpath in districts:
		var ds := load(dpath) as PackedScene
		var inst := ds.instantiate() as Node3D
		root.add_child(inst)
		await process_frame
		var det := inst.get_node_or_null("AAADetails")
		_assert(det != null, "AAADetails present in %s" % dpath.get_file())
		var culled_ok := true
		var mm_count := 0
		if det != null:
			for c in det.get_children():
				if c is MultiMeshInstance3D:
					mm_count += 1
					if (c as MultiMeshInstance3D).visibility_range_end <= 0.0:
						culled_ok = false
		_assert(mm_count >= 3 and culled_ok, "Distance-culled MultiMesh props (>=3) active in %s (count=%d)" % [dpath.get_file(), mm_count])
		inst.queue_free()
		await process_frame

	# 7. Stage 2: AtmosphereController preset quality scaling & PerformanceMonitor snapshot
	var world_scene := load("res://scenes/world/World.tscn") as PackedScene
	var w := world_scene.instantiate() as Node3D
	root.add_child(w)
	await process_frame
	await process_frame
	var atmos := w.get_node_or_null("%AtmosphereController") as AtmosphereController
	if cfg != null and atmos != null:
		cfg.set_value("graphics_preset", "Low", false)
		atmos.apply_graphics_quality(cfg)
		var shafts := atmos.get_node_or_null("VolumetricLightShafts") as Node3D
		_assert(shafts != null and not shafts.visible, "Low preset hides VolumetricLightShafts")
		cfg.set_value("graphics_preset", "High", false)
		atmos.apply_graphics_quality(cfg)
		_assert(shafts != null and shafts.visible, "High preset shows VolumetricLightShafts")
		cfg.restore_defaults(false)

	var player := w.get_node_or_null("%Veerjaal") as VeerjaalController
	_assert(player != null and player.has_method(&"get_touch_move_vector"), "Veerjaal exposes get_touch_move_vector for Android driving")
	_assert(player != null and player.get_node_or_null("HeroRimLight") is OmniLight3D, "Veerjaal has HeroRimLight")
	_assert(player != null and player.get_node_or_null("FootDustParticles") is GPUParticles3D, "Veerjaal has FootDustParticles")
	var bike := w.get_node_or_null("%DesiMotorcycle") as VehicleController
	_assert(bike != null and bike.get_node_or_null("TireSprayParticles") is GPUParticles3D, "Vehicle has TireSprayParticles")
	_assert(atmos != null and AtmosphereController.MOOD_PRESETS.size() == 5, "AtmosphereController has 5 day/night moods including Sunrise")
	_assert(atmos != null and atmos.get_node_or_null("RainSplashParticles") is GPUParticles3D, "AtmosphereController has RainSplashParticles")
	var perf := w.get_node_or_null("PerformanceMonitor")
	_assert(perf != null and perf.has_method(&"get_metrics_snapshot"), "PerformanceMonitor exposes get_metrics_snapshot")
	w.queue_free()
	await process_frame

	# 8. GitHub workflow safety: must NOT overwrite release assets on ordinary main push
	var wf_text := FileAccess.get_file_as_string("res://.github/workflows/build.yml")
	_assert(wf_text.find("github.event_name == 'push' && github.ref == 'refs/heads/main'") == -1, "CI workflow does not overwrite release on ordinary main push")
	_assert(wf_text.find("refs/tags/v") != -1, "CI workflow gates release publishing to version tags or explicit dispatch")

	StylizedMaterialKit.clear_cache()

	if _failures.is_empty():
		print("ALL STAGE 1 + STAGE 2 UPGRADE TESTS PASSED.")
		quit(0)
	else:
		printerr("STAGE 1 + STAGE 2 TESTS FAILED (%d failures)." % _failures.size())
		quit(1)
