extends Screen
## One near miss per run is forgiven, and it says so.

var _bell := Style.image(Style.texture("sprites/bell.png"))
var _bell_shadow := Style.image(Style.texture("sprites/bell_shadow.png"), Color(0, 0, 0, 0.6))
var _title := Style.fitted("On the house", 34, 24, Style.Face.SERIF_BOLD, Style.CREAM, HORIZONTAL_ALIGNMENT_CENTER)
var _text := Style.paragraph("", 16, Style.Face.SANS, Style.CREAM_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
var _goal := GoalBar.new()
var _rows: Array[FactorSheet.Row] = []
var _note := Style.fitted("", 23, 13, Style.Face.HAND, Style.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_CENTER)
var _go := GameButton.new("Thank them and go to the shop", GameButton.Look.PRIMARY)


func build() -> void:
	var s := App.run.s
	_text.text = "You needed %s and made %s. The kitchen covers the rest." % [Style.number(s.target), Style.number(s.total)]
	_goal.show_values(s.target, s.total, 0, "Short by", Style.number(s.target - s.total), false)
	_rows = [FactorSheet.Row.new("Happens", "once per run"), FactorSheet.Row.new("Pay and growth today", "none")]
	_note.text = Cook.pick(Cook.HOUSE, s)
	Juice.enable(_bell)
	for c: Control in [_bell_shadow, _bell, _title, _text, _goal, _note, _go]:
		add_child(c)
	for r in _rows:
		add_child(r)
	_go.pressed.connect(_leave)


func arrange() -> void:
	var w := minf(area.size.x, 460.0)
	var x := area.position.x + (area.size.x - w) / 2.0
	var bell := minf(area.size.y * 0.24, 190.0)
	var block := bell + 14.0 + 48.0 + 54.0 + 46.0 + 76.0 + 44.0 + 54.0 + 40.0
	var y := area.position.y + maxf((area.size.y - block) / 2.0, 0.0)
	put(_bell, x, y, w, bell)
	put(_bell_shadow, x + 8.0, y + 10.0, w, bell)
	y += bell + 14.0
	put(_title, x, y, w, 46)
	y += 50.0
	put(_text, x + 10.0, y, w - 20.0, 48)
	y += 58.0
	put(_goal, x, y, w, 40)
	y += 50.0
	for r in _rows:
		put(r, x, y, w, 34)
		y += 36.0
	put(_note, x, y + 4.0, w, 34)
	y += 52.0
	put(_go, x, y, w, 54)


func enter() -> void:
	Sfx.play("on_the_house", 0.0, 1.0, 0.1)
	Haptics.tap(Haptics.Tap.SUCCESS)
	_bell.offset_transform_pivot_ratio = Vector2(0.5, 1.0)
	if not Juice.calm():
		var ring := func(k: float) -> void: _bell.offset_transform_rotation = 0.1 * sin(k * 40.0) * pow(1.0 - k, 2.0)
		Juice.tween(self).tween_method(ring, 0.0, 1.0, 0.9)
	Juice.arrive(_note, Vector2(0, 8), 0.7, 0.4)


func _leave() -> void:
	App.run.proceed()
	main.follow_run()


func back() -> void:
	main.open_sheet(PauseSheet.new())


func key(event: InputEvent) -> bool:
	if event.is_action("ui_accept"):
		_leave()
		return true
	return false
