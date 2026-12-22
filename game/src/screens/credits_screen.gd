extends Screen

var _bar := TopBar.new("Credits")
var _scroll := ScrollContainer.new()
var _text := Style.paragraph("", 14.5, Style.Face.SANS, Style.CREAM_SOFT)


func build() -> void:
	_bar.went_back.connect(back)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	Style.dress_scroll(_scroll)
	_scroll.add_child(_text)
	add_child(_bar)
	add_child(_scroll)
	var own := FileAccess.get_file_as_string("res://credits.txt")
	_text.text = own + "\n\nMade with Godot Engine\n\n" + Engine.get_license_text()


func arrange() -> void:
	var w := minf(area.size.x, 620.0)
	var x := area.position.x + (area.size.x - w) / 2.0
	put(_bar, x, area.position.y, w, 34)
	put(_scroll, x, area.position.y + 48.0, w, area.size.y - 48.0)
	_text.custom_minimum_size.x = w - 10.0


func back() -> void:
	main.show_screen("settings")
