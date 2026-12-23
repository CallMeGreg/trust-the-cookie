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


## Choices made here but not confirmed yet. They go to restore() when the screen has to be made again, because the device was
## turned or an option changed, and when you come back from the settings.
func keep() -> Dictionary:
	return {}


func restore(_kept: Dictionary) -> void:
	pass


## Escape, the Android back gesture and gamepad B.
func back() -> void:
	pass


## Returns true when the key was used.
func key(_event: InputEvent) -> bool:
	return false


func mood() -> String:
	return "night"


## Where the game can be paused, if it can: the one thing that always works, also while something is explained.
func pause_button() -> Control:
	return null


## Holds back advice of its own while a lesson does the talking.
func hush(_on: bool) -> void:
	pass


## A list knows how far it can scroll only after its first layout.
static func scroll_to(list: ScrollContainer, y: int) -> void:
	for i in 2:
		await list.get_tree().process_frame
		if not is_instance_valid(list):
			return  # made again in the meantime
	list.scroll_vertical = y


## Convenience for placing a child.
static func put(c: Control, x: float, y: float, w: float, h: float) -> void:
	c.position = Vector2(x, y)
	c.size = Vector2(w, h)


static func put_rect(c: Control, r: Rect2) -> void:
	c.position = r.position
	c.size = r.size
