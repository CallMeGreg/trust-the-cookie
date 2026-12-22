class_name CurseBlock
extends Control
## On cursed days the rule change gets its own block, in plain words.

var curse := 0
var extra := "":
	set(v):
		extra = v
		_text.text = Content.curses[curse].effect + (" " + v if v != "" else "")
var _title := Style.label("", 19, Style.Face.SERIF_BOLD, Style.CREAM)
var _text := Style.paragraph("", 14.5, Style.Face.SANS, Color("f0d9d0"))


func _init(c: int) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	curse = c
	_title.text = Content.curses[c].name
	_text.text = Content.curses[c].effect
	accessibility_name = "Curse. %s. %s" % [_title.text, _text.text]
	add_child(_title)
	add_child(_text)
	resized.connect(_place)


func natural_height(width: float) -> float:
	var f := Style.font(Style.Face.SANS)
	var lines := f.get_multiline_string_size(_text.text, HORIZONTAL_ALIGNMENT_LEFT, width - 84.0, Style.px(14.5)).y
	return maxf(12.0 + Style.px(19) * 1.35 + lines + 14.0, 76.0)


func _place() -> void:
	var h := Style.px(19) * 1.35
	_title.position = Vector2(70, 10)
	_title.size = Vector2(size.x - 82, h)
	_text.position = Vector2(70, 10 + h + 1)
	_text.size = Vector2(size.x - 82, size.y - h - 16)


func _draw() -> void:
	var s := Style.box(Style.CURSE_PANEL, Style.CURSE_LINE, 1.6, 11.0)
	draw_style_box(s, Rect2(Vector2.ZERO, size))
	Draw.icon(self, Vector2(36, minf(size.y / 2.0, 44.0)), 44.0, Style.stamp("q_" + Content.curses[curse].key), Color("f3c4b8"))
