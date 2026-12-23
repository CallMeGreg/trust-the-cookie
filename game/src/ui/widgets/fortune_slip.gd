class_name FortuneSlip
extends Paper
## A fortune you own, or one you could. Small ones show an emblem, what it is doing to this meal, and its name; large ones
## add the exact effect. Tapping one opens it in full, so nothing hides behind a long press.

signal tapped
signal dragging(at: Vector2)
signal dropped(at: Vector2)

enum Mode { SMALL, LARGE }

var fortune := -1
var mode := Mode.SMALL
var amount := ""
var factor := ""
var asleep := false
var price := -1
var show_rarity := false
var draggable := false
var empty_text := "empty"
var _name: Label
var _effect: Label
var _press := Vector2.INF
var _dragged := false
var _slide: Tween


func _init(mode_ := Mode.SMALL) -> void:
	super()
	mode = mode_
	mouse_filter = MOUSE_FILTER_STOP
	Juice.enable(self)
	offset_transform_visual_only = true
	if mode == Mode.SMALL:
		_name = Style.label("", 11.5, Style.Face.BOLD, Style.INK)
		_name.autowrap_mode = TextServer.AUTOWRAP_WORD
		_name.max_lines_visible = 2
		_name.add_theme_constant_override("line_spacing", -2)
	else:
		_name = Style.paragraph("", 18, Style.Face.SERIF_BOLD, Style.INK)
	_effect = Style.paragraph("", 14, Style.Face.SANS, Style.INK_SOFT)
	_effect.visible = mode == Mode.LARGE
	_effect.add_theme_constant_override("line_spacing", 1)
	add_child(_name)
	add_child(_effect)
	resized.connect(_place)
	Pad.accept(self, func() -> void:
		if fortune >= 0:
			tapped.emit())


func show_fortune(f: int) -> void:
	fortune = f
	var here := f >= 0
	_name.visible = here
	_effect.visible = here and mode == Mode.LARGE
	if here:
		var def := Content.fortunes[f]
		band = Paper.band_for(def.rarity)
		_name.text = def.name
		_effect.text = def.effect
		_name.add_theme_color_override("font_color", [Style.INK, Style.BURGUNDY, Color("7d5410")][def.rarity] if mode == Mode.LARGE else Style.INK)
		accessibility_name = "%s. %s" % [def.name, def.effect]
	else:
		accessibility_name = "Empty fortune slot"
	_place()
	queue_redraw()


func show_effect(amount_: String, factor_: String) -> void:
	if amount == amount_ and factor == factor_:
		return
	var grew := amount_ != "" and amount_ != amount
	amount = amount_
	factor = factor_
	_place()
	queue_redraw()
	if grew and is_inside_tree():
		Juice.pop(self, 0.05, 0.2)


func set_asleep(on: bool) -> void:
	asleep = on
	tint = Color(0.62, 0.58, 0.56) if on else Color.WHITE
	_name.modulate.a = 0.55 if on else 1.0


## The height a large slip needs at a given width.
func natural_height(width: float) -> float:
	_effect.size = Vector2(_text_width(width), 0)
	var lines := Style.text_height(_effect, _text_width(width), Style.px(14))
	return maxf(14.0 + _fit_name(width) + 4.0 + lines + 14.0, 74.0)


## Large slips below each other, from `y` down to `end` at most: long ones get smaller before they cover what comes after them.
## Returns where the next thing could go.
static func stack(slips: Array[FortuneSlip], x: float, y: float, width: float, end: float, gap: float) -> float:
	var tall := 0.0
	for f in slips:
		tall += f.natural_height(width) + 6.0
	var k := minf((end - y - gap * (slips.size() - 1)) / maxf(tall, 1.0), 1.0)
	for f in slips:
		f.position = Vector2(x, y)
		f.size = Vector2(width, (f.natural_height(width) + 6.0) * k)
		y += f.size.y + gap
	return y


func _stamp_size() -> float:
	return clampf(size.y * 0.4, 20.0, 30.0) if mode == Mode.SMALL else 46.0


func _text_width(width: float) -> float:
	return width - 46.0 - 14.0 - 12.0 - 14.0


## Leaves room for the figure in the corner even while there is none, so a name never jumps when one appears.
func _fit_name(width: float, largest := 18.0) -> float:
	var corner := maxf(Draw.width(amount, Style.px(16), Style.Face.BLACK), 34.0) + 6.0
	if show_rarity:
		corner = Draw.width(Content.RARITY_NAMES[0] + "00", Style.px(12), Style.Face.BOLD) + 14.0
	return Style.fit_name(_name, Style.Face.SERIF_BOLD, Vector2(72, 11), width - 72.0 - 14.0 - corner, largest)


func _place() -> void:
	if mode == Mode.SMALL:
		var top := size.y * 0.52
		_name.position = Vector2(5, top)
		var room := Vector2(size.x - 7, size.y - top - 2)
		if fortune >= 0:
			_name.add_theme_font_size_override("font_size", Style.fit_size(_name.text, Style.Face.BOLD, room, Style.px(11.5), 7, -2.0))
		_name.size = room
		_name.visible = fortune >= 0 and App.settings.values.text_size < 2
		return
	for largest: float in [18.0, 15.0, 12.0]:  # what it does matters more than what it is called
		var top := 11 + _fit_name(size.x, largest) + 2
		var room := Rect2(72, top, _text_width(size.x), size.y - top - 6)
		if largest == 12.0 or Style.text_height(_effect, room.size.x, Style.px(11)) <= room.size.y:
			Style.fit_paragraph(_effect, room, minf(largest - 1.0, 14.0), 9)
			break


func _draw() -> void:
	if fortune < 0:
		draw_style_box(Style.box(Color(0.05, 0.015, 0.01, 0.24), Color.TRANSPARENT, 0.0, 7.0), Rect2(Vector2.ZERO, size))
		Draw.dashed_box(self, Rect2(Vector2.ONE, size - Vector2.ONE * 2.0), Color(Style.GOLD, 0.3), 4.0, 1.2, 7.0)
		Draw.text(self, size / 2.0, empty_text, Style.px(11.5), Style.Face.SANS, Style.CREAM_FAINT)
		return
	super()
	var def := Content.fortunes[fortune]
	var ink: Color = [Color("6d4a2b"), Style.BURGUNDY, Color("96650f")][def.rarity]
	var s := _stamp_size()
	if mode == Mode.SMALL:
		var big: bool = App.settings.values.text_size == 2
		if big:
			s = minf(size.x * 0.55, size.y * 0.5)
		var at := Vector2(size.x * 0.5, 9.0 + s / 2.0) if big else Vector2(5.0 + s / 2.0, 9.0 + s / 2.0)
		Draw.icon(self, at, s, Style.stamp(def.key.to_lower()), Color(ink, 0.4 if asleep else 0.95))
		var room := Vector2(size.x - s - 7.0, 0)
		var center := Vector2(size.x * 0.5, size.y * 0.8) if big else Vector2(7.0 + s + room.x / 2.0 - 1.0, 9.0 + s * 0.34)
		if asleep:
			Draw.icon(self, center + Vector2(0, 2), 17.0, Style.icon("sleep"), Style.INK_SOFT)
		elif amount != "":
			var fs := Style.px(13.5)
			while fs > 8 and Draw.width(amount, fs, Style.Face.BLACK) > (room.x - 3.0 if not big else size.x - 8.0):
				fs -= 1
			Draw.text(self, center, amount, fs, Style.Face.BLACK, Style.BURGUNDY)
			if not big:
				Draw.text(self, center + Vector2(0, s * 0.46), factor, 9, Style.Face.BOLD, Style.INK_SOFT)
		else:
			Draw.text(self, center + Vector2(0, 2), "–", Style.px(13), Style.Face.BOLD, Color(Style.INK_SOFT, 0.55))
		return
	Draw.icon(self, Vector2(14 + s / 2.0, minf(size.y / 2.0, 44.0)), s, Style.stamp(def.key.to_lower()), Color(ink, 0.4 if asleep else 0.95))
	if show_rarity:
		var text := Content.RARITY_NAMES[def.rarity]
		var fs := Style.px(12)
		var w := Draw.width(text, fs, Style.Face.BOLD) + 16.0
		var pill := Rect2(size.x - w - 12.0, 13.0, w, fs * 1.6)
		draw_style_box(Style.box(Color.TRANSPARENT, ink, 1.2, pill.size.y / 2.0), pill)
		Draw.text(self, pill.get_center(), text, fs, Style.Face.BOLD, ink)
	elif asleep:
		Draw.icon(self, Vector2(size.x - 24.0, 24.0), 20.0, Style.icon("sleep"), Style.INK_SOFT)
	elif amount != "":
		var fs := Style.px(16)
		Draw.text(self, Vector2(size.x - 14.0, 23.0), amount, fs, Style.Face.BLACK, Style.BURGUNDY, HORIZONTAL_ALIGNMENT_RIGHT)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press = event.global_position
			_dragged = false
		elif _press != Vector2.INF:
			_press = Vector2.INF
			if _dragged:
				dropped.emit(event.global_position)
			else:
				tapped.emit()
		accept_event()
	elif event is InputEventMouseMotion and _press != Vector2.INF and draggable and fortune >= 0:
		var shift: Vector2 = event.global_position - _press
		if not _dragged and absf(shift.x) > 10.0 and absf(shift.x) > absf(shift.y):
			_dragged = true
			z_index = 5
			lift = 1.0
		if _dragged:
			offset_transform_position = shift
			offset_transform_rotation = clampf(event.relative.x * 0.012, -0.1, 0.1)
			dragging.emit(event.global_position)
		accept_event()


## Flat in its own place, at once.
func lie_down() -> void:
	z_index = 0
	lift = 0.0
	offset_transform_position = Vector2.ZERO
	offset_transform_rotation = 0.0


func return_home() -> void:
	z_index = 0
	lift = 0.0
	slide_to(Vector2.ZERO)


## Moves over by `shift` from its own place.
func slide_to(shift: Vector2) -> void:
	if _slide:
		_slide.kill()
	if Juice.calm():
		offset_transform_position = shift
		offset_transform_rotation = 0.0
		return
	_slide = Juice.tween(self).set_parallel()
	_slide.tween_property(self, "offset_transform_position", shift, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_slide.tween_property(self, "offset_transform_rotation", 0.0, 0.14)
