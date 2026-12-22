class_name CheckPaper
extends Control
## The diner check: what the day made, what grew, what you earned, and one line in the cook's handwriting.

const PAD := 22.0

var title := ""
var rows: Array = []  # ["row", left, right, strong] | ["rule"] | ["heat", [[n, from, to]...]] | ["head", text]
var note := ""
var zoom := 1.0


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	Juice.enable(self)


## The largest type, up to the player's text size, at which the whole check fits.
func fit(room: float) -> float:
	zoom = App.settings.text_scale()
	while zoom > 0.8 and natural_height() > room:
		zoom -= 0.02
	queue_redraw()
	return natural_height()


func _px(s: float) -> int:
	return roundi(s * zoom)


func _row_height(r: Array) -> float:
	match r[0]:
		"rule": return 15.0
		"heat": return 56.0 * minf(zoom, 1.15)
	return _px(17 if r.size() > 3 and r[3] else 15) * 1.82


func natural_height() -> float:
	var h := PAD + _px(23) * 1.6
	for r: Array in rows:
		h += _row_height(r)
	return h + (_px(21) * 2.2 if note != "" else 8.0) + PAD + 8.0


func _draw() -> void:
	Draw.nine(self, Style.texture("ui/paper_shadow.png"), Rect2(Vector2(-10, -8), size + Vector2(30, 34)), Vector4(80, 80, 80, 80), 0.34, Color(0, 0, 0, 0.6))
	Draw.nine(self, Style.texture("ui/check_paper.png"), Rect2(Vector2.ZERO, size), Vector4(48, 48, 48, 72), 1.0 / 3.0)
	var y := PAD
	var fs := _px(23)
	Draw.text(self, Vector2(size.x / 2.0, y + fs * 0.6), title, fs, Style.Face.SERIF_BOLD, Style.INK)
	y += fs * 1.6
	var left := PAD
	var right := size.x - PAD
	for r: Array in rows:
		var h := _row_height(r)
		var mid := y + h / 2.0
		match r[0]:
			"row":
				var strong: bool = r.size() > 3 and r[3]
				var s := _px(17 if strong else 15)
				var w := Draw.text(self, Vector2(right, mid), r[2], s, Style.Face.BLACK if strong else Style.Face.BOLD, Style.INK, HORIZONTAL_ALIGNMENT_RIGHT)
				var ls := s
				while ls > 9 and Draw.width(r[1], ls, Style.Face.SANS) > right - left - w - 10.0:
					ls -= 1
				Draw.text(self, Vector2(left, mid), r[1], ls, Style.Face.BOLD if strong else Style.Face.SANS, Style.INK, HORIZONTAL_ALIGNMENT_LEFT)
				draw_line(Vector2(left, y + h - 0.5), Vector2(right, y + h - 0.5), Color(Style.INK, 0.12), 1.0)
			"head":
				Draw.text(self, Vector2(left, mid), r[1], _px(15), Style.Face.SANS, Style.INK_SOFT, HORIZONTAL_ALIGNMENT_LEFT)
			"rule":
				var x := left
				while x < right:
					draw_line(Vector2(x, mid), Vector2(minf(x + 4.0, right), mid), Color(Style.INK, 0.42), 1.2)
					x += 7.0
			"heat":
				var items: Array = r[1]
				var gap := 6.0
				var w := minf((right - left - gap * (items.size() - 1)) / maxf(items.size(), 1.0), 72.0)
				for i in items.size():
					var b := Rect2(left + i * (w + gap), y + 3.0, w, h - 9.0)
					draw_style_box(Style.box(Color(Style.BURGUNDY, 0.06), Color(Style.BURGUNDY, 0.5), 1.2, 6.0), b)
					Draw.text(self, Vector2(b.get_center().x, b.position.y + b.size.y * 0.32), str(items[i][0]), _px(17), Style.Face.BLACK, Style.BURGUNDY)
					var grew := "%d → %d" % [items[i][1], items[i][2]]
					var gs := _px(12.5)
					while gs > 8 and Draw.width(grew, gs, Style.Face.BOLD) > b.size.x - 22.0:
						gs -= 1
					Draw.text(self, Vector2(b.get_center().x + 6.0, b.position.y + b.size.y * 0.74), grew, gs, Style.Face.BOLD, Style.INK)
					Draw.icon(self, Vector2(b.position.x + 10.0, b.position.y + b.size.y * 0.73), 12.0, Style.texture("sprites/chili_small.png"))
		y += h
	if note != "":
		var ns := _px(21)
		while ns > 12 and Draw.width(note, ns, Style.Face.HAND) > size.x - PAD * 2.0:
			ns -= 1
		draw_set_transform(Vector2(size.x / 2.0, y + _px(21) * 1.05), -0.03)
		Draw.text(self, Vector2.ZERO, note, ns, Style.Face.HAND, Color("2b3f6b"))
		draw_set_transform(Vector2.ZERO)
