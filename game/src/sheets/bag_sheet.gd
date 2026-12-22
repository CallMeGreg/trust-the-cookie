class_name BagSheet
extends Sheet
## Everything still to come, in public. Counts are exact; cookies that would clear the day are marked only on the last cookie.

var _grid := NumberGrid.new()


static func fill_grid(grid: NumberGrid, run: RunController) -> void:
	grid.counts = {}
	for n in range(1, 37):
		grid.counts[n] = 0
	for c in run.s.remaining():
		grid.counts[Cookie.num(c)] += 1
	grid.lucky = {}
	for n in run.s.ticket:
		grid.lucky[n] = true
	grid.gold = {}
	if run.is_last_cookie():
		for n: int in run.odds().numbers:
			grid.gold[n] = true
	grid.queue_redraw()


func build() -> void:
	var run := App.run
	var s := run.s
	var left := s.remaining()
	_title.text = "%d cookies left" % left.size()
	_note.text = "Day %d · %s" % [s.day, Content.MEAL_NAMES[s.meal_index]]
	fill_grid(_grid, run)
	var width := body.custom_minimum_size.x if body.custom_minimum_size.x > 0.0 else 350.0
	_grid.custom_minimum_size = Vector2(0, NumberGrid.natural_height(width))
	body.add_child(_grid)
	var legend := Legend.new()
	legend.last = run.is_last_cookie()
	legend.custom_minimum_size.y = Style.px(13) * 1.7
	body.add_child(legend)
	var tags := TagCounts.new()
	for c in left:
		tags.counts[Cookie.tag(c)] += 1
	tags.custom_minimum_size.y = Style.px(13) * 4.4
	body.add_child(tags)
	var close_button := GameButton.new("Back to the table", GameButton.Look.DARK)
	close_button.pressed.connect(func() -> void: main.close_sheet())
	footer.add_child(close_button)


func arrange() -> void:
	super()
	var h := NumberGrid.natural_height(body.custom_minimum_size.x)
	if absf(_grid.custom_minimum_size.y - h) > 1.0:
		_grid.custom_minimum_size.y = h
		super()


func key(event: InputEvent) -> bool:
	if event is InputEventKey and event.keycode == KEY_B:
		main.close_sheet()
		return true
	return false


class Legend:
	extends Control
	var last := false

	func _draw() -> void:
		var x := 2.0
		var fs := Style.px(12.5)
		var mid := size.y / 2.0
		var items: Array = [["on your ticket", Color.TRANSPARENT, Style.JADE_LIGHT]]
		if last:
			items.append(["clears the day now", Style.GOLD, Style.GOLD])
		items.append(["none left", Color.TRANSPARENT, Color(Style.GOLD, 0.25)])
		for i: Array in items:
			draw_style_box(Style.box(i[1], i[2], 2.0, 3.0), Rect2(x, mid - 6, 13, 12))
			x += 19.0
			x += Draw.text(self, Vector2(x, mid), i[0], fs, Style.Face.SANS, Style.CREAM_SOFT, HORIZONTAL_ALIGNMENT_LEFT) + 16.0


class TagCounts:
	extends Control
	var counts: Array[int] = [0, 0, 0, 0, 0]

	func _draw() -> void:
		var fs := Style.px(12)
		for t in 5:
			var x := (t + 0.5) * size.x / 5.0
			Draw.icon(self, Vector2(x, size.y * 0.18), fs * 1.35, Style.tag_icon(t), Style.CREAM)
			Draw.text(self, Vector2(x, size.y * 0.5), Content.TAG_NAMES[t], fs, Style.Face.SANS, Style.CREAM_SOFT)
			Draw.text(self, Vector2(x, size.y * 0.82), str(counts[t]), Style.px(16), Style.Face.BLACK, Style.CREAM)
