class_name Crumbs
extends Control
## Painted crumbs with just enough physics: they burst, fall, bounce once and stay on the plate until it is cleared.

const CELLS := Vector2i(4, 3)
const GRAVITY := 1500.0

var atlas := "crumbs"
var _bits: Array = []  # [position, velocity, angle, spin, cell, size, floor, resting]
var _awake := false


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_process(false)


func burst(at: Vector2, amount: int, spread := 1.0, floor_y := 60.0) -> void:
	if Juice.calm():
		amount = mini(amount, 3)
	for i in amount:
		var angle := randf_range(-PI * 0.95, -PI * 0.05)
		var speed := randf_range(90.0, 330.0) * spread
		_bits.append([at + Vector2(randf_range(-14, 14), randf_range(-8, 8)), Vector2(cos(angle), sin(angle)) * speed, randf() * TAU,
			randf_range(-14.0, 14.0), randi() % (CELLS.x * CELLS.y), randf_range(9.0, 19.0) * spread, at.y + randf_range(0.45, 1.15) * floor_y, false])
	_awake = true
	set_process(true)
	queue_redraw()


func clear() -> void:
	_bits.clear()
	set_process(false)
	queue_redraw()


func _process(delta: float) -> void:
	delta = minf(delta, 0.033)
	_awake = false
	for b: Array in _bits:
		if b[7]:
			continue
		_awake = true
		b[1].y += GRAVITY * delta
		b[0] += b[1] * delta
		b[2] += b[3] * delta
		if b[0].y >= b[6] and b[1].y > 0.0:
			b[0].y = b[6]
			if absf(b[1].y) < 170.0:
				b[7] = true
			b[1] = Vector2(b[1].x * 0.45, -b[1].y * 0.28)
			b[3] *= 0.4
	queue_redraw()
	if not _awake:
		set_process(false)


func _draw() -> void:
	if _bits.is_empty():
		return
	var tex := Style.texture("sprites/%s.png" % atlas)
	var cell := tex.get_size() / Vector2(CELLS)
	for b: Array in _bits:
		var at := Vector2(int(b[4]) % CELLS.x, int(b[4]) / CELLS.x) * cell
		var s: float = b[5]
		draw_set_transform(b[0] + Vector2(2, 3), b[2])
		draw_texture_rect_region(tex, Rect2(-s / 2.0, -s / 2.0, s, s), Rect2(at, cell), Color(0, 0, 0, 0.3))
		draw_set_transform(b[0], b[2])
		draw_texture_rect_region(tex, Rect2(-s / 2.0, -s / 2.0, s, s), Rect2(at, cell))
	draw_set_transform(Vector2.ZERO)
