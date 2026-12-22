class_name Main
extends Control
## The app shell: picks the portrait or landscape design, keeps everything inside the safe area, and moves between screens.

const PORTRAIT := Vector2(390, 760)
const LANDSCAPE := Vector2(1180, 740)
const MARGIN := 16.0
const MAX_COLUMN := 440.0
const MAX_WIDE := 1460.0

const SCREENS := {
	"title": "res://src/screens/title_screen.gd",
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
	"credits": "res://src/screens/credits_screen.gd",
}

var wide := false
var units := PORTRAIT
var area := Rect2()
var safe_px := Rect2()  # screenshots set this to imitate a phone
var backdrop: Backdrop
var screen: Screen
var screen_name := ""
var sheet: Sheet
var _holder := Control.new()
var _sheets := Control.new()
var _curtain := ColorRect.new()
var _curtain_material := ShaderMaterial.new()
var _moving := false


func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	backdrop = Backdrop.new()
	_curtain_material.shader = load("res://shaders/curtain.gdshader")
	_curtain.material = _curtain_material
	_curtain.mouse_filter = MOUSE_FILTER_IGNORE
	_curtain.visible = false
	for layer: Control in [_holder, _sheets]:
		layer.mouse_filter = MOUSE_FILTER_IGNORE
	for layer: Control in [backdrop, _holder, _sheets, _curtain]:
		add_child(layer)
	get_viewport().size_changed.connect(_relayout)
	App.settings.changed.connect(_on_setting)
	get_tree().set_auto_accept_quit(true)
	_relayout()
	if not App.persist:
		return  # a screenshot script drives from here
	show_screen("title")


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
		close_sheet(true)
		_rebuild.call_deferred()  # the other orientation is another design, not a stretched one
		return
	if screen:
		_fit(screen)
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


func _on_setting(key: String) -> void:
	if key in ["text_size", "high_contrast", "left_handed", "reduce_motion"]:
		_rebuild.call_deferred()


## Text size and contrast change every label, so make the screen again in place.
func _rebuild() -> void:
	if screen_name != "":
		_swap(screen_name, false)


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
	_moving = true
	Sfx.play("whoosh_soft", -8.0)
	_curtain.visible = true
	_curtain.mouse_filter = MOUSE_FILTER_STOP
	await _draw_curtain(0.0, 1.0, 0.16)
	_swap(target, true)
	await _draw_curtain(1.0, 0.0, 0.26)
	_curtain.visible = false
	_curtain.mouse_filter = MOUSE_FILTER_IGNORE
	_moving = false


func follow_run() -> void:
	show_screen(route())


func _swap(target: String, animate: bool) -> void:
	Juice.finish_all()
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
	var day := App.run.s.day if App.run else 1
	backdrop.set_mood(screen.mood(), day)
	if animate:
		screen.enter()


func _draw_curtain(from: float, to: float, seconds: float) -> void:
	_curtain_material.set_shader_parameter("k", from)
	var t := Juice.tween(self)
	t.tween_property(_curtain_material, "shader_parameter/k", to, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN if to > from else Tween.EASE_OUT)
	await t.finished
	await get_tree().process_frame  # leave the tween's own step before anything finishes other tweens


# --- Sheets -----------------------------------------------------------------------------------------------------------

func open_sheet(next: Sheet) -> void:
	close_sheet(true)
	sheet = next
	sheet.main = self
	_sheets.add_child(sheet)
	sheet.open()


func close_sheet(at_once := false) -> void:
	if sheet == null:
		return
	var old := sheet
	sheet = null
	old.close(at_once)


# --- Input ------------------------------------------------------------------------------------------------------------

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_go_back()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo() or _moving:
		return
	if event.is_action("ui_cancel"):
		get_viewport().set_input_as_handled()
		_go_back()
	elif sheet:
		if sheet.key(event):
			get_viewport().set_input_as_handled()
	elif screen and screen.key(event):
		get_viewport().set_input_as_handled()


func _go_back() -> void:
	if sheet:
		if sheet.dismissable:
			Sfx.play("deselect")
			close_sheet()
	elif screen and not _moving:
		screen.back()
