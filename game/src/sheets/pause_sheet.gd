class_name PauseSheet
extends Sheet
## Leave safely. The run is already saved.

func _init() -> void:
	super()
	kind = Kind.DRAWER
	heading = "Paused"
	note = "saved just now"


func arrange() -> void:
	kind = Kind.DIALOG if main.wide else Kind.DRAWER
	super()


func build() -> void:
	_add("Resume", GameButton.Look.PRIMARY, func() -> void: main.close_sheet())
	_add("Pattern card", GameButton.Look.DARK, func() -> void: main.open_sheet(PatternSheet.new()))
	_add("Glossary", GameButton.Look.DARK, func() -> void: main.open_sheet(GlossarySheet.new()))
	_add("Settings", GameButton.Look.DARK, func() -> void:
		main.close_sheet(true)
		load(Main.SCREENS.settings).from_title = false
		main.show_screen("settings"))
	_add("Save and quit to title", GameButton.Look.DARK, func() -> void:
		main.close_sheet(true)
		main.show_screen("title"))
	_add("Give up this run", GameButton.Look.GHOST, func() -> void:
		main.open_sheet(ConfirmSheet.new("Give up this run?", "Fate wins and the run ends here. This can't be undone.", "Give up", main.give_up, "Keep playing")))


func _add(text: String, look: GameButton.Look, action: Callable) -> void:
	var b := GameButton.new(text, look)
	b.pressed.connect(action)
	body.add_child(b)
