class_name DistrictDetailer
extends RefCounted
## Adds high-poly architectural landmark upgrades and GPU instanced MultiMeshInstance3D props
## to all 5 existing districts without altering existing layouts, collisions, or adding villages.


static func enhance_district(district: Node3D, district_id: StringName) -> void:
	if district == null or district.get_node_or_null("AAADetails") != null:
		return
	var root := Node3D.new()
	root.name = "AAADetails"
	district.add_child(root)

	match district_id:
		&"varanasi":
			_enhance_varanasi(root)
		&"lucknow":
			_enhance_lucknow(root)
		&"noida":
			_enhance_noida(root)
		&"industrial":
			_enhance_industrial(root)
		&"residential":
			_enhance_residential(root)


static func _make_emissive_mat(color: Color, energy: float = 2.2) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	m.roughness = 0.25
	return m


static func _make_pbr_mat(color: Color, metallic: float = 0.0, roughness: float = 0.65) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = roughness
	return m


static func _add_multimesh(parent: Node3D, mm_name: String, mesh: Mesh, transforms: Array[Transform3D], mat: Material, cull_distance: float = 125.0) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = mm_name
	mmi.multimesh = mm
	if mat != null:
		mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = cull_distance
	mmi.visibility_range_end_margin = 12.0
	mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	parent.add_child(mmi)
	return mmi


static func _add_market_canopies(root: Node3D, positions: Array[Vector3]) -> void:
	var awning := BoxMesh.new()
	awning.size = Vector3(3.8, 0.16, 2.6)
	var post := CylinderMesh.new()
	post.top_radius = 0.08
	post.bottom_radius = 0.09
	post.height = 2.6
	post.radial_segments = 8
	var awning_t: Array[Transform3D] = []
	var post_t: Array[Transform3D] = []
	for p in positions:
		awning_t.append(Transform3D(Basis.IDENTITY, p + Vector3(0.0, 2.65, 0.0)))
		post_t.append(Transform3D(Basis.IDENTITY, p + Vector3(-1.6, 1.3, -1.0)))
		post_t.append(Transform3D(Basis.IDENTITY, p + Vector3(1.6, 1.3, -1.0)))
	_add_multimesh(root, "InstancedMarketAwnings", awning, awning_t, _make_pbr_mat(Color(0.84, 0.34, 0.14), 0.0, 0.85), 110.0)
	_add_multimesh(root, "InstancedMarketPosts", post, post_t, _make_pbr_mat(Color(0.36, 0.24, 0.14), 0.0, 0.9), 110.0)


static func _add_rooftop_water_tanks(root: Node3D, positions: Array[Vector3]) -> void:
	var tank := CylinderMesh.new()
	tank.top_radius = 0.85
	tank.bottom_radius = 0.85
	tank.height = 1.65
	tank.radial_segments = 14
	var t_list: Array[Transform3D] = []
	for p in positions:
		t_list.append(Transform3D(Basis.IDENTITY, p))
	_add_multimesh(root, "InstancedRooftopTanks", tank, t_list, _make_pbr_mat(Color(0.14, 0.16, 0.20), 0.12, 0.55), 145.0)


static func _add_road_stripes(root: Node3D, z_start: float, count: int, spacing: float, x_pos: float, y_pos: float) -> void:
	var stripe := BoxMesh.new()
	stripe.size = Vector3(0.36, 0.04, 3.2)
	var t_list: Array[Transform3D] = []
	for i in range(count):
		t_list.append(Transform3D(Basis.IDENTITY, Vector3(x_pos, y_pos, z_start + float(i) * spacing)))
	_add_multimesh(root, "InstancedRoadMarkings", stripe, t_list, _make_pbr_mat(Color(0.92, 0.86, 0.68), 0.0, 0.65), 100.0)


static func _add_festive_bunting(root: Node3D, center: Vector3, span: float) -> void:
	var flag := BoxMesh.new()
	flag.size = Vector3(0.55, 0.42, 0.04)
	var saffron_t: Array[Transform3D] = []
	var gold_t: Array[Transform3D] = []
	var count := 18
	for i in range(count):
		var u := float(i) / float(count - 1)
		var x := center.x + (u - 0.5) * span
		var sag := -sin(u * PI) * 1.15
		var xf := Transform3D(Basis.IDENTITY, Vector3(x, center.y + sag, center.z))
		if i % 2 == 0:
			saffron_t.append(xf)
		else:
			gold_t.append(xf)
	_add_multimesh(root, "InstancedBuntingSaffron", flag, saffron_t, _make_pbr_mat(Color(0.98, 0.46, 0.12), 0.0, 0.72), 115.0)
	_add_multimesh(root, "InstancedBuntingGold", flag, gold_t, _make_pbr_mat(Color(1.0, 0.82, 0.16), 0.0, 0.65), 115.0)


static func _enhance_varanasi(root: Node3D) -> void:
	# 1. GPU-instanced glowing diya rows lining all ghat tiers (respectful non-combat ambiance)
	var diya_mesh := SphereMesh.new()
	diya_mesh.radius = 0.24
	diya_mesh.height = 0.22
	diya_mesh.radial_segments = 16
	diya_mesh.rings = 8
	var diya_transforms: Array[Transform3D] = []
	var tiers: Array[Vector2] = [Vector2(41.5, -0.9), Vector2(29.0, 0.0), Vector2(17.0, 0.9)]
	for tier in tiers:
		var z_pos: float = tier.x
		var y_pos: float = tier.y
		for i in range(16):
			var x := -52.5 + float(i) * 7.0
			diya_transforms.append(Transform3D(Basis.IDENTITY, Vector3(x, y_pos, z_pos)))
	_add_multimesh(root, "InstancedGhatDiyas", diya_mesh, diya_transforms, _make_emissive_mat(Color(1.0, 0.72, 0.16), 2.6))

	# 2. GPU-instanced carved sandstone ghat balustrade pillars
	var pillar_mesh := CylinderMesh.new()
	pillar_mesh.top_radius = 0.28
	pillar_mesh.bottom_radius = 0.36
	pillar_mesh.height = 2.6
	pillar_mesh.radial_segments = 20
	var pillar_transforms: Array[Transform3D] = []
	for i in range(24):
		var x := -69.0 + float(i) * 6.0
		pillar_transforms.append(Transform3D(Basis.IDENTITY, Vector3(x, 1.8, 16.5)))
	_add_multimesh(root, "InstancedGhatPillars", pillar_mesh, pillar_transforms, StylizedMaterialKit.get_material(&"sandstone"))

	# 3. Authentic Vishwanath-inspired tiered sandstone shikhara skyline landmark
	var spire_root := Node3D.new()
	spire_root.name = "ShikharaLandmark"
	spire_root.position = Vector3(0.0, 1.0, -52.0)
	root.add_child(spire_root)
	var gold_mat := _make_pbr_mat(Color(0.98, 0.76, 0.18), 0.85, 0.22)
	var stone_mat := StylizedMaterialKit.get_material(&"sandstone")
	for i in range(5):
		var seg := MeshInstance3D.new()
		var box := CylinderMesh.new()
		var r := 6.8 - float(i) * 1.1
		box.top_radius = r * 0.84
		box.bottom_radius = r
		box.height = 4.6
		box.radial_segments = 24
		seg.mesh = box
		seg.position = Vector3(0.0, 2.3 + float(i) * 4.4, 0.0)
		seg.material_override = gold_mat if i >= 3 else stone_mat
		spire_root.add_child(seg)
	var kalash := MeshInstance3D.new()
	var km := SphereMesh.new()
	km.radius = 1.65
	km.height = 2.6
	km.radial_segments = 24
	km.rings = 16
	kalash.mesh = km
	kalash.position = Vector3(0.0, 24.4, 0.0)
	kalash.material_override = gold_mat
	spire_root.add_child(kalash)

	# 4. Boat bow lanterns (emissive glow reflecting near river water)
	var boat_lamp := SphereMesh.new()
	boat_lamp.radius = 0.26
	boat_lamp.height = 0.52
	boat_lamp.radial_segments = 10
	boat_lamp.rings = 6
	var boat_l_t: Array[Transform3D] = [
		Transform3D(Basis.IDENTITY, Vector3(-19.2, -0.7, 53.0)),
		Transform3D(Basis.IDENTITY, Vector3(20.6, -0.7, 59.0)),
	]
	_add_multimesh(root, "InstancedBoatLanterns", boat_lamp, boat_l_t, _make_emissive_mat(Color(1.0, 0.68, 0.18), 3.0), 135.0)

	# 5. Old-city market canopy stalls along upper lane & rooftop water tanks for parkour authenticity
	_add_market_canopies(root, [
		Vector3(-22.0, 1.0, -2.0), Vector3(-12.0, 1.0, -2.0),
		Vector3(12.0, 1.0, -2.0), Vector3(22.0, 1.0, -2.0),
	])
	_add_rooftop_water_tanks(root, [
		Vector3(-20.0, 12.2, -24.0), Vector3(20.0, 14.2, -24.0),
		Vector3(-36.0, 10.2, -16.0), Vector3(36.0, 11.2, -18.0),
	])
	_add_festive_bunting(root, Vector3(0.0, 6.4, 2.0), 34.0)


static func _enhance_lucknow(root: Node3D) -> void:
	# 1. Authentic Rumi Darwaza-inspired grand decorative arch crest & minarets
	var gate_root := Node3D.new()
	gate_root.name = "RumiArchCrown"
	gate_root.position = Vector3(0.0, 16.0, -10.0)
	root.add_child(gate_root)

	var arch_ring := TorusMesh.new()
	arch_ring.inner_radius = 6.2
	arch_ring.outer_radius = 7.9
	arch_ring.rings = 32
	arch_ring.ring_segments = 16
	var arch_mi := MeshInstance3D.new()
	arch_mi.mesh = arch_ring
	arch_mi.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	arch_mi.position = Vector3(0.0, -2.2, 2.3)
	arch_mi.material_override = StylizedMaterialKit.get_material(&"heritage_stone")
	gate_root.add_child(arch_mi)

	var gold_mat := _make_pbr_mat(Color(0.96, 0.74, 0.22), 0.78, 0.25)
	for i in range(7):
		var finial := MeshInstance3D.new()
		var fm := CylinderMesh.new()
		fm.top_radius = 0.08
		fm.bottom_radius = 0.42
		fm.height = 2.6
		fm.radial_segments = 16
		finial.mesh = fm
		finial.position = Vector3(-9.0 + float(i) * 3.0, 1.4, 0.0)
		finial.material_override = gold_mat
		gate_root.add_child(finial)

	# 2. GPU-instanced courtyard colonnade pillars (24 rounded pillars)
	var col_mesh := CylinderMesh.new()
	col_mesh.top_radius = 0.42
	col_mesh.bottom_radius = 0.5
	col_mesh.height = 6.2
	col_mesh.radial_segments = 20
	var col_transforms: Array[Transform3D] = []
	var sides: Array[float] = [-1.0, 1.0]
	for side in sides:
		for i in range(12):
			col_transforms.append(Transform3D(Basis.IDENTITY, Vector3(side * 30.0, 3.1, -34.0 + float(i) * 6.0)))
	_add_multimesh(root, "InstancedCourtyardColonnade", col_mesh, col_transforms, StylizedMaterialKit.get_material(&"heritage_stone"))

	# 3. GPU-instanced warm Nawabi courtyard lanterns
	var lamp_mesh := SphereMesh.new()
	lamp_mesh.radius = 0.36
	lamp_mesh.height = 0.72
	lamp_mesh.radial_segments = 16
	lamp_mesh.rings = 10
	var lamp_transforms: Array[Transform3D] = []
	for side in sides:
		for i in range(12):
			lamp_transforms.append(Transform3D(Basis.IDENTITY, Vector3(side * 28.0, 4.6, -34.0 + float(i) * 6.0)))
	_add_multimesh(root, "InstancedHeritageLanterns", lamp_mesh, lamp_transforms, _make_emissive_mat(Color(1.0, 0.78, 0.32), 2.5))

	# 4. Reflective marble courtyard medallion inlay
	var ring := CylinderMesh.new()
	ring.top_radius = 12.0
	ring.bottom_radius = 12.0
	ring.height = 0.08
	ring.radial_segments = 48
	var ring_mi := MeshInstance3D.new()
	ring_mi.mesh = ring
	ring_mi.position = Vector3(0.0, 0.04, 6.0)
	ring_mi.material_override = _make_pbr_mat(Color(0.92, 0.88, 0.78), 0.15, 0.14)
	root.add_child(ring_mi)

	# 5. Nawabi bazaar awnings & manicured boulevard trees
	_add_market_canopies(root, [
		Vector3(-20.0, 0.0, 18.0), Vector3(20.0, 0.0, 18.0),
		Vector3(-20.0, 0.0, 26.0), Vector3(20.0, 0.0, 26.0),
	])
	_add_festive_bunting(root, Vector3(0.0, 7.2, 22.0), 36.0)
	var lk_trunk := CylinderMesh.new()
	lk_trunk.top_radius = 0.22
	lk_trunk.bottom_radius = 0.32
	lk_trunk.height = 3.4
	lk_trunk.radial_segments = 12
	var lk_canopy := SphereMesh.new()
	lk_canopy.radius = 2.0
	lk_canopy.height = 3.2
	lk_canopy.radial_segments = 14
	lk_canopy.rings = 10
	var lt: Array[Transform3D] = []
	var lc: Array[Transform3D] = []
	var lk_pts: Array[Vector3] = [Vector3(-18, 0, -24), Vector3(18, 0, -24), Vector3(-24, 0, 8), Vector3(24, 0, 8)]
	for lp in lk_pts:
		lt.append(Transform3D(Basis.IDENTITY, lp + Vector3(0.0, 1.7, 0.0)))
		lc.append(Transform3D(Basis.IDENTITY, lp + Vector3(0.0, 4.2, 0.0)))
	_add_multimesh(root, "InstancedAvenueTrunks", lk_trunk, lt, _make_pbr_mat(Color(0.35, 0.23, 0.14), 0.0, 0.9), 130.0)
	_add_multimesh(root, "InstancedAvenueCanopies", lk_canopy, lc, StylizedMaterialKit.get_material(&"grass"), 130.0)


static func _enhance_noida(root: Node3D) -> void:
	# 1. Iconic Cable-Stayed Flyover Arch (inspired by modern NCR expressways)
	var arch_root := Node3D.new()
	arch_root.name = "ExpresswayCableArch"
	arch_root.position = Vector3(0.0, 6.2, -14.0)
	root.add_child(arch_root)
	var arch_mesh := TorusMesh.new()
	arch_mesh.inner_radius = 13.5
	arch_mesh.outer_radius = 15.0
	arch_mesh.rings = 40
	arch_mesh.ring_segments = 16
	var arch_mi := MeshInstance3D.new()
	arch_mi.mesh = arch_mesh
	arch_mi.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	arch_mi.material_override = _make_pbr_mat(Color(0.84, 0.88, 0.94), 0.65, 0.25)
	arch_root.add_child(arch_mi)

	var glow_ring := MeshInstance3D.new()
	var gm := TorusMesh.new()
	gm.inner_radius = 14.0
	gm.outer_radius = 14.3
	gm.rings = 40
	gm.ring_segments = 12
	glow_ring.mesh = gm
	glow_ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	glow_ring.material_override = _make_emissive_mat(Color(0.28, 0.78, 1.0), 2.4)
	arch_root.add_child(glow_ring)

	# 2. GPU-instanced LED highway streetlights along both sides of the flyover
	var pole_mesh := CylinderMesh.new()
	pole_mesh.top_radius = 0.12
	pole_mesh.bottom_radius = 0.18
	pole_mesh.height = 6.2
	pole_mesh.radial_segments = 12
	var head_mesh := BoxMesh.new()
	head_mesh.size = Vector3(1.1, 0.18, 0.45)

	var pole_t: Array[Transform3D] = []
	var head_t: Array[Transform3D] = []
	var sides: Array[float] = [-1.0, 1.0]
	for side in sides:
		for i in range(12):
			var z: float = -46.0 + float(i) * 8.4
			pole_t.append(Transform3D(Basis.IDENTITY, Vector3(side * 7.6, 9.2, z)))
			head_t.append(Transform3D(Basis.IDENTITY, Vector3(side * 7.0, 12.2, z)))
	_add_multimesh(root, "InstancedHighwayPoles", pole_mesh, pole_t, _make_pbr_mat(Color(0.25, 0.28, 0.34), 0.75, 0.35))
	_add_multimesh(root, "InstancedHighwayLEDs", head_mesh, head_t, _make_emissive_mat(Color(0.95, 0.90, 0.72), 3.0))

	# 3. Aviation beacons & communication spires on the 4 skyline towers
	var beacon_mesh := SphereMesh.new()
	beacon_mesh.radius = 0.55
	beacon_mesh.height = 1.1
	beacon_mesh.radial_segments = 10
	beacon_mesh.rings = 6
	var beacon_t: Array[Transform3D] = [
		Transform3D(Basis.IDENTITY, Vector3(-24.0, 35.2, -12.0)),
		Transform3D(Basis.IDENTITY, Vector3(24.0, 35.2, -12.0)),
		Transform3D(Basis.IDENTITY, Vector3(-34.0, 47.2, -44.0)),
		Transform3D(Basis.IDENTITY, Vector3(34.0, 47.2, -44.0)),
	]
	_add_multimesh(root, "InstancedTowerBeacons", beacon_mesh, beacon_t, _make_emissive_mat(Color(1.0, 0.24, 0.22), 3.2), 180.0)

	# 4. Indian expressway lane markings & rooftop utility tanks
	_add_road_stripes(root, -44.0, 14, 6.8, 0.0, 6.12)
	_add_rooftop_water_tanks(root, [
		Vector3(-24.0, 34.4, -12.0), Vector3(24.0, 34.4, -12.0),
	])


static func _enhance_industrial(root: Node3D) -> void:
	var bollard := CylinderMesh.new()
	bollard.top_radius = 0.22
	bollard.bottom_radius = 0.25
	bollard.height = 1.2
	bollard.radial_segments = 16
	var transforms: Array[Transform3D] = []
	for i in range(20):
		var x := -38.0 + float(i) * 4.0
		transforms.append(Transform3D(Basis.IDENTITY, Vector3(x, 0.6, -4.0)))
	_add_multimesh(root, "InstancedHazardBollards", bollard, transforms, _make_pbr_mat(Color(0.95, 0.62, 0.12), 0.2, 0.55), 105.0)
	_add_road_stripes(root, -28.0, 10, 6.2, 0.0, 0.05)
	_add_rooftop_water_tanks(root, [Vector3(-18.0, 8.8, -14.0), Vector3(18.0, 8.8, -14.0)])


static func _enhance_residential(root: Node3D) -> void:
	# Urban park boulevard trees (non-village manicured city park)
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.22
	trunk.bottom_radius = 0.34
	trunk.height = 3.6
	trunk.radial_segments = 14
	var canopy := SphereMesh.new()
	canopy.radius = 2.1
	canopy.height = 3.4
	canopy.radial_segments = 18
	canopy.rings = 12
	var t_trunks: Array[Transform3D] = []
	var t_canopy: Array[Transform3D] = []
	var tree_positions: Array[Vector3] = [
		Vector3(-11, 0, -14), Vector3(11, 0, -14),
		Vector3(-11, 0, 2), Vector3(11, 0, 2),
		Vector3(-32, 0, 0), Vector3(32, 0, 0),
	]
	for pos in tree_positions:
		t_trunks.append(Transform3D(Basis.IDENTITY, pos + Vector3(0, 1.8, 0)))
		t_canopy.append(Transform3D(Basis.IDENTITY, pos + Vector3(0, 4.4, 0)))
	_add_multimesh(root, "InstancedParkTrunks", trunk, t_trunks, _make_pbr_mat(Color(0.36, 0.24, 0.14), 0.0, 0.9), 130.0)
	_add_multimesh(root, "InstancedParkCanopies", canopy, t_canopy, StylizedMaterialKit.get_material(&"grass"), 130.0)
	_add_road_stripes(root, -24.0, 9, 6.0, 0.0, 0.05)
	_add_rooftop_water_tanks(root, [Vector3(-22.0, 10.6, -18.0), Vector3(22.0, 10.6, -18.0)])
