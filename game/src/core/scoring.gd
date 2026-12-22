class_name Scoring
## Luck = Base x Pattern x Ticket x Final. Pure functions: no nodes, no randomness, no side effects. Preview, settlement,
## odds and hints all call score(), so what the player is shown is always what they get.

const F := Content.Fortune
const P := Content.Pattern
const T := Content.Tag


static func score(env: ScoreEnv, meal: Array[int], itemize := false) -> ScoreResult:
	var n := meal.size()
	var active := env.active
	var hot := env.hot
	var count := PackedInt32Array()
	count.resize(38)
	for c in meal:
		count[c & 63] += 1

	var hits := 0
	var distinct := 0
	var heat_sum := 0
	var near := 0
	var missed := false
	var repeats := false
	var low := 0
	var odd := 0
	var dozens := 0
	var blanks := 0
	var tags := PackedInt32Array([0, 0, 0, 0, 0])
	var seen := 0
	for i in n:
		var v := meal[i] & 63
		var tag := (meal[i] >> 6) & 7
		if count[v] > 1:
			repeats = true
		var blank := env.curse == Content.Curse.BROKEN_MIRROR and tag == T.MISFORTUNE
		if blank:
			blanks += 1
		var h := hot[v]
		if h > 0 and not blank:
			hits += 1
			if seen >> v & 1 == 0:
				seen |= 1 << v
				distinct += 1
			if count[v] > 1 and active >> F.A05 & 1:
				h *= 3
			if i == 0 and active >> F.R09 & 1:
				h *= 7 if env.doubled >> F.R09 & 1 else 4
			heat_sum += h
		else:
			missed = true
			if active >> F.R08 & 1:
				near += (maxi(hot[v - 1], hot[v + 1]) + 1) / 2
		if v <= 12:
			low += 1
		odd += v & 1
		dozens |= 1 << ((v - 1) / 12)
		tags[tag] += 1

	var kinds := 0
	for t in 5:
		if tags[t] > 0:
			kinds += 1
	if active >> F.A04 & 1:
		tags.fill(n)
		kinds = mini(n, 5)

	var res := ScoreResult.new()
	var base := Content.BASE_PER_COOKIE * (n - blanks) + env.extra_base
	var pattern_bonus := 0
	var ticket := Content.TICKET_START + heat_sum
	var num := 1
	var den := 1
	if itemize:
		res.base_lines.append(["%d cookie%s" % [n - blanks, "" if n - blanks == 1 else "s"], str(Content.BASE_PER_COOKIE * (n - blanks)), -1])
		if env.extra_base > 0:
			res.base_lines.append(["Charms", "+%d" % env.extra_base, -1])
		res.ticket_lines.append(["", str(Content.TICKET_START), -1])
		if heat_sum > 0:
			res.ticket_lines.append(["Heat", "+%d" % heat_sum, -1])

	for f in env.fortunes:
		if active >> f & 1 == 0:
			continue
		var twice := env.doubled >> f & 1 == 1
		var add_base := 0
		var add_pattern := 0
		var add_ticket := 0
		var up := 1
		var down := 1
		match f:
			F.C01:
				for t in 5:
					if tags[t] >= 3:
						add_base = 30
			F.C02: add_base = 8 * tags[T.WEALTH]
			F.C03: add_base = 8 * low
			F.C04: add_pattern = 6 if n == 5 and odd == 5 else 0
			F.C05: add_base = 40 if kinds == 5 else (20 if kinds == 4 else 0)
			F.C06: add_pattern = 3 if repeats else 0
			F.C07: add_pattern = 2 if dozens == 7 else 0
			F.C08: add_ticket = hits
			F.C09: add_base = 6 * tags[T.SOCIAL] * tags[T.SOCIAL]
			F.C10: add_base = 12 * tags[T.MISFORTUNE]
			F.C11: add_ticket = env.send_backs
			F.C13: add_pattern = tags[T.WONDER]
			F.C14: add_ticket = tags[T.OPPORTUNITY]
			F.R01:
				up = 5 + distinct
				down = 5
			F.R03: up = 2 if tags[T.MISFORTUNE] == 2 else 1
			F.R04:
				up = 4 + env.slots - env.fortunes.size()
				down = 4
			F.R06: add_base = mini(3 * env.dawn_cash, 75)
			F.R07:
				if n == 5:
					if meal[0] & 63 == meal[4] & 63:
						up = 4
					elif (meal[0] >> 6) & 7 == (meal[4] >> 6) & 7 or active >> F.A04 & 1:
						up = 3
						down = 2
			F.R08: add_ticket = near
			F.R11:
				if env.send_backs == 0:
					up = 3
					down = 2
			F.R12:
				up = 10 + env.good_things_age
				down = 10
			F.A01: add_ticket = env.top_heat if missed else 0
			F.A02: add_ticket = env.all_heat if hits == 0 else 0
		if twice:
			add_base *= 2
			add_pattern *= 2
			add_ticket *= 2
			up *= up
			down *= down
		base += add_base
		pattern_bonus += add_pattern
		ticket += add_ticket
		num *= up
		den *= down
		if itemize:
			var label := Content.fortunes[f].name
			if add_base != 0:
				res.base_lines.append([label, "+%d" % add_base, f])
			if add_pattern != 0:
				res.pattern_lines.append([label, "+%d" % add_pattern, f])
			if add_ticket != 0:
				res.ticket_lines.append([label, "+%d" % add_ticket, f])
			if up != down:
				res.final_lines.append([label, "×" + ScoreResult.ratio_text(up, down), f])

	for i in env.jade_coins:
		num *= 3
		den *= 2
		if itemize:
			res.final_lines.append(["Jade coin", "×1.5", -1])
	var lucky_break := n == 5 and hits == 5
	if lucky_break:
		num *= Content.LUCKY_BREAK_FINAL
		if itemize:
			res.final_lines.append(["Lucky Break", "×%d" % Content.LUCKY_BREAK_FINAL, -1])

	var made := patterns_of(meal, active >> F.R02 & 1 == 1)
	var small_steps := (10 if env.doubled >> F.C12 & 1 else 5) if active >> F.C12 & 1 else 0
	var history := (4 if env.doubled >> F.R05 & 1 else 2) if active >> F.R05 & 1 and n == 5 else 1
	var best_luck := -1
	var best_run := 0
	var best_history := 1
	for p in P.FIVE + 1:
		if made >> p & 1 == 0:
			continue
		var value := env.pattern_value(p)
		if p == P.LOOSE and n == 5 and active >> F.A06 & 1:
			value = maxi(value, env.best_leveled)
		var run := small_steps if p == P.SHORT_RUN or p == P.LONG_RUN or p == P.PERFECT_RUN else 0
		var again := history if p == env.last_pattern and p != P.LOOSE else 1
		var total := value + pattern_bonus + run
		var luck := base * total * ticket * num * again / den
		if luck > best_luck:
			best_luck = luck
			res.pattern_id = p
			res.pattern = total
			best_run = run
			best_history = again

	res.luck = best_luck
	res.base = base
	res.ticket = ticket
	res.final_num = num * best_history
	res.final_den = den
	res.hits = hits
	res.distinct = distinct
	res.lucky_break = lucky_break
	if itemize:
		var p := res.pattern_id
		var label := Content.patterns[p].name
		if env.levels[p] > 0 and env.curse != Content.Curse.BAD_KARMA:
			label += ", level %d" % env.levels[p]
		var own := res.pattern - pattern_bonus - best_run
		res.pattern_lines.push_front([label, str(own), F.A06 if own > env.pattern_value(p) else -1])
		if best_run > 0:
			res.pattern_lines.append([Content.fortunes[F.C12].name, "+%d" % best_run, F.C12])
		if best_history > 1:
			res.final_lines.append([Content.fortunes[F.R05].name, "×%d" % best_history, F.R05])
		res.members = members(p, meal, active >> F.R02 & 1 == 1)
		var g := _gcd(res.final_num, res.final_den)
		res.final_num /= g
		res.final_den /= g
	return res


## Bit mask of every pattern the cookies make. Odd / Even and Same dozen need the full meal.
static func patterns_of(meal: Array[int], three_steps := false) -> int:
	var n := meal.size()
	var made := 1 << P.LOOSE
	if n < 2:
		return made
	var s := PackedInt32Array()
	for c in meal:
		s.append(c & 63)
	s.sort()
	var unique := PackedInt32Array()
	var odd := 0
	var run := 1
	var best_run := 1
	var group := 1
	var best_group := 1
	var pairs := 0
	for i in n:
		odd += s[i] & 1
		if i > 0 and s[i] == s[i - 1]:
			group += 1
			if group == 2:
				pairs += 1
			best_group = maxi(best_group, group)
			continue
		group = 1
		run = run + 1 if i > 0 and s[i] - s[i - 1] == 1 else 1
		best_run = maxi(best_run, run)
		unique.append(s[i])
	if pairs >= 1:
		made |= 1 << P.PAIR
	if pairs >= 2:
		made |= 1 << P.TWO_PAIRS
		if best_group >= 3:
			made |= 1 << P.FULL_HOUSE
	if best_group >= 3:
		made |= 1 << P.TRIPLE
	if best_group >= 4:
		made |= 1 << P.FOUR
	if best_group >= 5:
		made |= 1 << P.FIVE
	if best_run >= 3:
		made |= 1 << P.SHORT_RUN
	if best_run >= 4:
		made |= 1 << P.LONG_RUN
	if best_run >= 5:
		made |= 1 << P.PERFECT_RUN
	if n == 5:
		if odd == 0 or odd == 5:
			made |= 1 << P.PARITY
		if (s[0] - 1) / 12 == (s[4] - 1) / 12:
			made |= 1 << P.SAME_DOZEN
	if not steps(unique, 3 if three_steps else 4).is_empty():
		made |= 1 << P.STEADY
	return made


## The first set of `length` different numbers in equal steps of two or more, or an empty array.
static func steps(sorted_unique: PackedInt32Array, length: int) -> PackedInt32Array:
	var count := sorted_unique.size()
	for i in count:
		for j in range(i + 1, count):
			var step := sorted_unique[j] - sorted_unique[i]
			if step < 2:
				continue
			var found := PackedInt32Array([sorted_unique[i], sorted_unique[j]])
			while found.size() < length and sorted_unique.has(found[-1] + step):
				found.append(found[-1] + step)
			if found.size() == length:
				return found
	return PackedInt32Array()


## Which cookies form a pattern, so the table can underline them.
static func members(p: int, meal: Array[int], three_steps := false) -> PackedInt32Array:
	var numbers := PackedInt32Array()
	for c in meal:
		numbers.append(c & 63)
	var wanted := PackedInt32Array()
	match p:
		P.LOOSE:
			return PackedInt32Array()
		P.PARITY, P.SAME_DOZEN, P.PERFECT_RUN, P.FULL_HOUSE, P.FIVE:
			return PackedInt32Array(range(meal.size()))
		P.SHORT_RUN, P.LONG_RUN:
			var length := 3 if p == P.SHORT_RUN else 4
			for start in numbers:
				var all := true
				for k in length:
					all = all and numbers.has(start + k)
				if all:
					wanted = PackedInt32Array(range(start, start + length))
					break
		P.STEADY:
			var unique := PackedInt32Array()
			for v in numbers:
				if not unique.has(v):
					unique.append(v)
			unique.sort()
			wanted = steps(unique, 4)
			if wanted.is_empty() and three_steps:
				wanted = steps(unique, 3)
		_:
			var need: int = {P.PAIR: 2, P.TWO_PAIRS: 2, P.TRIPLE: 3, P.FOUR: 4}[p]
			for v in numbers:
				if numbers.count(v) >= need and not wanted.has(v):
					wanted.append(v)
			if p == P.PAIR:
				wanted = wanted.slice(0, 1)
	var out := PackedInt32Array()
	var used := PackedInt32Array()
	for i in numbers.size():
		var once := p == P.SHORT_RUN or p == P.LONG_RUN or p == P.STEADY
		if wanted.has(numbers[i]) and not (once and used.has(numbers[i])):
			used.append(numbers[i])
			out.append(i)
	return out


static func _gcd(a: int, b: int) -> int:
	while b != 0:
		var t := a % b
		a = b
		b = t
	return a
