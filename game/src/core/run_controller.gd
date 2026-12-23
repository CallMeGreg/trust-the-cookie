class_name RunController
extends RefCounted
## The only thing that changes a run. Every command checks that it is allowed, applies itself, records itself and then
## emits `committed` so the game can save. A rejected command changes nothing and returns false or an empty result.

signal committed(command: String)

const BOX_SLOT := 3
const Phase := RunState.Phase
const Outcome := RunState.Outcome
const Curse := Content.Curse
const Stream := RngStream.Id

var s: RunState
var last_result: ScoreResult  # the meal that was just scored
var _env: ScoreEnv


func _init(state: RunState) -> void:
	s = state
	if not s.meals.is_empty() and s.phase in [Phase.SCORED, Phase.CHECK, Phase.HOUSE, Phase.OVER, Phase.WON]:
		last_result = ScoreResult.from_dict(s.meals[-1])


# --- Starting a run ---------------------------------------------------------------------------------------------------

## What a new run offers: one ticket of each shape, three Common fortunes and the first curse. Depends only on the seed.
static func offer(seed_text: String, seat: int) -> Dictionary:
	var seed_value := RngStream.hash_text(seed_text)
	var tickets: Array = []
	for shape in Content.shapes.size():
		tickets.append(make_ticket(shape, RngStream.new(seed_value, 0, Stream.TICKET, shape)))
	var fortunes := pick_fortunes(Content.Rarity.COMMON, 3, [], seed_value, 0, Stream.FIRST_FORTUNE, 0)
	return {"tickets": tickets, "fortunes": fortunes, "curse": roll_curses(seed_value, seat)[3]}


static func begin(seed_text: String, seat: int, shape: int, fortune: int) -> RunController:
	var st := RunState.new()
	st.seed_text = seed_text
	st.seed_value = RngStream.hash_text(seed_text)
	st.seat = seat
	st.shape = shape
	st.curses = roll_curses(st.seed_value, seat)
	st.ticket.assign(offer(seed_text, seat).tickets[shape])
	if shape == Content.Shape.SCATTER:
		st.cash += Content.SCATTER_CASH
	return _open(st, fortune)


static func begin_lesson(seed_text: String) -> RunController:
	var st := RunState.new()
	st.seed_text = seed_text
	st.seed_value = RngStream.hash_text(seed_text)
	st.lesson = true
	st.shape = Lesson.SHAPE
	st.curses = roll_curses(st.seed_value, 1)
	if st.curses[6] == Lesson.CURSE_DAY_3:
		st.curses[6] = st.curses[3]
	st.curses[3] = Lesson.CURSE_DAY_3
	st.ticket.assign(Lesson.TICKET)
	return _open(st, Lesson.FORTUNE)


static func _open(st: RunState, fortune: int) -> RunController:
	for n in st.ticket:
		st.heat[n] = Content.START_HEAT
	st.bag.assign(Content.fresh_bag())
	st.next_uid = st.bag.size() + 1
	st.first_fortune = fortune
	var run := RunController.new(st)
	run._install(fortune, -1)
	run._dawn()
	return run


static func make_ticket(shape: int, rng: RngStream) -> Array[int]:
	var out: Array[int] = []
	match shape:
		Content.Shape.NEIGHBORS:
			var a := 1 + rng.below(34)
			var b := a
			while absi(b - a) < 4:
				b = 1 + rng.below(34)
			out.assign([a, a + 1, a + 2, b, b + 1, b + 2])
		Content.Shape.LADDER:
			var step := 2 + rng.below(5)
			var first := 1 + rng.below(36 - 5 * step)
			for i in 6:
				out.append(first + i * step)
		Content.Shape.SCATTER:
			while out.is_empty():
				var six: Array = rng.shuffled(range(1, 37)).slice(0, 6)
				six.sort()
				var odd: int = six.reduce(func(acc: int, n: int) -> int: return acc + (n & 1), 0)
				var apart := range(1, 6).all(func(i: int) -> bool: return six[i] - six[i - 1] >= 3)
				if apart and odd >= 2 and odd <= 4:
					out.assign(six)
	out.sort()
	return out


static func roll_curses(seed_value: int, seat: int) -> Dictionary:
	var rng := RngStream.new(seed_value, 0, Stream.CURSE)
	var minor := rng.shuffled(Content.MINOR_CURSES)
	var major := rng.shuffled(Content.MAJOR_CURSES)
	var finale: int = Content.FINALE_CURSES[rng.below(Content.FINALE_CURSES.size())]
	if seat >= 5:
		return {3: major[0], 6: major[1], 9: major[2], 12: finale}
	return {3: minor[0], 6: minor[1], 9: major[0], 12: finale}


static func target_for(day: int, seat: int) -> int:
	var t := Content.TARGETS[day - 1]
	return t * 5 / 4 if seat >= 3 else t


## Picks by sorted key, so owning or not owning one fortune never reshuffles the rest.
static func pick_fortunes(rarity: int, amount: int, owned: Array, seed_value: int, day: int, stream: int, salt: int) -> Array[int]:
	var pool := Content.fortunes_of(rarity).filter(func(f: int) -> bool: return not owned.has(f))
	var key := func(f: int) -> int: return RngStream.sort_key(seed_value, day, stream, salt * 64 + f)
	pool.sort_custom(func(a: int, b: int) -> bool: return key.call(a) < key.call(b))
	var out: Array[int] = []
	out.assign(pool.slice(0, amount))
	return out


# --- Questions --------------------------------------------------------------------------------------------------------

func env() -> ScoreEnv:
	if _env == null:
		_env = _make_env(s.send_backs)
	return _env


func plate_size() -> int:
	return 2 if s.curse() == Curse.MERCURY else 3


func option(slot: int) -> int:
	return s.box if slot == BOX_SLOT else (s.plate[slot] if slot >= 0 and slot < s.plate.size() else Cookie.NONE)


## Slots that hold a cookie: the plate, then the box.
func options() -> Array[int]:
	var out: Array[int] = []
	for slot in 4:
		if option(slot) != Cookie.NONE:
			out.append(slot)
	return out


func standing() -> ScoreResult:
	return Scoring.score(env(), s.meal, true)


func preview(slot: int, itemize := true) -> ScoreResult:
	return Scoring.score(env(), _with(s.meal, option(slot)), itemize)


## Luck still missing before this meal is counted.
func need() -> int:
	return s.target if s.curse() == Curse.LAST_WORD else maxi(s.target - s.total, 0)


func clears(luck: int) -> bool:
	return luck >= need()


func can_send_back() -> bool:
	return s.phase == Phase.TABLE and s.send_backs > 0 and Lesson.send_back_open(s) and s.queue.size() - s.dealt >= plate_size()


func is_last_cookie() -> bool:
	return s.meal.size() == Content.MEAL_SIZE - 1 and s.phase == Phase.TABLE


## Known odds for the fifth cookie: how many of the cookies left in the bag would clear the day after a send-back, which
## numbers they are, and the chance that a fresh plate holds at least one. `box` is true when spending the send-back is
## itself enough to make the boxed cookie clear, which Nothing ventured can do.
func odds() -> Dictionary:
	var left := s.remaining()
	var after := env() if s.send_backs == 0 else _make_env(s.send_backs - 1)
	var outs := 0
	var numbers: Array[int] = []
	for c in left:
		if clears(Scoring.score(after, _with(s.meal, c)).luck):
			outs += 1
			if not numbers.has(Cookie.num(c)):
				numbers.append(Cookie.num(c))
	var box := s.send_backs > 0 and s.box_before != Cookie.NONE and clears(Scoring.score(after, _with(s.meal, s.box_before)).luck)
	return {"left": left.size(), "outs": outs, "numbers": numbers, "box": box,
		"chance": 1.0 if box else plate_chance(left.size(), outs, plate_size())}


## What would get stronger if this cookie completed the meal and cleared the day.
func growth_if_cracked(slot: int) -> Dictionary:
	var meal := _with(s.meal, option(slot))
	var warm: Array[int] = []
	for n in s.ticket:
		if meal.any(func(c: int) -> bool: return Cookie.num(c) == n):
			warm.append(n)
	return {"heat": warm, "pattern": Scoring.score(env(), meal).pattern_id}


## The meal as it would score with a charm used: with the changed cookie cracked, or as it stands for charms that change
## none. Nothing is spent.
func preview_charm(index: int, slot := -1, value := 0) -> ScoreResult:
	var charm := s.charms[index]
	var e := _make_env(s.send_backs + (1 if charm == Content.Charm.CLOVER else 0))
	var cookie := option(slot)
	match charm:
		Content.Charm.PENNY: e.extra_base += 25
		Content.Charm.JADE: e.jade_coins += 1
		Content.Charm.CAT:
			e.extra_base += 20
			cookie = Cookie.with_tag(cookie, Content.Tag.MISFORTUNE)
		Content.Charm.THREAD: cookie = Cookie.with_tag(cookie, value)
		Content.Charm.HORSESHOE, Content.Charm.WISHBONE: cookie = Cookie.with_num(cookie, value)
	return Scoring.score(e, _with(s.meal, cookie) if option(slot) != Cookie.NONE else s.meal, true)


static func plate_chance(left: int, outs: int, size: int) -> float:
	var miss := 1.0
	for i in size:
		if left - i <= 0:
			break
		miss *= maxf(float(left - outs - i), 0.0) / float(left - i)
	return 1.0 - miss


## Patterns that one more cookie would complete, best first, using only numbers that are really left. Each entry is
## {pattern, numbers}. Pass the cookie being previewed, or Cookie.NONE.
func one_away(cookie := Cookie.NONE) -> Array:
	var meal := _with(s.meal, cookie) if cookie != Cookie.NONE else s.meal.duplicate()
	if meal.size() >= Content.MEAL_SIZE or meal.size() < 1:
		return []
	var e := env()
	var three := e.has(Content.Fortune.R02)
	var now := Scoring.patterns_of(meal, three)
	var floor_value := 0
	for p in Content.patterns.size():
		if now >> p & 1:
			floor_value = maxi(floor_value, e.pattern_value(p))
	var available := {}
	for c in s.remaining() + s.plate + [s.box]:
		if c != Cookie.NONE and c != cookie:
			available[Cookie.num(c)] = true
	var found := {}
	for n: int in available:
		var made := Scoring.patterns_of(_with(meal, Cookie.make(n, 0, 0, 0)), three) & ~now
		for p in Content.patterns.size():
			if made >> p & 1 and e.pattern_value(p) > floor_value:
				if not found.has(p):
					found[p] = []
				found[p].append(n)
	var out: Array = []
	for p: int in found:
		found[p].sort()
		out.append({"pattern": p, "numbers": found[p]})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return e.pattern_value(a.pattern) > e.pattern_value(b.pattern))
	return out


## Tags light up only once something you own, or today's curse, cares about them.
func tag_interest() -> int:
	var mask := 0
	for f in s.fortunes:
		mask |= Content.FORTUNE_TAGS.get(f, 0)
	for c in s.charms:
		if c == Content.Charm.CAT:
			mask |= 1 << Content.Tag.MISFORTUNE
	if s.curse() == Curse.BROKEN_MIRROR:
		mask |= 1 << Content.Tag.MISFORTUNE
	return mask


## Patterns the pattern card should list. Triples and better stay hidden until the bag or a charm can make them.
func visible_patterns() -> Array[int]:
	var copies := {}
	var most := 0
	for c in s.bag:
		copies[Cookie.num(c)] = copies.get(Cookie.num(c), 0) + 1
		most = maxi(most, copies[Cookie.num(c)])
	for c in s.charms:
		if c == Content.Charm.WISHBONE or c == Content.Charm.HORSESHOE:
			most += 1
	var needs := {Content.Pattern.TRIPLE: 3, Content.Pattern.FULL_HOUSE: 3, Content.Pattern.FOUR: 4, Content.Pattern.FIVE: 5}
	var out: Array[int] = []
	for p in range(1, Content.patterns.size()):
		if most >= needs.get(p, 0) or s.levels[p] > 0:
			out.append(p)
	return out


func upcoming() -> Array:
	var out: Array = []
	for i in s.peek:
		out.append(s.queue.slice(s.dealt + i * plate_size(), s.dealt + (i + 1) * plate_size()))
	return out


func price_cookie(i: int) -> int:
	return 0 if s.sealed[i].free else Content.PRICE[s.sealed[i].rarity]


func price_slip() -> int:
	return Content.PRICE[Content.fortunes[s.open_slip.fortune].rarity] + Content.SLIP_MARKUP


func price_charm(i: int) -> int:
	return 0 if s.shop_charms[i].free else Content.charms[s.shop_charms[i].charm].price


func price_order(kind: int) -> int:
	return 0 if s.free_order == kind else Content.ORDER_PRICE + s.orders[kind]


func price_restock() -> int:
	return Content.RESTOCK_PRICE + s.restocks


## An empty string when the order is allowed, or the reason it is not.
func order_problem(kind: int, a: int, b := 0) -> String:
	if a < 1 or a > 36:
		return "Choose a number."
	match kind:
		Content.Order.EXTRA_SPICY:
			if s.heat[a] == 0:
				return "Choose a number on your ticket."
		Content.Order.EIGHTY_SIX:
			if s.heat[a] > 0 or (b > 0 and s.heat[b] > 0):
				return "Numbers on your ticket can't be removed."
			if b < 1 or b > 36 or a == b:
				return "Choose two different numbers."
			if copies_in_bag(a) == 0 or copies_in_bag(b) == 0:
				return "That number is already gone."
			if s.bag.size() - copies_in_bag(a) - copies_in_bag(b) < Content.MIN_BAG:
				return "The bag can't go below %d cookies." % Content.MIN_BAG
		Content.Order.SUBSTITUTION:
			if s.heat[a] == 0:
				return "Choose the lucky number to give up."
			if b < 1 or b > 36 or s.heat[b] > 0:
				return "Choose a number that is not on your ticket."
	return ""


func copies_in_bag(number: int) -> int:
	return s.bag.reduce(func(acc: int, c: int) -> int: return acc + int(Cookie.num(c) == number), 0)


# --- At the table -----------------------------------------------------------------------------------------------------

func sit_down() -> bool:
	if s.phase != Phase.DAWN:
		return false
	_begin_meal(0)
	return _commit("sit")


## Trades places between a plate cookie and the box. Whatever is in the box when a cookie is cracked is what you keep.
func swap_box(slot: int) -> bool:
	if s.phase != Phase.TABLE or slot < 0 or slot >= BOX_SLOT or not Lesson.box_open(s) or s.plate[slot] == Cookie.NONE:
		return false
	var was := s.box
	s.box = s.plate[slot]
	s.plate[slot] = was
	return _commit("swap", slot)


## Cracks a cookie into the meal. If the box is empty afterwards the run waits for keep() or leave(), except after the fifth:
## that one completes the meal, and a cookie for the next one is boxed before it.
func crack(slot: int) -> bool:
	if s.phase != Phase.TABLE or option(slot) == Cookie.NONE:
		return false
	if is_last_cookie():
		var o := odds()
		s.last_left = o.left
		s.last_outs = o.outs
	s.meal.append(option(slot))
	s.cracks += 1
	if slot == BOX_SLOT:
		s.box = Cookie.NONE
	else:
		s.plate[slot] = Cookie.NONE
	_env = null
	if s.box == Cookie.NONE and s.meal.size() < Content.MEAL_SIZE and Lesson.box_open(s) and s.plate.any(func(c: int) -> bool: return c != Cookie.NONE):
		s.phase = Phase.BOXING
	else:
		_clear_plate()
	return _commit("crack", slot)


func keep(slot: int) -> bool:
	if s.phase != Phase.BOXING or slot < 0 or slot >= BOX_SLOT or s.plate[slot] == Cookie.NONE:
		return false
	s.box = s.plate[slot]
	_clear_plate()
	return _commit("keep", slot)


func leave() -> bool:
	if s.phase != Phase.BOXING:
		return false
	_clear_plate()
	return _commit("leave")


## Clears the plate and deals a new one. The box goes back to what it held when the plate arrived.
func send_back() -> bool:
	if not can_send_back():
		return false
	s.send_backs -= 1
	s.box = s.box_before
	_env = null
	_deal()
	return _commit("send")


## `slot` is the target cookie for charms that change one; `value` is the new tag, the new number or the number to copy.
func use_charm(index: int, slot := -1, value := 0) -> bool:
	if s.phase != Phase.TABLE or index < 0 or index >= s.charms.size() or s.curse() == Curse.FATE_SEALED:
		return false
	var charm := s.charms[index]
	var cookie := option(slot)
	if Content.charms[charm].targets_cookie and cookie == Cookie.NONE:
		return false
	match charm:
		Content.Charm.CLOVER:
			s.send_backs += 1
		Content.Charm.PENNY:
			s.extra_base += 25
		Content.Charm.CRYSTAL:
			s.peek = 2
		Content.Charm.THREAD:
			if value < 0 or value > 4 or value == Cookie.tag(cookie):
				return false
			_change(slot, Cookie.with_tag(cookie, value))
		Content.Charm.CAT:
			s.extra_base += 20
			_change(slot, Cookie.with_tag(cookie, Content.Tag.MISFORTUNE))
		Content.Charm.HORSESHOE:
			if value < 1 or value > 36 or absi(value - Cookie.num(cookie)) != 1:
				return false
			_change(slot, Cookie.with_num(cookie, value))
		Content.Charm.WISHBONE:
			if not s.meal.any(func(c: int) -> bool: return Cookie.num(c) == value) or value == Cookie.num(cookie):
				return false
			_change(slot, Cookie.with_num(cookie, value))
		Content.Charm.JADE:
			s.jade_coins += 1
	s.charms.remove_at(index)
	_env = null
	return _commit("charm", index, slot, value)


## Moves on from any screen that only shows something: a scored meal, the check, On the house.
func proceed() -> bool:
	match s.phase:
		Phase.SCORED:
			match s.outcome:
				Outcome.NEXT_MEAL:
					_begin_meal(s.meal_index + 1)
				Outcome.CLEARED:
					s.phase = Phase.CHECK
				Outcome.HOUSE:
					s.phase = Phase.HOUSE
				Outcome.OVER:
					s.phase = Phase.OVER
		Phase.CHECK:
			if s.day == Content.DAYS:
				s.phase = Phase.WON
			else:
				_open_shop()
		Phase.HOUSE:
			_open_shop()
		_:
			return false
	return _commit("next")


func give_up() -> bool:
	if s.phase in [Phase.OVER, Phase.WON]:
		return false
	s.gave_up = true
	s.phase = Phase.OVER
	return _commit("give_up")


func write_fortune(text: String) -> bool:
	if s.phase != Phase.WON:
		return false
	s.written = text.strip_edges().left(60)
	return _commit("write")


# --- In the shop ------------------------------------------------------------------------------------------------------

func buy_cookie(i: int) -> bool:
	if s.phase != Phase.SHOP or i < 0 or i >= s.sealed.size() or s.sealed[i].sold or s.cash < price_cookie(i):
		return false
	s.cash -= price_cookie(i)
	s.sealed[i].sold = true
	s.slips_rarity = s.sealed[i].rarity
	s.slips = pick_fortunes(s.slips_rarity, Content.SLIPS_PER_COOKIE, s.fortunes, s.seed_value, s.day, Stream.SLIPS, s.restocks * 4 + i)
	s.phase = Phase.SLIPS
	return _commit("cookie", i)


## Keeps one of the three slips. With five fortunes, `slot` says which one it replaces; the old one is sold.
func take_slip(choice: int, slot := -1) -> bool:
	if s.phase != Phase.SLIPS or choice < 0 or choice >= s.slips.size() or not _slot_ok(slot):
		return false
	_install(s.slips[choice], slot)
	s.slips = []
	s.phase = Phase.SHOP
	return _commit("take", choice, slot)


func leave_slips() -> bool:
	if s.phase != Phase.SLIPS:
		return false
	s.slips = []
	s.phase = Phase.SHOP
	return _commit("leave_slips")


func buy_open_slip(slot := -1) -> bool:
	if s.phase != Phase.SHOP or s.open_slip.is_empty() or s.open_slip.sold or s.cash < price_slip() or not _slot_ok(slot):
		return false
	if s.fortunes.has(s.open_slip.fortune):
		return false
	s.cash -= price_slip()
	s.open_slip.sold = true
	_install(s.open_slip.fortune, slot)
	return _commit("slip", slot)


func buy_charm(i: int) -> bool:
	if s.phase != Phase.SHOP or i < 0 or i >= s.shop_charms.size() or s.shop_charms[i].sold:
		return false
	if s.charms.size() >= Content.MAX_CHARMS or s.cash < price_charm(i):
		return false
	s.cash -= price_charm(i)
	s.shop_charms[i].sold = true
	s.charms.append(s.shop_charms[i].charm)
	return _commit("buy_charm", i)


func drop_charm(index: int) -> bool:
	if s.phase != Phase.SHOP or index < 0 or index >= s.charms.size():
		return false
	s.charms.remove_at(index)
	return _commit("drop_charm", index)


func sell(slot: int) -> bool:
	if s.phase != Phase.SHOP or slot < 0 or slot >= s.fortunes.size():
		return false
	s.cash += Content.SELL[Content.fortunes[s.fortunes[slot]].rarity]
	s.fortunes.remove_at(slot)
	s.ages.remove_at(slot)
	_env = null
	return _commit("sell", slot)


func move_fortune(from: int, to: int) -> bool:
	var n := s.fortunes.size()
	if s.phase not in [Phase.SHOP, Phase.SLIPS] or from == to or from < 0 or to < 0 or from >= n or to >= n:
		return false
	var f: int = s.fortunes.pop_at(from)
	var age: int = s.ages.pop_at(from)
	s.fortunes.insert(to, f)
	s.ages.insert(to, age)
	_env = null
	return _commit("move", from, to)


func order(kind: int, a: int, b := 0) -> bool:
	if s.phase != Phase.SHOP or s.order_done or not Lesson.orders_open(s) or s.cash < price_order(kind):
		return false
	if order_problem(kind, a, b) != "":
		return false
	s.cash -= price_order(kind)
	if s.free_order == kind:
		s.free_order = -1
	else:
		s.orders[kind] += 1
	s.order_done = true
	match kind:
		Content.Order.EXTRA_SPICY:
			s.heat[a] += Content.SPICY_HEAT
		Content.Order.DOUBLE_UP:
			for e in 2:
				s.bag.append(Cookie.make(a, Content.TAGS[a][e], e, s.next_uid))
				s.next_uid += 1
		Content.Order.EIGHTY_SIX:
			s.bag = s.bag.filter(func(c: int) -> bool: return Cookie.num(c) != a and Cookie.num(c) != b)
		Content.Order.SUBSTITUTION:
			s.heat[b] = s.heat[a]
			s.heat[a] = 0
			s.ticket[s.ticket.find(a)] = b
			s.ticket.sort()
	_env = null
	return _commit("order", kind, a, b)


func restock() -> bool:
	if s.phase != Phase.SHOP or s.cash < price_restock():
		return false
	s.cash -= price_restock()
	s.restocks += 1
	_stock()
	return _commit("restock")


func next_day() -> bool:
	if s.phase != Phase.SHOP:
		return false
	s.day += 1
	_dawn()
	return _commit("day")


# --- Internals --------------------------------------------------------------------------------------------------------

func _commit(command: String, a := -1, b := -1, c := -1) -> bool:
	var entry: Array = [command]
	for v in [a, b, c]:
		entry.append(v)
	while entry.size() > 1 and entry[-1] == -1:
		entry.pop_back()
	s.commands.append(entry)
	committed.emit(command)
	return true


func _with(meal: Array[int], cookie: int) -> Array[int]:
	var out: Array[int] = meal.duplicate()
	out.append(cookie)
	return out


func _make_env(send_backs: int) -> ScoreEnv:
	var e := ScoreEnv.new()
	e.heat = PackedInt32Array(s.heat)
	e.levels = PackedInt32Array(s.levels)
	e.fortunes = s.fortunes
	var patience := s.fortunes.find(Content.Fortune.R12)
	e.good_things_age = s.ages[patience] if patience >= 0 else 0
	e.curse = s.curse()
	e.send_backs = send_backs
	e.last_pattern = s.last_pattern
	e.asleep = s.asleep
	e.extra_base = s.extra_base
	e.jade_coins = s.jade_coins
	e.dawn_cash = s.dawn_cash
	return e.prepare()


func _dawn() -> void:
	s.phase = Phase.DAWN
	s.target = target_for(s.day, s.seat)
	s.total = 0
	s.best_today = 0
	s.dawn_cash = s.cash
	s.meals = []
	s.meal = []
	s.plate = []
	s.meal_index = 0
	s.meals_max = 2 if s.curse() == Curse.SLOW_KITCHEN else 3
	s.send_backs = Content.SEND_BACKS - (1 if s.seat >= 4 else 0)
	if s.curse() == Curse.FATE_SEALED:
		s.send_backs = 0
	s.peek = 0
	s.extra_base = 0
	s.jade_coins = 0
	s.check = {}
	s.last_outs = -1
	last_result = null
	var in_box := Cookie.uid(s.box) if s.boxed() else -1
	s.queue = s.bag.filter(func(c: int) -> bool: return Cookie.uid(c) != in_box)
	var key := func(c: int) -> int: return RngStream.sort_key(s.seed_value, s.day, Stream.BAG, Cookie.uid(c))
	var keyed := s.queue.map(func(c: int) -> Array: return [key.call(c), c])
	keyed.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	s.queue.assign(keyed.map(func(p: Array) -> int: return p[1]))
	s.dealt = 0
	s.asleep = _sleepers(0)
	_env = null


func _sleepers(meal_index: int) -> Array[int]:
	var out: Array[int] = []
	match s.curse():
		Curse.HOUSE_DIVIDED:
			for i in s.fortunes.size():
				if i % 2 == meal_index % 2:
					out.append(s.fortunes[i])
		Curse.EMPTY_PROMISES:
			if not s.fortunes.is_empty():
				var rng := RngStream.new(s.seed_value, s.day, Stream.SLEEP, meal_index)
				out.append(s.fortunes[rng.below(s.fortunes.size())])
	return out


func _begin_meal(index: int) -> void:
	s.meal_index = index
	s.meal = []
	s.plates = 0
	s.extra_base = 0
	s.jade_coins = 0
	s.asleep = _sleepers(index)
	_env = null
	_deal()


func _deal() -> void:
	_script_plate(Lesson.scripted_plate(s))
	s.plate = [Cookie.NONE, Cookie.NONE, Cookie.NONE]
	for i in plate_size():
		if s.dealt < s.queue.size():
			s.plate[i] = s.queue[s.dealt]
			s.dealt += 1
	s.plates += 1
	s.peek = maxi(s.peek - 1, 0)
	s.box_before = s.box
	s.phase = Phase.TABLE


## Moves the guided run's chosen cookies to the front of today's queue.
func _script_plate(wanted: Array) -> void:
	var at := s.dealt
	for w: Array in wanted:
		for i in range(at, s.queue.size()):
			if Cookie.num(s.queue[i]) == w[0] and Cookie.event(s.queue[i]) == w[1]:
				var c := s.queue[i]
				s.queue[i] = s.queue[at]
				s.queue[at] = c
				at += 1
				break


func _change(slot: int, cookie: int) -> void:
	if slot == BOX_SLOT:
		if s.box == s.box_before:
			s.box_before = cookie
		s.box = cookie
	else:
		if s.plate[slot] == s.box_before:
			s.box_before = cookie
		s.plate[slot] = cookie


func _clear_plate() -> void:
	s.plate = [Cookie.NONE, Cookie.NONE, Cookie.NONE]
	if s.meal.size() == Content.MEAL_SIZE:
		_settle()
	else:
		_deal()


func _settle() -> void:
	var r := Scoring.score(env(), s.meal, true)
	last_result = r
	s.plate = []
	s.phase = Phase.SCORED
	var record := r.to_dict()
	record.cookies = s.meal.duplicate()
	record.lit = s.meal.map(func(c: int) -> int: return int(env().is_hit(c)))  # growth may change this afterwards
	record.name = Content.MEAL_NAMES[s.meal_index]
	s.meals.append(record)
	s.total += r.luck
	s.best_today = maxi(s.best_today, r.luck)
	s.last_pattern = r.pattern_id
	s.lucky_breaks += int(r.lucky_break)
	if r.luck > s.best_meal:
		s.best_meal = r.luck
		s.best_meal_day = s.day
		s.best_meal_index = s.meal_index
	var got := s.best_today if s.curse() == Curse.LAST_WORD else s.total
	if got >= s.target:
		s.outcome = Outcome.CLEARED
		_grow_and_pay(r)
	elif s.meal_index + 1 < s.meals_max:
		s.outcome = Outcome.NEXT_MEAL
	elif s.seat == 1 and s.house_day == 0 and s.day < Content.DAYS and got * Content.HOUSE_DEN >= s.target * Content.HOUSE_NUM:
		s.outcome = Outcome.HOUSE
		s.house_day = s.day
	else:
		s.outcome = Outcome.OVER
	if s.outcome != Outcome.NEXT_MEAL:
		s.history.append({"day": s.day, "target": s.target, "total": got, "meals": s.meal_index + 1, "curse": s.curse(),
			"outcome": s.outcome, "pattern": r.pattern_id})
	_env = null


## Only the meal that clears the day counts, and curses never stop a number from heating up.
func _grow_and_pay(r: ScoreResult) -> void:
	var e := env()
	var warmed: Array = []
	for n in s.ticket:
		if s.meal.any(func(c: int) -> bool: return Cookie.num(c) == n):
			warmed.append([n, s.heat[n], s.heat[n] + 1])
			s.heat[n] += 1
	var level: Array = []
	if r.pattern_id != Content.Pattern.LOOSE:
		level = [r.pattern_id, s.levels[r.pattern_id], s.levels[r.pattern_id] + 1]
		s.levels[r.pattern_id] += 1
	var pay: Array = [["Day cleared", Content.PAY_CLEAR]]
	for m in range(s.meal_index + 1, s.meals_max):
		pay.append(["%s not needed" % Content.MEAL_NAMES[m], Content.PAY_UNSERVED])
	if s.curse() != Curse.NONE:
		pay.append(["Cursed day", Content.PAY_CURSED])
	if e.has(Content.Fortune.R10):
		pay.append([Content.fortunes[Content.Fortune.R10].name, mini(2 + s.dawn_cash / 5, 5)])
	if e.has(Content.Fortune.C02):
		var wealth := s.meal.filter(func(c: int) -> bool: return Cookie.tag(c) == Content.Tag.WEALTH).size()
		if wealth >= 2 or e.has(Content.Fortune.A04):
			pay.append([Content.fortunes[Content.Fortune.C02].name, 1])
	for line: Array in pay:
		s.cash += line[1]
	for i in s.ages.size():
		s.ages[i] += 1
	s.check = {"heat": warmed, "level": level, "pay": pay, "cash": s.cash}


func _slot_ok(slot: int) -> bool:
	return s.fortunes.size() < Content.SLOTS if slot < 0 else slot < s.fortunes.size()


func _install(fortune: int, slot: int) -> void:
	if slot < 0:
		s.fortunes.append(fortune)
		s.ages.append(0)
	else:
		s.cash += Content.SELL[Content.fortunes[s.fortunes[slot]].rarity]
		s.fortunes[slot] = fortune
		s.ages[slot] = 0
	if not s.seen.has(fortune):
		s.seen.append(fortune)
	_env = null


func _open_shop() -> void:
	s.phase = Phase.SHOP
	s.restocks = 0
	s.order_done = false
	s.free_order = Content.Order.EXTRA_SPICY if s.lesson and s.day == 3 else -1
	s.meal = []
	s.plate = []
	s.asleep = []
	_stock()


func _stock() -> void:
	var rarity := func(item: int) -> int:
		var roll := RngStream.new(s.seed_value, s.day, Stream.SHOP, s.restocks * 16 + item).below(100)
		var row: Array = Content.RARITY_ODDS[0 if s.day < 4 else (1 if s.day < 8 else 2)]
		return 0 if roll < row[0] else (1 if roll < row[0] + row[1] else 2)
	s.sealed = []
	for i in 2:
		s.sealed.append({"rarity": rarity.call(i), "sold": false, "free": false})
	if s.lesson and s.day == 1 and s.restocks == 0:
		s.sealed[0] = {"rarity": Content.Rarity.COMMON, "sold": false, "free": true}
	var slip := pick_fortunes(rarity.call(2), 1, s.fortunes, s.seed_value, s.day, Stream.SHOP, s.restocks * 16 + 3)
	s.open_slip = {} if slip.is_empty() else {"fortune": slip[0], "sold": false}
	s.shop_charms = []
	if not Lesson.charms_open(s):
		return
	var rng := RngStream.new(s.seed_value, s.day, Stream.SHOP, s.restocks * 16 + 4)
	var kinds := rng.shuffled(range(Content.charms.size())).slice(0, 2)
	if s.lesson and s.day == 2 and s.restocks == 0:
		kinds.erase(Content.Charm.CLOVER)
		kinds = [Content.Charm.CLOVER, kinds[0]]
	for k: int in kinds:
		s.shop_charms.append({"charm": k, "sold": false, "free": s.lesson and s.day == 2 and s.restocks == 0 and k == Content.Charm.CLOVER})
