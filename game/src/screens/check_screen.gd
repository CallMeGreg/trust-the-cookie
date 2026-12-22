extends Screen
## What grew and what you earned, on one receipt.

var _bar := TopBar.new("", false)
var _check := CheckPaper.new()
var _go := GameButton.new("To the shop", GameButton.Look.PRIMARY)
var _coach := CoachCard.new()
var _side_title := Style.label("What changed", 22, Style.Face.SERIF_BOLD)
var _ticket := TicketStrip.new()
var _panel := Style.table_panel()
var _patterns := PatternTable.new()
var s: RunState


func mood() -> String:
	return "night"


func build() -> void:
	s = App.run.s
	_bar.set_title("Day %d" % s.day)
	_bar.add_pill(Pill.new(Style.money(s.cash), Style.GOLD, Color("2a1409"), 15.0))
	_check.title = "Day %d cleared" % s.day
	_check.rows = rows_for(s)
	_check.note = Cook.line(s)
	for c: Control in [_bar, _panel, _patterns, _side_title, _ticket, _check, _coach, _go]:
		add_child(c)
	var gains := {}
	for h: Array in s.check.heat:
		gains[h[0]] = h[2] - h[1]
	_ticket.gains = gains
	_ticket.show_ticket(s, [], false)
	_patterns.show_needs = false
	_patterns.show_patterns(App.run, s.check.level[0] if not s.check.level.is_empty() else -1)
	if s.day == Content.DAYS:
		_go.set_text_pair("Crack the last cookie")
	_go.pressed.connect(_leave)
	if s.lesson and s.day == 1:
		_coach.show_note({"title": "What wins gets stronger.", "text": "Only the meal that clears the day counts: its lucky numbers heat up and its pattern gains a level. Meals you didn't need pay cash.", "step": 6})


static func rows_for(st: RunState) -> Array:
	var rows: Array = []
	for m: Dictionary in st.meals:
		rows.append(["row", m.name + (" · Lucky Break" if m["break"] else ""), Style.number(m.luck)])
	if st.curse() == Content.Curse.LAST_WORD:
		rows.append(["row", "Best meal", Style.number(st.best_today), true])
	elif st.meals.size() > 1:
		rows.append(["row", "Total", Style.number(st.total), true])
	rows.append(["row", "Target", Style.number(st.target)])
	rows.append(["rule"])
	if st.check.heat.is_empty():
		rows.append(["head", "No lucky numbers to heat up"])
	else:
		rows.append(["head", "Your numbers heat up"])
		rows.append(["heat", st.check.heat])
	if not st.check.level.is_empty():
		rows.append(["row", Content.patterns[st.check.level[0]].name, "level %d → %d" % [st.check.level[1], st.check.level[2]]])
	rows.append(["rule"])
	for p: Array in st.check.pay:
		rows.append(["row", p[0], Style.money(p[1])])
	rows.append(["row", "In your wallet", Style.money(st.check.cash), true])
	return rows


func arrange() -> void:
	var x := area.position.x
	var w := area.size.x
	var y := area.position.y
	var h := _check.fit(area.size.y - 90.0)
	for c: Control in [_side_title, _ticket, _panel, _patterns]:
		c.visible = wide
	if wide:
		w = minf(w, 1060.0)
		x += (area.size.x - w) / 2.0
		put(_bar, x, y, w, 34)
		var left := 440.0
		var top := maxf(y + 50.0, (size.y - h) / 2.0)
		put(_check, x, top, left, h)
		var rx := x + left + 60.0
		var rw := w - left - 60.0
		put(_side_title, rx, top, rw, 32)
		put(_ticket, rx, top + 44.0, rw, 74)
		var ph := minf(_patterns.natural_height() + 20.0, area.end.y - top - 44.0 - 74.0 - 16.0 - 80.0)
		put(_panel, rx, top + 134.0, rw, ph)
		put(_patterns, rx + 12.0, top + 144.0, rw - 24.0, ph - 20.0)
		put(_go, rx, top + 134.0 + ph + 18.0, rw, 56)
		put(_coach, rx, top + 134.0 + ph + 18.0 + 66.0, rw, 104)
		return
	put(_bar, x, y, w, 32)
	var bottom := area.end.y - 54.0
	put(_go, x, bottom, w, 54)
	if _coach.visible:
		put(_coach, x, bottom - 118.0, w, 108)
		bottom -= 118.0
	var room := bottom - y - 32.0 - 14.0
	h = _check.fit(room)
	put(_check, x + 6.0, y + 32.0 + 6.0 + clampf((room - h) * 0.3, 0.0, 60.0), w - 12.0, h)
	_check.offset_transform_rotation = -0.012


func enter() -> void:
	Sfx.play("paper_in")
	if not Juice.calm():
		_check.offset_transform_position = Vector2(0, -size.y)
		_check.offset_transform_rotation = -0.09
		var t := Juice.tween(self).set_parallel()
		t.tween_property(_check, "offset_transform_position", Vector2.ZERO, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(_check, "offset_transform_rotation", -0.012 if not wide else 0.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in s.check.heat.size():
		Sfx.play("heat_up", -6.0, 1.0 + i * 0.08, 0.5 + i * 0.09)
	if not s.check.level.is_empty():
		Sfx.play("level_up", -3.0, 1.0, 0.95)
	Sfx.play("cash", -4.0, 1.0, 1.2)
	Juice.arrive(_go, Vector2(0, 16), 0.35, 0.3)


func _leave() -> void:
	Juice.finish_all()
	App.run.proceed()
	main.follow_run()


func back() -> void:
	main.open_sheet(PauseSheet.new())


func key(event: InputEvent) -> bool:
	if event.is_action("ui_accept"):
		_leave()
		return true
	return false
