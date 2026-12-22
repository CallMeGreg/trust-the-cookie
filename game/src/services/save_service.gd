class_name SaveService
## JSON files in user://. A save is written to a temporary file and renamed over the old one, and the previous good file is
## kept, so losing power mid-write can never cost more than the last action. Never load saves as Resources: those can run code.

static func write(path: String, data: Dictionary) -> bool:
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		push_error("Cannot write %s: %s" % [temp, error_string(FileAccess.get_open_error())])
		return false
	file.store_string(JSON.stringify(data))
	file.flush()
	var stored := file.get_error() == OK
	file.close()
	if not stored:
		return false
	if FileAccess.file_exists(path):
		DirAccess.rename_absolute(path, path + ".bak")
	return DirAccess.rename_absolute(temp, path) == OK


static func read(path: String) -> Dictionary:
	for candidate: String in [path, path + ".bak"]:
		if not FileAccess.file_exists(candidate):
			continue
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(candidate))
		if parsed is Dictionary:
			return parsed
	return {}


static func erase(path: String) -> void:
	for candidate: String in [path + ".bak", path + ".tmp", path]:  # the backup first, or a crash here could bring it back
		if FileAccess.file_exists(candidate):
			DirAccess.remove_absolute(candidate)
