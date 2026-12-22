class_name SeatSheet
extends Sheet
## Difficulty. Each seat adds one rule and keeps the ones before it; winning on a seat unlocks the next.

var current := 1
var on_choose: Callable


func _init(current_: int, on_choose_: Callable) -> void:
	super()
	heading = "Choose a seat"
	note = "each adds one rule"
	current = current_
	on_choose = on_choose_


func build() -> void:
	var top := App.profile.top_seat()
	for seat in Content.seats:
		var open := seat.id <= top
		var b := GameButton.new("%d. %s" % [seat.id, seat.name], GameButton.Look.DARK, seat.adds if open else "Win on %s to unlock" % Content.seats[seat.id - 2].name)
		b.custom_minimum_size.y = 62
		b.disabled = not open
		b.highlight(seat.id == current)
		b.pressed.connect(func() -> void:
			main.close_sheet()
			on_choose.call(seat.id))
		body.add_child(b)
