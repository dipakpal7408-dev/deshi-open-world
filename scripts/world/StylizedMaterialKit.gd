class_name StylizedMaterialKit
extends RefCounted
## Generates cached procedural PBR materials with albedo, normal, roughness, and emissive maps,
## plus planar-reflection river water and wet-road shader materials. Zero external texture bloat.

static var _cache: Dictionary = {}
static var _water_shader: Shader = null
static var _wet_road_shader: Shader = null


static func clear_cache() -> void:
	_cache.clear()


static func apply_to_district(district: Node3D, district_id: StringName) -> void:
	if district == null:
		return
	_walk_and_apply(district, district_id)


static func set_world_wetness(wetness: float, sky_tint: Color) -> void:
	if _cache.has(&"asphalt_wet"):
		var sm := _cache[&"asphalt_wet"] as ShaderMaterial
		if sm != null:
			sm.set_shader_parameter("wetness", clampf(wetness, 0.0, 1.0))
			sm.set_shader_parameter("sky_tint", sky_tint)
	if _cache.has(&"river_water"):
		var wm := _cache[&"river_water"] as ShaderMaterial
		if wm != null:
			wm.set_shader_parameter("sky_reflect_color", sky_tint)


static func set_reflections_enabled(enabled: bool) -> void:
	if _cache.has(&"asphalt_wet"):
		var sm := _cache[&"asphalt_wet"] as ShaderMaterial
		if sm != null:
			sm.set_shader_parameter("reflection_scale", 1.0 if enabled else 0.0)
	if _cache.has(&"river_water"):
		var wm := _cache[&"river_water"] as ShaderMaterial
		if wm != null:
			wm.set_shader_parameter("reflection_scale", 1.0 if enabled else 0.15)


static func set_night_emission_strength(strength: float) -> void:
	var s := clampf(strength, 0.15, 2.6)
	if _cache.has(&"glass_tower"):
		var gm := _cache[&"glass_tower"] as StandardMaterial3D
		if gm != null:
			gm.emission_energy_multiplier = s
	if _cache.has(&"heritage_stone"):
		var hm := _cache[&"heritage_stone"] as StandardMaterial3D
		if hm != null:
			hm.emission_energy_multiplier = maxf(0.0, (s - 0.5) * 0.45)


static func _walk_and_apply(node: Node, district_id: StringName) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if not mi.is_in_group(&"mohalla_lamp") and not mi.is_in_group(&"dor_attachable"):
			var mat := _pick_material(mi.name, district_id)
			if mat != null:
				mi.set_surface_override_material(0, mat)
	for child in node.get_children():
		_walk_and_apply(child, district_id)


static func _pick_material(node_name: String, district_id: StringName) -> Material:
	var n := node_name.to_lower()
	if n.contains("kite") or n.contains("boat") or n.contains("stripe") or n.contains("divider"):
		return null
	if n.contains("river") or n.contains("water"):
		return get_material(&"river_water")
	if n.contains("park") or n.contains("grass"):
		return get_material(&"grass")
	if n.contains("expressway") or n.contains("flyover") or n.contains("ground"):
		if district_id in [&"noida", &"residential", &"industrial"]:
			return get_material(&"asphalt_wet")
	if n.contains("tower") and district_id == &"noida":
		return get_material(&"glass_tower")
	if n.contains("warehouse") or n.contains("metal"):
		return get_material(&"corrugated_metal")
	if district_id == &"varanasi" and (n.contains("mesh") or n.contains("ghat") or n.contains("city") or n.contains("shikhara")):
		return get_material(&"sandstone")
	if district_id == &"lucknow" and (n.contains("mesh") or n.contains("courtyard") or n.contains("bridge") or n.contains("arch") or n.contains("minaret")):
		return get_material(&"heritage_stone")
	return null


static func get_material(kind: StringName) -> Material:
	if _cache.has(kind):
		return _cache[kind]

	if kind == &"river_water":
		if _water_shader == null:
			_water_shader = load("res://shaders/planar_water.gdshader") as Shader
		if _water_shader != null:
			var sm := ShaderMaterial.new()
			sm.shader = _water_shader
			_cache[kind] = sm
			return sm

	if kind == &"asphalt_wet":
		if _wet_road_shader == null:
			_wet_road_shader = load("res://shaders/wet_road.gdshader") as Shader
		if _wet_road_shader != null:
			var wm := ShaderMaterial.new()
			wm.shader = _wet_road_shader
			_cache[kind] = wm
			return wm

	var mat := StandardMaterial3D.new()
	match kind:
		&"sandstone":
			var tex_set := _make_brick_pbr(Color(0.84, 0.63, 0.42), Color(0.58, 0.37, 0.22), 16, 0.86)
			mat.albedo_texture = tex_set["albedo"]
			mat.normal_enabled = true
			mat.normal_scale = 0.55
			mat.normal_texture = tex_set["normal"]
			mat.roughness_texture = tex_set["roughness"]
			mat.roughness = 0.88
			mat.uv1_scale = Vector3(1.5, 1.5, 1)
		&"heritage_stone":
			var tex_set := _make_brick_pbr(Color(0.93, 0.85, 0.69), Color(0.74, 0.62, 0.44), 32, 0.78)
			mat.albedo_texture = tex_set["albedo"]
			mat.normal_enabled = true
			mat.normal_scale = 0.7
			mat.normal_texture = tex_set["normal"]
			mat.roughness_texture = tex_set["roughness"]
			mat.emission_enabled = true
			mat.emission = Color(1.0, 0.78, 0.42)
			mat.emission_energy_multiplier = 0.08
			mat.roughness = 0.82
			mat.uv1_scale = Vector3(3, 3, 1)
		&"glass_tower":
			var g_set := _make_window_grid_pbr(Color(0.12, 0.22, 0.34), Color(0.52, 0.76, 0.94), Color(1.0, 0.86, 0.56))
			mat.albedo_texture = g_set["albedo"]
			mat.normal_enabled = true
			mat.normal_scale = 0.65
			mat.normal_texture = g_set["normal"]
			mat.roughness_texture = g_set["roughness"]
			mat.emission_enabled = true
			mat.emission_texture = g_set["emission"]
			mat.emission_energy_multiplier = 0.75
			mat.metallic = 0.58
			mat.roughness = 0.22
			mat.uv1_scale = Vector3(2, 4, 1)
		&"asphalt":
			var a_set := _make_speckle_pbr(Color(0.17, 0.19, 0.22), 0.055, 0.90)
			mat.albedo_texture = a_set["albedo"]
			mat.normal_enabled = true
			mat.normal_scale = 0.55
			mat.normal_texture = a_set["normal"]
			mat.roughness_texture = a_set["roughness"]
			mat.roughness = 0.92
			mat.uv1_scale = Vector3(6, 6, 1)
		&"corrugated_metal":
			var m_set := _make_striped_pbr(Color(0.42, 0.36, 0.32), Color(0.30, 0.26, 0.24), 8, 0.52)
			mat.albedo_texture = m_set["albedo"]
			mat.normal_enabled = true
			mat.normal_scale = 0.9
			mat.normal_texture = m_set["normal"]
			mat.metallic = 0.45
			mat.roughness = 0.56
			mat.uv1_scale = Vector3(3, 2, 1)
		&"grass":
			var gr_set := _make_speckle_pbr(Color(0.24, 0.54, 0.26), 0.085, 0.96)
			mat.albedo_texture = gr_set["albedo"]
			mat.normal_enabled = true
			mat.normal_scale = 0.5
			mat.normal_texture = gr_set["normal"]
			mat.roughness = 0.95
			mat.uv1_scale = Vector3(4, 4, 1)
		_:
			return null
	_cache[kind] = mat
	return mat


static func _height_to_normal(height_img: Image, strength: float = 2.0) -> ImageTexture:
	var w := height_img.get_width()
	var h := height_img.get_height()
	var nimg := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		var ym := (y - 1 + h) % h
		var yp := (y + 1) % h
		for x in range(w):
			var xm := (x - 1 + w) % w
			var xp := (x + 1) % w
			var dx := (height_img.get_pixel(xp, y).r - height_img.get_pixel(xm, y).r) * strength
			var dy := (height_img.get_pixel(x, yp).r - height_img.get_pixel(x, ym).r) * strength
			var n := Vector3(-dx, -dy, 1.0).normalized()
			nimg.set_pixel(x, y, Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, n.z * 0.5 + 0.5, 1.0))
	return ImageTexture.create_from_image(nimg)


static func _make_brick_pbr(base: Color, mortar: Color, row_h: int, base_rough: float) -> Dictionary:
	var sz := 256
	var albedo := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var height := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var rough := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for y in range(sz):
		var row := int(y / row_h)
		var is_h_mortar := (y % row_h) < 3
		var offset := (row % 2) * 24
		for x in range(sz):
			var is_v_mortar := ((x + offset) % 48) < 3
			var jitter := float(((x * 37 + y * 17) % 13) - 6) * 0.008
			var is_m := is_h_mortar or is_v_mortar
			albedo.set_pixel(x, y, mortar if is_m else base.lightened(jitter))
			var hv := 0.25 if is_m else clampf(0.75 + jitter * 4.0, 0.4, 1.0)
			height.set_pixel(x, y, Color(hv, hv, hv, 1.0))
			var rv := 0.96 if is_m else clampf(base_rough + jitter * 1.8, 0.5, 1.0)
			rough.set_pixel(x, y, Color(rv, rv, rv, 1.0))
	albedo.generate_mipmaps()
	return {
		"albedo": ImageTexture.create_from_image(albedo),
		"normal": _height_to_normal(height, 2.2),
		"roughness": ImageTexture.create_from_image(rough),
	}


static func _make_window_grid_pbr(frame: Color, glass: Color, warm_lit: Color) -> Dictionary:
	var sz := 256
	var albedo := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var height := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var rough := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var emis := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for y in range(sz):
		var gy := y % 32
		var row := int(y / 32)
		for x in range(sz):
			var gx := x % 32
			var col := int(x / 32)
			var is_frame := (gx < 5 or gy < 7)
			if is_frame:
				albedo.set_pixel(x, y, frame)
				height.set_pixel(x, y, Color(0.9, 0.9, 0.9, 1.0))
				rough.set_pixel(x, y, Color(0.55, 0.55, 0.55, 1.0))
				emis.set_pixel(x, y, Color(0, 0, 0, 1))
			else:
				var hash_v := (row * 13 + col * 29 + (row * col)) % 7
				var lit := hash_v == 0 or hash_v == 3
				var tint := Color(0.75, 0.92, 1.0) if (col % 3 == 0 and lit) else warm_lit
				albedo.set_pixel(x, y, tint if lit else glass)
				height.set_pixel(x, y, Color(0.25, 0.25, 0.25, 1.0))
				rough.set_pixel(x, y, Color(0.10, 0.10, 0.10, 1.0))
				emis.set_pixel(x, y, tint if lit else Color(0.02, 0.05, 0.09, 1.0))
	albedo.generate_mipmaps()
	emis.generate_mipmaps()
	return {
		"albedo": ImageTexture.create_from_image(albedo),
		"normal": _height_to_normal(height, 1.8),
		"roughness": ImageTexture.create_from_image(rough),
		"emission": ImageTexture.create_from_image(emis),
	}


static func _make_striped_pbr(c1: Color, c2: Color, stripe_w: int, base_rough: float) -> Dictionary:
	var sz := 128
	var albedo := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var height := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for y in range(sz):
		for x in range(sz):
			var band := int(x / stripe_w) % 2 == 0
			albedo.set_pixel(x, y, c1 if band else c2)
			var hv := 0.85 if band else 0.35
			height.set_pixel(x, y, Color(hv, hv, hv, 1.0))
	albedo.generate_mipmaps()
	return {
		"albedo": ImageTexture.create_from_image(albedo),
		"normal": _height_to_normal(height, 2.4),
		"roughness": ImageTexture.create_from_image(height),
	}


static func _make_speckle_pbr(base: Color, spread: float, base_rough: float) -> Dictionary:
	var sz := 128
	var albedo := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var height := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var rough := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for y in range(sz):
		for x in range(sz):
			var h := float(((x * 73856093) ^ (y * 19349663)) & 255) / 255.0 - 0.5
			albedo.set_pixel(x, y, Color(
				clampf(base.r + h * spread, 0.0, 1.0),
				clampf(base.g + h * spread, 0.0, 1.0),
				clampf(base.b + h * spread, 0.0, 1.0),
				1.0
			))
			var hv := clampf(0.5 + h * 0.5, 0.0, 1.0)
			height.set_pixel(x, y, Color(hv, hv, hv, 1.0))
			var rv := clampf(base_rough + h * 0.14, 0.4, 1.0)
			rough.set_pixel(x, y, Color(rv, rv, rv, 1.0))
	albedo.generate_mipmaps()
	return {
		"albedo": ImageTexture.create_from_image(albedo),
		"normal": _height_to_normal(height, 1.6),
		"roughness": ImageTexture.create_from_image(rough),
	}
