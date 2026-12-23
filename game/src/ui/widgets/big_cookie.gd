class_name BigCookie
extends Control
## A sealed cookie you break yourself: hold it, or drag across it. It strains, then goes.

signal broken

const NEEDED := 0.55  # seconds of holding
const LOOKS: PackedStringArray = ["cookie_a", "cookie_rare", "cookie_ancient"]
const CRUMBS: PackedStringArray = ["crumbs", "crumbs_rare", "crumbs_ancient"]

var rarity := 0
var is_broken := false
var _whole := Style.image(null)
var _shadow := Style.image(null, Color(0, 0, 0, 0.6))
var _left: TextureRect
var _right: TextureRect
var _glow := Style.image(Style.texture("ui/glow_soft.png"), Color(1.0, 0.8, 0.4, 0.0))
var _slip := Style.image(Style.texture("sprites/slip_curl.png"))
var _crumbs := Crumbs.new()
var _embers := Embers.new()
var _strain := 0.0
var _held := false
var _open := 0.0
var _from := Vector2.ZERO


func _init(rarity_: int) -> void:
	rarity = rarity_
	mouse_filter = MOUSE_FILTER_STOP
	focus_mode = FOCUS_ALL
	accessibility_name = "%s cookie. Hold to crack." % Content.RARITY_NAMES[rarity]
	var look := LOOKS[rarity]
	_whole.texture = Style.texture("sprites/%s.png" % look)
	_shadow.texture = Style.texture("sprites/%s_shadow.png" % look)
	var halves := CookieSplit.halves(look)
	_left = halves[0]
	_right = halves[1]
	_crumbs.atlas = CRUMBS[rarity]
	for c: Control in [_glow, _shadow, _embers, _slip, _whole, _left, _right, _crumbs]:
		add_child(c)
	for c: Control in [_whole, _slip]:
		Juice.enable(c)
	_slip.modulate.a = 0.0
	_left.visible = false
	_right.visible = false
	set_process(false)
	resized.connect(_place)
	tree_exiting.connect(_let_go)


func _place() -> void:
	var tex := _whole.texture.get_size()
	var h := size.y * 0.82
	var w := minf(h * tex.x / tex.y, size.x * 0.86)
	h = w * tex.y / tex.x
	var r := Rect2((size - Vector2(w, h)) / 2.0, Vector2(w, h))
	for c: Control in [_whole, _left, _right]:
		c.position = r.position
		c.size = r.size
	_shadow.position = r.position + Vector2(9, 13)
	_shadow.size = r.size
	_glow.position = r.get_center() - Vector2(w, w) * 0.9
	_glow.size = Vector2(w, w) * 1.8
	_slip.size = Vector2(w * 0.88, w * 0.88 * 0.26)
	_slip.position = r.get_center() - _slip.size / 2.0
	_crumbs.size = size
	_embers.size = size
	if is_broken:
		_pose(_open)


## 0 whole, 1 fully open. Kept separate so a change of size keeps the halves where they belong.
func _pose(e: float) -> void:
	_open = e
	var w := _whole.size.x
	_left.offset_transform_position = Vector2(-w * 0.27 * e, size.y * 0.02 * e)
	_left.offset_transform_rotation = -0.44 * e
	_right.offset_transform_position = Vector2(w * 0.27 * e, size.y * 0.04 * e)
	_right.offset_transform_rotation = 0.44 * e
	_slip.offset_transform_position = Vector2(0, -size.y * 0.2 * e)
	_slip.offset_transform_rotation = -0.2 * e
	_slip.offset_transform_scale = Vector2.ONE * (0.4 + 0.6 * e)


func _gui_input(event: InputEvent) -> void:
	if is_broken:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_held = true
			_from = event.position
			set_process(true)
			if App.settings.fast() or Juice.calm():
				snap()
			else:
				Sfx.squeeze(true)
		else:
			_let_go()
		accept_event()
	elif event is InputEventMouseMotion and _held:
		_strain = maxf(_strain, clampf(event.position.distance_to(_from) / (size.x * 0.38), 0.0, 1.0))
		if _strain >= 1.0:
			snap()
		accept_event()
	elif event.is_action_pressed("ui_accept"):
		snap()
		accept_event()


func _let_go() -> void:
	if _held:
		_held = false
		Sfx.squeeze(false)


func _process(delta: float) -> void:
	_strain = clampf(_strain + (delta / NEEDED if _held else -delta * 3.0), 0.0, 1.0)
	var shake := _strain * _strain
	_whole.offset_transform_rotation = sin(Time.get_ticks_msec() * 0.06) * 0.035 * shake
	_whole.offset_transform_scale = Vector2(1.0 + 0.05 * shake, 1.0 - 0.06 * shake)
	_glow.modulate.a = shake * 0.4
	if _held and int(_strain * 12.0) != int((_strain - delta / NEEDED) * 12.0):
		Haptics.tap(Haptics.Tap.SELECT)
	if _strain >= 1.0:
		snap()
	elif _strain <= 0.0 and not _held:
		set_process(false)


func _part() -> void:
	is_broken = true
	_let_go()
	set_process(false)
	mouse_filter = MOUSE_FILTER_IGNORE
	focus_mode = FOCUS_NONE
	Juice.reset(_whole)
	_whole.visible = false
	_shadow.visible = false
	_left.visible = true
	_right.visible = true


## As it lies there after it was cracked.
func show_open() -> void:
	_part()
	_glow.modulate.a = 0.9
	_slip.modulate.a = 1.0
	_pose(1.0)


func snap() -> void:
	if is_broken:
		return
	_part()
	Haptics.crack(true)
	Haptics.tap(Haptics.Tap.HEAVY)
	Sfx.play("big_crack")
	if rarity == 1:
		Sfx.play("wax_break", 0.0, 1.0, 0.04)
	elif rarity == 2:
		Sfx.play("foil_tear", 0.0, 1.0, 0.04)
	_crumbs.burst(size / 2.0, 16, 1.7, size.y * 0.42)
	_embers.burn(size / 2.0, [10, 22, 44][rarity], Vector2(size.x * 0.7, size.y * 0.6))
	var t := Juice.tween(self).set_parallel()
	t.tween_property(_glow, "modulate:a", 0.9, 0.18)
	t.tween_property(_slip, "modulate:a", 1.0, 0.12)
	if not Juice.calm():
		t.tween_method(func(k: float) -> void: _pose(1.0 - pow(1.0 - k, 3.0)), 0.0, 1.0, 0.42)
	else:
		_pose(1.0)
	t.chain().tween_interval(0.12)
	t.chain().tween_callback(func() -> void: broken.emit())
