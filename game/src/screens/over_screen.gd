extends Screen
## Explain the loss, then make the next run one tap away.

var s: RunState
var _art := Style.image(Style.texture("sprites/broken_cookie.png"))
var _shadow := Style.image(Style.texture("sprites/broken_cookie_shadow.png"), Color(0, 0, 0, 0.6))
var _title := Style.fitted("", 32, 20, Style.Face.SERIF_BOLD, Style.CREAM, HORIZONTAL_ALIGNMENT_CENTER)
var _goal := GoalBar.new()
var _head := Style.label("What happened", 13, Style.Face.BOLD, Style.CREAM_SOFT)
var _rows: Array[FactorSheet.Row] = []
var _fortunes: Array[FortuneSlip] = []
var _note := Style.fitted("", 23, 13, Style.Face.HAND, Style.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER)
var _again := GameButton.new("Same seed", GameButton.Look.DARK)
var _new := GameButton.new("New run", GameButton.Look.PRIMARY)
var _full := GameButton.new("Full summary", GameButton.Look.GHOST)


func mood() -> String:
	return "night"


func build() -> void:
	s = App.run.s
	var got := s.best_today if s.curse() == Content.Curse.LAST_WORD else s.total
	_title.text = "Fate wins on day %d" % s.day if not s.gave_up else "You left on day %d" % s.day
	_goal.show_values(s.target, got, 0, "Short by", Style.number(maxi(s.target - got, 0)), false)
	if s.curse() != Content.Curse.NONE:
		_row("Curse", Content.curses[s.curse()].name)
	if s.last_outs >= 0 and not s.gave_up:
		_row("Last plate", "%d of %d cookies left would have cleared" % [s.last_outs, s.last_left])
	if s.best_meal > 0:
		_row("Best meal", "%s, %s" % ["Day %d %s" % [s.best_meal_day, Content.MEAL_NAMES[s.best_meal_index]], Style.number(s.best_meal)])
	if s.seat == 1:
		_row("On the house", "used on day %d" % s.house_day if s.house_day > 0 else "not used")
	_row("Seed", s.seed_text)
	for i in 5:
		var f := FortuneSlip.new(FortuneSlip.Mode.SMALL)
		f.show_fortune(s.fortunes[i] if i < s.fortunes.size() else -1)
		if i < s.fortunes.size():
			f.tapped.connect(func() -> void: main.open_sheet(FortuneSheet.new(s.fortunes[i])))
		_fortunes.append(f)
		add_child(f)
	_note.text = Cook.pick(Cook.LOST, s)
	for c: Control in [_shadow, _art, _title, _goal, _head, _note, _again, _new, _full]:
		add_child(c)
	_again.pressed.connect(_same_seed)
	_new.pressed.connect(main.new_run)
	_full.pressed.connect(func() -> void: main.open_sheet(SummarySheet.new(s)))


func _row(left: String, right: String) -> void:
	var r := FactorSheet.Row.new(left, right)
	_rows.append(r)
	add_child(r)


func _same_seed() -> void:
	var old := s
	App.finish()
	if old.lesson:
		if not App.profile.taught:
			App.profile.start_lessons()
		App.start(RunController.begin_lesson(old.seed_text))
	else:
		App.start(RunController.begin(old.seed_text, old.seat, old.shape, old.first_fortune))
	main.follow_run()


func arrange() -> void:
	var w := minf(area.size.x, 620.0 if wide else 460.0)
	var x := area.position.x + (area.size.x - w) / 2.0
	var row := 32.0 * minf(App.settings.text_scale(), 1.12)
	var fixed := 46.0 + 44.0 + 26.0 + _rows.size() * row + 12.0 + 62.0 + 12.0 + 36.0 + 8.0 + 54.0 + 48.0
	var art := clampf(area.size.y - fixed - 30.0, 70.0, 210.0)
	var y := area.position.y + maxf((area.size.y - fixed - art) / 2.0, 0.0)
	put(_art, x, y, w, art)
	put(_shadow, x + 7.0, y + 10.0, w, art)
	y += art + 6.0
	put(_title, x, y, w, 44)
	y += 48.0
	put(_goal, x, y, w, 38)
	y += 46.0
	put(_head, x, y, w, 20)
	y += 22.0
	for r in _rows:
		put(r, x, y, w, row)
		y += row
	y += 12.0
	var cell := (w - 24.0) / 5.0
	for i in 5:
		put(_fortunes[i], x + i * (cell + 6.0), y, cell, 60)
	y += 66.0
	put(_note, x, y, w, 34)
	y += 40.0
	put(_again, x, y, w * 0.36, 54)
	put(_new, x + w * 0.36 + 10.0, y, w * 0.64 - 10.0, 54)
	put(_full, x, y + 56.0, w, 44)


func enter() -> void:
	Sfx.music("")
	Sfx.set_beds({"amb_rain_heavy": 0.0, "amb_diner": -6.0})
	Juice.arrive(_art, Vector2(0, 20), 0.1, 0.6)
	Juice.arrive(_title, Vector2(0, 14), 0.3, 0.5)
	for i in _rows.size():
		Juice.arrive(_rows[i], Vector2(0, 10), 0.5 + i * 0.07, 0.35)
	Juice.arrive(_note, Vector2(0, 8), 1.0, 0.6)


func back() -> void:
	main.show_screen("title")


class SummarySheet:
	extends Sheet
	var s: RunState

	func _init(state: RunState) -> void:
		super()
		heading = "The whole run"
		s = state

	func build() -> void:
		_note.text = "Seat %d · %s" % [s.seat, Content.shapes[s.shape].name]
		for d: Dictionary in s.history:
			var how: String = ["", "cleared in %d" % d.meals, "on the house", "fell short"][d.outcome]
			var r := FactorSheet.Row.new("Day %d%s" % [d.day, " · " + Content.curses[d.curse].name if d.curse > 0 else ""], "%s / %s" % [Style.number(d.total), Style.number(d.target)])
			r.value_ink = Style.GOLD_LIGHT if d.outcome == RunState.Outcome.CLEARED else Style.CREAM_SOFT
			r.accessibility_description = how
			body.add_child(r)
		body.add_child(FactorSheet.Row.new("Cookies cracked", str(s.cracks)))
		body.add_child(FactorSheet.Row.new("Lucky Breaks", str(s.lucky_breaks)))
		var ticket := s.ticket.map(func(n: int) -> String: return "%d (%d)" % [n, s.heat[n]])
		body.add_child(FactorSheet.Row.new("Ticket and Heat", "  ".join(ticket)))
		var close_button := GameButton.new("Close", GameButton.Look.DARK)
		close_button.pressed.connect(func() -> void: main.close_sheet())
		footer.add_child(close_button)
