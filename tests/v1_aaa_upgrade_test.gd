extends SceneTree
## Headless automated test suite for the v1.0.0 AAA Graphics, Audio, Controls & HUD Upgrade.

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
	# 1. Verify all 5 AAA shaders load cleanly
	var shader_paths: Array[String] = [
		"res://shaders/hdri_sky.gdshader",
		"res://shaders/planar_water.gdshader",
		"res://shaders/wet_road.gdshader",
		"res://shaders/volumetric_beam.gdshader",
		"res://shaders/motion_blur.gdshader",
	]
	for sp in shader_paths:
		var sh := load(sp) as Shader
		_assert(sh != null, "Shader loads: %s" % sp)

	# 2. Verify StylizedMaterialKit PBR normal/roughness/emission maps & shader materials
	var sand := StylizedMaterialKit.get_material(&"sandstone") as StandardMaterial3D
	_assert(sand != null and sand.normal_texture != null and sand.roughness_texture != null, "Sandstone PBR has normal & roughness maps")
	var glass := StylizedMaterialKit.get_material(&"glass_tower") as StandardMaterial3D
	_assert(glass != null and glass.emission_texture != null, "Glass tower PBR has emissive window map")
	var water := StylizedMaterialKit.get_material(&"river_water")
	_assert(water is ShaderMaterial, "River water uses ShaderMaterial (planar reflections)")
	var wet_road := StylizedMaterialKit.get_material(&"asphalt_wet")
	_assert(wet_road is ShaderMaterial, "Asphalt road uses wet-road ShaderMaterial")

	# 3. Verify GPU instancing via DistrictDetailer across all 5 existing districts
	var districts: Array[Dictionary] = [
		{"id": &"varanasi", "scene": "res://scenes/world/districts/VaranasiDistrict.tscn"},
		{"id": &"lucknow", "scene": "res://scenes/world/districts/LucknowDistrict.tscn"},
		{"id": &"noida", "scene": "res://scenes/world/districts/NoidaDistrict.tscn"},
		{"id": &"industrial", "scene": "res://scenes/world/districts/IndustrialDistrict.tscn"},
		{"id": &"residential", "scene": "res://scenes/world/districts/ResidentialDistrict.tscn"},
	]
	for d in districts:
		var packed := load(String(d["scene"])) as PackedScene
		_assert(packed != null, "District scene loads: %s" % String(d["id"]))
		if packed != null:
			var inst := packed.instantiate() as Node3D
			root.add_child(inst)
			await process_frame
			var details := inst.get_node_or_null("AAADetails")
			_assert(details != null, "AAADetails present in %s" % String(d["id"]))
			var mm_count := 0
			if details != null:
				for c in details.get_children():
					if c is MultiMeshInstance3D:
						mm_count += 1
			_assert(mm_count >= 1, "MultiMeshInstance3D GPU instancing active in %s (count=%d)" % [String(d["id"]), mm_count])
			inst.queue_free()
			await process_frame

	# 4. Verify AudioManager SFX ids & InputMap actions
	var am := root.get_node_or_null("AudioManager")
	_assert(am != null, "AudioManager autoload present")
	if am != null:
		var sfx_ids: Array = am.get_available_sfx_ids()
		var needed: Array[StringName] = [
			&"horn", &"footstep_walk", &"footstep_run", &"jump", &"land",
			&"crouch", &"melee_swing", &"melee_hit", &"vehicle_bump", &"dor_release",
		]
		for nid in needed:
			_assert(sfx_ids.has(nid), "AudioManager has SFX: %s" % String(nid))

	_assert(InputMap.has_action(&"crouch"), "InputMap has crouch action")
	_assert(InputMap.has_action(&"horn"), "InputMap has horn action")

	# 5. Verify World.tscn integrates MinimapWidget, MotionBlurLayer, SpeedometerPanel, EditHudButton, HDRI sky & volumetric shafts
	var world_scene := load("res://scenes/world/World.tscn") as PackedScene
	_assert(world_scene != null, "World.tscn loads")
	if world_scene != null:
		var w := world_scene.instantiate() as Node3D
		root.add_child(w)
		await process_frame
		await process_frame

		_assert(w.get_node_or_null("%MinimapWidget") is MinimapWidget, "MinimapWidget present in World.tscn")
		_assert(w.get_node_or_null("%MotionBlurRect") is ColorRect, "MotionBlurRect present in World.tscn")
		_assert(w.get_node_or_null("%SpeedometerPanel") != null, "SpeedometerPanel present in World.tscn")
		_assert(w.get_node_or_null("%GearLabel") is Label, "GearLabel present in World.tscn")
		_assert(w.get_node_or_null("%EditHudButton") is Button, "EditHudButton present in World.tscn")

		var atmos := w.get_node_or_null("%AtmosphereController") as AtmosphereController
		_assert(atmos != null and atmos.has_hdri_sky(), "AtmosphereController installed HDRI sky shader")
		_assert(atmos != null and atmos.has_volumetric_shafts(), "AtmosphereController installed volumetric light shafts")

		# Player crouch test
		var player := w.get_node_or_null("%Veerjaal") as VeerjaalController
		_assert(player != null, "Veerjaal present")
		if player != null:
			player.toggle_crouch()
			_assert(player.is_crouching, "Veerjaal toggle_crouch enables crouch")
			var col := player.get_node_or_null("CollisionShape3D") as CollisionShape3D
			_assert(col != null and col.shape is CapsuleShape3D and is_equal_approx((col.shape as CapsuleShape3D).height, 1.18), "Crouch shrinks capsule to 1.18m")
			player.toggle_crouch()
			_assert(not player.is_crouching, "Veerjaal toggle_crouch restores standing")

		# Vehicle horn, gear label, headlights, exhaust
		var bike := w.get_node_or_null("%DesiMotorcycle") as VehicleController
		_assert(bike != null, "DesiMotorcycle present")
		if bike != null:
			_assert(bike.get_node_or_null("ExhaustParticles") is GPUParticles3D, "Vehicle has ExhaustParticles")
			_assert(bike.get_gear_label() == "N", "Stopped vehicle gear label is N")
			var honked := [false]
			bike.horn_honked.connect(func() -> void: honked[0] = true)
			bike.honk_horn()
			_assert(honked[0], "Vehicle honk_horn emits horn_honked signal")

		# TouchControls BGMI/Free Fire edit mode
		var tc := w.get_node_or_null("%TouchControls") as TouchControls
		_assert(tc != null, "TouchControls present")
		if tc != null:
			_assert(tc.get_node_or_null("%TouchCrouchButton") is Button, "TouchCrouchButton present")
			_assert(tc.get_node_or_null("%TouchHornButton") is Button, "TouchHornButton present")
			tc.set_edit_mode(true)
			_assert(tc.is_edit_mode, "TouchControls enters edit mode")
			tc.set_edit_mode(false)
			_assert(not tc.is_edit_mode, "TouchControls exits edit mode")

		w.queue_free()
		await process_frame

	# 6. Verify SettingsMenu still has 6 tabs and MotionBlurCheck
	var sm_scene := load("res://scenes/ui/SettingsMenu.tscn") as PackedScene
	_assert(sm_scene != null, "SettingsMenu.tscn loads")
	if sm_scene != null:
		var sm := sm_scene.instantiate() as Control
		root.add_child(sm)
		await process_frame
		var tabs := sm.get_node_or_null("%SettingsTabs") as TabContainer
		_assert(tabs != null and tabs.get_tab_count() == 6, "SettingsMenu retains 6 tabs")
		_assert(sm.get_node_or_null("%MotionBlurCheck") is CheckButton, "MotionBlurCheck present in SettingsMenu")
		sm.queue_free()
		await process_frame

	StylizedMaterialKit.clear_cache()

	if _failures.is_empty():
		print("ALL V1.0.0 AAA UPGRADE TESTS PASSED.")
		quit(0)
	else:
		printerr("V1.0.0 AAA UPGRADE TESTS FAILED (%d failures)." % _failures.size())
		quit(1)
