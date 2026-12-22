class_name CookieSplit
extends Control
## A cookie breaking: 65 ms of squeeze, then two halves thrown apart. `on_snap` fires at the exact frame it gives, so the
## picture, the sound and the touch land together. Plate cookies and the To-Go Box break the same way.

## Center of mass of each half, from assets/sprites/manifest.json.
const PIVOTS := {
	"cookie_a": [Vector2(0.301, 0.482), Vector2(0.744, 0.491)], "cookie_b": [Vector2(0.224, 0.497), Vector2(0.645, 0.485)],
	"cookie_c": [Vector2(0.272, 0.501), Vector2(0.711, 0.488)], "cookie_d": [Vector2(0.327, 0.515), Vector2(0.750, 0.479)],
	"cookie_rare": [Vector2(0.244, 0.542), Vector2(0.682, 0.448)], "cookie_ancient": [Vector2(0.293, 0.499), Vector2(0.734, 0.497)],
}

var _whole: TextureRect
var _halves: Array[TextureRect] = []


static func halves(look: String) -> Array[TextureRect]:
	var out: Array[TextureRect] = []
	for i in 2:
		var t := Style.image(Style.texture("sprites/%s_%s.png" % [look, "lr"[i]]))
		Juice.enable(t)
		t.offset_transform_pivot_ratio = PIVOTS[look][i]
		out.append(t)
	return out


## `rect` is in the parent's space.
func play(look: String, rect: Rect2, on_snap: Callable) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	position = rect.position
	size = rect.size
	_whole = Style.image(Style.texture("sprites/%s.png" % look))
	Juice.enable(_whole)
	_whole.offset_transform_pivot_ratio = Vector2(0.5, 0.9)
	_halves = halves(look)
	for t: TextureRect in [_whole, _halves[0], _halves[1]]:
		t.size = size
		add_child(t)
	for h in _halves:
		h.visible = false
	var snap := func() -> void:
		_whole.visible = false
		for h in _halves:
			h.visible = true
		on_snap.call()
	var t := Juice.tween(self)
	if Juice.calm():
		snap.call()
		t.tween_property(self, "modulate:a", 0.0, 0.22)
	else:
		t.tween_property(_whole, "offset_transform_scale", Vector2(1.07, 0.92), 0.065).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_callback(snap)
		t.tween_method(_throw, 0.0, 1.0, 0.42)
	t.tween_callback(queue_free)


func _throw(k: float) -> void:
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var h := _halves[i]
		h.offset_transform_position = Vector2(side * 48.0 * (1.0 - pow(1.0 - k, 2.0)), -66.0 * sin(k * 2.2) + 74.0 * k * k)
		h.offset_transform_rotation = side * 0.95 * k
		h.modulate.a = 1.0 - smoothstep(0.62, 1.0, k)
