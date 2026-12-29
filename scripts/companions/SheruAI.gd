class_name SheruAI
extends CharacterBody3D
## Sheru companion AI: follow, catch-up, idle, run, bark/alert on nearby danger,
## avoid blocking player movement, and recover safely from stuck or distant states.

enum State { IDLE, FOLLOW, CATCH_UP, ALERT_BARK }

signal barked(danger_position: Vector3)
signal collectible_spotted(collectible_position: Vector3)

@export var follow_distance: float = 2.6
@export var catch_up_distance: float = 8.5
@export var teleport_recover_distance: float = 28.0
@export var walk_speed: float = 5.2
@export var run_speed: float = 10.2
@export var danger_detect_radius: float = 12.0
@export var collectible_detect_radius: float = 22.0
@export var gravity: float = 24.0

var state: State = State.IDLE
var _player: Node3D = null
var _bark_cooldown: float = 0.0
var _hint_cooldown: float = 0.0
var _stuck_timer: float = 0.0
var _last_pos: Vector3 = Vector3.ZERO


func _ready() -> void:
	add_to_group(&"companions")
	_last_pos = global_position


func set_follow_target(target: Node3D) -> void:
	_player = target


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta

	if _bark_cooldown > 0.0:
		_bark_cooldown = maxf(0.0, _bark_cooldown - delta)
	if _hint_cooldown > 0.0:
		_hint_cooldown = maxf(0.0, _hint_cooldown - delta)

	if _player == null or not is_instance_valid(_player):
		_find_player()
		move_and_slide()
		return

	var target_spot := _player.global_position + (-_player.global_transform.basis.z * -1.8) + (_player.global_transform.basis.x * 1.6)
	var dist_to_player := global_position.distance_to(_player.global_position)

	# Safe recovery if too far away
	if dist_to_player > teleport_recover_distance:
		global_position = _player.global_position + Vector3(1.8, 0.5, 1.8)
		velocity = Vector3.ZERO
		_stuck_timer = 0.0
		return

	# Check nearby danger (enemies)
	var nearby_enemy := _find_nearby_enemy()
	if nearby_enemy != null and _bark_cooldown <= 0.0 and dist_to_player < catch_up_distance:
		state = State.ALERT_BARK
		_bark_cooldown = 4.0
		barked.emit(nearby_enemy.global_position)
	elif dist_to_player > catch_up_distance:
		state = State.CATCH_UP
	elif dist_to_player > follow_distance:
		state = State.FOLLOW
	else:
		state = State.IDLE

	# Spot nearby uncollected RunawayKite collectibles (V2 Section 2)
	if _hint_cooldown <= 0.0:
		var kite := find_nearest_collectible()
		if kite != null:
			_hint_cooldown = 8.0
			collectible_spotted.emit(kite.global_position)

	match state:
		State.IDLE, State.ALERT_BARK:
			velocity.x = lerpf(velocity.x, 0.0, 10.0 * delta)
			velocity.z = lerpf(velocity.z, 0.0, 10.0 * delta)
			_stuck_timer = 0.0
		State.FOLLOW:
			_steer_toward(target_spot, walk_speed, delta)
		State.CATCH_UP:
			_steer_toward(target_spot, run_speed, delta)

	# Stuck recovery
	if state in [State.FOLLOW, State.CATCH_UP]:
		if global_position.distance_to(_last_pos) < 0.03:
			_stuck_timer += delta
			if _stuck_timer > 2.0:
				global_position = _player.global_position + Vector3(1.8, 0.6, 1.8)
				_stuck_timer = 0.0
		else:
			_stuck_timer = 0.0
	_last_pos = global_position
	move_and_slide()


func _steer_toward(goal: Vector3, speed: float, delta: float) -> void:
	var dir := goal - global_position
	dir.y = 0.0
	if dir.length_squared() > 0.04:
		dir = dir.normalized()
		velocity.x = lerpf(velocity.x, dir.x * speed, 8.0 * delta)
		velocity.z = lerpf(velocity.z, dir.z * speed, 8.0 * delta)
		look_at(global_position + dir, Vector3.UP)


func _find_player() -> void:
	for node in get_tree().get_nodes_in_group(&"player"):
		if node is Node3D:
			_player = node as Node3D
			return


func _find_nearby_enemy() -> Node3D:
	for node in get_tree().get_nodes_in_group(&"enemies"):
		if node is Node3D:
			if node.has_method(&"is_defeated") and node.call(&"is_defeated"):
				continue
			if global_position.distance_to((node as Node3D).global_position) <= danger_detect_radius:
				return node as Node3D
	return null


func find_nearest_collectible() -> Node3D:
	if not is_inside_tree():
		return null
	var nearest: Node3D = null
	var best_dist := collectible_detect_radius
	for node in get_tree().get_nodes_in_group(&"patang_collectible"):
		if not (node is Node3D):
			continue
		if "is_collected" in node and bool(node.get("is_collected")):
			continue
		var d := global_position.distance_to((node as Node3D).global_position)
		if d <= best_dist:
			best_dist = d
			nearest = node as Node3D
	return nearest
