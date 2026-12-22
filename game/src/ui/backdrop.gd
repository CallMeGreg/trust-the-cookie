class_name Backdrop
extends Control
## The table itself. The light follows the meal and the weather follows the run.

const TICK := 1.0 / 12.0

## ambient, lamp power, window color, window power, neon power
const MOODS := {
	"breakfast": [Vector3(0.4, 0.41, 0.46), 0.1, Color(0.66, 0.76, 0.88), 0.5, 0.0],
	"lunch": [Vector3(0.48, 0.43, 0.39), 0.1, Color(1.0, 0.92, 0.76), 0.55, 0.0],
	"dinner": [Vector3(0.38, 0.28, 0.25), 0.95, Color(0.5, 0.6, 0.7), 0.0, 0.26],
	"night": [Vector3(0.32, 0.24, 0.22), 0.75, Color(0.5, 0.6, 0.7), 0.0, 0.2],
}

var _table := TextureRect.new()
var _material := ShaderMaterial.new()
var _clock := 0.0
var _tick := 0.0
var _mood := ""
var _rain := 0.0
var _wide := false


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_material.shader = load("res://shaders/table.gdshader")
	_material.set_shader_parameter("streaks", Style.texture("ui/rain_streaks.png"))
	_material.set_shader_parameter("dip", 0.0)  # a tween needs a value to start from
	_table.material = _material
	_table.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_table.stretch_mode = TextureRect.STRETCH_SCALE
	_table.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_table)


func arrange(area: Vector2, wide: bool) -> void:
	size = area
	_table.size = area
	var kind := "landscape" if wide else "portrait"
	if _table.texture == null or wide != _wide:
		_table.texture = load("res://assets/scenes/table_%s.jpg" % kind)
		_material.set_shader_parameter("lamp_mask", load("res://assets/scenes/light_lamp_%s.png" % kind))
		_material.set_shader_parameter("window_mask", load("res://assets/scenes/light_window_%s.png" % kind))
		_wide = wide
	var tex := _table.texture.get_size()
	var fit := maxf(area.x / tex.x, area.y / tex.y)
	_material.set_shader_parameter("cover", area / (tex * fit))
	_material.set_shader_parameter("aspect", area / minf(area.x, area.y))


func set_mood(mood: String, day: int, seconds := 0.9) -> void:
	var rain := 0.0
	if day <= 3:
		rain = 0.7
	elif day >= 7 and day <= 9:
		rain = 1.0
	_rain = rain
	if mood == _mood:
		_material.set_shader_parameter("rain", rain)
		return
	var first := _mood == ""
	_mood = mood
	var m: Array = MOODS[mood]
	var goal := {"ambient": m[0], "lamp_power": m[1], "window": Vector3(m[2].r, m[2].g, m[2].b), "window_power": m[3],
		"neon_power": m[4], "rain": rain}
	if first or Juice.calm():
		for key: String in goal:
			_material.set_shader_parameter(key, goal[key])
		return
	var t := Juice.tween(self).set_parallel()
	for key: String in goal:
		t.tween_property(_material, "shader_parameter/" + key, goal[key], seconds).set_trans(Tween.TRANS_SINE)


## Lights dip for a Lucky Break.
func dip(amount: float, seconds: float) -> void:
	Juice.tween(self).tween_property(_material, "shader_parameter/dip", amount, seconds).set_trans(Tween.TRANS_SINE)


func _process(delta: float) -> void:
	if _rain <= 0.0 or MOODS.get(_mood, [0, 0, 0, 0.0])[3] <= 0.0 or Juice.calm():
		return
	_tick += delta
	if _tick >= TICK:
		_clock += _tick
		_tick = 0.0
		_material.set_shader_parameter("t", _clock)
