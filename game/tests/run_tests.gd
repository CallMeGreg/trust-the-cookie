extends SceneTree
## Headless test runner: godot --headless --path game -s tests/run_tests.gd [-- filter]
## Runs every method named test_* in every tests/test_*.gd. GDScript errors do not stop a function's caller, so any engine
## error logged during a test also fails it.

class ErrorWatch:
	extends Logger
	var seen: PackedStringArray = []

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String, _editor: bool, _type: int,
			_backtraces: Array[ScriptBacktrace]) -> void:
		seen.append("engine error at %s:%d: %s" % [file, line, rationale if rationale != "" else code])


func _init() -> void:
	var watch := ErrorWatch.new()
	OS.add_logger(watch)
	var args := OS.get_cmdline_user_args()
	var filter := args[0] if args.size() > 0 else ""
	var failed := 0
	var passed := 0
	for file in DirAccess.get_files_at("res://tests"):
		if not (file.begins_with("test_") and file.ends_with(".gd")):
			continue
		var suite: TestSuite = load("res://tests/" + file).new()
		for method in suite.get_method_list():
			var name: String = method.name
			if not name.begins_with("test_") or (filter != "" and not (file + ":" + name).contains(filter)):
				continue
			suite.problems.clear()
			watch.seen.clear()
			var start := Time.get_ticks_msec()
			suite.call(name)
			var ms := Time.get_ticks_msec() - start
			suite.problems.append_array(watch.seen)
			if suite.problems.is_empty():
				passed += 1
				print("  ok    %s:%s (%d ms)" % [file, name, ms])
			else:
				failed += 1
				print("  FAIL  %s:%s" % [file, name])
				for p in suite.problems.slice(0, 12):
					print("        ", p)
				if suite.problems.size() > 12:
					print("        ... and %d more" % (suite.problems.size() - 12))
	print("%d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 or passed == 0 else 0)
