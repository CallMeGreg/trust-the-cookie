class_name Sheet
extends Control
## Something opened over the table: from the bottom in portrait, a drawer on the right in landscape, or a small dialog in
## the middle. The table stays visible behind it and closing it changes nothing.

signal closed

enum Kind { DRAWER, DIALOG }

const PAD := 20.0

var main: Main
var kind := Kind.DRAWER
var dismissable := true
var heading := ""
var note := ""
var body := VBoxContainer.new()
var footer := VBoxContainer.new()
var _dim := ColorRect.new()
var _card := Panel.new()
var _scroll := ScrollContainer.new()
var _head := Control.new()
var _title: Label
var _note: Label


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_dim.color = Color(0.03, 0.01, 0.005, 0.62)
	_dim.gui_input.connect(_on_dim_input)
	add_child(_dim)
	_card.mouse_filter = MOUSE_FILTER_STOP
	add_child(_card)
	_card.add_child(_head)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_card.add_child(_scroll)
	Style.dress_scroll(_scroll)
	body.size_flags_horizontal = SIZE_SHRINK_BEGIN  # the scrollbar gets a gutter of its own, outside the text
	body.add_theme_constant_override("separation", 10)
	_scroll.add_child(body)
	footer.add_theme_constant_override("separation", 10)
	_card.add_child(footer)


## Fill `body` and `footer` here.
func build() -> void:
	pass


func key(_event: InputEvent) -> bool:
	return false


func open() -> void:
	_title = Style.label(heading, 21, Style.Face.SERIF_BOLD, Style.CREAM)
	_note = Style.label(note, 13, Style.Face.SANS, Style.CREAM_SOFT, HORIZONTAL_ALIGNMENT_RIGHT)
	_head.add_child(_title)
	_head.add_child(_note)
	build()
	arrange()
	arrange.call_deferred()  # wrapped labels know their height only after one layout pass
	_dim.modulate.a = 0.0
	Juice.tween(self).tween_property(_dim, "modulate:a", 1.0, 0.18)
	var from := Vector2(0, 60)
	if kind == Kind.DRAWER:
		from = Vector2(_card.size.x, 0) if main.wide else Vector2(0, _card.size.y)
	Juice.arrive(_card, from, 0.0, 0.3)
	Sfx.play("paper_flip", -4.0)


func close(at_once := false) -> void:
	closed.emit()
	if at_once:
		queue_free()
		return
	mouse_behavior_recursive = MOUSE_BEHAVIOR_DISABLED  # a second tap must not act on what is already leaving
	focus_behavior_recursive = FOCUS_BEHAVIOR_DISABLED
	Juice.tween(self).tween_property(_dim, "modulate:a", 0.0, 0.16)
	var to := Vector2(0, 40)
	if kind == Kind.DRAWER:
		to = Vector2(_card.size.x, 0) if main.wide else Vector2(0, _card.size.y)
	Juice.leave(_card, to, 0.18).finished.connect(queue_free)


func arrange() -> void:
	size = main.units
	_dim.size = size
	var full := Rect2(Vector2.ZERO, size)
	var safe := main.area
	var width: float
	var pad := PAD
	if kind == Kind.DIALOG:
		width = minf(main.units.x - 40.0, 400.0)
	elif main.wide:
		width = 408.0
	else:
		width = minf(main.units.x, 520.0)
	var inner := width - pad * 2.0
	var head := 0.0 if _title.text == "" else maxf(_title.get_combined_minimum_size().y, 28.0) + 10.0
	_head.position = Vector2(pad, pad)
	_head.size = Vector2(inner, maxf(head - 10.0, 0.0))
	_title.size = _head.size
	_note.size = _head.size
	body.custom_minimum_size.x = inner
	footer.size.x = inner
	var foot := footer.get_combined_minimum_size().y
	var content := body.get_combined_minimum_size().y
	var below := size.y - safe.end.y if kind == Kind.DRAWER else 0.0
	var fixed := pad + head + (foot + 14.0 if foot > 0.0 else 0.0) + pad + maxf(below - 8.0, 0.0)
	var limit := size.y - safe.position.y - (24.0 if not main.wide else 0.0)
	var tall := main.wide and kind == Kind.DRAWER
	var height := size.y if tall else minf(fixed + content, limit)
	var top_inset := safe.position.y if tall else 0.0
	_card.size = Vector2(width, height)
	match kind:
		Kind.DIALOG:
			_card.position = ((full.size - _card.size) / 2.0).round()
		Kind.DRAWER:
			_card.position = Vector2(size.x - width, 0) if main.wide else Vector2((size.x - width) / 2.0, size.y - height)
	_head.position.y += top_inset
	_scroll.position = Vector2(pad, pad + head + top_inset)
	_scroll.size = Vector2(inner + 12.0, minf(content, height - fixed - top_inset))
	footer.position = Vector2(pad, _scroll.position.y + _scroll.size.y + 14.0)
	footer.size.y = foot
	var style := Style.box(Color("26110b"), Style.HAIRLINE, 1.0, 20.0)
	if kind == Kind.DRAWER:
		if main.wide:
			style.corner_radius_top_right = 0
			style.corner_radius_bottom_right = 0
			style.corner_radius_top_left = 0
			style.corner_radius_bottom_left = 0
		else:
			style.corner_radius_bottom_left = 0
			style.corner_radius_bottom_right = 0
	style.shadow_color = Color(0, 0, 0, 0.45)
	style.shadow_size = 18
	_card.add_theme_stylebox_override("panel", style)


func _on_dim_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and dismissable:
		Sfx.play("deselect")
		main.close_sheet()
