class_name PatternTable
extends Control
## What scores and how far you have grown it. Shows today's value first, not base and formula.

var rows: Array[int] = []
var values: Array[int] = []
var levels: Array[int] = []
var lit := -1  # the pattern to highlight
var show_needs := true
var row_height := 0.0


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func show_patterns(run: RunController, highlight := -1) -> void:
	rows = run.visible_patterns()
	values.clear()
	levels.clear()
	var env := run.env()
	var best := -1
	for p in rows:
		values.append(env.pattern_value(p))
		levels.append(run.s.levels[p])
		if run.s.levels[p] > 0 and (best < 0 or run.s.levels[p] > run.s.levels[best]):
			best = p
	lit = highlight if highlight > 0 else best
	accessibility_name = "Patterns. " + ". ".join(range(rows.size()).map(func(i: int) -> String:
		return "%s, %s, scores %d" % [Content.patterns[rows[i]].name, Content.patterns[rows[i]].needs, values[i]]))
	queue_redraw()


func natural_height() -> float:
	return Style.px(12) * 1.8 + rows.size() * Style.px(15) * 2.05


func _draw() -> void:
	var head := Style.px(12)
	var fs := Style.px(15)
	var top := head * 1.8
	var h := minf((size.y - top) / maxf(rows.size(), 1.0), fs * 2.3)
	var right := size.x - 6.0
	var level_x := size.x * (0.8 if show_needs else 0.7)
	Draw.text(self, Vector2(6, head * 0.7), "Pattern", head, Style.Face.SANS, Style.CREAM_SOFT, HORIZONTAL_ALIGNMENT_LEFT)
	Draw.text(self, Vector2(level_x, head * 0.7), "Level", head, Style.Face.SANS, Style.CREAM_SOFT, HORIZONTAL_ALIGNMENT_RIGHT)
	Draw.text(self, Vector2(right, head * 0.7), "Scores", head, Style.Face.SANS, Style.CREAM_SOFT, HORIZONTAL_ALIGNMENT_RIGHT)
	for i in rows.size():
		var y := top + i * h
		if rows[i] == lit:
			draw_style_box(Style.box(Color(Style.GOLD, 0.17), Color.TRANSPARENT, 0.0, 6.0), Rect2(0, y + 1, size.x, h - 2))
		draw_line(Vector2(0, y), Vector2(size.x, y), Color(Style.GOLD, 0.16), 1.0)
		var mid := y + h / 2.0
		var def := Content.patterns[rows[i]]
		Draw.text(self, Vector2(6, mid), def.name, fs, Style.Face.BOLD, Style.CREAM, HORIZONTAL_ALIGNMENT_LEFT)
		if show_needs:
			var small := Style.px(12.5)
			var x := maxf(size.x * 0.29, 6.0)
			while small > 8 and Draw.width(def.needs, small, Style.Face.SANS) > level_x - x - 30.0:
				small -= 1
			Draw.text(self, Vector2(x, mid), def.needs, small, Style.Face.SANS, Style.CREAM_SOFT, HORIZONTAL_ALIGNMENT_LEFT)
		Draw.text(self, Vector2(level_x, mid), str(levels[i]) if levels[i] > 0 else "–", fs, Style.Face.SANS,
				Style.CREAM if levels[i] > 0 else Style.CREAM_FAINT, HORIZONTAL_ALIGNMENT_RIGHT)
		Draw.text(self, Vector2(right, mid), "×%d" % values[i], fs, Style.Face.BLACK, Style.GOLD_LIGHT if rows[i] == lit else Style.CREAM, HORIZONTAL_ALIGNMENT_RIGHT)
