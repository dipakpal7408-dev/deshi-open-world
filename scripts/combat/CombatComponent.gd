class_name CombatComponent
extends Node
## Handles VEERJAAL's 3-hit melee combo, dodge invulnerability frames, and wall-safe hit detection.

signal attack_performed(combo_step: int)
signal hit_landed(target: Node, damage: float)
signal dodge_started

@export var base_damage: float = 22.0
@export var attack_range: float = 2.6
@export var attack_cooldown: float = 0.32
@export var combo_reset_time: float = 1.1
@export var dodge_duration: float = 0.32
@export var dodge_speed: float = 13.5
@export var dodge_cooldown: float = 0.65

var combo_step: int = 0
var is_dodging: bool = false
var is_invulnerable: bool = false

var _attack_cd_timer: float = 0.0
var _combo_reset_timer: float = 0.0
var _dodge_timer: float = 0.0
var _dodge_cd_timer: float = 0.0
var _dodge_dir: Vector3 = Vector3.FORWARD
var _owner_body: CharacterBody3D = null


func setup(owner_body: CharacterBody3D) -> void:
	_owner_body = owner_body


func _process(delta: float) -> void:
	if _attack_cd_timer > 0.0:
		_attack_cd_timer = maxf(0.0, _attack_cd_timer - delta)
	if _combo_reset_timer > 0.0:
		_combo_reset_timer = maxf(0.0, _combo_reset_timer - delta)
		if _combo_reset_timer == 0.0:
			combo_step = 0
	if _dodge_cd_timer > 0.0:
		_dodge_cd_timer = maxf(0.0, _dodge_cd_timer - delta)
	if is_dodging:
		_dodge_timer -= delta
		if _dodge_timer <= 0.0:
			is_dodging = false
			is_invulnerable = false


func try_attack(facing_dir: Vector3) -> bool:
	if _owner_body == null or _attack_cd_timer > 0.0 or is_dodging:
		return false
	combo_step = (combo_step % 3) + 1
	_attack_cd_timer = attack_cooldown
	_combo_reset_timer = combo_reset_time
	attack_performed.emit(combo_step)

	var dmg := base_damage * (1.35 if combo_step == 3 else 1.0)
	_check_melee_hits(facing_dir.normalized(), dmg)
	return true


func try_dodge(move_dir: Vector3, fallback_facing: Vector3) -> bool:
	if is_dodging or _dodge_cd_timer > 0.0:
		return false
	is_dodging = true
	is_invulnerable = true
	_dodge_timer = dodge_duration
	_dodge_cd_timer = dodge_cooldown
	_dodge_dir = move_dir.normalized() if move_dir.length_squared() > 0.01 else fallback_facing.normalized()
	dodge_started.emit()
	return true


func get_dodge_velocity() -> Vector3:
	return _dodge_dir * dodge_speed


func _check_melee_hits(facing: Vector3, damage: float) -> void:
	if _owner_body == null or not _owner_body.is_inside_tree():
		return
	var origin := _owner_body.global_position + Vector3(0.0, 1.0, 0.0)
	var space := _owner_body.get_world_3d().direct_space_state
	for node in _owner_body.get_tree().get_nodes_in_group(&"enemies"):
		if not (node is Node3D):
			continue
		var target := node as Node3D
		if target.has_method(&"is_defeated") and target.call(&"is_defeated"):
			continue
		var target_pos := target.global_position + Vector3(0.0, 1.0, 0.0)
		var to_target := target_pos - origin
		var dist := to_target.length()
		if dist > attack_range:
			continue
		if dist > 0.2 and to_target.normalized().dot(facing) < 0.1:
			continue
		if space != null:
			var ray := PhysicsRayQueryParameters3D.create(origin, target_pos)
			ray.exclude = [_owner_body.get_rid()]
			var hit := space.intersect_ray(ray)
			if not hit.is_empty() and hit.get("collider") != target:
				continue
		if target.has_method(&"take_combat_damage"):
			target.call(&"take_combat_damage", damage, _owner_body.global_position)
			var am := _owner_body.get_node_or_null("/root/AudioManager")
			if am != null:
				am.play_sfx(&"melee_hit")
			hit_landed.emit(target, damage)
