extends Node
## Plays whole runs through the real interface with real input events, and fails on any engine error or if the game gets
## stuck: godot --headless --path game res://tests/ui_bot.tscn -- --no-save [--runs=6] [--wide] [--easy] [--pad] [--steps=2500]
## --easy lowers every target and fills the wallet, so runs reach the late days, full slots and the win screen.
## --pad uses nothing but gamepad buttons. --live plays in the real window, to watch it or to run it on a phone.

const Phase := RunState.Phase

var runs := 4
var steps := 2500
var wide := false
var easy := false
var pad := false
var live := false
var view: Viewport
var main: Main
var rng := RngStream.new(20261222)
var problems: PackedStringArray = []
var watch: ErrorWatch
var visited := {}
var last_action := ""


class ErrorWatch:
	extends Logger
	var seen: PackedStringArray = []

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String, _editor: bool, _type: int, backtraces: Array[ScriptBacktrace]) -> void:
		var where := "%s:%d" % [file, line]
		for b in backtraces:
			for i in mini(b.get_frame_count(), 4):
				where += " < %s:%d" % [b.get_frame_function(i), b.get_frame_line(i)]
		seen.append("%s  (%s)" % [rationale if rationale != "" else code, where])


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--runs="):
			runs = a.trim_prefix("--runs=").to_int()
		elif a.begins_with("--steps="):
			steps = a.trim_prefix("--steps=").to_int()
		elif a == "--wide":
			wide = true
		elif a == "--easy":
			easy = true
		elif a == "--pad":
			pad = true
		elif a == "--live":
			live = true
	OS.low_processor_usage_mode = false
	watch = ErrorWatch.new()
	OS.add_logger(watch)
	AudioServer.set_bus_mute(0, true)
	App.settings.values.speed = Settings.Speed.FAST
	main = load("res://main.tscn").instantiate()
	if live:
		view = get_window()
		add_child(main)
	else:
		var off := SubViewport.new()
		off.size = Vector2i(2420, 1668) if wide else Vector2i(1206, 2622)
		off.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		off.handle_input_locally = true
		add_child(off)
		off.add_child(main)
		view = off
	await _frames(2)
	for i in runs:
		await _play(i)
		if not problems.is_empty() or not watch.seen.is_empty():
			break
	var bad := problems.size() + watch.seen.size()
	for p in problems:
		print("PROBLEM ", p)
	var shown := {}
	for e in watch.seen:
		if not shown.has(e):
			shown[e] = true
			print("ERROR ", e)
	print("screens visited: ", visited)
	print("ui bot: %s after '%s'" % ["ok" if bad == 0 else "%d problems" % bad, last_action])
	get_tree().quit(0 if bad == 0 else 1)


func _play(i: int) -> void:
	App.run = null
	App.profile.taught = i % 2 == 1
	main._swap("title", true)
	await _frames(3)
	var still := 0
	var before := ""
	for step in steps:
		visited[main.screen_name] = visited.get(main.screen_name, 0) + 1
		if easy and App.run and App.run.s.phase in [Phase.DAWN, Phase.TABLE]:
			App.run.s.target = 60 if rng.below(4) > 0 else 900
			App.run.s.cash = maxi(App.run.s.cash, 30)
			if App.run.s.day % 3 == 2:  # every cookie hits: Lucky Breaks
				for n in range(1, 37):
					App.run.s.heat[n] = maxi(App.run.s.heat[n], 1)
		await _act()
		if not watch.seen.is_empty():
			problems.append("run %d step %d on '%s' after %s" % [i, step, main.screen_name, last_action])
			return
		var now := "%s %s %s" % [main.screen_name, main.sheet != null, App.run.s.commands.size() if App.run else 0]
		still = still + 1 if now == before else 0
		before = now
		if still > (600 if pad else 120):
			problems.append("stuck on '%s' (sheet %s) after %s" % [main.screen_name, main.sheet, last_action])
			return
		if main.screen_name == "title" and step > 60 and App.run == null:
			break
	print("run %d: %s" % [i, "ended" if App.run == null else "day %d %s" % [App.run.s.day, Phase.keys()[App.run.s.phase]]])


## Picks something visible that can be pressed and presses it.
func _act() -> void:
	if pad:
		await _press_pad()
		return
	var targets: Array = []
	var root: Node = main.sheet if main.sheet else main.screen
	_collect(root, targets)
	if targets.is_empty():
		last_action = "waiting"
		await _frames(4)
		return
	var pick: Array = targets[rng.below(targets.size())]
	for t: Array in targets:
		if t[2] and rng.below(3) > 0:
			pick = t
	last_action = "%s on %s" % [pick[1], main.screen_name]
	var hold := 1
	if pick[0] is BigCookie:
		hold = 12
	var at: Vector2 = pick[0].get_global_transform() * (pick[0].size / 2.0)
	await _tap(at, hold)
	if rng.below(9) == 0:  # an impatient second tap in the same place
		last_action += ", twice"
		_mouse(at, true)
		await _frames(1)
		_mouse(at, false)
	if not live and rng.below(60) == 0:  # turn the device in the middle of whatever is happening
		last_action += ", then turned"
		view.size = Vector2i(view.size.y, view.size.x)
		await _frames(3)
		_check_way_on()
	if rng.below(12) == 0 and main.screen_name == "table" and main.sheet == null:
		await _drag()


## Whatever the screen, there must be something left to press.
func _check_way_on() -> void:
	var targets: Array = []
	_collect(main.sheet if main.sheet else main.screen, targets)
	if targets.is_empty() and main.screen_name != "won" and not main._moving:
		await _frames(40)
		_collect(main.sheet if main.sheet else main.screen, targets)
		if targets.is_empty():
			problems.append("nothing to press on '%s' after %s" % [main.screen_name, last_action])


func _press_pad() -> void:
	var likely: Array = [JOY_BUTTON_A, JOY_BUTTON_A, JOY_BUTTON_A, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_UP]
	if main.screen_name == "table":
		likely.append_array([JOY_BUTTON_X, JOY_BUTTON_Y])
	if rng.below(30) == 0:
		likely = [JOY_BUTTON_B, JOY_BUTTON_START, JOY_BUTTON_BACK]
	var button: int = likely[rng.below(likely.size())]
	var focus := view.gui_get_focus_owner()
	if button == JOY_BUTTON_A and focus is GameButton and focus.title.text in ["Give up this run", "Give up", "Start over", "Save and quit to title"] and rng.below(20) > 0:
		button = JOY_BUTTON_DPAD_UP
	last_action = "pad %d on %s" % [button, main.screen_name]
	for down: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = button as JoyButton
		e.pressed = down
		view.push_input(e)
		await _frames(1 + rng.below(3))


func _collect(node: Node, out: Array) -> void:
	for c in node.get_children():
		if c is Control and not c.visible:
			continue
		if c is Control and c.mouse_filter != Control.MOUSE_FILTER_IGNORE:
			var useful := false
			var name_ := ""
			if c is GameButton and not c.disabled:
				useful = true
				name_ = c.title.text
				if name_ in ["Give up this run", "Give up", "Same seed", "Credits", "Replay the first day", "Save and quit to title", "Start over", "Journal", "Settings", "Copy notes and this run"] and rng.below(25) > 0:
					useful = false
			elif c is CookieCard or c is BoxView or c is CharmTile or c is ShopCard or c is OpenSlipCard or c is BigCookie or c is FortuneSlip or c is NumberGrid or c is FactorPanel or c is TicketStrip:
				useful = true
				name_ = c.get_script().get_global_name()
				if (c is FactorPanel or c is TicketStrip or c is FortuneSlip) and main.screen_name == "table":
					useful = rng.below(15) == 0
			elif c is GameButton.Glyph and rng.below(20) == 0:
				useful = true
				name_ = "glyph " + c.tooltip_text
			if useful and c is NumberGrid:
				for n in range(1, 37):
					if c._can(n) and rng.below(6) == 0:
						var spot := Control.new()
						spot.queue_free()
						out.append([_Spot.new(c, n), "number %d" % n, false])
			elif useful:
				out.append([c, name_, c is GameButton and c._look == GameButton.Look.PRIMARY])
		_collect(c, out)


class _Spot:
	extends RefCounted
	var grid: NumberGrid
	var number := 1
	var size: Vector2

	func _init(g: NumberGrid, n: int) -> void:
		grid = g
		number = n
		size = g.cell(n).size

	func get_global_transform() -> Transform2D:
		return grid.get_global_transform().translated_local(grid.cell(number).position)


func _tap(at: Vector2, hold := 1) -> void:
	_mouse(at, true)
	await _frames(hold)
	_mouse(at, false)
	await _frames(1 + rng.below(4))


func _drag() -> void:
	var screen := main.screen
	var cards: Array = screen._plate().cards.filter(func(c: CookieCard) -> bool: return c.visible and not c.locked)
	if cards.is_empty() or screen.mode > 1:
		return
	last_action = "drag"
	var from: Vector2 = cards[rng.below(cards.size())].get_global_rect().get_center()
	var goals: Array = [screen._box.get_global_rect().get_center(), screen._meal[2].get_global_rect().get_center(), from + Vector2(30, 60)]
	var to: Vector2 = goals[rng.below(3)]
	_mouse(from, true)
	for k in 6:
		var m := InputEventMouseMotion.new()
		m.position = _px(from.lerp(to, (k + 1) / 6.0))
		m.global_position = m.position
		m.relative = _px(to - from) / 6.0
		m.button_mask = MOUSE_BUTTON_MASK_LEFT
		view.push_input(m)
		await _frames(1)
	_mouse(to, false)
	await _frames(2)


func _px(p: Vector2) -> Vector2:
	return p * Vector2(view.size) / main.units


func _mouse(at: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = _px(at)
	e.global_position = e.position
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	view.push_input(e)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
