class_name Profile
extends RefCounted
## What the player keeps between runs: the journal, unlocked seats and records. Nothing here ever makes a run easier.

const PATH := "user://profile.json"
const MAX_RUNS := 100

var taught := false  # went through the lessons of the guided first run
var heard := {}  # lessons that only had to be read, by name
var fortunes := {}  # key -> wins with it; present means found
var numbers := {}  # "7:1" -> times cracked
var runs: Array = []  # newest first
var slips: Array = []  # {text, seed, seat, date}
var seat_wins: Array[int] = [0, 0, 0, 0, 0]
var _persist := true


func _init(load_file := true) -> void:
	_persist = load_file
	if not load_file:
		return
	var d := SaveService.read(PATH)
	if d.is_empty():
		return
	d = RunState._whole(d)
	taught = bool(d.get("tutorial", false))  # "taught" in older files only says that a first run has ended
	heard = d.get("heard", {})
	fortunes = d.get("fortunes", {})
	numbers = d.get("numbers", {})
	runs = d.get("runs", [])
	slips = d.get("slips", [])
	seat_wins.assign(d.get("seat_wins", seat_wins))


func save() -> void:
	if _persist:
		SaveService.write(PATH, {"tutorial": taught, "heard": heard, "fortunes": fortunes, "numbers": numbers, "runs": runs, "slips": slips,
			"seat_wins": seat_wins})


func top_seat() -> int:
	for i in seat_wins.size():
		if seat_wins[i] == 0:
			return i + 1
	return seat_wins.size()


## The lessons start over: none was finished if they are needed again.
func start_lessons() -> void:
	taught = false
	heard = {}
	save()


func hear(lesson: String) -> void:
	heard[lesson] = true
	if lesson == Lesson.LAST:
		taught = true
	save()


func note_fortunes(seen: Array[int]) -> void:
	var fresh := false
	for f in seen:
		var key := Content.fortunes[f].key
		if not fortunes.has(key):
			fortunes[key] = 0
			fresh = true
	if fresh:
		save()


func note_crack(cookie: int) -> void:
	var key := "%d:%d" % [Cookie.num(cookie), Cookie.event(cookie)]
	numbers[key] = numbers.get(key, 0) + 1


## Safe to call more than once for the same run.
func record_run(s: RunState) -> void:
	if s.run_id != "" and runs.any(func(r: Dictionary) -> bool: return r.get("id", "") == s.run_id):
		return
	var won := s.phase == RunState.Phase.WON
	if won:
		seat_wins[s.seat - 1] += 1
		for f in s.fortunes:
			var key := Content.fortunes[f].key
			fortunes[key] = fortunes.get(key, 0) + 1
	runs.push_front({
		"id": s.run_id,
		"seed": s.seed_text, "seat": s.seat, "shape": s.shape, "won": won, "day": s.day, "best": s.best_meal,
		"breaks": s.lucky_breaks, "gave_up": s.gave_up, "lesson": s.lesson,
		"fortunes": s.fortunes.map(func(f: int) -> String: return Content.fortunes[f].key),
		"date": Time.get_date_string_from_system(),
	})
	runs.resize(mini(runs.size(), MAX_RUNS))
	save()


func record_slip(s: RunState) -> void:
	if s.written != "":
		slips.push_front({"text": s.written, "seed": s.seed_text, "seat": s.seat, "date": Time.get_date_string_from_system()})
		save()
