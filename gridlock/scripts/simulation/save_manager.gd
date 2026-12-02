class_name SaveManager
extends RefCounted

const SAVE_DIR := "user://saves"
const AUTOSAVE_SLOT := "autosave"
const MANUAL_SLOT := "manual_slot"


static func _ensure_dir() -> void:
	if not DirAccess.dir_exists_absolute(SAVE_DIR):
		DirAccess.make_dir_recursive_absolute(SAVE_DIR)


static func get_slot_path(slot_name: String) -> String:
	return "%s/%s.json" % [SAVE_DIR, slot_name]


static func save_game(sim: CitySimulation, slot_name: String = AUTOSAVE_SLOT) -> bool:
	_ensure_dir()
	var path := get_slot_path(slot_name)
	var payload := JSON.stringify(sim.to_dict(), "\t")
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_error("SaveManager: Failed to open %s for writing." % path)
		return false
	f.store_string(payload)
	f.flush()
	f.close()
	return true


static func load_game(sim: CitySimulation, slot_name: String = AUTOSAVE_SLOT) -> bool:
	var path := get_slot_path(slot_name)
	if not FileAccess.file_exists(path):
		return false
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	var raw := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(raw)
	if parsed is Dictionary:
		return sim.from_dict(parsed)
	return false


static func has_save(slot_name: String = AUTOSAVE_SLOT) -> bool:
	return FileAccess.file_exists(get_slot_path(slot_name))


static func get_slot_summary(slot_name: String) -> String:
	var path := get_slot_path(slot_name)
	if not FileAccess.file_exists(path):
		return "Empty Slot"
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return "Unreadable"
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary:
		var d := int(parsed.get("day", 1))
		var pop := int(parsed.get("population", 0))
		var cr := int(parsed.get("credits", 0))
		return "Day %d  |  Pop %d  |  %d CR" % [d, pop, cr]
	return "Corrupted"
