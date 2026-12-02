class_name BuildingCatalog
extends RefCounted

## Data-driven catalog for GRIDLOCK — Underground Empire (Phase 1 Vertical Slice)

const DEFINITIONS: Dictionary = {
	"central_command": {
		"id": "central_command",
		"name": "Central Command",
		"category": "Command",
		"buildable": false,
		"removable": false,
		"description": "Primary subterranean citadel. Governs sector networks, generates base credits, and anchors the power grid.",
		"model_path": "res://assets/models/central_command.glb",
		"accent_color": Color(0.0, 0.85, 1.0),
		"max_level": 3,
		"build_time": 0.0,
		"cost": {"credits": 0, "minerals": 0},
		"upgrade_base_cost": {"credits": 450, "minerals": 180},
		"power_output": 25.0,
		"power_demand": 0.0,
		"production": {"credits": 36.0, "minerals": 14.0, "water": 0.0, "food": 0.0},
		"consumption": {"water": 0.0, "food": 0.0},
		"housing": 20,
		"workers": 0,
	},
	"power_generator": {
		"id": "power_generator",
		"name": "Power Generator",
		"category": "Infrastructure",
		"buildable": true,
		"removable": true,
		"description": "Heavy plasma-turbine reactor supplying high-voltage power across sector conduits.",
		"model_path": "res://assets/models/power_generator.glb",
		"accent_color": Color(0.0, 0.85, 1.0),
		"max_level": 3,
		"build_time": 4.0,
		"cost": {"credits": 180, "minerals": 75},
		"upgrade_base_cost": {"credits": 240, "minerals": 110},
		"power_output": 45.0,
		"power_demand": 0.0,
		"production": {"credits": 0.0, "minerals": 0.0, "water": 0.0, "food": 0.0},
		"consumption": {"water": 4.0, "food": 0.0},
		"housing": 0,
		"workers": 6,
	},
	"water_extractor": {
		"id": "water_extractor",
		"name": "Water Extractor",
		"category": "Infrastructure",
		"buildable": true,
		"removable": true,
		"description": "Deep-bore hydro-derrick tapping subterranean aquifers for raw sector water.",
		"model_path": "res://assets/models/water_extractor.glb",
		"accent_color": Color(0.18, 0.55, 1.0),
		"max_level": 3,
		"build_time": 4.5,
		"cost": {"credits": 150, "minerals": 60},
		"upgrade_base_cost": {"credits": 200, "minerals": 90},
		"power_output": 0.0,
		"power_demand": 12.0,
		"production": {"credits": 0.0, "minerals": 4.0, "water": 26.0, "food": 0.0},
		"consumption": {"water": 0.0, "food": 0.0},
		"housing": 0,
		"workers": 5,
	},
	"filtration_plant": {
		"id": "filtration_plant",
		"name": "Filtration Plant",
		"category": "Infrastructure",
		"buildable": true,
		"removable": true,
		"description": "Purifies aquifer intake into clean civic water and reclaims trace minerals.",
		"model_path": "res://assets/models/filtration_plant.glb",
		"accent_color": Color(0.08, 0.82, 0.90),
		"max_level": 3,
		"build_time": 5.0,
		"cost": {"credits": 210, "minerals": 85},
		"upgrade_base_cost": {"credits": 260, "minerals": 115},
		"power_output": 0.0,
		"power_demand": 14.0,
		"production": {"credits": 12.0, "minerals": 12.0, "water": 38.0, "food": 0.0},
		"consumption": {"water": 0.0, "food": 0.0},
		"housing": 0,
		"workers": 8,
	},
	"food_hydroponics": {
		"id": "food_hydroponics",
		"name": "Food Hydroponics",
		"category": "Life Support",
		"buildable": true,
		"removable": true,
		"description": "Vaulted vertical-farm bio-domes sustaining population nutrition under artificial grow lamps.",
		"model_path": "res://assets/models/food_hydroponics.glb",
		"accent_color": Color(0.10, 0.85, 0.52),
		"max_level": 3,
		"build_time": 4.5,
		"cost": {"credits": 170, "minerals": 65},
		"upgrade_base_cost": {"credits": 220, "minerals": 95},
		"power_output": 0.0,
		"power_demand": 12.0,
		"production": {"credits": 0.0, "minerals": 0.0, "water": 0.0, "food": 32.0},
		"consumption": {"water": 10.0, "food": 0.0},
		"housing": 0,
		"workers": 6,
	},
	"residential_block": {
		"id": "residential_block",
		"name": "Residential Block",
		"category": "Civic",
		"buildable": true,
		"removable": true,
		"description": "High-density armored habitat towers providing shelter, civic tax revenue, and workforce growth.",
		"model_path": "res://assets/models/residential_block.glb",
		"accent_color": Color(0.96, 0.62, 0.12),
		"max_level": 3,
		"build_time": 5.0,
		"cost": {"credits": 200, "minerals": 80},
		"upgrade_base_cost": {"credits": 280, "minerals": 120},
		"power_output": 0.0,
		"power_demand": 10.0,
		"production": {"credits": 28.0, "minerals": 0.0, "water": 0.0, "food": 0.0},
		"consumption": {"water": 0.0, "food": 0.0},
		"housing": 45,
		"workers": 0,
	},
}

const BUILD_MENU_ORDER: Array[String] = [
	"power_generator",
	"water_extractor",
	"filtration_plant",
	"food_hydroponics",
	"residential_block",
]


static func get_def(type_id: String) -> Dictionary:
	return DEFINITIONS.get(type_id, {})


static func get_level_multiplier(level: int) -> float:
	match level:
		1:
			return 1.0
		2:
			return 1.55
		3:
			return 2.25
		_:
			return 1.0 + float(level - 1) * 0.6


static func get_upgrade_cost(type_id: String, current_level: int) -> Dictionary:
	var def := get_def(type_id)
	if def.is_empty():
		return {}
	var base: Dictionary = def["upgrade_base_cost"]
	var mult := 1.0 if current_level == 1 else 1.75
	return {
		"credits": int(round(float(base["credits"]) * mult)),
		"minerals": int(round(float(base["minerals"]) * mult)),
	}
