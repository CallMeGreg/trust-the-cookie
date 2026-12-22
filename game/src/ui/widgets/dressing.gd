class_name Dressing
extends Control
## Things left lying on the table around the quieter screens: a mug, napkins, the sugar, a pen. Purely for company.

const TICK := 1.0 / 12.0

## screen -> [sprite, anchor, offset of its center, width, rotation]
const WIDE := {
	"ticket": [["pen", Vector2(0, 1), Vector2(230, -72), 250.0, 0.1], ["mug", Vector2(1, 1), Vector2(-150, -84), 176.0, 0.0]],
	"first_fortune": [["napkin", Vector2(0, 1), Vector2(130, -70), 230.0, -0.1], ["mug", Vector2(1, 1), Vector2(-150, -84), 176.0, 0.0]],
	"check": [["pen", Vector2(0, 1), Vector2(150, -58), 230.0, -0.12]],
	"order": [["pen", Vector2(0, 1), Vector2(210, -66), 240.0, 0.06], ["mug", Vector2(1, 1), Vector2(-140, -80), 170.0, 0.0]],
	"over": [["napkin", Vector2(0, 1), Vector2(150, -90), 250.0, -0.14], ["sugar", Vector2(1, 1), Vector2(-150, -170), 118.0, 0.05]],
	"house": [["mug", Vector2(0, 1), Vector2(190, -150), 200.0, 0.0], ["sugar", Vector2(1, 1), Vector2(-180, -180), 120.0, -0.04]],
	"settings": [["sugar", Vector2(0, 1), Vector2(130, -170), 118.0, -0.05], ["mug", Vector2(1, 1), Vector2(-150, -110), 184.0, 0.0]],
	"credits": [["napkin", Vector2(0, 1), Vector2(130, -80), 240.0, -0.1], ["mug", Vector2(1, 1), Vector2(-150, -110), 184.0, 0.0]],
}
const TALL := {
	"first_fortune": [["mug", Vector2(1, 1), Vector2(-92, -168), 128.0, 0.0]],
}

var _steam: ColorRect
var _material: ShaderMaterial
var _clock := 0.0
var _tick := 0.0


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func dress(screen: String, area: Vector2, wide: bool, room: float) -> void:
	for c in get_children():
		c.queue_free()
	_steam = null
	size = area
	for item: Array in (WIDE if wide else TALL).get(screen, []):
		if not wide and room < 700.0:
			continue
		var tex := Style.texture("sprites/%s.png" % item[0])
		var w: float = item[3]
		var h := w * tex.get_height() / tex.get_width()
		var at: Vector2 = item[1] * area + item[2]
		for shadow: bool in [true, false]:
			var t := Style.image(Style.texture("sprites/%s%s.png" % [item[0], "_shadow" if shadow else ""]), Color(0, 0, 0, 0.5) if shadow else Color(0.92, 0.88, 0.84))
			t.size = Vector2(w, h)
			t.pivot_offset = t.size / 2.0
			t.position = at - t.size / 2.0 + (Vector2(8, 11) if shadow else Vector2.ZERO)
			t.rotation = item[4]
			add_child(t)
		if item[0] == "mug":
			_add_steam(at + Vector2(-w * 0.12, -h * 0.5), w)


func _add_steam(rim: Vector2, w: float) -> void:
	_steam = ColorRect.new()
	_steam.mouse_filter = MOUSE_FILTER_IGNORE
	_material = ShaderMaterial.new()
	_material.shader = load("res://shaders/steam.gdshader")
	_material.set_shader_parameter("noise", Style.texture("ui/noise_soft.png"))
	_steam.material = _material
	_steam.size = Vector2(w * 0.8, w * 1.0)
	_steam.position = rim - Vector2(w * 0.4, w * 0.86)
	add_child(_steam)


func _process(delta: float) -> void:
	if _steam == null or Juice.calm():
		return
	_tick += delta
	if _tick >= TICK:
		_clock += _tick
		_tick = 0.0
		_material.set_shader_parameter("t", _clock)
