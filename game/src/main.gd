class_name Main
extends Control
## The app shell: picks the portrait or landscape design, keeps everything inside the safe area, and moves between screens.

const PORTRAIT := Vector2(390, 760)
const LANDSCAPE := Vector2(1180, 740)
const MARGIN := 16.0
const MAX_COLUMN := 440.0
const MAX_WIDE := 1460.0
const SLEEP_AFTER := 150.0  # seconds without a touch before the device may turn its screen off

## Neighbors in one flow cross-fade; anything bigger dims the lamp.
const NEAR := [["shop", "order"], ["shop", "slips"], ["ticket", "first_fortune"]]

const SCREENS := {
	"title": "res://src/screens/title_screen.gd",
	"how": "res://src/screens/how_screen.gd",
	"ticket": "res://src/screens/ticket_screen.gd",
	"first_fortune": "res://src/screens/first_fortune_screen.gd",
	"dawn": "res://src/screens/dawn_screen.gd",
	"table": "res://src/screens/table_screen.gd",
	"check": "res://src/screens/check_screen.gd",
	"house": "res://src/screens/house_screen.gd",
	"shop": "res://src/screens/shop_screen.gd",
	"slips": "res://src/screens/slips_screen.gd",
	"order": "res://src/screens/order_screen.gd",
	"over": "res://src/screens/over_screen.gd",
	"won": "res://src/screens/won_screen.gd",
	"journal": "res://src/screens/journal_screen.gd",
	"settings": "res://src/screens/settings_screen.gd",
}

var wide := false
var units := PORTRAIT
var area := Rect2()
var safe_px := Rect2()  # screenshots set this to imitate a phone
var backdrop: Backdrop
var dressing := Dressing.new()
var guide := Guide.new()
var screen: Screen
var screen_name := ""
var sheet: Sheet
var _holder := Control.new()
var _sheets := Control.new()
var _curtain := ColorRect.new()
var _curtain_material := ShaderMaterial.new()
var _moving := false
var _stale := false
var _untouched := 0.0
var _aside := {}  # the screen the settings were opened over, and what was chosen there
var _pushed := {}  # stick axis -> direction held


func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	Style.set_contrast(App.settings.values.high_contrast)
	_hold_phones_upright()
	mouse_filter = MOUSE_FILTER_IGNORE
	backdrop = Backdrop.new()
	_curtain_material.shader = load("res://shaders/curtain.gdshader")
	_curtain.material = _curtain_material
	_curtain.mouse_filter = MOUSE_FILTER_IGNORE
	_curtain.visible = false
	guide.main = self
	for layer: Control in [_holder, _sheets]:
		layer.mouse_filter = MOUSE_FILTER_IGNORE
	for layer: Control in [backdrop, dressing, _holder, guide, _sheets, _curtain]:
		add_child(layer)
	guide.z_index = 20  # a picked cookie rises above its neighbors, but not above these
	_sheets.z_index = 30
	_curtain.z_index = 40
	get_viewport().size_changed.connect(_relayout)
	App.settings.changed.connect(_on_setting)
	get_tree().set_auto_accept_quit(true)
	if OS.has_feature("ios"):
		add_child(StillFrames.new())
	_relayout()
	if not App.persist:
		return  # a screenshot script drives from here
	var finished := App.run != null and not App.has_run()
	show_screen(route() if finished else "title")  # a win or loss that was never looked at comes first


## Phones are held upright; tablets and desktops choose the layout from the window's shape.
## On iOS the app's Info.plist already says so (tools/build/ios.sh writes it).
func _hold_phones_upright() -> void:
	if not OS.has_feature("android"):
		return
	var px := DisplayServer.screen_get_size()
	var dp := mini(px.x, px.y) * 160.0 / maxf(DisplayServer.screen_get_dpi(), 1.0)
	DisplayServer.screen_set_orientation(DisplayServer.SCREEN_SENSOR if dp >= 600.0 else DisplayServer.SCREEN_PORTRAIT)


# --- Layout -----------------------------------------------------------------------------------------------------------

func _relayout() -> void:
	var view := get_viewport()
	var px := Vector2((view as Window).size) if view is Window else Vector2((view as SubViewport).size)
	if px.x < 1.0 or px.y < 1.0:
		return
	var turned := screen != null and wide != (px.x / px.y >= 1.08)
	wide = px.x / px.y >= 1.08
	var base := LANDSCAPE if wide else PORTRAIT
	var zoom := minf(px.x / base.x, px.y / base.y)
	units = px / zoom
	if view is Window:
		var window := view as Window
		if window.content_scale_size != Vector2i(base):
			window.content_scale_size = Vector2i(base)
	else:
		(view as SubViewport).size_2d_override = Vector2i(units.round())
		(view as SubViewport).size_2d_override_stretch = true
	var safe := _safe_area(px)
	var inner := Rect2(safe.position / zoom, safe.size / zoom)
	var side := MARGIN if not wide else 26.0
	var limit := MAX_COLUMN if not wide else MAX_WIDE
	var width := minf(inner.size.x - side * 2.0, limit)
	var top := maxf(inner.position.y, 10.0 if not wide else 16.0)
	var bottom := maxf(units.y - inner.end.y, 12.0 if not wide else 16.0)
	area = Rect2(inner.position.x + (inner.size.x - width) / 2.0, top, width, units.y - top - bottom)
	for layer: Control in [_holder, _sheets, _curtain]:
		layer.position = Vector2.ZERO
		layer.size = units
	_curtain_material.set_shader_parameter("aspect", units / minf(units.x, units.y))
	backdrop.arrange(units, wide)
	if turned:
		_rebuild.call_deferred()  # the other orientation is another design, not a stretched one
		return
	if screen:
		_fit(screen)
	guide.arrange()
	if sheet:
		sheet.arrange()


func _safe_area(px: Vector2) -> Rect2:
	var full := Rect2(Vector2.ZERO, px)
	if safe_px.has_area():
		return safe_px
	if not OS.has_feature("mobile"):
		return full
	var safe := Rect2(DisplayServer.get_display_safe_area())
	return safe.intersection(full) if safe.has_area() and safe.intersects(full) else full


func _fit(s: Screen) -> void:
	s.wide = wide
	s.area = area
	s.position = Vector2.ZERO
	s.size = units
	s.arrange()
	dressing.dress(screen_name, units, wide, area.size.y)


func _on_setting(key: String) -> void:
	if key == "high_contrast":
		Style.set_contrast(App.settings.values.high_contrast)
	if key in ["text_size", "high_contrast", "left_handed", "reduce_motion"]:
		_rebuild.call_deferred()


## Text size and contrast change every label, so make the screen again in place.
func _rebuild() -> void:
	if _moving:
		_stale = true  # the screen may be on its way out; look again when the curtain is up
	elif screen_name != "":
		_swap(screen_name, false, screen.keep())
		guide.arrange()
		if sheet:
			sheet.arrange()


# --- Screens ----------------------------------------------------------------------------------------------------------

## The screen that belongs to the current run's phase.
func route() -> String:
	if App.run == null:
		return "title"
	match App.run.s.phase:
		RunState.Phase.DAWN: return "dawn"
		RunState.Phase.CHECK: return "check"
		RunState.Phase.HOUSE: return "house"
		RunState.Phase.SHOP: return "shop"
		RunState.Phase.SLIPS: return "slips"
		RunState.Phase.OVER: return "over"
		RunState.Phase.WON: return "won"
	return "table"


func show_screen(target: String) -> void:
	if _moving:
		return
	close_sheet()
	if screen == null:
		_swap(target, true)
		return
	var kept := {}
	if target == "settings":
		_aside = {"name": screen_name, "kept": screen.keep()}
	else:
		if _aside.get("name", "") == target:
			kept = _aside.kept
		_aside = {}
	if NEAR.any(func(pair: Array) -> bool: return pair.has(target) and pair.has(screen_name) and target != screen_name):
		_cross_fade(target)
		return
	_moving = true
	_retire(screen)
	Sfx.play("whoosh_soft", -8.0)
	_curtain.visible = true
	_curtain.mouse_filter = MOUSE_FILTER_STOP
	await _draw_curtain(0.0, 1.0, 0.16)
	_swap(target, true, kept)
	await _draw_curtain(1.0, 0.0, 0.26)
	_curtain.visible = false
	_curtain.mouse_filter = MOUSE_FILTER_IGNORE
	_moving = false
	if _stale:
		_stale = false
		_rebuild()


func _cross_fade(target: String) -> void:
	Juice.finish_all()
	var old := screen
	screen = null
	_retire(old)
	_swap(target, true)
	_holder.move_child(old, -1)
	var t := old.create_tween()
	t.tween_property(old, "modulate:a", 0.0, 0.14)
	t.tween_callback(old.queue_free)


## A screen on its way out no longer listens, also not to keys and gamepads.
func _retire(old: Screen) -> void:
	old.mouse_behavior_recursive = MOUSE_BEHAVIOR_DISABLED
	old.focus_behavior_recursive = FOCUS_BEHAVIOR_DISABLED
	get_viewport().gui_release_focus()


func follow_run() -> void:
	show_screen(route())


func give_up() -> void:
	App.run.give_up()
	follow_run()


## Whoever has not been through the lessons yet gets the guided run, also after giving one up halfway.
func new_run() -> void:
	App.abandon()
	show_screen("ticket" if App.profile.taught else "how")


func _swap(target: String, animate: bool, kept := {}) -> void:
	Juice.finish_all()
	Taps.changed()
	if screen:
		_holder.remove_child(screen)
		screen.queue_free()
	screen_name = target
	screen = load(SCREENS[target]).new()
	screen.main = self
	screen.name = target
	_holder.add_child(screen)
	screen.wide = wide
	screen.area = area
	screen.build()
	_fit(screen)
	if not kept.is_empty():
		screen.restore(kept)
	var day := App.run.s.day if App.run else 1
	backdrop.set_mood(screen.mood(), day)
	if animate:
		screen.enter()


func _draw_curtain(from: float, to: float, seconds: float) -> void:
	_curtain_material.set_shader_parameter("k", from)
	_curtain_material.set_shader_parameter("plain", Juice.calm())
	var t := Juice.tween(self)
	t.tween_property(_curtain_material, "shader_parameter/k", to, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN if to > from else Tween.EASE_OUT)
	await t.finished
	await get_tree().process_frame  # leave the tween's own step before anything finishes other tweens


# --- Sheets -----------------------------------------------------------------------------------------------------------

func open_sheet(next: Sheet) -> void:
	close_sheet(true)
	Taps.changed()
	sheet = next
	sheet.main = self
	hold_focus(true)
	_sheets.add_child(sheet)
	sheet.open()


func close_sheet(at_once := false) -> void:
	if sheet == null:
		return
	var old := sheet
	sheet = null
	Taps.changed()
	hold_focus(false)
	old.close(at_once)


## Keys and pads must not reach the screen behind a sheet or a lesson.
func hold_focus(on: bool) -> void:
	get_viewport().gui_release_focus()
	_holder.focus_behavior_recursive = FOCUS_BEHAVIOR_DISABLED if on or sheet or guide.busy() else FOCUS_BEHAVIOR_INHERITED


## What a sheet calls when it is done. It reaches the screen that is there by then: turning the device makes a new one.
func reply(method: StringName) -> Callable:
	return func(...args: Array) -> void: screen.callv(method, args)


# --- Input ------------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	Taps.pass_time(delta)
	if _untouched < SLEEP_AFTER:
		_untouched += delta
		if _untouched >= SLEEP_AFTER:
			DisplayServer.screen_set_keep_on(false)


func _input(event: InputEvent) -> void:
	if event.is_pressed():
		if _untouched >= SLEEP_AFTER:
			DisplayServer.screen_set_keep_on(true)
		_untouched = 0.0
	if Taps.must_drop(event):
		get_viewport().set_input_as_handled()
	elif not event.is_pressed() and (event is InputEventMouseButton or event is InputEventScreenTouch):
		_forget_clicked.call_deferred()


## A clicked control keeps focus without showing it, and the next Enter would press it again.
func _forget_clicked() -> void:
	var c := get_viewport().gui_get_focus_owner()
	if c and not c is LineEdit and not c.has_focus(true):
		c.release_focus()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_go_back()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventJoypadMotion:
		_stick(event)
		return
	if not event.is_pressed() or event.is_echo() or _moving:
		return
	if event.is_action("ui_cancel"):
		get_viewport().set_input_as_handled()
		_go_back()
	elif guide.busy() and sheet == null:
		if guide.key(event):
			get_viewport().set_input_as_handled()
	elif _wants_focus(event):
		var target := Pad.first(sheet if sheet else screen)
		if target:
			target.grab_focus()
			get_viewport().set_input_as_handled()
	elif event.is_action("ui_accept") and get_viewport().gui_get_focus_owner() is BaseButton:
		pass  # the focused button presses itself on release
	elif sheet:
		if sheet.key(event):
			get_viewport().set_input_as_handled()
	elif screen and screen.key(event):
		get_viewport().set_input_as_handled()


## Turns a push of the left stick into one press of the direction pad.
func _stick(event: InputEventJoypadMotion) -> void:
	if event.axis != JOY_AXIS_LEFT_X and event.axis != JOY_AXIS_LEFT_Y:
		return
	var held: int = _pushed.get(event.axis, 0)
	var push := held
	if absf(event.axis_value) < 0.35:
		push = 0
	elif absf(event.axis_value) > 0.6:
		push = 1 if event.axis_value > 0.0 else -1
	if push == held:
		return
	_pushed[event.axis] = push
	if push == 0 or get_viewport().gui_get_focus_owner() != null:
		return  # focused controls already follow the stick
	var press := InputEventJoypadButton.new()
	press.pressed = true
	if event.axis == JOY_AXIS_LEFT_X:
		press.button_index = JOY_BUTTON_DPAD_RIGHT if push > 0 else JOY_BUTTON_DPAD_LEFT
	else:
		press.button_index = JOY_BUTTON_DPAD_DOWN if push > 0 else JOY_BUTTON_DPAD_UP
	_unhandled_input(press)


## A direction key or stick with nothing focused starts navigation. The table keeps its own controls.
func _wants_focus(event: InputEvent) -> bool:
	if get_viewport().gui_get_focus_owner() != null or (screen_name == "table" and sheet == null):
		return false
	return ["ui_up", "ui_down", "ui_left", "ui_right", "ui_focus_next"].any(func(a: String) -> bool: return event.is_action(a))


func _go_back() -> void:
	if sheet:
		if sheet.dismissable:
			Sfx.play("deselect")
			close_sheet()
	elif screen and not _moving:
		screen.back()
