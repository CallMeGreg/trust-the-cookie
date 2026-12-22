class_name CoachCard
extends Control
## A short note below the plate. It never covers a number.

var _title := Style.label("", 16, Style.Face.BLACK, Style.CREAM)
var _step := Style.label("", 13, Style.Face.SANS, Style.CREAM_FAINT, HORIZONTAL_ALIGNMENT_RIGHT)
var _text := Style.paragraph("", 14.5, Style.Face.SANS, Style.CREAM)
var delay := 0.0  # words about a new plate wait until it has arrived
var _shown := ""
var _room := Rect2()
var _hug := false


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false
	for c: Control in [_title, _step, _text]:
		add_child(c)
	_text.add_theme_constant_override("line_spacing", 1)
	resized.connect(_place)


func show_note(note: Dictionary) -> void:
	visible = not note.is_empty()
	if not visible:
		_shown = ""
		return
	var id: String = note.title + note.text
	_title.text = note.title
	_text.text = note.text
	_step.text = "%d of 6" % note.step if note.step > 0 else ""
	accessibility_name = note.title + " " + note.text
	accessibility_live = AccessibilityServer.LIVE_POLITE
	if id != _shown:
		_shown = id
		Juice.arrive(self, Vector2(0, 10), delay, 0.24)
	_fill()


## The space it may use. With `hug` it takes only the height of its text and leaves the rest of the table bare.
func settle_in(room: Rect2, hug: bool) -> void:
	_room = room
	_hug = hug
	_fill()


func _fill() -> void:
	var tall := _room.size.y
	if _hug:
		var words := Style.text_height(_text, _room.size.x - 28, Style.px(14.5), 1.0)
		tall = minf(tall, 11 + _title.get_line_height() + words + 13)
	position = _room.position
	size = Vector2(_room.size.x, tall)
	_place()


func _place() -> void:
	var line := _title.get_line_height()
	_title.position = Vector2(14, 9)
	_title.size = Vector2(size.x - 28, line)
	_step.position = _title.position
	_step.size = _title.size
	Style.fit_paragraph(_text, Rect2(14, 11 + line, size.x - 28, maxf(size.y - line - 18, 0)), 14.5, 10, 1.0)
	queue_redraw()


func _draw() -> void:
	draw_style_box(Style.box(Color(0.075, 0.027, 0.016, 0.88), Style.GOLD, 1.6, 11.0), Rect2(Vector2.ZERO, size))
