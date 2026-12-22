extends TestSuite
## Every sound, stamp and sprite the code asks for by name must exist.

func test_sounds_exist() -> void:
	var pattern := RegEx.create_from_string("Sfx\\.play(_any)?\\(\"([a-z_0-9]+)\"")
	for path in _scripts("res://src"):
		for m in pattern.search_all(FileAccess.get_file_as_string(path)):
			var name := m.get_string(2) + ("_1" if m.get_string(1) != "" else "")
			check(_exists("res://assets/audio/" + name, [".wav", ".ogg"]), "%s plays a missing sound: %s" % [path, name])


func test_stamps_exist() -> void:
	for f in Content.fortunes:
		check(_exists("res://assets/stamps/" + f.key.to_lower(), [".png"]), "no stamp for " + f.name)
	for c in Content.curses.slice(1):
		check(_exists("res://assets/stamps/q_" + c.key, [".png"]), "no stamp for " + c.name)
	for o in Content.orders:
		check(_exists("res://assets/stamps/o_" + o.key, [".png"]), "no stamp for " + o.name)
	for c in Content.charms:
		check(_exists("res://assets/sprites/charm_" + c.key, [".png"]), "no sprite for " + c.name)


func _exists(base: String, extensions: Array) -> bool:
	return extensions.any(func(e: String) -> bool: return FileAccess.file_exists(base + e))


func _scripts(folder: String) -> PackedStringArray:
	var out: PackedStringArray = []
	for d in DirAccess.get_directories_at(folder):
		out.append_array(_scripts(folder + "/" + d))
	for f in DirAccess.get_files_at(folder):
		if f.ends_with(".gd"):
			out.append(folder + "/" + f)
	return out
