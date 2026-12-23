extends Screen
## Cracking a sealed cookie: the second-best moment in the game. Three slips, keep one.

var run: RunController
var s: RunState
var _bar := TopBar.new("", false)
var _cookie: BigCookie
var _hint := Style.label("Hold to crack, or drag across it", 16, Style.Face.SANS, Style.CREAM_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
var _title := Style.fitted("Keep one", 28, 20, Style.Face.SERIF_BOLD)
var _slips: Array[FortuneSlip] = []
var _owned: Array[FortuneSlip] = []
var _leave := GameButton.new("Leave all three", GameButton.Look.DARK)
var _keep := GameButton.new("Keep it", GameButton.Look.PRIMARY, " ")
var _chosen := -1


func mood() -> String:
	return "night"


func build() -> void:
	run = App.run
	s = run.s
	_bar.set_title("%s cookie" % Content.RARITY_NAMES[s.slips_rarity])
	_bar.add_pill(Pill.new(Style.money(s.cash), Style.GOLD, Color("2a1409"), 15.0))
	_cookie = BigCookie.new(s.slips_rarity)
	_cookie.broken.connect(_reveal)
	for c: Control in [_bar, _cookie, _hint, _title, _leave, _keep]:
		add_child(c)
	for i in s.slips.size():
		var f := FortuneSlip.new(FortuneSlip.Mode.LARGE)
		f.show_rarity = true
		f.show_fortune(s.slips[i])
		f.tapped.connect(_choose.bind(i))
		_slips.append(f)
		add_child(f)
	for i in s.fortunes.size():
		var f := FortuneSlip.new(FortuneSlip.Mode.SMALL)
		f.show_fortune(s.fortunes[i])
		f.tapped.connect(func() -> void: main.open_sheet(FortuneSheet.new(s.fortunes[i], i)))
		_owned.append(f)
		add_child(f)
	_leave.pressed.connect(func() -> void:
		run.leave_slips()
		main.follow_run())
	_keep.pressed.connect(_take)
	_show_slips(false)


func _show_slips(on: bool) -> void:
	for c: Control in [_title, _leave, _keep]:
		c.visible = on
	for f in _slips:
		f.visible = on
	_hint.visible = not on
	_refresh()


func _refresh() -> void:
	_keep.disabled = _chosen < 0
	var full := s.fortunes.size() >= Content.SLOTS
	_keep.set_text_pair("Replace…" if full else "Keep it", "you already hold five" if full else "fortune %d of %d" % [s.fortunes.size() + 1, Content.SLOTS])


func _reveal() -> void:
	var was := _cookie.get_global_rect()
	_show_slips(true)
	arrange()
	Juice.fly_from(_cookie, was, 0.34)
	Sfx.play_any("slip_slide", 3)
	for i in _slips.size():
		Juice.fly_from(_slips[i], Rect2(_cookie.global_position + _cookie.size * Vector2(0.35, 0.25), Vector2(_cookie.size.x * 0.3, 20)), 0.4, i * 0.08, 30.0)
		Sfx.play("slip_land", -6.0, 1.0 + i * 0.06, 0.32 + i * 0.08)
	Juice.arrive(_title, Vector2(0, 10), 0.1, 0.3)
	Juice.arrive(_leave, Vector2(0, 16), 0.4, 0.3)
	Juice.arrive(_keep, Vector2(0, 16), 0.45, 0.3)


func keep() -> Dictionary:
	return {"open": _cookie.is_broken, "chosen": _chosen}


func restore(kept: Dictionary) -> void:
	if kept.open:
		_cookie.show_open()
		_show_slips(true)
		_mark(kept.chosen)
		arrange()


func _mark(i: int) -> void:
	_chosen = i
	for k in _slips.size():
		_slips[k].ring = Style.GOLD if k == i else Color.TRANSPARENT
		_slips[k].lift = 0.6 if k == i else 0.0
	_refresh()


func _choose(i: int) -> void:
	Juice.finish_all()
	if _chosen == i:
		Sfx.play("deselect")
		_mark(-1)
		return
	_mark(i)
	Haptics.tap(Haptics.Tap.SELECT)
	Sfx.play("slip_land")
	Juice.pop(_slips[i], 0.025, 0.24)


func _take() -> void:
	if _chosen < 0:
		return
	if s.fortunes.size() >= Content.SLOTS:
		main.open_sheet(ReplaceSheet.new(s.slips[_chosen], main.reply("_install")))
	else:
		_install(-1)


func _install(slot: int) -> void:
	if run.take_slip(_chosen, slot):
		Sfx.play("stamp")
		Haptics.tap(Haptics.Tap.SUCCESS)
		main.follow_run()


func arrange() -> void:
	var x := area.position.x
	var w := area.size.x
	var y := area.position.y
	var open := _cookie.is_broken
	if wide:
		w = minf(w, 1080.0)
		x += (area.size.x - w) / 2.0
		put(_bar, x, y, w, 34)
		y += 40.0
		var below := 50.0 + 152.0 + 60.0
		var h := area.size.y * 0.62
		if open:
			h = clampf(area.size.y - 40.0 - below - 60.0, area.size.y * 0.4, area.size.y * 0.52)
			y += maxf((area.size.y - 40.0 - below - h) / 2.0 - 12.0, 0.0)
		put(_cookie, x, y, w, h)
		put(_hint, x, y + h + 6.0, w, 28)
		y += h
		put(_title, x, y, w, 40)
		y += 50.0
		var cw := (w - 40.0) / 3.0
		for i in _slips.size():
			put(_slips[i], x + i * (cw + 20.0), y, cw, 130)
		put(_leave, x, y + 152.0, 220, 56)
		put(_keep, x + w - 280.0, y + 152.0, 280, 56)
		for i in _owned.size():
			put(_owned[i], x + 240.0 + i * 108.0, y + 150.0, 98, 60)
			_owned[i].visible = open and w > 1060.0
		return
	put(_bar, x, y, w, 32)
	y += 36.0
	var bottom := area.end.y - 54.0
	put(_leave, x, bottom, w * 0.4, 54)
	put(_keep, x + w * 0.4 + 10.0, bottom, w * 0.6 - 10.0, 54)
	var heights := 0.0
	for f in _slips:
		heights += f.natural_height(w) + 6.0 + 10.0
	var owned_h := 60.0 + 12.0
	var room := bottom - y - 44.0 - heights - owned_h - 10.0
	var h := clampf(room, 130.0, 300.0) if open else area.size.y * 0.62
	put(_cookie, x, y, w, h)
	put(_hint, x, y + h + 4.0, w, 28)
	y += h + 6.0
	put(_title, x, y, w, 40)
	y += 44.0
	for f in _slips:
		var fh := f.natural_height(w) + 6.0
		put(f, x, y, w, fh)
		y += fh + 10.0
	var cell := (w - 24.0) / 5.0
	for i in _owned.size():
		put(_owned[i], x + i * (cell + 6.0), bottom - owned_h, cell, 60.0)
		_owned[i].visible = y < bottom - owned_h or not open


func enter() -> void:
	Juice.arrive(_cookie, Vector2(0, 40), 0.0, 0.4)
	Juice.arrive(_hint, Vector2(0, 8), 0.4, 0.4)


func hush(on: bool) -> void:
	_title.modulate.a = 0.0 if on else 1.0


func back() -> void:
	main.open_sheet(PauseSheet.new())


func key(event: InputEvent) -> bool:
	if event is InputEventKey and event.keycode >= KEY_1 and event.keycode <= KEY_3 and _cookie.is_broken:
		if event.keycode - KEY_1 < _slips.size():
			_choose(event.keycode - KEY_1)
		return true
	if event.is_action("ui_accept"):
		if not _cookie.is_broken:
			_cookie.snap()
		else:
			_take()
		return true
	return false
