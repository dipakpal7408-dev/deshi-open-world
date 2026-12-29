class_name AtmosphereController
extends Node3D
## Dynamic Day/Night cycle & Weather-Ready Atmosphere Controller (Phase 9).
## Supports Signature Events from V2 spec:
## - Golden Hour (default rooftop kite chase feel)
## - Clear Day (bright skyline view)
## - Dusk / Diya Festival (respectful, non-combat warm glowing lamps)
## - Monsoon Night (rain particles + stormy sky + distant lightning)

signal mood_changed(mood_id: StringName, label: String)

enum Mood { GOLDEN_HOUR = 0, CLEAR_DAY = 1, DUSK_DIYA = 2, MONSOON_NIGHT = 3 }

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
		"fog_density": 0.004,
		"rain": false,
		"diya_boost": 0.55,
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
		"fog_density": 0.0022,
		"rain": false,
		"diya_boost": 0.15,
	},
	{
		"id": &"dusk_diya",
		"label": "Evening Diya Festival",
		"sun_pitch_deg": -8.0,
		"sun_color": Color(1.0, 0.56, 0.25, 1.0),
		"sun_energy": 0.72,
		"sky_top": Color(0.08, 0.10, 0.28, 1.0),
		"sky_horizon": Color(0.82, 0.38, 0.22, 1.0),
		"ambient": Color(0.58, 0.42, 0.38, 1.0),
		"ambient_energy": 0.42,
		"fog_color": Color(0.42, 0.26, 0.24, 1.0),
		"fog_density": 0.0055,
		"rain": false,
		"diya_boost": 2.4,
	},
	{
		"id": &"monsoon_night",
		"label": "Monsoon Night",
		"sun_pitch_deg": -35.0,
		"sun_color": Color(0.58, 0.72, 0.96, 1.0),
		"sun_energy": 0.32,
		"sky_top": Color(0.02, 0.04, 0.10, 1.0),
		"sky_horizon": Color(0.08, 0.12, 0.22, 1.0),
		"ambient": Color(0.18, 0.24, 0.40, 1.0),
		"ambient_energy": 0.55,
		"fog_color": Color(0.08, 0.12, 0.20, 1.0),
		"fog_density": 0.012,
		"rain": true,
		"diya_boost": 1.6,
	},
]

@export var auto_cycle_enabled: bool = false
@export var cycle_seconds_per_mood: float = 90.0

var current_mood_index: int = Mood.GOLDEN_HOUR
var _target_sun: DirectionalLight3D = null
var _target_env: WorldEnvironment = null
var _follow_target: Node3D = null
var _rain_particles: GPUParticles3D = null
var _lightning_timer: float = 3.0
var _base_sun_energy: float = 1.38
var _cycle_timer: float = 0.0


func _ready() -> void:
	_build_rain_particles()


func _build_rain_particles() -> void:
	_rain_particles = GPUParticles3D.new()
	_rain_particles.name = "MonsoonRainParticles"
	_rain_particles.amount = 140 # Restrained for mobile GPU budget
	_rain_particles.lifetime = 0.9
	_rain_particles.emitting = false

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(22.0, 1.0, 22.0)
	pm.direction = Vector3(0.08, -1.0, 0.04)
	pm.spread = 3.0
	pm.initial_velocity_min = 18.0
	pm.initial_velocity_max = 22.0
	pm.gravity = Vector3(0.0, -9.8, 0.0)
	_rain_particles.process_material = pm

	var drop := BoxMesh.new()
	drop.size = Vector3(0.03, 0.65, 0.03)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.75, 0.88, 1.0, 0.55)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop.material = mat
	_rain_particles.draw_pass_1 = drop

	add_child(_rain_particles)


func bind_district(district: Node3D, follow_target: Node3D = null) -> void:
	_follow_target = follow_target
	_target_sun = null
	_target_env = null
	if district != null:
		_target_sun = district.get_node_or_null("SunLight") as DirectionalLight3D
		_target_env = district.get_node_or_null("WorldEnvironment") as WorldEnvironment
	apply_mood(current_mood_index)


func cycle_next_mood() -> int:
	apply_mood((current_mood_index + 1) % MOOD_PRESETS.size())
	return current_mood_index


func apply_mood(mood_index: int) -> void:
	current_mood_index = clampi(mood_index, 0, MOOD_PRESETS.size() - 1)
	var p: Dictionary = MOOD_PRESETS[current_mood_index]
	_base_sun_energy = float(p["sun_energy"])

	if _target_sun != null:
		_target_sun.rotation.x = deg_to_rad(float(p["sun_pitch_deg"]))
		_target_sun.light_color = p["sun_color"]
		_target_sun.light_energy = _base_sun_energy

	if _target_env != null and _target_env.environment != null:
		var env := _target_env.environment
		env.ambient_light_color = p["ambient"]
		env.ambient_light_energy = float(p["ambient_energy"])
		env.fog_enabled = true
		env.fog_light_color = p["fog_color"]
		env.fog_density = float(p["fog_density"])
		if env.sky != null and env.sky.sky_material is ProceduralSkyMaterial:
			var sky_mat := env.sky.sky_material as ProceduralSkyMaterial
			sky_mat.sky_top_color = p["sky_top"]
			sky_mat.sky_horizon_color = p["sky_horizon"]

	var want_rain := bool(p["rain"])
	if _rain_particles != null:
		_rain_particles.emitting = want_rain

	# Boost festive diya lamps respectfully during evening/monsoon moods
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


func get_current_mood_label() -> String:
	return String(MOOD_PRESETS[current_mood_index]["label"])


func is_raining() -> bool:
	return _rain_particles != null and _rain_particles.emitting


func _process(delta: float) -> void:
	if _follow_target != null and is_instance_valid(_follow_target) and _rain_particles != null:
		_rain_particles.global_position = _follow_target.global_position + Vector3(0.0, 14.0, 0.0)

	if auto_cycle_enabled and cycle_seconds_per_mood > 1.0:
		_cycle_timer += delta
		if _cycle_timer >= cycle_seconds_per_mood:
			_cycle_timer = 0.0
			cycle_next_mood()

	# Subtle distant lightning during Monsoon Night
	if is_raining() and _target_sun != null:
		_lightning_timer -= delta
		if _lightning_timer <= 0.0:
			_target_sun.light_energy = 2.4
			_lightning_timer = randf_range(3.0, 6.5)
		else:
			_target_sun.light_energy = lerpf(_target_sun.light_energy, _base_sun_energy, delta * 7.0)
