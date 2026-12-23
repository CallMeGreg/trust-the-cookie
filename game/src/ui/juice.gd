class_name Juice
## Animation helpers. Everything animates Control.offset_transform_*, which is purely visual, so motion never fights layout
## and an interrupted animation can always be snapped to its end.

static var _live: Array[Tween] = []


static func scale_time(seconds: float) -> float:
	return seconds * App.settings.time_scale()


static func calm() -> bool:
	return App.settings.values.reduce_motion


static func tween(node: Node) -> Tween:
	var t := node.create_tween()
	t.set_speed_scale(1.0 / App.settings.time_scale())
	_live = _live.filter(func(x: Tween) -> bool: return x.is_valid())
	_live.append(t)
	return t


## Something is still on its way.
static func moving() -> bool:
	return _live.any(func(t: Tween) -> bool: return t.is_valid() and t.is_running() and t.get_loops_left() >= 0)


## Jumps every running animation to its end.
static func finish_all() -> void:
	Sfx.hush(true)
	Haptics.hushed = true
	for i in 4:  # callbacks may start follow-up tweens
		var batch := _live
		_live = []
		for t in batch:
			if t.is_valid() and t.get_loops_left() >= 0:
				t.custom_step(60.0)
		if _live.is_empty():
			break
	Sfx.hush(false)
	Haptics.hushed = false


static func enable(c: Control) -> void:
	c.offset_transform_enabled = true
	c.offset_transform_visual_only = true
	c.offset_transform_pivot_ratio = Vector2(0.5, 0.5)


static func reset(c: Control) -> void:
	c.offset_transform_position = Vector2.ZERO
	c.offset_transform_scale = Vector2.ONE
	c.offset_transform_rotation = 0.0
	c.modulate.a = 1.0


## A quick bump in size that settles with a little overshoot.
static func pop(c: Control, amount := 0.12, seconds := 0.26) -> void:
	if calm():
		return
	enable(c)
	var t := tween(c)
	t.tween_property(c, "offset_transform_scale", Vector2.ONE * (1.0 + amount), seconds * 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(c, "offset_transform_scale", Vector2.ONE, seconds * 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Brings a control in from an offset with a fade.
static func arrive(c: Control, from: Vector2, delay := 0.0, seconds := 0.32) -> void:
	enable(c)
	c.modulate.a = 0.0
	if not calm():
		c.offset_transform_position = from
	var t := tween(c).set_parallel()
	t.tween_property(c, "modulate:a", 1.0, seconds * 0.6).set_delay(delay)
	if not calm():
		t.tween_property(c, "offset_transform_position", Vector2.ZERO, seconds).set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


static func leave(c: Control, to: Vector2, seconds := 0.2) -> Tween:
	enable(c)
	var t := tween(c).set_parallel()
	t.tween_property(c, "modulate:a", 0.0, seconds)
	if not calm():
		t.tween_property(c, "offset_transform_position", to, seconds).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	return t


## Makes `c` appear to fly from another control's rectangle to its own place.
static func fly_from(c: Control, from: Rect2, seconds := 0.3, delay := 0.0, arc := 0.0) -> Tween:
	enable(c)
	var here := c.get_global_rect()
	var shift := from.get_center() - here.get_center()
	var grow := from.size / here.size
	var t := tween(c).set_parallel()
	if calm():
		c.modulate.a = 0.0
		t.tween_property(c, "modulate:a", 1.0, 0.15).set_delay(delay)
		return t
	c.offset_transform_position = shift
	c.offset_transform_scale = grow
	var curve := func(k: float) -> void:
		var e := 1.0 - pow(1.0 - k, 3.0)
		c.offset_transform_position = shift * (1.0 - e) + Vector2(0, -arc * sin(k * PI))
		c.offset_transform_scale = grow.lerp(Vector2.ONE, e)
	t.tween_method(curve, 0.0, 1.0, seconds).set_delay(delay)
	return t


static func shake(c: Control, strength := 4.0, seconds := 0.18) -> void:
	if calm():
		return
	enable(c)
	var step := func(k: float) -> void:
		c.offset_transform_position = Vector2(sin(k * 31.0), cos(k * 23.0)) * strength * (1.0 - k)
	tween(c).tween_method(step, 0.0, 1.0, seconds)
