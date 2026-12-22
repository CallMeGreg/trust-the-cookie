class_name TestSuite
extends RefCounted

var problems: PackedStringArray = []


func check(ok: bool, message: String) -> void:
	if not ok:
		problems.append(message)


func same(got: Variant, want: Variant, message: String) -> void:
	if typeof(got) != typeof(want) or got != want:
		problems.append("%s: got %s, want %s" % [message, got, want])
