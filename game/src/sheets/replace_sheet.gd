class_name ReplaceSheet
extends Sheet
## Five slots are full: the new slip and the old ones side by side, so nothing is lost by accident.

var fortune := 0
var on_choose: Callable
var _picked := -1
var _slips: Array[FortuneSlip] = []
var _go := GameButton.new("Choose one to replace", GameButton.Look.PRIMARY)


func _init(fortune_: int, on_choose_: Callable) -> void:
	super()
	heading = "Replace which one?"
	note = "the old one is sold"
	fortune = fortune_
	on_choose = on_choose_


func build() -> void:
	var fresh := FortuneSlip.new(FortuneSlip.Mode.LARGE)
	fresh.show_fortune(fortune)
	fresh.show_rarity = true
	fresh.ring = Style.GOLD
	fresh.mouse_filter = MOUSE_FILTER_IGNORE
	fresh.custom_minimum_size.y = fresh.natural_height(340.0) + 4.0
	body.add_child(fresh)
	body.add_child(Style.label("takes the place of", 13, Style.Face.SANS, Style.CREAM_SOFT, HORIZONTAL_ALIGNMENT_CENTER))
	var s := App.run.s
	for i in s.fortunes.size():
		var f := FortuneSlip.new(FortuneSlip.Mode.LARGE)
		f.show_fortune(s.fortunes[i])
		f.show_effect("+" + Style.money(Content.SELL[Content.fortunes[s.fortunes[i]].rarity]), "")
		f.custom_minimum_size.y = f.natural_height(340.0)
		f.mouse_filter = MOUSE_FILTER_PASS
		f.tapped.connect(_choose.bind(i))
		_slips.append(f)
		body.add_child(f)
	_go.disabled = true
	_go.pressed.connect(func() -> void:
		var slot := _picked
		main.close_sheet()
		on_choose.call(slot))
	footer.add_child(_go)
	var keep := GameButton.new("Keep what I have", GameButton.Look.DARK)
	keep.pressed.connect(func() -> void: main.close_sheet())
	footer.add_child(keep)


func _choose(i: int) -> void:
	_picked = i
	Haptics.tap(Haptics.Tap.SELECT)
	Sfx.play("select")
	for k in _slips.size():
		_slips[k].ring = Style.BURGUNDY_LIGHT if k == i else Color.TRANSPARENT
	_go.disabled = false
	_go.set_text_pair("Replace " + Content.fortunes[App.run.s.fortunes[i]].name)
