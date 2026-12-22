class_name Taps
## Tells the second half of a double tap from a new tap. When the first half changed what is on screen, the second half, in the
## same place, was meant for what used to be there and must not press what has just appeared. A quick tap anywhere else counts.

const WINDOW := 0.3  # seconds
const NEAR := 44.0  # layout units

static var now := 0.0
static var again := false  # the press being handled is in the same place, or on the same key, as the one before it
static var _changed_at := -1.0
static var _changes := 0
static var _changes_before := 0  # when the current tap began
static var _at := Vector2.INF
static var _key := ""
static var _emulated := Vector2.INF  # a finger arrives twice: as a mouse button, then as itself
static var _dropped := {}  # presses that were dropped, so that their releases are dropped too


## Another screen, or a sheet that came or went.
static func changed() -> void:
	_changed_at = now
	_changes += 1


static func pass_time(delta: float) -> void:
	now += minf(delta, 0.05)  # one slow frame must not use up the window


static func just(moment: float) -> bool:
	return now - moment < WINDOW


## The app shell asks this about every event before anything else sees it.
static func must_drop(event: InputEvent) -> bool:
	var source := _source(event)
	if source == "":
		again = again and not event.is_pressed()
		return false
	if not event.is_pressed():
		return _dropped.erase(source)
	var drop := false
	if event is InputEventScreenTouch and event.position == _emulated:
		drop = _dropped.has("emulated") or _changes != _changes_before
		_emulated = Vector2.INF
	else:
		if event is InputEventMouseButton or event is InputEventScreenTouch:
			again = _at.distance_to(event.position) < NEAR
			_at = event.position
			_emulated = _at if source == "emulated" else Vector2.INF
		else:
			again = source == _key
			_key = source
		drop = again and just(_changed_at)
		_changes_before = _changes
	if drop:
		_dropped[source] = true
	else:
		_dropped.erase(source)
	return drop


static func _source(event: InputEvent) -> String:
	if event is InputEventScreenTouch:
		return "finger %d" % event.index
	if event is InputEventMouseButton and event.button_index <= MOUSE_BUTTON_MIDDLE:
		return "emulated" if event.device == InputEvent.DEVICE_ID_EMULATION else "button %d" % event.button_index
	if (event is InputEventKey or event is InputEventJoypadButton) and event.is_action("ui_accept"):
		return event.as_text()
	return ""
