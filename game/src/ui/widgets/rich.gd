class_name Rich
extends RichTextLabel
## Short running text with bold figures: "6 of the 21 cookies left would. A fresh plate clears [b]66%[/b] of the time."

func _init(size_ := 14.0, color := Style.CREAM, align := HORIZONTAL_ALIGNMENT_LEFT, middle := true) -> void:
	bbcode_enabled = true
	fit_content = false
	scroll_active = false
	mouse_filter = MOUSE_FILTER_IGNORE
	horizontal_alignment = align
	vertical_alignment = VERTICAL_ALIGNMENT_CENTER if middle else VERTICAL_ALIGNMENT_TOP
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_theme_font_override("normal_font", Style.font(Style.Face.SANS))
	add_theme_font_override("bold_font", Style.font(Style.Face.BLACK))
	add_theme_font_override("italics_font", Style.font(Style.Face.ITALIC))
	for key: String in ["normal_font_size", "bold_font_size", "italics_font_size"]:
		add_theme_font_size_override(key, Style.px(size_))
	add_theme_color_override("default_color", color)


func say(text_: String) -> void:
	if text != text_:
		text = text_
		accessibility_name = get_parsed_text()


static func gold(value: Variant) -> String:
	return "[b][color=#ffdc92]%s[/color][/b]" % value


static func list(numbers: Array) -> String:
	if numbers.size() <= 1:
		return "" if numbers.is_empty() else str(numbers[0])
	return ", ".join(numbers.slice(0, -1).map(str)) + " or " + str(numbers[-1])
