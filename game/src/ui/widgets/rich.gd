class_name Rich
extends RichTextLabel
## Short running text with bold figures: "6 of the 21 cookies left would. A fresh plate clears [b]66%[/b] of the time."

var shrink := true  # off for text that sets its own height
var _largest := 14.0


func _init(size_ := 14.0, color := Style.CREAM, align := HORIZONTAL_ALIGNMENT_LEFT, middle := true) -> void:
	_largest = size_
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
		_fit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_fit()


## Shrinks the text until it fits; never clips a sentence.
func _fit() -> void:
	if not shrink or size.y < 8.0 or text == "":
		return
	var plain := get_parsed_text()
	var f := Style.font(Style.Face.BOLD)  # a little wider than the real mix, so this errs on the safe side
	var s := Style.px(_largest)
	while s > 10 and f.get_multiline_string_size(plain, HORIZONTAL_ALIGNMENT_LEFT, size.x, s).y > size.y + 2.0:
		s -= 1
	for key: String in ["normal_font_size", "bold_font_size", "italics_font_size"]:
		add_theme_font_size_override(key, s)


static func gold(value: Variant) -> String:
	return "[b][color=#ffdc92]%s[/color][/b]" % value


static func list(numbers: Array) -> String:
	if numbers.size() <= 1:
		return "" if numbers.is_empty() else str(numbers[0])
	return ", ".join(numbers.slice(0, -1).map(str)) + " or " + str(numbers[-1])
