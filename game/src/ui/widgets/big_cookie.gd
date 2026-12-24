class_name BigCookie
extends Control
## A sealed cookie you break yourself: hold it, or slash across it. It strains, then goes. A tap is never enough, whatever the
## settings say about speed and motion.

signal broken

const NEEDED := 0.55  # seconds of holding
const SLASH := 0.4  # how much of its width a finger has to cross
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
var _finger := Vector2.INF  # where it is while it is down
var _open := 0.0


func _init(rarity_: int) -> void:
	rarity = rarity_
	mouse_filter = MOUSE_FILTER_STOP
	focus_mode = FOCUS_ALL
	accessibility_name = "%s cookie. Hold to crack it open." % Content.RARITY_NAMES[rarity]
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
	tree_exiting.connect(_hold.bind(false))
	focus_exited.connect(func() -> void:
		if _finger == Vector2.INF:
			_hold(false))  # a key that is let go now is not heard here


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


## A slash seldom begins on the cookie itself, so the bare table around it listens too.
func _has_point(_point: Vector2) -> bool:
	return true


func _gui_input(event: InputEvent) -> void:
	if is_broken:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_finger = event.position
			_hold(Rect2(Vector2.ZERO, size).has_point(event.position))
		else:
			if not event.canceled:  # a call or a system gesture ends a touch in the corner of the screen
				_cut(event.position)  # a quick slash can end further on than it was last seen
			_finger = Vector2.INF
			_hold(false)
		accept_event()
	elif event is InputEventMouseMotion and _finger != Vector2.INF:
		_cut(event.position)
		accept_event()
	elif event.is_action("ui_accept"):
		if not event.is_echo():
			_hold(event.is_pressed())
		accept_event()


## A key that was pressed while nothing had focus. The cookie takes the focus, to hear when it is let go.
func hold_key() -> void:
	grab_focus()
	_hold(true)


func _hold(on: bool) -> void:
	if on != _held:
		_held = on
		Sfx.squeeze(on)
		set_process(true)


## Only the part of the way that crosses the cookie counts.
func _cut(to: Vector2) -> void:
	if _finger == Vector2.INF or _finger == to:
		return
	var r := _whole.get_rect()
	var corners := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	var crossed := 0.0
	for part in Geometry2D.intersect_polyline_with_polygon([_finger, to], corners):
		crossed += part[0].distance_to(part[-1])
	_finger = to
	if crossed > 0.0:
		set_process(true)
		_tighten(crossed / (r.size.x * SLASH))


func _tighten(by: float) -> void:
	var before := _strain
	_strain += by
	if _strain >= 1.0:
		snap()
	elif int(_strain * 12.0) != int(before * 12.0):
		Haptics.tap(Haptics.Tap.SELECT)


func _process(delta: float) -> void:
	if _held:
		_tighten(delta / NEEDED)
	elif _finger == Vector2.INF:
		_strain = maxf(_strain - delta * 3.0, 0.0)
	if is_broken:
		return
	var shake := _strain * _strain
	if Juice.calm():
		_glow.modulate.a = shake * 0.8
	else:
		_glow.modulate.a = shake * 0.4
		_whole.offset_transform_rotation = sin(Time.get_ticks_msec() * 0.06) * 0.035 * shake
		_whole.offset_transform_scale = Vector2(1.0 + 0.05 * shake, 1.0 - 0.06 * shake)
	if _strain <= 0.0 and not _held:
		set_process(false)


func _part() -> void:
	is_broken = true
	_hold(false)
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
