extends TestSuite
## Ported from tools/balance-sim/v2/rules_test.go, plus a comparison against thousands of cases scored by the simulator.

const F := Content.Fortune
const P := Content.Pattern
const Q := Content.Curse
const W := Content.Tag.WEALTH
const S := Content.Tag.SOCIAL
const O := Content.Tag.WONDER
const D := Content.Tag.OPPORTUNITY
const M := Content.Tag.MISFORTUNE

const HERO := {"heat": {7: 7, 8: 5, 9: 3, 22: 4, 23: 7, 24: 6}, "lv": {P.SHORT_RUN: 5, P.PAIR: 2, P.SAME_DOZEN: 1},
	"f": [F.C12, F.C08, F.C02, F.R01], "sb": 2, "prev": P.SHORT_RUN, "cash": 4}
const H := {10: 2, 20: 3, 30: 4}
const BLANK := [[1, W], [5, S], [12, O], [26, D], [33, M]]  # no pattern, no hit, all five tags


func score(x: Dictionary) -> ScoreResult:
	var e := ScoreEnv.new()
	for n: int in x.get("heat", {}):
		e.heat[n] = x.heat[n]
	for p: int in x.get("lv", {}):
		e.levels[p] = x.lv[p]
	e.fortunes.assign(x.get("f", []))
	e.good_things_age = x.get("age", 0)
	e.curse = x.get("curse", 0)
	e.send_backs = x.get("sb", 0)
	e.last_pattern = x.get("prev", 0)
	e.dawn_cash = x.get("cash", 0)
	return Scoring.score(e.prepare(), cookies(x.meal), true)


func cookies(pairs: Array) -> Array[int]:
	var out: Array[int] = []
	for p: Array in pairs:
		out.append(Cookie.make(p[0], p[1], 0, out.size() + 1))
	return out


func plus(x: Dictionary, extra: Array, meal: Array = []) -> Dictionary:
	var y := x.duplicate()
	y.meal = (x.get("meal", []) if meal.is_empty() else meal) + extra
	return y


func test_content_is_valid() -> void:
	same(Content.validate(), PackedStringArray(), "content")


func test_document_examples() -> void:
	var lunch := plus(HERO, [], [[7, W], [8, W], [24, S]])
	var d1 := {"heat": {7: 1, 8: 1, 9: 1, 22: 1, 23: 1, 24: 1}, "f": [F.C06], "sb": 3, "prev": -1, "cash": 5,
		"meal": [[7, O], [16, S], [8, W], [30, M]]}
	var d8 := {"heat": {4: 3, 9: 5, 14: 4, 19: 6, 24: 5, 29: 4}, "lv": {P.STEADY: 4, P.PAIR: 1, P.PARITY: 1},
		"f": [F.R02, F.C10, F.C13], "sb": 1, "prev": P.STEADY, "meal": [[19, M], [30, M], [14, O], [3, S]]}
	var contrarian := {"heat": {2: 5, 11: 4, 18: 6, 23: 7, 30: 4, 35: 5}, "lv": {P.SHORT_RUN: 3, P.PAIR: 2, P.STEADY: 3},
		"f": [F.C05, F.C09, F.A02, F.A06], "prev": P.PAIR, "meal": [[4, S], [13, M], [20, D], [25, S], [36, O]]}
	var plain := contrarian.duplicate()
	plain.f = [F.C05, F.C09]
	for row: Array in [
		["day 1 board", d1, 40, 1, 4, 160],
		["day 1 take 9", plus(d1, [[9, O]]), 50, 4, 5, 1000],
		["day 1 take 30", plus(d1, [[30, D]]), 50, 5, 4, 1000],
		["day 1 take 14", plus(d1, [[14, W]]), 50, 1, 4, 200],
		["day 8 board", d8, 64, 2, 12, 1536],
		["day 8 take 26", plus(d8, [[26, S]]), 74, 2, 12, 1776],
		["day 8 box 1", plus(d8, [[1, O]]), 74, 3, 12, 2664],
		["day 8 out 22", plus(d8, [[22, S]]), 74, 19, 12, 16872],
		["day 11 breakfast", plus(HERO, [], [[9, O], [26, S], [7, O], [26, M], [12, W]]), 58, 4, 14, 4547],
		["day 11 lunch so far", lunch, 46, 1, 23, 1692],
		["day 11 crack 23", plus(lunch, [[23, W]]), 64, 1, 31, 3571],
		["day 11 crack 6", plus(lunch, [[6, D]]), 56, 19, 23, 39155],
		["day 11 6 then 22", plus(lunch, [[6, D], [22, O]]), 66, 19, 28, 63201],
		["day 11 23 then 22", plus(lunch, [[23, W], [22, O]]), 74, 19, 36, 202464],
		["contrarian", contrarian, 94, 15, 33, 46530],
		["contrarian without Ancients", plain, 94, 1, 2, 188],
	]:
		var r := score(row[1])
		same([r.base, r.pattern, r.ticket, r.luck], row.slice(2), row[0])


func test_breakdown_reads_like_the_mockup() -> void:
	var r := score(plus(HERO, [], [[7, W], [8, W], [24, S], [23, W], [22, O]]))
	same(r.base_lines, [["5 cookies", "50", -1], ["Every penny counts", "+24", F.C02]], "base lines")
	same(r.pattern_lines, [["Short run, level 5", "14", -1], ["Small steps", "+5", F.C12]], "pattern lines")
	same(r.ticket_lines, [["", "2", -1], ["Heat", "+29", -1], ["Lucky streak", "+5", F.C08]], "ticket lines")
	same(r.final_lines, [["Good company", "×2", F.R01], ["Lucky Break", "×2", -1]], "final lines")
	same(r.final_text(), "4", "final")
	same(r.members, PackedInt32Array([2, 3, 4]), "cookies in the run")


func test_every_fortune() -> void:
	var tags := func(a: Array) -> Array:
		var o := BLANK.duplicate(true)
		for i in a.size():
			o[i][1] = a[i]
		return o
	var nums := func(a: Array) -> Array:
		var o := BLANK.duplicate(true)
		for i in a.size():
			o[i][0] = a[i]
		return o
	for row: Array in [
		["baseline", {"meal": BLANK}, 50, 1, 2, 1.0],
		["C01 three share a tag", {"f": [F.C01], "meal": tags.call([0, 0, 0])}, 80, 1, 2, 1.0],
		["C02 per Wealth", {"f": [F.C02], "meal": tags.call([0, 0])}, 66, 1, 2, 1.0],
		["C03 per low number", {"f": [F.C03], "meal": BLANK}, 74, 1, 2, 1.0],
		["C04 all odd", {"f": [F.C04], "meal": nums.call([1, 5, 11, 25, 33])}, 50, 8, 2, 1.0],
		["C04 not on all even", {"f": [F.C04], "meal": nums.call([2, 6, 12, 26, 34])}, 50, 2, 2, 1.0],
		["C05 five tags", {"f": [F.C05], "meal": BLANK}, 90, 1, 2, 1.0],
		["C05 four tags", {"f": [F.C05], "meal": tags.call([1])}, 70, 1, 2, 1.0],
		["C06 repeat", {"f": [F.C06], "meal": nums.call([5, 5])}, 50, 5, 2, 1.0],
		["C07 three dozens", {"f": [F.C07], "meal": nums.call([1, 5, 14])}, 50, 3, 2, 1.0],
		["C08 per hit", {"heat": H, "f": [F.C08], "meal": nums.call([10, 20])}, 50, 1, 9, 1.0],
		["C09 squares", {"f": [F.C09], "meal": tags.call([1, 1, 1])}, 104, 1, 2, 1.0],
		["C10 per Misfortune", {"f": [F.C10], "meal": tags.call([4])}, 74, 1, 2, 1.0],
		["C11 per send-back left", {"f": [F.C11], "sb": 3, "meal": BLANK}, 50, 1, 5, 1.0],
		["C12 run", {"f": [F.C12], "meal": nums.call([1, 2, 3])}, 50, 9, 2, 1.0],
		["C13 per Wonder", {"f": [F.C13], "meal": tags.call([2])}, 50, 3, 2, 1.0],
		["C14 per Opportunity", {"f": [F.C14], "meal": tags.call([3])}, 50, 1, 4, 1.0],
		["R01 per different lucky number", {"heat": H, "f": [F.R01], "meal": nums.call([10, 20])}, 50, 1, 7, 1.4],
		["R02 three in step", {"f": [F.R02], "meal": nums.call([1, 8, 15, 27, 36])}, 50, 6, 2, 1.0],
		["R03 exactly two Misfortune", {"f": [F.R03], "meal": tags.call([4])}, 50, 1, 2, 2.0],
		["R03 not three", {"f": [F.R03], "meal": tags.call([4, 4])}, 50, 1, 2, 1.0],
		["R04 four empty slots", {"f": [F.R04], "meal": BLANK}, 50, 1, 2, 2.0],
		["R05 same pattern", {"f": [F.R05], "prev": P.PAIR, "meal": nums.call([5, 5])}, 50, 2, 2, 2.0],
		["R05 never Loose change", {"f": [F.R05], "prev": P.LOOSE, "meal": BLANK}, 50, 1, 2, 1.0],
		["R06 per dollar", {"f": [F.R06], "cash": 10, "meal": BLANK}, 80, 1, 2, 1.0],
		["R06 cap", {"f": [F.R06], "cash": 40, "meal": BLANK}, 125, 1, 2, 1.0],
		["R07 same tag", {"f": [F.R07], "meal": tags.call([4])}, 50, 1, 2, 1.5],
		["R07 same number", {"f": [F.R07], "meal": nums.call([33])}, 50, 2, 2, 4.0],
		["R08 near miss rounds up", {"heat": H, "f": [F.R08], "meal": nums.call([21])}, 50, 1, 4, 1.0],
		["R09 first hit x4", {"heat": H, "f": [F.R09], "meal": nums.call([20])}, 50, 1, 14, 1.0],
		["R11 no send-backs left", {"f": [F.R11], "sb": 0, "meal": BLANK}, 50, 1, 2, 1.5],
		["R11 idle with one left", {"f": [F.R11], "sb": 1, "meal": BLANK}, 50, 1, 2, 1.0],
		["R12 five days", {"f": [F.R12], "age": 5, "meal": BLANK}, 50, 1, 2, 1.5],
		["A01 first miss", {"heat": H, "f": [F.A01], "meal": nums.call([10])}, 50, 1, 8, 1.0],
		["A02 no hits", {"heat": H, "f": [F.A02], "meal": BLANK}, 50, 1, 11, 1.0],
		["A02 idle with a hit", {"heat": H, "f": [F.A02], "meal": nums.call([10])}, 50, 1, 4, 1.0],
		["A03 doubles two", {"f": [F.A03, F.C10, F.R04], "meal": tags.call([4])}, 98, 1, 2, 2.25],
		["A03 early bird counts seven times", {"heat": H, "f": [F.A03, F.R09], "meal": nums.call([20])}, 50, 1, 23, 1.0],
		["A04 every tag", {"f": [F.A04, F.C10, F.C13], "meal": BLANK}, 110, 6, 2, 1.0],
		["A05 repeats", {"heat": H, "f": [F.A05], "meal": nums.call([10, 10])}, 50, 2, 14, 1.0],
		["A06 no pattern", {"lv": {P.SHORT_RUN: 2}, "f": [F.A06], "meal": BLANK}, 50, 8, 2, 1.0],
		["A06 lifts a weaker pattern", {"lv": {P.SHORT_RUN: 2}, "f": [F.A06], "meal": nums.call([5, 5])}, 50, 8, 2, 1.0],
		["Broken mirror: a blank is not a different lucky number", {"heat": H, "f": [F.R01], "curse": Q.BROKEN_MIRROR,
			"meal": [[10, W], [20, M], [12, O], [26, D], [33, S]]}, 40, 1, 4, 1.2],
		["Lucky Break", {"heat": {1: 1, 5: 1, 12: 1, 26: 1, 33: 1}, "meal": BLANK}, 50, 1, 7, 2.0],
	]:
		var r := score(row[1])
		same([r.base, r.pattern, r.ticket], row.slice(2, 5), row[0])
		check(is_equal_approx(float(r.final_num) / r.final_den, row[5]), "%s: final %s, want %s" % [row[0], r.final_text(), row[5]])


func test_curses_that_change_scoring() -> void:
	var base := {"heat": {10: 2, 20: 5, 30: 4}, "lv": {P.PAIR: 2}, "meal": [[10, W], [20, M], [30, S], [3, O], [4, M]]}
	var with := func(q: int) -> ScoreResult:
		var x: Dictionary = base.duplicate()
		x.curse = q
		return score(x)
	same([with.call(Q.FRIDAY_13).ticket, with.call(Q.FRIDAY_13).hits], [8, 2], "Friday the 13th")
	same([with.call(Q.BROKEN_MIRROR).base, with.call(Q.BROKEN_MIRROR).ticket], [30, 8], "Broken mirror")
	same(with.call(Q.UNLUCKY_STARS).ticket, 2 + 1 + 3 + 2, "Unlucky stars")
	var pair := plus(base, [], [[3, 0], [3, 0], [8, 0], [15, 0], [28, 0]])
	same(score(pair).pattern, 4, "leveled pair")
	pair.curse = Q.BAD_KARMA
	same(score(pair).pattern, 2, "Bad karma pair")


func test_patterns() -> void:
	for row: Array in [
		[[1, 5, 12, 26, 33], P.LOOSE], [[5, 5, 12, 26, 33], P.PAIR], [[1, 5, 11, 25, 33], P.PARITY],
		[[7, 8, 9, 26, 33], P.SHORT_RUN], [[1, 4, 6, 9, 12], P.SAME_DOZEN], [[4, 9, 14, 19, 36], P.STEADY],
		[[4, 9, 14, 19, 24], P.STEADY], [[5, 5, 12, 12, 33], P.TWO_PAIRS], [[7, 8, 9, 10, 33], P.LONG_RUN],
		[[5, 5, 5, 12, 33], P.TRIPLE], [[7, 8, 9, 10, 11], P.PERFECT_RUN], [[5, 5, 5, 12, 12], P.FULL_HOUSE],
		[[5, 5, 5, 5, 12], P.FOUR], [[5, 5, 5, 5, 5], P.FIVE],
	]:
		var meal: Array = []
		for n: int in row[0]:
			meal.append([n, meal.size()])
		var r := score({"meal": meal})
		same(r.pattern_id, row[1], str(row[0]))
		if row[1] != P.LOOSE:
			check(r.members.size() >= 2, "%s has no highlighted cookies" % [row[0]])


func test_matches_the_simulator() -> void:
	var file := FileAccess.open("res://tests/golden/scores.jsonl", FileAccess.READ)
	var count := 0
	while not file.eof_reached():
		var line := file.get_line()
		if line == "":
			continue
		var x: Dictionary = JSON.parse_string(line)
		var e := ScoreEnv.new()
		for h: Array in x.heat:
			e.heat[int(h[0])] = int(h[1])
		for p in x.lv.size():
			e.levels[p] = int(x.lv[p])
		for f: float in x.f:
			e.fortunes.append(int(f))
		for f: float in x.off:
			e.asleep.append(int(f))
		e.good_things_age = int(x.age)
		e.curse = int(x.curse)
		e.send_backs = int(x.sb)
		e.last_pattern = int(x.prev)
		e.extra_base = int(x.xbase)
		e.jade_coins = int(x.jade)
		e.dawn_cash = int(x.cash)
		e.prepare()
		var meal: Array[int] = []
		for c: Array in x.meal:
			meal.append(Cookie.make(int(c[0]), int(c[1]), 0, meal.size() + 1))
		var r := Scoring.score(e, meal, true)
		count += 1
		var want: Array = x.want.map(func(v: float) -> int: return int(v))
		# The simulator multiplies in floating point, so it may land one below an exact whole number.
		check(absi(r.luck - want[0]) <= 1, "case %d: luck %d, want %d" % [count, r.luck, want[0]])
		same([r.pattern_id, r.base, r.pattern, r.ticket, r.hits, r.distinct, int(r.lucky_break)], want.slice(1), "case %d" % count)
		check(absf(float(r.final_num) / r.final_den - x.final) < 1e-6, "case %d: final" % count)
		same(Scoring.score(e, meal).luck, r.luck, "case %d: itemizing changed the result" % count)
	same(count, 4000, "cases read")
