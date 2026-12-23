class_name Steam
extends ColorRect
## Steam that rises from a cup. The middle of its lower edge belongs on the coffee.

const TICK := 1.0 / 24.0

var _mat := ShaderMaterial.new()
var _clock := randf() * 60.0
var _tick := 0.0


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_mat.shader = load("res://shaders/steam.gdshader")
	_mat.set_shader_parameter("noise", Style.texture("ui/noise_soft.png"))
	_mat.set_shader_parameter("t", _clock)
	material = _mat


func _process(delta: float) -> void:
	_tick += delta
	if _tick < TICK or Juice.calm() or not is_visible_in_tree():
		return
	_clock += _tick
	_tick = 0.0
	_mat.set_shader_parameter("t", _clock)
