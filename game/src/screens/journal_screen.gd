extends Screen
## What you have found, and your own handwriting. Nothing here changes the odds of a run.

const TABS: PackedStringArray = ["Fortunes", "Numbers", "Runs", "Slips"]

static var tab := 0

var _bar := TopBar.new("Journal")
var _tabs := TabStrip.new()
var _scroll := ScrollContainer.new()
var _body: VBoxContainer
var _width := 340.0


func mood() -> String:
	return "night"


func build() -> void:
	_bar.went_back.connect(back)
	_tabs.items = TABS
	_tabs.current = tab
	_tabs.chosen.connect(func(i: int) -> void:
		tab = i
		_tabs.current = i
		_tabs.queue_redraw()
		Sfx.play("paper_flip")
		_fill()
		arrange())
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	Style.dress_scroll(_scroll)
	for c: Control in [_bar, _tabs, _scroll]:
		add_child(c)


func keep() -> Dictionary:
	return {"scroll": _scroll.scroll_vertical}


func restore(kept: Dictionary) -> void:
	scroll_to(_scroll, kept.scroll)


func arrange() -> void:
	var w := minf(area.size.x, 1040.0)
	var x := area.position.x + (area.size.x - w) / 2.0
	var y := area.position.y
	put(_bar, x, y, w, 34)
	put(_tabs, x, y + 44.0, w, 44)
	put(_scroll, x, y + 100.0, w, area.end.y - y - 100.0)
	if absf(_width - w) > 1.0 or _body == null:
		_width = w
		_fill()


func _fill() -> void:
	if _body:
		_body.queue_free()
	_body = VBoxContainer.new()
	_body.custom_minimum_size.x = _width - 10.0
	_body.add_theme_constant_override("separation", 10)
	_scroll.add_child(_body)
	_scroll.scroll_vertical = 0
	match tab:
		0: _fill_fortunes()
		1: _fill_numbers()
		2: _fill_runs()
		3: _fill_slips()


func _fill_fortunes() -> void:
	var p := App.profile
	_body.add_child(FactorSheet.Row.new("Found", "%d of %d" % [p.fortunes.size(), Content.fortunes.size()]))
	var grid := GridContainer.new()
	grid.columns = 3 if _width > 700.0 else 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	var cell := (_width - 10.0 - 10.0 * (grid.columns - 1)) / grid.columns
	var order := Content.fortunes.duplicate()
	order.sort_custom(func(a: Content.FortuneDef, b: Content.FortuneDef) -> bool:
		var fa := p.fortunes.has(a.key)
		var fb := p.fortunes.has(b.key)
		if fa != fb:
			return fa
		var wa: int = p.fortunes.get(a.key, 0)
		var wb: int = p.fortunes.get(b.key, 0)
		return wa > wb if wa != wb else a.id < b.id)
	for def: Content.FortuneDef in order:
		var c := FoundCard.new()
		c.def = def
		c.found = p.fortunes.has(def.key)
		c.wins = p.fortunes.get(def.key, 0)
		c.custom_minimum_size = Vector2(cell, 78)
		if c.found:
			c.tapped.connect(func() -> void: main.open_sheet(FortuneSheet.new(def.id)))
		grid.add_child(c)
	_body.add_child(grid)
	_body.add_child(Style.label("Seats", 13, Style.Face.BOLD, Style.CREAM_SOFT))
	for seat in Content.seats:
		var wins := p.seat_wins[seat.id - 1]
		var state := "won %d×" % wins if wins > 0 else ("next" if seat.id == p.top_seat() else "locked")
		_body.add_child(FactorSheet.Row.new("%d · %s" % [seat.id, seat.name], state))


func _fill_numbers() -> void:
	var found := App.profile.numbers.size()
	_body.add_child(FactorSheet.Row.new("Events seen", "%d of 72" % found))
	for n in range(1, 37):
		var r := EventRow.new()
		r.number = n
		r.seen = [App.profile.numbers.has("%d:0" % n), App.profile.numbers.has("%d:1" % n)]
		r.custom_minimum_size.y = 40
		_body.add_child(r)


func _fill_runs() -> void:
	if App.profile.runs.is_empty():
		_empty("No runs yet. The counter is open.")
		return
	for r: Dictionary in App.profile.runs:
		var left := ("Won" if r.won else ("Left on day %d" if r.gave_up else "Day %d") % r.day) + " · " + Content.seats[int(r.seat) - 1].name
		var row := FactorSheet.Row.new(left, "%s · best %s" % [r.seed, Style.number(int(r.best))])
		row.value_ink = Style.GOLD_LIGHT if r.won else Style.CREAM_SOFT
		_body.add_child(row)


func _fill_slips() -> void:
	if App.profile.slips.is_empty():
		_empty("Win a run and the last cookie is blank. What you write on it is kept here.")
		return
	for d: Dictionary in App.profile.slips:
		var c := WrittenSlip.new()
		c.text = d.text
		c.detail = "%s · %s" % [d.date, Content.seats[int(d.seat) - 1].name]
		c.custom_minimum_size.y = 84
		_body.add_child(c)


func _empty(text: String) -> void:
	var gap := Control.new()
	gap.custom_minimum_size.y = 60
	_body.add_child(gap)
	_body.add_child(Style.paragraph(text, 16, Style.Face.ITALIC, Style.CREAM_SOFT, HORIZONTAL_ALIGNMENT_CENTER))


func back() -> void:
	main.show_screen("title")


class TabStrip:
	extends Control
	signal chosen(i: int)
	var items: PackedStringArray = []
	var current := 0

	func _init() -> void:
		mouse_filter = MOUSE_FILTER_STOP
		Pad.accept(self, func() -> void: chosen.emit((current + 1) % items.size()))

	func _draw() -> void:
		var w := size.x / maxf(items.size(), 1.0)
		draw_line(Vector2(0, size.y - 1), Vector2(size.x, size.y - 1), Color(Style.GOLD, 0.3), 1.0)
		for i in items.size():
			var on := i == current
			Draw.text(self, Vector2((i + 0.5) * w, size.y * 0.48), items[i], Style.px(15), Style.Face.BLACK if on else Style.Face.SANS, Style.CREAM if on else Style.CREAM_SOFT)
			if on:
				draw_rect(Rect2(i * w + 6, size.y - 4, w - 12, 3), Style.GOLD)

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			var i := clampi(int(event.position.x / (size.x / items.size())), 0, items.size() - 1)
			if i != current:
				Haptics.tap(Haptics.Tap.SELECT)
				chosen.emit(i)


class FoundCard:
	extends Paper
	signal tapped
	var def: Content.FortuneDef
	var found := false
	var wins := 0
	var _press := Vector2.INF

	func _init() -> void:
		super()
		mouse_filter = MOUSE_FILTER_PASS
		Pad.accept(self, func() -> void:
			if found:
				tapped.emit())

	func _draw() -> void:
		if not found:
			Draw.dashed_box(self, Rect2(Vector2.ONE, size - Vector2.ONE * 2.0), Color(Style.GOLD, 0.26), 4.0, 1.2, 7.0)
			Draw.text(self, size / 2.0, "not found yet", Style.px(13), Style.Face.SANS, Style.CREAM_FAINT)
			return
		band = Paper.band_for(def.rarity)
		super()
		var ink: Color = [Color("6d4a2b"), Style.BURGUNDY, Color("96650f")][def.rarity]
		Draw.icon(self, Vector2(28, size.y / 2.0), 36.0, Style.stamp(def.key.to_lower()), ink)
		var fs := Style.px(15)
		var f := Style.font(Style.Face.SERIF_BOLD)
		var room := size.x - 60.0
		while fs > 10 and f.get_multiline_string_size(def.name, HORIZONTAL_ALIGNMENT_LEFT, room, fs).y > fs * 2.9:
			fs -= 1
		var two := f.get_string_size(def.name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room
		draw_multiline_string(f, Vector2(52, size.y * (0.3 if two else 0.42) + fs * 0.3), def.name, HORIZONTAL_ALIGNMENT_LEFT, room, fs, 2, Style.INK)
		if wins > 0:
			Draw.text(self, Vector2(52, size.y * 0.82), "won with it %d×" % wins, Style.px(12), Style.Face.SANS, Style.INK_SOFT, HORIZONTAL_ALIGNMENT_LEFT)

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_press = event.global_position
			elif _press.distance_to(event.global_position) < 10.0:
				Haptics.tap(Haptics.Tap.LIGHT)
				tapped.emit()


class EventRow:
	extends Control
	var number := 1
	var seen: Array = [false, false]

	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE

	func _draw() -> void:
		Draw.text(self, Vector2(16, size.y / 2.0), str(number), Style.px(19), Style.Face.BLACK, Style.GOLD_LIGHT)
		var w := (size.x - 40.0) / 2.0
		for i in 2:
			var x := 42.0 + i * w
			var fs := Style.px(13.5)
			var text: String = Content.EVENTS[number][i] if seen[i] else "…"
			while fs > 8 and Draw.width(text, fs, Style.Face.ITALIC) > w - 26.0:
				fs -= 1
			if seen[i]:
				Draw.icon(self, Vector2(x + 7, size.y / 2.0), 14.0, Style.tag_icon(Content.TAGS[number][i]), Style.CREAM_SOFT)
			Draw.text(self, Vector2(x + 20, size.y / 2.0), text, fs, Style.Face.ITALIC, Style.CREAM if seen[i] else Style.CREAM_FAINT, HORIZONTAL_ALIGNMENT_LEFT)
		draw_line(Vector2(0, size.y - 0.5), Vector2(size.x, size.y - 0.5), Color(Style.GOLD, 0.16), 1.0)


class WrittenSlip:
	extends Paper
	var text := ""
	var detail := ""

	func _draw() -> void:
		super()
		var fs := Style.px(24)
		while fs > 12 and Draw.width(text, fs, Style.Face.HAND) > size.x - 36.0:
			fs -= 1
		Draw.text(self, Vector2(size.x / 2.0, size.y * 0.42), text, fs, Style.Face.HAND, Color("2b3f6b"))
		Draw.text(self, Vector2(size.x / 2.0, size.y * 0.8), detail, Style.px(12), Style.Face.SANS, Style.INK_SOFT)
