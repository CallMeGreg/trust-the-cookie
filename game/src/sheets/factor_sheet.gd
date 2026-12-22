class_name FactorSheet
extends Sheet
## What built one factor of the sum on the table, line by line.

const NAMES: PackedStringArray = ["Base", "Pattern", "Ticket", "Final"]
const HELP: PackedStringArray = [
	"10 for each cookie in the meal, plus bonuses.",
	"The value of the best pattern in the meal, plus bonuses.",
	"2, plus the Heat of every hit, plus bonuses. A hit is a cookie whose number is on your ticket. Heat grows when a meal clears the day.",
	"Everything that multiplies the whole meal: Rare fortunes, some charms, and a Lucky Break when all five cookies are hits.",
]

var factor := 0
var cookie := 0


func _init(factor_: int, cookie_ := 0) -> void:
	super()
	factor = factor_
	cookie = cookie_
	heading = NAMES[factor]


func build() -> void:
	var run := App.run
	var meal := run.s.meal.duplicate()
	if cookie != Cookie.NONE:
		meal.append(cookie)
	var r := Scoring.score(run.env(), meal, true)
	_note.text = "if %d is cracked" % Cookie.num(cookie) if cookie != Cookie.NONE else "this meal so far"
	var lines: Array = [r.base_lines, r.pattern_lines, r.ticket_lines, r.final_lines][factor]
	var totals: Array = [str(r.base), str(r.pattern), str(r.ticket), "×" + r.final_text()]
	for l: Array in lines:
		body.add_child(Row.new("Every meal starts with" if factor == 2 and l[0] == "" else l[0], l[1]))
	if lines.is_empty():
		body.add_child(Row.new("Nothing yet", "×1"))
	body.add_child(Row.new(NAMES[factor], totals[factor], true))
	body.add_child(Style.paragraph(HELP[factor], 14, Style.Face.SANS, Style.CREAM_SOFT))
	if factor == 1:
		var more := GameButton.new("See every pattern", GameButton.Look.DARK)
		more.pressed.connect(func() -> void: main.open_sheet(PatternSheet.new()))
		footer.add_child(more)
	var close_button := GameButton.new("Close", GameButton.Look.DARK)
	close_button.pressed.connect(func() -> void: main.close_sheet())
	footer.add_child(close_button)


## A name on the left, a value on the right, a hairline below.
class Row:
	extends Control
	var left := ""
	var right := ""
	var strong := false
	var ink := Style.CREAM
	var value_ink := Style.CREAM
	var rule := Color(Style.GOLD, 0.2)

	func _init(left_: String, right_: String, strong_ := false) -> void:
		left = left_
		right = right_
		strong = strong_
		accessibility_name = "%s: %s" % [left, right]
		mouse_filter = MOUSE_FILTER_IGNORE
		custom_minimum_size.y = Style.px(17 if strong else 15) * 1.95

	func _draw() -> void:
		var fs := Style.px(17 if strong else 15)
		var w := Draw.text(self, Vector2(size.x, size.y / 2.0), right, fs, Style.Face.BLACK, value_ink, HORIZONTAL_ALIGNMENT_RIGHT)
		var left_size := fs
		var face := Style.Face.BLACK if strong else Style.Face.SANS
		while left_size > 9 and Draw.width(left, left_size, face) > size.x - w - 12.0:
			left_size -= 1
		Draw.text(self, Vector2(0, size.y / 2.0), left, left_size, face, ink, HORIZONTAL_ALIGNMENT_LEFT)
		draw_line(Vector2(0, size.y - 0.5), Vector2(size.x, size.y - 0.5), rule, 1.0)
