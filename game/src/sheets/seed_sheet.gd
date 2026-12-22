class_name SeedSheet
extends Sheet
## Type a seed to replay or share a run.

var _edit := LineEdit.new()
var on_choose: Callable
var _start := ""


func _init(current: String, on_choose_: Callable) -> void:
	super()
	kind = Kind.DIALOG
	heading = "Seed"
	_start = current
	on_choose = on_choose_


func build() -> void:
	body.add_child(Style.paragraph("The same seed always deals the same cookies, shop and curses.", 14.5, Style.Face.SANS, Style.CREAM_SOFT))
	_edit.text = _start
	_edit.max_length = 13
	_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_edit.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_DEFAULT
	_edit.custom_minimum_size.y = 54
	_edit.select_all_on_focus = true
	SeedSheet.dress(_edit, 22)
	body.add_child(_edit)
	_edit.text_submitted.connect(func(_t: String) -> void: _use())
	var go := GameButton.new("Use this seed", GameButton.Look.PRIMARY)
	go.pressed.connect(_use)
	footer.add_child(go)
	var fresh := GameButton.new("Surprise me", GameButton.Look.DARK)
	fresh.pressed.connect(func() -> void:
		main.close_sheet()
		on_choose.call(App.new_seed()))
	footer.add_child(fresh)


static func dress(edit: LineEdit, size_: float) -> void:
	edit.add_theme_font_override("font", Style.font(Style.Face.BLACK))
	edit.add_theme_font_size_override("font_size", Style.px(size_))
	edit.add_theme_color_override("font_color", Style.INK)
	edit.add_theme_color_override("caret_color", Style.BURGUNDY)
	edit.add_theme_color_override("selection_color", Color(Style.GOLD, 0.5))
	edit.add_theme_stylebox_override("normal", Style.box(Style.PAPER, Style.PAPER_EDGE, 1.0, 6.0))
	edit.add_theme_stylebox_override("focus", Style.box(Color.TRANSPARENT, Style.GOLD, 2.0, 6.0))


func _use() -> void:
	var text := App.clean_seed(_edit.text)
	if text == "":
		Sfx.play("denied")
		return
	main.close_sheet()
	on_choose.call(text)
