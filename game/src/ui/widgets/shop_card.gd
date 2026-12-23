class_name ShopCard
extends Control
## Something for sale. A tap picks it up and another puts it back; the button pays for it.

signal tapped

enum Kind { SEALED, CHARM, ORDER }

var kind := Kind.SEALED
var id := 0
var price := 0
var sold := false
var affordable := true
var picked := false
var sold_text := "sold"
var name_only := false  # the order screen explains the chosen order below the grid
var _art := Style.image(null)
var _shadow := Style.image(null, Color(0, 0, 0, 0.5))
var _name := Style.fitted("", 16, 8, Style.Face.BLACK, Style.CREAM)
var _text := Style.paragraph("", 13, Style.Face.SANS, Style.CREAM_SOFT)
var _price := Pill.price(0)


func _init(kind_: Kind) -> void:
	kind = kind_
	mouse_filter = MOUSE_FILTER_PASS
	Juice.enable(self)
	for c: Control in [_shadow, _art, _name, _text, _price]:
		add_child(c)
	_text.add_theme_constant_override("line_spacing", -1)
	_text.visible = kind != Kind.SEALED
	resized.connect(_place)
	Pad.accept(self, func() -> void:
		if not sold:
			tapped.emit())


func show_item(id_: int, price_: int, sold_: bool, affordable_: bool, blocked := "") -> void:
	id = id_
	price = price_
	sold = sold_
	affordable = affordable_ and blocked == ""
	sold_text = blocked if blocked != "" else sold_text
	var tint := Color.WHITE
	match kind:
		Kind.SEALED:
			var look: String = ["cookie_a", "cookie_rare", "cookie_ancient"][id]
			_art.texture = Style.texture("sprites/%s.png" % look)
			_shadow.texture = Style.texture("sprites/%s_shadow.png" % look)
			_name.text = Content.RARITY_NAMES[id]
			_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			accessibility_name = "%s sealed cookie" % _name.text
		Kind.CHARM:
			_art.texture = Style.texture("sprites/charm_%s.png" % Content.charms[id].key)
			_shadow.texture = Style.texture("sprites/charm_%s_shadow.png" % Content.charms[id].key)
			_name.text = Content.charms[id].name
			_text.text = Content.charms[id].effect
			accessibility_name = "%s. %s" % [_name.text, _text.text]
		Kind.ORDER:
			_art.texture = Style.stamp("o_" + Content.orders[id].key)
			tint = Style.GOLD
			_name.text = Content.orders[id].name
			_text.text = Content.orders[id].effect
			accessibility_name = "%s. %s" % [_name.text, _text.text]
	accessibility_name += ", sold" if sold else ", %s" % ("free" if price == 0 else Style.money(price))
	_art.modulate = Color(tint, 0.25 if sold else 1.0)
	_shadow.visible = not sold and kind != Kind.ORDER
	_name.modulate.a = 0.4 if sold else 1.0
	_text.modulate.a = 0.4 if sold else 1.0
	_price.visible = not sold
	_price.set_text("free" if price == 0 else Style.money(price))
	_price.fill = Style.PAPER if price == 0 else (Style.GOLD if affordable else Color("6d5636"))
	_price.ink = Style.INK if price == 0 else (Color("2a1409") if affordable else Color("2a1a10"))
	_place()
	queue_redraw()


func pick(on: bool) -> void:
	picked = on
	queue_redraw()
	if on:
		Juice.pop(self, 0.035, 0.24)


func _place() -> void:
	_price.size = _price.natural()
	match kind:
		Kind.SEALED:
			var art := Rect2(6, 6, size.x - 12, size.y - 12 - Style.px(16) * 1.3 - _price.size.y - 8)
			_art.position = art.position
			_art.size = art.size
			_name.position = Vector2(4, art.end.y)
			_name.size = Vector2(size.x - 8, Style.px(16) * 1.35)
			_price.position = Vector2((size.x - _price.size.x) / 2.0, size.y - _price.size.y - 7)
		Kind.CHARM:
			_lay_row(minf(size.y - 16.0, 78.0 if size.y > 92.0 and size.x > 230.0 else 54.0))
		Kind.ORDER:
			_lay_row(minf(size.y - 16.0, 50.0 if size.y > 92.0 and size.x > 230.0 else 34.0))
	_shadow.position = _art.position + Vector2(4, 6)
	_shadow.size = _art.size


## Art on the left, name and effect beside it, price in the corner. Tall cards center the pair.
func _lay_row(side: float) -> void:
	_art.position = Vector2(9, (size.y - side) / 2.0)
	_art.size = Vector2(side, side)
	var x := side + 17.0
	var room := size.x - x - _price.size.x - 14
	_name.text = _name.text.replace("\n", " ")
	var lines := 1
	if _name.text.contains(" ") and Draw.width(_name.text, Style.px(13), Style.Face.BLACK) > room:
		_name.text = _name.text.replace(" ", "\n")  # two readable lines rather than one tiny one
		lines = 2
	var line := Style.px(16 if lines == 1 else 15) * (1.35 if lines == 1 else 2.45)
	if size.y < line + Style.px(13) * 2.2:
		line *= 0.86  # a low card and large text: every bit counts
	var top := maxf(3.0 if size.y < 56.0 else 5.0, (size.y - line - (0.0 if name_only else Style.px(13) * 2.6)) / 2.0)
	_text.visible = not name_only
	_price.position = Vector2(size.x - _price.size.x - 8, 8)
	_name.position = Vector2(x, top)
	_name.size = Vector2(room, line)
	Style.fit_paragraph(_text, Rect2(x, top + line, size.x - x - 8, size.y - top - line - 4), 13, 9)


func _draw() -> void:
	var line := Style.GOLD if picked else Color(Style.HAIRLINE, 0.14 if sold else Style.HAIRLINE.a)
	var s := Style.box(Color(Style.PANEL, 0.3 if sold else Style.PANEL.a), line, 2.4 if picked else 1.0, 11.0)
	if picked:
		s.shadow_color = Color(Style.GOLD, 0.3)
		s.shadow_size = 6
	draw_style_box(s, Rect2(Vector2.ZERO, size))
	if sold:
		Draw.text(self, Vector2(size.x / 2.0, size.y - 16.0) if kind == Kind.SEALED else Vector2(size.x - 24.0, 18.0), sold_text, Style.px(12.5), Style.Face.BOLD, Style.CREAM_FAINT)


var _press := Vector2.INF


## Acts on release, so scrolling past a card never picks it up.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press = event.global_position
		elif _press.distance_to(event.global_position) < 12.0 and not sold:
			tapped.emit()
