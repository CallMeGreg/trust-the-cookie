class_name CookieCard
extends Control
## One cookie on the plate: a painted cookie with its slip in front. A tap picks it or lets go of it; it can also be dragged to
## the box or up to the meal.

signal tapped
signal dragging(at: Vector2)
signal dropped(at: Vector2)

const VARIANTS: PackedStringArray = ["cookie_a", "cookie_b", "cookie_c", "cookie_d"]
const DRAG_START := 12.0

var cookie := Cookie.NONE
var hit := false
var selected := false
var locked := false
var _dimmed := false

var _look := ""
var _whole := Style.image(null)
var _shadow := Style.image(null, Color(0, 0, 0, 0.5))
var _slip := Paper.new()
var _number := Style.label("", 46, Style.Face.BLACK, Style.BURGUNDY, HORIZONTAL_ALIGNMENT_CENTER)
var _tag := Control.new()
var _event: Label
var _lucky := Pill.new("", Style.JADE_LIGHT, Color("062a20"), 11.5)
var _luck := Pill.new("", Color("1b0b07"), Style.GOLD_LIGHT, 13.0)
var _tag_strength := 1.0
var _press := Vector2.INF
var _dragged := false


func _init() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	focus_mode = FOCUS_NONE
	Juice.enable(self)
	for layer: Control in [_shadow, _whole, _slip, _lucky, _luck]:
		add_child(layer)
	Juice.enable(_whole)
	_event = Style.paragraph("", 12.5, Style.Face.ITALIC, Style.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
	_event.clip_text = false
	_event.max_lines_visible = 2
	_event.add_theme_constant_override("line_spacing", -1)
	_tag.mouse_filter = MOUSE_FILTER_IGNORE
	_tag.draw.connect(_draw_tag)
	for part: Control in [_number, _tag, _event]:
		_slip.add_child(part)
	resized.connect(_place)


func show_cookie(c: int, hit_: bool, heat: int, tag_lit: bool, blank: bool) -> void:
	cookie = c
	hit = hit_
	visible = c != Cookie.NONE
	if not visible:
		return
	_look = VARIANTS[Cookie.uid(c) % VARIANTS.size()]
	_whole.texture = Style.texture("sprites/%s.png" % _look)
	_shadow.texture = Style.texture("sprites/%s_shadow.png" % _look)
	_whole.visible = true
	_shadow.visible = true
	_slip.visible = true
	_number.text = str(Cookie.num(c))
	_number.add_theme_color_override("font_color", Color(Style.BURGUNDY, 0.4) if blank else Style.BURGUNDY)
	_event.text = Cookie.event_text(c)
	_tag_strength = 1.0 if tag_lit else 0.42
	_lucky.visible = hit or blank
	_lucky.fill = Style.JADE_LIGHT if hit else Color("8f7c68")
	_lucky.set_text("LUCKY +%d" % heat if hit else "CAN'T HIT")
	_luck.visible = false
	accessibility_name = "%s, %s%s" % [Cookie.describe(c), Cookie.event_text(c), ", lucky, Heat %d" % heat if hit else ""]
	_rest()
	_tag.queue_redraw()
	_place()


## On the last cookie every option shows its final Luck, because now it is exact.
func show_luck(value: int, clears: bool) -> void:
	_luck.visible = true
	_luck.fill = Style.GOLD if clears else Color("1b0b07")
	_luck.ink = Color("2a1409") if clears else Style.CREAM_SOFT
	_luck.line = Color.TRANSPARENT if clears else Color(Style.GOLD, 0.35)
	_luck.set_text(Style.number(value))
	_place()


## Lying on the plate, untouched. No tween, so it cannot fight the one that brings the card in.
func _rest() -> void:
	_mark(false, false)
	_slip.lift = 0.0
	modulate = Color.WHITE
	Juice.reset(self)


func _mark(on: bool, others_dim: bool) -> void:
	selected = on
	_dimmed = others_dim
	z_index = 2 if on else 0
	_slip.ring_width = 3.4 if on else 3.0
	_slip.ring = Style.GOLD if on else (Style.JADE_LIGHT if hit else Color.TRANSPARENT)


func select(on: bool, others_dim: bool) -> void:
	if on == selected and others_dim == _dimmed:
		return
	_mark(on, others_dim)
	var t := Juice.tween(self).set_parallel()
	var shade := Color(0.6, 0.51, 0.45) if others_dim else Color.WHITE
	t.tween_property(self, "modulate:r", shade.r, 0.12)
	t.tween_property(self, "modulate:g", shade.g, 0.12)
	t.tween_property(self, "modulate:b", shade.b, 0.12)
	t.tween_property(_slip, "lift", 1.0 if on else 0.0, 0.14)
	if Juice.calm():
		offset_transform_position = Vector2.ZERO
		return
	t.tween_property(self, "offset_transform_position", Vector2(0, -9) if on else Vector2.ZERO, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "offset_transform_scale", Vector2.ONE * (1.055 if on else 1.0), 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## A small wobble as the plate stops.
func settle(delay: float) -> void:
	if Juice.calm():
		return
	_whole.offset_transform_pivot_ratio = Vector2(0.5, 1.0)
	var side := 1.0 if Cookie.uid(cookie) % 2 == 0 else -1.0
	var wobble := func(k: float) -> void: _whole.offset_transform_rotation = side * 0.16 * sin(k * 13.0) * pow(1.0 - k, 2.2)
	Juice.tween(self).tween_method(wobble, 0.0, 1.0, 0.55).set_delay(delay)


## Under a finger, perhaps on its way somewhere.
func is_held() -> bool:
	return _press != Vector2.INF


## With everything that sticks out, where it is right now.
func whole_rect() -> Rect2:
	var r := get_global_rect()
	if _luck.visible:
		r = r.merge(_luck.get_global_rect())
	r.position += offset_transform_position
	return r.grow(size.x * (offset_transform_scale.x - 1.0) * 0.5)


func slip_rect() -> Rect2:
	return _slip.get_global_rect()


func cookie_center() -> Vector2:
	return _whole.position + _whole.size * Vector2(0.5, 0.55)


## The slip is taken over by the meal row, so it disappears here at once; the cookie squeezes, then breaks.
func break_open(crumbs: Crumbs, on_snap: Callable) -> void:
	locked = true
	mouse_filter = MOUSE_FILTER_IGNORE
	for part: Control in [_lucky, _luck, _slip, _whole, _shadow]:
		part.visible = false
	modulate = Color.WHITE
	var split := CookieSplit.new()
	add_child(split)
	split.play(_look, Rect2(_whole.position, _whole.size), func() -> void:
		crumbs.burst(crumbs.get_global_transform().affine_inverse() * (global_position + cookie_center()), 8, 1.0, size.y * 0.42)
		on_snap.call())


func cookie_rect() -> Rect2:
	return Rect2(_whole.get_global_rect().position + offset_transform_position, _whole.size)


func _place() -> void:
	if size.x < 1.0:
		return
	var top := size.y * 0.3
	var slip := Rect2(0, top, size.x, size.y - top)
	put(_slip, slip)
	if _whole.texture:
		var s := _whole.texture.get_size()
		var w := minf(size.x * 0.88, top * 1.9 * s.x / s.y)
		var h := w * s.y / s.x
		var r := Rect2((size.x - w) / 2.0, top - h * 0.62, w, h)
		put(_whole, r)
		put(_shadow, Rect2(r.position + Vector2(5, 7), r.size))
	var big := slip.size.y * 0.4
	_number.add_theme_font_size_override("font_size", roundi(minf(big * 1.02, size.x * 0.5)))
	put(_number, Rect2(0, slip.size.y * 0.065, size.x, big))
	put(_tag, Rect2(0, slip.size.y * 0.47, size.x, slip.size.y * 0.18))
	var room := slip.size.y * 0.98 - slip.size.y * 0.67 - (6.0 if _luck.visible else 0.0)
	_event.add_theme_font_size_override("font_size", Style.fit_size(_event.text, Style.Face.ITALIC, Vector2(size.x - 10, room), Style.px(12.5), Style.px(10.5), -1.0))
	var line := _event.get_line_height()
	_event.visible = room >= line * 1.2 and App.settings.values.text_size < 2
	_event.max_lines_visible = 2 if room >= line * 1.9 else 1
	put(_event, Rect2(5, slip.size.y * 0.67, size.x - 10, room))
	_lucky.font_size = minf(11.5, 14.0 / App.settings.text_scale())
	_luck.font_size = minf(13.0, 17.0 / App.settings.text_scale())
	_lucky.center_at(Vector2(size.x / 2.0, top - 1.0))
	_luck.center_at(Vector2(size.x / 2.0, size.y + 4.0))


static func put(c: Control, r: Rect2) -> void:
	c.position = r.position
	c.size = r.size


func _draw_tag() -> void:
	if cookie == Cookie.NONE:
		return
	var name_ := Content.TAG_NAMES[Cookie.tag(cookie)]
	var s := Style.px(13)
	while s > 9 and Draw.width(name_, s, Style.Face.BOLD) + s * 1.5 > size.x - 8.0:
		s -= 1
	var w := Draw.width(name_, s, Style.Face.BOLD) + s * 1.35
	var x := (size.x - w) / 2.0
	var ink := Color(Style.INK, _tag_strength)
	Draw.icon(_tag, Vector2(x + s * 0.5, _tag.size.y / 2.0), s * 1.12, Style.tag_icon(Cookie.tag(cookie)), ink)
	Draw.text(_tag, Vector2(x + s * 1.35, _tag.size.y / 2.0), name_, s, Style.Face.BOLD, ink, HORIZONTAL_ALIGNMENT_LEFT)


func _gui_input(event: InputEvent) -> void:
	if locked:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press = event.global_position
			_dragged = false
		elif _press != Vector2.INF:
			var at: Vector2 = event.global_position
			_press = Vector2.INF
			if _dragged:
				dropped.emit(at)
			else:
				tapped.emit()
		accept_event()
	elif event is InputEventMouseMotion and _press != Vector2.INF:
		var shift: Vector2 = event.global_position - _press
		if not _dragged and shift.length() > DRAG_START:
			_dragged = true
			z_index = 3
			_slip.lift = 1.0
		if _dragged:
			offset_transform_position = shift
			offset_transform_rotation = clampf(event.relative.x * 0.012, -0.12, 0.12)
			dragging.emit(event.global_position)
		accept_event()


## Springs home after a drag that landed nowhere.
func return_home() -> void:
	z_index = 2 if selected else 0
	_slip.lift = 1.0 if selected else 0.0
	if Juice.calm():
		offset_transform_position = Vector2.ZERO
		offset_transform_rotation = 0.0
		return
	var t := Juice.tween(self).set_parallel()
	t.tween_property(self, "offset_transform_position", Vector2(0, -9) if selected else Vector2.ZERO, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "offset_transform_rotation", 0.0, 0.2)
