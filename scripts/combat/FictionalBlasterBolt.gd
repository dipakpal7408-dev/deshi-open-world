class_name FictionalBlasterBolt
extends Area3D
## Fictional energy bolt projectile for ranged Enforcer enemies.
## Pure game abstraction; respects obstacles and player invulnerability frames.

@export var speed: float = 20.0
@export var damage: float = 12.0
@export var max_lifetime: float = 2.5

var direction: Vector3 = Vector3.FORWARD
var shooter: Node = null
var _age: float = 0.0


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func launch(start_pos: Vector3, dir: Vector3, owner_node: Node) -> void:
	global_position = start_pos
	direction = dir.normalized()
	shooter = owner_node
	if direction.length_squared() > 0.01:
		look_at(start_pos + direction, Vector3.UP)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= max_lifetime:
		queue_free()
		return
	global_position += direction * speed * delta


func _on_body_entered(body: Node) -> void:
	if body == shooter:
		return
	if body is VeerjaalController:
		var player := body as VeerjaalController
		if player.combat != null and player.combat.is_invulnerable:
			return
		if player.health != null:
			player.health.take_damage(damage)
	queue_free()
