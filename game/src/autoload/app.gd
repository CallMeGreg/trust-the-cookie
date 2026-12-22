extends Node
## The running game: settings, journal, the current run and where it is saved.

const RUN_PATH := "user://run.json"
const SEED_LETTERS := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"

var settings: Settings
var profile: Profile
var run: RunController
var playtest: PlaytestLog
var persist := true  # screenshots and tests turn this off
var last_offer_seed := ""


func _init() -> void:
	_map_pad("ui_accept", JOY_BUTTON_A)  # the engine leaves these two unmapped
	_map_pad("ui_cancel", JOY_BUTTON_B)
	persist = not OS.get_cmdline_user_args().has("--no-save")
	settings = Settings.new(persist)
	profile = Profile.new(persist)


func _ready() -> void:
	for problem in Content.validate():
		push_error("Content: " + problem)
	if is_playtest() and persist:
		playtest = PlaytestLog.new()
	if persist:
		_resume()


## Every move is saved when it is made. This is for what is no move: the words of a winning slip.
func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST] and run != null:
		_save()


static func _map_pad(action: String, button: JoyButton) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.device = -1
	InputMap.action_add_event(action, e)


func is_playtest() -> bool:
	return OS.has_feature("playtest")


func has_run() -> bool:
	return run != null and run.s.phase not in [RunState.Phase.OVER, RunState.Phase.WON]


func start(next: RunController) -> void:
	next.s.run_id = "%d-%d" % [int(Time.get_unix_time_from_system()), randi()]
	_attach(next)
	profile.note_fortunes(run.s.seen)
	_save()


## Gives up the run in progress, if there is one, to make room for another.
func abandon() -> void:
	if has_run():
		run.give_up()
	finish()


## Leaves a finished run. Its result was recorded when it ended.
func finish() -> void:
	run = null
	if persist:
		SaveService.erase(RUN_PATH)


static func new_seed() -> String:
	var text := ""
	for i in 6:
		text += SEED_LETTERS[randi() % SEED_LETTERS.length()]
	return text.insert(3, "-")


## Accepts what people type: any case, with or without the dash.
static func clean_seed(text: String) -> String:
	var out := ""
	for ch in text.to_upper():
		if (ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9"):
			out += ch
	out = out.left(12)
	return out.insert(3, "-") if out.length() == 6 else out


func _resume() -> void:
	var data := SaveService.read(RUN_PATH)
	if data.is_empty():
		return
	var state := RunState.from_dict(data)
	if state != null:
		_attach(RunController.new(state))
		if not has_run():
			profile.record_run(state)  # in case the app died between the last move and the journal


func _attach(next: RunController) -> void:
	run = next
	run.committed.connect(_on_committed)


func _on_committed(command: String) -> void:
	var s := run.s
	if not has_run() and command in ["next", "give_up"]:
		profile.record_run(s)
		if playtest:
			playtest.run_done(s)
	_save()
	if command in ["take", "slip"]:
		profile.note_fortunes(s.seen)
	if command == "crack":
		profile.note_crack(s.meal[-1] if not s.meal.is_empty() else s.meals[-1].cookies[-1])
	if s.phase == RunState.Phase.SCORED:
		profile.save()  # the events seen during this meal
		if playtest and s.outcome != RunState.Outcome.NEXT_MEAL:
			playtest.day_done(s)
	if command == "write":
		profile.record_slip(s)


func _save() -> void:
	if persist:
		SaveService.write(RUN_PATH, run.s.to_dict())
