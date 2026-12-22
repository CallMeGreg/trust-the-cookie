class_name GameButton
extends Button

enum Look { PRIMARY, DARK, GHOST }

var title: Label
var sub: Label
var glyph: TextureRect
var quiet := false  # the crack makes its own sound
var _look: Look
var _deaf := false


func _init(text_: String, look := Look.DARK, sub_ := "", icon_ := "") -> void:
	_look = look
	focus_mode = FOCUS_ALL
	custom_minimum_size = Vector2(44, 50)
	action_mode = ACTION_MODE_BUTTON_RELEASE
	accessibility_name = text_ if sub_ == "" else text_ + ", " + sub_
	title = Style.fitted(text_, 16, 10, Style.Face.BOLD, Style.CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	sub = Style.fitted(sub_, 12, 8, Style.Face.SANS, Style.CREAM_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
	add_child(title)
	add_child(sub)
	if icon_ != "":
		glyph = Style.image(Style.icon(icon_), Style.GOLD)
		add_child(glyph)
	var paint := func(state: String, top: Color, line: Color) -> void:
		var s := Style.box(top, line, 1.4 if look == Look.PRIMARY else 1.0, 11.0)
		if look == Look.PRIMARY:
			s.shadow_color = Color(0, 0, 0, 0.38)
			s.shadow_size = 4
			s.shadow_offset = Vector2(1, 3)
		add_theme_stylebox_override(state, s)
	match look:
		Look.PRIMARY:
			paint.call("normal", Color("8d2639"), Color("d9a24a"))
			paint.call("hover", Color("9f2d43"), Color("efc274"))
			paint.call("pressed", Color("6d1b2b"), Color("d9a24a"))
			paint.call("disabled", Color("4a2a26"), Color(0.6, 0.45, 0.3, 0.35))
		Look.DARK:
			paint.call("normal", Color(0.08, 0.03, 0.02, 0.72), Style.HAIRLINE)
			paint.call("hover", Color(0.16, 0.07, 0.045, 0.82), Color(Style.GOLD, 0.6))
			paint.call("pressed", Color(0.04, 0.012, 0.008, 0.9), Style.HAIRLINE)
			paint.call("disabled", Color(0.08, 0.03, 0.02, 0.4), Color(Style.HAIRLINE, 0.18))
		Look.GHOST:
			paint.call("normal", Color.TRANSPARENT, Color.TRANSPARENT)
			paint.call("hover", Color(1, 0.9, 0.7, 0.06), Color.TRANSPARENT)
			paint.call("pressed", Color(0, 0, 0, 0.2), Color.TRANSPARENT)
			paint.call("disabled", Color.TRANSPARENT, Color.TRANSPARENT)
	add_theme_stylebox_override("focus", focus_ring())
	button_down.connect(_on_down)
	pressed.connect(func() -> void: GameButton.drop_click_focus(self))
	button_up.connect(func() -> void: Juice.pop(self, 0.02, 0.18))
	resized.connect(_place)


static func focus_ring() -> StyleBoxFlat:
	var f := Style.box(Color.TRANSPARENT, Style.GOLD_LIGHT, 2.0, 13.0)
	f.draw_center = false
	f.set_expand_margin_all(3)
	return f


## A button that was clicked keeps focus invisibly, and the next Enter would press it again.
static func drop_click_focus(c: Control) -> void:
	if c.is_inside_tree() and c.has_focus() and not c.has_focus(true):
		c.release_focus()


## Ignores presses for a moment, so a double tap never presses what the button has just turned into.
func rest(seconds := 0.3) -> void:
	if not is_inside_tree():
		return
	_deaf = true
	get_tree().create_timer(seconds).timeout.connect(func() -> void: _deaf = false)


func _gui_input(event: InputEvent) -> void:
	if _deaf and event.is_pressed():
		accept_event()


func set_text_pair(text_: String, sub_ := "") -> void:
	if text_ != title.text or sub_ != sub.text:
		rest()
	title.text = text_
	sub.text = sub_
	accessibility_name = text_ if sub_ == "" else text_ + ", " + sub_
	_place()


## A steady gold edge that says "this is the way out", used when sending back is the only way to clear the day.
func highlight(on: bool) -> void:
	if on == has_meta("lit"):
		return
	if on:
		set_meta("lit", true)
		var s := Style.box(Color(0.16, 0.08, 0.03, 0.86), Style.GOLD, 2.4, 11.0)
		s.shadow_color = Color(Style.GOLD, 0.35)
		s.shadow_size = 7
		add_theme_stylebox_override("normal", s)
	else:
		remove_meta("lit")
		add_theme_stylebox_override("normal", Style.box(Color(0.08, 0.03, 0.02, 0.72), Style.HAIRLINE, 1.0, 11.0))


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAW:
		title.modulate.a = 0.42 if disabled else 1.0
		sub.modulate.a = title.modulate.a
		if glyph:
			glyph.modulate.a = title.modulate.a


func _place() -> void:
	var has_sub := sub.text != ""
	var left := 10.0
	if glyph:
		glyph.size = Vector2.ONE * minf(24.0, size.y * 0.42)
		if size.y < 60.0:
			var w := Draw.width(title.text, Style.px(16), Style.Face.BOLD) + glyph.size.x + 8.0
			glyph.position = Vector2(maxf((size.x - w) / 2.0, 10.0), (size.y - glyph.size.y) / 2.0)
			left = glyph.position.x + glyph.size.x + 8.0
			title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			title.position = Vector2(left, 0)
			title.size = Vector2(size.x - left - 4.0, size.y)
			sub.visible = false
			return
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub.visible = true
		glyph.position = Vector2((size.x - glyph.size.x) / 2.0, size.y * 0.13)
		title.position = Vector2(4, size.y * 0.46)
		title.size = Vector2(size.x - 8, size.y * 0.27)
		sub.position = Vector2(4, size.y * 0.70)
		sub.size = Vector2(size.x - 8, size.y * 0.22)
		return
	title.position = Vector2(left, size.y * 0.12 if has_sub else 0.0)
	title.size = Vector2(size.x - left * 2.0, size.y * 0.44 if has_sub else size.y)
	sub.position = Vector2(left, size.y * 0.53)
	sub.size = Vector2(size.x - left * 2.0, size.y * 0.34)


func _on_down() -> void:
	if not quiet:
		Haptics.tap(Haptics.Tap.LIGHT if _look != Look.PRIMARY else Haptics.Tap.MEDIUM)
		Sfx.play("button_primary" if _look == Look.PRIMARY else "button")
	if not Juice.calm():
		Juice.enable(self)
		Juice.tween(self).tween_property(self, "offset_transform_scale", Vector2.ONE * 0.975, 0.05)


## An icon-only button with a full 44-point target.
class Glyph:
	extends Button

	var _icon: Texture2D
	var tint := Style.CREAM

	func _init(icon_: String, label_: String) -> void:
		_icon = Style.icon(icon_)
		accessibility_name = label_
		tooltip_text = label_
		custom_minimum_size = Vector2(50, 50)  # 44 points even on the smallest phone, where the layout is scaled down
		pressed.connect(func() -> void: GameButton.drop_click_focus(self))
		for state: String in ["normal", "hover", "pressed", "disabled"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		add_theme_stylebox_override("focus", GameButton.focus_ring())
		button_down.connect(func() -> void:
			Haptics.tap(Haptics.Tap.LIGHT)
			Sfx.play("button"))
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)

	func _draw() -> void:
		var c := tint.lightened(0.25) if is_hovered() else tint
		Draw.icon(self, size / 2.0, 22.0 if button_pressed else 23.0, _icon, Color(c, 0.35) if disabled else c)
