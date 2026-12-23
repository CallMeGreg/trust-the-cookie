class_name Coach
## The lessons of the guided first run: what each one says, what it lights up and what has to be done. Each is about something
## that is on the screen at that moment and can be used at once. They point out consequences and leave real choices alone. The
## words are always the same: crack, box, send back, hit, Heat, pattern, Luck.

## The lesson of this moment, or an empty dictionary:
##   id, at    names it, and the moment it belongs to
##   title, text, ask    `ask` is what to do; without it the lesson only has to be read
##   show      what stays lit: a control, a rectangle, or an array of controls that belong together
##   press     what may be pressed; the last of them is what an accept key presses
##   aim       which of several things to press is picked at the moment, for the arrow keys
static func step(main: Main) -> Dictionary:
	var run := App.run
	if run == null or main.screen_name != main.route():
		return {}  # on the way to somewhere else, or visiting the settings
	var lessons: Array = []
	if run.s.lesson:
		match main.screen_name:
			"dawn": lessons = _dawn(main.screen, run.s)
			"table": lessons = _table(main.screen, run)
			"check": lessons = _check(main.screen, run.s)
			"slips": lessons = _slips(main.screen, run.s)
			"shop": lessons = _shop(main.screen, run.s)
	if run.s.lesson or App.profile.taught:
		lessons.append_array(_later(main, run))
	for lesson: Dictionary in lessons:
		var over: bool = App.profile.heard.has(lesson.id) if lesson.ask == "" else App.profile.taught or not lesson.press.any(ready)
		if not over:
			lesson.at = [main.screen_name, run.s.commands.size()]
			return lesson
	return {}


## Something that can be pressed. What asks for the impossible is no lesson.
static func ready(c: Control) -> bool:
	return c.is_visible_in_tree() and not (c is BaseButton and c.disabled)


static func _tell(id: String, title: String, text: String, show: Array) -> Dictionary:
	return {"id": id, "title": title, "text": text, "ask": "", "show": show, "press": []}


static func _have(id: String, title: String, text: String, ask: String, show: Array, press: Array) -> Dictionary:
	return {"id": id, "title": title, "text": text, "ask": ask, "show": show, "press": press}


static func _dawn(d: Screen, s: RunState) -> Array:
	if s.day == 1:
		return [_have("target", "Every day asks for some Luck.",
				"Today it is %s, and you get up to three meals to make it. Fall short and the run is over." % Style.number(s.target),
				"Sit down to your first meal.", [[d._label, d._target], d._facts[0], d._go], [d._go])]
	return []


static func _table(t: Screen, run: RunController) -> Array:
	var s := run.s
	if s.meal_index > 0 or s.day > 2:
		return []
	if t._score:
		return _sum(t._score, run) if s.day == 1 and not t._score.is_telling() else []
	return _first_meal(t, run) if s.day == 1 else _second_day(t, run)


# --- Day 1 ------------------------------------------------------------------------------------------------------------

static func _first_meal(t: Screen, run: RunController) -> Array:
	var s := run.s
	var plate: PlateView = t._plate()
	var n := Cookie.num(run.option(t.picked)) if t.picked >= 0 else 0
	var press_crack := "Press Crack %d." % n
	match s.meal.size():
		0:
			var seven := _cards(t, run, func(slot: int) -> bool: return run.env().is_hit(run.option(slot)))
			if n > 0:
				return [_have("crack", "Nothing is final yet.",
						"You see what your meal would be worth with the %d in it. Crack it to add it to the meal." % n,
						press_crack, [t._crack, t._factors, seven], seven + [t._crack])]
			return [
				_tell("plate", "A plate brings three cookies.", "You crack one of them. The others are cleared away and the next plate comes.", [plate]),
				_tell("ticket", "This is your ticket.", "Six lucky numbers for the whole run. Crack a cookie with one of these numbers and it is a hit.", [t._ticket]),
				_have("pick", "7 is on your ticket.", "Picking a cookie only shows what it would do. Tap it again and you let go of it.", "Tap the 7.", [seven], seven),
			]
		1:
			return [
				_tell("meal", "One down, four to go.", "Five cracked cookies make a meal.", [t._meal]),
				_tell("factors", "Three numbers make your Luck.",
						"Every cookie adds 10 Base. A hit also adds its Heat, the little pepper, to Ticket. Then all three are multiplied.", [t._factors, t._ticket]),
				_free(t, "miss", "No lucky number this time.", "That happens. Any cookie still adds its 10 Base.", n),
			]
		2:
			var eight := _cards(t, run, func(slot: int) -> bool: return Cookie.num(run.option(slot)) == 8)
			return [_have("neighbor", "8 is a hit, and it follows your 7.", "Numbers that belong together make a pattern, and patterns are worth a lot.",
					"Tap the 8." if n == 0 else press_crack, [eight] + ([t._crack] if n > 0 else []), eight + [t._crack] if not eight.is_empty() else [])]
		3:
			var out := [_tell("patterns", "Patterns multiply everything.", "A pair doubles your Luck. Three in a row make it four times as much. Only your best pattern scores.",
					[t._factors.column(1), t._meal])]
			if [7, 8].all(func(wanted: int) -> bool: return s.meal.any(func(c: int) -> bool: return Cookie.num(c) == wanted)):
				out.append(_free(t, "gap", "7 and 8 still want a 6 or a 9.", "Neither is here, so take what you like and see what the last plate brings.", n))
			return out
		4:
			var winners := _cards(t, run, func(slot: int) -> bool: return run.clears(run.preview(slot, false).luck))
			return [
				_tell("fortune", "Here is your first fortune.", "Fortunes change how you score, for the whole run. This one adds 3 Pattern when a number repeats. You can hold five.", [t._fortunes[0]]),
				_have("futures", "Two ways to win.", _futures(run) + " What wins gets stronger.",
						"Take the %s." % " or the ".join(winners.map(func(c: CookieCard) -> String: return str(Cookie.num(c.cookie)))) if n == 0 else "Press Crack %d, or pick the other." % n,
						[winners] + ([t._crack] if n > 0 else []), winners + [t._crack] if winners.size() == 2 else []),
			]
	return []


## A real choice: any cookie on the plate.
static func _free(t: Screen, id: String, title: String, text: String, n: int) -> Dictionary:
	var cards: Array = t._plate().cards
	return _have(id, title, text, "Pick any cookie and crack it." if n == 0 else "Press Crack %d, or pick another." % n,
			[cards] + ([t._crack] if n > 0 else []), cards + [t._crack])


static func _cards(t: Screen, run: RunController, wanted: Callable) -> Array:
	var out: Array = []
	for slot in 3:
		if run.option(slot) != Cookie.NONE and wanted.call(slot):
			out.append(t._plate().cards[slot])
	return out


## "9 makes a Short run. 30 makes a Pair, which your fortune likes."
static func _futures(run: RunController) -> String:
	var parts: PackedStringArray = []
	for slot in run.options():
		var r := run.preview(slot)
		if run.clears(r.luck) and r.pattern_id != Content.Pattern.LOOSE:
			var liked := r.pattern_lines.any(func(l: Array) -> bool: return l[2] == Lesson.FORTUNE)
			parts.append("%d makes a %s%s." % [Cookie.num(run.option(slot)), Content.patterns[r.pattern_id].name, ", which your fortune likes" if liked else ""])
	return " ".join(parts)


static func _sum(v: ScoreView, run: RunController) -> Array:
	var r := run.last_result
	if run.s.outcome != RunState.Outcome.CLEARED:
		return []
	return [_have("sum", "That is how a day is won.",
			"%d Base × %d Pattern × %d Ticket is %s Luck. You needed %s." % [r.base, r.pattern, r.ticket, Style.number(r.luck), Style.number(run.s.target)],
			"Take the check.", [[v._equation, v._total, v._goal], v._go], [v._go])]


static func _check(c: Screen, s: RunState) -> Array:
	if s.day != 1:
		return []
	return [_have("growth", "What wins gets stronger.",
			"Your hits gained Heat and your pattern gained a level, for the whole run. And you got paid.",
			"Go to the shop.", [c._check, c._go], [c._go])]


## Only the first cookie is a lesson. What comes out of the next ones can also be left.
static func _slips(p: Screen, s: RunState) -> Array:
	if s.day != 1 or not p._cookie.is_broken or s.commands.any(func(c: Array) -> bool: return c[0] in ["take", "leave_slips"]):
		return []
	var keep := _have("keep", "One of these is yours.", "It works in every meal from now on. The small print says what it needs.",
			"Pick one." if p._chosen < 0 else "Keep it, or pick another.", [p._slips] + ([p._keep] if p._chosen >= 0 else []), p._slips + [p._keep])
	keep.aim = p._chosen
	return [keep]


static func _shop(p: Screen, s: RunState) -> Array:
	if s.day != 1:
		return []
	if s.sealed[0].free and not s.sealed[0].sold:  # a fresh batch costs money, and nobody may be sent to what they cannot pay
		var held: bool = p._kind == p.Item.SEALED and p._index == 0
		return [_have("sealed", "Get ready for tomorrow.", "A sealed cookie hides three fortunes, and you keep one of them. The first cookie is free.",
				"Pick the cookie." if not held else "Press Crack it.", [p._sealed[0]] + ([p._go] if held else []), [p._sealed[0]] + ([p._go] if held else []))]
	return [_tell("loop", "That was day 1 of 12.",
			"Eat, grow, shop, and come back: every day asks for more. Buy something else if you like, or save your money, and then start day 2.", [p._go, p._bar.pill])]


# --- Whenever it first comes up ---------------------------------------------------------------------------------------

## The guided run may have ended before any of these, so the runs after it explain them as well.
static func _later(main: Main, run: RunController) -> Array:
	var s := run.s
	var p := main.screen
	var out: Array = []
	if main.screen_name == "dawn" and s.curse() != Content.Curse.NONE:
		out.append(_tell("curse", "Today is cursed.",
				"Every third day one rule changes. The shop tells you which one the evening before, so you can get ready.", [p._curse]))
	if main.screen_name == "shop" and Lesson.charms_open(s) and not s.shop_charms.is_empty():
		var gift: bool = s.shop_charms[0].free and not s.shop_charms[0].sold
		out.append(_tell("charms", "Charms work once.", "You can carry two. " + ("This clover is free, and gives one more send-back on a day you need it." if gift
				else "Buy one here, and use it at the table when you need it."), [p._charms[0]] if gift else [p._charms]))
	if main.screen_name == "shop" and Lesson.orders_open(s) and not s.order_done:
		var in_rows: bool = p._orders[0].position.y == p._orders[1].position.y  # one below the other they leave no room for words
		out.append(_tell("orders", "Special orders change the odds.", "One per visit, and they last. " + ("Extra spicy is free this time: 3 more Heat on one lucky number."
				if s.free_order == Content.Order.EXTRA_SPICY else "They change your ticket, or the cookies in your bag."), [p._orders if in_rows else p._orders[0]]))
	return out


# --- Day 2 ------------------------------------------------------------------------------------------------------------

static func _second_day(t: Screen, run: RunController) -> Array:
	var s := run.s
	var hits := _cards(t, run, func(slot: int) -> bool: return run.env().is_hit(run.option(slot)))
	if s.phase == RunState.Phase.BOXING:
		if s.meal.size() > 1 or hits.is_empty():
			return []
		var answer: GameButton = t._answers[t._plate().cards.find(hits[0])]
		return [_have("box", "Meet the To-Go Box.", "It keeps one cookie for later. After a crack, an empty box asks what to keep.",
				answer.title.text + ".", [t._box, answer, hits[0]], [hits[0], answer])]
	match s.meal.size():
		0:
			if s.plates == 1 and hits.size() == 2:
				var n := Cookie.num(run.option(t.picked)) if t.picked >= 0 else 0
				return [_have("two", "Two lucky numbers, one crack.", "Crack the one you want now. The other one need not be lost.",
						"Take the %d or the %d." % hits.map(func(c: CookieCard) -> int: return Cookie.num(c.cookie)) if n == 0 else "Press Crack %d, or pick the other." % n,
						[hits] + ([t._crack] if n > 0 else []), hits + [t._crack])]
		1:
			if s.boxed():
				return [_tell("later", "%d waits for you." % Cookie.num(s.box), "Pick it on any plate and crack it, even tomorrow. While the box is full, you can swap it for a cookie on the plate.", [t._box])]
		2:
			if s.send_backs == Content.SEND_BACKS and run.can_send_back():
				return [_have("send", "Nothing you want? Send it back.", "Three new cookies come instead, and your box stays as it is. You can do this three times a day.",
						"Press Send back.", [t._plate().cards, t._send], [t._send])]
			var last := _tell(Lesson.LAST, "Now it is your table.", "Make %s Luck today. If you forget a word, the Glossary in the pause menu explains them all." % Style.number(s.target), [t._pause.get_global_rect().grow(-7.0)])
			last.next = "Let's eat"
			return [last]
	return []
