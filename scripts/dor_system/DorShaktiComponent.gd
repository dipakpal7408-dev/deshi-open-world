class_name DorShaktiComponent
extends Node
## Dor Shakti traversal system: validates reachable attachment points via raycasts
## and dor_attachable anchors, renders the glowing kite-string, and computes controllable swing physics.

signal target_updated(has_valid_target: bool, target_position: Vector3)
signal dor_attached(anchor_position: Vector3)
signal dor_released(boost_velocity: Vector3)
signal cooldown_updated(remaining: float, total: float)

@export var max_range: float = 32.0
@export var min_rope_length: float = 3.5
@export var min_attach_height_above_player: float = 1.5
@export var swing_steer_accel: float = 18.0
@export var reel_in_speed: float = 4.5
@export var max_swing_speed: float = 24.0
@export var release_up_boost: float = 5.5
@export var release_forward_boost: float = 3.0
@export var cooldown_duration: float = 0.35

var is_swinging: bool = false
var has_valid_target: bool = false
var current_target_pos: Vector3 = Vector3.ZERO
var anchor_pos: Vector3 = Vector3.ZERO
var rope_length: float = 8.0
var cooldown_remaining: float = 0.0

var _owner_body: CharacterBody3D = null
var _camera: ThirdPersonCamera = null
var _dor_line_mesh: MeshInstance3D = null
var _dor_origin: Node3D = null


func setup(owner_body: CharacterBody3D, camera: ThirdPersonCamera, dor_origin: Node3D, dor_line: MeshInstance3D) -> void:
	_owner_body = owner_body
	_camera = camera
	_dor_origin = dor_origin
	_dor_line_mesh = dor_line
	if _dor_line_mesh != null:
		_dor_line_mesh.visible = false


func _process(delta: float) -> void:
	if cooldown_remaining > 0.0:
		cooldown_remaining = maxf(0.0, cooldown_remaining - delta)
		cooldown_updated.emit(cooldown_remaining, cooldown_duration)

	if not is_swinging:
		_scan_for_target()
	_update_dor_visual()


func try_attach() -> bool:
	if is_swinging or cooldown_remaining > 0.0 or _owner_body == null:
		return false
	if not has_valid_target:
		return false
	var dist := _owner_body.global_position.distance_to(current_target_pos)
	if dist > max_range or dist < min_rope_length * 0.5:
		return false

	anchor_pos = current_target_pos
	rope_length = clampf(dist * 0.92, min_rope_length, max_range)
	is_swinging = true
	dor_attached.emit(anchor_pos)
	return true


func release(apply_boost: bool = true) -> Vector3:
	if not is_swinging:
		return Vector3.ZERO
	is_swinging = false
	cooldown_remaining = cooldown_duration
	cooldown_updated.emit(cooldown_remaining, cooldown_duration)
	if _dor_line_mesh != null:
		_dor_line_mesh.visible = false

	var boost := Vector3.ZERO
	if apply_boost and _owner_body != null:
		var horiz := Vector3(_owner_body.velocity.x, 0.0, _owner_body.velocity.z)
		var fwd := horiz.normalized() if horiz.length_squared() > 0.1 else Vector3.ZERO
		boost = fwd * release_forward_boost + Vector3.UP * release_up_boost
	dor_released.emit(boost)
	return boost


func apply_swing_physics(velocity: Vector3, steer_dir: Vector3, gravity: float, delta: float) -> Vector3:
	if not is_swinging or _owner_body == null:
		return velocity

	var next_vel := velocity
	next_vel.y -= gravity * delta
	next_vel += steer_dir * swing_steer_accel * delta

	var to_player := _owner_body.global_position - anchor_pos
	var dist := to_player.length()
	if dist > 0.001:
		var radial_dir := to_player / dist
		if dist > rope_length:
			var outward_speed := next_vel.dot(radial_dir)
			if outward_speed > 0.0:
				next_vel -= radial_dir * outward_speed
			# Gently pull back toward rope_length without snapping
			var pull_strength := clampf((dist - rope_length) * 14.0, 0.0, 12.0)
			next_vel -= radial_dir * pull_strength * delta
		rope_length = maxf(min_rope_length, rope_length - reel_in_speed * delta * 0.25)

	if next_vel.length() > max_swing_speed:
		next_vel = next_vel.normalized() * max_swing_speed
	return next_vel


func _scan_for_target() -> void:
	if _owner_body == null or not _owner_body.is_inside_tree():
		return
	var space_state := _owner_body.get_world_3d().direct_space_state
	if space_state == null:
		return

	var origin := _owner_body.global_position + Vector3(0.0, 1.4, 0.0)
	var cam_fwd := -_camera.global_transform.basis.z if _camera != null else -_owner_body.global_transform.basis.z
	var best_pos := Vector3.ZERO
	var best_score := -INF
	var found := false

	# 1. Forgiving auto-target over explicit dor_attachable anchors
	for node in _owner_body.get_tree().get_nodes_in_group(&"dor_attachable"):
		if not (node is Node3D):
			continue
		var candidate_pos: Vector3 = (node as Node3D).global_position
		var offset := candidate_pos - origin
		var dist := offset.length()
		if dist > max_range or dist < min_rope_length:
			continue
		if candidate_pos.y < _owner_body.global_position.y + min_attach_height_above_player:
			continue
		var alignment := offset.normalized().dot(cam_fwd)
		if alignment < 0.15:
			continue
		var query := PhysicsRayQueryParameters3D.create(origin, candidate_pos)
		query.exclude = [_owner_body.get_rid()]
		var hit := space_state.intersect_ray(query)
		if hit.is_empty() or (hit["position"] as Vector3).distance_to(candidate_pos) < 1.2:
			var score := alignment * 2.0 - (dist / max_range)
			if score > best_score:
				best_score = score
				best_pos = candidate_pos
				found = true

	# 2. Fallback: raycast along camera forward to attachable surfaces
	if not found:
		var ray_end := origin + cam_fwd * max_range
		var query := PhysicsRayQueryParameters3D.create(origin, ray_end)
		query.exclude = [_owner_body.get_rid()]
		var hit := space_state.intersect_ray(query)
		if not hit.is_empty():
			var hit_pos: Vector3 = hit["position"]
			if hit_pos.y >= _owner_body.global_position.y + min_attach_height_above_player:
				best_pos = hit_pos
				found = true

	has_valid_target = found
	current_target_pos = best_pos
	target_updated.emit(has_valid_target, current_target_pos)


func _update_dor_visual() -> void:
	if _dor_line_mesh == null:
		return
	if not is_swinging or _dor_origin == null:
		_dor_line_mesh.visible = false
		return
	_dor_line_mesh.visible = true
	var start := _dor_origin.global_position
	var end := anchor_pos
	var span := end - start
	var length := span.length()
	if length < 0.05:
		return
	_dor_line_mesh.global_position = start.lerp(end, 0.5)
	_dor_line_mesh.look_at(end, Vector3.UP)
	_dor_line_mesh.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	_dor_line_mesh.scale = Vector3(1.0, length, 1.0)
