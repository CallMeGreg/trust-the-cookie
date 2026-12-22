class_name ScoreView
extends Control
## A meal, added up in front of you: cookies light in the order they were cracked, each factor lands, then the total. Every
## figure names its source. A tap finishes the telling; fast mode skips straight to the total.

signal done

const FACTORS: PackedStringArray = ["Base", "Pattern", "Ticket", "Final"]

var main: Main
var run: RunController
var _r: ScoreResult
var _head: Label
var _fast := GameButton.new("fast", GameButton.Look.DARK, "", "fast")
var _title := Style.label("", 34, Style.Face.SERIF_BOLD, Style.CREAM, HORIZONTAL_ALIGNMENT_CENTER)
var _subtitle := Style.label("", 15, Style.Face.SANS, Style.CREAM_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
var _art: BrokenCookie
var _glow := Style.image(Style.texture("ui/glow_soft.png"), Color(1.0, 0.78, 0.36, 0.0))
var _embers := Embers.new()
var _slips: Array[MealSlip] = []
var _ticket := TicketStrip.new()
var _panel := Style.table_panel()
var _lines: Array = []  # [name label, sum label, total label] per factor
var _equation := Style.label("", 17, Style.Face.SANS, Style.CREAM_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
var _total := Style.label("", 52, Style.Face.BLACK, Style.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER)
var _goal := GoalBar.new()
var _sum := Style.label("", 13, Style.Face.SANS, Style.CREAM_SOFT, HORIZONTAL_ALIGNMENT_RIGHT)
var _go := GameButton.new("", GameButton.Look.PRIMARY)
var _playing := false
var _cleared := false
var _broke := false  # the Lucky Break has sounded


func build() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	size = main.units
	var s := run.s
	_r = run.last_result
	_cleared = s.outcome == RunState.Outcome.CLEARED
	_head = Style.label("Day %d · %s" % [s.day, Content.MEAL_NAMES[s.meal_index]], 16, Style.Face.BLACK)
	var env := run.env()
	var lit: Array = s.meals[-1].get("lit", s.meal.map(func(c: int) -> int: return int(env.is_hit(c))))
	for i in 5:
		var m := MealSlip.new()
		var c := s.meal[i]
		m.show_cookie(c, lit[i] == 1, run.tag_interest() >> Cookie.tag(c) & 1 == 1, env.is_blank(c))
		_slips.append(m)
	var hits: Array[int] = []
	for i in 5:
		if lit[i] == 1 and not hits.has(Cookie.num(s.meal[i])):
			hits.append(Cookie.num(s.meal[i]))
	_ticket.show_ticket(_before_growth(), hits, false)
	var name_ := Content.patterns[_r.pattern_id].name
	if _r.lucky_break:
		_title.text = "Lucky Break"
		_title.add_theme_font_size_override("font_size", Style.px(42))
		_title.add_theme_color_override("font_color", Style.GOLD_LIGHT)
		_subtitle.text = "All five cookies were lucky. Final ×2."
		_art = BrokenCookie.new()
	else:
		_title.text = name_
		_subtitle.text = _flavor()
	if _art == null:
		_art = BrokenCookie.new()
		_art.visible = false
	for c: Control in [_glow, _embers, _art, _head, _title, _subtitle, _panel, _ticket]:
		add_child(c)
	for m in _slips:
		add_child(m)
	var data: Array = [[_r.base_lines, str(_r.base)], [_r.pattern_lines, str(_r.pattern)], [_r.ticket_lines, str(_r.ticket)]]
	if not _r.final_lines.is_empty():
		data.append([_r.final_lines, "×" + _r.final_text()])
	for i in data.size():
		var row: Array = [Style.label(FACTORS[i], 15, Style.Face.BLACK), Style.paragraph(_line_text(data[i][0], i), 14, Style.Face.SANS, Style.CREAM_SOFT, HORIZONTAL_ALIGNMENT_RIGHT),
			Style.label(data[i][1], 18, Style.Face.BLACK, Style.CREAM, HORIZONTAL_ALIGNMENT_RIGHT)]
		row[1].add_theme_constant_override("line_spacing", -2)
		_lines.append(row)
		for l: Label in row:
			add_child(l)
	_equation.text = "%d × %d × %d%s" % [_r.base, _r.pattern, _r.ticket, " × " + _r.final_text() if _r.has_final() else ""]
	_total.text = Style.number(_r.luck)
	_total.add_theme_font_size_override("font_size", mini(Style.px(52), 58))
	for c: Control in [_equation, _total, _goal, _sum, _go]:
		add_child(c)
	var before := _banked_before()
	_goal.show_values(s.target, before, 0, "Need", Style.number(maxi(s.target - before, 0)), false)
	match s.outcome:
		RunState.Outcome.CLEARED:
			_go.set_text_pair("Take the check")
		RunState.Outcome.NEXT_MEAL:
			_go.set_text_pair("On to %s" % Content.MEAL_NAMES[s.meal_index + 1])
		RunState.Outcome.HOUSE:
			_go.set_text_pair("Wait for the check")
		RunState.Outcome.OVER:
			_go.set_text_pair("Settle up")
	_go.pressed.connect(advance)
	_fast.custom_minimum_size = Vector2(44, 44)
	_fast.visible = not App.settings.fast()
	_fast.pressed.connect(func() -> void:
		App.settings.set_value("speed", Settings.Speed.FAST)
		_fast.visible = false
		if _playing:
			advance())
	add_child(_fast)
	accessibility_name = "%s. %s makes %d Luck." % [_title.text, _equation.text, _r.luck]


## The ticket as it was while this meal was cooking: growth is shown on the check, not here.
func _before_growth() -> RunState:
	if run.s.check.is_empty():
		return run.s
	var s := RunState.new()
	s.day = run.s.day
	s.curses = run.s.curses
	s.ticket.assign(run.s.ticket)
	s.heat.assign(run.s.heat)
	for h: Array in run.s.check.heat:
		s.heat[h[0]] = h[1]
	return s


func _banked_before() -> int:
	var s := run.s
	if s.curse() == Content.Curse.LAST_WORD:
		var best := 0
		for m: Dictionary in s.meals.slice(0, -1):
			best = maxi(best, m.luck)
		return best
	return s.total - _r.luck


func _flavor() -> String:
	if _r.pattern_id == Content.Pattern.LOOSE:
		return "No pattern this time." if _r.hits == 0 else ("%d hit%s, no pattern." % [_r.hits, "" if _r.hits == 1 else "s"])
	return "%d hit%s" % [_r.hits, "" if _r.hits == 1 else "s"] if _r.hits > 0 else "No hits."


static func _line_text(lines: Array, factor: int) -> String:
	var parts: PackedStringArray = []
	for i in lines.size():
		var l: Array = lines[i]
		if factor == 2 and l[0] == "":
			parts.append(l[1])
		elif factor == 2 and l[0] == "Heat":
			parts[-1] += " + Heat " + l[1].trim_prefix("+")
		elif factor == 1 and i == 0:
			parts.append("%s: %s" % [l[0], l[1]])
		else:
			parts.append("%s %s" % [l[0], l[1]])
	return " · ".join(parts)


func arrange(area: Rect2, wide: bool) -> void:
	size = main.units
	var ts := minf(App.settings.text_scale(), 1.25)
	_head.visible = wide
	_embers.size = size
	_place(_fast, area.end.x - 136.0, area.position.y - 7.0, 92, 44)
	if wide:
		_arrange_wide(area)
		return
	var x := area.position.x
	var w := area.size.x
	var top := area.position.y
	_place(_head, x, top, w, 30)
	var row := 27.0 * ts if App.settings.values.text_size < 2 else 50.0
	var panel_h := 16.0 + _lines.size() * row
	var button := 54.0
	var fixed := 30.0 + 74.0 + 58.0 + panel_h + 26.0 + 64.0 + 15.0 + 40.0 * ts + button + 8.0 * 6.0
	var spare := maxf(area.size.y - fixed, 90.0)
	var hero := clampf(spare, 96.0, 210.0)
	var y := top + 30.0
	_place(_title, x, y + hero - 88.0, w, 50)
	_place(_subtitle, x, y + hero - 34.0, w, 24)
	var art := clampf(hero - 84.0, 60.0, 150.0)
	_place(_art, x, y + hero - 84.0 - art, w, art)
	_place(_glow, x + w * 0.5 - 180.0, y + hero - 84.0 - art * 0.5 - 130.0, 360.0, 260.0)
	y += hero + 4.0
	var cell := (w - 24.0) / 5.0
	for i in 5:
		_place(_slips[i], x + i * (cell + 6.0), y, cell, 74.0)
	y += 74.0 + 10.0
	_place(_ticket, x, y, w, 58.0)
	y += 58.0 + 10.0
	_place(_panel, x, y, w, panel_h)
	for i in _lines.size():
		_place_line(i, x + 12.0, y + 8.0 + i * row, w - 24.0, row)
	y += panel_h + 6.0
	_place(_equation, x, y, w, 26)
	y += 25.0
	_place(_total, x, y, w, 64)
	y += 64.0 + 4.0
	_place(_goal, x, y, w, 20.0 * ts + 15.0)
	_place(_sum, x, y + 20.0 * ts + 16.0, w, 20.0 * ts)
	_place(_go, x, area.end.y - button, w, button)


func _arrange_wide(area: Rect2) -> void:
	var w := minf(area.size.x, 1160.0)
	var x := area.position.x + (area.size.x - w) / 2.0
	var top := area.position.y
	_place(_head, x, top, w, 34)
	var half := (w - 48.0) / 2.0
	var mid := top + area.size.y * 0.5
	var hero := mid - 190.0
	_place(_glow, x + half * 0.5 - 260.0, hero - 260.0, 520.0, 380.0)
	_place(_art, x, hero - 170.0, half, 170.0)
	_place(_title, x, hero, half, 60)
	_place(_subtitle, x, hero + 58.0, half, 24)
	var cell := (half - 40.0) / 5.0
	for i in 5:
		_place(_slips[i], x + i * (cell + 10.0), hero + 110.0, cell, 120.0)
	_place(_ticket, x, hero + 250.0, half, 72.0)
	var rx := x + half + 48.0
	var row := 36.0
	var panel_h := 20.0 + _lines.size() * row
	var y := mid - (panel_h + 250.0) / 2.0
	_place(_panel, rx, y, half, panel_h)
	for i in _lines.size():
		_place_line(i, rx + 18.0, y + 10.0 + i * row, half - 36.0, row)
	y += panel_h + 18.0
	_place(_equation, rx, y, half, 26)
	_place(_total, rx, y + 26.0, half, 76)
	_place(_goal, rx, y + 112.0, half, 40)
	_place(_sum, rx, y + 156.0, half, 20)
	_place(_go, rx, y + 190.0, half, 56)


func _place_line(i: int, x: float, y: float, w: float, h: float) -> void:
	var total: Label = _lines[i][2]
	var tw := maxf(Draw.width(total.text, Style.px(18), Style.Face.BLACK), 34.0)
	var nw := 66.0 * minf(App.settings.text_scale(), 1.25)
	if h > 45.0:
		_place(_lines[i][0], x, y, nw, h * 0.56)
		_place(total, x + w - tw, y, tw, h * 0.56)
		Style.fit_paragraph(_lines[i][1], Rect2(x, y + h * 0.52, w, h * 0.46), 14, 9, true)
		_lines[i][1].horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		return
	_place(_lines[i][0], x, y, nw, h)
	Style.fit_paragraph(_lines[i][1], Rect2(x + nw, y, w - nw - tw - 26.0, h), 14, 9, true)
	_place(total, x + w - tw, y, tw, h)


static func _place(c: Control, x: float, y: float, w: float, h: float) -> void:
	c.position = Vector2(x, y)
	c.size = Vector2(w, h)


## `from` holds where the five slips were on the table.
func play(from: Array[Rect2], animate: bool) -> void:
	_glow.modulate.a = 0.85 if _r.lucky_break else 0.0
	if not animate or App.settings.fast():
		_finish_goal(false)
		_mark_members()
		if animate:
			_payoff()
			Juice.pop(_total, 0.16, 0.3)
		return
	_playing = true
	Taps.changed()  # a double tap on the last cookie must not skip the sum as well
	var staged: Array[Control] = [_title, _subtitle, _ticket, _panel, _equation, _total, _goal, _sum, _go]
	for row: Array in _lines:
		staged.append_array([row[0], row[1], row[2]] as Array[Control])
	for c in staged:
		c.modulate.a = 0.0
	_art.modulate.a = 0.0
	_glow.modulate.a = 0.0
	for i in 5:
		Juice.fly_from(_slips[i], from[i], 0.3, i * 0.015)
	var t := Juice.tween(self)
	t.tween_interval(0.16)
	t.tween_callback(func() -> void: _reveal(_ticket))
	for i in 5:
		t.tween_callback(_light.bind(i))
		t.tween_interval(0.045)
	if _r.lucky_break:
		t.tween_callback(_lucky_break)
		t.tween_interval(1.0)
	else:
		t.tween_callback(func() -> void:
			_reveal(_title)
			_reveal(_subtitle))
	t.tween_callback(func() -> void: _reveal(_panel))
	for i in _lines.size():
		t.tween_callback(_land_factor.bind(i))
		t.tween_interval(0.15)
	t.tween_callback(func() -> void: _reveal(_equation))
	t.tween_callback(func() -> void:
		_total.modulate.a = 1.0
		Sfx.roll(true))
	var roll := func(k: float) -> void: _total.text = Style.number(roundi(_r.luck * (1.0 - pow(1.0 - k, 3.0))))
	t.tween_method(roll, 0.0, 1.0, 0.34)
	t.tween_callback(_land_total)
	t.tween_interval(0.05)
	t.tween_callback(_finish_goal.bind(true))
	t.tween_interval(0.2)
	t.tween_callback(func() -> void:
		_reveal(_go)
		_playing = false)


func _reveal(c: Control) -> void:
	Juice.arrive(c, Vector2(0, 8), 0.0, 0.2)


func _light(i: int) -> void:
	Juice.pop(_slips[i], 0.12 if _slips[i].hit else 0.05, 0.24)
	if _slips[i].hit:
		_ticket.pop(Cookie.num(_slips[i].cookie))
		Sfx.play("hit_%d" % (i + 1), -9.0)
	else:
		Sfx.play("tap", -10.0)


func _mark_members() -> void:
	for i in _r.members:
		_slips[i].mark(true)


func _land_factor(i: int) -> void:
	for l: Label in _lines[i]:
		_reveal(l)
	var total: Label = _lines[i][2]
	if i < 3:
		var value := total.text.to_int()
		Juice.tween(self).tween_method(func(k: float) -> void: total.text = str(roundi(value * k)), 0.0, 1.0, 0.13)
	Juice.pop(total, 0.3, 0.26)
	Sfx.play("score_tick_%d" % mini(i + 1, 3), 0.0, 1.0 if i < 3 else 1.12)
	Haptics.tap(Haptics.Tap.LIGHT)
	if i == 1:
		_mark_members()


func _lucky_break() -> void:
	_broke = not Sfx.hushed()
	main.backdrop.dip(0.55, 0.25)
	Sfx.duck(-8.0, 2.6)
	Sfx.play("lucky_break")
	Haptics.swell(1.2)
	_art.modulate.a = 0.0
	Juice.arrive(_art, Vector2(0, 26), 0.05, 0.6)
	_embers.burn(_art.position + _art.size * Vector2(0.5, 0.55), 46, Vector2(_art.size.x * 0.8, _art.size.y * 1.5 + 60.0))
	Juice.tween(self).tween_property(_glow, "modulate:a", 0.85, 0.5)
	Juice.arrive(_title, Vector2(0, 16), 0.16, 0.45)
	Juice.pop(_title, 0.12, 0.6)
	Juice.arrive(_subtitle, Vector2(0, 8), 0.4, 0.3)
	for i in 5:
		Juice.pop(_slips[i], 0.1, 0.5)
	var back := Juice.tween(self)
	back.tween_interval(1.5)
	back.tween_callback(func() -> void: main.backdrop.dip(0.0, 0.7))


func _land_total() -> void:
	Sfx.roll(false)
	_total.text = Style.number(_r.luck)
	Juice.pop(_total, 0.16, 0.34)
	_payoff()


## The one sound and touch that must always land, also when the telling is skipped.
func _payoff() -> void:
	Sfx.duck(-4.0, 0.9)
	Sfx.play("score_chord_big" if _cleared else "score_chord")
	if _cleared:
		Sfx.play("bell_counter", 0.0, 1.0, 0.16)
	Haptics.tap(Haptics.Tap.SUCCESS if _cleared else Haptics.Tap.MEDIUM)


func _finish_goal(animate: bool) -> void:
	var s := run.s
	var last_word := s.curse() == Content.Curse.LAST_WORD
	var got := s.best_today if last_word else s.total
	_reveal(_goal)
	_goal.show_values(s.target, got, 0, "" if _cleared else "Need", "Cleared" if _cleared else Style.number(s.target if last_word else s.target - got), animate)
	var before := _banked_before()
	if last_word:
		_sum.text = "Only your best meal counts: %s" % Style.number(got)
	elif before > 0:
		_sum.text = "%s + %s = %s" % [Style.number(before), Style.number(_r.luck), Style.number(got)]
	_reveal(_sum)
	if not animate:
		_go.modulate.a = 1.0
		return
	if _cleared:
		Juice.shake(_panel, 1.6, 0.12)
	elif s.outcome == RunState.Outcome.OVER:
		Sfx.music("")
		Sfx.play("day_lost", 0.0, 1.0, 0.1)


## First tap finishes the animation, the next moves on.
func advance() -> void:
	if _playing:
		Juice.finish_all()
		Sfx.roll(false)
		_playing = false
		if _r.lucky_break and not _broke:
			Sfx.play("lucky_break")
		_payoff()
		Taps.changed()
		return
	done.emit()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and _playing:
		advance()
		accept_event()
