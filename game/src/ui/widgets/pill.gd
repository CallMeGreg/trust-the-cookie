class_name Pill
extends Control
## A small capsule of text: LUCKY +7, a price, the money in your pocket.

var text := ""
var fill := Style.PANEL_SOLID
var ink := Style.CREAM
var line := Color.TRANSPARENT
var font_size := 12.0
var icon: Texture2D


func _init(text_ := "", fill_ := Style.PANEL_SOLID, ink_ := Style.CREAM, size_ := 12.0, line_ := Color.TRANSPARENT) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	text = text_
	fill = fill_
	ink = ink_
	font_size = size_
	line = line_


static func price(amount: int) -> Pill:
	return Pill.new("free" if amount == 0 else Style.money(amount), Style.GOLD, Color("2a1409"), 14.0)


## Money where nothing is for sale: only the number, because next to buttons a capsule looks like one more of them.
static func plain(text_ := "") -> Pill:
	return Pill.new(text_, Color.TRANSPARENT, Style.GOLD_LIGHT, 16.0)


func set_text(value: String) -> void:
	text = value
	queue_redraw()


func natural() -> Vector2:
	var s := Style.px(font_size)
	var w := Draw.width(text, s, Style.Face.BLACK)
	return Vector2(w + (s * 1.15 if fill.a > 0.0 else 0.0) + (s * 1.2 if icon else 0.0), s * 1.62)


## Sizes the pill to its text around a center point.
func center_at(p: Vector2) -> void:
	size = natural()
	position = p - size / 2.0


func _draw() -> void:
	draw_style_box(Style.box(fill, line, 1.0, size.y / 2.0), Rect2(Vector2.ZERO, size))
	var s := Style.px(font_size)
	var x := size.x / 2.0
	if icon:
		Draw.icon(self, Vector2(s * 1.0, size.y / 2.0), s * 1.1, icon, ink)
		x += s * 0.55
	Draw.text(self, Vector2(x, size.y / 2.0), text, s, Style.Face.BLACK, ink)
