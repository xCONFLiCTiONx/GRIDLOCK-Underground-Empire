class_name TechCatalog
extends RefCounted

## GRIDLOCK 2.0 — 12-Node Multi-Branch Research & Development Tree.

const TECHS: Array[Dictionary] = [
	# --- BRANCH 1: POWER & GRID ---
	{
		"id": "plasma_overclock",
		"branch": "Power & Grid",
		"name": "Plasma Overclock",
		"description": "Boosts all Power generation by +35% across every unlocked sector.",
		"cost": {"research": 60, "credits": 300},
		"prereq": "",
		"effect": {"power_mult": 0.35},
	},
	{
		"id": "superconducting_conduits",
		"branch": "Power & Grid",
		"name": "Superconducting Conduits",
		"description": "Reduces global building Power consumption by 20% and boosts grid efficiency.",
		"cost": {"research": 160, "credits": 700},
		"prereq": "plasma_overclock",
		"effect": {"power_demand_reduction": 0.20},
	},
	{
		"id": "quantum_power_grid",
		"branch": "Power & Grid",
		"name": "Quantum Power Grid",
		"description": "Unlocks Facility Level 4 & 5 upgrades and adds +25% global resource production.",
		"cost": {"research": 380, "credits": 1600},
		"prereq": "superconducting_conduits",
		"effect": {"unlock_tier5": true, "global_prod_mult": 0.25},
	},

	# --- BRANCH 2: CIVIC & INDUSTRY ---
	{
		"id": "deep_core_extraction",
		"branch": "Civic & Industry",
		"name": "Deep-Core Extraction",
		"description": "Boosts Mineral extraction by +45% across all Foundries and Bores.",
		"cost": {"research": 55, "credits": 280},
		"prereq": "",
		"effect": {"minerals_mult": 0.45},
	},
	{
		"id": "vertical_arcologies",
		"branch": "Civic & Industry",
		"name": "Vertical Arcologies",
		"description": "Increases Housing Capacity of all Habitat Megablocks & Citadels by +40%.",
		"cost": {"research": 140, "credits": 650},
		"prereq": "deep_core_extraction",
		"effect": {"housing_mult": 0.40},
	},
	{
		"id": "black_market_syndicate",
		"branch": "Civic & Industry",
		"name": "Shadow Trade Syndicate",
		"description": "Boosts Credit generation by +40% and increases global storage caps by 2x.",
		"cost": {"research": 320, "credits": 1350},
		"prereq": "vertical_arcologies",
		"effect": {"credits_mult": 0.40, "storage_mult": 1.0},
	},

	# --- BRANCH 3: DEFENSE & OPS ---
	{
		"id": "automated_targeting",
		"branch": "Defense & Ops",
		"name": "Automated Targeting",
		"description": "Increases Defense rating of all Aegis Turrets & Citadels by +50%.",
		"cost": {"research": 70, "credits": 340},
		"prereq": "",
		"effect": {"defense_mult": 0.50},
	},
	{
		"id": "stealth_operatives",
		"branch": "Defense & Ops",
		"name": "Stealth Operatives",
		"description": "+18% Covert Operation success rate and +35% Operation loot rewards.",
		"cost": {"research": 180, "credits": 820},
		"prereq": "automated_targeting",
		"effect": {"ops_success": 18.0, "ops_reward_mult": 0.35},
	},
	{
		"id": "aegis_shield_matrix",
		"branch": "Defense & Ops",
		"name": "Aegis Shield Matrix",
		"description": "Unlocks the Aegis Shield Spire facility and automatically repairs damaged structures.",
		"cost": {"research": 420, "credits": 1800},
		"prereq": "stealth_operatives",
		"effect": {"unlock_shield_spire": true, "auto_repair": true},
	},

	# --- BRANCH 4: EXPERIMENTAL ---
	{
		"id": "bio_synthesis",
		"branch": "Experimental",
		"name": "Bio-Synthesis",
		"description": "Boosts Water & Food output by +40% and permanently adds +8 Morale.",
		"cost": {"research": 95, "credits": 420},
		"prereq": "",
		"effect": {"life_support_mult": 0.40, "morale_flat": 8.0},
	},
	{
		"id": "neural_networks",
		"branch": "Experimental",
		"name": "Subterranean Neural Grid",
		"description": "Boosts Research output by +55% across all Research Nexuses.",
		"cost": {"research": 240, "credits": 1100},
		"prereq": "bio_synthesis",
		"effect": {"research_mult": 0.55},
	},
	{
		"id": "subterranean_singularity",
		"branch": "Experimental",
		"name": "Subterranean Singularity",
		"description": "The pinnacle of underground supremacy. +50% to all Empire outputs and completes the Singularity Hegemony objective.",
		"cost": {"research": 950, "credits": 5000},
		"prereq": "neural_networks",
		"effect": {"global_prod_mult": 0.50, "singularity": true},
	},
]


static func get_tech(tech_id: String) -> Dictionary:
	for t in TECHS:
		if t["id"] == tech_id:
			return t
	return {}
