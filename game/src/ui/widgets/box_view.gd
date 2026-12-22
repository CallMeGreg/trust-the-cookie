class_name BoxView
extends Control
## The To-Go Box. It counts as a fourth choice: tap it to crack what is inside, or drop a cookie on it to keep that one.

signal tapped

var cookie := Cookie.NONE
var hit := false
var selected := false
var inviting := false
var dim := false
var _back := Style.image(Style.texture("sprites/box_back.png"))
var _front := Style.image(Style.texture("sprites/box_front.png"))
var _shadow := Style.image(Style.texture("sprites/box_back_shadow.png"), Color(0, 0, 0, 0.55))  # holds the whole box
var _inside := Style.image(null)
var _glow := Style.image(Style.texture("ui/glow_soft.png"), Color(Style.GOLD, 0.0))
var _slip := Paper.new()
var _figure := Control.new()
var _luck := Pill.new("", Color("1b0b07"), Style.GOLD_LIGHT, 12.0)
var _lucky := Pill.new("", Style.JADE_LIGHT, Color("062a20"), 9.5)
var _caption := Style.fitted("To-Go Box", 11, 8, Style.Face.BOLD, Style.CREAM_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
var _tag_lit := true
var _awaited := false  # a cookie is still on its way in


func _init() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	Juice.enable(self)
	Juice.enable(_inside)
	for layer: Control in [_glow, _shadow, _back, _inside, _front, _slip, _lucky, _luck, _caption]:
		add_child(layer)
	_slip.add_child(_figure)
	_figure.mouse_filter = MOUSE_FILTER_IGNORE
	_figure.draw.connect(_draw_slip)
	_luck.visible = false
	_lucky.visible = false
	resized.connect(_place)


func show_cookie(c: int, hit_: bool, tag_lit: bool, heat := 0) -> void:
	cookie = c
	hit = hit_
	_tag_lit = tag_lit
	_inside.visible = c != Cookie.NONE and not _awaited
	_slip.visible = c != Cookie.NONE
	_slip.ring = Style.JADE_LIGHT if hit else Color.TRANSPARENT
	_luck.visible = false
	_lucky.visible = hit
	_lucky.set_text("LUCKY +%d" % heat)
	if c != Cookie.NONE:
		_inside.texture = Style.texture("sprites/%s.png" % CookieCard.VARIANTS[Cookie.uid(c) % CookieCard.VARIANTS.size()])
	accessibility_name = "To-Go Box, " + (Cookie.describe(c) + (", lucky" if hit else "") if c != Cookie.NONE else "empty")
	_figure.queue_redraw()
	_place()


func show_luck(value: int, clears: bool) -> void:
	if cookie == Cookie.NONE:
		return
	_luck.visible = true
	_luck.fill = Style.GOLD if clears else Color("1b0b07")
	_luck.ink = Color("2a1409") if clears else Style.CREAM_SOFT
	_luck.line = Color.TRANSPARENT if clears else Color(Style.GOLD, 0.35)
	_luck.set_text(Style.number(value))
	_place()


func select(on: bool, others_dim: bool) -> void:
	selected = on
	dim = others_dim
	_slip.ring = Style.GOLD if on else (Style.JADE_LIGHT if hit else Color.TRANSPARENT)
	var t := Juice.tween(self).set_parallel()
	t.tween_property(self, "modulate", Color(0.62, 0.55, 0.5) if others_dim else Color.WHITE, 0.12)
	t.tween_property(_glow, "modulate:a", 0.75 if on or inviting else 0.0, 0.16)
	if not Juice.calm():
		t.tween_property(self, "offset_transform_scale", Vector2.ONE * (1.07 if on else 1.0), 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Glows while a cookie could be dropped in.
func invite(on: bool) -> void:
	inviting = on
	Juice.tween(self).tween_property(_glow, "modulate:a", 0.8 if on or selected else 0.0, 0.16)


func mouth() -> Rect2:
	return Rect2(global_position + _inside.position, _inside.size)


func slip_rect() -> Rect2:
	return _slip.get_global_rect()


## A cookie flies in from the plate, hangs over the open box and drops. `from` is where it was, in global space.
func receive(from: Rect2) -> void:
	if Juice.calm():
		_landed()
		return
	_awaited = true
	_inside.visible = false
	for part: Control in [_slip, _lucky, _luck]:
		part.modulate.a = 0.0
	var flying := Style.image(_inside.texture)
	Juice.enable(flying)
	flying.z_index = 5
	flying.size = _inside.size
	flying.position = _inside.position
	add_child(flying)
	var above := Vector2(0, -_inside.size.y * 0.8)
	var start := from.get_center() - _inside.get_global_rect().get_center()
	var grown := from.size.x / _inside.size.x
	var fly := func(k: float) -> void:
		var e := 1.0 - pow(1.0 - k, 2.0)
		flying.offset_transform_position = start.lerp(above, e) + Vector2(0, -34.0 * sin(k * PI))
		flying.offset_transform_scale = Vector2.ONE * lerpf(grown, 1.0, e)
		flying.offset_transform_rotation = 0.5 * sin(k * PI)
	fly.call(0.0)
	var t := Juice.tween(self)
	t.tween_method(fly, 0.0, 1.0, 0.19)
	t.tween_callback(func() -> void:
		flying.queue_free()
		_awaited = false
		_inside.visible = cookie != Cookie.NONE
		_inside.offset_transform_position = above)
	t.tween_property(_inside, "offset_transform_position", Vector2.ZERO, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void:
		_landed()
		for part: Control in [_slip, _lucky, _luck]:
			part.modulate.a = 1.0
		Juice.pop(self, 0.07, 0.26))


func _landed() -> void:
	Sfx.play("box_drop")
	Sfx.play("box_close", -5.0, 1.0, 0.12)
	Haptics.tap(Haptics.Tap.SOFT)


func break_open(crumbs: Crumbs, on_snap: Callable) -> void:
	var look := CookieCard.VARIANTS[Cookie.uid(cookie) % CookieCard.VARIANTS.size()]
	var rect := Rect2(_inside.position, _inside.size)
	show_cookie(Cookie.NONE, false, false)
	var split := CookieSplit.new()
	split.z_index = 4
	add_child(split)
	split.play(look, rect, func() -> void:
		crumbs.burst(crumbs.get_global_transform().affine_inverse() * (global_position + rect.get_center()), 6, 0.8, 40.0)
		on_snap.call())


func _place() -> void:
	var cap := 15.0
	var h := size.y - cap
	var tex := _front.texture.get_size()
	var w := minf(size.x, h * tex.x / tex.y)
	h = w * tex.y / tex.x
	var r := Rect2((size.x - w) / 2.0, size.y - cap - h, w, h)
	for layer: TextureRect in [_back, _front]:
		CookieCard.put(layer, r)
	CookieCard.put(_shadow, Rect2(r.position + Vector2(5, 6), r.size))
	CookieCard.put(_glow, r.grow(w * 0.42))
	# where a cookie rests, from assets/sprites/manifest.json
	var inside := w * 0.52
	var tall := inside * 0.93
	CookieCard.put(_inside, Rect2(r.position + Vector2(w * 0.5075 - inside / 2.0, h * 0.655 - tall), Vector2(inside, tall)))
	var slip := Vector2(w * 0.76, maxf(h * 0.37, 24.0))
	CookieCard.put(_slip, Rect2(Vector2(size.x / 2.0 - slip.x / 2.0, r.position.y + h * 0.56), slip))
	_figure.size = slip
	_lucky.font_size = minf(9.5, 12.0 / App.settings.text_scale())
	_lucky.center_at(Vector2(size.x / 2.0, _slip.position.y))
	_luck.font_size = minf(12.0, 15.0 / App.settings.text_scale())
	_luck.center_at(Vector2(size.x / 2.0, r.position.y + h * 0.985))
	CookieCard.put(_caption, Rect2(0, size.y - cap, size.x, cap))
	_caption.visible = not _luck.visible


func _draw_slip() -> void:
	if cookie == Cookie.NONE:
		return
	var s := _figure.size
	var fs := roundi(s.y * 0.74)
	var text := str(Cookie.num(cookie))
	var w := Draw.width(text, fs, Style.Face.BLACK)
	var icon := s.y * 0.46
	var x := (s.x - w - icon - 4.0) / 2.0
	Draw.text(_figure, Vector2(x, s.y * 0.53), text, fs, Style.Face.BLACK, Style.BURGUNDY, HORIZONTAL_ALIGNMENT_LEFT)
	Draw.icon(_figure, Vector2(x + w + 4.0 + icon / 2.0, s.y * 0.53), icon, Style.tag_icon(Cookie.tag(cookie)), Color(Style.BURGUNDY, 1.0 if _tag_lit else 0.4))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		tapped.emit()
		accept_event()
