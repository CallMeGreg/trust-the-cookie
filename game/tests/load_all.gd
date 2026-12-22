extends SceneTree
## Loads every script so that a parse error anywhere is reported: godot --headless --path game -s tests/load_all.gd

func _initialize() -> void:
	var bad := 0
	for path in _scripts("res://src"):
		var s: GDScript = load(path)
		if s == null or not s.can_instantiate():
			bad += 1
			print("BROKEN ", path)
	print("%d broken" % bad)
	quit(1 if bad > 0 else 0)


func _scripts(folder: String) -> PackedStringArray:
	var out: PackedStringArray = []
	for d in DirAccess.get_directories_at(folder):
		out.append_array(_scripts(folder + "/" + d))
	for f in DirAccess.get_files_at(folder):
		if f.ends_with(".gd"):
			out.append(folder + "/" + f)
	return out
