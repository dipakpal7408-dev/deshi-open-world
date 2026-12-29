class_name AtmosphereController
extends Node3D
## Dynamic Day/Night HDRI Sky, Weather, Volumetric Light Shafts & Ambient Particle System.
## Supports Golden Hour, Clear Day, Evening Diya Festival, and Starry Monsoon Night.

signal mood_changed(mood_id: StringName, label: String)

enum Mood { GOLDEN_HOUR = 0, CLEAR_DAY = 1, DUSK_DIYA = 2, MONSOON_NIGHT = 3, SUNRISE = 4 }

const MOOD_PRESETS: Array[Dictionary] = [
	{
		"id": &"golden_hour",
		"label": "Golden Hour (Kite Chase)",
		"sun_pitch_deg": -24.0,
		"sun_color": Color(1.0, 0.85, 0.62, 1.0),
		"sun_energy": 1.38,
		"sky_top": Color(0.16, 0.34, 0.62, 1.0),
		"sky_horizon": Color(0.98, 0.64, 0.30, 1.0),
		"ambient": Color(0.98, 0.82, 0.62, 1.0),
		"ambient_energy": 0.48,
		"fog_color": Color(0.95, 0.68, 0.42, 1.0),
		"fog_density": 0.0038,
		"rain": false,
		"embers": true,
		"diya_boost": 0.6,
		"night_factor": 0.05,
		"cloud_density": 0.38,
		"wetness": 0.14,
		"beam_color": Color(1.0, 0.80, 0.44, 1.0),
		"beam_intensity": 0.11,
		"emission_strength": 0.35,
	},
	{
		"id": &"clear_day",
		"label": "Clear Day",
		"sun_pitch_deg": -56.0,
		"sun_color": Color(1.0, 0.98, 0.92, 1.0),
		"sun_energy": 1.55,
		"sky_top": Color(0.14, 0.38, 0.78, 1.0),
		"sky_horizon": Color(0.68, 0.82, 0.96, 1.0),
		"ambient": Color(0.84, 0.90, 0.98, 1.0),
		"ambient_energy": 0.58,
		"fog_color": Color(0.72, 0.84, 0.95, 1.0),
		"fog_density": 0.0020,
		"rain": false,
		"embers": false,
		"diya_boost": 0.15,
		"night_factor": 0.0,
		"cloud_density": 0.30,
		"wetness": 0.05,
		"beam_color": Color(1.0, 0.96, 0.82, 1.0),
		"beam_intensity": 0.05,
		"emission_strength": 0.18,
	},
	{
		"id": &"dusk_diya",
		"label": "Evening Diya Festival",
		"sun_pitch_deg": -8.0,
		"sun_color": Color(1.0, 0.56, 0.25, 1.0),
		"sun_energy": 0.72,
		"sky_top": Color(0.06, 0.08, 0.24, 1.0),
		"sky_horizon": Color(0.82, 0.38, 0.22, 1.0),
		"ambient": Color(0.58, 0.42, 0.38, 1.0),
		"ambient_energy": 0.44,
		"fog_color": Color(0.42, 0.26, 0.24, 1.0),
		"fog_density": 0.0052,
		"rain": false,
		"embers": true,
		"diya_boost": 2.5,
		"night_factor": 0.65,
		"cloud_density": 0.35,
		"wetness": 0.28,
		"beam_color": Color(1.0, 0.68, 0.24, 1.0),
		"beam_intensity": 0.16,
		"emission_strength": 1.6,
	},
	{
		"id": &"monsoon_night",
		"label": "Monsoon Night",
		"sun_pitch_deg": -35.0,
		"sun_color": Color(0.58, 0.72, 0.96, 1.0),
		"sun_energy": 0.35,
		"sky_top": Color(0.02, 0.03, 0.09, 1.0),
		"sky_horizon": Color(0.08, 0.13, 0.24, 1.0),
		"ambient": Color(0.18, 0.24, 0.42, 1.0),
		"ambient_energy": 0.58,
		"fog_color": Color(0.08, 0.12, 0.22, 1.0),
		"fog_density": 0.011,
		"rain": true,
		"embers": false,
		"diya_boost": 2.0,
		"night_factor": 1.0,
		"cloud_density": 0.68,
		"wetness": 0.88,
		"beam_color": Color(0.62, 0.80, 1.0, 1.0),
		"beam_intensity": 0.14,
		"emission_strength": 2.2,
	},
	{
		"id": &"sunrise",
		"label": "Dawn Sunrise",
		"sun_pitch_deg": -12.0,
		"sun_color": Color(1.0, 0.72, 0.56, 1.0),
		"sun_energy": 1.12,
		"sky_top": Color(0.18, 0.28, 0.58, 1.0),
		"sky_horizon": Color(1.0, 0.62, 0.44, 1.0),
		"ambient": Color(0.88, 0.68, 0.62, 1.0),
		"ambient_energy": 0.50,
		"fog_color": Color(0.94, 0.66, 0.56, 1.0),
		"fog_density": 0.0046,
		"rain": false,
		"embers": true,
		"diya_boost": 0.9,
		"night_factor": 0.18,
		"cloud_density": 0.42,
		"wetness": 0.24,
		"beam_color": Color(1.0, 0.74, 0.52, 1.0),
		"beam_intensity": 0.13,
		"emission_strength": 0.55,
	},
]

@export var auto_cycle_enabled: bool = false
@export var cycle_seconds_per_mood: float = 90.0
@export var transition_speed: float = 1.8

var current_mood_index: int = Mood.GOLDEN_HOUR
var _target_sun: DirectionalLight3D = null
var _target_env: WorldEnvironment = null
var _follow_target: Node3D = null
var _rain_particles: GPUParticles3D = null
var _splash_particles: GPUParticles3D = null
var _ember_particles: GPUParticles3D = null
var _volumetric_root: Node3D = null
var _beam_material: ShaderMaterial = null
var _hdri_sky_mat: ShaderMaterial = null
var _lightning_timer: float = 3.0
var _base_sun_energy: float = 1.38
var _cycle_timer: float = 0.0
var _target_mood: Dictionary = {}
var _transition_active: bool = false
var _wind_strength: float = 0.35


func _ready() -> void:
	_build_rain_particles()
	_build_splash_particles()
	_build_ember_particles()
	_build_volumetric_shafts()


func _build_rain_particles() -> void:
	_rain_particles = GPUParticles3D.new()
	_rain_particles.name = "MonsoonRainParticles"
	_rain_particles.amount = 180
	_rain_particles.lifetime = 0.85
	_rain_particles.emitting = false

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(24.0, 1.0, 24.0)
	pm.direction = Vector3(0.08, -1.0, 0.04)
	pm.spread = 3.0
	pm.initial_velocity_min = 19.0
	pm.initial_velocity_max = 24.0
	pm.gravity = Vector3(0.0, -9.8, 0.0)
	_rain_particles.process_material = pm

	var drop := BoxMesh.new()
	drop.size = Vector3(0.03, 0.72, 0.03)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.75, 0.88, 1.0, 0.52)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop.material = mat
	_rain_particles.draw_pass_1 = drop
	add_child(_rain_particles)


func _build_splash_particles() -> void:
	_splash_particles = GPUParticles3D.new()
	_splash_particles.name = "RainSplashParticles"
	_splash_particles.amount = 28
	_splash_particles.lifetime = 0.35
	_splash_particles.emitting = false

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(14.0, 0.1, 14.0)
	pm.direction = Vector3(0.0, 1.0, 0.0)
	pm.spread = 52.0
	pm.initial_velocity_min = 1.0
	pm.initial_velocity_max = 2.4
	pm.gravity = Vector3(0.0, -9.8, 0.0)
	_splash_particles.process_material = pm

	var ring := BoxMesh.new()
	ring.size = Vector3(0.18, 0.04, 0.18)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.80, 0.92, 1.0, 0.45)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material = mat
	_splash_particles.draw_pass_1 = ring
	add_child(_splash_particles)


func _build_ember_particles() -> void:
	_ember_particles = GPUParticles3D.new()
	_ember_particles.name = "AmbientEmberParticles"
	_ember_particles.amount = 42
	_ember_particles.lifetime = 3.2
	_ember_particles.emitting = true

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(20.0, 5.0, 20.0)
	pm.direction = Vector3(0.15, 1.0, 0.1)
	pm.spread = 35.0
	pm.initial_velocity_min = 0.35
	pm.initial_velocity_max = 1.15
	pm.gravity = Vector3(0.0, 0.18, 0.0)
	_ember_particles.process_material = pm

	var mote := SphereMesh.new()
	mote.radius = 0.06
	mote.height = 0.12
	mote.radial_segments = 6
	mote.rings = 3
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.80, 0.32, 0.85)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.68, 0.18, 1.0)
	mat.emission_energy_multiplier = 2.4
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mote.material = mat
	_ember_particles.draw_pass_1 = mote
	add_child(_ember_particles)


func _build_volumetric_shafts() -> void:
	_volumetric_root = Node3D.new()
	_volumetric_root.name = "VolumetricLightShafts"
	var shader := load("res://shaders/volumetric_beam.gdshader") as Shader
	if shader != null:
		_beam_material = ShaderMaterial.new()
		_beam_material.shader = shader

	var cone := CylinderMesh.new()
	cone.top_radius = 1.1
	cone.bottom_radius = 5.5
	cone.height = 28.0
	cone.radial_segments = 16
	cone.cap_top = false
	cone.cap_bottom = false

	for i in range(3):
		var mi := MeshInstance3D.new()
		mi.name = "LightShaft%d" % (i + 1)
		mi.mesh = cone
		if _beam_material != null:
			mi.material_override = _beam_material
		mi.position = Vector3((float(i) - 1.0) * 14.0, 12.0, -8.0 - float(i) * 4.0)
		mi.rotation_degrees = Vector3(14.0, 0.0, -24.0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_volumetric_root.add_child(mi)
	add_child(_volumetric_root)


func bind_district(district: Node3D, follow_target: Node3D = null) -> void:
	_follow_target = follow_target
	_target_sun = null
	_target_env = null
	_hdri_sky_mat = null
	if district != null:
		_target_sun = district.get_node_or_null("SunLight") as DirectionalLight3D
		_target_env = district.get_node_or_null("WorldEnvironment") as WorldEnvironment
		_install_hdri_sky()
	apply_mood(current_mood_index)


func _install_hdri_sky() -> void:
	if _target_env == null or _target_env.environment == null:
		return
	var sky_shader := load("res://shaders/hdri_sky.gdshader") as Shader
	if sky_shader == null:
		return
	_hdri_sky_mat = ShaderMaterial.new()
	_hdri_sky_mat.shader = sky_shader
	var sky := Sky.new()
	sky.sky_material = _hdri_sky_mat
	_target_env.environment.sky = sky
	_target_env.environment.background_mode = Environment.BG_SKY
	_target_env.environment.glow_enabled = true
	_target_env.environment.glow_intensity = 0.55
	_target_env.environment.glow_bloom = 0.25


func cycle_next_mood() -> int:
	apply_mood((current_mood_index + 1) % MOOD_PRESETS.size(), false)
	return current_mood_index


func apply_mood(mood_index: int, instant: bool = true) -> void:
	current_mood_index = clampi(mood_index, 0, MOOD_PRESETS.size() - 1)
	var p: Dictionary = MOOD_PRESETS[current_mood_index]
	_base_sun_energy = float(p["sun_energy"])
	_target_mood = p
	_wind_strength = 1.0 if bool(p["rain"]) else (0.55 if p["id"] == &"dusk_diya" else 0.30)

	if instant:
		_transition_active = false
		_apply_mood_values(p, 1.0)
	else:
		_transition_active = true

	var want_rain := bool(p["rain"])
	if _rain_particles != null:
		_rain_particles.emitting = want_rain
	if _splash_particles != null:
		_splash_particles.emitting = want_rain
	if _ember_particles != null:
		_ember_particles.emitting = bool(p["embers"])

	if is_inside_tree():
		var diya_boost := float(p["diya_boost"])
		for lamp in get_tree().get_nodes_in_group(&"mohalla_lamp"):
			if lamp is OmniLight3D:
				(lamp as OmniLight3D).light_energy = maxf((lamp as OmniLight3D).light_energy, diya_boost)

	var audio_mgr := get_node_or_null("/root/AudioManager")
	if audio_mgr != null:
		if want_rain:
			audio_mgr.play_optional_ambience(&"monsoon_ambience")
		else:
			audio_mgr.play_optional_ambience(&"city_ambience")

	mood_changed.emit(p["id"], String(p["label"]))


func _apply_mood_values(p: Dictionary, weight: float) -> void:
	var w := clampf(weight, 0.0, 1.0)
	if _target_sun != null:
		_target_sun.rotation.x = lerpf(_target_sun.rotation.x, deg_to_rad(float(p["sun_pitch_deg"])), w)
		_target_sun.light_color = _target_sun.light_color.lerp(p["sun_color"], w)
		_target_sun.light_energy = lerpf(_target_sun.light_energy, _base_sun_energy, w)

	if _target_env != null and _target_env.environment != null:
		var env := _target_env.environment
		env.ambient_light_color = env.ambient_light_color.lerp(p["ambient"], w)
		env.ambient_light_energy = lerpf(env.ambient_light_energy, float(p["ambient_energy"]), w)
		env.fog_enabled = true
		env.fog_light_color = env.fog_light_color.lerp(p["fog_color"], w)
		env.fog_density = lerpf(env.fog_density, float(p["fog_density"]), w)
		if _hdri_sky_mat != null:
			var raw_top: Variant = _hdri_sky_mat.get_shader_parameter("top_color")
			var raw_hor: Variant = _hdri_sky_mat.get_shader_parameter("horizon_color")
			var raw_nf: Variant = _hdri_sky_mat.get_shader_parameter("night_factor")
			var raw_cd: Variant = _hdri_sky_mat.get_shader_parameter("cloud_density")
			var cur_top: Color = raw_top if raw_top is Color else p["sky_top"]
			var cur_hor: Color = raw_hor if raw_hor is Color else p["sky_horizon"]
			var cur_nf: float = float(raw_nf) if (raw_nf is float or raw_nf is int) else float(p["night_factor"])
			var cur_cd: float = float(raw_cd) if (raw_cd is float or raw_cd is int) else float(p["cloud_density"])
			_hdri_sky_mat.set_shader_parameter("top_color", cur_top.lerp(p["sky_top"], w))
			_hdri_sky_mat.set_shader_parameter("horizon_color", cur_hor.lerp(p["sky_horizon"], w))
			_hdri_sky_mat.set_shader_parameter("sun_color", p["sun_color"])
			_hdri_sky_mat.set_shader_parameter("night_factor", lerpf(cur_nf, float(p["night_factor"]), w))
			_hdri_sky_mat.set_shader_parameter("cloud_density", lerpf(cur_cd, float(p["cloud_density"]), w))
			if _target_sun != null:
				_hdri_sky_mat.set_shader_parameter("sun_dir", _target_sun.global_transform.basis.z.normalized())

	if _beam_material != null:
		_beam_material.set_shader_parameter("beam_color", p["beam_color"])
		_beam_material.set_shader_parameter("intensity", float(p["beam_intensity"]))

	StylizedMaterialKit.set_world_wetness(float(p["wetness"]), p["sky_horizon"])
	StylizedMaterialKit.set_night_emission_strength(float(p["emission_strength"]))


func get_wind_strength() -> float:
	return _wind_strength


func get_current_mood_label() -> String:
	return String(MOOD_PRESETS[current_mood_index]["label"])


func is_raining() -> bool:
	return _rain_particles != null and _rain_particles.emitting


func has_hdri_sky() -> bool:
	return _hdri_sky_mat != null


func has_volumetric_shafts() -> bool:
	return _volumetric_root != null and _volumetric_root.get_child_count() > 0


func apply_graphics_quality(settings_mgr: Node) -> void:
	if settings_mgr == null:
		return
	var pq := clampf(float(settings_mgr.get_value("particle_quality", 0.85)), 0.2, 1.0)
	var shafts_on := bool(settings_mgr.get_value("volumetric_shafts", true))
	var glow_on := bool(settings_mgr.get_value("glow_enabled", true))
	var refl_on := bool(settings_mgr.get_value("wet_reflections", true))
	if _rain_particles != null:
		_rain_particles.amount_ratio = pq
	if _splash_particles != null:
		_splash_particles.amount_ratio = pq
	if _ember_particles != null:
		_ember_particles.amount_ratio = pq
	if _volumetric_root != null:
		_volumetric_root.visible = shafts_on
	if _target_env != null and _target_env.environment != null:
		_target_env.environment.glow_enabled = glow_on
	StylizedMaterialKit.set_reflections_enabled(refl_on)


func _process(delta: float) -> void:
	if _transition_active and not _target_mood.is_empty():
		_apply_mood_values(_target_mood, clampf(delta * transition_speed, 0.0, 1.0))
		if _target_sun != null and absf(_target_sun.rotation.x - deg_to_rad(float(_target_mood["sun_pitch_deg"]))) < 0.005:
			_transition_active = false

	if _follow_target != null and is_instance_valid(_follow_target):
		if _rain_particles != null:
			_rain_particles.global_position = _follow_target.global_position + Vector3(0.0, 14.0, 0.0)
		if _splash_particles != null:
			_splash_particles.global_position = _follow_target.global_position + Vector3(0.0, 0.12, 0.0)
		if _ember_particles != null:
			_ember_particles.global_position = _follow_target.global_position + Vector3(0.0, 3.0, 0.0)
		if _volumetric_root != null:
			_volumetric_root.global_position = _follow_target.global_position

	if auto_cycle_enabled and cycle_seconds_per_mood > 1.0:
		_cycle_timer += delta
		if _cycle_timer >= cycle_seconds_per_mood:
			_cycle_timer = 0.0
			cycle_next_mood()

	if is_raining() and _target_sun != null:
		_lightning_timer -= delta
		if _lightning_timer <= 0.0:
			_target_sun.light_energy = 2.6
			_lightning_timer = randf_range(3.0, 6.5)
		else:
			_target_sun.light_energy = lerpf(_target_sun.light_energy, _base_sun_energy, delta * 7.0)
