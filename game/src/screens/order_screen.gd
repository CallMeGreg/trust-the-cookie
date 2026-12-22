extends Screen
## Shape the ticket and the bag on one number grid.

var run: RunController
var s: RunState
var _bar := TopBar.new("Special order")
var _cards: Array[ShopCard] = []
var _grid := NumberGrid.new()
var _result := ResultRow.new()
var _help := Style.paragraph("", 14.5, Style.Face.SANS, Style.CREAM_SOFT)
var _go := GameButton.new("", GameButton.Look.PRIMARY)
var _kind := 0
var _a := 0
var _b := 0


func mood() -> String:
	return "night"


func build() -> void:
	run = App.run
	s = run.s
	_kind = OrderChoice.kind
	_bar.add_pill(Pill.new(Style.money(s.cash), Style.GOLD, Color("2a1409"), 15.0))
	_bar.went_back.connect(back)
	for c: Control in [_bar, _grid, _result, _help, _go]:
		add_child(c)
	for i in 4:
		var c := ShopCard.new(ShopCard.Kind.ORDER)
		c.tapped.connect(_switch.bind(i))
		c.name_only = App.settings.values.text_size == 2
		_cards.append(c)
		add_child(c)
	_grid.chosen.connect(_choose)
	_go.pressed.connect(_order)
	_refresh()


func keep() -> Dictionary:
	return {"kind": _kind, "a": _a, "b": _b}


func restore(kept: Dictionary) -> void:
	_kind = kept.kind
	_a = kept.a
	_b = kept.b
	_refresh()


func _switch(kind: int) -> void:
	_kind = kind
	_a = 0
	_b = 0
	Haptics.tap(Haptics.Tap.SELECT)
	Sfx.play("select")
	_refresh()


func _allowed(n: int) -> bool:
	match _kind:
		Content.Order.EXTRA_SPICY: return s.heat[n] > 0
		Content.Order.DOUBLE_UP: return true
		Content.Order.EIGHTY_SIX: return s.heat[n] == 0 and run.copies_in_bag(n) > 0
		Content.Order.SUBSTITUTION: return s.heat[n] > 0 if _a == 0 else true
	return false


func _choose(n: int) -> void:
	match _kind:
		Content.Order.EXTRA_SPICY, Content.Order.DOUBLE_UP:
			_a = 0 if _a == n else n
		Content.Order.EIGHTY_SIX:
			if n == _a:
				_a = _b
				_b = 0
			elif n == _b:
				_b = 0
			elif _a == 0:
				_a = n
			else:
				_b = n
		Content.Order.SUBSTITUTION:
			if s.heat[n] > 0:
				_a = 0 if _a == n else n
				_b = 0
			else:
				_b = 0 if _b == n else n
	_refresh()


func _refresh() -> void:
	for i in 4:
		_cards[i].show_item(i, run.price_order(i), false, s.cash >= run.price_order(i))
		_cards[i].picked = i == _kind
		_cards[i].queue_redraw()
	_grid.allowed = _allowed
	_grid.counts = {}
	_grid.lucky = {}
	for n in range(1, 37):
		if s.heat[n] > 0:
			_grid.lucky[n] = true
		if _kind == Content.Order.EXTRA_SPICY or _kind == Content.Order.SUBSTITUTION:
			if s.heat[n] > 0:
				_grid.counts[n] = s.heat[n]
		else:
			_grid.counts[n] = run.copies_in_bag(n)
	_grid.picked.clear()
	_grid.struck.clear()
	for n: int in [_a, _b]:
		if n > 0:
			_grid.picked.append(n)
			if _kind == Content.Order.EIGHTY_SIX:
				_grid.struck.append(n)
	_grid.queue_redraw()
	_help.text = Content.orders[_kind].help
	_result.set_pair("", "")
	if _a > 0:
		match _kind:
			Content.Order.EXTRA_SPICY:
				_result.set_pair(str(_a), "Heat %d → %d" % [s.heat[_a], s.heat[_a] + Content.SPICY_HEAT])
				_help.text = "Every hit on %d will add %d to Ticket for the rest of the run." % [_a, s.heat[_a] + Content.SPICY_HEAT]
			Content.Order.DOUBLE_UP:
				_result.set_pair(str(_a), "%d → %d in the bag" % [run.copies_in_bag(_a), run.copies_in_bag(_a) + 2])
				_help.text = "Two more %ds, %s and %s. Three or more of a number open Triple and better." % [_a, Content.TAG_NAMES[Content.TAGS[_a][0]], Content.TAG_NAMES[Content.TAGS[_a][1]]]
			Content.Order.EIGHTY_SIX:
				var gone := run.copies_in_bag(_a) + (run.copies_in_bag(_b) if _b > 0 else 0)
				_result.set_pair("%d%s" % [_a, " and %d" % _b if _b > 0 else ""], "bag %d → %d" % [s.bag.size(), s.bag.size() - gone])
				if _b == 0:
					_help.text = "Now a second number."
			Content.Order.SUBSTITUTION:
				if _b > 0:
					_result.set_pair("%d → %d" % [_a, _b], "keeps Heat %d" % s.heat[_a])
					_help.text = "%d takes %d's place on your ticket." % [_b, _a]
				else:
					_result.set_pair(str(_a), "Heat %d" % s.heat[_a])
					_help.text = "Now the number that takes its place."
	var problem := run.order_problem(_kind, _a, _b)
	var price := run.price_order(_kind)
	_go.disabled = problem != "" or s.cash < price
	var sub := ""
	if s.cash < price:
		sub = "%s short" % Style.money(price - s.cash)
	elif problem != "" and _a > 0 and (_b > 0 or _kind == Content.Order.EXTRA_SPICY):
		sub = problem
	_go.set_text_pair("Order for free" if price == 0 else "Order for %s" % Style.money(price), sub)


func _order() -> void:
	if run.order(_kind, _a, _b):
		main.show_screen("shop")  # first, because a change of screen drops the sounds still waiting
		Sfx.play("stamp")
		Sfx.play("heat_up" if _kind == Content.Order.EXTRA_SPICY else "slip_land", 0.0, 1.0, 0.12)
		Haptics.tap(Haptics.Tap.SUCCESS)


func arrange() -> void:
	var x := area.position.x
	var w := area.size.x
	var y := area.position.y
	if wide:
		w = minf(w, 1140.0)
		x += (area.size.x - w) / 2.0
		put(_bar, x, y, w, 34)
		y += 56.0
		var left := w * 0.27
		var grid_w := minf(w * 0.44, (area.end.y - y - 20.0) / 0.92)
		y += maxf((area.end.y - y - grid_w * 0.92) / 2.0 - 20.0, 0.0)
		var ch := (grid_w * 0.92 - 36.0) / 4.0
		for i in 4:
			put(_cards[i], x, y + i * (ch + 12.0), left, ch)
		put(_grid, x + left + 26.0, y, grid_w, grid_w * 0.92)
		var rx := x + left + grid_w + 52.0
		var rw := x + w - rx
		put(_result, rx, y, rw, 60)
		put(_help, rx, y + 74.0, rw, 120)
		put(_go, rx, y + grid_w * 0.92 - 58.0, rw, 58)
		return
	put(_bar, x, y, w, 32)
	y += 40.0
	for i in 4:
		put(_cards[i], x + (i % 2) * (w + 8.0) / 2.0, y + (i / 2) * 72.0, (w - 8.0) / 2.0, 65.0)
	y += 72.0 * 2.0 + 6.0
	var bottom := area.end.y - 54.0
	put(_go, x, bottom, w, 54)
	var room := bottom - y - 52.0 - 58.0 - 20.0
	var gh := minf(room, w * 0.98)
	put(_grid, x, y, w, gh)
	y += gh + 10.0
	put(_result, x, y, w, 46)
	put(_help, x + 2.0, y + 54.0, w - 4.0, 50)


func enter() -> void:
	Juice.arrive(_grid, Vector2(0, 20), 0.0, 0.3)


func back() -> void:
	main.show_screen("shop")


class ResultRow:
	extends Control
	var left := ""
	var right := ""

	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE

	func set_pair(l: String, r: String) -> void:
		left = l
		right = r
		accessibility_name = "%s %s" % [l, r]
		queue_redraw()

	func _draw() -> void:
		draw_style_box(Style.box(Color(Style.PANEL, 0.5), Color.TRANSPARENT, 0.0, 9.0), Rect2(Vector2.ZERO, size))
		Draw.dashed_box(self, Rect2(Vector2.ONE, size - Vector2.ONE * 2.0), Color(Style.GOLD, 0.75 if left != "" else 0.25), 4.0, 1.2, 9.0)
		Draw.text(self, Vector2(16, size.y / 2.0), left, Style.px(18), Style.Face.BLACK, Style.CREAM, HORIZONTAL_ALIGNMENT_LEFT)
		Draw.text(self, Vector2(size.x - 16, size.y / 2.0), right, Style.px(16), Style.Face.BLACK, Style.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_RIGHT)
