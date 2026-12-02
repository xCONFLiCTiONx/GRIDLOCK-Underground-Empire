class_name CitySimulation
extends RefCounted

## Deterministic simulation engine for GRIDLOCK — Underground Empire.
## Completely decoupled from 3D rendering and UI.

signal state_changed()
signal building_placed(building: BuildingInstance)
signal building_updated(building: BuildingInstance)
signal building_removed(pad_id: String)
signal alert_raised(title: String, message: String, severity: String)
signal objective_completed(objective_title: String)

const SCHEMA_VERSION := 1
const TICK_INTERVAL := 0.5 # Simulation ticks twice per second at 1x speed

# Resource stocks
var credits: float = 650.0
var minerals: float = 320.0
var water: float = 180.0
var food: float = 160.0
var population: float = 64.0

# Caps
var storage_cap: Dictionary = {
	"credits": 50000.0,
	"minerals": 2500.0,
	"water": 1200.0,
	"food": 1200.0,
}

# Power grid & civic metrics
var power_produced: float = 0.0
var power_consumed: float = 0.0
var power_net: float = 0.0
var housing_capacity: int = 0
var morale: float = 88.0
var grid_efficiency: float = 1.0

# Net rates per minute (for clear HUD display)
var rates: Dictionary = {
	"credits": 0.0,
	"minerals": 0.0,
	"water": 0.0,
	"food": 0.0,
	"population": 0.0,
}

# Time & speed
var day: int = 1
var hour: float = 6.0
var sim_speed: int = 1 # 0=paused, 1=1x, 2=2x, 3=3x
var _tick_accum: float = 0.0

# Placed buildings keyed by pad_id
var buildings: Dictionary = {}

# Phase 1 Campaign Objective
var objective_complete: bool = false
const TARGET_POPULATION := 120
const TARGET_COMMAND_LEVEL := 2


func reset_new_campaign() -> void:
	credits = 650.0
	minerals = 320.0
	water = 180.0
	food = 160.0
	population = 64.0
	day = 1
	hour = 6.0
	sim_speed = 1
	morale = 88.0
	objective_complete = false
	buildings.clear()

	for init_b in SectorData.INITIAL_BUILDINGS:
		var inst := BuildingInstance.new(
			str(init_b["pad_id"]),
			str(init_b["type_id"]),
			int(init_b["level"]),
			BuildingInstance.State.OPERATIONAL
		)
		buildings[inst.pad_id] = inst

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
	# Advance in-game clock (1 game hour every 6 real seconds at 1x)
	hour += dt / 6.0
	if hour >= 24.0:
		hour -= 24.0
		day += 1

	# Advance building construction
	for pad_id in buildings:
		var b: BuildingInstance = buildings[pad_id]
		if b.state == BuildingInstance.State.UNDER_CONSTRUCTION:
			var def := b.get_def()
			var build_time: float = maxf(0.5, float(def.get("build_time", 4.0)))
			b.construction_progress = minf(1.0, b.construction_progress + dt / build_time)
			if b.construction_progress >= 1.0:
				b.state = BuildingInstance.State.OPERATIONAL
				building_updated.emit(b)
				alert_raised.emit(
					"Construction Complete",
					"%s is now online." % b.get_display_name(),
					"info"
				)

	_recalculate_economy(dt)
	_check_objective()
	state_changed.emit()


func _recalculate_economy(dt: float) -> void:
	power_produced = 0.0
	power_consumed = 0.0
	housing_capacity = 0

	# Pass 1: Power balance & housing capacity
	for pad_id in buildings:
		var b: BuildingInstance = buildings[pad_id]
		if b.state == BuildingInstance.State.UNDER_CONSTRUCTION:
			continue
		var def := b.get_def()
		var mult := BuildingCatalog.get_level_multiplier(b.level)
		power_produced += float(def.get("power_output", 0.0)) * mult
		power_consumed += float(def.get("power_demand", 0.0)) * (1.0 + 0.35 * float(b.level - 1))
		housing_capacity += int(round(float(def.get("housing", 0)) * mult))

	power_net = power_produced - power_consumed
	if power_consumed <= 0.0 or power_produced >= power_consumed:
		grid_efficiency = 1.0
	else:
		grid_efficiency = clampf(power_produced / maxf(1.0, power_consumed), 0.35, 1.0)

	# Pass 2: Production & consumption per minute
	var prod_credits := 0.0
	var prod_minerals := 0.0
	var prod_water := 0.0
	var prod_food := 0.0
	var cons_water := 0.0
	var cons_food := 0.0

	for pad_id in buildings:
		var b: BuildingInstance = buildings[pad_id]
		if b.state == BuildingInstance.State.UNDER_CONSTRUCTION:
			continue
		var def := b.get_def()
		var mult := BuildingCatalog.get_level_multiplier(b.level)
		var needs_power := float(def.get("power_demand", 0.0)) > 0.0
		var eff := grid_efficiency if needs_power else 1.0
		b.efficiency = eff

		var prev_state := b.state
		if needs_power and grid_efficiency < 0.99:
			b.state = BuildingInstance.State.LOW_POWER
		elif b.state == BuildingInstance.State.LOW_POWER:
			b.state = BuildingInstance.State.OPERATIONAL
		if prev_state != b.state:
			building_updated.emit(b)

		var prod: Dictionary = def["production"]
		var cons: Dictionary = def["consumption"]
		prod_credits += float(prod.get("credits", 0.0)) * mult * eff
		prod_minerals += float(prod.get("minerals", 0.0)) * mult * eff
		prod_water += float(prod.get("water", 0.0)) * mult * eff
		prod_food += float(prod.get("food", 0.0)) * mult * eff
		cons_water += float(cons.get("water", 0.0)) * mult
		cons_food += float(cons.get("food", 0.0)) * mult

	# Population upkeep (per minute)
	cons_water += population * 0.24
	cons_food += population * 0.22
	# Citizens generate modest civic tax credits
	prod_credits += population * 0.35

	var net_credits := prod_credits
	var net_minerals := prod_minerals
	var net_water := prod_water - cons_water
	var net_food := prod_food - cons_food

	# Morale & population growth
	var target_morale := 82.0
	if power_net < 0.0:
		target_morale -= 18.0
	if water <= 1.0 and net_water < 0.0:
		target_morale -= 22.0
	if food <= 1.0 and net_food < 0.0:
		target_morale -= 25.0
	if housing_capacity > int(population):
		target_morale += 10.0
	target_morale = clampf(target_morale, 15.0, 100.0)

	var pop_rate := 0.0
	if population < float(housing_capacity) and water > 5.0 and food > 5.0 and power_net >= 0.0:
		pop_rate = 6.5 * (morale / 100.0)
	elif (water <= 0.1 or food <= 0.1) and population > 12.0:
		pop_rate = -4.0

	rates["credits"] = net_credits
	rates["minerals"] = net_minerals
	rates["water"] = net_water
	rates["food"] = net_food
	rates["population"] = pop_rate

	if dt > 0.0:
		var mins := dt / 60.0
		# Accelerate economy slightly so the player feels crisp feedback in a 2-5 min session
		var sim_scale := 3.5
		credits = clampf(credits + net_credits * mins * sim_scale, 0.0, storage_cap["credits"])
		minerals = clampf(minerals + net_minerals * mins * sim_scale, 0.0, storage_cap["minerals"])
		water = clampf(water + net_water * mins * sim_scale, 0.0, storage_cap["water"])
		food = clampf(food + net_food * mins * sim_scale, 0.0, storage_cap["food"])
		population = clampf(population + pop_rate * mins * sim_scale, 8.0, float(max(housing_capacity, 20)))
		morale = lerpf(morale, target_morale, clampf(dt * 0.25, 0.0, 1.0))


func can_place_building(pad_id: String, type_id: String) -> Dictionary:
	if SectorData.get_pad(pad_id).is_empty():
		return {"ok": false, "reason": "Invalid build pad"}
	if buildings.has(pad_id):
		return {"ok": false, "reason": "Pad is already occupied"}
	var def := BuildingCatalog.get_def(type_id)
	if def.is_empty() or not bool(def.get("buildable", false)):
		return {"ok": false, "reason": "Building cannot be constructed here"}
	var cost: Dictionary = def["cost"]
	var need_c: int = int(cost.get("credits", 0))
	var need_m: int = int(cost.get("minerals", 0))
	if credits < float(need_c):
		return {"ok": false, "reason": "Need %d Credits" % need_c}
	if minerals < float(need_m):
		return {"ok": false, "reason": "Need %d Minerals" % need_m}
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
	buildings[pad_id] = inst
	_recalculate_economy(0.0)
	building_placed.emit(inst)
	state_changed.emit()
	return {"ok": true, "building": inst}


func can_upgrade_building(pad_id: String) -> Dictionary:
	if not buildings.has(pad_id):
		return {"ok": false, "reason": "No building found"}
	var b: BuildingInstance = buildings[pad_id]
	if not b.can_upgrade():
		return {"ok": false, "reason": "Maximum level reached" if b.state != BuildingInstance.State.UNDER_CONSTRUCTION else "Still under construction"}
	var cost := BuildingCatalog.get_upgrade_cost(b.type_id, b.level)
	if credits < float(cost["credits"]):
		return {"ok": false, "reason": "Need %d Credits" % cost["credits"]}
	if minerals < float(cost["minerals"]):
		return {"ok": false, "reason": "Need %d Minerals" % cost["minerals"]}
	return {"ok": true, "cost": cost}


func upgrade_building(pad_id: String) -> Dictionary:
	var check := can_upgrade_building(pad_id)
	if not bool(check["ok"]):
		return check
	var cost: Dictionary = check["cost"]
	var b: BuildingInstance = buildings[pad_id]
	credits -= float(cost["credits"])
	minerals -= float(cost["minerals"])
	b.level += 1
	_recalculate_economy(0.0)
	_check_objective()
	building_updated.emit(b)
	state_changed.emit()
	alert_raised.emit(
		"Facility Upgraded",
		"%s upgraded to Level %d." % [b.get_display_name(), b.level],
		"info"
	)
	return {"ok": true, "building": b}


func remove_building(pad_id: String) -> bool:
	if not buildings.has(pad_id):
		return false
	var b: BuildingInstance = buildings[pad_id]
	var def := b.get_def()
	if not bool(def.get("removable", true)):
		return false
	# Refund 50% of base cost
	var cost: Dictionary = def["cost"]
	credits = minf(storage_cap["credits"], credits + float(cost.get("credits", 0)) * 0.5)
	minerals = minf(storage_cap["minerals"], minerals + float(cost.get("minerals", 0)) * 0.5)
	buildings.erase(pad_id)
	_recalculate_economy(0.0)
	building_removed.emit(pad_id)
	state_changed.emit()
	return true


func get_command_level() -> int:
	if buildings.has("pad_core"):
		return (buildings["pad_core"] as BuildingInstance).level
	return 1


func get_objective_status() -> Dictionary:
	var surplus_ok := power_net >= 0.0 and float(rates["water"]) >= 0.0 and float(rates["food"]) >= 0.0
	var pop_ok := int(population) >= TARGET_POPULATION
	var cmd_ok := get_command_level() >= TARGET_COMMAND_LEVEL
	return {
		"title": "Stabilize Sector 01 — The Foundry",
		"surplus_ok": surplus_ok,
		"pop_current": int(population),
		"pop_target": TARGET_POPULATION,
		"pop_ok": pop_ok,
		"cmd_level": get_command_level(),
		"cmd_target": TARGET_COMMAND_LEVEL,
		"cmd_ok": cmd_ok,
		"completed": objective_complete,
	}


func _check_objective() -> void:
	if objective_complete:
		return
	var st := get_objective_status()
	if bool(st["surplus_ok"]) and bool(st["pop_ok"]) and bool(st["cmd_ok"]):
		objective_complete = true
		objective_completed.emit(str(st["title"]))
		alert_raised.emit(
			"SECTOR STABILIZED",
			"The Foundry is self-sustaining! Sector 02 — The Reservoir is ready for future expansion.",
			"success"
		)


func to_dict() -> Dictionary:
	var b_list: Array[Dictionary] = []
	for pad_id in buildings:
		b_list.append((buildings[pad_id] as BuildingInstance).to_dict())
	return {
		"schema_version": SCHEMA_VERSION,
		"saved_at_unix": Time.get_unix_time_from_system(),
		"sector_id": SectorData.SECTOR_ID,
		"day": day,
		"hour": hour,
		"sim_speed": sim_speed,
		"credits": credits,
		"minerals": minerals,
		"water": water,
		"food": food,
		"population": population,
		"morale": morale,
		"objective_complete": objective_complete,
		"buildings": b_list,
	}


func from_dict(data: Dictionary) -> bool:
	if data.is_empty():
		return false
	day = int(data.get("day", 1))
	hour = float(data.get("hour", 6.0))
	sim_speed = int(data.get("sim_speed", 1))
	credits = float(data.get("credits", 650.0))
	minerals = float(data.get("minerals", 320.0))
	water = float(data.get("water", 180.0))
	food = float(data.get("food", 160.0))
	population = float(data.get("population", 64.0))
	morale = float(data.get("morale", 88.0))
	objective_complete = bool(data.get("objective_complete", false))

	buildings.clear()
	var b_list: Array = data.get("buildings", [])
	for item in b_list:
		if item is Dictionary:
			var inst := BuildingInstance.from_dict(item)
			if not inst.pad_id.is_empty():
				buildings[inst.pad_id] = inst

	if buildings.is_empty():
		reset_new_campaign()
		return false

	_recalculate_economy(0.0)
	state_changed.emit()
	return true
