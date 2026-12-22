class_name BrokenCookie
extends Control
## A cookie just broken open, its slip rising out of the glow.

var _left: TextureRect
var _right: TextureRect
var _slip := Style.image(Style.texture("sprites/slip_curl.png"))


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	var halves := CookieSplit.halves("cookie_a")
	_left = halves[0]
	_right = halves[1]
	Juice.enable(_slip)
	for c: TextureRect in [_slip, _left, _right]:
		add_child(c)
	resized.connect(_place)


func _place() -> void:
	var tex := _left.texture.get_size()
	var h := size.y * 0.92
	var w := h * tex.x / tex.y
	for half: TextureRect in [_left, _right]:
		half.size = Vector2(w, h)
		half.position = Vector2((size.x - w) / 2.0, size.y - h)
	_left.offset_transform_position = Vector2(-w * 0.27, 0)
	_left.offset_transform_rotation = -0.5
	_right.offset_transform_position = Vector2(w * 0.27, h * 0.03)
	_right.offset_transform_rotation = 0.5
	_slip.size = Vector2(w * 0.8, w * 0.8 * 0.26)
	_slip.position = Vector2((size.x - _slip.size.x) / 2.0, size.y * 0.16)
	_slip.offset_transform_rotation = -0.24
