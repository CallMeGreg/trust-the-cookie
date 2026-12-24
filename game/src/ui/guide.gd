class_name Guide
extends Control
## The teacher of a first run. While there is something to learn the room goes dark except for what it is about, and nothing
## else can be pressed: each step is read, or done, before the game goes on. What it says and when comes from Coach.

const TICK := 1.0 / 24.0
const LONGEST_WAIT := 1.6  # seconds for whatever is still moving to come to rest
const GAP := 12.0  # between the words and what they are about
const PAD := 16.0
const WIDEST := 392.0

var main: Main
var step := {}
var _shade := ColorRect.new()
var _mat := ShaderMaterial.new()
var _card := Style.panel(Style.box(Color("26110b"), Style.GOLD, 1.6, 13.0))
var _title := Style.paragraph("", 17, Style.Face.BLACK)
var _text := Style.paragraph("", 15, Style.Face.SANS, Style.CREAM_SOFT)
var _ask := Style.paragraph("", 15.5, Style.Face.BLACK, Style.GOLD_LIGHT)
var _next := GameButton.new("Next", GameButton.Look.PRIMARY)
var _holes: Array[Rect2] = []
var _shown := false:
	set(on):
		_shown = on
		_card.visible = on  # its button can be pressed wherever it is, so it is only there with a lesson
var _waited := 0.0
var _clock := 0.0
var _tick := 0.0
var _fade: Tween


func _init() -> void:
	visible = false
	mouse_filter = MOUSE_FILTER_STOP
	_mat.shader = load("res://shaders/guide.gdshader")
	_mat.set_shader_parameter("k", 0.0)
	_shade.material = _mat
	_shade.mouse_filter = MOUSE_FILTER_IGNORE
	_card.mouse_filter = MOUSE_FILTER_IGNORE
	_card.visible = false
	add_child(_shade)
	add_child(_card)
	for c: Control in [_title, _text, _ask, _next]:
		_card.add_child(c)
		c.size.x = WIDEST - PAD * 2.0  # a label never gets lower than its text was at an earlier, narrower width
	_text.add_theme_constant_override("line_spacing", 1)
	_card.accessibility_live = AccessibilityServer.LIVE_POLITE
	_next.pressed.connect(_read)


## Something has to be read or done first.
func busy() -> bool:
	return not step.is_empty()


## Whether a control may be used right now. Keys and gamepads never touch the shade, so screens ask before they act on one.
func allows(c: Control) -> bool:
	return not busy() or (_shown and step.press.has(c))


func _process(delta: float) -> void:
	var now := {} if main.sheet or main._moving or main.screen == null else Coach.step(main)
	if now.get("id", "") != step.get("id", "") or now.get("at", []) != step.get("at", []):
		_change(now)
	elif not now.is_empty():
		var reworded: bool = now.ask != step.ask
		step = now  # the screen may have been made again
		if reworded and _shown:
			_say()
			Juice.pop(_ask, 0.05)
	if not busy():
		return
	if not _shown:
		_waited += delta
		if not Juice.moving() or _waited > LONGEST_WAIT:
			_appear()
		return
	var holes := _find_holes()
	if holes != _holes:
		_light(holes)
		if _covers(_card.get_rect()) and not step.press.any(func(c: Control) -> bool: return c is CookieCard and c.is_held()):
			_place_card()  # not for a cookie that is being dragged along: the light goes with it, the words stay
	_tick += delta
	if _tick >= TICK and step.ask != "" and not Juice.calm():
		_clock += _tick
		_tick = 0.0
		_mat.set_shader_parameter("beat", 0.5 - 0.5 * cos(_clock * 4.2))


## Between two steps about the same moment the light only moves over. When something has happened in between, the room is
## lit again first, so that it can be seen.
func _change(next: Dictionary) -> void:
	var stays: bool = _shown and not next.is_empty() and next.at == step.at
	step = next
	Taps.changed()  # the second half of a double tap was meant for the step before
	main.hold_focus(busy())
	if stays:
		_write()
		return
	_waited = 0.0
	if _shown:
		_shown = false
		_fade_to(0.0)
		if main.screen:
			main.screen.hush(false)
	elif not busy() and not (_fade and _fade.is_running()):
		visible = false  # it was over before it was shown
	if busy():
		visible = true


func _appear() -> void:
	_shown = true
	visible = true
	for c: Variant in step.show:
		_bring_into_view(c)
	main.screen.hush(true)
	_fade_to(1.0)
	_write()
	Sfx.play("paper_flip", -8.0)


func _fade_to(k: float) -> void:
	if _fade:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(_mat, "shader_parameter/k", k, 0.2 if not Juice.calm() else 0.01)
	_fade.tween_callback(func() -> void: visible = busy())


func _write() -> void:
	_card.position = Vector2(-9999, 0)  # nowhere yet
	_say()
	Juice.arrive(_card, Vector2(0, 8), 0.0, 0.2)


func _say() -> void:
	_text.add_theme_color_override("font_color", Style.CREAM_SOFT)  # the settings may have changed since this was made
	_next.title.maximum_font_size = Style.px(16)
	_title.text = step.title
	_text.text = step.text
	_text.visible = step.text != ""
	_ask.text = step.ask
	_ask.visible = step.ask != ""
	_next.visible = step.ask == ""
	_next.set_text_pair(step.get("next", "Next"))
	_card.accessibility_name = "%s %s %s" % [step.title, step.text, step.ask]
	_mat.set_shader_parameter("beat", 0.0)
	_light(_find_holes())
	_place_card()


func _read() -> void:
	App.profile.hear(step.id)


# --- Light ------------------------------------------------------------------------------------------------------------

func _find_holes() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for c: Variant in step.show:
		var r := Rect2()
		if c is Rect2:
			r = c
		else:
			for part: Control in (c if c is Array else [c]):
				if is_instance_valid(part) and part.is_visible_in_tree():
					var whole: Rect2 = part.whole_rect() if part is CookieCard else part.get_global_rect()
					r = r.merge(whole) if r.has_area() else whole
		if r.has_area():
			out.append(r.grow(5.0).intersection(Rect2(Vector2.ZERO, size).grow(-4.0)))
	return out


func _light(holes: Array[Rect2]) -> void:
	_holes = holes
	for i in 4:
		var r := holes[i] if i < holes.size() else Rect2()
		_mat.set_shader_parameter("hole_" + "abcd"[i], Vector4(r.position.x, r.position.y, r.size.x, r.size.y))


func _bring_into_view(c: Variant) -> void:
	for part: Variant in (c if c is Array else [c]):
		if not part is Control:
			continue
		var above: Node = part.get_parent()
		while above and not above is ScrollContainer:
			above = above.get_parent()
		if above:
			above.ensure_control_visible(part)


# --- Words ------------------------------------------------------------------------------------------------------------

func arrange() -> void:
	size = main.units
	_shade.size = size
	_mat.set_shader_parameter("box_size", size)
	if _shown:
		main.screen.hush(true)  # turning the device made a new one
		_light(_find_holes())
		_place_card()


func _covers(box: Rect2) -> bool:
	return _pause_place().intersects(box) or _holes.any(func(hole: Rect2) -> bool: return hole.intersects(box.grow(2.0)))


func _pause_place() -> Rect2:
	var pause := main.screen.pause_button() if main.screen else null
	return pause.get_global_rect() if pause and pause.is_visible_in_tree() else Rect2()


## Smaller words before anything that is to be pressed gets covered.
func _place_card() -> void:
	var room := main.area
	var w := minf(room.size.x, WIDEST)
	for shrink: float in [1.0, 0.9, 0.8, 0.7]:
		var h := _set_words(w, shrink)
		if h > room.size.y * 0.42 and shrink > 0.7:
			continue
		_card.size = Vector2(w, h)
		if _covers(_card.get_rect()) or not room.grow(1.0).encloses(_card.get_rect()):
			_card.position = _free_place(Vector2(w, h), room)
		if not _buttons().any(func(button: Rect2) -> bool: return button.intersects(_card.get_rect())):
			return


## Puts the words below each other and returns how tall the card gets.
func _set_words(w: float, shrink: float) -> float:
	var inner := w - PAD * 2.0
	var button := 46.0 if _next.visible else 0.0
	var h := PAD
	for line: Array in [[_title, 17.0], [_text, 15.0], [_ask, 15.5]]:
		var l: Label = line[0]
		if l.text == "":
			continue
		var fs := roundi(Style.px(line[1]) * shrink)
		l.add_theme_font_size_override("font_size", fs)
		var tall := Style.text_height(l, inner, fs)
		l.position = Vector2(PAD, h - 3.0)
		l.size = Vector2(inner, tall)
		h += tall + 6.0
	h += (button + 4.0 if button > 0.0 else 0.0) + PAD - 8.0
	_next.position = Vector2(w - PAD - 120.0, h - PAD - button + 4.0)
	_next.size = Vector2(120.0, button)
	return h


func _buttons() -> Array:
	return step.press.filter(Coach.ready).map(func(c: Control) -> Rect2: return c.get_global_rect())


## As close as possible to what it is about. If there is no room beside it, some of it is covered, but never what is to be
## pressed, and the pause button only if nothing else is left.
func _free_place(box: Vector2, room: Rect2) -> Vector2:
	var middle := room.position + (room.size - box) / 2.0
	if _holes.is_empty():
		return middle
	var buttons := _buttons()
	var pause := _pause_place()
	var best := middle
	var least := INF
	var columns := [middle.x] if not main.wide else range(int(room.position.x), int(room.end.x - box.x) + 1, 20)
	for x: float in columns:
		for y: float in range(int(room.position.y), int(room.end.y - box.y) + 1, 5):
			var r := Rect2(Vector2(x, y), box)
			var cost := r.intersection(pause).get_area() * 10000.0
			for button: Rect2 in buttons:
				cost += r.grow(4.0).intersection(button).get_area() * 100000.0
			for hole in _holes:
				cost += r.intersection(hole).get_area() * 1000.0 + r.grow(GAP - 1.0).intersection(hole).get_area() * 50.0
			var main_one := _holes[0]
			var away := Vector2(maxf(maxf(main_one.position.x - r.end.x, r.position.x - main_one.end.x), 0.0),
					maxf(maxf(main_one.position.y - r.end.y, r.position.y - main_one.end.y), 0.0))
			cost += away.length() + absf(r.get_center().x - main_one.get_center().x) * 0.3
			cost += 6.0 if r.position.y < main_one.position.y else 0.0  # below it, if there is a choice
			if cost < least:
				least = cost
				best = r.position
	return best


# --- Input ------------------------------------------------------------------------------------------------------------

## Presses fall through where the light is, if there is something to do there. The pause button always works.
func _has_point(point: Vector2) -> bool:
	if not busy():
		return false
	if _shown and _card.get_rect().has_point(point):
		return true
	var open: Array = step.press.duplicate() if _shown else []
	if main.screen and main.screen.pause_button():
		open.append(main.screen.pause_button())
	return not open.any(func(c: Control) -> bool: return c.is_visible_in_tree() and c.get_global_rect().has_point(point))


## Whoever is in a hurry sees at once what is still moving into place, and is reminded of what to do.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if _shown:
			Juice.pop(_card, 0.02, 0.2)
		else:
			Juice.finish_all()
		accept_event()


## Returns true when the key is used up. An accept key does what the lesson asks for. The table keeps its own keys and asks
## allows() before each of them.
func key(event: InputEvent) -> bool:
	if not _shown:
		return true
	var accept: bool = event.is_action("ui_accept") or (event is InputEventJoypadButton and event.button_index == JOY_BUTTON_A)
	if step.ask == "":
		if accept:
			_next.pressed.emit()
		return true
	if main.screen_name == "table" and main.screen._score == null and not (accept and main.screen.picked < 0):
		return main.screen.key(event)
	var open: Array = step.press.filter(Coach.ready)
	var things := open.filter(func(c: Control) -> bool: return not c is BaseButton)
	if accept and not open.is_empty():
		if open[-1] is BaseButton:
			open[-1].pressed.emit()
		else:
			things[0].tapped.emit()
	elif things.size() > 1:
		var at: int = step.get("aim", -1)
		for way: Array in [["ui_down", 1], ["ui_right", 1], ["ui_up", -1], ["ui_left", -1]]:
			if event.is_action(way[0]):
				things[posmod(at + way[1], things.size()) if at >= 0 else (0 if way[1] > 0 else things.size() - 1)].tapped.emit()
				break
	return true
