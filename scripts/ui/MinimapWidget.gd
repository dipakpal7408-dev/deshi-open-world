class_name MinimapWidget
extends Control
## Live circular open-world radar minimap displaying player heading, nearby vehicles,
## Sheru, Tuntun, enemies/bosses, runaway kites, and fictional patrol units.

@export var radar_range: float = 48.0
@export var rotate_with_camera: bool = false

var _player: Node3D = null
var _camera: Node3D = null
var _pulse_time: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(128, 128)


func bind_player(p: Node3D, cam: Node3D = null) -> void:
	_player = p
	if cam != null:
		_camera = cam


func _process(delta: float) -> void:
	_pulse_time += delta
	if visible:
		queue_redraw()


func _world_to_radar(world_pos: Vector3, center: Vector2, radius: float, yaw: float) -> Vector2:
	if _player == null:
		return center
	var diff := world_pos - _player.global_position
	var rel := Vector2(diff.x, diff.z)
	if rotate_with_camera:
		rel = rel.rotated(-yaw)
	var scaled := (rel / maxf(radar_range, 1.0)) * (radius - 10.0)
	if scaled.length() > radius - 8.0:
		scaled = scaled.normalized() * (radius - 8.0)
	return center + scaled


func _draw() -> void:
	var s := size
	var center := s * 0.5
	var radius := minf(s.x, s.y) * 0.5 - 3.0
	if radius <= 8.0:
		return

	# Dark glass radar disc & gold border ring
	draw_circle(center, radius, Color(0.04, 0.06, 0.14, 0.80))
	draw_arc(center, radius * 0.62, 0.0, TAU, 36, Color(0.35, 0.55, 0.78, 0.25), 1.0)
	draw_arc(center, radius * 0.31, 0.0, TAU, 28, Color(0.35, 0.55, 0.78, 0.20), 1.0)
	draw_arc(center, radius, 0.0, TAU, 48, Color(1.0, 0.74, 0.12, 0.85), 2.2)

	# Subtle grid/road crosshair
	draw_line(center + Vector2(-radius + 6.0, 0.0), center + Vector2(radius - 6.0, 0.0), Color(0.45, 0.56, 0.72, 0.22), 1.0)
	draw_line(center + Vector2(0.0, -radius + 6.0), center + Vector2(0.0, radius - 6.0), Color(0.45, 0.56, 0.72, 0.22), 1.0)

	# Cardinal N marker
	var font := ThemeDB.fallback_font
	if font != null:
		draw_string(font, center + Vector2(-4.0, -radius + 14.0), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.84, 0.32, 0.95))

	if _player == null or not is_inside_tree():
		draw_circle(center, 4.0, Color(0.25, 0.92, 1.0, 1.0))
		return

	var yaw := _player.rotation.y
	var tree := get_tree()

	# Vehicles (light slate rectangles)
	for node in tree.get_nodes_in_group(&"vehicles"):
		if node is Node3D and is_instance_valid(node):
			var p := _world_to_radar((node as Node3D).global_position, center, radius, yaw)
			draw_rect(Rect2(p - Vector2(3.5, 3.5), Vector2(7.0, 7.0)), Color(0.76, 0.82, 0.90, 0.90))

	# Runaway kite collectibles (cyan diamonds)
	for node in tree.get_nodes_in_group(&"patang_collectible"):
		if node is Node3D and is_instance_valid(node):
			var collected := false
			var raw_c: Variant = node.get("collected")
			if raw_c is bool:
				collected = raw_c
			if not collected:
				var p := _world_to_radar((node as Node3D).global_position, center, radius, yaw)
				var pts := PackedVector2Array([
					p + Vector2(0.0, -4.5),
					p + Vector2(4.0, 0.0),
					p + Vector2(0.0, 4.5),
					p + Vector2(-4.0, 0.0),
				])
				draw_colored_polygon(pts, Color(0.20, 0.96, 0.95, 0.95))

	# Citizens (soft muted dots)
	for node in tree.get_nodes_in_group(&"citizens"):
		if node is Node3D and is_instance_valid(node):
			var p := _world_to_radar((node as Node3D).global_position, center, radius, yaw)
			draw_circle(p, 2.2, Color(0.72, 0.78, 0.86, 0.65))

	# Companion Sheru (amber dot)
	var sheru := tree.get_first_node_in_group(&"companion") as Node3D
	if sheru == null and get_parent() != null and get_parent().get_parent() != null:
		sheru = get_parent().get_parent().get_node_or_null("Sheru") as Node3D
	if sheru != null and is_instance_valid(sheru):
		var sp := _world_to_radar(sheru.global_position, center, radius, yaw)
		draw_circle(sp, 3.6, Color(1.0, 0.68, 0.22, 0.95))

	# Mission NPC Tuntun (gold halo marker)
	var tuntun := tree.get_first_node_in_group(&"mission_npc") as Node3D
	if tuntun == null and get_parent() != null and get_parent().get_parent() != null:
		tuntun = get_parent().get_parent().get_node_or_null("Tuntun") as Node3D
	if tuntun != null and is_instance_valid(tuntun):
		var tp := _world_to_radar(tuntun.global_position, center, radius, yaw)
		draw_circle(tp, 4.8, Color(1.0, 0.84, 0.14, 0.35))
		draw_circle(tp, 3.2, Color(1.0, 0.86, 0.18, 1.0))

	# Enemies (red / pulsing larger boss marker)
	for node in tree.get_nodes_in_group(&"enemies"):
		if node is Node3D and is_instance_valid(node):
			if node.has_method(&"is_defeated") and bool(node.call(&"is_defeated")):
				continue
			var ep := _world_to_radar((node as Node3D).global_position, center, radius, yaw)
			var is_boss := false
			var raw_b: Variant = node.get("is_boss")
			if raw_b is bool:
				is_boss = raw_b
			var r := (5.5 + sin(_pulse_time * 6.0) * 1.1) if is_boss else 3.6
			draw_circle(ep, r, Color(1.0, 0.22, 0.20, 0.96))

	# Patrol units (flashing blue/red)
	var flash_blue := fmod(_pulse_time * 5.0, 2.0) < 1.0
	var pcol := Color(0.24, 0.56, 1.0, 1.0) if flash_blue else Color(1.0, 0.22, 0.22, 1.0)
	for node in tree.get_nodes_in_group(&"police"):
		if node is Node3D and is_instance_valid(node):
			var up := _world_to_radar((node as Node3D).global_position, center, radius, yaw)
			draw_circle(up, 4.2, pcol)

	# Subtle camera view cone showing look direction
	var cone_yaw := _camera.rotation.y if (_camera != null and is_instance_valid(_camera)) else _player.rotation.y
	var cam_fwd := Vector2(-sin(cone_yaw), -cos(cone_yaw))
	if rotate_with_camera:
		cam_fwd = Vector2(0.0, -1.0)
	var half_fov := 0.48
	var cone_len := radius * 0.72
	var cone_pts := PackedVector2Array([
		center,
		center + cam_fwd.rotated(-half_fov) * cone_len,
		center + cam_fwd * cone_len,
		center + cam_fwd.rotated(half_fov) * cone_len,
	])
	draw_colored_polygon(cone_pts, Color(0.28, 0.90, 1.0, 0.14))

	# Player directional chevron at radar center
	var heading := -_player.global_transform.basis.z
	var fwd := Vector2(heading.x, heading.z).normalized()
	if fwd.length_squared() < 0.01:
		fwd = Vector2(0.0, -1.0)
	if rotate_with_camera:
		fwd = Vector2(0.0, -1.0)
	var right := Vector2(-fwd.y, fwd.x)
	var arrow := PackedVector2Array([
		center + fwd * 7.5,
		center - fwd * 4.5 + right * 4.8,
		center - fwd * 2.0,
		center - fwd * 4.5 - right * 4.8,
	])
	draw_colored_polygon(arrow, Color(0.32, 0.96, 1.0, 1.0))
