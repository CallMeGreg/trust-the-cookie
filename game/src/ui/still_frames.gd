class_name StillFrames
extends Node
## iOS presents a surface on every refresh even when low-processor mode drew nothing, and it does not keep old contents. The
## screen then cycles through whatever the last two or three surfaces held, which flickers when an animation has just ended.
## Drawing the last frame a few more times leaves the same picture in all of them.

const EXTRA := 3

var _left := 0


func _ready() -> void:
	RenderingServer.frame_pre_draw.connect(_before_drawing)
	_draw_on(30)


## The only moment that knows about every change, also those made by tweens at the very end of a frame.
func _before_drawing() -> void:
	if RenderingServer.has_changed():
		_draw_on(maxi(_left, EXTRA))
	else:
		_draw_on(_left - 1)


func _draw_on(count: int) -> void:
	_left = maxi(count, 0)
	OS.low_processor_usage_mode = _left == 0  # while this is off, every frame is drawn


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_WM_SIZE_CHANGED]:
		_draw_on(30)
