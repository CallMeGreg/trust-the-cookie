extends Screen
## New run, step two: one free Common fortune sets an early direction.

var _bar := TopBar.new("New run")
var _title := Style.label("Take one fortune", 28, Style.Face.SERIF_BOLD)
var _ticket_label := Style.label("Your ticket", 13, Style.Face.BOLD, Style.CREAM_SOFT)
var _ticket := TicketStrip.new()
var _slips: Array[FortuneSlip] = []
var _go := GameButton.new("Start day 1", GameButton.Look.PRIMARY)
var _fortunes: Array = []
var _chosen := -1


func build() -> void:
	var c := TicketScreenChoice
	if c.seed_text == "":
		c.seed_text = App.new_seed()
	var offer := RunController.offer(c.seed_text)
	_fortunes = offer.fortunes
	var preview := RunState.new()
	preview.ticket.assign(offer.tickets[c.shape])
	for n in preview.ticket:
		preview.heat[n] = Content.START_HEAT
	_ticket.show_ticket(preview, [], false)
	_bar.add_pill(Pill.new("2 of 2", Color(0.05, 0.015, 0.01, 0.6), Style.CREAM_SOFT, 13.0, Style.HAIRLINE))
	_bar.went_back.connect(back)
	for ctl: Control in [_bar, _title, _ticket_label, _ticket, _go]:
		add_child(ctl)
	for i in 3:
		var f := FortuneSlip.new(FortuneSlip.Mode.LARGE)
		f.show_rarity = true
		f.show_fortune(_fortunes[i])
		f.tapped.connect(_choose.bind(i))
		_slips.append(f)
		add_child(f)
	_go.disabled = true
	_go.pressed.connect(_start)


func keep() -> Dictionary:
	return {"chosen": _chosen}


func restore(kept: Dictionary) -> void:
	_mark(kept.chosen)


func _mark(i: int) -> void:
	_chosen = i
	_go.disabled = i < 0
	for k in 3:
		_slips[k].ring = Style.GOLD if k == i else Color.TRANSPARENT
		_slips[k].lift = 0.6 if k == i else 0.0


func _choose(i: int) -> void:
	if _chosen == i:
		Sfx.play("deselect")
		_mark(-1)
		return
	_mark(i)
	Haptics.tap(Haptics.Tap.SELECT)
	Sfx.play("slip_land")
	Juice.pop(_slips[i], 0.025, 0.24)


func _start() -> void:
	if _chosen < 0:
		return
	var c := TicketScreenChoice
	App.start(RunController.begin(c.seed_text, c.seat, c.shape, _fortunes[_chosen]))
	load("res://src/screens/ticket_screen.gd").seed_text = ""
	main.follow_run()


func arrange() -> void:
	var x := area.position.x
	var w := area.size.x
	var y := area.position.y
	if wide:
		w = minf(w, 1120.0)
		x += (area.size.x - w) / 2.0
		y += maxf((area.size.y - 520.0) / 2.0 - 20.0, 0.0)
	put(_bar, x, y, w, 34)
	y += 34.0 + (12.0 if not wide else 34.0)
	put(_title, x, y, w, 40)
	y += 40.0 + 10.0
	put(_ticket_label, x, y, w, 20)
	y += 22.0
	put(_ticket, x, y, w if not wide else 520.0, 60.0 if not wide else 72.0)
	y += (60.0 if not wide else 72.0) + 20.0
	if wide:
		var cw := (w - 40.0) / 3.0
		for i in 3:
			put(_slips[i], x + i * (cw + 20.0), y, cw, 150)
		put(_go, x + w - 250.0, y + 182.0, 250, 54)
		return
	for i in 3:
		var h := _slips[i].natural_height(w) + 6.0
		put(_slips[i], x, y, w, h)
		y += h + 12.0
	put(_go, x, area.end.y - 54.0, w, 54)


func enter() -> void:
	for i in 3:
		Juice.arrive(_slips[i], Vector2(40, 0), 0.05 + i * 0.07, 0.34)
	Sfx.play_any("slip_slide", 3, -3.0)


func back() -> void:
	main.show_screen("ticket")


func key(event: InputEvent) -> bool:
	if event is InputEventKey and event.keycode >= KEY_1 and event.keycode <= KEY_3:
		_choose(event.keycode - KEY_1)
		return true
	return false
