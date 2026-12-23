extends Screen
## New run, step one: six lucky numbers and the kind of run you want.

static var seat := 1
static var seed_text := ""

var _bar := TopBar.new("New run")
var _title := Style.label("Choose a ticket", 28, Style.Face.SERIF_BOLD)
var _seat_button := GameButton.new("", GameButton.Look.DARK)
var _cards: Array[TicketCard] = []
var _seed_label := Style.label("", 14, Style.Face.SANS, Style.CREAM_SOFT)
var _seed_button := GameButton.Glyph.new("edit", "Change the seed")
var _curse := Style.fitted("Next curse: Day %d" % Content.CURSED_DAYS[0], 14, 10, Style.Face.SANS, Style.CREAM_SOFT, HORIZONTAL_ALIGNMENT_RIGHT)
var _take := GameButton.new("Take this ticket", GameButton.Look.PRIMARY)
var _offer := {}
var _chosen := 0


func build() -> void:
	seat = mini(seat, App.profile.top_seat())
	if seed_text == "":
		seed_text = App.new_seed()
	for i in 3:
		var c := TicketCard.new()
		c.tapped.connect(_choose.bind(i))
		_cards.append(c)
		add_child(c)
	for c: Control in [_bar, _title, _seat_button, _seed_label, _seed_button, _curse, _take]:
		add_child(c)
	_bar.went_back.connect(back)
	_seat_button.pressed.connect(func() -> void: main.open_sheet(SeatSheet.new(seat, main.reply("_set_seat"))))
	_seed_button.pressed.connect(func() -> void: main.open_sheet(SeedSheet.new(seed_text, main.reply("_set_seed"))))
	_take.pressed.connect(func() -> void:
		TicketScreenChoice.shape = _chosen
		TicketScreenChoice.seat = seat
		TicketScreenChoice.seed_text = seed_text
		main.show_screen("first_fortune"))
	_chosen = TicketScreenChoice.shape
	_refresh()


func _refresh() -> void:
	_offer = RunController.offer(seed_text)
	for i in 3:
		_cards[i].show_ticket(Content.shapes[i], _offer.tickets[i], i == _chosen)
	_seat_button.set_text_pair("Seat: %s" % Content.seats[seat - 1].name)
	_seed_label.text = "Seed  %s" % seed_text


func keep() -> Dictionary:
	return {"chosen": _chosen}


func restore(kept: Dictionary) -> void:
	_chosen = kept.chosen
	_refresh()


func _choose(i: int) -> void:
	_chosen = i
	Haptics.tap(Haptics.Tap.SELECT)
	Sfx.play("slip_land")
	_refresh()
	Juice.pop(_cards[i], 0.025, 0.24)


func _set_seat(n: int) -> void:
	seat = n
	_refresh()


func _set_seed(text: String) -> void:
	seed_text = text
	_refresh()
	arrange()  # a longer seed leaves less room beside it


func arrange() -> void:
	var x := area.position.x
	var w := area.size.x
	var y := area.position.y
	if wide:
		w = minf(w, 1120.0)
		x += (area.size.x - w) / 2.0
		y += maxf((area.size.y - 470.0) / 2.0 - 20.0, 0.0)
	put(_bar, x, y, w, 34)
	put(_seat_button, x + w - 164.0, y - 5.0, 164, 44)
	y += 34.0 + (12.0 if not wide else 34.0)
	put(_title, x, y, w, 40)
	y += 40.0 + (10.0 if not wide else 26.0)
	if wide:
		var cw := (w - 40.0) / 3.0
		for i in 3:
			put(_cards[i], x + i * (cw + 20.0), y, cw, 230)
		y += 230.0 + 30.0
		_place_seed(Vector2(x, y - 2.0), w - 480.0 - 44.0)
		put(_curse, x + w - 480.0, y - 2.0, 200, 50)
		put(_take, x + w - 250.0, y - 4.0, 250, 54)
		return
	var bottom := area.end.y - 54.0
	put(_take, x, bottom, w, 54)
	_place_seed(Vector2(x + 2.0, bottom - 56.0), w - 48.0 - Draw.width(_curse.text, maxi(Style.px(14) * 3 / 4, 10), Style.Face.SANS))
	var end := _seed_button.position.x + 44.0
	put(_curse, end, bottom - 56.0, x + w - 2.0 - end, 50)
	var room := bottom - 60.0 - y
	var ch := minf((room - 20.0) / 3.0, 158.0 * minf(App.settings.text_scale(), 1.3))
	for i in 3:
		put(_cards[i], x, y + i * (ch + 10.0), w, ch)


## The pencil belongs to the seed: on the same line, right behind its last letter. A long seed gets smaller to fit its room.
func _place_seed(at: Vector2, room: float) -> void:
	var fs := Style.px(14)
	while fs > 10 and Draw.width(_seed_label.text, fs, Style.Face.SANS) > room:
		fs -= 1
	_seed_label.add_theme_font_size_override("font_size", fs)
	var end := at.x + Draw.width(_seed_label.text, fs, Style.Face.SANS)
	put(_seed_label, at.x, at.y, end - at.x + 4.0, 50)
	put(_seed_button, end - 6.0, at.y, 50, 50)  # the picture is smaller than what can be tapped


func enter() -> void:
	Sfx.music("title")
	for i in 3:
		Juice.arrive(_cards[i], Vector2(40, 0), i * 0.06, 0.34)
	Sfx.play_any("slip_slide", 3, -3.0)


func back() -> void:
	main.show_screen("title")


func key(event: InputEvent) -> bool:
	if event is InputEventKey and event.keycode >= KEY_1 and event.keycode <= KEY_3:
		_choose(event.keycode - KEY_1)
		return true
	return false


class TicketCard:
	extends Paper
	signal tapped
	var shape: Content.ShapeDef
	var numbers: Array = []
	var chosen := false

	func _init() -> void:
		super()
		mouse_filter = MOUSE_FILTER_STOP
		Juice.enable(self)
		Pad.accept(self, func() -> void: tapped.emit())

	func show_ticket(def: Content.ShapeDef, numbers_: Array, chosen_: bool) -> void:
		shape = def
		numbers = numbers_
		chosen = chosen_
		ring = Style.GOLD if chosen else Color.TRANSPARENT
		lift = 0.6 if chosen else 0.0
		accessibility_name = "%s: %s. %s %s" % [def.name, ", ".join(numbers.map(str)), def.good_at, def.bonus]
		queue_redraw()

	func _draw() -> void:
		super()
		var pad := 16.0
		var roomy := size.y > 190.0
		if roomy:
			pad = 22.0
		var fs := Style.px(22 if roomy else 18)
		Draw.text(self, Vector2(pad, pad + fs * 0.5), shape.name, fs, Style.Face.SERIF_BOLD, Style.BURGUNDY, HORIZONTAL_ALIGNMENT_LEFT)
		if chosen:
			Draw.icon(self, Vector2(size.x - pad - 10, pad + fs * 0.5), 20.0, Style.icon("check"), Style.BURGUNDY)
		var cell := (size.x - pad * 2.0) / 6.0
		var rad := minf(cell * 0.38, size.y * 0.145)
		var cy := pad + fs + (22.0 if roomy else 12.0) + rad
		for i in 6:
			var c := Vector2(pad + (i + 0.5) * cell, cy)
			Draw.number_box(self, c, rad, numbers[i], Style.BURGUNDY, Color.TRANSPARENT, Color(Style.BURGUNDY, 0.6), 1.6)
		var small := Style.px(15 if roomy else 14)
		var y := cy + rad + (26.0 if roomy else 16.0)
		var text := shape.good_at
		var f := Style.font(Style.Face.SANS)
		draw_multiline_string(f, Vector2(pad, y + small * 0.4), text, HORIZONTAL_ALIGNMENT_LEFT, size.x - pad * 2.0, small, 2, Style.INK_SOFT)
		var lines := 1 if f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x <= size.x - pad * 2.0 else 2
		y += lines * small * 1.25
		if y + small < size.y - 4.0:
			Draw.text(self, Vector2(pad, y + small * 0.35), shape.bonus, small, Style.Face.BOLD, Style.INK, HORIZONTAL_ALIGNMENT_LEFT)

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			tapped.emit()
			accept_event()
