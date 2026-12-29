class_name DistrictBase
extends Node3D
## Shared modular base for Uttar Pradesh-inspired districts (Varanasi, Lucknow, Noida).
## Provides PlayerSpawn lookup, NavigationRegion3D access, and Mohalla Trust lighting.

@export var district_id: StringName = &"varanasi"
@export var district_display_name: String = "Uttar Pradesh District"

@onready var player_spawn: Marker3D = get_node_or_null("PlayerSpawn") as Marker3D
@onready var nav_region: NavigationRegion3D = get_node_or_null("NavigationRegion3D") as NavigationRegion3D


func _ready() -> void:
	StylizedMaterialKit.apply_to_district(self, district_id)
	DistrictDetailer.enhance_district(self, district_id)


func get_spawn_position() -> Vector3:
	if player_spawn != null:
		return player_spawn.global_position
	return Vector3(0.0, 2.0, 0.0)


func apply_mohalla_trust(trust_ratio: float) -> void:
	## Lights up mohalla streetlamps as local trust rises (V2 Section 2).
	var clamped := clampf(trust_ratio, 0.0, 1.0)
	for lamp in get_tree().get_nodes_in_group(&"mohalla_lamp"):
		if lamp is OmniLight3D:
			(lamp as OmniLight3D).light_energy = lerpf(0.15, 2.2, clamped)
		elif lamp is MeshInstance3D:
			var mat := (lamp as MeshInstance3D).get_active_material(0)
			if mat is StandardMaterial3D:
				(mat as StandardMaterial3D).emission_energy_multiplier = lerpf(0.2, 2.5, clamped)
