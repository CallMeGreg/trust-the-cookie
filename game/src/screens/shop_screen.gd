extends Screen
## Spend for tomorrow, knowing exactly what tomorrow is.

enum Item { NONE, SEALED, SLIP, CHARM }

var run: RunController
var s: RunState
var _bar := TopBar.new("Shop", false)
var _tomorrow := Tomorrow.new()
var _heads: Array[SectionHead] = []
var _sealed: Array[ShopCard] = []
var _slip := OpenSlipCard.new()
var _charms: Array[ShopCard] = []
var _held: Array[CharmTile] = []
var _orders: Array[ShopCard] = []
var _fortunes: Array[FortuneSlip] = []
var _ticket := TicketStrip.new()
var _scroll := ScrollContainer.new()
var _page := Control.new()
var _fresh := GameButton.new("Fresh batch", GameButton.Look.DARK, " ")
var _go := GameButton.new("", GameButton.Look.PRIMARY)
var _coach := CoachCard.new()
var _kind := Item.NONE
var _index := -1
var _gap := -1  # where the fortune being dragged would land


func mood() -> String:
	return "night"


func build() -> void:
	run = App.run
	s = run.s
	_bar.add_action(GameButton.Glyph.new("pause", "Pause"))
	_bar.action.pressed.connect(func() -> void: main.open_sheet(PauseSheet.new()))
	_bar.add_pill(Pill.new("", Style.GOLD, Color("2a1409"), 16.0))
	add_child(_bar)
	add_child(_tomorrow)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.scroll_deadzone = 12
	Style.dress_scroll(_scroll)
	_page.mouse_filter = MOUSE_FILTER_PASS
	_scroll.add_child(_page)
	add_child(_scroll)
	for h: Array in [["Sealed cookies", "crack, see three fortunes, keep one"], ["Charms", "one use each, carry two"], ["Special order", "one per visit"], ["Your fortunes", "drag to reorder, tap to sell"]]:
		var head := SectionHead.new(h[0], h[1])
		_heads.append(head)
		_page.add_child(head)
	for i in 2:
		var c := ShopCard.new(ShopCard.Kind.SEALED)
		c.tapped.connect(_tap.bind(Item.SEALED, i))
		_sealed.append(c)
		_page.add_child(c)
	_slip.tapped.connect(_tap.bind(Item.SLIP, 0))
	_page.add_child(_slip)
	for i in 2:
		var c := ShopCard.new(ShopCard.Kind.CHARM)
		c.tapped.connect(_tap.bind(Item.CHARM, i))
		_charms.append(c)
		_page.add_child(c)
	for i in 4:
		var c := ShopCard.new(ShopCard.Kind.ORDER)
		c.tapped.connect(_open_order.bind(i))
		_orders.append(c)
		_page.add_child(c)
	for i in 5:
		var f := FortuneSlip.new(FortuneSlip.Mode.LARGE if wide else FortuneSlip.Mode.SMALL)
		f.draggable = true
		f.tapped.connect(_tap_fortune.bind(i))
		f.dragging.connect(_drag_fortune.bind(i))
		f.dropped.connect(_drop_fortune.bind(i))
		_fortunes.append(f)
		_page.add_child(f)
	_page.add_child(_ticket)
	for c: Control in [_fresh, _go, _coach]:
		add_child(c)
	_fresh.pressed.connect(_second)
	_go.pressed.connect(_first)
	_coach.show_note(_note())
	_refresh()


func _note() -> Dictionary:
	if not s.lesson:
		return {}
	match s.day:
		1: return {"title": "The first cookie is free.", "text": "Crack it and keep one of three fortunes. They change the rules for the rest of the run.", "step": 0} if not s.sealed[0].sold else {}
		2: return {"title": "Charms work once.", "text": "The clover is free. It gives one extra send-back on a day you need it.", "step": 0} if not s.shop_charms[0].sold else {}
		3: return {"title": "Special orders change the odds.", "text": "One per visit. Extra spicy is free this time: +3 Heat on one lucky number, for good.", "step": 0} if not s.order_done else {}
	return {}


func _refresh() -> void:
	_bar.pill.set_text(Style.money(s.cash))
	_bar._place()
	_tomorrow.show_day(s)
	for i in 2:
		_sealed[i].show_item(s.sealed[i].rarity, run.price_cookie(i), s.sealed[i].sold, s.cash >= run.price_cookie(i))
	if s.open_slip.is_empty():
		_slip.show_slip(-1, 0, false, false)
	else:
		var held := s.fortunes.has(s.open_slip.fortune)
		_slip.show_slip(s.open_slip.fortune, run.price_slip(), s.open_slip.sold or held, s.cash >= run.price_slip())
	var charms_on := Lesson.charms_open(s)
	_heads[1].visible = charms_on
	for i in 2:
		_charms[i].visible = charms_on and i < s.shop_charms.size()
		if _charms[i].visible:
			_charms[i].show_item(s.shop_charms[i].charm, run.price_charm(i), s.shop_charms[i].sold, s.cash >= run.price_charm(i) and s.charms.size() < Content.MAX_CHARMS)
	if s.charms.is_empty():
		_heads[1].set_note("one use each, carry two")
	else:
		_heads[1].set_note("carrying " + " and ".join(s.charms.map(func(c: int) -> String: return Content.charms[c].name)))
	var orders_on := Lesson.orders_open(s)
	_heads[2].visible = orders_on
	_heads[2].set_note("one per visit" if not s.order_done else "that's one, come back tomorrow")
	for i in 4:
		_orders[i].visible = orders_on
		_orders[i].sold_text = ""
		_orders[i].show_item(i, run.price_order(i), s.order_done, s.cash >= run.price_order(i))
	for i in 5:
		_fortunes[i].show_fortune(s.fortunes[i] if i < s.fortunes.size() else -1)
		if i < s.fortunes.size():
			_fortunes[i].show_effect(Style.money(Content.SELL[Content.fortunes[s.fortunes[i]].rarity]), "sells")
	_ticket.show_ticket(s, [], false)
	_refresh_buttons()


func _refresh_buttons() -> void:
	for i in 2:
		_sealed[i].pick(_kind == Item.SEALED and _index == i)
		_charms[i].pick(_kind == Item.CHARM and _index == i)
	_slip.pick(_kind == Item.SLIP)
	if _kind == Item.NONE:
		_fresh.set_text_pair("Fresh batch", Style.money(run.price_restock()))
		_fresh.disabled = s.cash < run.price_restock()
		_go.set_text_pair("Start day %d" % (s.day + 1))
		_go.disabled = false
		return
	_fresh.set_text_pair("Put it back")
	_fresh.disabled = false
	var price := _price()
	var verb := {Item.SEALED: "Crack it", Item.SLIP: "Take it", Item.CHARM: "Pocket it"}[_kind] as String
	var sub := "free" if price == 0 else "for %s" % Style.money(price)
	_go.disabled = s.cash < price
	if _go.disabled:
		sub = "%s short" % Style.money(price - s.cash)
	elif _kind == Item.CHARM and s.charms.size() >= Content.MAX_CHARMS:
		_go.disabled = true
		sub = "your pockets are full"
	elif _kind == Item.SLIP and s.fortunes.size() >= Content.SLOTS:
		verb = "Replace…"
	_go.set_text_pair(verb, sub)


func keep() -> Dictionary:
	return {"kind": _kind, "index": _index, "scroll": _scroll.scroll_vertical}


func restore(kept: Dictionary) -> void:
	_kind = kept.kind
	_index = kept.index
	_refresh_buttons()
	scroll_to(_scroll, kept.scroll)


func _price() -> int:
	match _kind:
		Item.SEALED: return run.price_cookie(_index)
		Item.SLIP: return run.price_slip()
		Item.CHARM: return run.price_charm(_index)
	return 0


func _tap(kind: Item, index: int) -> void:
	Juice.finish_all()
	if _kind == kind and _index == index:
		Sfx.play("deselect")
		_drop_pick()
		return
	_kind = kind
	_index = index
	Haptics.tap(Haptics.Tap.SELECT)
	Sfx.play("select")
	_refresh_buttons()


func _first() -> void:
	match _kind:
		Item.NONE:
			run.next_day()
			main.follow_run()
		Item.SEALED:
			if run.buy_cookie(_index):
				Sfx.play("buy")
				main.follow_run()
		Item.SLIP:
			if s.fortunes.size() >= Content.SLOTS:
				main.open_sheet(ReplaceSheet.new(s.open_slip.fortune, main.reply("_take_slip")))
			else:
				_take_slip(-1)
		Item.CHARM:
			if run.buy_charm(_index):
				Sfx.play("buy")
				Haptics.tap(Haptics.Tap.SUCCESS)
				_drop_pick()


func _take_slip(slot: int) -> void:
	if run.buy_open_slip(slot):
		Sfx.play("buy")
		Sfx.play("slip_land", 0.0, 1.0, 0.1)
		Haptics.tap(Haptics.Tap.SUCCESS)
		_drop_pick()
		Juice.pop(_fortunes[slot if slot >= 0 else s.fortunes.size() - 1], 0.16, 0.4)


func _second() -> void:
	if _kind != Item.NONE:
		_drop_pick()
		return
	if run.restock():
		Sfx.play("bell_counter", -8.0, 1.12)
		Sfx.play("plate_in", -2.0)
		_drop_pick()
		for c: Control in [_sealed[0], _sealed[1], _slip, _charms[0], _charms[1]]:
			if c.visible:
				Juice.arrive(c, Vector2(26, 0), randf() * 0.08, 0.28)


func _drop_pick() -> void:
	_kind = Item.NONE
	_index = -1
	_coach.show_note(_note())
	_refresh()
	arrange()


func _open_order(kind: int) -> void:
	if s.order_done:
		return
	OrderChoice.kind = kind
	Haptics.tap(Haptics.Tap.SELECT)
	Sfx.play("select")
	main.show_screen("order")


func _tap_fortune(i: int) -> void:
	if i >= s.fortunes.size():
		return
	var sheet := FortuneSheet.new(s.fortunes[i], i)
	sheet.can_sell = true
	sheet.on_sell = main.reply("_sell").bind(i)
	main.open_sheet(sheet)


func _sell(i: int) -> void:
	run.sell(i)
	Sfx.play("sell")
	Haptics.tap(Haptics.Tap.MEDIUM)
	_drop_pick()


## The others make room while a fortune is dragged over them, so the row always shows what letting go would do.
func _drag_fortune(_at: Vector2, from: int) -> void:
	var x := _fortunes[from].position.x + _fortunes[from].offset_transform_position.x
	var to := from
	for i in s.fortunes.size():
		if absf(_fortunes[i].position.x - x) < absf(_fortunes[to].position.x - x):
			to = i
	if to == (_gap if _gap >= 0 else from):
		return
	_gap = to
	Haptics.tap(Haptics.Tap.SELECT)
	Sfx.play_any("slip_slide", 3, -6.0)
	for i in s.fortunes.size():
		if i == from:
			continue
		var place := i
		if i > from and i <= to:
			place = i - 1
		elif i < from and i >= to:
			place = i + 1
		_fortunes[i].slide_to(_fortunes[place].position - _fortunes[i].position)


func _drop_fortune(_at: Vector2, from: int) -> void:
	var to := _gap if _gap >= 0 else from
	_gap = -1
	if not run.move_fortune(from, to):
		_fortunes[from].return_home()
		return
	var held := _fortunes[from].position + _fortunes[from].offset_transform_position
	Juice.finish_all()
	for f in _fortunes:
		f.lie_down()
	_refresh()
	_fortunes[to].offset_transform_position = held - _fortunes[to].position
	_fortunes[to].return_home()
	Sfx.play("slip_land", -3.0)
	Haptics.tap(Haptics.Tap.SOFT)


func arrange() -> void:
	if wide:
		_arrange_wide()
	else:
		_arrange_tall()


func _arrange_tall() -> void:
	var x := area.position.x
	var w := area.size.x
	var y := area.position.y
	var gap := 8.0
	var big: bool = App.settings.values.text_size == 2
	put(_bar, x, y, w, 32)
	y += 32.0 + 6.0
	var bottom := area.end.y - 54.0
	put(_fresh, x, bottom, w * 0.36, 54)
	put(_go, x + w * 0.36 + 10.0, bottom, w * 0.64 - 10.0, 54)
	bottom -= gap
	if _coach.visible:
		var note := 90.0 * minf(App.settings.text_scale(), 1.35)
		put(_coach, x, bottom - note - 2.0, w, note)
		bottom -= note + 8.0
	var top := 56.0 if not big else 72.0
	put(_tomorrow, x, y, w, top)
	y += top + gap
	# the page starts a little outside the column so rings and shadows are not cut off
	put(_scroll, x - 10.0, y, w + 20.0, bottom - y + 4.0)
	var height := _lay_page(Vector2(10.0, 0.0), w, bottom - y, big)
	_page.custom_minimum_size = Vector2(w + 20.0, height)
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO if height > bottom - y + 4.0 else ScrollContainer.SCROLL_MODE_DISABLED
	_ticket.visible = false


## Places everything for sale; returns the height used.
func _lay_page(at: Vector2, w: float, room: float, big: bool) -> float:
	var x := at.x
	var y := at.y
	var gap := 8.0
	var head := Style.px(13) * 1.5
	var charms_on := _heads[1].visible
	var orders_on := _heads[2].visible
	var columns := 1 if big else 2
	var sealed := 118.0
	var charm := 74.0
	var order := 58.0
	var fixed := head + gap + 64.0 + head + gap
	if big:
		sealed = 200.0
		charm = 86.0
		order = 82.0
	else:
		var need := fixed + sealed + (head + charm + gap if charms_on else 0.0) + (head + order * 2.0 + 6.0 + gap if orders_on else 0.0)
		var parts := 1.6 + (0.8 if charms_on else 0.0) + (1.2 if orders_on else 0.0)
		var unit := clampf((room - need) / parts, -12.0, 34.0 if orders_on else 64.0)
		sealed += unit * 1.6
		charm += unit * 0.8
		order += unit * 0.6
	put(_heads[0], x, y, w, head)
	y += head
	var cw := (w - gap * 2.0) * 0.235
	for i in 2:
		put(_sealed[i], x + i * (cw + gap), y, cw, sealed)
	put(_slip, x + 2.0 * (cw + gap), y, w - 2.0 * (cw + gap), sealed)
	y += sealed + gap
	var cell := (w - gap * (columns - 1)) / columns
	if charms_on:
		put(_heads[1], x, y, w, head)
		y += head
		for i in 2:
			put(_charms[i], x + (i % columns) * (cell + gap), y + (i / columns) * (charm + 6.0), cell, charm)
		y += (2 / columns) * (charm + 6.0) - 6.0 + gap
	if orders_on:
		put(_heads[2], x, y, w, head)
		y += head
		for i in 4:
			put(_orders[i], x + (i % columns) * (cell + gap), y + (i / columns) * (order + 6.0), cell, order)
		y += (4 / columns) * (order + 6.0) - 6.0 + gap
	put(_heads[3], x, y, w, head)
	y += head
	var slot := (w - 6.0 * 4.0) / 5.0
	for i in 5:
		put(_fortunes[i], x + i * (slot + 6.0), y, slot, 62.0)
	return y + 64.0


func _arrange_wide() -> void:
	var w := minf(area.size.x, 1240.0)
	var x := area.position.x + (area.size.x - w) / 2.0
	var y := area.position.y
	var gap := 14.0
	var head := 24.0
	put(_bar, x, y, w, 34)
	y += 34.0 + 10.0
	put(_tomorrow, x, y, w, 48)
	y += 48.0 + gap
	var bottom := area.end.y - 58.0
	put(_fresh, x, bottom, 190, 58)
	put(_go, x + w - 290.0, bottom, 290, 58)
	put(_coach, x + 210.0, bottom - 18.0, w - 520.0, 78)
	put(_scroll, x - 12.0, y, w + 24.0, bottom - 16.0 - y)
	_page.custom_minimum_size = Vector2(w + 24.0, bottom - 16.0 - y)
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var left := w * 0.52
	x = 12.0
	y = 0.0
	var rx := x + left + 30.0
	var rw := w - left - 30.0
	var fortunes_h := 114.0
	var fy := _page.custom_minimum_size.y - fortunes_h - 8.0
	var room := fy - head - gap
	var sealed := clampf(room * 0.6 - head, 150.0, 230.0)
	var charm := clampf(room - sealed - head * 2.0 - gap, 84.0, 120.0)
	put(_heads[0], x, y, left, head)
	var cw := left * 0.21
	for i in 2:
		put(_sealed[i], x + i * (cw + gap), y + head, cw, sealed)
	put(_slip, x + 2.0 * (cw + gap), y + head, left - 2.0 * (cw + gap), sealed)
	var cy := y + head + sealed + gap
	put(_heads[1], x, cy, left, head)
	for i in 2:
		put(_charms[i], x + i * (left + gap) / 2.0, cy + head, (left - gap) / 2.0, charm)
	put(_heads[2], rx, y, rw, head)
	var order := (sealed - gap) / 2.0
	for i in 4:
		put(_orders[i], rx + (i % 2) * (rw + gap) / 2.0, y + head + (i / 2) * (order + gap), (rw - gap) / 2.0, order)
	_ticket.visible = true
	put(_ticket, rx, cy + head + maxf((charm - 78.0) / 2.0, 0.0), rw, 78)
	put(_heads[3], x, fy - head, w, head)
	var cell := (w - gap * 4.0) / 5.0
	for i in 5:
		put(_fortunes[i], x + i * (cell + gap), fy, cell, fortunes_h)


func enter() -> void:
	Sfx.music("shop")
	Sfx.ambience(s.day)
	var items: Array[Control] = [_tomorrow, _sealed[0], _sealed[1], _slip, _charms[0], _charms[1]]
	items.append_array(_orders)
	for i in items.size():
		if items[i].visible:
			Juice.arrive(items[i], Vector2(0, 18), 0.02 + i * 0.03, 0.3)


func back() -> void:
	if _kind != Item.NONE:
		_drop_pick()
	else:
		main.open_sheet(PauseSheet.new())


func key(event: InputEvent) -> bool:
	if event is InputEventKey and event.keycode in [KEY_ENTER, KEY_KP_ENTER] and _kind != Item.NONE and not _go.disabled:
		_first()
		return true
	return false


class SectionHead:
	extends Control
	var title := ""
	var note := ""

	func _init(t: String, n: String) -> void:
		title = t
		note = n
		mouse_filter = MOUSE_FILTER_IGNORE

	func set_note(n: String) -> void:
		note = n
		queue_redraw()

	func _draw() -> void:
		var fs := Style.px(13)
		var w := Draw.text(self, Vector2(1, size.y * 0.42), title, fs, Style.Face.BLACK, Style.CREAM, HORIZONTAL_ALIGNMENT_LEFT)
		var ns := fs
		while ns > 8 and Draw.width(note, ns, Style.Face.SANS) > size.x - w - 12.0:
			ns -= 1
		Draw.text(self, Vector2(w + 9, size.y * 0.42), note, ns, Style.Face.SANS, Style.CREAM_SOFT, HORIZONTAL_ALIGNMENT_LEFT)


## Tomorrow's target and curse, pinned to the top of the shop. A curse further away is only a date.
class Tomorrow:
	extends Control
	var day := 1
	var target := 0
	var curse := 0
	var next := ""

	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE

	func show_day(s: RunState) -> void:
		day = s.day + 1
		target = RunController.target_for(day, s.seat)
		curse = s.curses.get(day, 0)
		var n := s.next_cursed_day()
		next = "" if curse > 0 or n == 0 or n - s.day > 3 else "Next curse: Day %d" % n
		accessibility_name = "Tomorrow, Day %d. Target %d. %s" % [day, target, next if curse == 0 else Content.curses[curse].name + ", " + Content.curses[curse].brief]
		queue_redraw()

	func _draw() -> void:
		var cursed := curse > 0
		draw_style_box(Style.box(Style.CURSE_PANEL if cursed else Style.PANEL, Style.CURSE_LINE if cursed else Style.HAIRLINE, 1.4 if cursed else 1.0, 10.0), Rect2(Vector2.ZERO, size))
		var one_line := size.x > 700.0
		var fs := Style.px(15)
		var first := "Tomorrow Day %d  Target %s" % [day, Style.number(target)]
		while fs > 10 and Draw.width(first, fs, Style.Face.BLACK) + 56.0 > size.x:
			fs -= 1
		var y := size.y / 2.0 if one_line else size.y * 0.31
		var x := 14.0
		x += Draw.text(self, Vector2(x, y), "Tomorrow ", fs, Style.Face.SANS, Style.CREAM_SOFT, HORIZONTAL_ALIGNMENT_LEFT)
		x += Draw.text(self, Vector2(x + 3, y), "Day %d" % day, fs, Style.Face.BLACK, Style.CREAM, HORIZONTAL_ALIGNMENT_LEFT) + 20.0
		x += Draw.text(self, Vector2(x, y), "Target ", fs, Style.Face.SANS, Style.CREAM_SOFT, HORIZONTAL_ALIGNMENT_LEFT)
		x += Draw.text(self, Vector2(x + 3, y), Style.number(target), fs, Style.Face.BLACK, Style.CREAM, HORIZONTAL_ALIGNMENT_LEFT) + 24.0
		var text := "%s: %s" % [Content.curses[curse].name, Content.curses[curse].brief] if cursed else next
		if text == "":
			text = "No curse tomorrow"
		if not one_line:
			x = 14.0
			y = size.y * 0.7
		var tint := Color("f6cabd") if cursed else Style.CREAM_SOFT
		if cursed or next != "":
			Draw.icon(self, Vector2(x + 8, y), 17.0, Style.icon("curse"), tint)
			x += 24.0
		var ts := Style.px(14)
		while ts > 9 and Draw.width(text, ts, Style.Face.BOLD) > size.x - x - 10.0:
			ts -= 1
		Draw.text(self, Vector2(x, y), text, ts, Style.Face.BOLD if cursed else Style.Face.SANS, tint, HORIZONTAL_ALIGNMENT_LEFT)
