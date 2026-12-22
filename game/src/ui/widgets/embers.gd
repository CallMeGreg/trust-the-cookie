class_name Embers
extends Control
## Gold motes rising out of a broken cookie. They burn for a few seconds and are gone.

var _motes: Array = []  # [start, drift, rise, size, delay, life, phase]
var _clock := 0.0
var _length := 0.0


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_process(false)
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = m


func burn(from: Vector2, amount: int, reach: Vector2) -> void:
	if Juice.calm():
		return
	for i in amount:
		var delay := randf() * 0.9
		var life := randf_range(1.2, 2.6)
		_motes.append([from + Vector2(randf_range(-0.5, 0.5) * reach.x * 0.4, randf_range(-6, 14)), randf_range(-0.5, 0.5) * reach.x,
			randf_range(0.4, 1.0) * reach.y, randf_range(3.0, 9.0), _clock + delay, life, randf() * TAU])
		_length = maxf(_length, _clock + delay + life)
	set_process(true)


func _process(delta: float) -> void:
	_clock += delta
	queue_redraw()
	if _clock > _length:
		_motes.clear()
		set_process(false)


func _draw() -> void:
	var tex := Style.texture("ui/glow_soft.png")
	for m: Array in _motes:
		var k: float = (_clock - m[4]) / m[5]
		if k <= 0.0 or k >= 1.0:
			continue
		var at: Vector2 = m[0] + Vector2(m[1] * k + sin(k * 7.0 + m[6]) * 5.0, -m[2] * (1.0 - pow(1.0 - k, 2.0)))
		var fade := sin(k * PI) * (0.72 + 0.28 * sin(k * 31.0 + m[6]))
		var s: float = m[3]
		draw_texture_rect(tex, Rect2(at - Vector2.ONE * s * 2.0, Vector2.ONE * s * 4.0), false, Color(1.0, 0.66, 0.24, 0.5 * fade))
		draw_circle(at, s * 0.2, Color(1.0, 0.93, 0.7, fade), true, -1.0, true)
