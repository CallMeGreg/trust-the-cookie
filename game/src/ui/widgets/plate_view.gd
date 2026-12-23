class_name PlateView
extends Control
## The oval plate with up to three cookies and whatever crumbs are left on it.

var cards: Array[CookieCard] = []
var crumbs := Crumbs.new()
var _plate := Style.image(Style.texture("sprites/plate.png"))
var _shadow := Style.image(Style.texture("sprites/plate_shadow.png"), Color(0, 0, 0, 0.6))
var _count := 3


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	Juice.enable(self)
	add_child(_shadow)
	add_child(_plate)
	for i in 3:
		var card := CookieCard.new()
		cards.append(card)
		add_child(card)
	crumbs.z_index = 1
	add_child(crumbs)
	resized.connect(_place)


func set_count(n: int) -> void:
	_count = n
	_place()


func _place() -> void:
	var gap := size.x * 0.032
	var w := minf((size.x - gap * 2.0) / 3.0, size.y * 0.66)
	var total := w * _count + gap * (_count - 1)
	var x := (size.x - total) / 2.0
	for i in 3:
		cards[i].position = Vector2(x + i * (w + gap), 0)
		cards[i].size = Vector2(w, size.y * 0.885)
	var tex := _plate.texture.get_size()
	var pw := maxf(total * 1.1, size.x)
	var ph := clampf(pw * tex.y / tex.x, size.y * 0.55, size.y * 0.74)
	_plate.stretch_mode = TextureRect.STRETCH_SCALE
	_shadow.stretch_mode = TextureRect.STRETCH_SCALE
	_plate.size = Vector2(pw, ph)
	_plate.position = Vector2((size.x - pw) / 2.0, size.y - ph)
	_shadow.size = _plate.size * 1.02
	_shadow.position = _plate.position + Vector2(6, 9)
	crumbs.size = size


func slide_in(delay := 0.0) -> void:
	Juice.reset(self)
	if Juice.calm():
		modulate.a = 0.0
		Juice.tween(self).tween_property(self, "modulate:a", 1.0, 0.15).set_delay(delay)
		return
	offset_transform_position = Vector2(size.x * 1.35, 0)
	var t := Juice.tween(self)
	t.tween_interval(maxf(delay, 0.001))
	t.tween_property(self, "offset_transform_position", Vector2.ZERO, 0.3).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	for i in 3:
		if cards[i].cookie != Cookie.NONE:
			cards[i].settle(delay + 0.1 + i * 0.03)


func slide_out(direction := -1.0) -> Tween:
	var t := Juice.tween(self)
	if Juice.calm():
		t.tween_property(self, "modulate:a", 0.0, 0.12)
		return t
	var beyond := global_position.x + size.x if direction < 0.0 else get_viewport_rect().size.x - global_position.x
	t.tween_property(self, "offset_transform_position", Vector2((maxf(size.x * 1.3, beyond) + size.x * 0.1) * direction, 0), 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	return t
