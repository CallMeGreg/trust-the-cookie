extends Screen
## The day table. One plate, one decision. The run changes at once; what follows here is only the telling of it, so a tap
## during any animation jumps to its end and is then handled normally. Tapping a cookie picks it and tapping it again lets go
## of it; only the buttons, a drag or a key commit to anything.

enum Mode { CHOOSE, BOXING, CHARM, SCORED }

const BOX := RunController.BOX_SLOT

var run: RunController
var s: RunState
var picked := -1
var mode := Mode.CHOOSE
var busy := false

var _header := Style.label("", 16, Style.Face.BLACK)
var _header_sub := Style.label("", 14, Style.Face.SANS, Style.CREAM_SOFT)
var _money := Pill.plain()
var _bag := GameButton.Glyph.new("cookie", "Cookies left", true)
var _pause := GameButton.Glyph.new("pause", "Pause", true)
var _goal := GoalBar.new()
var _factors := FactorPanel.new()
var _fortunes: Array[FortuneSlip] = []
var _ticket := TicketStrip.new()
var _meal: Array[MealSlip] = []
var _tray_layer := Control.new()
var _plates: Array[PlateView] = []
var _front := 0
var _box := BoxView.new()
var _charms: Array[CharmTile] = []
var _send := GameButton.new("Send back", GameButton.Look.DARK, "3 left", "send_back")
var _whisper := Rich.new(14.0, Style.CREAM, HORIZONTAL_ALIGNMENT_CENTER)
var _whisper_back := Style.panel(Style.box(Color(0.05, 0.015, 0.01, 0.55), Color.TRANSPARENT, 0.0, 8.0))
var _crack := GameButton.new("Crack", GameButton.Look.PRIMARY, " ")
var _box_it := GameButton.new("Box", GameButton.Look.PAPER, " ", "box")
var _answers: Array[GameButton] = []  # what may go in the empty box after a crack, one for each place on the plate
var _leave := GameButton.new("Leave them", GameButton.Look.DARK)
var _charm_panel: CharmPanel
var _score: ScoreView
var _peek := Control.new()
var _notice := ""  # said once, on the next plate
var _words_since := -1.0  # when the line of advice took the place of the buttons
# landscape only
var _fortune_title := Style.label("Fortunes", 13, Style.Face.BOLD, Style.CREAM_SOFT)
var _meal_tabs := MealTabs.new()
var _side_panel := Style.table_panel()
var _patterns := PatternTable.new()
var _side_title := Style.label("Patterns", 15, Style.Face.BOLD)
var _side_grid := NumberGrid.new()


func mood() -> String:
	return ["breakfast", "lunch", "dinner"][App.run.s.meal_index] if App.run else "dinner"


func build() -> void:
	run = App.run
	s = run.s
	for i in 5:
		var f := FortuneSlip.new(FortuneSlip.Mode.LARGE if wide else FortuneSlip.Mode.SMALL)
		f.tapped.connect(_open_fortune.bind(i))
		_fortunes.append(f)
		add_child(f)
	for c: Control in [_header, _header_sub, _money, _bag, _pause, _goal, _factors, _fortune_title, _meal_tabs, _side_panel, _side_title,
			_patterns, _side_grid]:
		add_child(c)
	_side_panel.visible = wide
	_patterns.show_needs = false
	add_child(_tray_layer)
	_tray_layer.mouse_filter = MOUSE_FILTER_IGNORE
	for i in 2:
		var p := PlateView.new()
		p.visible = false
		_plates.append(p)
		_tray_layer.add_child(p)
		for slot in 3:
			var card := p.cards[slot]
			card.tapped.connect(_on_card.bind(i, slot))
			card.dragging.connect(_on_drag.bind(i, slot))
			card.dropped.connect(_on_drop.bind(i, slot))
	add_child(_ticket)
	for i in 5:
		var m := MealSlip.new()
		_meal.append(m)
		add_child(m)
	_peek.mouse_filter = MOUSE_FILTER_IGNORE
	_peek.draw.connect(_draw_peek)
	add_child(_peek)
	for c: Control in [_box, _send, _whisper_back, _whisper, _crack, _box_it]:
		add_child(c)
	for i in 3:
		var b := GameButton.new("Box", GameButton.Look.PAPER, "", "box")
		b.pressed.connect(_answer.bind(i))
		_answers.append(b)
		add_child(b)
	add_child(_leave)
	_whisper_back.gui_input.connect(_on_whisper)
	for i in 2:
		var t := CharmTile.new()
		t.tapped.connect(_use_charm.bind(i))
		_charms.append(t)
		add_child(t)
	_box.tapped.connect(_on_box)
	_send.pressed.connect(_send_back)
	_crack.quiet = true
	_crack.pressed.connect(_commit)
	_box_it.pressed.connect(_second_action)
	_leave.pressed.connect(_second_action)
	_bag.pressed.connect(func() -> void: main.open_sheet(BagSheet.new()))
	_pause.pressed.connect(func() -> void: main.open_sheet(PauseSheet.new()))
	_ticket.tapped.connect(func() -> void: main.open_sheet(FactorSheet.new(2, _aimed())))
	_factors.asked.connect(_ask_factor)
	_sync(false)
	if s.phase == RunState.Phase.SCORED:
		_open_score(false)


func enter() -> void:
	Sfx.music("table")
	Sfx.ambience(s.day)
	if _score:
		return
	_plate().slide_in(0.05)
	Sfx.play("plate_in", 0.0, 1.0, 0.05)
	if App.playtest:
		App.playtest.plate_shown()


func keep() -> Dictionary:
	if _charm_panel:
		return {"charm": _charm_panel.index, "slot": _charm_panel.slot, "value": _charm_panel.value}
	return {"picked": picked}


func restore(kept: Dictionary) -> void:
	if kept.has("charm"):
		_open_charm(kept.charm)
		_charm_panel.show_aim(kept.slot, kept.value)
	elif kept.picked != -1 and not _score:
		picked = kept.picked
		_show_pick()
		_refresh(false)


func pause_button() -> Control:
	return _pause


func back() -> void:
	if mode == Mode.CHARM:
		_close_charm()
	elif picked >= 0:
		_pick(-1)
	else:
		main.open_sheet(PauseSheet.new())


# --- Layout -----------------------------------------------------------------------------------------------------------

func arrange() -> void:
	if wide:
		_arrange_wide()
	else:
		_arrange_tall()
	_money.size = _money.natural()
	if _score:
		_hide_table()
		_score.arrange(area, wide)
	if _charm_panel:
		_charm_panel.arrange(_charm_area())


var _tray_area := Rect2()
var _action_area := Rect2()


## The charm panel leaves the box in view: the cookie inside it can be changed too.
func _charm_area() -> Rect2:
	var r := _tray_area.grow_individual(0, 40, 0, -4) if wide else _tray_area.merge(_action_area)
	return _beside_box(r) if Lesson.box_open(s) else r


## What the box leaves free of a rectangle.
func _beside_box(r: Rect2) -> Rect2:
	var taken := _box.size.x + (16.0 if wide else 8.0)
	r.size.x -= taken
	if not App.settings.values.left_handed:
		r.position.x += taken
	return r


func _arrange_tall() -> void:
	var ts := minf(App.settings.text_scale(), 1.3)
	var x := area.position.x
	var w := area.size.x
	var y := area.position.y
	var gap := 8.0
	var bare := _no_fortunes_yet()
	var fortunes := 0.0 if bare else 63.0
	var heights := {"header": maxf(30.0 * ts, GameButton.Glyph.KEY), "goal": 20.0 * ts + 15.0, "factors": 54.0 * ts, "fortunes": fortunes, "ticket": 58.0, "meal": 70.0,
		"tray": 92.0, "action": 88.0 * ts}
	var used := gap * 7.0
	for k: String in heights:
		used += heights[k]
	var spare := area.size.y - used
	var plate := clampf(spare, 168.0, 300.0)
	if spare > 300.0:  # very tall phones: give the extra room to the things you read most
		var extra := minf((spare - 300.0) / 3.0, 16.0)
		heights.ticket += extra
		heights.meal += extra
	var pad := maxf(area.size.y - used - plate - (heights.ticket - 58.0) - (heights.meal - 70.0), 0.0) / 2.0

	_place_header(x, y, w, heights.header)
	y += heights.header + gap * 0.5
	put(_goal, x, y, w, heights.goal)
	y += heights.goal + gap
	put(_factors, x, y, w, heights.factors)
	y += heights.factors + gap
	var cell := (w - 6.0 * 4.0) / 5.0
	for i in 5:
		_fortunes[i].visible = not bare
		put(_fortunes[i], x + i * (cell + 6.0), y, cell, 63.0)
	y += fortunes + (gap if fortunes > 0.0 else 0.0)
	put(_ticket, x, y, w, heights.ticket)
	y += heights.ticket + gap
	for i in 5:
		put(_meal[i], x + i * (cell + 6.0), y, cell, heights.meal)
	y += heights.meal + gap * 0.5 + pad
	for p in _plates:
		put(p, x, y, w, plate)
	put(_peek, x, y - 2.0, w, 20.0)
	var bottom := area.end.y
	_action_area = Rect2(x, bottom - heights.action, w, heights.action)
	_tray_area = Rect2(x, _action_area.position.y - gap - heights.tray, w, heights.tray)
	_place_tray(_tray_area)
	_place_action(_action_area)
	_fortune_title.visible = false
	_meal_tabs.visible = false
	_side_title.visible = false
	_patterns.visible = false
	_side_grid.visible = false


## On the guided first day the fortune slip slides in with the plate that first uses it.
func _no_fortunes_yet() -> bool:
	return s.lesson and s.day == 1 and s.meal_index == 0 and s.meal.size() < 4


func _arrange_wide() -> void:
	var gap := 12.0
	var h := area.size.y
	var top := area.position.y
	var left_w := clampf(area.size.x * 0.215, 236.0, 300.0)
	var right_w := clampf(area.size.x * 0.262, 290.0, 360.0)
	var lx := area.position.x
	var rx := area.end.x - right_w
	var cx := lx + left_w + 26.0
	var cw := rx - 26.0 - cx
	# left: fortunes and charms
	_fortune_title.visible = true
	put(_fortune_title, lx, top, left_w, 20)
	var charms_h := 118.0
	var room := h - 24.0 - charms_h - gap
	var each := (room - gap * 4.0) / 5.0
	var y := top + 24.0
	for i in 5:
		var f := _fortunes[i]
		f.visible = true
		var fh := minf(maxf(f.natural_height(left_w), 84.0), each) if f.fortune >= 0 else minf(each, 84.0)
		put(f, lx, y, left_w, fh)
		y += fh + gap
	_tray_area = Rect2(cx, area.end.y - 128.0, cw, 128.0)
	for i in 2:
		put(_charms[i], lx + i * (left_w + gap) / 2.0, area.end.y - charms_h, (left_w - gap) / 2.0, charms_h)
	# middle: ticket, meal, plate, box, action, send back
	put(_ticket, cx, top, cw, 74.0)
	var cell := (cw - 12.0 * 4.0) / 5.0
	var meal_h := clampf(h * 0.16, 104.0, 140.0)
	for i in 5:
		put(_meal[i], cx + i * (cell + 12.0), top + 74.0 + 14.0, cell, meal_h)
	var plate_top := top + 74.0 + 14.0 + meal_h + 14.0
	var plate_h := minf(_tray_area.position.y - 18.0 - plate_top, cw * 0.62)
	var free := _tray_area.position.y - 18.0 - plate_top - plate_h
	for p in _plates:
		put(p, cx + cw * 0.04, plate_top + free * 0.5, cw * 0.92, plate_h)
	put(_peek, cx, plate_top - 6.0, cw, 22.0)
	_place_tray(_tray_area)
	_action_area = Rect2(cx + (140.0 if App.settings.values.left_handed else 156.0), _tray_area.position.y + 4.0, cw - 296.0, _tray_area.size.y - 8.0)
	_place_action(_action_area)
	# right: status
	_place_header(rx, top, right_w, 34.0)
	y = top + 34.0 + 6.0
	put(_goal, rx, y, right_w, 40.0)
	y += 40.0 + 14.0
	_meal_tabs.visible = true
	put(_meal_tabs, rx, y, right_w, 58.0)
	y += 58.0 + 14.0
	put(_factors, rx, y, right_w, 74.0)
	y += 74.0 + 14.0
	put(_side_panel, rx, y, right_w, area.end.y - y)
	put(_side_title, rx + 14.0, y + 8.0, right_w - 28.0, 26.0)
	_side_title.visible = true
	put(_patterns, rx + 10.0, y + 38.0, right_w - 20.0, area.end.y - y - 48.0)
	var grid_w := right_w - 28.0
	put(_side_grid, rx + 14.0, y + 42.0, grid_w, minf(NumberGrid.natural_height(grid_w), area.end.y - y - 56.0))


func _place_header(x: float, y: float, w: float, h: float) -> void:
	_header.position = Vector2(x, y)
	_header.size = Vector2(w, h)
	put(_pause, x + w - 43.0, y + h / 2.0 - 25.0, 50, 50)
	put(_bag, x + w - 86.0, y + h / 2.0 - 25.0, 50, 50)
	_money.size = _money.natural()
	var right := x + w - (79.0 if _bag.visible else 36.0) - 10.0
	_money.position = Vector2(right - _money.size.x, y + (h - _money.size.y) / 2.0)
	var from := x + Draw.width(_header.text, Style.px(16), Style.Face.BLACK) + 8.0
	put(_header_sub, from, y, Draw.width(_header_sub.text, Style.px(14), Style.Face.SANS), h)
	_header_sub.visible = _header_sub.get_rect().end.x < _money.position.x - 6.0  # large text leaves no room for it


func _place_tray(r: Rect2) -> void:
	var box_w := 108.0 if not wide else 144.0
	var send_w := 104.0 if not wide else 128.0
	var left: bool = App.settings.values.left_handed
	var bx := r.position.x if not left else r.end.x - box_w
	var sx := r.end.x - send_w if not left else r.position.x
	put(_box, bx, r.position.y - (14.0 if not wide else 12.0), box_w, r.size.y + (14.0 if not wide else 12.0))
	put(_send, sx, r.position.y + 2.0, send_w, r.size.y - 4.0)
	if wide:
		return
	var inner_x := bx + box_w + 8.0 if not left else sx + send_w + 8.0
	var inner_w := r.size.x - box_w - send_w - 16.0
	for i in 2:
		put(_charms[i], inner_x + i * (inner_w + 6.0) / 2.0, r.position.y + 2.0, (inner_w - 6.0) / 2.0, r.size.y - 4.0)


func _place_action(r: Rect2) -> void:
	if wide and not _send.visible:
		r = r.grow_side(SIDE_LEFT if App.settings.values.left_handed else SIDE_RIGHT, 140.0)
	var button_h := 50.0 if not wide else 54.0
	var hint_h := r.size.y - button_h - 4.0
	if _buttons_shown():
		put(_whisper, r.position.x + 6.0, r.position.y, r.size.x - 12.0, hint_h)
		var y := r.end.y - button_h
		var split := (0.54 if wide else 0.6) if _box_it.visible else 1.0
		put(_crack, r.position.x, y, r.size.x * split - (8.0 if split < 1.0 else 0.0), button_h)
		put(_box_it, r.position.x + r.size.x * split, y, r.size.x * (1.0 - split), button_h)
		var row: Array[GameButton] = _answers.filter(func(b: GameButton) -> bool: return b.visible)
		row.append(_leave)
		var w := (r.size.x - 8.0 * (row.size() - 1)) / row.size()
		for i in row.size():
			row[i].title.maximum_font_size = Style.px(16 if row.size() < 4 else 13)  # the same for all of them
			put(row[i], r.position.x + i * (w + 8.0), y, w, button_h)
	else:
		put(_whisper, r.position.x + 14.0, r.position.y + 2.0, r.size.x - 28.0, r.size.y - 4.0)
	put_rect(_whisper_back, r.grow_individual(0, -1, 0, -1))
	var words := not _buttons_shown() and _whisper.visible
	if words and not _whisper_back.visible:
		_words_since = Taps.now
	_whisper_back.visible = words
	_whisper_back.mouse_filter = MOUSE_FILTER_STOP if run.is_last_cookie() else MOUSE_FILTER_IGNORE


func _buttons_shown() -> bool:
	return _crack.visible or _leave.visible


# --- Showing the state ------------------------------------------------------------------------------------------------

func _plate() -> PlateView:
	return _plates[_front]


func _aimed() -> int:
	return run.option(picked) if picked >= 0 else Cookie.NONE


func _tag_lit(cookie: int) -> bool:
	return run.tag_interest() >> Cookie.tag(cookie) & 1 == 1


## Puts every widget where the run says it is.
func _sync(animate := true) -> void:
	mode = Mode.BOXING if s.phase == RunState.Phase.BOXING else (Mode.SCORED if s.phase == RunState.Phase.SCORED else Mode.CHOOSE)
	_header.text = "Day %d · %s" % [s.day, Content.MEAL_NAMES[s.meal_index]] if not wide else "Day %d" % s.day
	_header_sub.text = "%d of %d" % [s.meal_index + 1, s.meals_max] if not wide else ""
	_money.set_text(Style.money(s.cash))
	_bag.visible = not (s.lesson and s.day == 1)
	_meal_tabs.show_day(run)
	_sync_plate()
	_sync_meal()
	_sync_tray()
	for i in 5:
		_fortunes[i].empty_text = "empty" if not wide else "empty slot"
		_fortunes[i].show_fortune(s.fortunes[i] if i < s.fortunes.size() else -1)
		_fortunes[i].set_asleep(i < s.fortunes.size() and s.asleep.has(s.fortunes[i]))
	_refresh(animate)


func _sync_plate() -> void:
	var p := _plate()
	p.visible = s.phase in [RunState.Phase.TABLE, RunState.Phase.BOXING]
	p.set_count(run.plate_size())
	p.crumbs.clear()
	_deal_into(p)


func _deal_into(p: PlateView) -> void:
	var env := run.env()
	p.set_count(run.plate_size())
	for slot in 3:
		var c: int = s.plate[slot] if slot < s.plate.size() else Cookie.NONE
		p.cards[slot].locked = false
		p.cards[slot].mouse_filter = MOUSE_FILTER_STOP
		if c == Cookie.NONE:
			p.cards[slot].show_cookie(c, false, 0, false, false)
		else:
			p.cards[slot].show_cookie(c, env.is_hit(c), env.hot[Cookie.num(c)], _tag_lit(c), env.is_blank(c))


func _sync_meal() -> void:
	var env := run.env()
	for i in 5:
		if i < s.meal.size():
			var c := s.meal[i]
			_meal[i].show_cookie(c, env.is_hit(c), _tag_lit(c), env.is_blank(c))
		else:
			_meal[i].show_empty(i == s.meal.size() and s.phase == RunState.Phase.TABLE, _four_hits())
		_meal[i].mark(false)


func _four_hits() -> bool:
	return s.meal.size() == 4 and s.meal.all(func(c: int) -> bool: return run.env().is_hit(c))


func _show_box() -> void:
	var env := run.env()
	_box.show_cookie(s.box, s.boxed() and env.is_hit(s.box), s.boxed() and _tag_lit(s.box), env.hot[Cookie.num(s.box)])


func _sync_tray() -> void:
	_box.visible = Lesson.box_open(s)
	_show_box()
	var charms_on := Lesson.charms_open(s)
	for i in 2:
		_charms[i].visible = charms_on or wide
		_charms[i].show_charm(s.charms[i] if i < s.charms.size() else -1, s.curse() == Content.Curse.FATE_SEALED)
	_send.visible = Lesson.send_back_open(s) and not (wide and s.phase == RunState.Phase.BOXING)  # the question needs its room
	_send.set_text_pair("Send back", "%d left" % s.send_backs)
	_send.disabled = not run.can_send_back()


## Everything that depends on which cookie is being looked at.
func _refresh(animate := true) -> void:
	var cookie := _aimed()
	var looking := cookie != Cookie.NONE and mode == Mode.CHOOSE
	var shown := run.preview(picked) if looking else run.standing()
	_factors.show_result(shown, looking, animate)
	var last_word := s.curse() == Content.Curse.LAST_WORD
	var banked := s.best_today if last_word else s.total
	_goal.show_values(s.target, banked if not last_word else 0, shown.luck, "Need", Style.number(run.need()), animate)
	var filled: Array[int] = []
	for c in s.meal:
		if run.env().is_hit(c) and not filled.has(Cookie.num(c)):
			filled.append(Cookie.num(c))
	_ticket.aimed = Cookie.num(cookie) if looking and run.env().is_hit(cookie) else 0
	_ticket.warming.clear()
	if looking and run.is_last_cookie() and run.clears(shown.luck):
		_ticket.warming.assign(run.growth_if_cracked(picked).heat)
	_ticket.show_ticket(s, filled, animate)
	var meal := s.meal.duplicate()
	if looking:
		meal.append(cookie)
	var doing := Contribution.all(run, meal)
	for i in s.fortunes.size():
		_fortunes[i].show_effect(doing[s.fortunes[i]][0], doing[s.fortunes[i]][1])
	_refresh_luck()
	_refresh_words(shown)
	if wide:
		_refresh_side(shown, looking)


func _refresh_luck() -> void:
	if not run.is_last_cookie():
		return
	for slot in run.options():
		var luck := run.preview(slot, false).luck
		if slot == BOX:
			_box.show_luck(luck, run.clears(luck))
		else:
			_plate().cards[slot].show_luck(luck, run.clears(luck))


func _refresh_words(shown: ScoreResult) -> void:
	var choosing := picked >= 0 and mode == Mode.CHOOSE
	_crack.visible = choosing
	_box_it.visible = choosing and picked != BOX and Lesson.box_open(s)
	_leave.visible = mode == Mode.BOXING
	for i in 3:
		_answers[i].visible = mode == Mode.BOXING and run.option(i) != Cookie.NONE
		_answers[i].set_text_pair("Box %d" % Cookie.num(run.option(i)))
	_whisper.visible = mode != Mode.CHARM
	if mode == Mode.BOXING:
		_leave.set_text_pair("Leave them" if _left_on_plate() > 1 else "Leave it")
		_whisper.say("[b]Your box is empty.[/b] Keep one for later?" if _left_on_plate() > 1 else "[b]Your box is empty.[/b] Keep this one for later?")
	elif choosing:
		var n := Cookie.num(_aimed())
		_crack.set_text_pair("Crack %d" % n, "cookie %d of %d" % [s.meal.size() + 1, Content.MEAL_SIZE])
		_box_it.set_text_pair("Box %d" % n, "swap with %d" % Cookie.num(s.box) if s.boxed() else ("for the next meal" if run.is_last_cookie() else "for later"))
		_whisper.say(_hint(_aimed(), shown))
	elif run.is_last_cookie():
		_whisper.say(_odds_text())
	else:
		_whisper.say(_idle_text())
	_send.highlight(run.is_last_cookie() and run.can_send_back() and not _any_clears())
	_place_action(_action_area)


func _left_on_plate() -> int:
	return s.plate.filter(func(c: int) -> bool: return c != Cookie.NONE).size()


func _idle_text() -> String:
	if _notice != "":
		return _notice
	if s.box != s.box_before and s.boxed():
		return "%d is in the box now. Crack one of the others." % Cookie.num(s.box)
	if not s.asleep.is_empty():
		var names := s.asleep.map(func(f: int) -> String: return Content.fortunes[f].name)
		return "[color=#dcc6a2]Asleep this meal: %s[/color]" % ", ".join(names)
	var tip := "Click a cookie, or press 1–3" if wide and not OS.has_feature("mobile") else "Tap a cookie"
	if App.settings.values.hints and s.meal.size() >= 2:
		var away := run.one_away().filter(func(a: Dictionary) -> bool: return a.numbers.size() <= 7).slice(0, 2)
		if not away.is_empty():
			tip = "One away: " + " ".join(away.map(func(a: Dictionary) -> String: return "%s with %s." % [Content.patterns[a.pattern].name, Rich.list(a.numbers)]))
	return "[color=#dcc6a2]%s[/color]" % tip


## Lists what would complete a pattern, never what to do.
func _hint(cookie: int, shown: ScoreResult) -> String:
	var env := run.env()
	var n := Cookie.num(cookie)
	var parts: PackedStringArray = []
	if env.is_hit(cookie):
		parts.append("[b]%d is a hit:[/b] +%d Ticket." % [n, env.hot[n]])
	elif env.is_blank(cookie):
		parts.append("Broken mirror: no Base, can't hit.")
	elif n == env.silenced:
		parts.append("%d is a miss today." % n)
	if s.meal.size() == 4:
		if run.clears(shown.luck):
			return "%s %s" % [Rich.gold("Clears the day."), _growth_text(run.growth_if_cracked(picked))]
		if shown.pattern_id > 0:
			parts.append("Scores [b]%s[/b]." % Content.patterns[shown.pattern_id].name)
		return " ".join(parts) if not parts.is_empty() else "No pattern, no hit."
	if App.settings.values.hints:
		var away := run.one_away(cookie).slice(0, 2)
		if not away.is_empty():
			var lines: PackedStringArray = []
			for a: Dictionary in away:
				var numbers: Array = a.numbers
				lines.append("%s with %s." % [Content.patterns[a.pattern].name, Rich.list(numbers) if numbers.size() <= 7 else "%d numbers" % numbers.size()])
			parts.append("One away: " + " ".join(lines))
	return " ".join(parts) if not parts.is_empty() else Content.TAG_NAMES[Cookie.tag(cookie)] + ". " + Cookie.event_text(cookie) + "."


## The odds line opens the bag with the clearing cookies marked.
func _on_whisper(event: InputEvent) -> void:
	if Taps.again and Taps.just(_words_since):
		return  # the second half of a double tap on the button that was here
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and run.is_last_cookie():
		Haptics.tap(Haptics.Tap.LIGHT)
		main.open_sheet(BagSheet.new())


## "7, 8 and 9 heat up. Short run grows to level 1."
func _growth_text(g: Dictionary) -> String:
	var heat: Array = g.heat
	var parts: PackedStringArray = []
	if heat.size() > 1:
		parts.append("[b]%s and %d[/b] heat up." % [", ".join(heat.slice(0, -1).map(str)), heat[-1]])
	elif heat.size() == 1:
		parts.append("[b]%d[/b] heats up." % heat[0])
	if g.pattern != Content.Pattern.LOOSE:
		parts.append("[b]%s[/b] grows to level %d." % [Content.patterns[g.pattern].name, s.levels[g.pattern] + 1])
	return " ".join(parts) if not parts.is_empty() else "Nothing grows."


func _any_clears() -> bool:
	return run.options().any(func(slot: int) -> bool: return run.clears(run.preview(slot, false).luck))


func _odds_text() -> String:
	var o := run.odds()
	if _any_clears():
		var ways := run.options().filter(func(slot: int) -> bool: return run.clears(run.preview(slot, false).luck)).size()
		return "[b]%s[/b] What wins gets stronger, so choose what should grow." % ("%d of these clear the day." % ways if ways > 1 else "One of these clears the day.") if ways > 1 \
				else "[b]One of these clears the day.[/b]"
	if not run.can_send_back():
		var more := s.meal_index + 1 < s.meals_max
		return "None of these clears the day. " + ("%s is still to come." % Content.MEAL_NAMES[s.meal_index + 1] if more else "No send-backs left.")
	if o.box:
		return "None of these clears the day yet. After a send-back, the [b]%d[/b] in your box would." % Cookie.num(s.box_before)
	if o.outs == 0:
		return "None of these clears the day, and nothing left in the bag would."
	return "[b]None of these clears the day.[/b] %d of the %d cookies left would. A fresh plate clears %s of the time." % [o.outs, o.left,
		Rich.gold("%d%%" % roundi(o.chance * 100.0))]


func _refresh_side(shown: ScoreResult, looking: bool) -> void:
	var odds := run.is_last_cookie()
	_patterns.visible = not odds
	_side_grid.visible = odds
	if odds:
		BagSheet.fill_grid(_side_grid, run)
		_side_title.text = "Bag: %d left" % (s.queue.size() - s.dealt)
	else:
		_side_title.text = "Patterns"
		_patterns.show_patterns(run, shown.pattern_id if looking else -1)


# --- Choosing ---------------------------------------------------------------------------------------------------------

func _interrupt() -> bool:
	Juice.finish_all()
	return not busy


func _on_card(plate_index: int, slot: int) -> void:
	if plate_index != _front or not _interrupt():
		return
	if mode == Mode.CHARM:
		_charm_panel.aim(slot)
	elif mode == Mode.BOXING:
		_keep(slot)
	else:
		_toggle(slot)


func _on_box() -> void:
	if not _interrupt():
		return
	if mode == Mode.CHARM:
		if s.boxed():
			_charm_panel.aim(BOX)
	elif mode == Mode.BOXING:
		if picked >= 0:
			_commit()
		else:
			Sfx.play("denied")
	elif not s.boxed():
		if picked >= 0:
			_second_action()
	else:
		_toggle(BOX)


## The same tap that picks a cookie lets go of it. Cracking has a button of its own.
func _toggle(slot: int) -> void:
	_pick(slot if picked != slot else -1)


func _pick(slot: int) -> void:
	if slot >= 0 and (run.option(slot) == Cookie.NONE or not _may(_box if slot == BOX else _plate().cards[slot])):
		return
	picked = slot
	_notice = ""
	if slot >= 0:
		Haptics.tap(Haptics.Tap.SELECT)
		Sfx.play("select")
	else:
		Sfx.play("deselect")
	_show_pick()
	_refresh()


func _show_pick() -> void:
	for i in 3:
		_plate().cards[i].select(picked == i, picked >= 0 and picked != i)
	_box.select(picked == BOX, picked >= 0 and picked != BOX and mode == Mode.CHOOSE)
	_box.invite(mode == Mode.BOXING)


func hush(on: bool) -> void:
	_whisper.modulate.a = 0.0 if on else 1.0
	_whisper_back.modulate.a = _whisper.modulate.a


## A lesson may leave only one thing to do. Touches cannot reach anything else, but keys and drags have to ask.
func _may(c: Control) -> bool:
	return main.guide.allows(c)


func _may_box(slot: int) -> bool:
	return Lesson.box_open(s) and _may(_answers[slot] if mode == Mode.BOXING else _box_it)


func _commit() -> void:
	if picked < 0 or not _interrupt():
		return
	if mode == Mode.BOXING and _may(_answers[picked]):
		_keep(picked)
	elif mode == Mode.CHOOSE and _may(_crack):
		_crack_cookie(picked)


func _answer(slot: int) -> void:
	if mode == Mode.BOXING and _interrupt():
		_keep(slot)


func _second_action() -> void:
	if not _interrupt():
		return
	if mode == Mode.BOXING and _may(_leave):
		run.leave()
		_box.invite(false)
		Sfx.play("deselect")
		_after_plate()
	elif mode == Mode.CHOOSE and picked >= 0 and picked != BOX and _may(_box_it):
		_swap(picked)


func _on_drag(at: Vector2, plate_index: int, slot: int) -> void:
	if plate_index != _front or mode == Mode.CHARM:
		return
	_box.invite(_may_box(slot) and _box.get_global_rect().grow(18.0).has_point(at))
	if picked != slot:
		picked = slot
		_refresh()


func _on_drop(at: Vector2, plate_index: int, slot: int) -> void:
	if plate_index != _front:
		return
	var card := _plate().cards[slot]
	_box.invite(false)
	if mode != Mode.CHARM and _may_box(slot) and _box.get_global_rect().grow(18.0).has_point(at):
		if mode == Mode.BOXING:
			_keep(slot)
		else:
			_swap(slot)
		return
	var row := _meal[0].get_global_rect().merge(_meal[4].get_global_rect()).grow(16.0)
	if mode == Mode.CHOOSE and row.has_point(at):
		_crack_cookie(slot)
		return
	if mode == Mode.BOXING:
		picked = -1  # nothing is picked here, the buttons ask
	card.return_home()
	_show_pick()


func _crack_cookie(slot: int) -> void:
	if s.phase != RunState.Phase.TABLE or run.option(slot) == Cookie.NONE:
		return
	if App.playtest:
		App.playtest.crack(run, slot)
	var cookie := run.option(slot)
	var hit := run.env().is_hit(cookie)
	var blank := run.env().is_blank(cookie)
	var index := s.meal.size()
	var card := _plate().cards[slot] if slot != BOX else null
	var from := card.slip_rect() if card else _box.slip_rect()
	picked = -1
	busy = true
	run.crack(slot)
	_notice = ""
	var snap := func() -> void:
		Haptics.crack(hit)
		Sfx.crack(index, hit)
	for i in 3:
		if i != slot:
			_plate().cards[i].select(false, false)
	if card:
		card.break_open(_plate().crumbs, snap)
	else:
		Sfx.play("box_open", -4.0)
		_box.break_open(_plate().crumbs, snap)
	_box.select(false, false)
	var slip := _meal[index]
	slip.show_cookie(cookie, hit, _tag_lit(cookie), blank)
	slip.z_index = 4
	var fly := Juice.fly_from(slip, from, 0.27, 0.05, 26.0)
	fly.chain().tween_callback(func() -> void:
		slip.z_index = 0
		Sfx.play("slip_land", -6.0)
		Juice.pop(slip, 0.09 if hit else 0.04, 0.2)
		if hit:
			_ticket.pop(Cookie.num(cookie)))
	busy = false
	if s.phase == RunState.Phase.BOXING:
		mode = Mode.BOXING
		_sync_tray()
		_show_pick()
		_refresh()
	else:
		_after_plate(0.2)


func _keep(slot: int) -> void:
	var card := _plate().cards[slot]
	var from := card.cookie_rect()
	if not run.keep(slot):
		return
	card.visible = false
	_show_box()
	_box.receive(from)
	_box.invite(false)
	_after_plate(0.1)


## Trades a plate cookie with the box. Free to undo until something is cracked.
func _swap(slot: int) -> void:
	var card := _plate().cards[slot]
	var from := card.cookie_rect()
	if not run.swap_box(slot):
		card.return_home()
		return
	picked = -1
	var env := run.env()
	_show_box()
	_box.receive(from)
	var out: int = s.plate[slot]
	if out == Cookie.NONE:
		card.show_cookie(out, false, 0, false, false)
	else:
		card.show_cookie(out, env.is_hit(out), env.hot[Cookie.num(out)], _tag_lit(out), env.is_blank(out))
		Juice.arrive(card, (_box.get_global_rect().get_center() - card.get_global_rect().get_center()) * 0.4, 0.06, 0.28)
		card.settle(0.14)
	_show_pick()
	_refresh()


func _send_back() -> void:
	if not _interrupt() or mode != Mode.CHOOSE or not run.can_send_back() or not _may(_send):
		return
	picked = -1
	var was := s.box
	run.send_back()
	_notice = ""
	if was != s.box:
		_notice = "Boxing takes a crack, so %s." % ("%d is back in the box" % Cookie.num(s.box) if s.boxed() else "the box is empty again")
	Haptics.tap(Haptics.Tap.MEDIUM)
	Sfx.play("sendback")
	_sync_tray()
	_next_plate(1.0, 0.0)


## The plate leaves; either the next one arrives or the meal is scored.
func _after_plate(delay := 0.0) -> void:
	picked = -1
	if s.phase == RunState.Phase.SCORED:
		mode = Mode.SCORED
		_whisper.visible = false
		var last := _plate()
		last.slide_out().finished.connect(last.hide)
		_open_score(true)
		return
	_sync_tray()
	_next_plate(-1.0, delay)


func _next_plate(direction: float, delay: float) -> void:
	mode = Mode.CHOOSE
	var old := _plate()
	_front = 1 - _front
	var fresh := _plate()
	fresh.visible = true
	fresh.crumbs.clear()
	Juice.reset(fresh)
	_deal_into(fresh)
	for card in old.cards:
		card.locked = true
	var leave := Juice.tween(old)
	leave.tween_interval(maxf(delay, 0.001))
	leave.tween_callback(func() -> void:
		if direction < 0.0:
			Sfx.play("plate_out", -7.0)
		old.slide_out(direction).finished.connect(func() -> void:
			if old != _plate():
				old.visible = false))
	fresh.slide_in(delay + 0.06)
	Sfx.play("plate_in", -3.0, 1.0, delay + 0.06)
	_sync_meal_next()
	_refresh()
	Juice.arrive(_whisper, Vector2.ZERO, delay + 0.2, 0.3)
	_peek.queue_redraw()
	if not _fortunes[0].visible and not _no_fortunes_yet() and not wide:
		arrange()
		Juice.arrive(_fortunes[0], Vector2(-70, 0), 0.12, 0.4)
		Sfx.play_any("slip_slide", 3, 0.0, 0.04, 0.12)
	Sfx.table_layers(s.meal_index, run.is_last_cookie() or s.curse() != Content.Curse.NONE)
	if App.playtest:
		App.playtest.plate_shown()


func _sync_meal_next() -> void:
	for i in range(s.meal.size(), 5):
		_meal[i].show_empty(i == s.meal.size(), _four_hits())


# --- Scoring ----------------------------------------------------------------------------------------------------------

func _open_score(animate: bool) -> void:
	_score = ScoreView.new()
	_score.main = main
	_score.run = run
	add_child(_score)
	_score.build()
	_score.arrange(area, wide)
	_score.done.connect(_leave_score)
	_pause.move_to_front()  # it stays in view, so it has to stay in reach
	var rects: Array[Rect2] = []
	for m in _meal:
		rects.append(m.get_global_rect())
	_hide_table()
	_score.play(rects, animate)


func _hide_table() -> void:
	var hide: Array[Control] = [_goal, _factors, _ticket, _box, _send, _whisper_back, _whisper, _crack, _box_it, _leave, _peek, _bag, _money]
	hide.append_array(_answers)
	hide.append_array(_fortunes)
	hide.append_array(_meal)
	hide.append_array(_charms)
	if wide:
		hide.append_array([_header, _fortune_title, _meal_tabs, _side_panel, _side_title, _patterns, _side_grid] as Array[Control])
	for c in hide:
		c.visible = false


func _leave_score() -> void:
	var outcome := s.outcome
	if _score == null or not run.proceed():
		return  # a second tap while the view is already leaving
	if outcome != RunState.Outcome.NEXT_MEAL:
		main.follow_run()
		return
	var old := _score
	_score = null
	Juice.finish_all()
	Juice.leave(old, Vector2(0, -30), 0.16).finished.connect(old.queue_free)
	for c: Control in [_goal, _factors, _ticket, _peek, _money]:
		c.visible = true
		Juice.arrive(c, Vector2(0, 12), 0.05, 0.24)
	for m in _meal:
		m.visible = true
	picked = -1
	_side_panel.visible = wide
	_header.visible = true
	_sync(false)
	arrange()
	main.backdrop.set_mood(mood(), s.day)
	_plate().slide_in(0.1)
	Sfx.play("plate_in", 0.0, 1.0, 0.1)
	Sfx.table_layers(s.meal_index, s.curse() != Content.Curse.NONE)
	if App.playtest:
		App.playtest.plate_shown()


# --- Charms -----------------------------------------------------------------------------------------------------------

func _use_charm(index: int) -> void:
	if not _interrupt() or mode != Mode.CHOOSE or not _may(_charms[index]):
		return
	if s.curse() == Content.Curse.FATE_SEALED:
		Sfx.play("denied")
		_whisper.say("Fate is sealed: no charms today.")
		return
	Sfx.play("select")
	_open_charm(index)
	Juice.arrive(_charm_panel, Vector2(0, 40), 0.0, 0.24)


func _open_charm(index: int) -> void:
	picked = -1
	_show_pick()
	mode = Mode.CHARM
	_charm_panel = CharmPanel.new()
	_charm_panel.changed.connect(_preview_charm)
	_charm_panel.aimed.connect(_on_charm_aim)
	_charm_panel.setup(run, index)
	_charm_panel.cancelled.connect(_close_charm)
	_charm_panel.confirmed.connect(_charm_used)
	add_child(_charm_panel)
	for c: Control in [_send, _whisper, _whisper_back, _crack, _box_it]:
		c.visible = false
	for t in _charms:
		t.visible = wide
	_charm_panel.arrange(_charm_area())


## The factors show what the charm would do before it is spent.
func _preview_charm() -> void:
	if _charm_panel == null:
		return
	var r := _charm_panel.preview()
	if r == null:
		_factors.show_result(run.standing())
	else:
		_factors.show_result(r, true, true, "if cracked" if _charm_panel.slot >= 0 else "with it")


func _on_charm_aim(slot: int) -> void:
	for i in 3:
		_plate().cards[i].select(slot == i, slot >= 0 and slot != i)
	_box.select(slot == BOX, false)


func _charm_used(slot: int, _value: int) -> void:
	Haptics.tap(Haptics.Tap.SUCCESS)
	Sfx.play("charm_use")
	var changed := slot if slot >= 0 and slot != BOX else -1
	_sync_plate()
	_close_charm()
	_peek.queue_redraw()
	if changed >= 0:
		Juice.pop(_plate().cards[changed], 0.1, 0.35)


func _close_charm() -> void:
	if _charm_panel:
		_charm_panel.queue_free()
		_charm_panel = null
	mode = Mode.CHOOSE
	_show_pick()
	_sync_tray()
	_refresh(false)
	arrange()


## The Crystal ball's view: the next plates, small, above this one.
func _draw_peek() -> void:
	var plates := run.upcoming()
	if plates.is_empty() or mode == Mode.SCORED:
		return
	var parts: PackedStringArray = []
	for p: Array in plates:
		parts.append(" ".join(p.map(func(c: int) -> String: return str(Cookie.num(c)))))
	var text := "Next: " + "   then: ".join(parts)
	var fs := Style.px(13)
	var w := Draw.width(text, fs, Style.Face.BOLD) + 24.0
	var r := Rect2((_peek.size.x - w) / 2.0, 0, w, fs * 1.7)
	_peek.draw_style_box(Style.box(Color(0.16, 0.09, 0.22, 0.92), Color(0.78, 0.68, 0.95, 0.7), 1.0, r.size.y / 2.0), r)
	Draw.text(_peek, r.get_center(), text, fs, Style.Face.BOLD, Color("efe6ff"))


# --- Information ------------------------------------------------------------------------------------------------------

func _open_fortune(i: int) -> void:
	if i < s.fortunes.size():
		Haptics.tap(Haptics.Tap.LIGHT)
		main.open_sheet(FortuneSheet.new(s.fortunes[i], i))


func _ask_factor(factor: int) -> void:
	Haptics.tap(Haptics.Tap.LIGHT)
	if factor == 1 and _aimed() == Cookie.NONE:
		main.open_sheet(PatternSheet.new())
	else:
		main.open_sheet(FactorSheet.new(mini(factor, 3), _aimed()))


func key(event: InputEvent) -> bool:
	if _score:
		if event.is_action("ui_accept") or _is_pad(event, JOY_BUTTON_A):
			_score.advance()
			return true
		return false
	if mode == Mode.CHARM:
		return _charm_panel.key(event)
	if event is InputEventKey:
		match event.keycode:
			KEY_1, KEY_2, KEY_3, KEY_KP_1, KEY_KP_2, KEY_KP_3:
				var slot: int = (event.keycode - KEY_1) if event.keycode <= KEY_3 else (event.keycode - KEY_KP_1)
				if _interrupt() and run.option(slot) != Cookie.NONE:
					_toggle(slot)
				return true
			KEY_4, KEY_KP_4:
				if _interrupt() and s.boxed() and mode == Mode.CHOOSE:
					_toggle(BOX)
				return true
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				_commit()
				return true
			KEY_X:
				_second_action()
				return true
			KEY_S:
				_send_back()
				return true
			KEY_B:
				main.open_sheet(BagSheet.new())
				return true
			KEY_P:
				main.open_sheet(PatternSheet.new())
				return true
			KEY_Q, KEY_W:
				var held := 0 if event.keycode == KEY_Q else 1
				if held < s.charms.size() and Lesson.charms_open(s):
					_use_charm(held)
				return true
			KEY_LEFT, KEY_RIGHT:
				_step(-1 if event.keycode == KEY_LEFT else 1)
				return true
	elif event is InputEventJoypadButton:
		match event.button_index:
			JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_LEFT_SHOULDER: _step(-1)
			JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_RIGHT_SHOULDER: _step(1)
			JOY_BUTTON_A:
				if picked < 0:
					_step(1)
				else:
					_commit()
			JOY_BUTTON_X: _second_action()
			JOY_BUTTON_Y: _send_back()
			JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN:
				var held := 0 if event.button_index == JOY_BUTTON_DPAD_UP else 1
				if held < s.charms.size() and Lesson.charms_open(s):
					_use_charm(held)
			JOY_BUTTON_BACK: main.open_sheet(BagSheet.new())
			JOY_BUTTON_START: main.open_sheet(PauseSheet.new())
			_: return false
		return true
	return false


static func _is_pad(event: InputEvent, button: JoyButton) -> bool:
	return event is InputEventJoypadButton and event.button_index == button


func _step(by: int) -> void:
	if not _interrupt():
		return
	var order := run.options()
	if mode == Mode.BOXING:
		order.erase(BOX)
	order = order.filter(func(slot: int) -> bool: return _may(_box if slot == BOX else _plate().cards[slot]))
	if order.is_empty():
		return
	var at := order.find(picked)
	_pick(order[posmod(at + by, order.size())] if at >= 0 else order[0 if by > 0 else order.size() - 1])
