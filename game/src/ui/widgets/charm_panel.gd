class_name CharmPanel
extends Control
## Using a charm. The table stays put; only the instruction and the controls change. Nothing is used up until confirmed.

signal aimed(slot: int)
signal cancelled
signal confirmed(slot: int, value: int)
signal changed

var run: RunController
var index := 0
var slot := -1
var value := -1
var _def: Content.CharmDef
var _back := Style.panel(Style.box(Color(0.075, 0.027, 0.016, 0.9), Style.GOLD, 1.6, 12.0))
var _art := Style.image(null)
var _title: Label
var _text: Label
var _choices: Array[GameButton] = []
var _use: GameButton
var _cancel: GameButton


func setup(run_: RunController, index_: int) -> void:
	run = run_
	index = index_
	_def = Content.charms[run.s.charms[index]]
	mouse_filter = MOUSE_FILTER_STOP
	_art.texture = Style.texture("sprites/charm_%s.png" % _def.key)
	_title = Style.fitted(_def.name, 16, 12, Style.Face.BLACK)
	_text = Style.paragraph(_def.effect, 14, Style.Face.SANS, Style.CREAM_SOFT)
	_use = GameButton.new("Use it", GameButton.Look.PRIMARY)
	_cancel = GameButton.new("Cancel", GameButton.Look.DARK)
	for b: GameButton in [_use, _cancel]:
		b.custom_minimum_size.y = 44
	for c: Control in [_back, _art, _title, _text, _use, _cancel]:
		add_child(c)
	_use.pressed.connect(_confirm)
	_cancel.pressed.connect(func() -> void: cancelled.emit())
	_refresh()


func aim(target: int) -> void:
	if not _def.targets_cookie or run.option(target) == Cookie.NONE:
		return
	Haptics.tap(Haptics.Tap.SELECT)
	Sfx.play("select")
	show_aim(target, -1)


func show_aim(target: int, value_: int) -> void:
	if target == -1:
		return
	slot = target
	value = value_
	aimed.emit(slot)
	for b in _choices:
		b.queue_free()
	_choices.clear()
	var c := run.option(slot)
	match _def.id:
		Content.Charm.HORSESHOE:
			for n: int in [Cookie.num(c) - 1, Cookie.num(c) + 1]:
				if n >= 1 and n <= 36:
					_add_choice(str(n), n, ("down 1" if n < Cookie.num(c) else "up 1") + (", lucky" if run.env().hot[n] > 0 else ""))
		Content.Charm.WISHBONE:
			var seen: Array[int] = []
			for m in run.s.meal:
				var n := Cookie.num(m)
				if n != Cookie.num(c) and not seen.has(n):
					seen.append(n)
					_add_choice(str(n), n, "lucky" if run.env().hot[n] > 0 else "")
		Content.Charm.THREAD:
			for t in 5:
				if t != Cookie.tag(c):
					_add_choice("", t, "", "tag_%d" % t)
	_refresh()


## 1 to 4 or left/right aim, up/down change the value, accept confirms.
func key(event: InputEvent) -> bool:
	if event.is_action("ui_accept") or (event is InputEventJoypadButton and event.button_index == JOY_BUTTON_A):
		if not _use.disabled:
			_confirm()
		elif slot < 0 and _def.targets_cookie:
			aim(run.options()[0])
		return true
	if not _def.targets_cookie:
		return false
	if event is InputEventKey and event.keycode >= KEY_1 and event.keycode <= KEY_4:
		if run.option(event.keycode - KEY_1) != Cookie.NONE:
			aim(event.keycode - KEY_1)
		return true
	for step: Array in [["ui_left", -1], ["ui_right", 1]]:
		if event.is_action(step[0]):
			var order := run.options()
			aim(order[posmod(order.find(slot) + step[1], order.size())])
			return true
	for step: Array in [["ui_up", -1], ["ui_down", 1]]:
		if event.is_action(step[0]) and not _choices.is_empty():
			var at := _choices.find_custom(func(b: GameButton) -> bool: return b.get_meta("value") == value)
			value = _choices[posmod(at + step[1], _choices.size())].get_meta("value")
			_refresh()
			return true
	return false


func _add_choice(text: String, v: int, sub := "", icon := "") -> void:
	var b := GameButton.new(text, GameButton.Look.DARK, sub, icon)
	if icon != "":
		b.accessibility_name = Content.TAG_NAMES[v]
		b.tooltip_text = Content.TAG_NAMES[v]
	b.pressed.connect(func() -> void:
		value = v
		_refresh())
	b.custom_minimum_size.y = 44
	b.set_meta("value", v)
	_choices.append(b)
	add_child(b)


func _needs_value() -> bool:
	return _def.id in [Content.Charm.HORSESHOE, Content.Charm.WISHBONE, Content.Charm.THREAD]


func _problem() -> String:
	if _def.id == Content.Charm.WISHBONE and run.s.meal.is_empty():
		return "Crack a cookie first: the Wishbone copies a number already in the meal."
	return ""


func is_ready() -> bool:
	return _problem() == "" and (not _def.targets_cookie or slot >= 0) and (not _needs_value() or value >= 0)


## The meal with this charm used, or null while there is nothing to show yet.
func preview() -> ScoreResult:
	return run.preview_charm(index, slot, maxi(value, 0)) if is_ready() else null


func _refresh() -> void:
	var ready := is_ready()
	_use.disabled = not ready
	changed.emit()
	if _problem() != "":
		_text.text = _problem()
	elif not _def.targets_cookie:
		_text.text = _def.effect
	elif slot < 0:
		_text.text = _def.effect + " Choose a cookie."
	elif _def.id == Content.Charm.CAT:
		_text.text = "%s becomes Misfortune." % Cookie.describe(run.option(slot))
	elif not ready:
		_text.text = "Change %s to:" % Cookie.describe(run.option(slot))
	elif _def.id == Content.Charm.THREAD:
		_text.text = "%s becomes %s." % [Cookie.describe(run.option(slot)), Content.TAG_NAMES[value]]
	else:
		_text.text = "%d becomes %d." % [Cookie.num(run.option(slot)), value]
	for b in _choices:
		b.highlight(b.get_meta("value") == value)
	_use.set_text_pair("Use the " + _def.name.get_slice(" ", _def.name.get_slice_count(" ") - 1).to_lower() if _def.id != Content.Charm.CLOVER else "Use the clover")
	_place()


func _confirm() -> void:
	if run.use_charm(index, slot, maxi(value, 0)):
		confirmed.emit(slot, value)


func arrange(r: Rect2) -> void:
	position = r.position
	size = r.size
	_place()


func _place() -> void:
	_back.size = size
	var pad := 12.0
	var roomy := size.y > 175.0
	var art := 46.0 if roomy else 38.0
	_art.position = Vector2(pad, pad)
	_art.size = Vector2(art, art)
	_title.position = Vector2(pad * 2.0 + art, pad - 2.0)
	_title.size = Vector2(size.x - pad * 3.0 - art, 24)
	var bh := 48.0 if roomy else 46.0
	var by := size.y - pad - bh
	var h := bh - 2.0
	var top := by - 8.0 - (h if not _choices.is_empty() else 0.0)
	Style.fit_paragraph(_text, Rect2(pad * 2.0 + art, pad + 21.0, size.x - pad * 3.0 - art, top - pad - 23.0), 14, 10)
	_cancel.position = Vector2(pad, by)
	_cancel.size = Vector2((size.x - pad * 3.0) * 0.36, bh)
	_use.position = Vector2(pad * 2.0 + _cancel.size.x, by)
	_use.size = Vector2((size.x - pad * 3.0) * 0.64, bh)
	if _choices.is_empty():
		return
	var gap := 8.0
	var w := minf((size.x - pad * 2.0 - gap * (_choices.size() - 1)) / _choices.size(), 96.0)
	var x := (size.x - (w * _choices.size() + gap * (_choices.size() - 1))) / 2.0
	for i in _choices.size():
		_choices[i].position = Vector2(x + i * (w + gap), top)
		_choices[i].size = Vector2(w, h)
