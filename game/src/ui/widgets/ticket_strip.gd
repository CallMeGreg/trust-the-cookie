class_name TicketStrip
extends Control
## The lucky ticket: six numbers and their Heat. A filled jade circle means that number is already in this meal.

signal tapped

var numbers: Array[int] = []
var heat: Array[int] = []
var filled: Array[int] = []
var aimed := 0  # the previewed cookie's number
var silenced := 0  # Friday the 13th
var halved := false  # Unlucky stars
var gains := {}  # number -> Heat gained, shown after a day is cleared
var _bump := {}


func _init() -> void:
	mouse_filter = MOUSE_FILTER_PASS


func show_ticket(s: RunState, filled_: Array[int], animate := true) -> void:
	numbers = s.ticket.duplicate()
	heat = s.heat.duplicate()
	silenced = s.hottest_number() if s.curse() == Content.Curse.FRIDAY_13 else 0
	halved = s.curse() == Content.Curse.UNLUCKY_STARS
	if animate:
		for n in filled_:
			if not filled.has(n):
				_pop(n)
	filled = filled_.duplicate()
	accessibility_name = "Your ticket: " + ", ".join(numbers.map(func(n: int) -> String: return "%d with Heat %d" % [n, heat[n]]))
	queue_redraw()


func pop(n: int) -> void:
	_pop(n)


func _pop(n: int) -> void:
	if Juice.calm():
		return
	Juice.tween(self).tween_method(func(k: float) -> void: _bump[n] = sin(k * PI) * (1.0 - k * 0.4); queue_redraw(), 0.0, 1.0, 0.36)


func center_of(n: int) -> Vector2:
	var i := numbers.find(n)
	return global_position + Vector2((i + 0.5) * size.x / 6.0, size.y * 0.36)


func _draw() -> void:
	Draw.nine(self, Style.texture("ui/paper_shadow.png"), Rect2(Vector2(-5, -4), size + Vector2(16, 18)), Vector4(80, 80, 80, 80), 0.24, Color(0, 0, 0, 0.5))
	Draw.nine(self, Style.texture("ui/ticket_paper.png"), Rect2(Vector2.ZERO, size), Vector4(60, 48, 60, 48), 1.0 / 3.0)
	var cell := size.x / 6.0
	var radius := minf(size.y * 0.285, cell * 0.36)
	for i in numbers.size():
		var n := numbers[i]
		var c := Vector2((i + 0.5) * cell, size.y * 0.36)
		var b: float = _bump.get(n, 0.0)
		var rad := radius * (1.0 + b * 0.22)
		var off := n == silenced
		var ink := Color(Style.INK_SOFT, 0.55) if off else Style.BURGUNDY
		if filled.has(n) and not off:
			draw_circle(c, rad + 0.5, Style.JADE, true, -1.0, true)
			ink = Style.CREAM
		else:
			if n == aimed and not off:
				draw_circle(c, rad, Color(Style.JADE_LIGHT, 0.32), true, -1.0, true)
			draw_circle(c, rad, Style.JADE if n == aimed and not off else ink, false, 2.0, true)
		Draw.text(self, c, str(n), roundi(rad * 1.12), Style.Face.BLACK, ink)
		if off:
			draw_line(c + Vector2(-rad, rad) * 0.72, c + Vector2(rad, -rad) * 0.72, ink, 2.0, true)
		var h := heat[n]
		var text := str(h)
		if halved:
			text = str((h + 1) / 2)
		if gains.has(n):
			text = "%d +%d" % [h - gains[n], gains[n]]
		var y := size.y * 0.81
		var s := Style.px(12.5)
		var w := Draw.width(text, s, Style.Face.BOLD)
		var icon := 14.0 + minf(h, 12) * 0.25
		Draw.icon(self, Vector2(c.x - (w + 2.0) / 2.0, y), icon, Style.texture("sprites/chili_small.png"), Color(1, 1, 1, 0.45 if off else 1.0))
		Draw.text(self, Vector2(c.x + icon / 2.0 + 1.0, y), text, s, Style.Face.BOLD, Style.JADE if gains.has(n) else (Color(Style.INK, 0.5) if off else Style.INK))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		tapped.emit()
