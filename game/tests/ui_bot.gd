extends UiDriver
## Plays whole runs through the real interface with real input events. Fails on any engine error, if the game gets stuck, if a
## second tap on a button does anything, if turning the device changes more than the layout, or if text or buttons collide:
##   godot --headless --fixed-fps 60 --path game res://tests/ui_bot.tscn -- --no-save [--runs=6] [--wide] [--easy] [--spend] [--pad] [--steps=2500] [--text=2] [--size=750x1334] [--seed=1]
## Runs alternate between touches and a mouse, and between normal and fast speed.
## --easy lowers every target and fills the wallet, so runs reach the late days, full slots and the win screen.
## --spend stays in the shops until the money is gone, to find out whether a poor player can still get everywhere.
## The same seed always plays the same, so that a problem can be looked at again; another one looks somewhere else.
## --pad uses nothing but gamepad buttons. --live plays in the real window, to watch it or to run it on a phone.

const Phase := RunState.Phase

var runs := 4
var steps := 2500
var wide := false
var easy := false
var spend := false
var pad := false
var live := false
var size := Vector2i.ZERO
var ugly := {}  # layout problem -> where it was first seen
var fresh: PackedStringArray = []
var rng := RngStream.new(20261222)
var visited := {}
var last_action := ""
var idle := 0  # steps in which nothing went on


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
		elif a == "--spend":
			spend = true
		elif a == "--pad":
			pad = true
		elif a == "--live":
			live = true
		elif a.begins_with("--text="):
			App.settings.values.text_size = a.trim_prefix("--text=").to_int()
		elif a.begins_with("--seed="):
			rng = RngStream.new(a.trim_prefix("--seed=").to_int())
		elif a.begins_with("--size="):
			var side := a.trim_prefix("--size=").split("x")
			size = Vector2i(side[0].to_int(), side[1].to_int())
	if size == Vector2i.ZERO:
		size = TABLET if wide else PHONE
	seed(rng.below(1 << 30))  # new runs get their seeds from here
	await open(size, live)
	for i in runs:
		await _play(i)
		if not problems.is_empty() or not watch.seen.is_empty():
			break
	for p: String in ugly:
		problems.append("%s (%s)" % [p, ugly[p]])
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
	close(0 if bad == 0 else 1)


func _play(i: int) -> void:
	while main._moving:
		await frames(1)
	App.run = null
	await restart()
	App.profile.taught = i % 2 == 1
	touch = i % 2 == 0
	App.settings.values.speed = Settings.Speed.NORMAL if i % 4 in [0, 3] else Settings.Speed.FAST
	main._swap("title", true)
	await frames(3)
	idle = 0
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
		var now_ugly := layout_problems()
		for p in now_ugly:
			if fresh.has(p) and not ugly.has(p):  # seen twice in a row, so it was not a layout still being made
				ugly[p] = "%s, %s, day %d" % [main.screen_name, "wide" if main.wide else "tall", App.run.s.day if App.run else 0]
		fresh = now_ugly
		if not watch.seen.is_empty():
			problems.append("run %d step %d on '%s' after %s" % [i, step, main.screen_name, last_action])
		if not problems.is_empty():
			return
		# only what leads on counts, not opening and closing menus: they are always there, also where the game has a dead end
		var now := "%s %s" % [[App.run.s.run_id, App.run.s.commands.size()] if App.run else [main.screen_name, main.sheet != null], App.profile.heard.size()]
		idle = idle + 1 if now == before else 0
		before = now
		if idle > (600 if pad else 300):
			problems.append("stuck on '%s' (sheet %s) after %s" % [main.screen_name, main.sheet, last_action])
			return
		if main.screen_name == "title" and step > 60 and App.run == null:
			break
	print("run %d: %s" % [i, "ended" if App.run == null else "day %d %s" % [App.run.s.day, Phase.keys()[App.run.s.phase]]])


## Picks something visible that can be pressed and presses it.
func _act() -> void:
	if idle > 100:
		await frames(20)  # the same press shortly after a change is taken for the second half of a double one
	if pad:
		await _press_pad()
		return
	if main.guide.busy():
		await frames(1)  # a lesson looks at the game once a frame, and nobody is quicker than that
		if rng.below(6) == 0:
			await _tap_in_the_dark()
			return
	var targets := _targets()
	if targets.is_empty():
		last_action = "waiting"
		await frames(4)
		return
	var pick: Array = targets[rng.below(targets.size())]
	for t: Array in targets:
		if t[2] and rng.below(3) > 0:
			pick = t
	last_action = "%s on %s" % [pick[1], main.screen_name]
	var hold := 1
	if pick[0] is BigCookie:
		hold = 40  # until it breaks
	var at: Vector2 = pick[0].get_global_transform() * (pick[0].size / 2.0)
	var on_button: bool = pick[0] is Button and not main._moving  # nothing listens while the curtain is down
	var before := _state()
	await tap(at, hold)
	await frames(1 + rng.below(4))
	if rng.below(9) == 0:
		await _tap_again(at, on_button and _state() != before)
	if not live and not main._moving and rng.below(50) == 0:
		await _turn_device()
	if rng.below(12) == 0 and main.screen_name == "table" and main.sheet == null:
		await _drag()


## Whatever is out of the light of a lesson must not react.
func _tap_in_the_dark() -> void:
	var at := Vector2(rng.below(int(main.units.x)), rng.below(int(main.units.y)))
	var edges := [Vector2(-2, -2), Vector2(2, -2), Vector2(-2, 2), Vector2(2, 2)]  # right on an edge it may be either side
	if main._moving or main.sheet or main.guide._next.get_global_rect().grow(2.0).has_point(at) \
			or not edges.all(func(d: Vector2) -> bool: return main.guide._has_point(at + d)):
		return
	last_action = "a tap at %s during lesson '%s'" % [at, main.guide.step.id]
	var before := _state()
	await tap(at)
	if _state() != before:
		problems.append("%s changed %s to %s" % [last_action, before, _state()])


## Everything the player has done and chosen, and where.
func _state() -> Array:
	var sheet: Variant = main.sheet.get_script().get_global_name() if main.sheet else null
	var chosen := main.screen.keep()
	chosen.erase("scroll")
	return [App.run.s.commands.size() if App.run else -1, main.screen_name, sheet, main._moving, App.profile.heard.size(), chosen]


## An impatient second tap in the same place. If the first one pressed a button that did something, it must do nothing.
func _tap_again(at: Vector2, was_heard: bool) -> void:
	await frames(rng.below(12))
	last_action += ", twice"
	var moving := main._moving
	var before := _state()
	await tap(at)
	var after := _state()
	if moving:
		return  # the first tap is still changing the screen
	if was_heard and after != before:
		problems.append("the second tap changed %s to %s: %s" % [before, after, last_action])


## In the middle of whatever is happening. Only the layout may change.
func _turn_device() -> void:
	last_action += ", then turned"
	var before := _state()
	turn()
	await frames(4)
	if _state() != before:
		problems.append("turning changed %s to %s: %s" % [before, _state(), last_action])
	await _check_way_on()


## Whatever the screen, there must be something left to press.
func _check_way_on() -> void:
	if _targets(true).is_empty() and main.screen_name != "won" and not main._moving:
		await frames(100)
		if _targets(true).is_empty():
			problems.append("nothing to press on '%s' after %s" % [main.screen_name, last_action])


func _press_pad() -> void:
	var likely: Array = [JOY_BUTTON_A, JOY_BUTTON_A, JOY_BUTTON_A, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_UP]
	if main.screen_name == "table":
		likely.append_array([JOY_BUTTON_X, JOY_BUTTON_Y])
	if rng.below(30) == 0:
		likely = [JOY_BUTTON_B, JOY_BUTTON_START, JOY_BUTTON_BACK]
	var button: int = likely[rng.below(likely.size())]
	var focus := view.gui_get_focus_owner()
	if button == JOY_BUTTON_A and focus is GameButton and focus.title.text in ["Give up this run", "Give up", "Start over", "Save and quit to title"] and (rng.below(20) > 0 or idle > 20):
		button = JOY_BUTTON_DPAD_UP
	last_action = "pad %d on %s" % [button, main.screen_name]
	var sealed: bool = main.screen_name == "slips" and main.sheet == null and not main.screen._cookie.is_broken
	for down: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = button as JoyButton
		e.pressed = down
		view.push_input(e)
		await frames(40 if sealed and down else 1 + rng.below(3))


## What can be pressed right now, as [control, name, whether it leads on]. With `all`, also what the bot itself seldom presses.
func _targets(all := false) -> Array:
	var out: Array = []
	var guide := main.guide
	if main.sheet or not guide.busy():
		_collect(main.sheet if main.sheet else main.screen, out, all)
	elif guide._shown:
		for c: Control in ([guide._next] if guide.step.ask == "" else guide.step.press.filter(Coach.ready)):
			out.append([c, "lesson '%s'" % guide.step.id, c is GameButton])
	if guide.busy() and main.sheet == null and main.screen.pause_button() and rng.below(25) == 0:
		out.append([main.screen.pause_button(), "glyph Pause", false])
	return out


func _collect(node: Node, out: Array, all := false) -> void:
	for c in node.get_children():
		if c is Control and not c.visible:
			continue
		if c is Control and c.mouse_filter != Control.MOUSE_FILTER_IGNORE:
			var useful := false
			var name_ := ""
			if c is GameButton and not c.disabled:
				useful = true
				name_ = c.title.text
				if name_ in ["Give up this run", "Give up", "Same seed", "Save and quit to title", "Start over", "Journal", "Settings", "Copy notes and this run"] and rng.below(25) > 0:
					useful = false
				elif name_ in ["Give up this run", "Give up", "Start over"] and idle > 20:
					useful = false  # that would be a way out of every dead end, and hide it
				elif spend and name_.begins_with("Start day") and rng.below(25) > idle / 8:
					useful = false
			elif c is CookieCard or c is BoxView or c is CharmTile or c is ShopCard or c is OpenSlipCard or c is BigCookie or c is FortuneSlip or c is NumberGrid or c is FactorPanel or c is TicketStrip:
				useful = true
				name_ = c.get_script().get_global_name()
				if (c is FactorPanel or c is TicketStrip or c is FortuneSlip) and main.screen_name == "table":
					useful = rng.below(15) == 0
			elif c is GameButton.Glyph and (all or rng.below(6) == 0 or idle > 100):
				useful = true
				name_ = "glyph " + c.tooltip_text
			if useful and c is NumberGrid:
				for n in range(1, 37):
					if c._can(n) and rng.below(6) == 0:
						out.append([_Spot.new(c, n), "number %d" % n, false])
			elif useful:
				out.append([c, name_, c is GameButton and c._look == GameButton.Look.PRIMARY])
		_collect(c, out, all)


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


func _drag() -> void:
	var screen := main.screen
	var cards: Array = screen._plate().cards.filter(func(c: CookieCard) -> bool: return c.visible and not c.locked)
	if cards.is_empty() or screen.mode > 1:
		return
	last_action = "drag"
	var from: Vector2 = cards[rng.below(cards.size())].get_global_rect().get_center()
	var goals: Array = [screen._box.get_global_rect().get_center(), screen._meal[2].get_global_rect().get_center(), from + Vector2(30, 60)]
	var to: Vector2 = goals[rng.below(3)]
	await drag(from, to)
	await frames(2)
