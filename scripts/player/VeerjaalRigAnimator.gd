class_name VeerjaalRigAnimator
extends Node
## Builds smooth procedural AnimationLibrary clips for VEERJAAL's articulated body rig
## (torso breathing, legs/knees, arms/forearms, hands, scarf secondary motion, and natural eye blink).

@export var anim_player_path: NodePath
@export var anim_tree_path: NodePath
@export var scarf_tail_path: NodePath

var _anim_player: AnimationPlayer = null
var _anim_tree: AnimationTree = null
var _playback: AnimationNodeStateMachinePlayback = null
var _scarf_tail: Node3D = null
var _eye_l: Node3D = null
var _eye_r: Node3D = null
var _brow_l: Node3D = null
var _brow_r: Node3D = null
var _head: Node3D = null
var _torso: Node3D = null
var _fingers_l: Node3D = null
var _fingers_r: Node3D = null
var _current_state: StringName = &"Idle"
var _scarf_time: float = 0.0
var _blink_timer: float = 2.8
var _blink_phase: float = 0.0
var _gaze_timer: float = 1.6
var _target_head_yaw: float = 0.0
var _wind_strength: float = 0.35


func set_wind_strength(strength: float) -> void:
	_wind_strength = clampf(strength, 0.0, 1.5)


func _ready() -> void:
	_anim_player = get_node_or_null(anim_player_path) as AnimationPlayer
	_anim_tree = get_node_or_null(anim_tree_path) as AnimationTree
	_scarf_tail = get_node_or_null(scarf_tail_path) as Node3D
	var owner_node := get_parent()
	if owner_node != null:
		_eye_l = owner_node.get_node_or_null("%EyeL") as Node3D
		_eye_r = owner_node.get_node_or_null("%EyeR") as Node3D
		_brow_l = owner_node.get_node_or_null("%BrowL") as Node3D
		_brow_r = owner_node.get_node_or_null("%BrowR") as Node3D
		_head = owner_node.get_node_or_null("%Head") as Node3D
		_torso = owner_node.get_node_or_null("BodyRoot/Torso") as Node3D
		_fingers_l = owner_node.get_node_or_null("BodyRoot/Torso/ArmL/ForearmL/HandL/FingersL") as Node3D
		_fingers_r = owner_node.get_node_or_null("BodyRoot/Torso/ArmR/ForearmR/HandR/FingersR") as Node3D

	if _anim_player != null:
		_build_animation_library()
	if _anim_tree != null:
		_setup_state_machine()
		_anim_tree.active = true
		_playback = _anim_tree.get("parameters/playback") as AnimationNodeStateMachinePlayback


func update_locomotion(horizontal_speed: float, max_run_speed: float, is_on_floor: bool, vertical_velocity: float, delta: float, is_crouching: bool = false) -> void:
	var next_state: StringName = &"Idle"
	if not is_on_floor:
		next_state = &"Jump" if vertical_velocity > 0.5 else &"Fall"
	elif horizontal_speed > max_run_speed * 0.65 and not is_crouching:
		next_state = &"Run"
	elif horizontal_speed > 0.35:
		next_state = &"Walk"
	else:
		next_state = &"Idle"

	if next_state != _current_state:
		_current_state = next_state
		if _playback != null:
			_playback.travel(next_state)

	_animate_scarf(horizontal_speed, is_on_floor, delta)
	_animate_blink(delta)
	_animate_face_and_hands(horizontal_speed, is_on_floor, delta, is_crouching)


func trigger_land() -> void:
	if _playback != null:
		_playback.travel(&"Land")
		_current_state = &"Land"


func get_current_state() -> StringName:
	return _current_state


func _animate_blink(delta: float) -> void:
	if _eye_l == null or _eye_r == null:
		return
	if _blink_phase > 0.0:
		_blink_phase = maxf(0.0, _blink_phase - delta * 8.5)
		var sy := clampf(absf(_blink_phase - 0.5) * 2.0, 0.08, 1.0)
		_eye_l.scale.y = sy
		_eye_r.scale.y = sy
	else:
		_eye_l.scale.y = 1.0
		_eye_r.scale.y = 1.0
		_blink_timer -= delta
		if _blink_timer <= 0.0:
			_blink_phase = 1.0
			_blink_timer = randf_range(2.6, 4.8)


func _animate_scarf(horizontal_speed: float, is_on_floor: bool, delta: float) -> void:
	if _scarf_tail == null:
		return
	_scarf_time += delta * (3.2 + horizontal_speed * 0.95 + _wind_strength * 2.4)
	var wind_pitch := deg_to_rad(18.0 + _wind_strength * 14.0 + clampf(horizontal_speed * 5.2, 0.0, 52.0))
	if not is_on_floor:
		wind_pitch += deg_to_rad(16.0)
	var flutter := sin(_scarf_time) * deg_to_rad(6.0 + _wind_strength * 5.0 + horizontal_speed * 0.85)
	_scarf_tail.rotation.x = lerpf(_scarf_tail.rotation.x, wind_pitch + flutter, clampf(11.0 * delta, 0.0, 1.0))
	_scarf_tail.rotation.z = cos(_scarf_time * 0.72) * deg_to_rad(5.5 + _wind_strength * 4.5)


func _animate_face_and_hands(horizontal_speed: float, is_on_floor: bool, delta: float, is_crouching: bool = false) -> void:
	# Subtle athletic torso lean while running, airborne, or crouching
	if _torso != null:
		var target_lean := deg_to_rad(clampf(horizontal_speed * 1.45, 0.0, 14.0))
		if is_crouching:
			target_lean = deg_to_rad(22.0)
		elif not is_on_floor:
			target_lean = deg_to_rad(10.0)
		_torso.rotation.x = lerpf(_torso.rotation.x, target_lean, clampf(8.0 * delta, 0.0, 1.0))
		var root_node := get_parent().get_node_or_null("%BodyRoot") as Node3D
		if root_node != null:
			var target_y := -0.34 if is_crouching else 0.0
			root_node.position.y = lerpf(root_node.position.y, target_y, clampf(10.0 * delta, 0.0, 1.0))

	# Natural subtle head look-around when idle, locked forward when moving
	if _head != null:
		if horizontal_speed < 0.35 and is_on_floor:
			_gaze_timer -= delta
			if _gaze_timer <= 0.0:
				_target_head_yaw = randf_range(-0.18, 0.18)
				_gaze_timer = randf_range(2.0, 4.2)
		else:
			_target_head_yaw = 0.0
		_head.rotation.y = lerpf(_head.rotation.y, _target_head_yaw, clampf(4.5 * delta, 0.0, 1.0))

	# Subtle focused brow angle when sprinting/airborne
	var brow_tilt := deg_to_rad(12.0 if (horizontal_speed > 5.0 or not is_on_floor) else 6.0)
	if _brow_l != null:
		_brow_l.rotation.z = lerpf(_brow_l.rotation.z, -brow_tilt, clampf(6.0 * delta, 0.0, 1.0))
	if _brow_r != null:
		_brow_r.rotation.z = lerpf(_brow_r.rotation.z, brow_tilt, clampf(6.0 * delta, 0.0, 1.0))

	# Subtle relaxed finger curl when idle, tighter grip when running/airborne
	var curl_x := deg_to_rad(32.0 if (horizontal_speed > 4.5 or not is_on_floor) else 10.0)
	if _fingers_l != null:
		_fingers_l.rotation.x = lerpf(_fingers_l.rotation.x, curl_x, clampf(8.0 * delta, 0.0, 1.0))
	if _fingers_r != null:
		_fingers_r.rotation.x = lerpf(_fingers_r.rotation.x, curl_x, clampf(8.0 * delta, 0.0, 1.0))


func _build_animation_library() -> void:
	var lib := AnimationLibrary.new()
	lib.add_animation(&"idle", _make_idle_anim())
	lib.add_animation(&"walk", _make_stride_anim(0.72, 0.36, 0.045, 0.28))
	lib.add_animation(&"run", _make_stride_anim(0.42, 0.72, 0.085, 0.65))
	lib.add_animation(&"jump", _make_pose_anim(0.4, Vector3(0, 0.08, 0), -0.45, 0.35, -0.55))
	lib.add_animation(&"fall", _make_pose_anim(0.5, Vector3(0, 0.04, 0), -0.25, 0.25, -0.8))
	lib.add_animation(&"land", _make_pose_anim(0.25, Vector3(0, -0.14, 0), 0.35, -0.35, 0.25))
	if _anim_player.has_animation_library(&""):
		_anim_player.remove_animation_library(&"")
	_anim_player.add_animation_library(&"", lib)


func _make_idle_anim() -> Animation:
	var anim := Animation.new()
	anim.length = 2.4
	anim.loop_mode = Animation.LOOP_LINEAR
	var t_idx := anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(t_idx, ^"BodyRoot/Torso:position")
	anim.position_track_insert_key(t_idx, 0.0, Vector3(0, 1.08, 0))
	anim.position_track_insert_key(t_idx, 1.2, Vector3(0, 1.11, 0))
	anim.position_track_insert_key(t_idx, 2.4, Vector3(0, 1.08, 0))
	_add_rot_x_cycle(anim, ^"BodyRoot/Torso/ArmL:rotation", 2.4, 0.04)
	_add_rot_x_cycle(anim, ^"BodyRoot/Torso/ArmR:rotation", 2.4, -0.04)
	return anim


func _make_stride_anim(duration: float, leg_swing: float, bob: float, knee_bend: float) -> Animation:
	var anim := Animation.new()
	anim.length = duration
	anim.loop_mode = Animation.LOOP_LINEAR
	var half := duration * 0.5

	var torso := anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(torso, ^"BodyRoot/Torso:position")
	anim.position_track_insert_key(torso, 0.0, Vector3(0, 1.08, 0))
	anim.position_track_insert_key(torso, duration * 0.25, Vector3(0, 1.08 + bob, 0))
	anim.position_track_insert_key(torso, half, Vector3(0, 1.08, 0))
	anim.position_track_insert_key(torso, duration * 0.75, Vector3(0, 1.08 + bob, 0))
	anim.position_track_insert_key(torso, duration, Vector3(0, 1.08, 0))

	_add_rot_x_cycle(anim, ^"BodyRoot/LegL:rotation", duration, leg_swing)
	_add_rot_x_cycle(anim, ^"BodyRoot/LegR:rotation", duration, -leg_swing)
	_add_rot_x_cycle(anim, ^"BodyRoot/LegL/ShinL:rotation", duration, knee_bend)
	_add_rot_x_cycle(anim, ^"BodyRoot/LegR/ShinR:rotation", duration, -knee_bend)
	_add_rot_x_cycle(anim, ^"BodyRoot/Torso/ArmL:rotation", duration, -leg_swing * 0.85)
	_add_rot_x_cycle(anim, ^"BodyRoot/Torso/ArmR:rotation", duration, leg_swing * 0.85)
	_add_rot_x_cycle(anim, ^"BodyRoot/Torso/ArmL/ForearmL:rotation", duration, -knee_bend * 0.45)
	_add_rot_x_cycle(anim, ^"BodyRoot/Torso/ArmR/ForearmR:rotation", duration, knee_bend * 0.45)
	return anim


func _make_pose_anim(duration: float, torso_offset: Vector3, leg_l_x: float, leg_r_x: float, arm_x: float) -> Animation:
	var anim := Animation.new()
	anim.length = duration
	var t := anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(t, ^"BodyRoot/Torso:position")
	anim.position_track_insert_key(t, 0.0, Vector3(0, 1.08, 0) + torso_offset)

	for pair in [
		[^"BodyRoot/LegL:rotation", Vector3(leg_l_x, 0, 0)],
		[^"BodyRoot/LegR:rotation", Vector3(leg_r_x, 0, 0)],
		[^"BodyRoot/Torso/ArmL:rotation", Vector3(arm_x, 0, 0)],
		[^"BodyRoot/Torso/ArmR:rotation", Vector3(arm_x, 0, 0)],
	]:
		var rt := anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(rt, pair[0])
		anim.rotation_track_insert_key(rt, 0.0, Quaternion.from_euler(pair[1]))
	return anim


func _add_rot_x_cycle(anim: Animation, path: NodePath, duration: float, amp: float) -> void:
	var rt := anim.add_track(Animation.TYPE_ROTATION_3D)
	anim.track_set_path(rt, path)
	anim.rotation_track_insert_key(rt, 0.0, Quaternion.from_euler(Vector3(amp, 0, 0)))
	anim.rotation_track_insert_key(rt, duration * 0.5, Quaternion.from_euler(Vector3(-amp, 0, 0)))
	anim.rotation_track_insert_key(rt, duration, Quaternion.from_euler(Vector3(amp, 0, 0)))


func _setup_state_machine() -> void:
	var sm := AnimationNodeStateMachine.new()
	for entry in [
		[&"Idle", &"idle"],
		[&"Walk", &"walk"],
		[&"Run", &"run"],
		[&"Jump", &"jump"],
		[&"Fall", &"fall"],
		[&"Land", &"land"],
	]:
		var node := AnimationNodeAnimation.new()
		node.animation = entry[1]
		sm.add_node(entry[0], node)

	for state_name in [&"Idle", &"Walk", &"Run", &"Jump", &"Fall", &"Land"]:
		if state_name != &"Idle":
			var t := AnimationNodeStateMachineTransition.new()
			t.xfade_time = 0.14
			sm.add_transition(&"Idle", state_name, t)
			var back := AnimationNodeStateMachineTransition.new()
			back.xfade_time = 0.14
			sm.add_transition(state_name, &"Idle", back)

	for pair in [
		[&"Walk", &"Run"], [&"Run", &"Walk"],
		[&"Walk", &"Jump"], [&"Run", &"Jump"],
		[&"Jump", &"Fall"], [&"Fall", &"Land"],
		[&"Land", &"Walk"], [&"Land", &"Run"],
	]:
		var tr := AnimationNodeStateMachineTransition.new()
		tr.xfade_time = 0.12
		sm.add_transition(pair[0], pair[1], tr)

	var start_tr := AnimationNodeStateMachineTransition.new()
	start_tr.advance_mode = AnimationNodeStateMachineTransition.ADVANCE_MODE_AUTO
	sm.add_transition(&"Start", &"Idle", start_tr)

	_anim_tree.tree_root = sm
