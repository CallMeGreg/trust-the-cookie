class_name OpenSlipCard
extends Paper
## The one fortune in the shop you can read before paying.

signal tapped

var fortune := -1
var sold := false
var _label := Style.label("Open slip", 12, Style.Face.SANS, Style.INK_SOFT)
var _name := Style.paragraph("", 18, Style.Face.SERIF_BOLD, Style.INK)
var _text := Style.paragraph("", 13.5, Style.Face.SANS, Style.INK_SOFT)
var _price := Pill.price(0)
var _stamp_y := 0.0


func _init() -> void:
	super()
	mouse_filter = MOUSE_FILTER_PASS
	Juice.enable(self)
	for c: Control in [_label, _name, _text, _price]:
		add_child(c)
	_text.add_theme_constant_override("line_spacing", -1)
	resized.connect(_place)
	Pad.accept(self, func() -> void:
		if not sold and fortune >= 0:
			tapped.emit())


func show_slip(f: int, price: int, sold_: bool, affordable: bool) -> void:
	fortune = f
	sold = sold_
	for c: Control in [_label, _name, _text, _price]:
		c.visible = not sold and f >= 0
	if sold or f < 0:
		accessibility_name = "Open slip, sold"
		queue_redraw()
		return
	var def := Content.fortunes[f]
	band = Paper.band_for(def.rarity)
	_label.text = "Open slip · %s" % Content.RARITY_NAMES[def.rarity]
	_name.text = def.name
	_name.add_theme_color_override("font_color", [Style.INK, Style.BURGUNDY, Color("7d5410")][def.rarity])
	_text.text = def.effect
	_price.set_text(Style.money(price))
	_price.fill = Style.GOLD if affordable else Color("c0ab82")
	accessibility_name = "Open slip, %s. %s %s" % [def.name, def.effect, Style.money(price)]
	_place()


func pick(on: bool) -> void:
	ring = Style.GOLD if on else Color.TRANSPARENT
	lift = 0.6 if on else 0.0
	if on:
		Juice.pop(self, 0.025, 0.24)


func _place() -> void:
	if fortune < 0:
		return
	_price.size = _price.natural()
	_price.position = Vector2(size.x - _price.size.x - 9, size.y - _price.size.y - 9)
	var s := 30.0
	_label.position = Vector2(12, 8)
	_label.size = Vector2(size.x - 24, Style.px(12) * 1.3)
	var under := 8 + _label.size.y
	var tall := maxf(Style.fit_name(_name, Style.Face.SERIF_BOLD, Vector2(12 + s + 6, under), size.x - 24 - s - 6, 18), s)
	_stamp_y = under + tall / 2.0
	var top := under + tall + 1
	Style.fit_paragraph(_text, Rect2(12, top, size.x - 22, size.y - top - _price.size.y - 12), 13.5, 9)


func _draw() -> void:
	if sold or fortune < 0:
		Draw.dashed_box(self, Rect2(Vector2.ONE, size - Vector2.ONE * 2.0), Color(Style.GOLD, 0.3), 4.0, 1.2, 8.0)
		Draw.text(self, size / 2.0, "already yours" if sold else "no slip today", Style.px(13), Style.Face.SANS, Style.CREAM_FAINT)
		return
	super()
	var def := Content.fortunes[fortune]
	Draw.icon(self, Vector2(12 + 15, _stamp_y), 30.0, Style.stamp(def.key.to_lower()), [Color("6d4a2b"), Style.BURGUNDY, Color("96650f")][def.rarity])


var _press := Vector2.INF


## Acts on release, so scrolling past a card never picks it up.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press = event.global_position
		elif _press.distance_to(event.global_position) < 12.0 and not sold and fortune >= 0:
			tapped.emit()
