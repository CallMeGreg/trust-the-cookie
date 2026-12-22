class_name SceneArt
extends TextureRect
## A painting that fills its rectangle, with weather on top.

const TICK := 1.0 / 12.0

static var _boxes := {}

var focus := Vector2(0.5, 0.5)  # the point of the painting to keep in view
var _mat := ShaderMaterial.new()
var _clock := 0.0
var _tick := 0.0
var _storm := false
var _moving := false
var _neon := 0.0
var _glow := 0.0
var _next_flash := 4.0


func _init(path := "") -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	expand_mode = EXPAND_IGNORE_SIZE
	stretch_mode = STRETCH_SCALE
	_mat.shader = load("res://shaders/scene.gdshader")
	_mat.set_shader_parameter("streaks", Style.texture("ui/rain_streaks.png"))
	_mat.set_shader_parameter("clouds", Style.texture("ui/noise_soft.png"))
	material = _mat
	if path != "":
		texture = load("res://assets/scenes/" + path)
	resized.connect(_fit)


static func diner(day: int) -> SceneArt:
	var kind := "rain" if day <= 3 else ("fog" if day <= 6 else ("storm" if day <= 9 else "clear"))
	var a := SceneArt.new("diner_%s.jpg" % kind)
	a.focus = Vector2(0.56, 0.42)
	a._neon = 0.16
	a._param("neon_box", _box("diner_%s" % kind, "neon", Vector4(0.59, 0.1, 0.09, 0.11)))
	match kind:
		"rain": a._param("rain", 1.0)
		"fog": a._param("fog", 1.0)
		"storm":
			a._param("rain", 1.7)
			a._storm = true
	a._moving = true
	return a


## Boxes measured on the paintings live in assets/scenes/manifest.json.
static func _box(scene: String, name: String, fallback: Vector4) -> Vector4:
	if _boxes.is_empty():
		var path := "res://assets/scenes/manifest.json"
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
		_boxes = parsed.get("boxes", {"-": {}}) if parsed is Dictionary else {"-": {}}
	var found: Variant = _boxes.get(scene, {}).get(name)
	return Vector4(found[0], found[1], found[2], found[3]) if found is Array and found.size() == 4 else fallback


func rainy_window(box: Vector4, amount := 0.8) -> void:
	_param("rain_box", box)
	_param("rain", amount)
	_moving = true


func glow_at(box: Vector4, amount := 0.2) -> void:
	_param("glow_box", box)
	_glow = amount
	_moving = true


func fade(left: float, top: float, bottom: float) -> void:
	_param("fade_left", left)
	_param("fade_top", top)
	_param("fade_bottom", bottom)


func round_corners(radius: float) -> void:
	_param("radius", radius)


func _param(key: String, value: Variant) -> void:
	_mat.set_shader_parameter(key, value)


func _fit() -> void:
	if texture == null or size.x < 1.0 or size.y < 1.0:
		return
	var tex := texture.get_size()
	var zoom := maxf(size.x / tex.x, size.y / tex.y)
	var cover := size / (tex * zoom)
	_param("cover", cover)
	_param("shift", ((focus - Vector2(0.5, 0.5)) * (Vector2.ONE - cover)).clamp(-(Vector2.ONE - cover) / 2.0, (Vector2.ONE - cover) / 2.0))
	_param("aspect", tex.x / tex.y)
	_param("box_size", size)


func _process(delta: float) -> void:
	if not _moving or not is_visible_in_tree():
		return
	_tick += delta
	if _tick < TICK:
		return
	_clock += _tick
	_tick = 0.0
	var still := Juice.calm()
	if not still:
		_param("t", _clock)
	if _neon > 0.0:
		var dropout := 0.35 if not still and sin(_clock * 1.7) * sin(_clock * 4.3) > 0.86 else 1.0
		_param("neon", _neon * dropout * (1.0 if still else 0.9 + 0.1 * sin(_clock * 9.0)))
	if _glow > 0.0:
		_param("glow", _glow * (1.0 if still else 0.82 + 0.18 * sin(_clock * 1.6)))
	if _storm and not still:
		_next_flash -= TICK
		if _next_flash <= 0.0:
			_next_flash = randf_range(7.0, 15.0)
			Sfx.play_any("thunder", 2, -4.0, 0.06, randf_range(0.5, 1.4))
			var t := create_tween()
			for level: float in [0.9, 0.15, 0.55, 0.0]:
				t.tween_method(func(v: float) -> void: _param("flash", v), 0.0 if level == 0.9 else 0.2, level, 0.07)
			t.tween_method(func(v: float) -> void: _param("flash", v), 0.3, 0.0, 0.4)
