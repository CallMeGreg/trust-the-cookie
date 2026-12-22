class_name PlaytestLog
extends RefCounted
## Test builds only. One JSON line per decision, so a playtest can answer the questions in the design document: how often a
## lucky number is passed over, how often the box is used, how close losing days are and how long a plate takes.
## Nothing leaves the device; the file is reachable through the Files app or by copying the summary.

const PATH := "user://playtest.jsonl"

var _file: FileAccess
var _asked_at := 0


func _init() -> void:
	_file = FileAccess.open(PATH, FileAccess.READ_WRITE if FileAccess.file_exists(PATH) else FileAccess.WRITE)
	if _file:
		_file.seek_end()


func plate_shown() -> void:
	_asked_at = Time.get_ticks_msec()


## Call before the crack is applied.
func crack(run: RunController, slot: int) -> void:
	var s := run.s
	var e := run.env()
	var others := run.options().filter(func(o: int) -> bool: return o != slot)
	_write({
		"k": "crack", "seed": s.seed_text, "day": s.day, "meal": s.meal_index, "pick": s.meal.size(),
		"plate": s.plate.filter(func(c: int) -> bool: return c != 0).map(Cookie.describe), "box": Cookie.describe(s.box) if s.boxed() else "",
		"took": Cookie.describe(run.option(slot)), "from_box": slot == RunController.BOX_SLOT,
		"passed_lucky": not e.is_hit(run.option(slot)) and others.any(func(o: int) -> bool: return e.is_hit(run.option(o))),
		"ms": Time.get_ticks_msec() - _asked_at,
	})


func day_done(s: RunState) -> void:
	_write({"k": "day", "seed": s.seed_text, "seat": s.seat, "day": s.day, "outcome": s.outcome, "total": s.total,
		"target": s.target, "meals": s.meals.size(), "fortunes": s.fortunes.map(func(f: int) -> String: return Content.fortunes[f].key)})


func run_done(s: RunState) -> void:
	_write({"k": "run", "seed": s.seed_text, "seat": s.seat, "won": s.phase == RunState.Phase.WON, "day": s.day,
		"gave_up": s.gave_up, "commands": s.commands})


func summary() -> String:
	var cracks := 0
	var passed := 0
	var boxed := 0
	var ms: Array[int] = []
	var short: Array[float] = []
	var runs := 0
	var wins := 0
	for line in FileAccess.get_file_as_string(PATH).split("\n", false):
		var d: Dictionary = JSON.parse_string(line)
		match d.k:
			"crack":
				cracks += 1
				passed += int(d.passed_lucky)
				boxed += int(d.from_box)
				ms.append(int(d.ms))
			"day":
				if int(d.outcome) == RunState.Outcome.OVER:
					short.append(float(d.total) / d.target)
			"run":
				runs += 1
				wins += int(d.won)
	if cracks == 0:
		return "No plates played yet."
	ms.sort()
	short.sort()
	var lines: PackedStringArray = [
		"%d runs, %d won, %d cracks" % [runs, wins, cracks],
		"Passed on a lucky number: %d%% (strong play is about 17%%)" % roundi(100.0 * passed / cracks),
		"Cracked from the box: %d%% (strong play is about 25%%)" % roundi(100.0 * boxed / cracks),
		"Median time per plate: %.1f s" % (ms[ms.size() / 2] / 1000.0),
	]
	if not short.is_empty():
		lines.append("Losing days reached %d%% of the target (goal: above 70%%)" % roundi(100.0 * short[short.size() / 2]))
	return "\n".join(lines)


func _write(d: Dictionary) -> void:
	if _file:
		_file.store_line(JSON.stringify(d))
		_file.flush()
