class_name NumberGrid
extends Control
## The 6 x 6 grid of numbers. One component, learned once: the bag, special orders and the journal all use it.

signal chosen(number: int)

var counts := {}  # number -> small figure in the corner; missing means none
var lucky := {}  # number -> true, drawn with a jade ring
var gold := {}  # number -> true, filled gold
var picked: Array[int] = []
var struck: Array[int] = []
var allowed: Callable  # number -> bool; when unset nothing can be tapped
var show_counts := true
var _hover := 0


func _init() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	mouse_exited.connect(func() -> void: _hover = 0; queue_redraw())
	focus_mode = FOCUS_ALL
	focus_entered.connect(func() -> void:
		if _hover == 0 and has_focus(true):
			_hover = 15
		queue_redraw())
	focus_exited.connect(queue_redraw)


static func natural_height(width: float) -> float:
	return width * 0.76


func cell(n: int) -> Rect2:
	var gap := size.x * 0.018
	var w := (size.x - gap * 5.0) / 6.0
	var h := (size.y - gap * 5.0) / 6.0
	var i := n - 1
	return Rect2((i % 6) * (w + gap), (i / 6) * (h + gap), w, h)


func _can(n: int) -> bool:
	return allowed.is_valid() and allowed.call(n)


func _draw() -> void:
	for n in range(1, 37):
		var r := cell(n)
		var has: bool = counts.has(n) and counts[n] > 0
		var live := has if not allowed.is_valid() else _can(n) or picked.has(n)
		var fill := Color(0.05, 0.015, 0.01, 0.62) if live else Color(0.05, 0.015, 0.01, 0.2)
		var ink := Style.CREAM if live else Color(Style.CREAM_FAINT, 0.42)
		var line := Color(Style.GOLD, 0.42 if live else 0.13)
		var width := 1.0
		if gold.has(n):
			fill = Style.GOLD
			ink = Color("2a1409")
			line = Style.GOLD_LIGHT
		if lucky.has(n):
			line = Style.JADE_LIGHT if live or gold.has(n) else Color(Style.JADE_LIGHT, 0.4)
			width = 2.4
		if picked.has(n):
			fill = Style.BURGUNDY
			ink = Style.CREAM
			line = Style.GOLD_LIGHT
			width = 2.4
		elif n == _hover and _can(n):
			fill = fill.lightened(0.12)
		draw_style_box(Style.box(fill, line, width, minf(r.size.y * 0.18, 8.0)), r.grow(-0.5))
		var fs := roundi(minf(r.size.y * 0.42, r.size.x * 0.4))
		Draw.text(self, r.get_center() - Vector2(0, 1), str(n), fs, Style.Face.BLACK, ink)
		if show_counts and counts.has(n):
			Draw.text(self, r.end - Vector2(6, r.size.y * 0.2), str(counts[n]), maxi(roundi(r.size.y * 0.24), 9), Style.Face.BOLD,
					Color(ink, 0.85 if live else 0.5), HORIZONTAL_ALIGNMENT_RIGHT)
		if n == _hover and has_focus(true):
			draw_style_box(GameButton.focus_ring(), r)
		if struck.has(n):
			draw_line(r.position + r.size * 0.2, r.end - r.size * 0.2, Style.GOLD_LIGHT, 2.4, true)


func _at(p: Vector2) -> int:
	for n in range(1, 37):
		if cell(n).grow(size.x * 0.008).has_point(p):
			return n
	return 0


## Arrow keys walk the grid; past its edge, focus moves on as usual.
func _walk(event: InputEvent) -> bool:
	for step: Array in [["ui_left", -1, 0], ["ui_right", 1, 0], ["ui_up", 0, -1], ["ui_down", 0, 1]]:
		if event.is_action_pressed(step[0], true):
			var x := (_hover - 1) % 6 + int(step[1])
			var y := (_hover - 1) / 6 + int(step[2])
			if _hover > 0 and x >= 0 and x < 6 and y >= 0 and y < 6:
				_hover = y * 6 + x + 1
				queue_redraw()
				return true
	return false


func _gui_input(event: InputEvent) -> void:
	if _walk(event):
		accept_event()
		return
	if event.is_action_pressed("ui_accept") and _hover > 0 and _can(_hover):
		accept_event()
		Sfx.play("tap")
		chosen.emit(_hover)
		return
	if event is InputEventMouseMotion:
		var n := _at(event.position)
		if n != _hover:
			_hover = n
			mouse_default_cursor_shape = CURSOR_POINTING_HAND if _can(n) else CURSOR_ARROW
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var n := _at(event.position)
		if n > 0 and _can(n):
			Haptics.tap(Haptics.Tap.SELECT)
			Sfx.play("tap")
			chosen.emit(n)
			accept_event()
