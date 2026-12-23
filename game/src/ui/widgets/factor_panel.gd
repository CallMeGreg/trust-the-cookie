class_name FactorPanel
extends Control
## Base x Pattern x Ticket (x Final) = Luck, always visible. Tapping a factor asks what built it.

signal asked(factor: int)

const NAMES: PackedStringArray = ["Base", "Pattern", "Ticket", "Final"]

var caption := "this meal"
var preview := false
var _shown: Array[float] = [0.0, 0.0, 0.0, 1.0, 0.0]
var _goal: Array[float] = [0.0, 0.0, 0.0, 1.0, 0.0]
var _bump: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var _final_text := "1"
var _tween: Tween
var _centers: Array[float] = []


func _init() -> void:
	mouse_filter = MOUSE_FILTER_STOP


func show_result(r: ScoreResult, is_preview := false, animate := true, caption_ := "") -> void:
	preview = is_preview
	caption = caption_ if caption_ != "" else ("if cracked" if is_preview else "this meal")
	_final_text = r.final_text()
	var next: Array[float] = [r.base, r.pattern, r.ticket, float(r.final_num) / r.final_den, r.luck]
	accessibility_name = "Base %d times Pattern %d times Ticket %d%s equals %d Luck %s" % [r.base, r.pattern, r.ticket,
		" times Final " + _final_text if r.has_final() else "", r.luck, caption]
	if _tween:
		_tween.kill()
	if not animate or Juice.calm():
		_shown = next.duplicate()
		_goal = next
		_bump.fill(0.0)
		queue_redraw()
		return
	var from := _shown.duplicate()
	var changed := next.map(func(v: float) -> bool: return true)
	for i in 5:
		changed[i] = not is_equal_approx(next[i], _goal[i])
	_goal = next
	var step := func(k: float) -> void:
		var e := 1.0 - pow(1.0 - k, 3.0)
		for i in 5:
			_shown[i] = lerpf(from[i], next[i], e)
			_bump[i] = sin(k * PI) if changed[i] else 0.0
		queue_redraw()
	_tween = Juice.tween(self)
	_tween.tween_method(step, 0.0, 1.0, 0.2)


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var fill := Color(Style.PANEL, 0.72)
	if preview:
		draw_style_box(Style.box(fill, Color.TRANSPARENT, 0.0, 10.0), r)
		Draw.dashed_box(self, r.grow(-0.6), Color(Style.GOLD, 0.75), 4.0, 1.3, 10.0)
	else:
		draw_style_box(Style.box(fill, Style.HAIRLINE, 1.0, 10.0), r)
	var has_final := not is_equal_approx(_goal[3], 1.0)
	var columns: Array[float] = [0.09, 0.275, 0.46, 0.635, 0.86]
	if not has_final:
		columns = [0.105, 0.325, 0.55, 0.0, 0.84]
	_centers = columns
	var top := size.y * 0.37
	var low := size.y * 0.77
	var big := Style.px(22)
	for i in 5:
		if i == 3 and not has_final:
			continue
		var x := columns[i] * size.x
		var text := _final_text if i == 3 else Style.number(roundi(_shown[i]))
		var color := Style.CREAM if i < 4 else Style.GOLD_LIGHT
		var s := roundi(big * (1.0 + 0.16 * _bump[i]))
		var room := size.x * (0.26 if i == 4 else 0.17)
		while s > 10 and Draw.width(text, s, Style.Face.BLACK) > room:
			s -= 1
		Draw.text(self, Vector2(x, top - 2.0 * _bump[i]), text, s, Style.Face.BLACK, color)
		var lw := Draw.text(self, Vector2(x, low), NAMES[i] if i < 4 else caption, Style.px(11.5), Style.Face.SANS, Style.CREAM_SOFT)
		if i < 4:  # a dotted rule under a word means it can be tapped
			var dot := x - lw / 2.0
			while dot < x + lw / 2.0:
				draw_rect(Rect2(dot, low + Style.px(11.5) * 0.62, 1.4, 1.2), Color(Style.GOLD, 0.6))
				dot += 3.6
	var signs: Array = [[0, 1, "×"], [1, 2, "×"], [2, 4, "="]] if not has_final else [[0, 1, "×"], [1, 2, "×"], [2, 3, "×"], [3, 4, "="]]
	for g: Array in signs:
		var mid := (columns[g[0]] + columns[g[1]]) / 2.0 * size.x - (8.0 if g[1] == 4 else 0.0)
		Draw.text(self, Vector2(mid, top + 1.0), g[2], Style.px(15), Style.Face.SANS, Style.CREAM_FAINT)


## Where one factor stands, in global space.
func column(factor: int) -> Rect2:
	var w := maxf(Draw.width(NAMES[factor], Style.px(11.5), Style.Face.SANS) + 4.0, size.x * 0.14)
	return Rect2(global_position + Vector2(_centers[factor] * size.x - w / 2.0, 3.0), Vector2(w, size.y - 6.0)) if not _centers.is_empty() else get_global_rect()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not _centers.is_empty():
		var best := 0
		for i in 5:
			if _centers[i] > 0.0 and absf(_centers[i] * size.x - event.position.x) < absf(_centers[best] * size.x - event.position.x):
				best = i
		asked.emit(best)
		accept_event()
