class_name Style
## Colors, type and surfaces. Painted things are textures; everything you read is set in type here.

const INK := Color("35211a")
const BURGUNDY := Color("7a1f33")
const BURGUNDY_LIGHT := Color("a8324b")
const GOLD := Color("efb74c")
const GOLD_LIGHT := Color("ffdc92")
const JADE := Color("1f6a57")
const JADE_LIGHT := Color("54bd98")
const CREAM := Color("fdf1d9")
const PANEL_SOLID := Color("1d0d08")
const HAIRLINE := Color(0.93, 0.74, 0.42, 0.36)
const PAPER := Color("f8edd4")
const PAPER_EDGE := Color("d8c49a")
const CURSE_PANEL := Color(0.27, 0.055, 0.09, 0.86)
const CURSE_LINE := Color("b8475d")
const SCROLL_GUTTER := 12.0

# High contrast swaps these.
static var INK_SOFT := Color("6d5542")
static var CREAM_SOFT := Color("dcc6a2")
static var CREAM_FAINT := Color("b39a7b")
static var PANEL := Color(0.075, 0.027, 0.016, 0.66)

enum Face { SANS, BOLD, BLACK, SERIF, SERIF_BOLD, ITALIC, HAND }

const FACES := {
	Face.SANS: "res://assets/fonts/Lato-Medium.ttf",
	Face.BOLD: "res://assets/fonts/Lato-Bold.ttf",
	Face.BLACK: "res://assets/fonts/Lato-Black.ttf",
	Face.SERIF: "res://assets/fonts/SourceSerif4.ttf",
	Face.SERIF_BOLD: "res://assets/fonts/SourceSerif4.ttf",
	Face.ITALIC: "res://assets/fonts/SourceSerif4-Italic.ttf",
	Face.HAND: "res://assets/fonts/Hand.ttf",
}

static var _fonts := {}
static var _textures := {}


static func set_contrast(high: bool) -> void:
	INK_SOFT = Color("41291c") if high else Color("6d5542")
	CREAM_SOFT = Color("f6e8cd") if high else Color("dcc6a2")
	CREAM_FAINT = Color("dfcaa8") if high else Color("b39a7b")
	PANEL = Color(0.05, 0.016, 0.01, 0.94) if high else Color(0.075, 0.027, 0.016, 0.66)


static func font(face: Face) -> Font:
	if not _fonts.has(face):
		var base: Font = load(FACES[face])
		var weight := {Face.SERIF: 480, Face.SERIF_BOLD: 640, Face.ITALIC: 430}
		if weight.has(face):
			var v := FontVariation.new()
			v.base_font = base
			v.variation_opentype = {"weight": weight[face]}  # the engine ignores "wght" here
			base = v
		_fonts[face] = base
	return _fonts[face]


static func texture(path: String) -> Texture2D:
	if not _textures.has(path):
		_textures[path] = load("res://assets/" + path)
	return _textures[path]


static func icon(name: String) -> Texture2D:
	return texture("icons/ui/%s.svg" % name)


static func tag_icon(tag: int) -> Texture2D:
	return icon("tag_%d" % tag)


static func stamp(name: String) -> Texture2D:
	return texture("stamps/%s.png" % name)


static func px(size: float) -> int:
	return roundi(size * App.settings.text_scale())


static func label(text: String, size: float, face := Face.SANS, color := CREAM, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", font(face))
	l.add_theme_font_size_override("font_size", px(size))
	l.add_theme_color_override("font_color", color)
	return l


static func paragraph(text: String, size: float, face := Face.SANS, color := CREAM, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := label(text, size, face, color, align)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	return l


## A label that shrinks its text rather than spill out of its rectangle.
static func fitted(text: String, size: float, smallest: float, face := Face.SANS, color := CREAM, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := label(text, size, face, color, align)
	l.resize_font_to_fit = true
	l.maximum_font_size = px(size)
	l.minimum_font_size = mini(px(size), roundi(smallest))
	l.clip_text = true
	return l


## The largest size at which `text` wraps inside a box, without breaking a word.
static func fit_size(text: String, face: Face, box: Vector2, largest: int, smallest: int, spacing := 0.0) -> int:
	var f := font(face)
	box.x -= 1.5  # labels break lines a hair sooner than the measurement does
	for s in range(largest, smallest, -1):
		var widest := 0.0
		for word in text.split(" "):
			widest = maxf(widest, f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x)
		if widest > box.x:
			continue
		var tall := f.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, box.x, s).y
		var lines := roundi(tall / f.get_height(s))
		if tall + spacing * (lines - 1) <= box.y:
			return s
	return smallest


## Puts a wrapping label where its name stays readable: on one line, or on two if one would get too small. Returns the height.
static func fit_name(l: Label, face: Face, at: Vector2, width: float, largest: float) -> float:
	var one_line := px(largest) * 1.3
	var s := px(largest)
	while s > px(maxf(largest * 0.78, 11.0)) and font(face).get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x > width - 1.5:
		s -= 1
	var tall := one_line
	if font(face).get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x > width - 1.5:
		tall = one_line * 1.6
		s = fit_size(l.text, face, Vector2(width, tall), s, 8, -3.0)
	l.add_theme_constant_override("line_spacing", -3)
	l.add_theme_font_size_override("font_size", s)
	_seat(l, Rect2(at, Vector2(width, tall)), text_height(l, width, s))
	return tall


## Centers wrapped text in a box. Label can't: it stays as tall as its text was at an earlier, narrower width, and centering
## within that height would push the words out of the box.
static func _seat(l: Label, box: Rect2, words: float) -> void:
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.position = box.position + Vector2(0, maxf((box.size.y - words) / 2.0, 0.0))
	l.size = Vector2(box.size.x, words)


static func image(tex: Texture2D, tint := Color.WHITE) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.modulate = tint
	return t


static func box(fill: Color, line := Color.TRANSPARENT, width := 1.0, radius := 10.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = line
	s.set_border_width_all(ceili(width) if line.a > 0.0 else 0)
	s.set_corner_radius_all(roundi(radius))
	s.corner_detail = 8
	s.anti_aliasing_size = 0.6
	return s


## Places a paragraph and shrinks its text until it fits. The box is passed in because a wrapped label's own size never
## gets smaller than its text.
static func fit_paragraph(l: Label, box: Rect2, largest: float, smallest: int, centered := false) -> void:
	for s in range(px(largest), smallest - 1, -1):
		if text_height(l, box.size.x, s) <= box.size.y or s == smallest:
			l.add_theme_font_size_override("font_size", s)
			if centered:
				_seat(l, box, text_height(l, box.size.x, s))
				return
			break
	l.position = box.position
	l.size = box.size


## How tall a label's text gets when wrapped to a width.
static func text_height(l: Label, width: float, size: int) -> float:
	var face: Font = l.get_theme_font("font")
	var tall := face.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, width - 1.5, size).y
	return tall + l.get_theme_constant("line_spacing") * (roundi(tall / face.get_height(size)) - 1)


## Thin and quiet, so a list reads as paper on the table and not as a window. The container keeps no room for a bar this thin
## and draws it over what is in the list: make the container wider than the list by SCROLL_GUTTER.
static func dress_scroll(s: ScrollContainer) -> void:
	var bar := s.get_v_scroll_bar()
	bar.custom_minimum_size.x = 4
	bar.add_theme_stylebox_override("scroll", StyleBoxEmpty.new())
	bar.add_theme_stylebox_override("scroll_focus", StyleBoxEmpty.new())
	for state: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
		var b := box(Color(GOLD, 0.45 if state == "grabber" else 0.8), Color.TRANSPARENT, 0.0, 2.0)
		b.content_margin_left = 2
		b.content_margin_right = 2
		bar.add_theme_stylebox_override(state, b)


static func panel(style: StyleBox) -> Panel:
	var p := Panel.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", style)
	return p


static func table_panel(line := HAIRLINE) -> Panel:
	return panel(box(PANEL, line))


static func number(value: int) -> String:
	var text := str(absi(value))
	var out := ""
	for i in text.length():
		if i > 0 and (text.length() - i) % 3 == 0:
			out += ","
		out += text[i]
	return ("-" if value < 0 else "") + out


static func money(value: int) -> String:
	return "$%d" % value


static func clear_cache() -> void:
	_textures.clear()
