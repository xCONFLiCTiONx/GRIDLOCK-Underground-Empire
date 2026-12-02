extends Node

## Autoload GameState coordinator for GRIDLOCK 2.0 — Underground Empire.

signal selection_changed(pad_id: String)
signal build_mode_changed(active: bool, building_type: String, target_pad_id: String)
signal quality_changed(profile: String)
signal world_reloaded()

const QUALITY_LOW := "LOW"
const QUALITY_MEDIUM := "MEDIUM"
const QUALITY_HIGH := "HIGH"

var sim: CitySimulation = CitySimulation.new()
var selected_pad_id: String = ""
var build_mode_active: bool = false
var build_type_id: String = ""
var build_preview_pad_id: String = ""
var quality_profile: String = QUALITY_HIGH

var _autosave_timer: float = 0.0
const AUTOSAVE_INTERVAL := 25.0


func _ready() -> void:
	if SaveManager.has_save(SaveManager.AUTOSAVE_SLOT):
		if not SaveManager.load_game(sim, SaveManager.AUTOSAVE_SLOT):
			sim.reset_new_campaign()
	else:
		sim.reset_new_campaign()


func _process(delta: float) -> void:
	sim.step(delta)
	_autosave_timer += delta
	if _autosave_timer >= AUTOSAVE_INTERVAL:
		_autosave_timer = 0.0
		SaveManager.save_game(sim, SaveManager.AUTOSAVE_SLOT)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_CLOSE_REQUEST:
		SaveManager.save_game(sim, SaveManager.AUTOSAVE_SLOT)


func select_pad(pad_id: String) -> void:
	if pad_id.is_empty():
		selected_pad_id = ""
		selection_changed.emit("")
		return
	var bmap := sim.get_active_buildings()
	if bmap.has(pad_id):
		cancel_build_mode()
		selected_pad_id = pad_id
		selection_changed.emit(pad_id)
	else:
		selected_pad_id = ""
		selection_changed.emit("")
		if not build_mode_active:
			build_type_id = BuildingCatalog.BUILD_MENU_ORDER[0]
		build_mode_active = true
		build_preview_pad_id = pad_id
		build_mode_changed.emit(true, build_type_id, build_preview_pad_id)


func enter_build_mode(type_id: String, pad_id: String = "") -> void:
	selected_pad_id = ""
	selection_changed.emit("")
	build_mode_active = true
	build_type_id = type_id
	var bmap := sim.get_active_buildings()
	if not pad_id.is_empty():
		build_preview_pad_id = pad_id
	elif build_preview_pad_id.is_empty() or bmap.has(build_preview_pad_id):
		build_preview_pad_id = _find_first_empty_pad()
	build_mode_changed.emit(true, build_type_id, build_preview_pad_id)


func set_build_preview_pad(pad_id: String) -> void:
	if not build_mode_active:
		return
	build_preview_pad_id = pad_id
	build_mode_changed.emit(true, build_type_id, build_preview_pad_id)


func confirm_build() -> Dictionary:
	if not build_mode_active or build_preview_pad_id.is_empty() or build_type_id.is_empty():
		return {"ok": false, "reason": "Select an empty build pad first"}
	var res := sim.place_building(build_preview_pad_id, build_type_id)
	if bool(res.get("ok", false)):
		var placed_pad := build_preview_pad_id
		cancel_build_mode()
		selected_pad_id = placed_pad
		selection_changed.emit(placed_pad)
		SaveManager.save_game(sim, SaveManager.AUTOSAVE_SLOT)
	return res


func cancel_build_mode() -> void:
	if build_mode_active or not build_preview_pad_id.is_empty():
		build_mode_active = false
		build_preview_pad_id = ""
		build_mode_changed.emit(false, "", "")


func switch_sector(sector_id: String) -> bool:
	cancel_build_mode()
	selected_pad_id = ""
	selection_changed.emit("")
	var ok := sim.switch_sector(sector_id)
	if ok:
		SaveManager.save_game(sim, SaveManager.AUTOSAVE_SLOT)
	return ok


func set_quality_profile(profile: String) -> void:
	quality_profile = profile
	quality_changed.emit(profile)


func start_new_campaign() -> void:
	cancel_build_mode()
	selected_pad_id = ""
	selection_changed.emit("")
	sim.reset_new_campaign()
	SaveManager.save_game(sim, SaveManager.AUTOSAVE_SLOT)
	world_reloaded.emit()


func load_slot(slot_name: String) -> bool:
	cancel_build_mode()
	selected_pad_id = ""
	selection_changed.emit("")
	var ok := SaveManager.load_game(sim, slot_name)
	if ok:
		world_reloaded.emit()
	return ok


func _find_first_empty_pad() -> String:
	var bmap := sim.get_active_buildings()
	for p in SectorData.PADS:
		var pid: String = p["id"]
		if not bmap.has(pid):
			return pid
	return ""
