class_name CitizenNPC
extends CharacterBody3D
## Pooled pedestrian NPC with waypoint movement, idle look-around, and danger reaction.

enum State { IDLE, WALK, FLEE }

@export var walk_speed: float = 2.4
@export var flee_speed: float = 5.5
@export var gravity: float = 24.0

var state: State = State.WALK
var waypoints: Array[Vector3] = []
var _wp_idx: int = 0
var _idle_timer: float = 0.0
var _danger_source: Vector3 = Vector3.ZERO


func _ready() -> void:
	add_to_group(&"citizens")


func set_waypoints(points: Array[Vector3]) -> void:
	waypoints = points
	_wp_idx = 0


func react_to_danger(source_pos: Vector3) -> void:
	state = State.FLEE
	_danger_source = source_pos
	_idle_timer = 3.0


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta

	match state:
		State.IDLE:
			velocity.x = lerpf(velocity.x, 0.0, 8.0 * delta)
			velocity.z = lerpf(velocity.z, 0.0, 8.0 * delta)
			_idle_timer -= delta
			if _idle_timer <= 0.0 and not waypoints.is_empty():
				state = State.WALK
		State.WALK:
			if waypoints.is_empty():
				state = State.IDLE
				_idle_timer = 2.0
			else:
				var goal := waypoints[_wp_idx]
				var dir := goal - global_position
				dir.y = 0.0
				if dir.length() < 1.0:
					_wp_idx = (_wp_idx + 1) % waypoints.size()
					state = State.IDLE
					_idle_timer = 1.2
				else:
					dir = dir.normalized()
					velocity.x = dir.x * walk_speed
					velocity.z = dir.z * walk_speed
					var target_yaw := atan2(-dir.x, -dir.z)
					rotation.y = lerp_angle(rotation.y, target_yaw, clampf(8.0 * delta, 0.0, 1.0))
		State.FLEE:
			_idle_timer -= delta
			var away := global_position - _danger_source
			away.y = 0.0
			if away.length_squared() > 0.01:
				away = away.normalized()
				velocity.x = away.x * flee_speed
				velocity.z = away.z * flee_speed
				var flee_yaw := atan2(-away.x, -away.z)
				rotation.y = lerp_angle(rotation.y, flee_yaw, clampf(12.0 * delta, 0.0, 1.0))
			if _idle_timer <= 0.0:
				state = State.WALK

	move_and_slide()
