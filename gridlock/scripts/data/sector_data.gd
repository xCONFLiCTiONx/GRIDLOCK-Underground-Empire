class_name SectorData
extends RefCounted

## Sector 01 — The Foundry: Multi-tiered cavern layout, build pads, and conduit network.

const SECTOR_ID := "sector_01_foundry"
const SECTOR_NAME := "Sector 01 — The Foundry"

# Build pad definitions: id, pos (Vector3), rot_y (degrees), tier (0=center, 1=inner, 2=outer), label
const PADS: Array[Dictionary] = [
	{"id": "pad_core", "pos": Vector3(0.0, 0.85, 0.0), "rot_y": 0.0, "tier": 0, "label": "Central Citadel Plinth"},

	# Inner industrial terrace (y = 0.25)
	{"id": "pad_n1", "pos": Vector3(0.0, 0.25, -9.0), "rot_y": 0.0, "tier": 1, "label": "North Conduit Deck"},
	{"id": "pad_e1", "pos": Vector3(9.0, 0.25, 0.0), "rot_y": -90.0, "tier": 1, "label": "East Turbine Deck"},
	{"id": "pad_s1", "pos": Vector3(0.0, 0.25, 9.0), "rot_y": 180.0, "tier": 1, "label": "South Civic Deck"},
	{"id": "pad_w1", "pos": Vector3(-9.0, 0.25, 0.0), "rot_y": 90.0, "tier": 1, "label": "West Hydro Deck"},

	# Diagonal inner terrace pads (y = 0.25)
	{"id": "pad_ne1", "pos": Vector3(7.6, 0.25, -7.6), "rot_y": -45.0, "tier": 1, "label": "NE Foundry Terrace"},
	{"id": "pad_se1", "pos": Vector3(7.6, 0.25, 7.6), "rot_y": -135.0, "tier": 1, "label": "SE Foundry Terrace"},
	{"id": "pad_sw1", "pos": Vector3(-7.6, 0.25, 7.6), "rot_y": 135.0, "tier": 1, "label": "SW Foundry Terrace"},
	{"id": "pad_nw1", "pos": Vector3(-7.6, 0.25, -7.6), "rot_y": 45.0, "tier": 1, "label": "NW Foundry Terrace"},

	# Outer expansion decks (y = -0.35)
	{"id": "pad_n2", "pos": Vector3(0.0, -0.35, -16.5), "rot_y": 0.0, "tier": 2, "label": "North Abyss Pier"},
	{"id": "pad_e2", "pos": Vector3(16.5, -0.35, 0.0), "rot_y": -90.0, "tier": 2, "label": "East Abyss Pier"},
	{"id": "pad_s2", "pos": Vector3(0.0, -0.35, 16.5), "rot_y": 180.0, "tier": 2, "label": "South Abyss Pier"},
	{"id": "pad_w2", "pos": Vector3(-16.5, -0.35, 0.0), "rot_y": 90.0, "tier": 2, "label": "West Abyss Pier"},
]

# Starting outpost layout so the city immediately looks inhabited, rich, and playable
const INITIAL_BUILDINGS: Array[Dictionary] = [
	{"pad_id": "pad_core", "type_id": "central_command", "level": 1},
	{"pad_id": "pad_e1", "type_id": "power_generator", "level": 1},
	{"pad_id": "pad_w1", "type_id": "water_extractor", "level": 1},
	{"pad_id": "pad_nw1", "type_id": "food_hydroponics", "level": 1},
	{"pad_id": "pad_s1", "type_id": "residential_block", "level": 1},
	{"pad_id": "pad_se1", "type_id": "residential_block", "level": 1},
]


static func get_pad(pad_id: String) -> Dictionary:
	for p in PADS:
		if p["id"] == pad_id:
			return p
	return {}
