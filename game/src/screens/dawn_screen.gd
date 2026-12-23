extends Screen
## Say what today needs before the first plate.

var _bar := TopBar.new("", false)
var _art: SceneArt
var _frame := Style.panel(Style.box(Color.TRANSPARENT, Color(Style.GOLD, 0.45), 1.4, 12.0))
var _label := Style.label("Today's target", 15, Style.Face.SANS, Style.CREAM_SOFT)
var _target := Style.fitted("", 72, 30, Style.Face.BLACK, Style.GOLD_LIGHT)
var _facts: Array[FactBox] = []
var _curse: CurseBlock
var _next := FactorSheet.Row.new("Next curse", "")
var _go := GameButton.new("Sit down", GameButton.Look.PRIMARY)
var s: RunState
var _entering := false


func mood() -> String:
	return "night"


func build() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	s = App.run.s
	_art = SceneArt.diner(s.day)
	add_child(_art)
	add_child(_frame)
	_bar.set_title("Day %d" % s.day)
	_bar.add_action(GameButton.Glyph.new("pause", "Pause"))
	_bar.action.pressed.connect(func() -> void: main.open_sheet(PauseSheet.new()))
	_bar.add_pill(Pill.new(Style.money(s.cash), Color(0.05, 0.015, 0.01, 0.7), Style.CREAM, 14.0, Color(Style.GOLD, 0.5)))
	_target.text = Style.number(s.target)
	_label.text = "Today's target" if not wide else "Day %d · today's target" % s.day
	_facts = [FactBox.new("Meals", str(s.meals_max))]
	if not (s.lesson and s.day == 1):  # there are none yet on the guided first day
		_facts.append(FactBox.new("Send-backs", str(s.send_backs)))
	if Lesson.box_open(s):
		_facts.append(FactBox.new("To-Go Box", str(Cookie.num(s.box)) + " inside" if s.boxed() else "empty"))
	for c: Control in [_bar, _label, _target, _next, _go]:
		add_child(c)
	for f in _facts:
		add_child(f)
	if s.curse() != Content.Curse.NONE:
		_curse = CurseBlock.new(s.curse())
		if s.curse() == Content.Curse.FRIDAY_13:
			_curse.extra = "Today that is %d." % s.hottest_number()
		elif s.curse() == Content.Curse.EMPTY_PROMISES and not s.asleep.is_empty():
			_curse.extra = "Asleep at Breakfast: %s." % Content.fortunes[s.asleep[0]].name
		add_child(_curse)
	var next_day := s.next_cursed_day()
	_next.visible = next_day > 0 and (next_day - s.day <= 3)
	if _next.visible:
		_next.right = "Day %d" % next_day
	_next.ink = Style.CREAM_SOFT
	_next.rule = Color.TRANSPARENT
	_go.pressed.connect(_sit)


func arrange() -> void:
	var x := area.position.x
	var w := area.size.x
	var y := area.position.y
	var gap := 12.0
	if wide:
		var art_w := size.x * 0.6
		_art.position = Vector2.ZERO
		_art.size = Vector2(art_w, size.y)
		_art.round_corners(0.0)
		_frame.visible = false
		x = art_w + 44.0
		w = minf(area.end.x - x, 440.0)
		_bar.visible = true
		put(_bar, x, y, w, 34)
		_bar.set_title("")
		var block := 26.0 + 92.0 + 66.0 + gap * 3.0 + (_curse.natural_height(w) + gap if _curse else 0.0) + 34.0 + 70.0
		y = maxf(y + 50.0, (size.y - block) / 2.0)
	else:
		_frame.visible = true
		_art.round_corners(12.0)
		put(_bar, x, y, w, 32)
		y += 32.0 + 8.0
		var block := 24.0 + 80.0 + 60.0 + gap * 3.0 + (_curse.natural_height(w) + gap if _curse else 0.0) + 34.0 + 54.0 + gap * 2.0
		var art_h := clampf(area.end.y - y - block, 150.0, w * 1.06)
		put(_art, x, y, w, art_h)
		put(_frame, x, y, w, art_h)
		y += art_h + gap
	put(_label, x, y, w, 24)
	y += 24.0
	put(_target, x - 2.0, y, w, 80)
	y += 80.0 + gap * 0.5
	var fw := (w - 10.0 * (_facts.size() - 1)) / _facts.size()
	for i in _facts.size():
		put(_facts[i], x + i * (fw + 10.0), y, fw, 58)
	y += 58.0 + gap
	if _curse:
		var h := _curse.natural_height(w)
		put(_curse, x, y, w, h)
		y += h + gap * 0.5
	put(_next, x, y, w, 30)
	y += 40.0
	put(_go, x, y + 10.0 if wide else area.end.y - 54.0, w, 54)


func enter() -> void:
	_entering = true
	Juice.tween(self).tween_callback(func() -> void: _entering = false).set_delay(0.8)
	Sfx.music("table")
	Sfx.table_layers(0, s.curse() != Content.Curse.NONE)
	Sfx.ambience(s.day)
	Juice.arrive(_art, Vector2(0, -12), 0.0, 0.5)
	var items: Array[Control] = [_label, _target]
	items.append_array(_facts)
	if _curse:
		items.append(_curse)
	items.append_array([_next, _go] as Array[Control])
	for i in items.size():
		Juice.arrive(items[i], Vector2(0, 14), 0.12 + i * 0.05, 0.34)
	var roll := func(k: float) -> void: _target.text = Style.number(roundi(s.target * (1.0 - pow(1.0 - k, 3.0))))
	if not Juice.calm():
		Juice.tween(self).tween_method(roll, 0.0, 1.0, 0.7)
	if _curse:
		Sfx.play("curse_sting", -3.0, 1.0, 0.25)
		Juice.shake(_curse, 3.0, 0.3)
		Haptics.tap(Haptics.Tap.WARNING)


func _sit() -> void:
	Juice.finish_all()
	App.run.sit_down()
	main.follow_run()


## Tap anywhere: the first tap finishes the entrance, the next sits down.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if _entering:
			_entering = false
			Juice.finish_all()
		else:
			_sit()


func pause_button() -> Control:
	return _bar.action


func back() -> void:
	main.open_sheet(PauseSheet.new())


func key(event: InputEvent) -> bool:
	if event.is_action("ui_accept"):
		_sit()
		return true
	return false


class FactBox:
	extends Control
	var name_ := ""
	var value := ""

	func _init(n: String, v: String) -> void:
		name_ = n
		value = v
		accessibility_name = "%s %s" % [n, v]
		mouse_filter = MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_style_box(Style.box(Style.PANEL, Style.HAIRLINE, 1.0, 9.0), Rect2(Vector2.ZERO, size))
		Draw.text(self, Vector2(12, size.y * 0.32), name_, Style.px(12.5), Style.Face.SANS, Style.CREAM_SOFT, HORIZONTAL_ALIGNMENT_LEFT)
		var fs := Style.px(17)
		while fs > 9 and Draw.width(value, fs, Style.Face.BLACK) > size.x - 20.0:
			fs -= 1
		Draw.text(self, Vector2(12, size.y * 0.68), value, fs, Style.Face.BLACK, Style.CREAM, HORIZONTAL_ALIGNMENT_LEFT)
