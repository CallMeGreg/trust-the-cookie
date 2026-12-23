class_name Lesson
## The guided first run. It is a normal run with a fixed ticket, a few plates dealt on purpose and tools that open one at
## a time. Everything here is a pure function of the run, so a guided run saves and replays like any other.

const SHAPE := Content.Shape.NEIGHBORS
const TICKET: Array[int] = [7, 8, 9, 22, 23, 24]
const FORTUNE := Content.Fortune.C06
const CURSE_DAY_3 := Content.Curse.FATE_SEALED
const LAST := "done"  # the lesson after which the player is on their own


static func box_open(s: RunState) -> bool:
	return not s.lesson or s.day >= 2


static func send_back_open(s: RunState) -> bool:
	return not s.lesson or s.day >= 3 or (s.day == 2 and (s.meal_index > 0 or s.meal.size() >= 2))


static func charms_open(s: RunState) -> bool:
	return not s.lesson or s.day >= 3 or (s.day == 2 and s.phase == RunState.Phase.SHOP)


static func orders_open(s: RunState) -> bool:
	return not s.lesson or s.day >= 3


## Numbers to deal next as [number, event] pairs, or an empty array for an ordinary plate. Pairs that are no longer in the
## bag are skipped by the dealer.
static func scripted_plate(s: RunState) -> Array:
	if not s.lesson or s.meal_index != 0:
		return []
	if s.day == 1:
		match s.meal.size():
			0: return [[7, 1], [20, 1], [33, 0]]
			1: return [[16, 1], [27, 1], [35, 1]]
			2: return [[13, 0], [8, 0], [29, 0]] if _has(s, 7) else [[13, 0], [7, 0], [29, 0]]
			3: return [[18, 1], [11, 0], [30, 1]]
			4: return _two_futures(s)
	elif s.day == 2 and s.plates == 0:
		return [[22, 0], [24, 0], [12, 1]]
	elif s.day == 2 and s.meal.size() == 2 and s.send_backs == Content.SEND_BACKS:
		return _dull_plate(s)
	return []


## The last plate of the first meal: one cookie completes a run, one repeats a number, one does nothing. With 7 and 8 on the
## table both good choices score exactly 1,000.
static func _two_futures(s: RunState) -> Array:
	var twin := s.meal[3]
	var run_end := 9 if _has(s, 7) or _has(s, 8) else 8
	return [[run_end, 0], [Cookie.num(twin), 1 - mini(Cookie.event(twin), 1)], [14, 1]]


static func _dull_plate(s: RunState) -> Array:
	var made := s.meal.map(func(c: int) -> int: return Cookie.num(c))
	made.append(Cookie.num(s.box))
	var out: Array = []
	for n: int in [2, 5, 13, 16, 18, 28, 31, 34, 36, 3, 11, 15]:
		var close := made.any(func(m: int) -> bool: return absi(m - n) <= 2)
		var apart := out.all(func(o: Array) -> bool: return absi(o[0] - n) > 2)
		if not close and apart and s.heat[n] == 0 and out.size() < 3:
			out.append([n, 0])
	return out


static func _has(s: RunState, number: int) -> bool:
	return s.meal.any(func(c: int) -> bool: return Cookie.num(c) == number)
