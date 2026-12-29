class_name VehicleController
extends CharacterBody3D
## Stable arcade CharacterBody3D vehicle controller (Motorcycle, Compact Car, SUV).
## Reliable on uneven roads, ghats, and flyovers; supports enter/exit, accelerate, brake, reverse, and steering.

signal driver_entered(vehicle: VehicleController)
signal driver_exited(vehicle: VehicleController)
signal speed_changed(speed_kmh: float)

enum VehicleType { MOTORCYCLE, COMPACT_CAR, SUV }

@export var vehicle_type: VehicleType = VehicleType.MOTORCYCLE
@export var max_forward_speed: float = 22.0
@export var max_reverse_speed: float = 7.0
@export var acceleration: float = 16.0
@export var brake_deceleration: float = 24.0
@export var coast_deceleration: float = 7.0
@export var turn_speed: float = 2.4
@export var enter_radius: float = 3.2
@export var gravity: float = 24.0

var is_occupied: bool = false
var _driver: VeerjaalController = null
var _camera: ThirdPersonCamera = null
var _forward_speed: float = 0.0
var _exit_cooldown: float = 0.0


func _ready() -> void:
	add_to_group(&"vehicles")


func can_enter(player: Node3D) -> bool:
	return not is_occupied and _exit_cooldown <= 0.0 and player != null and global_position.distance_to(player.global_position) <= enter_radius


func enter_vehicle(player: VeerjaalController, cam: ThirdPersonCamera) -> bool:
	if is_occupied or player == null:
		return false
	_driver = player
	_camera = cam
	is_occupied = true
	_driver.visible = false
	_driver.set_physics_process(false)
	_driver.process_mode = Node.PROCESS_MODE_DISABLED
	if _camera != null:
		_camera.set_follow_target(self)
	driver_entered.emit(self)
	return true


func exit_vehicle() -> void:
	if not is_occupied or _driver == null:
		return
	var exit_pos := global_position + global_transform.basis.x * 1.8 + Vector3(0.0, 0.5, 0.0)
	_driver.global_position = exit_pos
	_driver.visible = true
	_driver.process_mode = Node.PROCESS_MODE_INHERIT
	_driver.set_physics_process(true)
	if _camera != null:
		_camera.set_follow_target(_driver)
	_driver = null
	is_occupied = false
	_exit_cooldown = 0.35
	speed_changed.emit(0.0)
	driver_exited.emit(self)


func apply_drive_input(throttle: float, steer: float, braking: bool, delta: float) -> void:
	if braking:
		_forward_speed = move_toward(_forward_speed, 0.0, brake_deceleration * delta)
	elif absf(throttle) > 0.05:
		var target := throttle * (max_forward_speed if throttle > 0.0 else max_reverse_speed)
		_forward_speed = move_toward(_forward_speed, target, acceleration * delta)
	else:
		_forward_speed = move_toward(_forward_speed, 0.0, coast_deceleration * delta)

	if absf(_forward_speed) > 0.4 and absf(steer) > 0.05:
		var dir_sign := 1.0 if _forward_speed >= 0.0 else -1.0
		rotation.y -= steer * turn_speed * dir_sign * delta

	var forward_dir := -global_transform.basis.z
	velocity.x = forward_dir.x * _forward_speed
	velocity.z = forward_dir.z * _forward_speed


func _physics_process(delta: float) -> void:
	if _exit_cooldown > 0.0:
		_exit_cooldown = maxf(0.0, _exit_cooldown - delta)

	if not is_on_floor():
		velocity.y -= gravity * delta

	if is_occupied:
		if Input.is_action_just_pressed(&"interact"):
			exit_vehicle()
			return
		var throttle := Input.get_axis(&"move_backward", &"move_forward")
		var steer := Input.get_axis(&"move_left", &"move_right")
		var braking := Input.is_action_pressed(&"jump")
		apply_drive_input(throttle, steer, braking, delta)
		if _driver != null:
			_driver.global_position = global_position
		speed_changed.emit(absf(_forward_speed) * 3.6)
	else:
		_forward_speed = move_toward(_forward_speed, 0.0, coast_deceleration * delta)
		velocity.x = move_toward(velocity.x, 0.0, coast_deceleration * delta)
		velocity.z = move_toward(velocity.z, 0.0, coast_deceleration * delta)

	move_and_slide()
