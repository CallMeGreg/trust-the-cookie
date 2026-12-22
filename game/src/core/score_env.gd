class_name ScoreEnv
extends RefCounted
## Everything a meal needs to be scored, with values that only change between plates worked out once in prepare().

var heat := PackedInt32Array()  # by number 0..37, as printed on the ticket
var levels := PackedInt32Array()
var fortunes: Array[int] = []
var good_things_age := 0
var slots := Content.SLOTS
var curse := Content.Curse.NONE
var send_backs := 0
var last_pattern := -1
var asleep: Array[int] = []  # fortunes that do nothing this meal
var extra_base := 0
var jade_coins := 0
var dawn_cash := 0

# Derived by prepare().
var active := 0  # bit mask of awake fortunes
var doubled := 0  # bit mask of fortunes Lightning strikes twice doubles
var hot := PackedInt32Array()  # heat after curses
var silenced := 0  # the number Friday the 13th turns into a miss
var top_heat := 0
var all_heat := 0
var best_leveled := 1


func _init() -> void:
	heat.resize(38)
	levels.resize(Content.patterns.size())


func prepare() -> ScoreEnv:
	hot = heat.duplicate()
	silenced = 0
	if curse == Content.Curse.FRIDAY_13:
		silenced = hottest(hot)
		hot[silenced] = 0
	elif curse == Content.Curse.UNLUCKY_STARS:
		for n in hot.size():
			hot[n] = (hot[n] + 1) / 2
	top_heat = 0
	all_heat = 0
	for n in range(1, 37):
		top_heat = maxi(top_heat, hot[n])
		all_heat += hot[n]
	best_leveled = 1
	for p in levels.size():
		if levels[p] > 0:
			best_leveled = maxi(best_leveled, pattern_value(p))
	active = 0
	doubled = 0
	for f in fortunes:
		if not asleep.has(f):
			active |= 1 << f
	if active >> Content.Fortune.A03 & 1:
		var left := 2
		for f in fortunes:
			if left > 0 and active >> f & 1 and Content.fortunes[f].rarity != Content.Rarity.ANCIENT:
				doubled |= 1 << f
				left -= 1
	return self


## The hottest number; a tie goes to the lower one.
static func hottest(heats: PackedInt32Array) -> int:
	var best := 0
	for n in range(1, 37):
		if heats[n] > heats[best]:
			best = n
	return best


func has(f: int) -> bool:
	return active >> f & 1 == 1


## Printed value plus levels, which Bad karma ignores.
func pattern_value(p: int) -> int:
	var def := Content.patterns[p]
	return def.value if curse == Content.Curse.BAD_KARMA else def.value + levels[p] * def.per_level


func is_hit(cookie: int) -> bool:
	return hot[Cookie.num(cookie)] > 0 and not is_blank(cookie)


func is_blank(cookie: int) -> bool:
	return curse == Content.Curse.BROKEN_MIRROR and Cookie.tag(cookie) == Content.Tag.MISFORTUNE
