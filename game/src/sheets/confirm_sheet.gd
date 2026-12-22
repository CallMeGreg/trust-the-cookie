class_name ConfirmSheet
extends Sheet

var text := ""
var yes := ""
var no := "Cancel"
var on_yes: Callable


func _init(heading_: String, text_: String, yes_: String, on_yes_: Callable, no_ := "Cancel") -> void:
	super()
	kind = Kind.DIALOG
	heading = heading_
	text = text_
	yes = yes_
	no = no_
	on_yes = on_yes_


func build() -> void:
	body.add_child(Style.paragraph(text, 15, Style.Face.SANS, Style.CREAM_SOFT))
	var go := GameButton.new(yes, GameButton.Look.PRIMARY)
	go.pressed.connect(func() -> void:
		main.close_sheet()
		on_yes.call())
	footer.add_child(go)
	var stay := GameButton.new(no, GameButton.Look.DARK)
	stay.pressed.connect(func() -> void: main.close_sheet())
	footer.add_child(stay)
