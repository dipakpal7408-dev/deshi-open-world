class_name EnemyAI
extends CharacterBody3D
## Modular Enemy AI supporting two fictional types (Brawler & Blaster Enforcer).
## Implements full state machine: IDLE, PATROL, DETECT, CHASE, ATTACK, TAKE_DAMAGE, RECOVER, RETREAT, DEFEATED.

enum EnemyType { BRAWLER, ENFORCER }
enum State { IDLE, PATROL, DETECT, CHASE, ATTACK, TAKE_DAMAGE, RECOVER, RETREAT, DEFEATED }

signal defeated(enemy: EnemyAI)

@export var enemy_type: EnemyType = EnemyType.BRAWLER
@export var is_boss: bool = false
@export var max_health: float = 65.0
@export var move_speed: float = 4.2
@export var detect_range: float = 16.0
@export var attack_range: float = 2.1
@export var attack_damage: float = 10.0
@export var attack_cooldown: float = 1.4
@export var gravity: float = 24.0
@export var projectile_scene: PackedScene

@onready var _nav_agent: NavigationAgent3D = get_node_or_null("NavigationAgent3D") as NavigationAgent3D
@onready var _body_mesh: MeshInstance3D = get_node_or_null("BodyMesh") as MeshInstance3D

var state: State = State.IDLE
var current_health: float = 65.0
var _target_player: VeerjaalController = null
var _state_timer: float = 0.0
var _attack_cd_timer: float = 0.0
var _home_pos: Vector3 = Vector3.ZERO
var _patrol_offset: Vector3 = Vector3(4.0, 0.0, 0.0)


func _ready() -> void:
	add_to_group(&"enemies")
	current_health = max_health
	_home_pos = global_position
	if enemy_type == EnemyType.ENFORCER:
		attack_range = 13.0
		attack_cooldown = 1.8


func is_defeated() -> bool:
	return state == State.DEFEATED


func take_combat_damage(amount: float, attacker_pos: Vector3) -> void:
	if state == State.DEFEATED:
		return
	current_health = maxf(0.0, current_health - amount)
	var knock_dir := (global_position - attacker_pos)
	knock_dir.y = 0.0
	if knock_dir.length_squared() > 0.01:
		velocity = knock_dir.normalized() * 5.0 + Vector3(0.0, 2.5, 0.0)

	if current_health <= 0.0:
		state = State.DEFEATED
		_state_timer = 1.5
		if _body_mesh != null:
			_body_mesh.rotation.x = deg_to_rad(85.0)
		defeated.emit(self)
	elif current_health <= max_health * 0.2 and enemy_type == EnemyType.ENFORCER:
		state = State.RETREAT
		_state_timer = 1.2
	else:
		state = State.TAKE_DAMAGE
		_state_timer = 0.28


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta

	if _attack_cd_timer > 0.0:
		_attack_cd_timer = maxf(0.0, _attack_cd_timer - delta)

	if state == State.DEFEATED:
		velocity.x = lerpf(velocity.x, 0.0, 8.0 * delta)
		velocity.z = lerpf(velocity.z, 0.0, 8.0 * delta)
		move_and_slide()
		return

	_find_player()

	match state:
		State.IDLE:
			velocity.x = lerpf(velocity.x, 0.0, 8.0 * delta)
			velocity.z = lerpf(velocity.z, 0.0, 8.0 * delta)
			_state_timer += delta
			if _can_see_player():
				state = State.DETECT
				_state_timer = 0.3
			elif _state_timer > 2.0:
				state = State.PATROL
				_state_timer = 0.0
		State.PATROL:
			var patrol_goal := _home_pos + _patrol_offset
			_move_toward_point(patrol_goal, move_speed * 0.55, delta)
			if global_position.distance_to(patrol_goal) < 1.2:
				_patrol_offset = -_patrol_offset
				state = State.IDLE
				_state_timer = 0.0
			elif _can_see_player():
				state = State.DETECT
				_state_timer = 0.25
		State.DETECT:
			_state_timer -= delta
			if _state_timer <= 0.0:
				state = State.CHASE
		State.CHASE:
			if not _is_player_valid():
				state = State.IDLE
			else:
				var dist := global_position.distance_to(_target_player.global_position)
				if dist <= attack_range and _has_line_of_sight(_target_player.global_position + Vector3(0, 1, 0)):
					state = State.ATTACK
				else:
					_move_toward_point(_target_player.global_position, move_speed, delta)
		State.ATTACK:
			velocity.x = lerpf(velocity.x, 0.0, 10.0 * delta)
			velocity.z = lerpf(velocity.z, 0.0, 10.0 * delta)
			if not _is_player_valid() or global_position.distance_to(_target_player.global_position) > attack_range * 1.25:
				state = State.CHASE
			elif _attack_cd_timer <= 0.0:
				_perform_attack()
				_attack_cd_timer = attack_cooldown
				state = State.RECOVER
				_state_timer = 0.35
		State.TAKE_DAMAGE, State.RECOVER:
			_state_timer -= delta
			velocity.x = lerpf(velocity.x, 0.0, 8.0 * delta)
			velocity.z = lerpf(velocity.z, 0.0, 8.0 * delta)
			if _state_timer <= 0.0:
				state = State.CHASE if _is_player_valid() else State.IDLE
		State.RETREAT:
			_state_timer -= delta
			if _is_player_valid():
				var away := (global_position - _target_player.global_position)
				away.y = 0.0
				_move_toward_point(global_position + away.normalized() * 6.0, move_speed * 0.9, delta)
			if _state_timer <= 0.0:
				state = State.CHASE

	move_and_slide()


func _perform_attack() -> void:
	if not _is_player_valid():
		return
	var aim_pos := _target_player.global_position + Vector3(0.0, 1.0, 0.0)
	if not _has_line_of_sight(aim_pos):
		return
	if enemy_type == EnemyType.BRAWLER:
		if _target_player.combat != null and _target_player.combat.is_invulnerable:
			return
		if _target_player.health != null:
			var dmg_mult := 1.0
			var sm := get_node_or_null("/root/SettingsManager")
			if sm != null and sm.has_method(&"get_difficulty_damage_multiplier"):
				dmg_mult = float(sm.call(&"get_difficulty_damage_multiplier"))
			_target_player.health.take_damage(attack_damage * dmg_mult)
	else:
		if projectile_scene != null and get_parent() != null:
			var bolt := projectile_scene.instantiate() as FictionalBlasterBolt
			if bolt != null:
				get_parent().add_child(bolt)
				var muzzle := global_position + Vector3(0.0, 1.15, 0.0)
				bolt.launch(muzzle, (aim_pos - muzzle).normalized(), self)


func _move_toward_point(goal: Vector3, speed: float, delta: float) -> void:
	var next_pos := goal
	if _nav_agent != null and is_inside_tree():
		_nav_agent.target_position = goal
		if not _nav_agent.is_navigation_finished():
			next_pos = _nav_agent.get_next_path_position()
	var dir := next_pos - global_position
	dir.y = 0.0
	if dir.length_squared() > 0.01:
		dir = dir.normalized()
		velocity.x = lerpf(velocity.x, dir.x * speed, 8.0 * delta)
		velocity.z = lerpf(velocity.z, dir.z * speed, 8.0 * delta)
		look_at(global_position + dir, Vector3.UP)


func _find_player() -> void:
	if _target_player != null and is_instance_valid(_target_player):
		return
	for node in get_tree().get_nodes_in_group(&"player"):
		if node is VeerjaalController:
			_target_player = node as VeerjaalController
			return


func _is_player_valid() -> bool:
	return _target_player != null and is_instance_valid(_target_player) and global_position.distance_to(_target_player.global_position) <= detect_range * 1.5


func _can_see_player() -> bool:
	if _target_player == null or not is_instance_valid(_target_player):
		return false
	if global_position.distance_to(_target_player.global_position) > detect_range:
		return false
	return _has_line_of_sight(_target_player.global_position + Vector3(0.0, 1.0, 0.0))


func _has_line_of_sight(target_pos: Vector3) -> bool:
	if not is_inside_tree():
		return false
	var space := get_world_3d().direct_space_state
	if space == null:
		return false
	var origin := global_position + Vector3(0.0, 1.1, 0.0)
	var query := PhysicsRayQueryParameters3D.create(origin, target_pos)
	query.exclude = [get_rid()]
	var hit := space.intersect_ray(query)
	return hit.is_empty() or hit.get("collider") == _target_player
