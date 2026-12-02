class_name BuildingInstance
extends RefCounted

enum State {
	UNDER_CONSTRUCTION,
	OPERATIONAL,
	LOW_POWER,
	DAMAGED,
}

var pad_id: String = ""
var type_id: String = ""
var level: int = 1
var state: int = State.OPERATIONAL
var construction_progress: float = 1.0
var health: float = 100.0
var efficiency: float = 1.0
var overclocked: bool = false


func _init(p_pad_id: String = "", p_type_id: String = "", p_level: int = 1, p_state: int = State.OPERATIONAL) -> void:
	pad_id = p_pad_id
	type_id = p_type_id
	level = p_level
	state = p_state
	construction_progress = 0.0 if state == State.UNDER_CONSTRUCTION else 1.0


func get_def() -> Dictionary:
	return BuildingCatalog.get_def(type_id)


func get_display_name() -> String:
	var d := get_def()
	return str(d.get("name", type_id))


func get_state_label() -> String:
	if state == State.UNDER_CONSTRUCTION:
		return "CONSTRUCTING (%d%%)" % int(round(construction_progress * 100.0))
	if health < 99.0:
		return "DAMAGED (%d%% HP)" % int(round(health))
	if state == State.LOW_POWER:
		return "LOW POWER"
	if overclocked:
		return "OVERCLOCKED"
	return "ONLINE"


func is_active() -> bool:
	return state != State.UNDER_CONSTRUCTION


func can_upgrade(max_allowed_level: int = 3) -> bool:
	var d := get_def()
	var max_lvl: int = mini(int(d.get("max_level", 5)), max_allowed_level)
	return state != State.UNDER_CONSTRUCTION and level < max_lvl


func to_dict() -> Dictionary:
	return {
		"pad_id": pad_id,
		"type_id": type_id,
		"level": level,
		"state": state,
		"construction_progress": construction_progress,
		"health": health,
		"efficiency": efficiency,
		"overclocked": overclocked,
	}


static func from_dict(data: Dictionary) -> BuildingInstance:
	var b := BuildingInstance.new(
		str(data.get("pad_id", "")),
		str(data.get("type_id", "")),
		int(data.get("level", 1)),
		int(data.get("state", State.OPERATIONAL))
	)
	b.construction_progress = float(data.get("construction_progress", 1.0))
	b.health = float(data.get("health", 100.0))
	b.efficiency = float(data.get("efficiency", 1.0))
	b.overclocked = bool(data.get("overclocked", false))
	return b
