class_name Pad
## Keyboard and gamepad focus for widgets that paint themselves. The ring never shows for touch or mouse.

static func accept(c: Control, action: Callable) -> void:
	c.focus_mode = Control.FOCUS_ALL
	var ring := Panel.new()
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.add_theme_stylebox_override("panel", GameButton.focus_ring())
	ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ring.visible = false
	ring.z_index = 6
	c.add_child(ring)
	c.focus_entered.connect(func() -> void: ring.visible = c.has_focus(true))
	c.focus_exited.connect(func() -> void: ring.visible = false)
	c.gui_input.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed("ui_accept"):
			c.accept_event()
			action.call())


## The first thing on screen worth focusing: a chosen or primary button if there is one, else whatever comes first.
static func first(root: Node) -> Control:
	var found: Array[Control] = []
	_collect(root, found)
	for c in found:
		if c is GameButton and c._look == GameButton.Look.PRIMARY:
			return c
	return found[0] if not found.is_empty() else null


static func _collect(node: Node, out: Array[Control]) -> void:
	for c in node.get_children():
		if c is Control and not c.visible:
			continue
		if c is Control and c.focus_mode == Control.FOCUS_ALL and not (c is BaseButton and c.disabled) and c.size.x > 0.0:
			out.append(c)
		_collect(c, out)
