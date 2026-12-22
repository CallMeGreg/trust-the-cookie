class_name MealTabs
extends Control
## Landscape only: Breakfast, Lunch and Dinner with what each one made.

var _cells: Array = []  # [name, value, state] state: 0 done, 1 now, 2 later, 3 not served


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func show_day(run: RunController) -> void:
	var s := run.s
	_cells.clear()
	for i in 3:
		if i >= s.meals_max:
			_cells.append([Content.MEAL_NAMES[i], "closed", 3])
		elif i < s.meals.size() and (i < s.meal_index or s.phase == RunState.Phase.SCORED):
			_cells.append([Content.MEAL_NAMES[i], Style.number(s.meals[i].luck), 0])
		elif i == s.meal_index:
			_cells.append([Content.MEAL_NAMES[i], "now", 1])
		else:
			_cells.append([Content.MEAL_NAMES[i], "—", 2])
	queue_redraw()


func _draw() -> void:
	var gap := 8.0
	var w := (size.x - gap * 2.0) / 3.0
	for i in _cells.size():
		var r := Rect2(i * (w + gap), 0, w, size.y)
		var state: int = _cells[i][2]
		draw_style_box(Style.box(Color(Style.PANEL, 0.8), Style.GOLD if state == 1 else Style.HAIRLINE, 2.2 if state == 1 else 1.0, 9.0), r)
		var a := 0.5 if state == 3 else 1.0
		Draw.text(self, r.position + Vector2(12, size.y * 0.32), _cells[i][0], Style.px(12.5), Style.Face.SANS, Color(Style.CREAM_SOFT, a), HORIZONTAL_ALIGNMENT_LEFT)
		Draw.text(self, r.position + Vector2(12, size.y * 0.68), _cells[i][1], Style.px(15), Style.Face.BLACK, Color(Style.CREAM, a), HORIZONTAL_ALIGNMENT_LEFT)
