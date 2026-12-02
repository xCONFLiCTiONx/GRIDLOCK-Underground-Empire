class_name SectorData
extends RefCounted

## GRIDLOCK 2.0 — 5 Playable Subterranean Sectors, each with distinct biomes,
## resource bonuses, threat profiles, and 15 terraced megacity build pads.

const SECTORS: Array[Dictionary] = [
	{
		"id": "sector_01_foundry",
		"code": "SECTOR I",
		"name": "Obsidian Foundry",
		"subtitle": "Geothermal Heart & Industrial Forge",
		"description": "Volcanic fissures fuel your first subterranean stronghold. Rich in geothermal power and raw ore.",
		"unlock_cost": {"credits": 0, "minerals": 0, "research": 0},
		"required_citadel_level": 1,
		"threat_mult": 1.0,
		"bonuses": {"power": 1.25, "minerals": 1.25, "water": 1.0, "food": 1.0, "credits": 1.0, "research": 1.0},
		"bonus_text": "+25% Power  |  +25% Minerals",
		"biome": {
			"bg_color": Color(0.045, 0.028, 0.032),
			"fog_color": Color(0.14, 0.065, 0.055),
			"key_color": Color(0.88, 0.82, 0.96),
			"rim_color": Color(1.0, 0.45, 0.14),
			"core_light": Color(1.0, 0.22, 0.18),
			"abyss_glow": Color(1.0, 0.36, 0.08),
			"conduit_primary": Color(1.0, 0.48, 0.10),
			"conduit_pulse": Color(1.0, 0.15, 0.20),
			"shaft_color": Color(0.75, 0.80, 1.0),
		},
	},
	{
		"id": "sector_02_aquifer",
		"code": "SECTOR II",
		"name": "Sunken Aquifer",
		"subtitle": "Bioluminescent Basin & Hydro-Vault",
		"description": "Vast subterranean waterfalls and glowing mineral pools sustain massive hydroponic and population growth.",
		"unlock_cost": {"credits": 900, "minerals": 420, "research": 120},
		"required_citadel_level": 2,
		"threat_mult": 1.25,
		"bonuses": {"power": 1.0, "minerals": 1.0, "water": 1.50, "food": 1.40, "credits": 1.10, "research": 1.10},
		"bonus_text": "+50% Water  |  +40% Food",
		"biome": {
			"bg_color": Color(0.020, 0.048, 0.065),
			"fog_color": Color(0.045, 0.145, 0.185),
			"key_color": Color(0.72, 0.94, 1.0),
			"rim_color": Color(0.12, 0.85, 0.82),
			"core_light": Color(0.08, 0.90, 0.98),
			"abyss_glow": Color(0.06, 0.68, 0.85),
			"conduit_primary": Color(0.08, 0.86, 0.96),
			"conduit_pulse": Color(0.18, 1.0, 0.62),
			"shaft_color": Color(0.55, 0.92, 1.0),
		},
	},
	{
		"id": "sector_03_crystal",
		"code": "SECTOR III",
		"name": "Crystal Deepworks",
		"subtitle": "Amethyst Veins & Quantum Quarries",
		"description": "Resonant subterranean crystal caverns accelerate mineral extraction and quantum research breakthroughs.",
		"unlock_cost": {"credits": 1800, "minerals": 850, "research": 320},
		"required_citadel_level": 2,
		"threat_mult": 1.55,
		"bonuses": {"power": 1.10, "minerals": 1.50, "water": 0.90, "food": 1.0, "credits": 1.15, "research": 1.45},
		"bonus_text": "+50% Minerals  |  +45% Research",
		"biome": {
			"bg_color": Color(0.042, 0.022, 0.068),
			"fog_color": Color(0.12, 0.055, 0.20),
			"key_color": Color(0.84, 0.76, 1.0),
			"rim_color": Color(0.76, 0.28, 1.0),
			"core_light": Color(0.72, 0.30, 1.0),
			"abyss_glow": Color(0.58, 0.18, 0.95),
			"conduit_primary": Color(0.74, 0.32, 1.0),
			"conduit_pulse": Color(0.16, 0.90, 1.0),
			"shaft_color": Color(0.82, 0.68, 1.0),
		},
	},
	{
		"id": "sector_04_sprawl",
		"code": "SECTOR IV",
		"name": "Neon Sprawl",
		"subtitle": "Black-Market Metropolis & High Arcology",
		"description": "A sprawling neon-drenched trade canyon where credits flow fast and rival syndicates watch every move.",
		"unlock_cost": {"credits": 3200, "minerals": 1500, "research": 650},
		"required_citadel_level": 3,
		"threat_mult": 1.85,
		"bonuses": {"power": 1.10, "minerals": 1.10, "water": 1.0, "food": 1.10, "credits": 1.60, "research": 1.25},
		"bonus_text": "+60% Credits  |  +25% Research",
		"biome": {
			"bg_color": Color(0.055, 0.022, 0.052),
			"fog_color": Color(0.18, 0.06, 0.14),
			"key_color": Color(1.0, 0.84, 0.72),
			"rim_color": Color(1.0, 0.26, 0.62),
			"core_light": Color(1.0, 0.72, 0.18),
			"abyss_glow": Color(0.95, 0.18, 0.52),
			"conduit_primary": Color(1.0, 0.74, 0.16),
			"conduit_pulse": Color(1.0, 0.18, 0.58),
			"shaft_color": Color(1.0, 0.76, 0.88),
		},
	},
	{
		"id": "sector_05_vault",
		"code": "SECTOR V",
		"name": "The Abyssal Vault",
		"subtitle": "Ancient Deep-Core Singularity Citadel",
		"description": "The deepest known cavern on Earth. Extreme rival pressure, unmatched research & imperial prestige.",
		"unlock_cost": {"credits": 5500, "minerals": 2600, "research": 1200},
		"required_citadel_level": 4,
		"threat_mult": 2.30,
		"bonuses": {"power": 1.40, "minerals": 1.40, "water": 1.20, "food": 1.20, "credits": 1.50, "research": 1.75},
		"bonus_text": "+75% Research  |  +50% Credits  |  +40% Power",
		"biome": {
			"bg_color": Color(0.055, 0.015, 0.020),
			"fog_color": Color(0.20, 0.040, 0.050),
			"key_color": Color(1.0, 0.78, 0.72),
			"rim_color": Color(1.0, 0.14, 0.18),
			"core_light": Color(1.0, 0.14, 0.18),
			"abyss_glow": Color(0.98, 0.12, 0.16),
			"conduit_primary": Color(1.0, 0.16, 0.20),
			"conduit_pulse": Color(1.0, 0.72, 0.18),
			"shaft_color": Color(1.0, 0.65, 0.62),
		},
	},
]

# 15 Terraced Megacity Build Pads per Sector (1 Core + 8 Inner Plaza + 6 Outer Viaduct Bastions)
const PADS: Array[Dictionary] = [
	{"id": "pad_core", "pos": Vector3(0.0, 1.05, 0.0), "rot_y": 0.0, "tier": 0, "label": "Obsidian Citadel Plinth"},

	# Inner Arterial Ring (y = 0.30)
	{"id": "pad_n1",  "pos": Vector3(0.0, 0.30, -9.2),  "rot_y": 0.0,    "tier": 1, "label": "North Arterial Block"},
	{"id": "pad_e1",  "pos": Vector3(9.2, 0.30, 0.0),   "rot_y": -90.0,  "tier": 1, "label": "East Reactor Terrace"},
	{"id": "pad_s1",  "pos": Vector3(0.0, 0.30, 9.2),   "rot_y": 180.0,  "tier": 1, "label": "South Megablock Plaza"},
	{"id": "pad_w1",  "pos": Vector3(-9.2, 0.30, 0.0),  "rot_y": 90.0,   "tier": 1, "label": "West Hydro Conduit"},

	{"id": "pad_ne1", "pos": Vector3(8.0, 0.30, -8.0),  "rot_y": -45.0,  "tier": 1, "label": "NE Industrial Deck"},
	{"id": "pad_se1", "pos": Vector3(8.0, 0.30, 8.0),   "rot_y": -135.0, "tier": 1, "label": "SE Commercial Deck"},
	{"id": "pad_sw1", "pos": Vector3(-8.0, 0.30, 8.0),  "rot_y": 135.0,  "tier": 1, "label": "SW Civic Deck"},
	{"id": "pad_nw1", "pos": Vector3(-8.0, 0.30, -8.0), "rot_y": 45.0,   "tier": 1, "label": "NW Foundry Deck"},

	# Outer Viaduct Bastions (y = -0.35)
	{"id": "pad_n2",  "pos": Vector3(0.0, -0.35, -17.0),  "rot_y": 0.0,    "tier": 2, "label": "North Chasm Bastion"},
	{"id": "pad_e2",  "pos": Vector3(17.0, -0.35, 0.0),   "rot_y": -90.0,  "tier": 2, "label": "East Viaduct Pier"},
	{"id": "pad_s2",  "pos": Vector3(0.0, -0.35, 17.0),   "rot_y": 180.0,  "tier": 2, "label": "South Gate Bastion"},
	{"id": "pad_w2",  "pos": Vector3(-17.0, -0.35, 0.0),  "rot_y": 90.0,   "tier": 2, "label": "West Viaduct Pier"},
	{"id": "pad_ne2", "pos": Vector3(13.8, -0.35, -13.8), "rot_y": -45.0,  "tier": 2, "label": "NE Overlook Deck"},
	{"id": "pad_sw2", "pos": Vector3(-13.8, -0.35, 13.8), "rot_y": 135.0,  "tier": 2, "label": "SW Overlook Deck"},
]

# Sector I starting stronghold
const INITIAL_SECTOR_1_BUILDINGS: Array[Dictionary] = [
	{"pad_id": "pad_core", "type_id": "citadel_core", "level": 1},
	{"pad_id": "pad_e1",   "type_id": "geothermal_reactor", "level": 1},
	{"pad_id": "pad_w1",   "type_id": "aquifer_pump", "level": 1},
	{"pad_id": "pad_nw1",  "type_id": "hydroponic_sanctuary", "level": 1},
	{"pad_id": "pad_s1",   "type_id": "hab_megablock", "level": 1},
	{"pad_id": "pad_ne1",  "type_id": "deep_foundry", "level": 1},
	{"pad_id": "pad_n1",   "type_id": "aegis_turret", "level": 1},
]


static func get_sector(sector_id: String) -> Dictionary:
	for s in SECTORS:
		if s["id"] == sector_id:
			return s
	return SECTORS[0]


static func get_pad(pad_id: String) -> Dictionary:
	for p in PADS:
		if p["id"] == pad_id:
			return p
	return {}
