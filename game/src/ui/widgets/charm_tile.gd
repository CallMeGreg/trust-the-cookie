class_name CharmTile
extends Control
## A charm in your pocket, or an empty place for one.

signal tapped

var charm := -1
var disabled := false
var selected := false
var _art := Style.image(null)
var _name := Style.label("", 11.5, Style.Face.BOLD, Style.CREAM, HORIZONTAL_ALIGNMENT_CENTER)


func _init() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	Juice.enable(self)
	_name.autowrap_mode = TextServer.AUTOWRAP_WORD
	_name.max_lines_visible = 2
	_name.add_theme_constant_override("line_spacing", -3)
	add_child(_art)
	add_child(_name)
	resized.connect(_place)


func show_charm(c: int, disabled_ := false) -> void:
	charm = c
	disabled = disabled_
	_art.visible = c >= 0
	_name.visible = c >= 0
	if c >= 0:
		_art.texture = Style.texture("sprites/charm_%s.png" % Content.charms[c].key)
		_name.text = Content.charms[c].name
		accessibility_name = "%s. %s" % [Content.charms[c].name, Content.charms[c].effect]
	else:
		accessibility_name = "No charm"
	modulate = Color(0.6, 0.55, 0.55) if disabled and c >= 0 else Color.WHITE
	_place()
	queue_redraw()


func select(on: bool) -> void:
	selected = on
	queue_redraw()


func _place() -> void:
	_art.position = Vector2(5, size.y * 0.08)
	_art.size = Vector2(size.x - 10, size.y * 0.52)
	_name.position = Vector2(3, size.y * 0.61)
	var room := Vector2(size.x - 6, size.y * 0.36)
	if charm >= 0:
		_name.add_theme_font_size_override("font_size", Style.fit_size(_name.text, Style.Face.BOLD, room, Style.px(11.5), 7, -3.0))
	_name.size = room


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	if charm < 0:
		draw_style_box(Style.box(Color(0.05, 0.015, 0.01, 0.24), Color.TRANSPARENT, 0.0, 9.0), r)
		Draw.dashed_box(self, r.grow(-1.0), Color(Style.GOLD, 0.28), 4.0, 1.2, 9.0)
		Draw.text(self, size / 2.0, "empty", Style.px(10.5), Style.Face.SANS, Style.CREAM_FAINT)
		return
	draw_style_box(Style.box(Style.PANEL, Style.GOLD if selected else Style.HAIRLINE, 2.0 if selected else 1.0, 10.0), r)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and charm >= 0:
		Juice.pop(self, 0.05)
		tapped.emit()
		accept_event()
