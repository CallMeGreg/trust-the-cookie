class_name TopBar
extends Control
## Back arrow, a title and an optional pill on the right.

signal went_back

var pill: Pill
var action: Button
var _back := GameButton.Glyph.new("back", "Back")
var _title: Label


func _init(title: String, with_back := true) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_title = Style.label(title, 16, Style.Face.BLACK)
	add_child(_title)
	add_child(_back)
	_back.visible = with_back
	_back.pressed.connect(func() -> void: went_back.emit())
	resized.connect(_place)


func set_title(text: String) -> void:
	_title.text = text


func add_pill(p: Pill) -> void:
	pill = p
	add_child(p)
	_place()


func add_action(b: Button) -> void:
	action = b
	add_child(b)
	_place()


func _place() -> void:
	_back.size = Vector2(50, 50)
	_back.position = Vector2(-16, size.y / 2.0 - 25)
	_title.position = Vector2(26 if _back.visible else 0, 0)
	_title.size = size
	var right := size.x
	if action:
		action.size = Vector2(50, 50)
		action.position = Vector2(size.x - 43, size.y / 2.0 - 25)  # what is seen of it ends where the bar does
		right -= 46
	if pill:
		pill.size = pill.natural()
		pill.position = Vector2(right - pill.size.x, (size.y - pill.size.y) / 2.0)
