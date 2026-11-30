extends Node
class_name WildbloodSaveManager

const SAVE_PATH: String = "user://wildblood_save.json"

static func save_data(data: Dictionary) -> bool:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("WILDBOOD: Could not open save file for writing.")
		return false
	file.store_string(JSON.stringify(data))
	file.close()
	return true

static func load_data() -> Dictionary:
	if not FileAccess.file_exists(SAVE_PATH):
		return {}
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		push_warning("WILDBOOD: Could not open save file for reading.")
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if parsed is Dictionary:
		return parsed
	push_warning("WILDBOOD: Save file is invalid JSON or has an unexpected root type.")
	return {}
