extends Screen
## The last cookie is blank: write your own.

const WALL_INK := Color("3b190c")  # dark ink on the sunlit wall

static var draft := ""  # survives a change of orientation or text size

var s: RunState
var _art: SceneArt
var _title := Style.label("Your own\nfuture", 50, Style.Face.SERIF_BOLD, WALL_INK)
var _line := Style.paragraph("Twelve days. Fate has nothing left to say.", 17, Style.Face.BOLD, WALL_INK)
var _paper := Paper.new()
var _prompt := Style.label("Write your fortune", 14, Style.Face.SANS, Style.INK_SOFT)
var _edit := LineEdit.new()
var _count := Style.label("", 12, Style.Face.SANS, Style.INK_SOFT, HORIZONTAL_ALIGNMENT_RIGHT)
var _facts: Array[Control] = []
var _finish := GameButton.new("Finish", GameButton.Look.PRIMARY)
var _built_wide := false


func mood() -> String:
	return "breakfast"


func build() -> void:
	s = App.run.s
	_make_art()
	_title.add_theme_constant_override("line_spacing", -10)
	_edit.max_length = 60
	_edit.placeholder_text = "Good things come to…"
	SeedSheet.dress(_edit, 23)
	_edit.add_theme_font_override("font", Style.font(Style.Face.HAND))
	_edit.add_theme_color_override("font_color", Color("2b3f6b"))
	_edit.add_theme_color_override("font_placeholder_color", Color(Style.INK_SOFT, 0.45))
	_edit.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	_edit.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_edit.text = draft
	_edit.text_changed.connect(func(_t: String) -> void:
		draft = _edit.text
		Sfx.play("pen", -10.0, randf_range(0.95, 1.08))
		_count.text = "%d / 60" % _edit.text.length())
	_edit.text_submitted.connect(func(_t: String) -> void: _edit.release_focus())
	_count.text = "%d / 60" % draft.length()
	var hottest := s.hottest_number()
	var box: GDScript = load("res://src/screens/dawn_screen.gd")
	_facts = [box.FactBox.new("Best meal", Style.number(s.best_meal)), box.FactBox.new("Lucky Breaks", str(s.lucky_breaks)), box.FactBox.new("Hottest", "%d · Heat %d" % [hottest, s.heat[hottest]])]
	for c: Control in [_title, _line, _paper, _finish]:
		add_child(c)
	for f in _facts:
		add_child(f)
	for c: Control in [_prompt, _edit, _count]:
		_paper.add_child(c)
	_finish.pressed.connect(_done)


func _make_art() -> void:
	if _art:
		_art.queue_free()
	_built_wide = wide
	_art = SceneArt.new("victory_landscape.jpg" if wide else "victory_portrait.jpg")
	_art.focus = Vector2(0.6, 0.5) if wide else Vector2(0.5, 0.5)
	_art.fade(0.0, 0.0, 0.3 if not wide else 0.0)
	add_child(_art)
	move_child(_art, 0)


func arrange() -> void:
	if wide != _built_wide:
		_make_art()
	_art.position = Vector2.ZERO
	_art.size = size
	var keyboard := 0.0
	if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		keyboard = DisplayServer.virtual_keyboard_get_height() * units_per_pixel()
	var x := area.position.x + 6.0
	var w := area.size.x - 12.0
	var bottom := area.end.y
	if wide:
		x = area.position.x + 40.0
		w = 420.0
		var y := (size.y - 470.0) / 2.0
		put(_title, x, y, 600, 140)
		put(_line, x, y + 146.0, 600, 26)
		bottom = y + 470.0
	else:
		put(_title, x + 4.0, area.position.y + 14.0, w, 126)
		put(_line, x + 4.0, area.position.y + 146.0, w * 0.62, 48)
	put(_finish, x, bottom - 54.0, w, 54)
	var fw := (w - 16.0) / 3.0
	for i in 3:
		put(_facts[i], x + i * (fw + 8.0), bottom - 54.0 - 12.0 - 58.0, fw, 58)
	var paper_y := bottom - 54.0 - 12.0 - 58.0 - 12.0 - 88.0
	if keyboard > 0.0:
		paper_y = minf(paper_y, size.y - keyboard - 100.0)
	put(_paper, x, paper_y, w, 88)
	put(_prompt, 16, 9, w - 32, 22)
	put(_count, 16, 9, w - 32, 22)
	put(_edit, 10, 32, w - 20, 46)


func units_per_pixel() -> float:
	return size.y / maxf(float(DisplayServer.window_get_size().y), 1.0)


func _process(_delta: float) -> void:
	if _edit.has_focus() and OS.has_feature("mobile"):
		arrange()


func enter() -> void:
	_finish.disabled = true  # it sits where the last button was, so wait until it can be seen
	get_tree().create_timer(1.9).timeout.connect(func() -> void: _finish.disabled = false)
	Sfx.music("dawn")
	Sfx.play("run_won", 0.0, 1.0, 0.1)
	Sfx.set_beds({"amb_dawn": 0.0})
	Haptics.swell(1.6)
	Juice.arrive(_title, Vector2(0, 18), 0.3, 0.9)
	Juice.arrive(_line, Vector2(0, 10), 0.8, 0.7)
	Juice.arrive(_paper, Vector2(0, 26), 1.2, 0.5)
	for i in 3:
		Juice.arrive(_facts[i], Vector2(0, 16), 1.4 + i * 0.08, 0.4)
	Juice.arrive(_finish, Vector2(0, 16), 1.7, 0.4)


func _done() -> void:
	if _edit.text.strip_edges() == "":
		main.open_sheet(ConfirmSheet.new("Leave it blank?", "This slip is yours to write, and it only comes once per win.", "Leave it blank", _leave, "Keep writing"))
	else:
		App.run.write_fortune(_edit.text)
		Sfx.play("stamp")
		_leave()


func _leave() -> void:
	draft = ""
	App.finish()
	main.show_screen("title")
