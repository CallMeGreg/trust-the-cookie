class_name Settings
extends RefCounted

signal changed(key: String)

enum Speed { CALM, NORMAL, FAST }

const PATH := "user://settings.json"
const TEXT_SCALES: PackedFloat32Array = [1.0, 1.2, 1.5]

var values := {
	"text_size": 0,
	"speed": Speed.NORMAL,
	"hints": true,
	"reduce_motion": false,
	"high_contrast": false,
	"left_handed": false,
	"haptics": true,
	"sound": 0.8,
	"music": 0.6,
}


var _persist := true


func _init(load_file := true) -> void:
	_persist = load_file
	if not load_file:
		return
	values.reduce_motion = DisplayServer.accessibility_should_reduce_animation() == 1
	values.high_contrast = DisplayServer.accessibility_should_increase_contrast() == 1
	var saved := SaveService.read(PATH)
	for key: String in values:
		if saved.has(key):
			values[key] = type_convert(saved[key], typeof(values[key]))


func get_value(key: String) -> Variant:
	return values[key]


func set_value(key: String, value: Variant) -> void:
	if values[key] == value:
		return
	values[key] = value
	if _persist:
		SaveService.write(PATH, values)
	changed.emit(key)


func text_scale() -> float:
	return TEXT_SCALES[values.text_size]


## Multiply every animation length by this.
func time_scale() -> float:
	return [1.35, 1.0, 0.22][values.speed]


func fast() -> bool:
	return values.speed == Speed.FAST
