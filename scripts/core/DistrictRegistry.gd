extends Node
## Registry of all Uttar Pradesh-inspired modular districts.
## Supports Varanasi (Phase 4 vertical slice), Lucknow, and Noida as first-class districts,
## plus Industrial and Residential expansion slots.

signal district_selected(district_id: StringName)

const DISTRICTS: Dictionary = {
	&"varanasi": {
		"id": &"varanasi",
		"display_name": "Varanasi-Inspired District",
		"subtitle": "Ghats, Rooftops & Dense Lanes",
		"scene_path": "res://scenes/world/districts/VaranasiDistrict.tscn",
		"approx_size_m": Vector2(500.0, 500.0),
		"mood": "Golden hour ghats, kite rooftops, evening diya festival",
		"phase_target": "Phase 4 (Vertical Slice)",
		"unlocked": true,
	},
	&"lucknow": {
		"id": &"lucknow",
		"display_name": "Lucknow-Inspired District",
		"subtitle": "Heritage Arches, Courtyards & Chowk",
		"scene_path": "res://scenes/world/districts/LucknowDistrict.tscn",
		"approx_size_m": Vector2(500.0, 500.0),
		"mood": "Heritage architecture, public squares, courtyards and markets",
		"phase_target": "Phase 9 (World Expansion)",
		"unlocked": true,
	},
	&"noida": {
		"id": &"noida",
		"display_name": "Noida-Inspired District",
		"subtitle": "Modern Skyline, Expressways & Flyovers",
		"scene_path": "res://scenes/world/districts/NoidaDistrict.tscn",
		"approx_size_m": Vector2(600.0, 600.0),
		"mood": "High-rise glass towers, broad roads, flyovers and tech plazas",
		"phase_target": "Phase 9 (World Expansion)",
		"unlocked": true,
	},
	&"industrial": {
		"id": &"industrial",
		"display_name": "Industrial District",
		"subtitle": "Warehouses, Service Roads & Depots",
		"scene_path": "res://scenes/world/districts/IndustrialDistrict.tscn",
		"approx_size_m": Vector2(450.0, 450.0),
		"mood": "Factories, warehouses, service roads and fictional hideouts",
		"phase_target": "Phase 10 (Expansion Slot)",
		"unlocked": false,
	},
	&"residential": {
		"id": &"residential",
		"display_name": "Residential District",
		"subtitle": "Homes, Parks & Community Streets",
		"scene_path": "res://scenes/world/districts/ResidentialDistrict.tscn",
		"approx_size_m": Vector2(450.0, 450.0),
		"mood": "Homes, parks, local shops and non-combat school zones",
		"phase_target": "Phase 10 (Expansion Slot)",
		"unlocked": false,
	},
}

var active_district_id: StringName = &"varanasi"


func get_district(district_id: StringName) -> Dictionary:
	return DISTRICTS.get(district_id, {})


func get_all_districts() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for key in DISTRICTS.keys():
		result.append(DISTRICTS[key])
	return result


func has_district(district_id: StringName) -> bool:
	return DISTRICTS.has(district_id)


func set_active_district(district_id: StringName) -> bool:
	if not has_district(district_id):
		push_warning("DistrictRegistry: Unknown district_id '%s'" % String(district_id))
		return false
	active_district_id = district_id
	district_selected.emit(district_id)
	return true
