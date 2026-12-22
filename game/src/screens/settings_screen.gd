extends Screen
## Comfort first. Every option works mid-run.

static var from_title := true

var _bar := TopBar.new("Settings")
var _scroll := ScrollContainer.new()
var _body := VBoxContainer.new()
var _replay := GameButton.new("Replay the first day", GameButton.Look.DARK)
var _credits := GameButton.new("Credits", GameButton.Look.DARK)


func mood() -> String:
	return "night"


func build() -> void:
	_bar.went_back.connect(back)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	Style.dress_scroll(_scroll)
	_body.add_theme_constant_override("separation", 0)
	_body.size_flags_horizontal = SIZE_EXPAND_FILL
	_scroll.add_child(_body)
	for c: Control in [_bar, _scroll, _replay, _credits]:
		add_child(c)
	_add("Text size", "", Choice.new("text_size", ["A", "A+", "A++"]))
	_add("Speed", "Scoring and dealing", Choice.new("speed", ["Calm", "Normal", "Fast"]))
	_add("One-away hints", "List cookies that would complete a pattern", Toggle.new("hints"))
	_add("Reduce motion", "Fades instead of movement", Toggle.new("reduce_motion"))
	_add("High contrast", "", Toggle.new("high_contrast"))
	_add("Left-handed table", "Swaps the box and Send back", Toggle.new("left_handed"))
	if OS.has_feature("mobile"):
		_add("Haptics", "", Toggle.new("haptics"))
	_add("Sound", "", Slide.new("sound"))
	_add("Music", "", Slide.new("music"))
	if App.is_playtest():
		_body.add_child(_playtest_block())
	_replay.pressed.connect(_ask_replay)
	_credits.pressed.connect(main.show_screen.bind("credits"))


func _add(title: String, note: String, control: Control) -> void:
	_body.add_child(SettingRow.new(title, note, control))


func _playtest_block() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	var gap := Control.new()
	gap.custom_minimum_size.y = 10
	box.add_child(gap)
	box.add_child(Style.label("Playtest notes · only in Cookie Test", 14, Style.Face.BLACK, Style.GOLD_LIGHT))
	var words := Style.paragraph(App.playtest.summary() if App.playtest else "Not recording.", 14, Style.Face.SANS, Style.CREAM_SOFT)
	box.add_child(words)
	var copy := GameButton.new("Copy notes and this run", GameButton.Look.DARK)
	copy.pressed.connect(func() -> void:
		var text := words.text
		if App.run:
			text += "\n\nSeed %s, seat %d, day %d\n%s" % [App.run.s.seed_text, App.run.s.seat, App.run.s.day, JSON.stringify(App.run.s.to_dict())]
		DisplayServer.clipboard_set(text)
		copy.set_text_pair("Copied"))
	box.add_child(copy)
	return box


func arrange() -> void:
	var w := minf(area.size.x, 620.0)
	var x := area.position.x + (area.size.x - w) / 2.0
	var y := area.position.y
	put(_bar, x, y, w, 34)
	var bottom := area.end.y - 54.0
	put(_replay, x, bottom, (w - 10.0) * 0.58, 54)
	put(_credits, x + (w - 10.0) * 0.58 + 10.0, bottom, (w - 10.0) * 0.42, 54)
	put(_scroll, x, y + 46.0, w, bottom - y - 58.0)
	_body.custom_minimum_size.x = w - 10.0


func keep() -> Dictionary:
	return {"scroll": _scroll.scroll_vertical}


func restore(kept: Dictionary) -> void:
	scroll_to(_scroll, kept.scroll)


func _ask_replay() -> void:
	if App.has_run():
		main.open_sheet(ConfirmSheet.new("Replay the first day?", "This starts a guided run. Your run on Day %d will be lost." % App.run.s.day, "Start over", main.replay_first_day, "Keep it"))
	else:
		main.replay_first_day()


func back() -> void:
	if App.has_run() and not from_title:
		main.follow_run()
	else:
		main.show_screen("title")


class SettingRow:
	extends Control
	var title: Label
	var note: Label
	var control: Control

	func _init(title_: String, note_: String, control_: Control) -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
		title = Style.label(title_, 16, Style.Face.BOLD)
		note = Style.fitted(note_, 13, 9, Style.Face.SANS, Style.CREAM_SOFT)
		control = control_
		control.accessibility_name = title_
		for c: Control in [title, note, control]:
			add_child(c)
		custom_minimum_size.y = maxf(58.0, Style.px(16) * 1.4 + (Style.px(13) * 1.4 if note_ != "" else 0.0) + 16.0)
		resized.connect(_place)

	func _place() -> void:
		var c := control.custom_minimum_size
		control.size = c
		control.position = Vector2(size.x - c.x, (size.y - c.y) / 2.0)
		note.visible = note.text != "" and size.x - c.x > 130.0  # large text and a wide control leave no room for it
		var th := Style.px(16) * 1.4
		var nh := Style.px(13) * 1.4 if note.visible else 0.0
		title.position = Vector2(0, (size.y - th - nh) / 2.0)
		title.size = Vector2(size.x - c.x - 10, th)
		note.position = Vector2(0, title.position.y + th)
		note.size = Vector2(size.x - c.x - 10, nh)

	func _draw() -> void:
		draw_line(Vector2(0, size.y - 0.5), Vector2(size.x, size.y - 0.5), Color(Style.GOLD, 0.18), 1.0)


class Choice:
	extends Control
	var key := ""
	var items: Array = []
	var _press := Vector2.INF

	func _init(key_: String, items_: Array) -> void:
		key = key_
		items = items_
		mouse_filter = MOUSE_FILTER_PASS
		focus_mode = FOCUS_ALL
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)
		var w := 0.0
		for i: String in items:
			w = maxf(w, Draw.width(i, Style.px(14), Style.Face.BLACK) + 26.0)
		custom_minimum_size = Vector2(w * items.size(), 44)

	func _draw() -> void:
		var r := Rect2(0, 4, size.x, size.y - 8)
		draw_style_box(Style.box(Style.PANEL, Color(Style.GOLD, 0.45), 1.0, 9.0), r)
		var w := size.x / items.size()
		for i in items.size():
			var on: bool = App.settings.values[key] == i
			if on:
				draw_style_box(Style.box(Style.GOLD, Color.TRANSPARENT, 0.0, 8.0), Rect2(i * w + 2, 6, w - 4, size.y - 12))
			Draw.text(self, Vector2((i + 0.5) * w, size.y / 2.0), items[i], Style.px(14), Style.Face.BLACK if on else Style.Face.SANS, Color("2a1409") if on else Style.CREAM)
		if has_focus(true):
			draw_style_box(GameButton.focus_ring(), r)

	func _gui_input(event: InputEvent) -> void:
		var i := -1
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			_press = event.global_position
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and _press.distance_to(event.global_position) < 12.0:
			i = clampi(int(event.position.x / (size.x / items.size())), 0, items.size() - 1)
		elif event.is_action_pressed("ui_accept"):
			i = (App.settings.values[key] + 1) % items.size()
		if i >= 0:
			Haptics.tap(Haptics.Tap.SELECT)
			Sfx.play("tap")
			App.settings.set_value(key, i)
			queue_redraw()
			accept_event()


class Toggle:
	extends Control
	var key := ""
	var _k := 0.0
	var _press := Vector2.INF

	func _init(key_: String) -> void:
		key = key_
		mouse_filter = MOUSE_FILTER_PASS
		focus_mode = FOCUS_ALL
		custom_minimum_size = Vector2(56, 44)
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)
		_k = 1.0 if App.settings.values[key] else 0.0

	func _draw() -> void:
		var r := Rect2(2, 7, 52, 30)
		var on := Color("8d2639")
		draw_style_box(Style.box(Style.PANEL.lerp(on, _k), Color(Style.GOLD, 0.45 + 0.4 * _k), 1.2, 15.0), r)
		if has_focus(true):
			draw_style_box(GameButton.focus_ring(), r)
		draw_circle(Vector2(lerpf(17, 39, _k), 22), 11.0, Style.CREAM_SOFT.lerp(Style.CREAM, _k), true, -1.0, true)

	func _gui_input(event: InputEvent) -> void:
		var tapped := event.is_action_pressed("ui_accept")
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_press = event.global_position
			else:
				tapped = _press.distance_to(event.global_position) < 12.0
		if tapped:
			var on: bool = not App.settings.values[key]
			App.settings.set_value(key, on)
			Haptics.tap(Haptics.Tap.LIGHT)
			Sfx.play("button")
			create_tween().tween_method(func(v: float) -> void: _k = v; queue_redraw(), _k, 1.0 if on else 0.0, 0.14)
			accept_event()


class Slide:
	extends HSlider
	var key := ""

	func _init(key_: String) -> void:
		key = key_
		custom_minimum_size = Vector2(160, 44)
		min_value = 0.0
		max_value = 1.0
		step = 0.05
		value = App.settings.values[key]
		var groove := Style.box(Color(0.05, 0.015, 0.01, 0.8), Color(Style.GOLD, 0.4), 1.0, 5.0)
		groove.content_margin_top = 5
		groove.content_margin_bottom = 5
		add_theme_stylebox_override("slider", groove)
		var fill := Style.box(Style.GOLD, Color.TRANSPARENT, 0.0, 5.0)
		fill.content_margin_top = 5
		fill.content_margin_bottom = 5
		add_theme_stylebox_override("grabber_area", fill)
		add_theme_stylebox_override("grabber_area_highlight", fill)
		var knob := GradientTexture2D.new()
		knob.width = 48
		knob.height = 48
		knob.fill = GradientTexture2D.FILL_RADIAL
		knob.fill_from = Vector2(0.5, 0.5)
		knob.fill_to = Vector2(1.0, 0.5)
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.44, 0.5])
		g.colors = PackedColorArray([Style.CREAM, Style.CREAM, Color(Style.CREAM, 0.0)])
		knob.gradient = g
		for n: String in ["grabber", "grabber_highlight", "grabber_disabled"]:
			add_theme_icon_override(n, knob)
		value_changed.connect(func(v: float) -> void:
			App.settings.set_value(key, v)
			if key == "sound":
				Sfx.play("tap"))
