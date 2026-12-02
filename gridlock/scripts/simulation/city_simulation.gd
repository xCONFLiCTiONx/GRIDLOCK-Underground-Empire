class_name CitySimulation
extends RefCounted

## GRIDLOCK 2.0 — Multi-Sector Underground Empire Simulation Engine.
## Handles 5 playable sectors, 12 technologies, Covert Operations, Live Raider Waves,
## Dynamic Choice Events, strict Population/Housing caps, and a 10-Stage Campaign!

signal state_changed()
signal building_placed(sector_id: String, building: BuildingInstance)
signal building_updated(sector_id: String, building: BuildingInstance)
signal building_removed(sector_id: String, pad_id: String)
signal sector_changed(sector_id: String)
signal alert_raised(title: String, message: String, severity: String)
signal event_triggered(event_data: Dictionary)
signal raid_started(raid_info: Dictionary)
signal raid_resolved(result: Dictionary)
signal stage_ready_to_claim(stage_data: Dictionary)

const SCHEMA_VERSION := 2
const TICK_INTERVAL := 0.5

# Unified Empire Treasury
var credits: float = 850.0
var minerals: float = 420.0
var water: float = 240.0
var food: float = 220.0
var research: float = 35.0
var population: float = 65.0

var base_storage_cap: Dictionary = {
	"credits": 100000.0,
	"minerals": 25000.0,
	"water": 6000.0,
	"food": 6000.0,
	"research": 25000.0,
}

# Global Empire Metrics
var power_produced: float = 0.0
var power_consumed: float = 0.0
var power_net: float = 0.0
var housing_capacity: int = 0
var overcrowded: bool = false
var morale: float = 90.0
var grid_efficiency: float = 1.0
var defense_rating: float = 0.0
var ops_success_bonus: float = 0.0

# Net Rates (per minute)
var rates: Dictionary = {
	"credits": 0.0,
	"minerals": 0.0,
	"water": 0.0,
	"food": 0.0,
	"research": 0.0,
	"population": 0.0,
}

# Time & Speed
var day: int = 1
var hour: float = 6.0
var sim_speed: int = 1
var _tick_accum: float = 0.0

# Multi-Sector State
var active_sector_id: String = "sector_01_foundry"
var unlocked_sectors: Array[String] = ["sector_01_foundry"]
var sector_buildings: Dictionary = {} # sector_id -> Dictionary(pad_id -> BuildingInstance)

# Research State
var unlocked_techs: Array[String] = []

# Covert Operations State
var active_op: Dictionary = {} # {id, name, remaining, duration, success_chance, rewards}
var ops_completed_count: int = 0

# Threat & Live Raid State
var threat_level: float = 12.0 # 0..100
var raid_active: bool = false
var raid_timer: float = 0.0
var raid_strength: float = 0.0
var raid_faction: String = ""
var raids_repelled_count: int = 0

# Dynamic Events State
var pending_event: Dictionary = {}
var _event_cooldown: float = 38.0

# 10-Stage Campaign Progression
var current_stage_index: int = 0 # 0..9, 10 = Victory / Endless
var stage_claimed_flags: Dictionary = {}
var victory_achieved: bool = false
var _last_notified_stage: int = -1

var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.randomize()


func get_active_buildings() -> Dictionary:
	if not sector_buildings.has(active_sector_id):
		sector_buildings[active_sector_id] = {}
	return sector_buildings[active_sector_id]


func get_storage_cap(key: String) -> float:
	var mult := 2.0 if has_tech("black_market_syndicate") else 1.0
	return float(base_storage_cap.get(key, 10000.0)) * mult


func get_max_building_level() -> int:
	return 5 if has_tech("quantum_power_grid") else 3


func has_tech(tech_id: String) -> bool:
	return tech_id.is_empty() or unlocked_techs.has(tech_id)


func reset_new_campaign() -> void:
	credits = 850.0
	minerals = 420.0
	water = 240.0
	food = 220.0
	research = 35.0
	population = 65.0
	day = 1
	hour = 6.0
	sim_speed = 1
	morale = 90.0
	threat_level = 12.0
	raid_active = false
	raid_timer = 0.0
	raids_repelled_count = 0
	active_op.clear()
	ops_completed_count = 0
	pending_event.clear()
	_event_cooldown = 36.0
	unlocked_techs.clear()
	current_stage_index = 0
	stage_claimed_flags.clear()
	victory_achieved = false
	_last_notified_stage = -1

	active_sector_id = "sector_01_foundry"
	unlocked_sectors = ["sector_01_foundry"]
	sector_buildings.clear()
	sector_buildings[active_sector_id] = {}

	for init_b in SectorData.INITIAL_SECTOR_1_BUILDINGS:
		var inst := BuildingInstance.new(
			str(init_b["pad_id"]),
			str(init_b["type_id"]),
			int(init_b["level"]),
			BuildingInstance.State.OPERATIONAL
		)
		sector_buildings[active_sector_id][inst.pad_id] = inst

	_recalculate_economy(0.0)
	state_changed.emit()


func set_speed(new_speed: int) -> void:
	sim_speed = clampi(new_speed, 0, 3)
	state_changed.emit()


func step(delta: float) -> void:
	if sim_speed <= 0:
		return
	var scaled_dt := delta * float(sim_speed)
	_tick_accum += scaled_dt
	while _tick_accum >= TICK_INTERVAL:
		_tick_accum -= TICK_INTERVAL
		_run_tick(TICK_INTERVAL)


func _run_tick(dt: float) -> void:
	hour += dt / 5.0
	if hour >= 24.0:
		hour -= 24.0
		day += 1

	var auto_rep := has_tech("aegis_shield_matrix")

	# Advance construction & auto-repair across ALL unlocked sectors
	for sid in unlocked_sectors:
		var bmap: Dictionary = sector_buildings.get(sid, {})
		for pad_id in bmap:
			var b: BuildingInstance = bmap[pad_id]
			if b.state == BuildingInstance.State.UNDER_CONSTRUCTION:
				var def := b.get_def()
				var build_time: float = maxf(0.5, float(def.get("build_time", 3.5)))
				b.construction_progress = minf(1.0, b.construction_progress + dt / build_time)
				if b.construction_progress >= 1.0:
					b.state = BuildingInstance.State.OPERATIONAL
					building_updated.emit(sid, b)
					alert_raised.emit("Facility Online", "%s constructed in %s." % [b.get_display_name(), SectorData.get_sector(sid)["name"]], "info")
			elif auto_rep and b.health < 100.0:
				b.health = minf(100.0, b.health + dt * 3.5)

	# Advance active Covert Operation
	if not active_op.is_empty():
		active_op["remaining"] = maxf(0.0, float(active_op["remaining"]) - dt)
		if float(active_op["remaining"]) <= 0.0:
			_resolve_active_operation()

	# Advance Threat & Live Raid Combat
	if raid_active:
		raid_timer -= dt
		if raid_timer <= 0.0:
			_resolve_raid()
	else:
		var threat_rate := 0.55 + float(unlocked_sectors.size() - 1) * 0.28 + (population / 450.0) * 0.35
		threat_level = minf(100.0, threat_level + threat_rate * dt)
		if threat_level >= 100.0:
			_start_raid()

	# Advance Dynamic Choice Event Timer (only if no pending event and no active raid)
	if pending_event.is_empty() and not raid_active:
		_event_cooldown -= dt
		if _event_cooldown <= 0.0:
			_trigger_random_event()
			_event_cooldown = _rng.randf_range(55.0, 85.0)

	_recalculate_economy(dt)
	_check_campaign_notification()
	state_changed.emit()


func _recalculate_economy(dt: float) -> void:
	power_produced = 0.0
	power_consumed = 0.0
	housing_capacity = 0
	defense_rating = 0.0
	ops_success_bonus = 0.0
	var morale_bonus_total := 0.0

	# Tech multipliers
	var tech_power_m := 1.0 + (0.35 if has_tech("plasma_overclock") else 0.0)
	var tech_pdem_m := 1.0 - (0.20 if has_tech("superconducting_conduits") else 0.0)
	var tech_min_m := 1.0 + (0.45 if has_tech("deep_core_extraction") else 0.0)
	var tech_house_m := 1.0 + (0.40 if has_tech("vertical_arcologies") else 0.0)
	var tech_cred_m := 1.0 + (0.40 if has_tech("black_market_syndicate") else 0.0)
	var tech_def_m := 1.0 + (0.50 if has_tech("automated_targeting") else 0.0)
	var tech_life_m := 1.0 + (0.40 if has_tech("bio_synthesis") else 0.0)
	var tech_res_m := 1.0 + (0.55 if has_tech("neural_networks") else 0.0)
	var tech_global_m := 1.0 + (0.25 if has_tech("quantum_power_grid") else 0.0) + (0.50 if has_tech("subterranean_singularity") else 0.0)
	if has_tech("stealth_operatives"):
		ops_success_bonus += 18.0
	if has_tech("bio_synthesis"):
		morale_bonus_total += 8.0

	# Pass 1: Power, Housing, Defense across ALL unlocked sectors
	for sid in unlocked_sectors:
		var sdata := SectorData.get_sector(sid)
		var bonuses: Dictionary = sdata["bonuses"]
		var bmap: Dictionary = sector_buildings.get(sid, {})
		for pad_id in bmap:
			var b: BuildingInstance = bmap[pad_id]
			if not b.is_active():
				continue
			var def := b.get_def()
			var mult := BuildingCatalog.get_level_multiplier(b.level) * (1.35 if b.overclocked else 1.0)
			var hp_mult := clampf(b.health / 100.0, 0.35, 1.0)
			power_produced += float(def.get("power_output", 0.0)) * mult * hp_mult * float(bonuses.get("power", 1.0)) * tech_power_m * tech_global_m
			var dem_scale := (1.0 + 0.35 * float(b.level - 1)) * (1.35 if b.overclocked else 1.0) * tech_pdem_m
			power_consumed += float(def.get("power_demand", 0.0)) * dem_scale
			housing_capacity += int(round(float(def.get("housing", 0)) * mult * tech_house_m))
			defense_rating += float(def.get("defense", 0.0)) * mult * hp_mult * tech_def_m
			ops_success_bonus += float(def.get("ops_bonus", 0.0)) * (1.0 + 0.35 * float(b.level - 1))
			morale_bonus_total += float(def.get("morale_bonus", 0.0))

	power_net = power_produced - power_consumed
	if power_consumed <= 0.0 or power_produced >= power_consumed:
		grid_efficiency = 1.0
	else:
		grid_efficiency = clampf(power_produced / maxf(1.0, power_consumed), 0.35, 1.0)

	# Pass 2: Production & Consumption across ALL unlocked sectors
	var prod_credits := 0.0
	var prod_minerals := 0.0
	var prod_water := 0.0
	var prod_food := 0.0
	var prod_research := 0.0
	var cons_water := 0.0
	var cons_food := 0.0

	for sid in unlocked_sectors:
		var sdata := SectorData.get_sector(sid)
		var bonuses: Dictionary = sdata["bonuses"]
		var bmap: Dictionary = sector_buildings.get(sid, {})
		for pad_id in bmap:
			var b: BuildingInstance = bmap[pad_id]
			if not b.is_active():
				continue
			var def := b.get_def()
			var mult := BuildingCatalog.get_level_multiplier(b.level) * (1.35 if b.overclocked else 1.0)
			var hp_mult := clampf(b.health / 100.0, 0.35, 1.0)
			var needs_power := float(def.get("power_demand", 0.0)) > 0.0
			var eff := (grid_efficiency if needs_power else 1.0) * hp_mult
			b.efficiency = eff

			var prev_state := b.state
			if b.health < 99.0:
				b.state = BuildingInstance.State.DAMAGED
			elif needs_power and grid_efficiency < 0.99:
				b.state = BuildingInstance.State.LOW_POWER
			else:
				b.state = BuildingInstance.State.OPERATIONAL
			if prev_state != b.state:
				building_updated.emit(sid, b)

			var prod: Dictionary = def["production"]
			var cons: Dictionary = def["consumption"]
			prod_credits += float(prod.get("credits", 0.0)) * mult * eff * float(bonuses.get("credits", 1.0)) * tech_cred_m * tech_global_m
			prod_minerals += float(prod.get("minerals", 0.0)) * mult * eff * float(bonuses.get("minerals", 1.0)) * tech_min_m * tech_global_m
			prod_water += float(prod.get("water", 0.0)) * mult * eff * float(bonuses.get("water", 1.0)) * tech_life_m * tech_global_m
			prod_food += float(prod.get("food", 0.0)) * mult * eff * float(bonuses.get("food", 1.0)) * tech_life_m * tech_global_m
			prod_research += float(prod.get("research", 0.0)) * mult * eff * float(bonuses.get("research", 1.0)) * tech_res_m * tech_global_m
			cons_water += float(cons.get("water", 0.0)) * mult
			cons_food += float(cons.get("food", 0.0)) * mult

	# Population upkeep & civic tax
	cons_water += population * 0.20
	cons_food += population * 0.18
	prod_credits += population * 0.45 * tech_cred_m

	var net_credits := prod_credits
	var net_minerals := prod_minerals
	var net_water := prod_water - cons_water
	var net_food := prod_food - cons_food
	var net_research := prod_research

	# Strict Population Cap & Morale logic (NO broken cap bugs!)
	overcrowded = int(floor(population)) > housing_capacity
	var target_morale := 80.0 + morale_bonus_total
	if power_net < 0.0:
		target_morale -= 18.0
	if water <= 1.0 and net_water < 0.0:
		target_morale -= 22.0
	if food <= 1.0 and net_food < 0.0:
		target_morale -= 24.0
	if overcrowded:
		target_morale -= 15.0
	elif housing_capacity > int(population):
		target_morale += 6.0
	target_morale = clampf(target_morale, 15.0, 100.0)

	var pop_rate := 0.0
	if overcrowded:
		# Gracefully reduce overcrowded population back down to housing cap
		pop_rate = -12.0
	elif population < float(housing_capacity) and water > 5.0 and food > 5.0 and power_net >= 0.0:
		pop_rate = (8.0 + float(unlocked_sectors.size()) * 2.5) * (morale / 100.0)
	elif (water <= 0.1 or food <= 0.1) and population > 10.0:
		pop_rate = -5.0

	rates["credits"] = net_credits
	rates["minerals"] = net_minerals
	rates["water"] = net_water
	rates["food"] = net_food
	rates["research"] = net_research
	rates["population"] = pop_rate

	if dt > 0.0:
		var mins := dt / 60.0
		var sim_scale := 4.0
		credits = clampf(credits + net_credits * mins * sim_scale, 0.0, get_storage_cap("credits"))
		minerals = clampf(minerals + net_minerals * mins * sim_scale, 0.0, get_storage_cap("minerals"))
		water = clampf(water + net_water * mins * sim_scale, 0.0, get_storage_cap("water"))
		food = clampf(food + net_food * mins * sim_scale, 0.0, get_storage_cap("food"))
		research = clampf(research + net_research * mins * sim_scale, 0.0, get_storage_cap("research"))
		var max_pop := float(maxi(housing_capacity, 10))
		if not overcrowded:
			population = clampf(population + pop_rate * mins * sim_scale, 8.0, max_pop)
		else:
			population = maxf(max_pop, population + pop_rate * mins * sim_scale)
		morale = lerpf(morale, target_morale, clampf(dt * 0.25, 0.0, 1.0))


# =============================================================================
# BUILDINGS (BUILD / UPGRADE / REPAIR / OVERCLOCK / REMOVE)
# =============================================================================
func can_place_building(pad_id: String, type_id: String) -> Dictionary:
	if SectorData.get_pad(pad_id).is_empty():
		return {"ok": false, "reason": "Invalid build pad"}
	var bmap := get_active_buildings()
	if bmap.has(pad_id):
		return {"ok": false, "reason": "Pad is already occupied"}
	var def := BuildingCatalog.get_def(type_id)
	if def.is_empty() or not bool(def.get("buildable", false)):
		return {"ok": false, "reason": "Cannot construct this facility"}
	var req_tech: String = str(def.get("required_tech", ""))
	if not has_tech(req_tech):
		var td := TechCatalog.get_tech(req_tech)
		return {"ok": false, "reason": "Requires Tech: %s" % str(td.get("name", req_tech))}
	var cost: Dictionary = def["cost"]
	if credits < float(cost.get("credits", 0)):
		return {"ok": false, "reason": "Need %d Credits" % int(cost.get("credits", 0))}
	if minerals < float(cost.get("minerals", 0)):
		return {"ok": false, "reason": "Need %d Minerals" % int(cost.get("minerals", 0))}
	return {"ok": true, "reason": "Ready to construct"}


func place_building(pad_id: String, type_id: String) -> Dictionary:
	var check := can_place_building(pad_id, type_id)
	if not bool(check["ok"]):
		return check
	var def := BuildingCatalog.get_def(type_id)
	var cost: Dictionary = def["cost"]
	credits -= float(cost.get("credits", 0))
	minerals -= float(cost.get("minerals", 0))

	var inst := BuildingInstance.new(pad_id, type_id, 1, BuildingInstance.State.UNDER_CONSTRUCTION)
	get_active_buildings()[pad_id] = inst
	_recalculate_economy(0.0)
	building_placed.emit(active_sector_id, inst)
	state_changed.emit()
	return {"ok": true, "building": inst}


func can_upgrade_building(pad_id: String) -> Dictionary:
	var bmap := get_active_buildings()
	if not bmap.has(pad_id):
		return {"ok": false, "reason": "No facility found"}
	var b: BuildingInstance = bmap[pad_id]
	var max_lvl := get_max_building_level()
	if not b.can_upgrade(max_lvl):
		if b.state == BuildingInstance.State.UNDER_CONSTRUCTION:
			return {"ok": false, "reason": "Still under construction"}
		if b.level >= 3 and max_lvl == 3:
			return {"ok": false, "reason": "Research Quantum Power Grid for Lv 4-5"}
		return {"ok": false, "reason": "Maximum Level 5 reached"}
	var cost := BuildingCatalog.get_upgrade_cost(b.type_id, b.level)
	if credits < float(cost["credits"]):
		return {"ok": false, "reason": "Need %d Credits" % int(cost["credits"])}
	if minerals < float(cost["minerals"]):
		return {"ok": false, "reason": "Need %d Minerals" % int(cost["minerals"])}
	return {"ok": true, "cost": cost}


func upgrade_building(pad_id: String) -> Dictionary:
	var check := can_upgrade_building(pad_id)
	if not bool(check["ok"]):
		return check
	var cost: Dictionary = check["cost"]
	var b: BuildingInstance = get_active_buildings()[pad_id]
	credits -= float(cost["credits"])
	minerals -= float(cost["minerals"])
	b.level += 1
	b.health = 100.0
	_recalculate_economy(0.0)
	building_updated.emit(active_sector_id, b)
	state_changed.emit()
	alert_raised.emit("Facility Upgraded", "%s upgraded to Level %d." % [b.get_display_name(), b.level], "info")
	return {"ok": true, "building": b}


func repair_building(pad_id: String) -> Dictionary:
	var bmap := get_active_buildings()
	if not bmap.has(pad_id):
		return {"ok": false, "reason": "No facility found"}
	var b: BuildingInstance = bmap[pad_id]
	if b.health >= 99.5:
		return {"ok": false, "reason": "Already at full integrity"}
	var cost_m := int(round((100.0 - b.health) * 0.8))
	if minerals < float(cost_m):
		return {"ok": false, "reason": "Need %d Minerals to repair" % cost_m}
	minerals -= float(cost_m)
	b.health = 100.0
	b.state = BuildingInstance.State.OPERATIONAL
	_recalculate_economy(0.0)
	building_updated.emit(active_sector_id, b)
	state_changed.emit()
	return {"ok": true}


func toggle_overclock(pad_id: String) -> bool:
	var bmap := get_active_buildings()
	if not bmap.has(pad_id):
		return false
	var b: BuildingInstance = bmap[pad_id]
	b.overclocked = not b.overclocked
	_recalculate_economy(0.0)
	building_updated.emit(active_sector_id, b)
	state_changed.emit()
	return true


func remove_building(pad_id: String) -> bool:
	var bmap := get_active_buildings()
	if not bmap.has(pad_id):
		return false
	var b: BuildingInstance = bmap[pad_id]
	var def := b.get_def()
	if not bool(def.get("removable", true)):
		return false
	var cost: Dictionary = def["cost"]
	credits = minf(get_storage_cap("credits"), credits + float(cost.get("credits", 0)) * 0.5)
	minerals = minf(get_storage_cap("minerals"), minerals + float(cost.get("minerals", 0)) * 0.5)
	bmap.erase(pad_id)
	_recalculate_economy(0.0)
	building_removed.emit(active_sector_id, pad_id)
	state_changed.emit()
	return true


# =============================================================================
# SECTORS (UNLOCK & SWITCH)
# =============================================================================
func get_highest_citadel_level() -> int:
	var best := 1
	for sid in unlocked_sectors:
		var bmap: Dictionary = sector_buildings.get(sid, {})
		if bmap.has("pad_core"):
			best = maxi(best, (bmap["pad_core"] as BuildingInstance).level)
	return best


func can_unlock_sector(sector_id: String) -> Dictionary:
	if unlocked_sectors.has(sector_id):
		return {"ok": false, "reason": "Already unlocked"}
	var s := SectorData.get_sector(sector_id)
	var req_lvl: int = int(s["required_citadel_level"])
	if get_highest_citadel_level() < req_lvl:
		return {"ok": false, "reason": "Requires Citadel Lv %d" % req_lvl}
	var c: Dictionary = s["unlock_cost"]
	if credits < float(c["credits"]):
		return {"ok": false, "reason": "Need %d Credits" % int(c["credits"])}
	if minerals < float(c["minerals"]):
		return {"ok": false, "reason": "Need %d Minerals" % int(c["minerals"])}
	if research < float(c["research"]):
		return {"ok": false, "reason": "Need %d Research" % int(c["research"])}
	return {"ok": true, "reason": "Ready to expand"}


func unlock_sector(sector_id: String) -> Dictionary:
	var check := can_unlock_sector(sector_id)
	if not bool(check["ok"]):
		return check
	var s := SectorData.get_sector(sector_id)
	var c: Dictionary = s["unlock_cost"]
	credits -= float(c["credits"])
	minerals -= float(c["minerals"])
	research -= float(c["research"])

	unlocked_sectors.append(sector_id)
	sector_buildings[sector_id] = {
		"pad_core": BuildingInstance.new("pad_core", "citadel_core", 1, BuildingInstance.State.OPERATIONAL),
		"pad_e1": BuildingInstance.new("pad_e1", "geothermal_reactor", 1, BuildingInstance.State.OPERATIONAL),
	}
	active_sector_id = sector_id
	_recalculate_economy(0.0)
	sector_changed.emit(sector_id)
	alert_raised.emit("SECTOR CLAIMED", "%s (%s) is now under your command!" % [s["code"], s["name"]], "success")
	state_changed.emit()
	return {"ok": true}


func switch_sector(sector_id: String) -> bool:
	if not unlocked_sectors.has(sector_id):
		return false
	if active_sector_id == sector_id:
		return true
	active_sector_id = sector_id
	sector_changed.emit(sector_id)
	state_changed.emit()
	return true


# =============================================================================
# RESEARCH & DEVELOPMENT
# =============================================================================
func can_research_tech(tech_id: String) -> Dictionary:
	if unlocked_techs.has(tech_id):
		return {"ok": false, "reason": "Researched"}
	var t := TechCatalog.get_tech(tech_id)
	if t.is_empty():
		return {"ok": false, "reason": "Unknown tech"}
	var prereq: String = str(t.get("prereq", ""))
	if not prereq.is_empty() and not unlocked_techs.has(prereq):
		var pt := TechCatalog.get_tech(prereq)
		return {"ok": false, "reason": "Requires %s" % str(pt.get("name", prereq))}
	var c: Dictionary = t["cost"]
	if research < float(c["research"]):
		return {"ok": false, "reason": "Need %d Research" % int(c["research"])}
	if credits < float(c["credits"]):
		return {"ok": false, "reason": "Need %d Credits" % int(c["credits"])}
	return {"ok": true, "reason": "Ready to research"}


func unlock_tech(tech_id: String) -> Dictionary:
	var check := can_research_tech(tech_id)
	if not bool(check["ok"]):
		return check
	var t := TechCatalog.get_tech(tech_id)
	var c: Dictionary = t["cost"]
	research -= float(c["research"])
	credits -= float(c["credits"])
	unlocked_techs.append(tech_id)
	_recalculate_economy(0.0)
	alert_raised.emit("TECH UNLOCKED", "%s is now active empire-wide!" % str(t["name"]), "success")
	state_changed.emit()
	return {"ok": true}


func count_affordable_techs() -> int:
	var cnt := 0
	for t in TechCatalog.TECHS:
		if bool(can_research_tech(str(t["id"]))["ok"]):
			cnt += 1
	return cnt


# =============================================================================
# COVERT OPERATIONS
# =============================================================================
func get_op_success_chance(op: Dictionary) -> float:
	var base := float(op["base_success"])
	var def_bonus := minf(12.0, defense_rating * 0.05)
	return clampf(base + ops_success_bonus + def_bonus, 25.0, 96.0)


func start_operation(op_id: String) -> Dictionary:
	if not active_op.is_empty():
		return {"ok": false, "reason": "An operation is already in progress"}
	var op := {}
	for item in OpsAndEventsCatalog.OPERATIONS:
		if item["id"] == op_id:
			op = item
			break
	if op.is_empty():
		return {"ok": false, "reason": "Operation not found"}
	var cost := float(op["cost_credits"])
	if credits < cost:
		return {"ok": false, "reason": "Need %d Credits" % int(cost)}
	credits -= cost
	var speed_mult := maxf(0.55, 1.0 - ops_success_bonus * 0.008)
	var dur := float(op["duration"]) * speed_mult
	active_op = {
		"id": op["id"],
		"name": op["name"],
		"duration": dur,
		"remaining": dur,
		"success_chance": get_op_success_chance(op),
		"rewards": op["rewards"].duplicate(true),
		"threat_gain": float(op.get("threat_gain", 8.0)),
	}
	alert_raised.emit("TEAM DEPLOYED", "%s underway (%ds)." % [op["name"], int(round(dur))], "info")
	state_changed.emit()
	return {"ok": true}


func _resolve_active_operation() -> void:
	var op := active_op.duplicate(true)
	active_op.clear()
	var roll := _rng.randf_range(0.0, 100.0)
	var success := roll <= float(op["success_chance"])
	var rmult := 1.35 if has_tech("stealth_operatives") else 1.0
	if success:
		ops_completed_count += 1
		var rw: Dictionary = op["rewards"]
		var gc := float(rw.get("credits", 0)) * rmult
		var gm := float(rw.get("minerals", 0)) * rmult
		var gr := float(rw.get("research", 0)) * rmult
		credits = minf(get_storage_cap("credits"), credits + gc)
		minerals = minf(get_storage_cap("minerals"), minerals + gm)
		research = minf(get_storage_cap("research"), research + gr)
		if rw.has("threat_reduce"):
			threat_level = maxf(0.0, threat_level - float(rw["threat_reduce"]))
		else:
			threat_level = minf(98.0, threat_level + float(op["threat_gain"]))
		alert_raised.emit("OP SUCCESS: %s" % str(op["name"]), "+%d Cr | +%d Min | +%d Res" % [int(gc), int(gm), int(gr)], "success")
	else:
		threat_level = minf(100.0, threat_level + float(op["threat_gain"]) * 1.4)
		alert_raised.emit("OP COMPROMISED", "%s failed — operatives retreated under fire." % str(op["name"]), "danger")


# =============================================================================
# LIVE THREAT & RIVAL FACTION RAIDS
# =============================================================================
func _start_raid() -> void:
	raid_active = true
	raid_timer = 11.0
	var factions := ["IRON SYNDICATE", "HOLLOW CARTEL", "ABYSSAL SWARM"]
	raid_faction = factions[_rng.randi() % factions.size()]
	var sdata := SectorData.get_sector(active_sector_id)
	raid_strength = (55.0 + float(unlocked_sectors.size()) * 32.0 + float(raids_repelled_count) * 18.0) * float(sdata["threat_mult"])
	var info := {
		"faction": raid_faction,
		"strength": int(round(raid_strength)),
		"defense": int(round(defense_rating)),
		"duration": raid_timer,
	}
	raid_started.emit(info)
	alert_raised.emit("RAID ALERT: %s" % raid_faction, "Hostile drones incoming! Strength %d vs Defense %d." % [int(round(raid_strength)), int(round(defense_rating))], "danger")


func trigger_preemptive_defense_boost() -> Dictionary:
	if not raid_active:
		return {"ok": false, "reason": "No raid active"}
	if credits < 150.0:
		return {"ok": false, "reason": "Need 150 Credits for Emergency Overcharge"}
	credits -= 150.0
	raid_strength = maxf(10.0, raid_strength * 0.68)
	alert_raised.emit("TURRETS OVERCHARGED", "Incoming raid strength cut by 32%!", "info")
	state_changed.emit()
	return {"ok": true}


func _resolve_raid() -> void:
	raid_active = false
	threat_level = 15.0
	var won := defense_rating >= raid_strength * 0.85
	var result := {"won": won, "faction": raid_faction}
	if won:
		raids_repelled_count += 1
		var loot_c := int(round(220.0 + raid_strength * 2.4))
		var loot_r := int(round(35.0 + raid_strength * 0.45))
		credits = minf(get_storage_cap("credits"), credits + float(loot_c))
		research = minf(get_storage_cap("research"), research + float(loot_r))
		result["loot_credits"] = loot_c
		result["loot_research"] = loot_r
		alert_raised.emit("RAID REPELLED!", "%s destroyed! Salvaged +%d Cr & +%d Res." % [raid_faction, loot_c, loot_r], "success")
	else:
		# Apply moderate damage to 2 buildings in active sector
		var bmap := get_active_buildings()
		var keys := bmap.keys()
		keys.shuffle()
		var hit_count := mini(2, keys.size())
		for i in range(hit_count):
			var b: BuildingInstance = bmap[keys[i]]
			b.health = maxf(30.0, b.health - 38.0)
			building_updated.emit(active_sector_id, b)
		var stolen := minf(credits * 0.18, 450.0)
		credits -= stolen
		morale = maxf(20.0, morale - 10.0)
		result["stolen_credits"] = int(stolen)
		alert_raised.emit("SECTOR BREACHED!", "%s raided %d Cr and damaged %d facilities. Build Aegis Turrets!" % [raid_faction, int(stolen), hit_count], "danger")
	raid_resolved.emit(result)
	state_changed.emit()


# =============================================================================
# DYNAMIC CHOICE EVENTS
# =============================================================================
func _trigger_random_event() -> void:
	var idx := _rng.randi() % OpsAndEventsCatalog.EVENTS.size()
	pending_event = OpsAndEventsCatalog.EVENTS[idx].duplicate(true)
	event_triggered.emit(pending_event)
	state_changed.emit()


func resolve_event_choice(choice_idx: int) -> Dictionary:
	if pending_event.is_empty():
		return {"ok": false, "reason": "No pending event"}
	var choices: Array = pending_event["choices"]
	if choice_idx < 0 or choice_idx >= choices.size():
		return {"ok": false, "reason": "Invalid choice"}
	var ch: Dictionary = choices[choice_idx]
	if ch.has("cost_credits") and credits < float(ch["cost_credits"]):
		return {"ok": false, "reason": "Not enough Credits"}
	if ch.has("cost_minerals") and minerals < float(ch["cost_minerals"]):
		return {"ok": false, "reason": "Not enough Minerals"}

	var eff: Dictionary = ch["effects"]
	credits = clampf(credits + float(eff.get("credits", 0)), 0.0, get_storage_cap("credits"))
	minerals = clampf(minerals + float(eff.get("minerals", 0)), 0.0, get_storage_cap("minerals"))
	water = clampf(water + float(eff.get("water", 0)), 0.0, get_storage_cap("water"))
	food = clampf(food + float(eff.get("food", 0)), 0.0, get_storage_cap("food"))
	research = clampf(research + float(eff.get("research", 0)), 0.0, get_storage_cap("research"))
	morale = clampf(morale + float(eff.get("morale", 0)), 15.0, 100.0)
	threat_level = clampf(threat_level + float(eff.get("threat", 0)), 0.0, 99.0)
	if eff.has("pop"):
		population = clampf(population + float(eff["pop"]), 8.0, float(maxi(housing_capacity, 10)))

	var evt_title := str(pending_event["title"])
	pending_event.clear()
	_recalculate_economy(0.0)
	alert_raised.emit("DIRECTIVE EXECUTED", evt_title, "info")
	state_changed.emit()
	return {"ok": true}


# =============================================================================
# 10-STAGE CAMPAIGN PROGRESSION (ZERO DEAD-ENDS!)
# =============================================================================
func count_total_buildings_of_type(type_id: String) -> int:
	var total := 0
	for sid in unlocked_sectors:
		var bmap: Dictionary = sector_buildings.get(sid, {})
		for pad_id in bmap:
			var b: BuildingInstance = bmap[pad_id]
			if b.type_id == type_id and b.is_active():
				total += 1
	return total


func get_current_stage_status() -> Dictionary:
	if current_stage_index >= OpsAndEventsCatalog.CAMPAIGN_STAGES.size():
		return {
			"victory": true,
			"stage": 10,
			"title": "EMPIRE VICTORY — ENDLESS MODE",
			"goal_text": "All 10 Campaign Stages Conquered! Continue expanding your Underground Empire.",
			"progress": 1.0,
			"progress_text": "HEGEMONY ACHIEVED",
			"ready": false,
			"reward": {},
		}

	var st: Dictionary = OpsAndEventsCatalog.CAMPAIGN_STAGES[current_stage_index]
	var progress := 0.0
	var ptext := ""
	var ready := false

	match str(st["type"]):
		"build_type_and_power":
			var cnt := count_total_buildings_of_type(str(st["target_type"]))
			var p_ok := power_net >= 0.0
			ready = cnt >= int(st["target_count"]) and p_ok
			progress = (0.5 if cnt >= 1 else 0.0) + (0.5 if p_ok else 0.0)
			ptext = "Research Nexus: %d/1  |  Power: %s" % [mini(cnt, 1), "OK" if p_ok else "LOW"]
		"tech_count":
			var tgt := int(st["target"])
			var cur := mini(unlocked_techs.size(), tgt)
			ready = unlocked_techs.size() >= tgt
			progress = float(cur) / float(tgt)
			ptext = "Technologies: %d / %d" % [cur, tgt]
		"citadel_and_pop":
			var clvl := get_highest_citadel_level()
			var tc := int(st["target_citadel"])
			var tp := int(st["target_pop"])
			var cp := mini(int(population), tp)
			ready = clvl >= tc and int(population) >= tp
			progress = 0.5 * minf(1.0, float(clvl) / float(tc)) + 0.5 * minf(1.0, float(cp) / float(tp))
			ptext = "Citadel Lv %d/%d  |  Pop %d/%d" % [mini(clvl, tc), tc, cp, tp]
		"ops_completed":
			var has_hq := count_total_buildings_of_type("shadow_ops_hq") >= 1
			var tgt := int(st["target"])
			ready = has_hq and ops_completed_count >= tgt
			progress = (0.5 if has_hq else 0.0) + 0.5 * minf(1.0, float(ops_completed_count) / float(tgt))
			ptext = "Ops HQ: %d/1  |  Ops Done: %d/%d" % [1 if has_hq else 0, mini(ops_completed_count, tgt), tgt]
		"sectors_unlocked":
			var tgt := int(st["target"])
			var cur := mini(unlocked_sectors.size(), tgt)
			ready = unlocked_sectors.size() >= tgt
			progress = float(cur) / float(tgt)
			ptext = "Sectors Controlled: %d / %d" % [cur, tgt]
		"defense_and_raid":
			var td := int(st["target_defense"])
			var tr := int(st["target_raids"])
			var cd := mini(int(round(defense_rating)), td)
			var cr := mini(raids_repelled_count, tr)
			ready = defense_rating >= float(td) and raids_repelled_count >= tr
			progress = 0.5 * minf(1.0, float(cd) / float(td)) + 0.5 * minf(1.0, float(cr) / float(tr))
			ptext = "Defense: %d/%d  |  Raids Repelled: %d/%d" % [cd, td, cr, tr]
		"sectors_and_tech":
			var ts := int(st["target_sectors"])
			var tt := int(st["target_tech"])
			var cs := mini(unlocked_sectors.size(), ts)
			var ct := mini(unlocked_techs.size(), tt)
			ready = unlocked_sectors.size() >= ts and unlocked_techs.size() >= tt
			progress = 0.5 * (float(cs) / float(ts)) + 0.5 * (float(ct) / float(tt))
			ptext = "Sectors: %d/%d  |  Tech: %d/%d" % [cs, ts, ct, tt]
		"sectors_and_pop":
			var ts := int(st["target_sectors"])
			var tp := int(st["target_pop"])
			var cs := mini(unlocked_sectors.size(), ts)
			var cp := mini(int(population), tp)
			ready = unlocked_sectors.size() >= ts and int(population) >= tp
			progress = 0.5 * (float(cs) / float(ts)) + 0.5 * (float(cp) / float(tp))
			ptext = "Sectors: %d/%d  |  Pop: %d/%d" % [cs, ts, cp, tp]
		"has_tech":
			var ok := has_tech(str(st["target_tech"]))
			ready = ok
			progress = 1.0 if ok else 0.0
			ptext = "Singularity: %s" % ("ONLINE" if ok else "LOCKED")

	return {
		"victory": false,
		"stage": int(st["stage"]),
		"title": str(st["title"]),
		"goal_text": str(st["goal_text"]),
		"progress": clampf(progress, 0.0, 1.0),
		"progress_text": ptext,
		"ready": ready,
		"reward": st["reward"],
	}


func _check_campaign_notification() -> void:
	var st := get_current_stage_status()
	if bool(st["ready"]) and _last_notified_stage != current_stage_index:
		_last_notified_stage = current_stage_index
		stage_ready_to_claim.emit(st)
		alert_raised.emit("MILESTONE READY!", "%s complete — tap CLAIM REWARD!" % str(st["title"]), "success")


func claim_current_stage_reward() -> Dictionary:
	var st := get_current_stage_status()
	if not bool(st["ready"]):
		return {"ok": false, "reason": "Objective not yet complete"}
	var rw: Dictionary = st["reward"]
	credits = minf(get_storage_cap("credits"), credits + float(rw.get("credits", 0)))
	minerals = minf(get_storage_cap("minerals"), minerals + float(rw.get("minerals", 0)))
	research = minf(get_storage_cap("research"), research + float(rw.get("research", 0)))
	current_stage_index += 1
	if current_stage_index >= OpsAndEventsCatalog.CAMPAIGN_STAGES.size():
		victory_achieved = true
		alert_raised.emit("EMPIRE VICTORY!", "You conquered all 10 Stages of GRIDLOCK! Endless Mode active.", "success")
	else:
		alert_raised.emit("REWARD CLAIMED!", "Advanced to Stage %d!" % (current_stage_index + 1), "success")
	state_changed.emit()
	return {"ok": true}


# =============================================================================
# SAVE / LOAD (SCHEMA v2)
# =============================================================================
func to_dict() -> Dictionary:
	var sb_dict := {}
	for sid in sector_buildings:
		var arr: Array[Dictionary] = []
		var bmap: Dictionary = sector_buildings[sid]
		for pid in bmap:
			arr.append((bmap[pid] as BuildingInstance).to_dict())
		sb_dict[sid] = arr

	return {
		"schema_version": SCHEMA_VERSION,
		"saved_at_unix": Time.get_unix_time_from_system(),
		"day": day,
		"hour": hour,
		"sim_speed": sim_speed,
		"credits": credits,
		"minerals": minerals,
		"water": water,
		"food": food,
		"research": research,
		"population": population,
		"morale": morale,
		"threat_level": threat_level,
		"raids_repelled_count": raids_repelled_count,
		"ops_completed_count": ops_completed_count,
		"active_sector_id": active_sector_id,
		"unlocked_sectors": unlocked_sectors,
		"unlocked_techs": unlocked_techs,
		"current_stage_index": current_stage_index,
		"victory_achieved": victory_achieved,
		"sector_buildings": sb_dict,
	}


func from_dict(data: Dictionary) -> bool:
	if data.is_empty() or int(data.get("schema_version", 1)) < SCHEMA_VERSION:
		reset_new_campaign()
		return false

	day = int(data.get("day", 1))
	hour = float(data.get("hour", 6.0))
	sim_speed = int(data.get("sim_speed", 1))
	credits = float(data.get("credits", 850.0))
	minerals = float(data.get("minerals", 420.0))
	water = float(data.get("water", 240.0))
	food = float(data.get("food", 220.0))
	research = float(data.get("research", 35.0))
	population = float(data.get("population", 65.0))
	morale = float(data.get("morale", 90.0))
	threat_level = float(data.get("threat_level", 12.0))
	raids_repelled_count = int(data.get("raids_repelled_count", 0))
	ops_completed_count = int(data.get("ops_completed_count", 0))
	active_sector_id = str(data.get("active_sector_id", "sector_01_foundry"))
	current_stage_index = int(data.get("current_stage_index", 0))
	victory_achieved = bool(data.get("victory_achieved", false))

	unlocked_sectors.clear()
	for s in data.get("unlocked_sectors", ["sector_01_foundry"]):
		unlocked_sectors.append(str(s))

	unlocked_techs.clear()
	for t in data.get("unlocked_techs", []):
		unlocked_techs.append(str(t))

	sector_buildings.clear()
	var sb_raw: Dictionary = data.get("sector_buildings", {})
	for sid in sb_raw:
		var bmap := {}
		for item in sb_raw[sid]:
			if item is Dictionary:
				var inst := BuildingInstance.from_dict(item)
				if not inst.pad_id.is_empty():
					bmap[inst.pad_id] = inst
		sector_buildings[str(sid)] = bmap

	if sector_buildings.is_empty():
		reset_new_campaign()
		return false

	_recalculate_economy(0.0)
	state_changed.emit()
	return true
