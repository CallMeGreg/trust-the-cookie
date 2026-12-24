extends UiDriver
## What quick, awkward and interrupted fingers must never break. Every drill starts from a staged situation, acts through
## real input events and says what has to hold afterwards:
##   godot --headless --fixed-fps 60 --path game res://tests/ui_drills.tscn -- --no-save [--only=turn]

const Phase := RunState.Phase


func _ready() -> void:
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=")
	await open(PHONE)
	var passed := 0
	var failed := 0
	for method in get_method_list():
		var name_: String = method.name
		if not name_.begins_with("drill_") or (only != "" and not name_.contains(only)):
			continue
		problems.clear()
		watch.seen.clear()
		(view as SubViewport).size = PHONE
		touch = true
		App.settings.values.speed = Settings.Speed.NORMAL
		seed(1)  # new runs get their seeds from here, so that a drill always plays the same
		await call(name_)
		problems.append_array(watch.seen)
		if problems.is_empty():
			passed += 1
			print("  ok    ", name_)
		else:
			failed += 1
			print("  FAIL  ", name_)
			for p in problems:
				print("        ", p)
	print("drills: %d passed, %d failed" % [passed, failed])
	close(0 if failed == 0 and passed > 0 else 1)


func _stage(scene: String) -> void:
	main.close_sheet(true)
	await Staging.stage(scene, main)
	await _settle()


## Long enough for any animation and any guard against double taps to be over.
func _settle() -> void:
	await frames(50)


func _double_tap(at: Vector2, gap := 6) -> void:
	await tap(at)
	await frames(gap)
	await tap(at)
	await frames(2)


func _expect(holds: bool, otherwise: String) -> void:
	if not holds:
		problems.append(otherwise)


func _moves() -> int:
	return App.run.s.commands.size()


# --- Double taps ------------------------------------------------------------------------------------------------------

func drill_double_tap_leaving_the_bag() -> void:
	await _stage("table_boxing")
	main.open_sheet(BagSheet.new())
	await _settle()
	var before := _moves()
	await _double_tap(center(button("Back to the table")))
	await _settle()
	_expect(main.sheet == null, "the bag is still open")
	_expect(_moves() == before and App.run.s.phase == Phase.BOXING, "the second tap answered the question about the box")


func drill_double_tap_leaving_a_fortune() -> void:
	await _stage("shop")
	main.screen._tap_fortune(0)
	await _settle()
	var before := _moves()
	await _double_tap(center(button("Close")))
	await _settle()
	_expect(main.screen_name == "shop" and _moves() == before, "the second tap started the next day")


func drill_double_tap_keeping_what_i_have() -> void:
	await _stage("slips")
	App.run.s.fortunes.append(Content.Fortune.C13)
	App.run.s.ages.append(1)
	main.screen._take()
	await _settle()
	var keep := button("Keep what I have").get_global_rect()
	await _double_tap(Vector2(keep.position.x + 30.0, keep.get_center().y))
	await _settle()
	_expect(App.run.s.phase == Phase.SLIPS, "the second tap left all three slips")


func drill_double_tap_on_back() -> void:
	await _stage("ticket")
	main.show_screen("first_fortune")
	await _settle()
	await _double_tap(center(main.screen._bar._back))
	await _settle()
	_expect(main.screen_name == "ticket", "went back twice, to " + main.screen_name)


func drill_slow_double_tap_in_fast_mode() -> void:
	App.settings.values.speed = Settings.Speed.FAST
	await _stage("lucky_break")
	await _double_tap(center(button("Take the check")), 13)
	await _settle()
	_expect(main.screen_name == "check", "the check was skipped, now on " + main.screen_name)


func drill_quick_taps_in_different_places_all_count() -> void:
	await _stage("table")
	main.open_sheet(BagSheet.new())
	await _settle()
	var card := center(main.screen._plate().cards[0])
	await tap(center(button("Back to the table")))
	await frames(3)
	await tap(card)
	await frames(3)
	_expect(Taps._at.distance_to(card) < 1.0, "taps are measured in %s, not in layout units" % Taps._at)
	_expect(main.sheet == null and main.screen.picked == 0, "the tap on a cookie right after closing the bag was lost")
	var before := App.run.s.cracks
	await tap(center(button("Crack")))
	await frames(3)
	_expect(App.run.s.cracks == before + 1, "the tap on Crack right after picking was lost")
	await _settle()
	await _double_tap(center(main.screen._plate().cards[2]))
	await _settle()
	_expect(App.run.s.cracks == before + 1, "a double tap on a cookie cracked it")


# --- Picking, cracking, boxing ----------------------------------------------------------------------------------------

func drill_a_second_tap_lets_go() -> void:
	await _stage("table")
	for slot in 4:
		var target: Control = main.screen._box if slot == 3 else main.screen._plate().cards[slot]
		var before := _moves()
		await tap(center(target))
		await _settle()
		_expect(main.screen.picked == slot and button("Crack") != null, "tapping %d did not pick it" % slot)
		await tap(center(target))
		await _settle()
		_expect(main.screen.picked == -1 and button("Crack") == null, "tapping %d again did not let go of it" % slot)
		_expect(_moves() == before, "tapping %d again did something to it" % slot)


func drill_the_box_is_a_question_with_its_own_answers() -> void:
	for how: String in ["a button", "the cookie", "leaving"]:
		await _stage("table")
		App.run.s.box = Cookie.NONE
		App.run.s.box_before = Cookie.NONE
		main.screen._sync(false)
		await tap(center(main.screen._plate().cards[1]))
		await _settle()
		await tap(center(button("Crack 23")))
		await _settle()
		_expect(App.run.s.phase == Phase.BOXING and button("Crack") == null, "there is something to crack while the box is asked about")
		match how:
			"a button": await tap(center(button("Box 31")))
			"the cookie": await tap(center(main.screen._plate().cards[2]))
			"leaving": await tap(center(button("Leave them")))
		await _settle()
		_expect(Cookie.num(App.run.s.box) == (0 if how == "leaving" else 31), "%s left %d in the box" % [how, Cookie.num(App.run.s.box)])
		_expect(App.run.s.phase == Phase.TABLE and App.run.s.meal.size() == 4, "%s did not bring the next plate" % how)
		_expect(not main.screen._box.inviting, "the box still asks after %s" % how)


func drill_the_fifth_crack_goes_straight_to_the_sum() -> void:
	await _stage("table_last")
	await tap(center(main.screen._box))
	await _settle()
	await tap(center(button("Crack")))
	await _settle()
	_expect(App.run.s.phase == Phase.SCORED and main.screen._score != null, "after five cracks the table still asks for something")


func drill_a_second_tap_never_spends() -> void:
	await _stage("shop")
	App.run.s.cash = 50
	main.screen._refresh()
	for target: Control in [main.screen._sealed[0], main.screen._slip, main.screen._charms[0]]:
		var before := _moves()
		await tap(center(target))
		await _settle()
		_expect(main.screen._kind > 0, "nothing was picked in the shop")
		await tap(center(target))
		await _settle()
		_expect(main.screen_name == "shop" and _moves() == before and main.screen._kind == 0, "tapping it again bought something")
	for scene: String in ["slips", "first_fortune"]:
		await _stage(scene)
		await tap(center(main.screen._slips[0]))
		await _settle()
		_expect(main.screen_name == scene and main.screen._chosen == -1, "%s: tapping the slip again took it" % scene)


# --- Sealed cookies ---------------------------------------------------------------------------------------------------

## Opening one is worth the wait. No option may turn the hold into a tap.
func drill_a_sealed_cookie_takes_a_hold_or_a_slash() -> void:
	for option: Array in [["speed", Settings.Speed.CALM], ["speed", Settings.Speed.NORMAL], ["speed", Settings.Speed.FAST], ["reduce_motion", true]]:
		var usual: Variant = App.settings.values[option[0]]
		App.settings.values[option[0]] = option[1]
		for wide: bool in [false, true]:
			(view as SubViewport).size = TABLET if wide else PHONE
			await _stage("slips_sealed")
			var shell: Rect2 = main.screen._cookie._whole.get_global_rect()
			var middle := shell.get_center()
			for c: Array in [
					["a tap", false, func() -> void: await tap(middle)],
					["a slow tap", false, func() -> void: await tap(middle, 15)],
					["hammering", false, func() -> void: await _hammer(middle)],
					["a nudge", false, func() -> void: await drag(middle, middle + Vector2(40, 10))],
					["a slash that misses", false, func() -> void: await drag(Vector2(2, shell.end.y + 20.0), Vector2(main.units.x - 2.0, shell.end.y + 20.0))],
					["holding the table beside it", false, func() -> void: await tap(Vector2(4, main.units.y - 4.0), 60)],
					["an interrupted touch", false, func() -> void: await _interrupted(middle)],
					["a key", false, func() -> void: await press_key(KEY_ENTER)],
					["a hold", true, func() -> void: await tap(middle, 40)],
					["a held key", true, func() -> void: await press_key(KEY_ENTER, 40)],
					["a slash", true, func() -> void: await drag(shell.position + shell.size * 0.2, shell.position + shell.size * 0.8)],
					["a slash from the edge", true, func() -> void: await drag(Vector2(2, middle.y + 60.0), Vector2(main.units.x - 2.0, middle.y - 60.0))]]:
				await _stage("slips_sealed")
				await c[2].call()
				await _settle()
				_expect(main.screen._cookie.is_broken == c[1], "%s %s it, %s, %s %s" % [c[0], "did not open" if c[1] else "opened", "wide" if wide else "tall", option[0], option[1]])
		App.settings.values[option[0]] = usual


## What iOS sends when a call comes in or the notifications are pulled down.
func _interrupted(at: Vector2) -> void:
	point(at, true)
	await frames(3)
	var e := InputEventMouseButton.new()
	e.device = InputEvent.DEVICE_ID_EMULATION
	e.button_index = MOUSE_BUTTON_LEFT
	e.canceled = true
	e.position = Vector2(-1, -1)
	e.global_position = e.position
	view.push_input(e)


func _hammer(at: Vector2) -> void:
	for i in 12:
		await tap(at, 4)
		await frames(4)


# --- Dragging ---------------------------------------------------------------------------------------------------------

func drill_a_dragged_fortune_bumps_the_others() -> void:
	const F := Content.Fortune
	for way: String in ["upright", "sideways"]:
		# from, to, the row while the finger is still down as places of the four, the order afterwards
		for c: Array in [
				[0, 2, [-1, 0, 1, 3], [F.C08, F.C02, F.C12, F.R01]],
				[3, 0, [1, 2, 3, -1], [F.R01, F.C12, F.C08, F.C02]],
				[1, 1, [0, -1, 2, 3], [F.C12, F.C08, F.C02, F.R01]]]:
			await _stage("shop")
			var row: Array[FortuneSlip] = main.screen._fortunes
			var places := row.map(func(f: FortuneSlip) -> float: return f.position.x)
			var check := func() -> void:
				await frames(30)
				for i in 4:
					if i != c[0]:
						var there := row[i].position.x + row[i].offset_transform_position.x
						_expect(absf(there - places[c[2][i]]) < 1.0, "%s: dragging %d over %d left %d at %.0f" % [way, c[0], c[1], i, there])
			var to := center(row[c[1]]) + Vector2(12 if c[0] == c[1] else 0, 0)
			await drag(center(row[c[0]]), to, check)
			await _settle()
			_expect(App.run.s.fortunes == Array(c[3], TYPE_INT, "", null), "%s: dropping %d on %d made it %s" % [way, c[0], c[1], App.run.s.fortunes])
			_expect(row.all(func(f: FortuneSlip) -> bool: return f.offset_transform_position.length() < 0.5), "%s: a fortune did not settle in its place" % way)
		turn()
		await _settle()


# --- Taps beside a sheet ----------------------------------------------------------------------------------------------

func drill_tap_beside_a_sheet() -> void:
	await _stage("table")
	main.open_sheet(PauseSheet.new())
	await _settle()
	await tap(center(main.screen._pause))
	await _settle()
	_expect(main.sheet == null, "tapping the pause icon behind the menu opened the menu again")
	turn()
	await _settle()
	main.open_sheet(BagSheet.new())
	await _settle()
	var before := _moves()
	await tap(center(main.screen._send))
	await _settle()
	_expect(main.sheet == null and _moves() == before, "closing the bag sent the plate back")


# --- Turning the device -----------------------------------------------------------------------------------------------

func drill_turning_keeps_the_choice() -> void:
	# scene, how to choose, what must still be true
	var cases := [
		["ticket", func() -> void: main.screen._choose(2), func() -> bool: return main.screen._chosen == 2],
		["first_fortune", func() -> void: main.screen._choose(1), func() -> bool: return main.screen._chosen == 1 and not main.screen._go.disabled],
		["order", func() -> void: _order_a_swap(), func() -> bool: return main.screen._kind == 3 and main.screen._a == 9 and main.screen._b == 21],
		["shop", func() -> void: main.screen._tap(3, 1), func() -> bool: return main.screen._kind == 3 and main.screen._index == 1],
		["slips_sealed", func() -> void: _open_and_choose(), func() -> bool: return main.screen._cookie.is_broken and main.screen._chosen == 1 and main.screen._slips[1].visible],
		["table", func() -> void: main.screen._pick(2), func() -> bool: return main.screen.picked == 2],
		["table", func() -> void: _aim_a_charm(), func() -> bool: return main.screen._charm_panel != null and main.screen._charm_panel.slot == 2],
	]
	for c: Array in cases:
		await _stage(c[0])
		c[1].call()
		await _settle()
		_expect(c[2].call(), "%s: the drill itself did not choose anything" % c[0])
		for way: String in ["to landscape", "back to portrait"]:
			turn()
			await _settle()
			_expect(c[2].call(), "%s: turning %s lost the choice" % [c[0], way])


func _order_a_swap() -> void:
	main.screen._switch(Content.Order.SUBSTITUTION)
	main.screen._choose(9)
	main.screen._choose(21)


func _open_and_choose() -> void:
	main.screen._cookie.snap()
	Juice.finish_all()
	main.screen._choose(1)


func _aim_a_charm() -> void:
	main.screen._use_charm(1)
	main.screen._charm_panel.aim(2)


func drill_turning_with_a_sheet_open() -> void:
	await _stage("shop")
	App.run.s.fortunes.append(Content.Fortune.C13)
	App.run.s.ages.append(1)
	App.run.s.cash = 20
	main.screen._tap(2, 0)
	main.screen._first()
	await _settle()
	turn()
	await _settle()
	_expect(main.sheet is ReplaceSheet, "turning closed the sheet")
	if main.sheet is ReplaceSheet:
		main.sheet._choose(1)
		await _settle()
		var before := _moves()
		await tap(center(button("Replace")))
		await _settle()
		_expect(_moves() == before + 1 and App.run.s.fortunes[1] == Content.Fortune.R05, "the choice went to the screen that is gone")


# --- Interruptions ----------------------------------------------------------------------------------------------------

func drill_settings_keep_an_opened_cookie() -> void:
	await _stage("slips_sealed")
	_open_and_choose()
	main.open_sheet(PauseSheet.new())
	await _settle()
	await tap(center(button("Settings")))
	await _settle()
	_expect(main.screen_name == "settings", "the drill did not reach the settings")
	await tap(center(main.screen._bar._back))
	await _settle()
	_expect(main.screen_name == "slips" and main.screen._cookie.is_broken and main.screen._chosen == 1, "the cookie is whole again")


func drill_a_half_written_slip_survives_a_restart() -> void:
	await _stage("won")
	main.screen._edit.grab_focus()
	for letter in "Hi":
		var e := InputEventKey.new()
		e.unicode = letter.unicode_at(0)
		e.pressed = true
		view.push_input(e)
	await frames(2)
	_expect(main.screen._edit.text == "Hi", "the drill could not type")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(App.run.s.to_dict()))
	if "draft" in main.screen:
		main.screen.draft = ""  # what is left of a static variable after a restart
	App.run = RunController.new(RunState.from_dict(saved))
	main._swap("won", false)
	await _settle()
	_expect(main.screen._edit.text == "Hi", "the slip is blank again")


func drill_giving_up_and_starting_over() -> void:
	await _stage("table")
	main.open_sheet(PauseSheet.new())
	await _settle()
	await tap(center(button("Give up this run")))
	await _settle()
	turn()
	await _settle()
	await tap(center(button("Give up")))
	await _settle()
	_expect(main.screen_name == "over" and App.run.s.gave_up, "giving up led to " + main.screen_name)
	await _stage("title")
	await tap(center(button("New run")))
	await _settle()
	await tap(center(button("Start over")))
	await _settle()
	_expect(main.screen_name == "ticket" and App.run == null, "starting over led to " + main.screen_name)


# --- The first run ----------------------------------------------------------------------------------------------------

const LESSONS: PackedStringArray = ["target", "plate", "ticket", "pick", "crack", "meal", "factors", "miss", "neighbor", "patterns", "gap",
	"fortune", "futures", "sum", "growth", "sealed", "keep", "loop", "two", "box", "later", "send", "done"]


func _begin_lessons() -> void:
	await _stage("title_new")
	await tap(center(button("Take a seat")))
	await _settle()
	_expect(main.screen_name == "how" and App.run == null, "the first run starts with " + main.screen_name)
	await tap(center(button("Show me")))
	await _settle()


## Plays on until something is explained, and says what.
func _next_lesson() -> String:
	for i in 40:
		await frames(15)
		if main.guide._shown:
			return main.guide.step.id
		if main._moving or main.guide.busy() or (main.screen_name == "table" and main.screen._score):
			continue
		match main.screen_name:
			"dawn": await tap(center(button("Sit down")))
			"shop": await tap(center(button("Start day")))
			"slips": await tap(center(main.screen._cookie), 40)
			"table":
				await tap(center(main.screen._plate().cards[0]))
				await _settle()
				await tap(center(button("Crack")))
	return ""


func _do_as_told() -> void:
	var step := main.guide.step
	await tap(center(main.guide._next if step.ask == "" else step.press.filter(Coach.ready).back()))


func _go_to_lesson(id: String) -> void:
	await _begin_lessons()
	for step in LESSONS.size() * 2:
		if await _next_lesson() == id:
			return
		if main.guide._shown:
			await _do_as_told()
	_expect(false, "the drill never got to lesson '%s'" % id)


func _so_far() -> Array:
	return [main.screen_name, main.sheet, App.profile.heard.size(), App.run.s.commands.size(), main.screen.keep()]


## Presses everything except what a lesson asks for.
func _poke_around() -> void:
	var guide := main.guide
	var open: Array = guide.step.press + [guide._next, main.screen.pause_button()]
	var before := _so_far()
	for c: Control in main.screen.find_children("*", "Control", true, false):
		var at := center(c)
		if not c.is_visible_in_tree() or c.mouse_filter != Control.MOUSE_FILTER_STOP:
			continue
		if open.any(func(o: Control) -> bool: return o and o.is_visible_in_tree() and o.get_global_rect().has_point(at)):
			continue
		await tap(at)
		await frames(1)
		if _so_far() != before:
			problems.append("during lesson '%s' something else could be pressed at %s" % [guide.step.id, at])
			return


func drill_the_first_run_teaches_everything_in_order() -> void:
	for way: String in ["by touch", "by keyboard"]:
		App.settings.values.text_size = 0 if way == "by touch" else 2
		await _begin_lessons()
		var order: PackedStringArray = []
		for step in LESSONS.size() * 2:
			if App.profile.taught:
				break
			var id := await _next_lesson()
			if order.is_empty() or order[-1] != id:
				order.append(id)
			if id == "":
				break
			_look("%s, lesson '%s'" % [way, id])
			if way == "by touch":
				await _poke_around()
				await _do_as_told()
			else:
				await press_key(KEY_ENTER)
			await frames(2)
		_expect(order == LESSONS, "%s the lessons were %s" % [way, order])
		await _settle()
		_expect(not main.guide.busy() and App.run.s.day == 2 and App.run.s.phase == Phase.TABLE, "%s: nobody is on their own after the last lesson" % way)
		main.show_screen("title")
		await _settle()
		App.run = null
		main.new_run()
		await _settle()
		_expect(main.screen_name == "ticket", "%s: the next run starts with %s" % [way, main.screen_name])
		turn()
	App.settings.values.text_size = 0


func drill_a_lesson_survives_interruptions() -> void:
	for id: String in ["ticket", "crack", "sum", "keep"]:
		await _go_to_lesson(id)
		var before := App.profile.heard.size()
		for what: String in ["turning", "turning back", "the menu", "the settings"]:
			if what.begins_with("turning"):
				turn()
			else:
				if main.screen.pause_button():
					await tap(center(main.screen.pause_button()))
				else:
					await press_key(KEY_ESCAPE)
				await _settle()
				_expect(main.sheet is PauseSheet, "no menu during lesson '%s'" % id)
				if what == "the menu":
					await press_key(KEY_ESCAPE)
				else:
					await tap(center(button("Settings")))
					await _settle()
					await tap(center(main.screen._bar._back))
			await _settle()
			await _settle()
			_expect(main.guide._shown and main.guide.step.id == id and App.profile.heard.size() == before, "%s: lesson '%s' became '%s'" % [what, id, main.guide.step.get("id", "nothing")])
			_look("after %s, lesson '%s'" % [what, id])


## The first lesson after a launch has not been on the screen yet when someone is quick.
func drill_pausing_before_the_first_lesson() -> void:
	for scene: String in ["title_new", "shop"]:
		await restart()
		await _stage(scene)
		App.profile.heard = {}
		if scene == "title_new":
			await tap(center(button("Take a seat")))
			await _settle()
			await tap(center(button("Show me")))
		else:
			main._swap("shop", true)
		for i in 200:
			if main.guide.busy() and not main.guide._shown and not main._moving:
				break
			await frames(1)
		_expect(main.guide.busy() and not main.guide._shown, "%s: the drill was too late" % scene)
		_expect(not main.guide._next.is_visible_in_tree(), "%s: a button without a lesson is on the screen" % scene)
		var here := main.screen_name
		await tap(center(main.screen.pause_button()))
		await _settle()
		_expect(main.sheet is PauseSheet, "%s: no menu before the first lesson" % scene)
		await tap(center(button("Settings")))
		await _settle()
		await tap(center(main.screen._bar._back))
		await _settle()
		_expect(main.screen_name == here, "%s: there is no way back from the settings" % scene)


func drill_double_tap_on_next_reads_one_lesson() -> void:
	for pair: Array in [["plate", "ticket"], ["factors", "miss"], ["patterns", "gap"]]:
		await _go_to_lesson(pair[0])
		var before := App.profile.heard.size()
		await _double_tap(center(main.guide._next))
		await _settle()
		_expect(App.profile.heard.size() == before + 1 and main.guide.step.id == pair[1], "a double tap skipped from '%s' to '%s'" % [pair[0], main.guide.step.id])
		_expect(main.screen.picked == -1, "the second tap on Next in '%s' picked a cookie" % pair[0])


func drill_dragging_during_a_lesson() -> void:
	await _go_to_lesson("pick")
	var before := _moves()
	var row := center(main.screen._meal[1])
	await drag(center(main.screen._plate().cards[1]), row)
	await _settle()
	_expect(_moves() == before and main.guide.step.id == "pick", "a cookie in the dark could be dragged")
	await drag(center(main.screen._plate().cards[0]), row)
	_expect(_moves() == before + 1 and await _next_lesson() == "meal", "dragging the 7 to the meal did not crack it")
	await _go_to_lesson("two")
	await drag(center(main.screen._plate().cards[0]), center(main.screen._box))
	await _settle()
	_expect(not App.run.s.boxed() and main.guide.step.id == "two", "a cookie could be boxed before the box was explained")


## Nothing may be asked for that cannot be paid, and only the free cookie has to be kept.
func drill_the_first_shop_can_always_be_left() -> void:
	await _go_to_lesson("loop")
	await _do_as_told()
	await _settle()
	App.run.s.cash = 6
	main.screen._refresh()
	await tap(center(main.screen._sealed[1]))
	await _settle()
	await tap(center(button("Crack it")))
	await _settle()
	await tap(center(main.screen._cookie), 40)
	await _settle()
	await _settle()
	_expect(not main.guide.busy(), "a cookie that was paid for brought lesson '%s'" % main.guide.step.get("id", ""))
	await tap(center(button("Leave all three")))
	await _settle()
	_expect(main.screen_name == "shop" and App.run.s.fortunes.size() == 2, "the slips of a second cookie could not be left")
	App.run.s.cash = 2
	main.screen._refresh()
	await tap(center(button("Fresh batch")))
	await _settle()
	_expect(App.run.s.restocks == 1 and not main.guide.busy(), "a fresh batch brought lesson '%s'" % main.guide.step.get("id", ""))
	await tap(center(button("Start day 2")))
	await _settle()
	_expect(App.run.s.day == 2, "without money there is no way out of the first shop")


## The guided run can end before charms, orders and curses come up.
func drill_later_lessons_come_in_any_run() -> void:
	for c: Array in [["shop", ["charms", "orders"]], ["dawn_curse", ["curse"]], ["shop", []]]:
		var known: Dictionary = {} if c[0] != "shop" or not c[1].is_empty() else {"charms": true, "orders": true}
		await _stage(c[0])
		App.profile.heard = known
		var order: Array = []
		for i in 4:
			await _settle()
			if main.guide._shown:
				order.append(main.guide.step.id)
				_look("lesson '%s' in a normal run" % main.guide.step.id)
				await _do_as_told()
		_expect(order == c[1], "%s explained %s instead of %s" % [c[0], order, c[1]])
	await _stage("shop")
	App.profile.taught = false
	App.profile.heard = {}
	await _settle()
	_expect(not main.guide.busy(), "someone who has not had the first lessons gets the later ones")


func drill_choosing_a_slip_with_keys() -> void:
	await _go_to_lesson("keep")
	for c: Array in [[KEY_ENTER, 0], [KEY_DOWN, 1], [KEY_DOWN, 2], [KEY_DOWN, 0], [KEY_UP, 2]]:
		await press_key(c[0])
		await _settle()
		_expect(main.screen._chosen == c[1], "%s picked slip %d instead of %d" % [OS.get_keycode_string(c[0]), main.screen._chosen, c[1]])
	var wanted: int = App.run.s.slips[2]
	await press_key(KEY_ENTER)
	await _settle()
	_expect(App.run.s.fortunes.has(wanted), "Enter did not keep the slip that was picked")


func drill_every_lesson_fits_every_window() -> void:
	for c: Array in [[Vector2i(750, 1334), 1], [Vector2i(750, 1334), 2], [Vector2i(1668, 2420), 2], [Vector2i(1440, 900), 1], [Vector2i(1280, 800), 2],
			[Vector2i(1920, 1080), 2]]:
		(view as SubViewport).size = c[0]
		App.settings.values.text_size = c[1]
		await _begin_lessons()
		for step in LESSONS.size() * 2:
			if App.profile.taught:
				break
			var id := await _next_lesson()
			_look("%s, text size %d" % [c[0], c[1]])
			if id != "":
				await _do_as_told()
				await frames(2)
		_expect(App.profile.taught, "%s: the lessons did not end" % c[0])
	App.settings.values.text_size = 0


## Which fortunes the first cookie hides is up to the seed. The three longest leave the least room.
func drill_the_longest_first_cookie_leaves_room_for_words() -> void:
	App.settings.values.text_size = 2
	(view as SubViewport).size = Vector2i(750, 1334)
	await _go_to_lesson("keep")
	var width: float = main.screen._slips[0].size.x
	var heights := {}
	for f in Content.fortunes.size():
		if Content.fortunes[f].rarity == Content.Rarity.COMMON:
			main.screen._slips[0].show_fortune(f)
			heights[f] = main.screen._slips[0].natural_height(width)
	var longest := heights.keys()
	longest.sort_custom(func(a: int, b: int) -> bool: return heights[a] > heights[b])
	App.run.s.slips.assign(longest.slice(0, 3))
	main._swap("slips", false)
	_open_and_choose()
	await _settle()
	_expect(main.guide._shown and main.guide.step.id == "keep", "the lesson is gone")
	for c: Control in main.guide.step.press:
		_expect(not c.get_global_rect().intersects(main.guide._card.get_rect()), "the words lie on %s" % _words(c))
	App.settings.values.text_size = 0


func drill_giving_up_the_first_run_brings_the_lessons_back() -> void:
	await _go_to_lesson("factors")
	await tap(center(main.screen._pause))
	await _settle()
	await tap(center(button("Give up this run")))
	await _settle()
	await tap(center(button("Give up")))
	await _settle()
	await tap(center(button("New run")))
	await _settle()
	_expect(main.screen_name == "how", "after giving up the first run the next one starts with " + main.screen_name)
	await tap(center(button("Show me")))
	_expect(await _next_lesson() == "target" and App.profile.heard.is_empty(), "the lessons did not start over")


# --- Setting up a run -------------------------------------------------------------------------------------------------

func drill_a_long_seed_has_room() -> void:
	for text in 3:
		App.settings.values.text_size = text
		await _stage("ticket")
		main.screen._set_seed("WWWW-WWWW-WWW")
		await _settle()
		var words := Draw.width(main.screen._curse.text, main.screen._curse.minimum_font_size, Style.Face.SANS)
		_expect(main.screen._curse.position.x > main.screen._seed_label.get_rect().end.x, "text size %d: the seed runs into the curse" % text)
		_expect(main.screen._curse.size.x >= words, "text size %d: no room for the curse next to a long seed" % text)
	App.settings.values.text_size = 0


# --- Mouse and keyboard -----------------------------------------------------------------------------------------------

func drill_enter_after_clicking_send_back() -> void:
	touch = false
	await _stage("table")
	for state: String in ["after a double click", "after clicking it greyed out"]:
		if state.contains("greyed"):
			App.run.s.send_backs = 0
			main.screen._sync_tray()
			await _settle()
		await _double_tap(center(main.screen._send))
		await _settle()
		await tap(center(main.screen._plate().cards[0]))
		await _settle()
		var left := App.run.s.send_backs
		var cracked := App.run.s.cracks
		await press_key(KEY_ENTER)
		await _settle()
		_expect(App.run.s.send_backs == left, "Enter sent another plate back " + state)
		_expect(App.run.s.cracks == cracked + 1, "Enter did not crack the cookie " + state)


# --- Scoring at normal speed ------------------------------------------------------------------------------------------

func drill_skipping_the_sum() -> void:
	await _stage("table_last")
	main.screen._pick(0)
	await _settle()
	await tap(center(button("Crack")))
	await frames(30)
	var view_: ScoreView = main.screen._score
	_expect(view_ != null and view_._playing, "the sum is not being told")
	await tap(main.units / 2.0)
	await frames(2)
	_expect(not view_._playing and view_._total.text == Style.number(App.run.last_result.luck), "a tap did not finish the sum")
	_expect(App.run.s.phase == Phase.SCORED and main.screen._score == view_, "the same tap also moved on")


# --- Sound ------------------------------------------------------------------------------------------------------------

## A recording can carry loop points of its own. Played as an effect it must still end, or it repeats until its player is reused.
func drill_every_effect_ends() -> void:
	Sfx.silent = false
	for file in DirAccess.get_files_at("res://assets/audio"):
		if file.ends_with(".wav.import"):
			var sound: AudioStreamWAV = Sfx._stream(file.trim_suffix(".wav.import"))
			_expect(sound.loop_mode == AudioStreamWAV.LOOP_DISABLED, "%s repeats forever" % file.trim_suffix(".import"))
	Sfx._streams.clear()
	Sfx.silent = true


# --- Reading ----------------------------------------------------------------------------------------------------------

func drill_the_header_of_the_table_has_room() -> void:
	for way: String in ["upright", "small", "sideways"]:
		(view as SubViewport).size = {"upright": PHONE, "small": Vector2i(750, 1334), "sideways": TABLET}[way]
		for text in 3:
			App.settings.values.text_size = text
			for meal in 3:
				await Staging.stage("table", main)
				App.run.s.meal_index = meal
				App.run.s.day = 12
				App.run.s.cash = 128
				main._swap("table", false)
				await frames(2)
				var t := main.screen
				var where := "%s, text size %d, %s" % [way, text, Content.MEAL_NAMES[meal]]
				var day: float = t._header.position.x + Draw.width(t._header.text, Style.px(16), Style.Face.BLACK)
				var words: float = t._header_sub.get_rect().end.x if t._header_sub.visible else day
				_expect(words < t._money.position.x and t._money.get_rect().end.x < t._bag.get_rect().get_center().x - GameButton.Glyph.KEY / 2.0,
						"%s: the header runs into the money" % where)
				_expect(t._pause.get_rect().get_center().y + GameButton.Glyph.KEY / 2.0 <= t._goal.position.y, "%s: the buttons lie on the target" % where)
	App.settings.values.text_size = 0


## A list that is too long for the screen brings a bar, and that must not lie on anything in the list.
func drill_scroll_bars_have_a_place_of_their_own() -> void:
	(view as SubViewport).size = Vector2i(750, 1334)
	App.settings.values.text_size = 2
	for scene: String in ["settings", "journal", "journal_numbers", "shop", "glossary", "patterns"]:
		await _stage(scene)
		if scene == "settings":
			main.screen._add("Haptics", "", main.screen.get_script().Toggle.new("haptics"))  # what only a phone and Cookie Test have
			main.screen._body.add_child(main.screen._playtest_block())
			await _settle()
		var bars := 0
		for list: ScrollContainer in main.find_children("*", "ScrollContainer", true, false):
			var bar := list.get_v_scroll_bar()
			if not bar.is_visible_in_tree():
				continue
			bars += 1
			_expect(main.get_global_rect().encloses(bar.get_global_rect()), "%s: the scroll bar leaves the screen" % scene)
			for c: Control in list.get_child(0).find_children("*", "Control", true, false):
				if c.is_visible_in_tree() and c.get_global_rect().intersects(bar.get_global_rect()):
					problems.append("%s: the scroll bar lies on %s" % [scene, c.accessibility_name if c.accessibility_name != "" else str(c.name)])
					break
		_expect(bars > 0, "%s: the drill found nothing to scroll" % scene)
	App.settings.values.text_size = 0


func drill_every_fortune_can_be_read() -> void:
	var all := range(Content.fortunes.size())
	for text in 3:
		App.settings.values.text_size = text
		for way: String in ["upright", "sideways", "small"]:
			if way == "small":
				(view as SubViewport).size = Vector2i(750, 1334)
				await frames(3)
			for first: int in all:
				await Staging.stage("first_fortune", main)
				for i in 3:
					main.screen._slips[i].show_fortune(all[(first + i) % all.size()])
				main.screen.arrange()
				_look("first fortune %s, text size %d" % [way, text])
				await Staging.stage("slips", main)
				App.run.s.slips.assign([first, all[(first + 1) % all.size()], all[(first + 2) % all.size()]])
				main._swap("slips", false)
				_open_and_choose()
				_look("slips %s, text size %d" % [way, text])
			for scene: String in ["shop", "table", "slips"]:
				for first in range(0, all.size(), 5):
					await Staging.stage(scene, main)
					var s := App.run.s
					s.fortunes.assign(all.slice(first, first + 5))
					s.ages.assign(s.fortunes.map(func(_f: int) -> int: return 1))
					s.slips.assign(all.slice(first, first + 3))
					App.run._env = null
					main._swap(scene, false)
					if scene == "slips":
						_open_and_choose()
					await frames(3)
					_look("%s %s, text size %d" % [scene, way, text])
				if scene == "shop":
					for f: int in all:
						main.screen._slip.show_slip(f, 7, false, true)
						_look("open slip %s, text size %d" % [way, text])
			if way != "small":
				turn()
				await frames(3)
		(view as SubViewport).size = PHONE
		await frames(3)
	App.settings.values.text_size = 0


func _look(where: String) -> void:
	for p in layout_problems():
		if not problems.has(where + ": " + p):
			problems.append(where + ": " + p)
