extends Node
## Touch feedback. iOS uses a small native plugin (game/ios/plugins/cookie_haptics) because the engine can only play a
## continuous buzz, and a crack should be one dry tick. Everything else falls back to the engine's vibration.

enum Tap { SOFT, LIGHT, MEDIUM, HEAVY, RIGID, SELECT, SUCCESS, WARNING }

## duration in ms, strength; used when the native plugin is missing
const FALLBACK := {
	Tap.SOFT: [10, 0.25], Tap.LIGHT: [12, 0.4], Tap.MEDIUM: [16, 0.6], Tap.HEAVY: [24, 0.9], Tap.RIGID: [10, 0.8],
	Tap.SELECT: [8, 0.2], Tap.SUCCESS: [36, 0.7], Tap.WARNING: [30, 0.5],
}

var hushed := false
var _native: Object


func _ready() -> void:
	if Engine.has_singleton("CookieHaptics"):
		_native = Engine.get_singleton("CookieHaptics")


func on() -> bool:
	return App.settings.values.haptics and (OS.has_feature("mobile") or _native != null)


func tap(kind: Tap) -> void:
	if hushed or not on():
		return
	if _native:
		_native.call("tap", kind)
	else:
		Input.vibrate_handheld(FALLBACK[kind][0], FALLBACK[kind][1])


## The crack: a sharp transient, then a soft one as the crumbs land. A hit adds weight.
func crack(hit: bool) -> void:
	if not on():
		return
	if _native:
		_native.call("transient", 0.9 if hit else 0.7, 0.85, 0.0)
		_native.call("transient", 0.45 if hit else 0.25, 0.2, 0.05)
	else:
		Input.vibrate_handheld(FALLBACK[Tap.MEDIUM if hit else Tap.LIGHT][0], FALLBACK[Tap.MEDIUM if hit else Tap.LIGHT][1])


## Lucky Break: a long swell.
func swell(seconds: float) -> void:
	if hushed or not on():
		return
	if _native:
		_native.call("swell", seconds, 0.8)
	else:
		Input.vibrate_handheld(int(seconds * 1000.0), 0.5)
