class_name UiDriver
extends Node
## Works the real interface with real input events, off screen or in the window. Shared by the bot and the drills.

const PHONE := Vector2i(1206, 2622)
const TABLET := Vector2i(2420, 1668)

var view: Viewport
var main: Main
var touch := false  # send what a finger sends: an emulated mouse event, then the touch itself
var problems: PackedStringArray = []
var watch := ErrorWatch.new()


## GDScript errors do not stop their callers, so they are collected here.
class ErrorWatch:
	extends Logger
	var seen: PackedStringArray = []

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String, _editor: bool, _type: int, backtraces: Array[ScriptBacktrace]) -> void:
		var where := "%s:%d" % [file, line]
		for b in backtraces:
			for i in mini(b.get_frame_count(), 4):
				where += " < %s:%d" % [b.get_frame_function(i), b.get_frame_line(i)]
		seen.append("%s  (%s)" % [rationale if rationale != "" else code, where])


func open(size: Vector2i, live := false) -> void:
	OS.low_processor_usage_mode = false
	OS.add_logger(watch)
	AudioServer.set_bus_mute(0, true)
	Sfx.silent = not live
	main = load("res://main.tscn").instantiate()
	if live:
		view = get_window()
		add_child(main)
	else:
		var off := SubViewport.new()
		off.size = size
		off.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		off.handle_input_locally = true
		add_child(off)
		off.add_child(main)
		view = off
	await frames(2)


## Starts the app again. The run and the profile are still there, as if they had been read from their files.
func restart() -> void:
	main.queue_free()
	await frames(2)
	main = load("res://main.tscn").instantiate()
	view.add_child(main)
	await frames(2)


## Puts everything away first, so that whatever the engine reports as leaked is a real leak.
func close(code: int) -> void:
	App.run = null
	main.queue_free()
	await frames(3)
	get_tree().quit(code)


func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func turn() -> void:
	view.size = Vector2i(view.size.y, view.size.x)


## Positions are in layout units.
func tap(at: Vector2, hold := 1) -> void:
	point(at, true)
	await frames(hold)
	point(at, false)


func point(at: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = px(at)
	e.global_position = e.position
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	if touch:
		e.device = InputEvent.DEVICE_ID_EMULATION
	view.push_input(e)
	if touch:
		var t := InputEventScreenTouch.new()
		t.position = e.position
		t.pressed = down
		view.push_input(t)


## `meanwhile` is called with the finger still down at the end of the way.
func drag(from: Vector2, to: Vector2, meanwhile := Callable()) -> void:
	point(from, true)
	for k in 6:
		var m := InputEventMouseMotion.new()
		m.position = px(from.lerp(to, (k + 1) / 6.0))
		m.global_position = m.position
		m.relative = px(to - from) / 6.0
		m.button_mask = MOUSE_BUTTON_MASK_LEFT
		view.push_input(m)
		await frames(1)
	if meanwhile.is_valid():
		await meanwhile.call()
	point(to, false)


func press_key(code: Key, hold := 1) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		view.push_input(e)
		await frames(hold if down else 1)


func px(at: Vector2) -> Vector2:
	return at * Vector2(view.size) / main.units


static func center(c: Control) -> Vector2:
	return c.get_global_rect().get_center()


## What a player would call broken: text that is cut off or leaves its card, and buttons or notes on top of each other.
func layout_problems() -> PackedStringArray:
	var found: PackedStringArray = []
	for root: Node in [main.screen, main.sheet]:
		if root:
			_inspect(root, found)
	if main.guide._shown:
		_inspect_lesson(main.guide, found)
	return found


## The words of a lesson must fit, stay on the screen and leave everything that is to be pressed alone.
func _inspect_lesson(guide: Guide, found: PackedStringArray) -> void:
	var card := guide._card.get_rect()
	var id: String = guide.step.id
	if guide._holes.is_empty():
		found.append("lesson '%s' lights up nothing" % id)
	if not main.area.grow(2.0).encloses(card):
		found.append("lesson '%s' leaves the screen" % id)
	var lowest := 0.0
	for c: Control in [guide._title, guide._text, guide._ask, guide._next]:
		if c.visible:
			var tall := Style.text_height(c, c.size.x, c.get_theme_font_size("font_size")) if c is Label else c.size.y
			if c.position.y < lowest - 4.0 or c.position.y + tall > card.size.y - 2.0:
				found.append("lesson '%s' does not fit its card" % id)
			lowest = c.position.y + tall
	var pause := main.screen.pause_button()
	if pause and pause.get_global_rect().intersection(card).get_area() > pause.size.x * pause.size.y * 0.12:
		found.append("lesson '%s' covers the pause button" % id)
	for c: Control in guide.step.press:
		if Coach.ready(c) and c.get_global_rect().intersection(card).get_area() > c.size.x * c.size.y * 0.12:
			found.append("lesson '%s' covers what it asks for" % id)


func _inspect(node: Node, found: PackedStringArray) -> void:
	var solid: Array[Control] = []
	for c in node.get_children():
		if not c is Control or not c.visible or c.is_queued_for_deletion():
			continue
		if c is GameButton or c is CharmPanel or c is FortuneSlip:
			for other in solid:
				var shared := (other as Control).get_rect().intersection(c.get_rect())
				if shared.size.x > 1.5 and shared.size.y > 1.5:
					found.append("'%s' lies on '%s'" % [_words(c), _words(other)])
			solid.append(c)
		if c is Label and c.text != "" and c.size.x > 0.0:
			_inspect_label(c, node, found)
		_inspect(c, found)


func _inspect_label(l: Label, card: Node, found: PackedStringArray) -> void:
	var f := l.get_theme_font("font")
	var wraps := l.autowrap_mode != TextServer.AUTOWRAP_OFF
	var fs := l.minimum_font_size if l.resize_font_to_fit else l.get_theme_font_size("font_size")
	if not wraps:
		if f.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > l.size.x + 2.0:
			found.append("'%s' is wider than its place" % l.text)
	elif card is CharmPanel or card is ShopCard or card is CharmTile or card is Paper:
		var tall := Style.text_height(l, l.size.x, fs)
		if l.max_lines_visible > 0:
			tall = minf(tall, l.max_lines_visible * f.get_height(fs))
		var top := l.position.y + (l.size.y - tall) / 2.0 if l.vertical_alignment == VERTICAL_ALIGNMENT_CENTER else l.position.y
		if top < -2.0 or top + tall > card.size.y + 2.0:
			found.append("'%s' leaves its card" % l.text)


static func _words(c: Control) -> String:
	return c.title.text if c is GameButton else (c._name.text if c is FortuneSlip else "the charm panel")


## The first visible button whose label starts with `text`, on the open sheet or else on the screen.
func button(text: String) -> GameButton:
	for c in (main.sheet if main.sheet else main.screen).find_children("*", "Button", true, false):
		if c is GameButton and c.is_visible_in_tree() and c.title.text.begins_with(text):
			return c
	return null
