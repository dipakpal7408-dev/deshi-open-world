class_name FictionalPatrolUnit
extends CharacterBody3D
## Fictional patrol unit (no real police insignia or government emblems).
## Investigates/pursues when WantedSystem level >= 1 and stands down when cleared.

@export var patrol_speed: float = 4.5
@export var pursuit_speed: float = 8.2
@export var gravity: float = 24.0

var _target: Node3D = null
var _wanted_level: int = 0


func set_wanted_context(target: Node3D, level: int) -> void:
	_target = target
	_wanted_level = level


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta

	if _wanted_level <= 0 or _target == null or not is_instance_valid(_target):
		velocity.x = lerpf(velocity.x, 0.0, 8.0 * delta)
		velocity.z = lerpf(velocity.z, 0.0, 8.0 * delta)
		move_and_slide()
		return

	var dist := global_position.distance_to(_target.global_position)
	if dist > 4.0:
		var dir := (_target.global_position - global_position)
		dir.y = 0.0
		if dir.length_squared() > 0.01:
			dir = dir.normalized()
			var spd := patrol_speed if _wanted_level == 1 else pursuit_speed
			velocity.x = lerpf(velocity.x, dir.x * spd, 8.0 * delta)
			velocity.z = lerpf(velocity.z, dir.z * spd, 8.0 * delta)
			look_at(global_position + dir, Vector3.UP)
	else:
		velocity.x = lerpf(velocity.x, 0.0, 8.0 * delta)
		velocity.z = lerpf(velocity.z, 0.0, 8.0 * delta)

	move_and_slide()
