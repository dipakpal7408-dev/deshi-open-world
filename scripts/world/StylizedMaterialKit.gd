class_name StylizedMaterialKit
extends RefCounted
## Generates lightweight cached procedural PBR materials for stylized low-poly districts.
## Adds rich surface detail (ghat masonry, Lucknow plaster, Noida glass windows, asphalt,
## corrugated metal, and grass) with zero external texture files and zero APK bloat.

static var _cache: Dictionary = {}


static func apply_to_district(district: Node3D, district_id: StringName) -> void:
	if district == null:
		return
	_walk_and_apply(district, district_id)


static func _walk_and_apply(node: Node, district_id: StringName) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if not mi.is_in_group(&"mohalla_lamp") and not mi.is_in_group(&"dor_attachable"):
			var mat := _pick_material(mi.name, district_id)
			if mat != null:
				mi.set_surface_override_material(0, mat)
	for child in node.get_children():
		_walk_and_apply(child, district_id)


static func _pick_material(node_name: String, district_id: StringName) -> StandardMaterial3D:
	var n := node_name.to_lower()
	if n.contains("river") or n.contains("kite") or n.contains("boat"):
		return null
	if n.contains("park"):
		return get_material(&"grass")
	if n.contains("expressway") or n.contains("flyover") or n.contains("ground"):
		if district_id == &"noida" or district_id == &"residential" or district_id == &"industrial":
			return get_material(&"asphalt")
	if n.contains("tower") and district_id == &"noida":
		return get_material(&"glass_tower")
	if n.contains("warehouse"):
		return get_material(&"corrugated_metal")
	if district_id == &"varanasi" and (n.contains("mesh") or n.contains("ghat") or n.contains("city")):
		return get_material(&"sandstone")
	if district_id == &"lucknow" and (n.contains("mesh") or n.contains("courtyard") or n.contains("bridge")):
		return get_material(&"heritage_stone")
	return null


static func get_material(kind: StringName) -> StandardMaterial3D:
	if _cache.has(kind):
		return _cache[kind]
	var mat := StandardMaterial3D.new()
	match kind:
		&"sandstone":
			mat.albedo_texture = _make_brick_texture(Color(0.82, 0.62, 0.42), Color(0.64, 0.42, 0.26), 16)
			mat.roughness = 0.85
			mat.uv1_scale = Vector3(3, 3, 1)
		&"heritage_stone":
			mat.albedo_texture = _make_brick_texture(Color(0.92, 0.84, 0.68), Color(0.76, 0.64, 0.46), 32)
			mat.roughness = 0.8
			mat.uv1_scale = Vector3(2, 2, 1)
		&"glass_tower":
			mat.albedo_texture = _make_window_grid_texture(Color(0.14, 0.24, 0.36), Color(0.56, 0.78, 0.94), Color(0.96, 0.84, 0.56))
			mat.metallic = 0.48
			mat.roughness = 0.22
			mat.uv1_scale = Vector3(2, 4, 1)
		&"asphalt":
			mat.albedo_texture = _make_speckle_texture(Color(0.18, 0.20, 0.23), 0.05)
			mat.roughness = 0.92
			mat.uv1_scale = Vector3(6, 6, 1)
		&"corrugated_metal":
			mat.albedo_texture = _make_striped_texture(Color(0.42, 0.36, 0.32), Color(0.32, 0.28, 0.25), 8)
			mat.metallic = 0.38
			mat.roughness = 0.58
			mat.uv1_scale = Vector3(3, 2, 1)
		&"grass":
			mat.albedo_texture = _make_speckle_texture(Color(0.24, 0.54, 0.26), 0.08)
			mat.roughness = 0.95
			mat.uv1_scale = Vector3(4, 4, 1)
		_:
			return null
	_cache[kind] = mat
	return mat


static func _make_brick_texture(base: Color, mortar: Color, row_h: int) -> ImageTexture:
	var sz := 128
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for y in range(sz):
		var row := int(y / row_h)
		var is_h_mortar := (y % row_h) < 2
		var offset := (row % 2) * 16
		for x in range(sz):
			var is_v_mortar := ((x + offset) % 32) < 2
			var jitter := float(((x * 37 + y * 17) % 11) - 5) * 0.008
			var c := mortar if (is_h_mortar or is_v_mortar) else base.lightened(jitter)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


static func _make_window_grid_texture(frame: Color, glass: Color, warm_lit: Color) -> ImageTexture:
	var sz := 128
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for y in range(sz):
		var gy := y % 16
		var row := int(y / 16)
		for x in range(sz):
			var gx := x % 16
			var col := int(x / 16)
			if gx < 3 or gy < 4:
				img.set_pixel(x, y, frame)
			else:
				var lit := ((row * 13 + col * 29) % 7) == 0
				img.set_pixel(x, y, warm_lit if lit else glass)
	return ImageTexture.create_from_image(img)


static func _make_striped_texture(c1: Color, c2: Color, stripe_w: int) -> ImageTexture:
	var sz := 128
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for y in range(sz):
		for x in range(sz):
			var band := int(x / stripe_w) % 2 == 0
			img.set_pixel(x, y, c1 if band else c2)
	return ImageTexture.create_from_image(img)


static func _make_speckle_texture(base: Color, spread: float) -> ImageTexture:
	var sz := 128
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for y in range(sz):
		for x in range(sz):
			var h := float(((x * 73856093) ^ (y * 19349663)) & 255) / 255.0 - 0.5
			img.set_pixel(x, y, Color(
				clampf(base.r + h * spread, 0.0, 1.0),
				clampf(base.g + h * spread, 0.0, 1.0),
				clampf(base.b + h * spread, 0.0, 1.0),
				1.0
			))
	return ImageTexture.create_from_image(img)
