class_name VehicleController
extends CharacterBody3D
## Upgraded arcade CharacterBody3D vehicle controller (Motorcycle, Compact Car, SUV).
## Smooth suspension pitch/roll, wheel rolling & steering animation, working headlights & taillights,
## exhaust smoke GPUParticles3D, procedural engine RPM hum, dual-tone horn, and collision SFX.

signal driver_entered(vehicle: VehicleController)
signal driver_exited(vehicle: VehicleController)
signal speed_changed(speed_kmh: float)
signal horn_honked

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
var _touch_brake: bool = false
var _driver: VeerjaalController = null
var _camera: ThirdPersonCamera = null
var _forward_speed: float = 0.0
var _exit_cooldown: float = 0.0
var _bump_cooldown: float = 0.0
var _body_node: Node3D = null
var _wheels: Array[Node3D] = []
var _front_wheels: Array[Node3D] = []
var _headlights: Array[SpotLight3D] = []
var _taillight_mats: Array[StandardMaterial3D] = []
var _exhaust: GPUParticles3D = null
var _tire_spray: GPUParticles3D = null
var _spray_mat: StandardMaterial3D = null
var _wet_mode: bool = false


func _ready() -> void:
	add_to_group(&"vehicles")
	_cache_visual_nodes()
	_attach_lights_and_exhaust()


func _cache_visual_nodes() -> void:
	for child in get_children():
		if child is MeshInstance3D:
			var n := child.name.to_lower()
			if n.contains("wheel"):
				_wheels.append(child as Node3D)
				if n.contains("front") or n.contains("fl") or n.contains("fr"):
					_front_wheels.append(child as Node3D)
			elif n.contains("chassis") or n.contains("body"):
				_body_node = child as Node3D


func _attach_lights_and_exhaust() -> void:
	var half_w := 0.0 if vehicle_type == VehicleType.MOTORCYCLE else (0.62 if vehicle_type == VehicleType.COMPACT_CAR else 0.72)
	var front_z := -0.9 if vehicle_type == VehicleType.MOTORCYCLE else (-1.78 if vehicle_type == VehicleType.COMPACT_CAR else -2.18)
	var rear_z := 0.9 if vehicle_type == VehicleType.MOTORCYCLE else (1.78 if vehicle_type == VehicleType.COMPACT_CAR else 2.18)
	var light_y := 0.78 if vehicle_type == VehicleType.MOTORCYCLE else 0.68

	var head_mat := StandardMaterial3D.new()
	head_mat.albedo_color = Color(1.0, 0.96, 0.85, 1.0)
	head_mat.emission_enabled = true
	head_mat.emission = Color(1.0, 0.94, 0.75, 1.0)
	head_mat.emission_energy_multiplier = 2.4

	var x_offsets: Array[float] = []
	if vehicle_type == VehicleType.MOTORCYCLE:
		x_offsets.append(0.0)
	else:
		x_offsets.append(-half_w)
		x_offsets.append(half_w)
	for xo in x_offsets:
		# Headlamp lens
		var lens := MeshInstance3D.new()
		var lm := SphereMesh.new()
		lm.radius = 0.11
		lm.height = 0.16
		lm.radial_segments = 12
		lm.rings = 6
		lens.mesh = lm
		lens.position = Vector3(xo, light_y, front_z)
		lens.material_override = head_mat
		add_child(lens)

		# Real SpotLight3D headlight beam
		var spot := SpotLight3D.new()
		spot.position = Vector3(xo, light_y, front_z - 0.1)
		spot.spot_range = 24.0
		spot.spot_angle = 36.0
		spot.light_energy = 0.0
		spot.light_color = Color(1.0, 0.95, 0.82, 1.0)
		add_child(spot)
		_headlights.append(spot)

		# Brake taillight lens
		var tmat := StandardMaterial3D.new()
		tmat.albedo_color = Color(0.95, 0.16, 0.14, 1.0)
		tmat.emission_enabled = true
		tmat.emission = Color(1.0, 0.12, 0.10, 1.0)
		tmat.emission_energy_multiplier = 0.6
		var tlens := MeshInstance3D.new()
		var tm := BoxMesh.new()
		tm.size = Vector3(0.24, 0.10, 0.08)
		tlens.mesh = tm
		tlens.position = Vector3(xo, light_y + 0.05, rear_z)
		tlens.material_override = tmat
		add_child(tlens)
		_taillight_mats.append(tmat)

	# Exhaust smoke puffs
	_exhaust = GPUParticles3D.new()
	_exhaust.name = "ExhaustParticles"
	_exhaust.position = Vector3(half_w * 0.65, 0.30, rear_z + 0.1)
	_exhaust.amount = 14
	_exhaust.lifetime = 0.65
	_exhaust.emitting = false
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 0.4, 1)
	pm.spread = 22.0
	pm.initial_velocity_min = 0.8
	pm.initial_velocity_max = 1.8
	pm.gravity = Vector3(0, 0.9, 0)
	_exhaust.process_material = pm
	var puff := SphereMesh.new()
	puff.radius = 0.10
	puff.height = 0.20
	puff.radial_segments = 8
	puff.rings = 4
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.68, 0.70, 0.74, 0.42)
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puff.material = pmat
	_exhaust.draw_pass_1 = puff
	var sm := get_node_or_null("/root/SettingsManager")
	if sm != null:
		_exhaust.amount_ratio = clampf(float(sm.get_value("particle_quality", 0.85)), 0.2, 1.0)
	add_child(_exhaust)

	# Mobile-friendly tire dust / wet-road splash emitter
	_tire_spray = GPUParticles3D.new()
	_tire_spray.name = "TireSprayParticles"
	_tire_spray.position = Vector3(0.0, 0.16, rear_z - 0.15)
	_tire_spray.amount = 10
	_tire_spray.lifetime = 0.48
	_tire_spray.emitting = false
	var spm := ParticleProcessMaterial.new()
	spm.direction = Vector3(0.0, 0.35, 1.0)
	spm.spread = 32.0
	spm.initial_velocity_min = 1.4
	spm.initial_velocity_max = 3.2
	spm.gravity = Vector3(0.0, -4.5, 0.0)
	_tire_spray.process_material = spm
	var sdot := SphereMesh.new()
	sdot.radius = 0.11
	sdot.height = 0.18
	sdot.radial_segments = 6
	sdot.rings = 3
	_spray_mat = StandardMaterial3D.new()
	_spray_mat.albedo_color = Color(0.80, 0.72, 0.56, 0.46)
	_spray_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_spray_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sdot.material = _spray_mat
	_tire_spray.draw_pass_1 = sdot
	if sm != null:
		_tire_spray.amount_ratio = clampf(float(sm.get_value("particle_quality", 0.85)), 0.2, 1.0)
	add_child(_tire_spray)


func set_wet_road_spray(wet: bool) -> void:
	_wet_mode = wet
	if _spray_mat != null:
		_spray_mat.albedo_color = Color(0.72, 0.88, 1.0, 0.52) if wet else Color(0.80, 0.72, 0.56, 0.44)


func can_enter(player: Node3D) -> bool:
	return not is_occupied and _exit_cooldown <= 0.0 and player != null and global_position.distance_to(player.global_position) <= enter_radius


func honk_horn() -> void:
	horn_honked.emit()
	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		am.play_sfx(&"horn")


func set_touch_brake(active: bool) -> void:
	_touch_brake = active


func get_gear_label() -> String:
	var kmh := absf(_forward_speed) * 3.6
	if _forward_speed < -0.6:
		return "R"
	if kmh < 1.5:
		return "N"
	if kmh < 22.0:
		return "1"
	if kmh < 42.0:
		return "2"
	if kmh < 64.0:
		return "3"
	return "4"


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
		_camera.set_vehicle_mode(true)
		_camera.set_follow_target(self)
	for spot in _headlights:
		spot.light_energy = 2.6
	if _exhaust != null:
		_exhaust.emitting = true
	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		am.start_engine_sound()
	driver_entered.emit(self)
	return true


func exit_vehicle() -> void:
	if not is_occupied or _driver == null:
		return
	var exit_pos := global_position + global_transform.basis.x * 1.9 + Vector3(0.0, 0.5, 0.0)
	_driver.global_position = exit_pos
	_driver.visible = true
	_driver.process_mode = Node.PROCESS_MODE_INHERIT
	_driver.set_physics_process(true)
	if _camera != null:
		_camera.set_vehicle_mode(false)
		_camera.set_follow_target(_driver)
	for spot in _headlights:
		spot.light_energy = 0.0
	if _exhaust != null:
		_exhaust.emitting = false
	if _tire_spray != null:
		_tire_spray.emitting = false
	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		am.stop_engine_sound()
	_driver = null
	is_occupied = false
	_touch_brake = false
	_exit_cooldown = 0.35
	speed_changed.emit(0.0)
	driver_exited.emit(self)


func apply_drive_input(throttle: float, steer: float, braking: bool, delta: float) -> void:
	var prev_speed := _forward_speed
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

	# Wheel spin & smooth body suspension pitch/roll
	for w in _wheels:
		w.rotate_x(-_forward_speed * delta * 2.8)
	for fw in _front_wheels:
		fw.rotation.y = lerpf(fw.rotation.y, -steer * 0.42, clampf(10.0 * delta, 0.0, 1.0))
	if _body_node != null:
		var accel_delta := (_forward_speed - prev_speed) / maxf(delta, 0.001)
		var target_pitch := clampf(-accel_delta * 0.004, -0.07, 0.07)
		var target_roll := clampf(steer * clampf(absf(_forward_speed) / 14.0, 0.0, 1.0) * (0.22 if vehicle_type == VehicleType.MOTORCYCLE else 0.06), -0.24, 0.24)
		_body_node.rotation.x = lerpf(_body_node.rotation.x, target_pitch, clampf(8.0 * delta, 0.0, 1.0))
		_body_node.rotation.z = lerpf(_body_node.rotation.z, target_roll, clampf(8.0 * delta, 0.0, 1.0))

	# Taillight glow while braking
	for tm in _taillight_mats:
		tm.emission_energy_multiplier = 3.2 if (braking or throttle < -0.1) else 0.65

	# Tire dust / wet-road splash emission when moving fast
	if _tire_spray != null:
		_tire_spray.emitting = is_occupied and is_on_floor() and absf(_forward_speed) > 4.5

	# Engine RPM pitch modulation
	var am := get_node_or_null("/root/AudioManager")
	if am != null and is_occupied:
		am.update_engine_rpm(absf(_forward_speed) / maxf(max_forward_speed, 1.0))


func _physics_process(delta: float) -> void:
	if _exit_cooldown > 0.0:
		_exit_cooldown = maxf(0.0, _exit_cooldown - delta)
	if _bump_cooldown > 0.0:
		_bump_cooldown = maxf(0.0, _bump_cooldown - delta)

	if not is_on_floor():
		velocity.y -= gravity * delta

	if is_occupied:
		if Input.is_action_just_pressed(&"interact"):
			exit_vehicle()
			return
		if Input.is_action_just_pressed(&"horn"):
			honk_horn()
		var throttle := Input.get_axis(&"move_backward", &"move_forward")
		var steer := Input.get_axis(&"move_left", &"move_right")
		if absf(throttle) < 0.05 and absf(steer) < 0.05 and _driver != null and _driver.has_method(&"get_touch_move_vector"):
			var tv: Vector2 = _driver.get_touch_move_vector()
			throttle = -tv.y
			steer = tv.x
		var braking := Input.is_action_pressed(&"jump") or _touch_brake
		apply_drive_input(throttle, steer, braking, delta)
		if _driver != null:
			_driver.global_position = global_position
		speed_changed.emit(absf(_forward_speed) * 3.6)
	else:
		_forward_speed = move_toward(_forward_speed, 0.0, coast_deceleration * delta)
		velocity.x = move_toward(velocity.x, 0.0, coast_deceleration * delta)
		velocity.z = move_toward(velocity.z, 0.0, coast_deceleration * delta)

	var pre_speed := Vector2(velocity.x, velocity.z).length()
	move_and_slide()
	if is_occupied and get_slide_collision_count() > 0 and pre_speed > 5.0 and _bump_cooldown <= 0.0:
		var col := get_slide_collision(0)
		if absf(col.get_normal().y) < 0.55:
			_bump_cooldown = 0.55
			_forward_speed *= 0.45
			var am := get_node_or_null("/root/AudioManager")
			if am != null:
				am.play_sfx(&"vehicle_bump")
			if _camera != null:
				_camera.apply_shake(0.14)
