class_name Screen
extends Control
## One full screen. build() makes the nodes once; arrange() places them for the current size and orientation and may run
## again at any time; enter() plays the entrance.

var main: Main
var wide := false
var area := Rect2()  # where content may go, in layout units, inside the safe area


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func build() -> void:
	pass


func arrange() -> void:
	pass


func enter() -> void:
	pass


## Escape, the Android back gesture and gamepad B.
func back() -> void:
	pass


## Returns true when the key was used.
func key(_event: InputEvent) -> bool:
	return false


func mood() -> String:
	return "night"


## Convenience for placing a child.
static func put(c: Control, x: float, y: float, w: float, h: float) -> void:
	c.position = Vector2(x, y)
	c.size = Vector2(w, h)


static func put_rect(c: Control, r: Rect2) -> void:
	c.position = r.position
	c.size = r.size
