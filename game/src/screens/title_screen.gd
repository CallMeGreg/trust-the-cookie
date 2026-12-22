extends Screen
## Get back into a run in one tap.

var _art: SceneArt
var _logo := Style.label("", 58, Style.Face.SERIF_BOLD, Color("fff3dc"))
var _kind := Style.label("A NUMBER-BUILDING ROGUELIKE", 11.5, Style.Face.BOLD, Style.GOLD)
var _line := Style.label("Crack one. Box one. Leave the rest.", 16, Style.Face.ITALIC, Style.CREAM)
var _buttons: Array[GameButton] = []
var _version := Style.label("", 11.5, Style.Face.SANS, Color(Style.CREAM_SOFT, 0.7), HORIZONTAL_ALIGNMENT_CENTER)
var _built_wide := false


func mood() -> String:
	return "night"


func build() -> void:
	_make_art()
	_logo.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
	_logo.add_theme_constant_override("shadow_offset_y", 3)
	_logo.add_theme_constant_override("line_spacing", -12)
	var spaced := FontVariation.new()
	spaced.base_font = Style.font(Style.Face.BOLD)
	spaced.spacing_glyph = 2
	_kind.add_theme_font_override("font", spaced)
	for l: Label in [_kind, _line]:  # they can cross the box or the window
		l.add_theme_color_override("font_shadow_color", Color(0.05, 0.02, 0.01, 0.5))
		l.add_theme_constant_override("shadow_outline_size", 9)
		l.add_theme_constant_override("shadow_offset_x", 0)
		l.add_theme_constant_override("shadow_offset_y", 0)
	for c: Control in [_logo, _kind, _line, _version]:
		add_child(c)
	_version.text = "Cookie Test · v%s" % ProjectSettings.get_setting("application/config/version") if App.is_playtest() else ""
	if App.has_run():
		var s := App.run.s
		var where := "Day %d · %s" % [s.day, Content.MEAL_NAMES[s.meal_index]]
		if s.phase in [RunState.Phase.SHOP, RunState.Phase.SLIPS]:
			where = "Day %d · Shop" % s.day
		_add("Continue", GameButton.Look.PRIMARY, where, main.follow_run)
		_add("New run", GameButton.Look.DARK, "", _ask_new_run)
	elif not App.profile.taught:
		_add("Take a seat", GameButton.Look.PRIMARY, "", _first_run)
	else:
		_add("New run", GameButton.Look.PRIMARY, "", main.show_screen.bind("ticket"))
	_add("Journal", GameButton.Look.DARK, "", main.show_screen.bind("journal"))
	_add("Settings", GameButton.Look.DARK, "", func() -> void:
		load(Main.SCREENS.settings).from_title = true
		main.show_screen("settings"))


func _add(text: String, look: GameButton.Look, sub: String, action: Callable) -> void:
	var b := GameButton.new(text, look, sub)
	b.pressed.connect(action)
	_buttons.append(b)
	add_child(b)


func _make_art() -> void:
	if _art:
		_art.queue_free()
	_built_wide = wide
	if wide:
		_art = SceneArt.new("title_landscape.jpg")
		_art.focus = Vector2(0.6, 0.5)
		_art.rainy_window(Vector4(0.72, 0.0, 0.28, 0.3))
		_art.glow_at(Vector4(0.655, 0.565, 0.11, 0.15), 0.22)
		_art.fade(0.25, 0.0, 0.0)
	else:
		_art = SceneArt.new("title_portrait.jpg")
		_art.focus = Vector2(0.5, 0.52)
		_art.rainy_window(Vector4(0.67, 0.25, 0.33, 0.185))
		_art.glow_at(Vector4(0.44, 0.56, 0.19, 0.08), 0.22)
		_art.fade(0.0, 0.35, 0.6)
	add_child(_art)
	move_child(_art, 0)


func arrange() -> void:
	if wide != _built_wide:
		_make_art()
	var squat := clampf((size.x / size.y - 0.47) / 0.22, 0.0, 1.0)  # 0 on a tall phone, 1 on an upright tablet
	if not wide:  # less of the painting's height fits, so keep the cookie clear of the buttons
		_art.focus.y = lerpf(0.52, 0.76, squat)
		_art.fade(0.0, lerpf(0.35, 0.75, squat), 0.6)
	_art.position = Vector2.ZERO
	_art.size = size
	var h := 54.0
	if wide:
		var x := area.position.x + 40.0
		var w := 330.0
		_logo.text = "Trust the\nCookie"
		_logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_logo.add_theme_font_size_override("font_size", 84)
		_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_kind.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var block := 190.0 + 34.0 + 56.0 + _buttons.size() * (h + 10.0)
		var y := (size.y - block) / 2.0
		put(_logo, x, y, 600, 190)
		put(_kind, x + 4, y + 206, 500, 20)
		put(_line, x + 4, y + 230, 500, 26)
		y += 190.0 + 94.0
		for b in _buttons:
			put(b, x, y, w, h)
			y += h + 10.0
		put(_version, x, area.end.y - 20, w, 20)
		_version.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		return
	_logo.text = "Trust the\nCookie"
	_logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_logo.add_theme_font_size_override("font_size", 60)
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_kind.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var top := area.position.y + area.size.y * lerpf(0.075, 0.03, squat)
	put(_logo, 0, top, size.x, 140)
	put(_kind, 0, top + 152, size.x, 20)
	put(_line, 0, top + 175, size.x, 24)
	var x := area.position.x + 10.0
	var w := area.size.x - 20.0
	var y := area.end.y - h - 4.0
	if _version.text != "":
		put(_version, x, area.end.y - 16, w, 18)
		y -= 18.0
	var pair := _buttons.slice(-2)
	put(pair[0], x, y, (w - 10.0) / 2.0, h)
	put(pair[1], x + (w + 10.0) / 2.0, y, (w - 10.0) / 2.0, h)
	if squat > 0.7 and _buttons.size() == 4:
		y -= h + 10.0
		put(_buttons[0], x, y, (w - 10.0) / 2.0, h)
		put(_buttons[1], x + (w + 10.0) / 2.0, y, (w - 10.0) / 2.0, h)
		return
	for i in range(_buttons.size() - 3, -1, -1):
		y -= h + 10.0
		put(_buttons[i], x, y, w, h)


func enter() -> void:
	Sfx.music("title")
	Sfx.set_beds({"amb_rain_window": -3.0})
	Juice.arrive(_logo, Vector2(0, 14), 0.1, 0.7)
	Juice.arrive(_kind, Vector2(0, 8), 0.3, 0.5)
	Juice.arrive(_line, Vector2(0, 8), 0.4, 0.5)
	for i in _buttons.size():
		Juice.arrive(_buttons[i], Vector2(0, 16), 0.3 + i * 0.06, 0.4)


func _first_run() -> void:
	App.start(RunController.begin_lesson(App.new_seed()))
	main.follow_run()


func _ask_new_run() -> void:
	main.open_sheet(ConfirmSheet.new("Start a new run?", "Your run on Day %d will be lost." % App.run.s.day, "Start over", func() -> void:
		App.run.give_up()
		App.finish()
		main.show_screen("ticket" if App.profile.taught else "title"), "Keep it"))


## Android expects Back on the first screen to leave the app. The run is already saved.
func back() -> void:
	if OS.has_feature("android"):
		get_tree().quit()


func key(event: InputEvent) -> bool:
	if event.is_action("ui_accept") and get_viewport().gui_get_focus_owner() == null:
		_buttons[0].grab_focus()
		return true
	return false
