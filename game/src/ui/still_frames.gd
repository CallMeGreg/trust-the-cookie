class_name StillFrames
extends Node
## iOS presents a surface on every refresh even when low-processor mode drew nothing, and it does not keep old contents. The
## screen then cycles through whatever the last two or three surfaces held, which flickers when an animation has just ended.
## Drawing a few identical frames after the last real change leaves the same picture in all of them.

const EXTRA := 5

var _left := 30
var _item := RID()


func _ready() -> void:
	_item = RenderingServer.canvas_item_create()


func _process(_delta: float) -> void:
	_probe.call_deferred(2)


## Redraws are deferred calls themselves, so look only after the ones already queued have run.
func _probe(again: int) -> void:
	if again > 0:
		_probe.call_deferred(again - 1)
	elif RenderingServer.has_changed():
		_left = maxi(_left, EXTRA)
	elif _left > 0:
		_left -= 1
		RenderingServer.canvas_item_set_visible(_item, _left % 2 == 0)  # any command makes the engine draw this frame


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_WM_SIZE_CHANGED]:
		_left = 30
	elif what == NOTIFICATION_PREDELETE and _item.is_valid():
		RenderingServer.free_rid(_item)
