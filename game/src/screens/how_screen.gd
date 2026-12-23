extends Screen
## How a run works, on one page: the loop that every day goes through. It comes before the first run and leads into the
## lessons at the table.

const PARTS := [
	["plate", "Crack", "A plate brings three cookies. Crack one of them."],
	["meal", "Make a meal", "Five cracked cookies are a meal, and a meal makes Luck."],
	["bell", "Win the day", "Reach the day's target within three meals."],
	["shop", "Get stronger", "What won heats up, and your pay buys fortunes for tomorrow."],
]

var _bar := TopBar.new("First run")
var _title := Style.label("How a run works", 28, Style.Face.SERIF_BOLD)
var _parts: Array[Part] = []
var _loop := Loop.new()
var _foot := Style.paragraph("Twelve days win the run. Every third one is cursed.", 15, Style.Face.SANS, Style.CREAM_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
var _go := GameButton.new("Show me at the table", GameButton.Look.PRIMARY)


func build() -> void:
	add_child(_loop)
	for i in PARTS.size():
		var p := Part.new(i + 1, PARTS[i])
		_parts.append(p)
		add_child(p)
	for c: Control in [_bar, _title, _foot, _go]:
		add_child(c)
	_bar.went_back.connect(back)
	_go.pressed.connect(_start)


func arrange() -> void:
	var x := area.position.x
	var w := area.size.x
	var y := area.position.y
	var foot := Style.text_height(_foot, minf(w, 620.0), Style.px(15)) + 4.0
	if wide:
		w = minf(w, 1120.0)
		x += (area.size.x - w) / 2.0
		y += maxf((area.size.y - 560.0) / 2.0 - 10.0, 0.0)
	put(_bar, x, y, w, 34)
	y += 34.0 + (8.0 if not wide else 24.0)
	var head := maxf(Style.px(28) * 1.36, 40.0)
	put(_title, x, y, w, head)
	y += head + (10.0 if not wide else 20.0)
	put(_loop, 0, 0, size.x, size.y)
	_loop.wide = wide
	if wide:
		var gap := 34.0
		var cw := (w - gap * 3.0) / 4.0
		for i in 4:
			put(_parts[i], x + i * (cw + gap), y, cw, 292)
			_parts[i].wide = true
		y += 292.0 + 62.0
		_foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		Style.fit_paragraph(_foot, Rect2(x, y, w - 320.0, 54), 15, 10, true)
		put(_go, x + w - 290.0, y, 290, 54)
	else:
		var bottom := area.end.y - 54.0
		put(_go, x, bottom, w, 54)
		_foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		Style.fit_paragraph(_foot, Rect2(x, bottom - 14.0 - foot, w, foot), 15, 10, true)
		var gap := 17.0
		var room := bottom - 14.0 - foot - 14.0 - y
		var h := minf((room - gap * 3.0) / 4.0, 138.0)
		y += maxf((room - h * 4.0 - gap * 3.0) * 0.35, 0.0)
		for i in 4:
			put(_parts[i], x, y + i * (h + gap), w - 34.0, h)
			_parts[i].wide = false
	_loop.places = _parts.map(func(p: Part) -> Rect2: return p.get_rect())
	_loop.queue_redraw()


func enter() -> void:
	Sfx.music("title")
	Juice.arrive(_title, Vector2(0, 10), 0.0, 0.3)
	for i in 4:
		Juice.arrive(_parts[i], Vector2(36, 0), 0.1 + i * 0.16, 0.34)
		Sfx.play_any("slip_slide", 3, -4.0, 0.04, 0.1 + i * 0.16)
	_loop.shown = 0.0
	Juice.tween(self).tween_property(_loop, "shown", 1.0, 0.6 if not Juice.calm() else 0.01).set_delay(0.85)
	Juice.arrive(_foot, Vector2(0, 8), 1.1, 0.3)
	Juice.arrive(_go, Vector2(0, 14), 1.25, 0.3)


func _start() -> void:
	App.profile.start_lessons()
	App.start(RunController.begin_lesson(App.new_seed()))
	main.follow_run()


func back() -> void:
	main.show_screen("title")


func key(event: InputEvent) -> bool:
	if event.is_action("ui_accept"):
		_start()
		return true
	return false


## One part of the loop: what you do, on a slip of paper.
class Part:
	extends Paper
	var number := 1
	var picture := ""
	var heading := ""
	var wide := false:
		set(v):
			wide = v
			_place()
	var _text: Label

	func _init(number_: int, part: Array) -> void:
		super()
		number = number_
		picture = part[0]
		heading = part[1]
		_text = Style.paragraph(part[2], 14.5, Style.Face.SANS, Style.INK_SOFT)
		_text.add_theme_constant_override("line_spacing", 0)
		add_child(_text)
		accessibility_name = "%d. %s. %s" % [number, heading, part[2]]
		resized.connect(_place)

	func _picture_room() -> Rect2:
		return Rect2(12, 14, size.x - 24, size.y * 0.47) if wide else Rect2(12, 8, minf(size.x * 0.34, 122.0), size.y - 16)

	func _place() -> void:
		var p := _picture_room()
		var x := 18.0 if wide else p.end.x + 14.0
		var top := p.end.y + 44.0 if wide else maxf((size.y - Style.px(19) * 1.4 - Style.text_height(_text, size.x - x - 12.0, Style.px(14.5))) / 2.0, 6.0) + Style.px(19) * 1.4
		Style.fit_paragraph(_text, Rect2(x, top, size.x - x - 12.0, size.y - top - 6.0), 14.5, 10)
		queue_redraw()

	func _draw() -> void:
		super()
		var p := _picture_room()
		var fs := Style.px(19)
		while fs > 12 and _text.position.x + fs * 1.24 + 8.0 + Draw.width(heading, fs, Style.Face.SERIF_BOLD) > size.x - 10.0:
			fs -= 1
		var at := Vector2(_text.position.x, _text.position.y - fs * 0.72)
		var badge := fs * 0.62
		draw_circle(at + Vector2(badge, 0), badge, Style.BURGUNDY, true, -1.0, true)
		Draw.text(self, at + Vector2(badge, 0), str(number), roundi(fs * 0.74), Style.Face.BLACK, Style.CREAM)
		Draw.text(self, at + Vector2(badge * 2.0 + 8.0, 0), heading, fs, Style.Face.SERIF_BOLD, Style.BURGUNDY, HORIZONTAL_ALIGNMENT_LEFT)
		var c := p.get_center()
		var u := minf(p.size.x / 120.0, p.size.y / 96.0)
		match picture:
			"plate":
				_paint("plate", c + Vector2(0, 26) * u, 122.0 * u)
				for i in 3:
					_paint(["cookie_b", "cookie_c", "cookie_a"][i], c + Vector2((i - 1) * 35.0, 2.0 - 4.0 * (i % 2)) * u, 43.0 * u)
			"meal":
				for i in 5:
					var turn := (i - 2) * 0.09
					_slip(c + Vector2((i - 2) * 23.6, absf(i - 2) * 3.4 - 2.0) * u, 26.5 * u, turn, [7, 16, 8, 30, 9][i], i % 2 == 0)
			"bell":
				_paint("bell", c, 88.0 * u)
			"shop":
				_paint("chili", c + Vector2(37, -16) * u, 48.0 * u)
				_paint("cookie_rare", c + Vector2(-20, 0) * u, 74.0 * u)
				_paint("charm_clover", c + Vector2(35, 22) * u, 40.0 * u)

	func _paint(sprite: String, at: Vector2, width: float) -> void:
		var tex := Style.texture("sprites/%s.png" % sprite)
		var s := Vector2(width, width * tex.get_height() / tex.get_width())
		draw_texture_rect(Style.texture("sprites/%s_shadow.png" % sprite), Rect2(at - s / 2.0 + Vector2(2, 3), s), false, Color(0, 0, 0, 0.34))
		draw_texture_rect(tex, Rect2(at - s / 2.0, s), false)

	func _slip(at: Vector2, width: float, turn: float, n: int, hit: bool) -> void:
		draw_set_transform(at, turn)
		var r := Rect2(-width / 2.0, -width * 0.66, width, width * 1.32)
		var s := Style.box(Color("fffaf0"), Style.JADE_LIGHT if hit else Color(Style.INK, 0.22), 2.0 if hit else 1.0, 3.0)
		s.shadow_color = Color(0, 0, 0, 0.3)
		s.shadow_size = 3
		s.shadow_offset = Vector2(1, 2)
		draw_style_box(s, r)
		Draw.text(self, Vector2.ZERO, str(n), roundi(width * 0.6), Style.Face.BLACK, Style.BURGUNDY)
		draw_set_transform(Vector2.ZERO)


## The arrows from each part to the next, and the long one from the last back to the first.
class Loop:
	extends Control
	var wide := false
	var places: Array = []
	var shown := 1.0:
		set(v):
			shown = v
			queue_redraw()

	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if places.size() < 4:
			return
		for i in 3:
			var a: Rect2 = places[i]
			var b: Rect2 = places[i + 1]
			var at := Vector2((a.end.x + b.position.x) / 2.0, a.get_center().y) if wide else Vector2(a.position.x + a.size.x / 2.0, (a.end.y + b.position.y) / 2.0)
			Draw.icon(self, at, 18.0, Style.icon("forward" if wide else "down"), Color(Style.GOLD, clampf(shown * 4.0, 0.0, 1.0)))
		var first: Rect2 = places[0]
		var last: Rect2 = places[3]
		var path := PackedVector2Array()
		if wide:
			var low := first.end.y + 32.0
			path = _bent([Vector2(last.get_center().x, last.end.y + 4.0), Vector2(last.get_center().x, low), Vector2(first.get_center().x, low), Vector2(first.get_center().x, first.end.y + 9.0)])
		else:
			var side := first.end.x + 22.0
			path = _bent([Vector2(last.end.x + 4.0, last.get_center().y), Vector2(side, last.get_center().y), Vector2(side, first.get_center().y), Vector2(first.end.x + 9.0, first.get_center().y)])
		_trace(path)

	## The same path with round corners.
	static func _bent(p: Array) -> PackedVector2Array:
		var out := PackedVector2Array([p[0]])
		for i in [1, 2]:
			var into: Vector2 = (p[i] - p[i - 1]).normalized() * 14.0
			var away: Vector2 = (p[i + 1] - p[i]).normalized() * 14.0
			for k in 9:
				var u := k / 8.0
				out.append((p[i] - into).lerp(p[i], u).lerp(p[i].lerp(p[i] + away, u), u))
		out.append(p[3])
		return out

	func _trace(path: PackedVector2Array) -> void:
		var total := 0.0
		for i in path.size() - 1:
			total += path[i].distance_to(path[i + 1])
		var left := total * shown
		var tip := path[0]
		for i in path.size() - 1:
			var length := path[i].distance_to(path[i + 1])
			if left <= 0.0:
				break
			tip = path[i].lerp(path[i + 1], minf(left / length, 1.0))
			draw_line(path[i], tip, Style.GOLD, 2.0, true)
			left -= length
		if shown < 1.0:
			return
		var back := (path[-2] - path[-1]).normalized()
		var side := back.orthogonal()
		draw_colored_polygon(PackedVector2Array([path[-1] - back * 5.0, path[-1] + back * 5.0 + side * 5.5, path[-1] + back * 5.0 - side * 5.5]), Style.GOLD)
		var fs := Style.px(13)
		var w := Draw.width("next day", fs, Style.Face.BOLD) + 16.0
		var middle := (path[9] + path[10]) / 2.0
		draw_set_transform(middle, 0.0 if wide else -PI / 2.0)
		draw_style_box(Style.box(Color("1c0c07"), Style.GOLD, 1.0, fs * 0.85), Rect2(-w / 2.0, -fs * 0.85, w, fs * 1.7))
		Draw.text(self, Vector2.ZERO, "next day", fs, Style.Face.BOLD, Style.GOLD_LIGHT)
		draw_set_transform(Vector2.ZERO)
