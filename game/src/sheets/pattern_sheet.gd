class_name PatternSheet
extends Sheet

func _init() -> void:
	super()
	heading = "Patterns"
	note = "only the best one scores"


func build() -> void:
	var table := PatternTable.new()
	table.show_patterns(App.run)
	table.custom_minimum_size.y = table.natural_height()
	body.add_child(table)
	var words := Style.paragraph("Each level adds half the printed value. The pattern that clears a day gains a level. Triples and better appear here once your bag can make them.",
			13.5, Style.Face.SANS, Style.CREAM_SOFT)
	body.add_child(words)
	var close_button := GameButton.new("Close", GameButton.Look.DARK)
	close_button.pressed.connect(func() -> void: main.close_sheet())
	footer.add_child(close_button)


func key(event: InputEvent) -> bool:
	if event is InputEventKey and event.keycode == KEY_P:
		main.close_sheet()
		return true
	return false
