class_name FortuneSheet
extends Sheet
## Any slip in full, with what it is doing right now.

var fortune := 0
var slot := -1
var can_sell := false
var on_sell: Callable


func _init(fortune_: int, slot_ := -1) -> void:
	super()
	fortune = fortune_
	slot = slot_


func build() -> void:
	var run := App.run
	var def := Content.fortunes[fortune]
	var slip := FortuneSlip.new(FortuneSlip.Mode.LARGE)
	slip.show_rarity = true
	slip.show_fortune(fortune)
	slip.mouse_filter = MOUSE_FILTER_IGNORE
	slip.custom_minimum_size.y = slip.natural_height(350.0) + 6.0
	body.add_child(slip)
	var gap := Control.new()
	gap.custom_minimum_size.y = 4
	body.add_child(gap)
	if run and slot >= 0 and run.s.phase in [RunState.Phase.TABLE, RunState.Phase.BOXING]:
		var doing: Array = Contribution.all(run, run.s.meal)[fortune]
		var text: String = "asleep this meal" if doing[0] == "asleep" else ("nothing yet" if doing[0] == "" else ("%s %s" % doing).strip_edges())
		body.add_child(FactorSheet.Row.new("This meal so far", text))
	if run and fortune == Content.Fortune.R12 and slot >= 0:
		body.add_child(FactorSheet.Row.new("Days cleared since you took it", str(run.s.ages[slot])))
	if slot >= 0:
		body.add_child(FactorSheet.Row.new("Slot", "%d of %d" % [slot + 1, Content.SLOTS]))
		body.add_child(FactorSheet.Row.new("Sells for", Style.money(Content.SELL[def.rarity])))
		body.add_child(Style.paragraph("Order matters only for A house divided and Lightning strikes twice. Rearrange fortunes in the shop.", 13, Style.Face.SANS, Style.CREAM_FAINT))
	if can_sell:
		var sell := GameButton.new("Sell for %s" % Style.money(Content.SELL[def.rarity]), GameButton.Look.PRIMARY)
		sell.pressed.connect(func() -> void:
			main.close_sheet()
			on_sell.call())
		footer.add_child(sell)
	var close_button := GameButton.new("Close", GameButton.Look.DARK)
	close_button.pressed.connect(func() -> void: main.close_sheet())
	footer.add_child(close_button)
