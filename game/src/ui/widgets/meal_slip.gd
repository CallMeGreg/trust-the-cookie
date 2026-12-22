class_name MealSlip
extends Paper
## A cracked cookie's slip in the meal row, or an empty place waiting for one.

var cookie := Cookie.NONE
var hit := false
var blank := false
var member := false
var next := false
var word := "next"
var warm := false  # four hits so far: one more is a Lucky Break
var show_tag := true


func show_cookie(c: int, hit_: bool, tag_lit: bool, blank_ := false) -> void:
	cookie = c
	hit = hit_
	blank = blank_
	show_tag = tag_lit
	next = false
	ring = Style.JADE_LIGHT if hit else Color.TRANSPARENT
	accessibility_name = "" if c == 0 else Cookie.describe(c) + (", lucky" if hit else "")
	queue_redraw()


func show_empty(is_next: bool, four_hits := false) -> void:
	cookie = Cookie.NONE
	next = is_next
	warm = is_next and four_hits
	word = "one more" if warm else "next"
	member = false
	ring = Color.TRANSPARENT
	queue_redraw()


func mark(on: bool) -> void:
	member = on
	queue_redraw()


func _draw() -> void:
	if cookie == Cookie.NONE:
		if warm:
			draw_texture_rect(Style.texture("ui/glow_soft.png"), Rect2(-size * 0.55, size * 2.1), false, Color(1.0, 0.72, 0.28, 0.42))
		draw_style_box(Style.box(Color(0.05, 0.015, 0.01, 0.26), Color.TRANSPARENT, 0.0, 6.0), Rect2(Vector2.ZERO, size))
		Draw.dashed_box(self, Rect2(Vector2.ONE, size - Vector2.ONE * 2.0), Color(Style.GOLD, 0.8 if next else 0.28), 4.0, 1.3, 6.0)
		if next:
			Draw.text(self, size / 2.0, word, Style.px(12), Style.Face.BOLD if warm else Style.Face.SANS, Style.GOLD_LIGHT if warm else Style.GOLD)
		return
	super()
	var ink := Color(Style.INK, 0.45) if blank else Style.INK
	Draw.text(self, Vector2(size.x / 2.0, size.y * 0.41), str(Cookie.num(cookie)), roundi(minf(size.y * 0.42, size.x * 0.46)), Style.Face.BLACK, ink)
	Draw.icon(self, Vector2(size.x / 2.0, size.y * 0.75), minf(size.y * 0.21, 26.0), Style.tag_icon(Cookie.tag(cookie)), Color(Style.BURGUNDY, 1.0 if show_tag else 0.38))
	if member:
		draw_style_box(Style.box(Style.GOLD, Color.TRANSPARENT, 0.0, 2.0), Rect2(size.x * 0.17, size.y - 8.0, size.x * 0.66, 3.6))
