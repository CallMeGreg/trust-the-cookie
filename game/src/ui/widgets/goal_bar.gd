class_name GoalBar
extends Control
## Target and what is still needed. Solid gold is Luck already banked; the striped part is this meal so far.

var target := 1
var banked := 0.0
var pending := 0.0
var need_label := "Need"
var need_text := ""
var _tween: Tween


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func show_values(target_: int, banked_: int, pending_: int, label: String, text: String, animate := true) -> void:
	target = maxi(target_, 1)
	need_label = label
	need_text = text
	accessibility_name = "Target %d. %s %s." % [target, label, text]
	if _tween:
		_tween.kill()
	if not animate or Juice.calm():
		banked = banked_
		pending = pending_
		queue_redraw()
		return
	_tween = Juice.tween(self).set_parallel()
	_tween.tween_method(func(v: float) -> void: banked = v; queue_redraw(), banked, float(banked_), 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_method(func(v: float) -> void: pending = v; queue_redraw(), pending, float(pending_), 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _draw() -> void:
	var small := Style.px(14)
	var bar := Rect2(0, size.y - 13, size.x, 13)
	var mid := (size.y - 13) / 2.0 - 1.0
	var w := Draw.text(self, Vector2(0, mid), "Target", small, Style.Face.SANS, Style.CREAM_SOFT, HORIZONTAL_ALIGNMENT_LEFT)
	Draw.text(self, Vector2(w + 6, mid), Style.number(target), Style.px(15.5), Style.Face.BLACK, Style.CREAM, HORIZONTAL_ALIGNMENT_LEFT)
	w = Draw.text(self, Vector2(size.x, mid - 0.5), need_text, Style.px(18), Style.Face.BLACK, Style.CREAM, HORIZONTAL_ALIGNMENT_RIGHT)
	Draw.text(self, Vector2(size.x - w - 6, mid), need_label, small, Style.Face.SANS, Style.CREAM_SOFT, HORIZONTAL_ALIGNMENT_RIGHT)

	draw_style_box(Style.box(Color(0.05, 0.015, 0.01, 0.8), Color(Style.GOLD, 0.5), 1.0, 6.5), bar)
	var inner := bar.grow(-2.0)
	var solid := clampf(banked / target, 0.0, 1.0) * inner.size.x
	var striped := clampf((banked + pending) / target, 0.0, 1.0) * inner.size.x
	if striped > solid + 0.5:
		var r := Rect2(inner.position.x + solid, inner.position.y, striped - solid, inner.size.y)
		draw_rect(r, Color(Style.GOLD, 0.34))
		var x := r.position.x - inner.size.y
		while x < r.end.x:
			var a := Vector2(maxf(x, r.position.x), r.end.y - maxf(r.position.x - x, 0.0))
			var b := Vector2(minf(x + inner.size.y, r.end.x), r.position.y + maxf(x + inner.size.y - r.end.x, 0.0))
			if b.x > a.x:
				draw_line(a, b, Style.GOLD, 2.4, true)
			x += 6.5
	if solid > 1.0:
		var s := Style.box(Style.GOLD, Color.TRANSPARENT, 0.0, minf(4.5, solid / 2.0))
		draw_style_box(s, Rect2(inner.position, Vector2(solid, inner.size.y)))
		draw_rect(Rect2(inner.position + Vector2(3, 1.4), Vector2(maxf(solid - 6.0, 0.0), 1.6)), Color(1, 1, 1, 0.35))
