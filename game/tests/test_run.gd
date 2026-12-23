extends TestSuite
## Rules that live above a single meal: days, the box, the bag, growth, pay, curses, the shop, saves and replays.

const Phase := RunState.Phase
const Q := Content.Curse
const F := Content.Fortune


func new_run(seed_text := "TEST-01", seat := 1, shape := 0) -> RunController:
	return RunController.begin(seed_text, seat, shape, RunController.offer(seed_text, seat).fortunes[0])


func with_curse(q: int, day := 6) -> RunController:
	var run := new_run()
	run.s.day = day
	run.s.curses[day] = q
	run._dawn()
	run.sit_down()
	return run


## Plays by a fixed rule that touches every table command, driven only by the state, so replays are exact.
func auto_step(run: RunController, rng: RngStream) -> void:
	var s := run.s
	match s.phase:
		Phase.DAWN:
			run.sit_down()
		Phase.TABLE:
			var roll := rng.below(20)
			if roll == 0 and run.can_send_back():
				run.send_back()
			elif roll <= 2 and Lesson.box_open(s):
				run.swap_box(rng.below(3))
			elif roll == 3 and not s.charms.is_empty():
				use_any_charm(run, rng)
			else:
				var best := -1
				var luck := -1
				for slot in run.options():
					var r := run.preview(slot, false)
					if r.luck > luck:
						luck = r.luck
						best = slot
				run.crack(best)
		Phase.BOXING:
			var pick := rng.below(4)
			if pick == 3 or not run.keep(pick):
				run.leave()
		Phase.SCORED, Phase.CHECK, Phase.HOUSE:
			run.proceed()
		Phase.SHOP:
			shop_step(run, rng)
		Phase.SLIPS:
			var choice := rng.below(4)
			var slot := -1 if s.fortunes.size() < Content.SLOTS else rng.below(Content.SLOTS)
			if choice == 3 or not run.take_slip(choice, slot):
				run.leave_slips()


func use_any_charm(run: RunController, rng: RngStream) -> void:
	var s := run.s
	var slot: int = run.options()[0]
	var c := run.option(slot)
	var value := 0
	match s.charms[0]:
		Content.Charm.THREAD: value = (Cookie.tag(c) + 1 + rng.below(4)) % 5
		Content.Charm.HORSESHOE: value = Cookie.num(c) + (1 if Cookie.num(c) < 36 else -1)
		Content.Charm.WISHBONE: value = Cookie.num(s.meal[0]) if not s.meal.is_empty() else 0
	run.use_charm(0, slot, value)


func shop_step(run: RunController, rng: RngStream) -> void:
	var s := run.s
	match rng.below(9):
		0, 1: run.buy_cookie(rng.below(2))
		2: run.buy_open_slip(-1 if s.fortunes.size() < Content.SLOTS else rng.below(Content.SLOTS))
		3: run.buy_charm(rng.below(2))
		4: run.order(rng.below(4), 1 + rng.below(36), 1 + rng.below(36))
		5: run.restock()
		6: run.move_fortune(0, s.fortunes.size() - 1)
		7:
			if s.fortunes.size() > 3:
				run.sell(rng.below(s.fortunes.size()))
		8: run.next_day()


func same_state(a: RunState, b: RunState, message: String) -> void:
	var x := JSON.stringify(a.to_dict(), "", true)
	var y := JSON.stringify(b.to_dict(), "", true)
	if x != y:
		var at := 0
		while at < mini(x.length(), y.length()) and x[at] == y[at]:
			at += 1
		problems.append("%s: ...%s  vs  ...%s" % [message, x.substr(maxi(at - 40, 0), 90), y.substr(maxi(at - 40, 0), 90)])


func test_tickets() -> void:
	for i in 600:
		var shape := i % 3
		var t := RunController.make_ticket(shape, RngStream.new(i, 0, 0, shape))
		same(t.size(), 6, "ticket size")
		for j in 6:
			check(t[j] >= 1 and t[j] <= 36 and (j == 0 or t[j] > t[j - 1]), "bad ticket %s" % [t])
			if shape == Content.Shape.SCATTER and j > 0:
				check(t[j] - t[j - 1] >= 3, "scatter too close %s" % [t])
		if shape == Content.Shape.LADDER:
			check(t[1] - t[0] >= 2 and t[1] - t[0] <= 6 and t[5] - t[4] == t[1] - t[0], "ladder steps %s" % [t])
		if shape == Content.Shape.NEIGHBORS:
			check(t[2] - t[0] == 2 and t[5] - t[3] == 2 and t[3] - t[2] >= 2, "neighbors %s" % [t])


func test_offer_is_pure_and_curses_never_repeat() -> void:
	for i in 200:
		var text := "SEED-%d" % i
		same(RunController.offer(text, 1), RunController.offer(text, 1), "offer")
		var c := RunController.roll_curses(RngStream.hash_text(text), 1)
		check(c[3] != c[6] and Content.MINOR_CURSES.has(c[3]) and Content.MINOR_CURSES.has(c[6]), "minor curses")
		check(Content.MAJOR_CURSES.has(c[9]) and Content.FINALE_CURSES.has(c[12]), "major and finale")
		var hard := RunController.roll_curses(RngStream.hash_text(text), 5)
		var days := [hard[3], hard[6], hard[9]]
		days.sort()
		var all := Array(Content.MAJOR_CURSES)
		all.sort()
		same(days, all, "seat 5 uses all three major curses")


func test_buying_never_changes_tomorrows_cookies() -> void:
	var a := new_run()
	var b := new_run()
	for run: RunController in [a, b]:
		run.s.phase = Phase.SHOP
		run.s.cash = 50
	b.restock()
	b.order(Content.Order.DOUBLE_UP, 20)
	a.next_day()
	b.next_day()
	var extra := b.s.queue.filter(func(c: int) -> bool: return Cookie.uid(c) <= 72)
	same(extra, a.s.queue, "the other 72 cookies keep their order")
	same(b.s.queue.size(), 74, "two more cookies")


func test_box_rules() -> void:
	var run := new_run()
	run.sit_down()
	var s := run.s
	var first := s.plate.duplicate()
	check(run.crack(0), "crack")
	same(s.phase, Phase.BOXING, "an empty box asks what to keep")
	check(run.keep(1), "keep")
	same(s.box, first[1], "kept cookie")
	var second := s.plate.duplicate()
	check(run.swap_box(2), "swap")
	same([s.box, s.plate[2]], [second[2], first[1]], "plate and box trade places")
	check(run.send_back(), "send back")
	same(s.box, first[1], "sending back leaves the box as it was")
	check(not s.plate.has(second[2]), "the swapped cookie went back with the plate")
	run.crack(0)
	same([s.phase, s.box], [Phase.TABLE, first[1]], "a full box is kept without asking")
	run.crack(RunController.BOX_SLOT)
	same([s.phase, s.box], [Phase.BOXING, Cookie.NONE], "cracking the boxed cookie empties the box")
	run.leave()
	same(s.meal.size(), 3, "three cookies cracked")
	check(not s.remaining().has(first[1]), "a boxed cookie never returns to today's bag")


## Whatever happened with the box, five cracks make a meal and nothing is asked in between.
func test_the_fifth_crack_ends_the_meal() -> void:
	for boxed: bool in [true, false]:
		var run := new_run()
		run.sit_down()
		var s := run.s
		while s.meal.size() < 4:
			run.crack(0)
			if s.phase == Phase.BOXING:
				run.leave()
		if boxed:
			run.swap_box(1)
		run.crack(RunController.BOX_SLOT if boxed else 0)
		same([s.phase, s.meals.size(), s.box], [Phase.SCORED, 1, Cookie.NONE], "the last cookie came from the %s" % ("box" if boxed else "plate"))


func test_a_cookie_boxed_before_the_last_crack_waits_for_the_next_meal() -> void:
	var run := new_run()
	run.sit_down()
	var s := run.s
	s.target = 1000000
	while s.meal.size() < 4:
		run.crack(0)
		if s.phase == Phase.BOXING:
			run.keep(1)
	var old := s.box
	var fresh := s.plate[2]
	run.swap_box(2)
	run.crack(2)
	same([s.phase, s.meal[4], s.box], [Phase.SCORED, old, fresh], "the old boxed cookie was cracked and the new one kept")
	run.proceed()
	same([s.phase, s.meal_index, s.box], [Phase.TABLE, 1, fresh], "it is there at Lunch")


func test_boxed_cookie_stays_out_of_the_bag_overnight() -> void:
	var run := new_run()
	run.sit_down()
	run.crack(0)
	run.keep(1)
	var boxed := run.s.box
	run.s.phase = Phase.SHOP
	run.next_day()
	same(run.s.box, boxed, "box carries overnight")
	check(not run.s.queue.has(boxed), "boxed cookie is out of the bag")
	same(run.s.queue.size(), 71, "71 left to deal")


func test_every_day_can_always_be_dealt() -> void:
	for i in 40:
		var run := new_run("DEAL-%d" % i)
		var rng := RngStream.new(i)
		for step in 4000:
			if run.s.phase in [Phase.OVER, Phase.WON]:
				break
			if run.s.phase == Phase.TABLE:
				same(run.s.plate.count(Cookie.NONE) <= 3 - run.plate_size() + 1, true, "plate is full")
				var uids := {}
				for c in run.s.remaining() + run.s.plate + run.s.meal + [run.s.box]:
					if c != Cookie.NONE:
						check(not uids.has(Cookie.uid(c)), "a cookie is in two places at once")
						uids[Cookie.uid(c)] = true
			auto_step(run, rng)
		check(run.s.phase in [Phase.OVER, Phase.WON], "run %d did not finish" % i)


func test_growth_and_pay() -> void:
	var run := new_run()
	run.sit_down()
	var s := run.s
	s.ticket.assign([7, 8, 9, 22, 23, 24])
	s.heat.fill(0)
	for n in s.ticket:
		s.heat[n] = 1
	s.fortunes.assign([F.C02, F.R10])
	s.ages.assign([0, 0])
	s.dawn_cash = 12
	s.cash = 12
	s.target = 100
	s.box = Cookie.make(1, 0, 0, 900)
	s.meal.assign([Cookie.make(7, 0, 0, 901), Cookie.make(7, 0, 0, 902), Cookie.make(8, 2, 0, 903), Cookie.make(9, 0, 0, 904)])
	s.plate.assign([Cookie.make(30, 1, 0, 905), 0, 0])
	run._env = null
	run.crack(0)
	same([s.phase, s.outcome], [Phase.SCORED, RunState.Outcome.CLEARED], "cleared")
	same(s.check.heat, [[7, 1, 2], [8, 1, 2], [9, 1, 2]], "each different lucky number gains one Heat")
	same(s.check.level, [Content.Pattern.SHORT_RUN, 0, 1], "the scored pattern gains a level")
	same(s.check.pay, [["Day cleared", 4], ["Lunch not needed", 1], ["Dinner not needed", 1], ["Money makes money", 4],
		["Every penny counts", 1]], "pay")
	same(s.cash, 23, "cash")
	same(s.ages, [1, 1] as Array[int], "fortunes age")
	run.proceed()
	run.proceed()
	same(s.phase, Phase.SHOP, "shop follows the check")


func test_on_the_house() -> void:
	for row: Array in [[750, 1, 0, Phase.HOUSE], [749, 1, 0, Phase.OVER], [900, 2, 0, Phase.OVER], [900, 1, 3, Phase.OVER]]:
		var run := new_run("HOUSE", row[1])
		run.sit_down()
		var s := run.s
		s.house_day = row[2]
		s.meal_index = 2
		s.target = 1000
		s.total = row[0]
		s.box = Cookie.make(2, 0, 0, 900)
		s.fortunes.clear()
		s.ages.clear()
		s.heat.fill(0)
		s.heat[36] = 1
		s.levels.fill(0)
		s.meal.assign([Cookie.make(1, 0, 0, 901), Cookie.make(5, 1, 0, 902), Cookie.make(12, 2, 0, 903), Cookie.make(26, 3, 0, 904)])
		s.plate.assign([Cookie.make(33, 4, 0, 905), 0, 0])
		run._env = null
		s.total -= 100  # the meal itself scores 50 x 1 x 2
		run.crack(0)
		run.proceed()
		same(s.phase, row[3], "total %d on seat %d, house used on day %d" % row.slice(0, 3))


func test_curses_that_change_the_day() -> void:
	same(with_curse(Q.MERCURY).s.plate.count(0), 1, "Mercury deals two cookies")
	same(with_curse(Q.SLOW_KITCHEN).s.meals_max, 2, "Slow kitchen serves two meals")
	var sealed := with_curse(Q.FATE_SEALED)
	sealed.s.charms.assign([Content.Charm.CLOVER])
	check(not sealed.can_send_back() and not sealed.use_charm(0), "Fate is sealed blocks send-backs and charms")
	var house := new_run()
	house.s.fortunes.assign([F.C01, F.C02, F.C03, F.C04, F.C05])
	house.s.ages.assign([0, 0, 0, 0, 0])
	house.s.day = 6
	house.s.curses[6] = Q.HOUSE_DIVIDED
	house._dawn()
	house.sit_down()
	same(house.s.asleep, [F.C01, F.C03, F.C05] as Array[int], "slots 1, 3 and 5 sleep at Breakfast")
	house._begin_meal(1)
	same(house.s.asleep, [F.C02, F.C04] as Array[int], "slots 2 and 4 sleep at Lunch")
	same(with_curse(Q.EMPTY_PROMISES, 12).s.asleep.size(), 1, "Empty promises puts one fortune to sleep")
	var last := with_curse(Q.LAST_WORD, 12)
	last.s.total = 149000
	same(last.need(), 150000, "The last word needs the whole target from one meal")


func test_charms() -> void:
	var run := with_curse(Q.NONE, 4)
	var s := run.s
	s.meal.assign([Cookie.make(10, 0, 0, 901)])
	var c := s.plate[0]
	s.charms.assign([Content.Charm.THREAD, Content.Charm.HORSESHOE])
	check(not run.use_charm(0, 0, Cookie.tag(c)), "Red thread needs a different tag")
	check(run.use_charm(0, 0, (Cookie.tag(c) + 1) % 5), "Red thread")
	same(Cookie.tag(s.plate[0]), (Cookie.tag(c) + 1) % 5, "new tag")
	check(not run.use_charm(0, 0, Cookie.num(c) + 2), "Horseshoe moves one step only")
	var step := 1 if Cookie.num(c) < 36 else -1
	check(run.use_charm(0, 0, Cookie.num(c) + step), "Horseshoe")
	same([Cookie.num(s.plate[0]), Cookie.uid(s.plate[0])], [Cookie.num(c) + step, Cookie.uid(c)], "same cookie, new number")
	s.charms.assign([Content.Charm.WISHBONE, Content.Charm.CAT])
	check(not run.use_charm(0, 1, 36 if Cookie.num(s.plate[1]) != 36 else 35), "Wishbone copies only numbers in the meal")
	check(run.use_charm(0, 1, 10), "Wishbone")
	same(Cookie.num(s.plate[1]), 10, "copied number")
	check(run.use_charm(0, 2), "Black cat")
	same([Cookie.tag(s.plate[2]), s.extra_base], [Content.Tag.MISFORTUNE, 20], "Black cat effect")
	s.charms.assign([Content.Charm.CRYSTAL, Content.Charm.CLOVER])
	run.use_charm(0)
	run.use_charm(0)
	same([run.upcoming().size(), s.send_backs, s.charms.size()], [2, 4, 0], "Crystal ball and clover")
	var next: Array = run.upcoming()[0]
	run.send_back()
	same(s.plate, next, "the Crystal ball told the truth")


func test_orders() -> void:
	var run := new_run()
	var s := run.s
	s.phase = Phase.SHOP
	s.cash = 100
	var lucky := s.ticket[0]
	check(run.order(Content.Order.EXTRA_SPICY, lucky), "Extra spicy")
	same([s.heat[lucky], s.cash], [4, 97], "+3 Heat for $3")
	check(not run.order(Content.Order.EXTRA_SPICY, lucky), "one order per visit")
	s.order_done = false
	same(run.price_order(Content.Order.EXTRA_SPICY), 4, "repeating an order costs $1 more")
	check(run.order(Content.Order.DOUBLE_UP, lucky), "Double up")
	same(run.copies_in_bag(lucky), 4, "four copies")
	var off := range(1, 37).filter(func(n: int) -> bool: return s.heat[n] == 0)
	s.order_done = false
	check(run.order_problem(Content.Order.EIGHTY_SIX, lucky, off[0]) != "", "86 it never touches the ticket")
	check(run.order(Content.Order.EIGHTY_SIX, off[0], off[1]), "86 it")
	same(s.bag.size(), 70, "four cookies gone")
	for i in range(1, 3):
		s.order_done = false
		check(run.order(Content.Order.EIGHTY_SIX, off[i * 2], off[i * 2 + 1]), "86 it again")
	s.order_done = false
	check(not run.order(Content.Order.EIGHTY_SIX, off[8], off[9]), "the bag never drops below 60")
	var heat := s.heat[lucky]
	check(run.order(Content.Order.SUBSTITUTION, lucky, off[10]), "Substitution")
	same([s.heat[lucky], s.heat[off[10]], s.ticket.has(off[10]), s.ticket.size()], [0, heat, true, 6], "Heat moves with it")


func test_shop_money_and_slots() -> void:
	var run := new_run()
	var s := run.s
	s.phase = Phase.SHOP
	s.cash = 0
	run._stock()
	check(not run.buy_cookie(0) and not run.buy_open_slip() and not run.restock(), "nothing is free")
	s.cash = 100
	check(run.buy_cookie(0) and s.phase == Phase.SLIPS and s.slips.size() == 3, "three slips")
	check(not s.slips.any(func(f: int) -> bool: return s.fortunes.has(f)), "slips are never fortunes you hold")
	run.leave_slips()
	check(not run.buy_cookie(0), "sold out")
	s.fortunes.assign([F.C01, F.C02, F.C03, F.C04, F.R01])
	s.ages.assign([5, 5, 5, 5, 5])
	s.open_slip = {"fortune": F.A01, "sold": false}
	s.cash = 10
	check(not run.buy_open_slip(-1), "five slots are full")
	check(run.buy_open_slip(4), "replace the fifth")
	same([s.fortunes[4], s.ages[4], s.cash], [F.A01, 0, 10 - 10 + 3], "the old Rare is sold for $3")


func test_saving_between_any_two_commands_changes_nothing() -> void:
	for i in 12:
		var run := new_run("SAVE-%d" % i, 1 + i % 5, i % 3) if i % 4 > 0 else RunController.begin_lesson("SAVE-%d" % i)
		var rng := RngStream.new(i)
		for step in 700:
			if run.s.phase in [Phase.OVER, Phase.WON]:
				break
			var text := JSON.stringify(run.s.to_dict())
			var loaded := RunState.from_dict(JSON.parse_string(text))
			same_state(loaded, run.s, "run %d step %d" % [i, step])
			if not problems.is_empty():
				return
			run = RunController.new(loaded)
			auto_step(run, rng)


func test_replaying_commands_gives_the_same_run() -> void:
	for i in 10:
		var lesson := i % 5 == 0
		var run := RunController.begin_lesson("REPLAY-%d" % i) if lesson else new_run("REPLAY-%d" % i, 1, i % 3)
		var rng := RngStream.new(100 + i)
		for step in 900:
			if run.s.phase in [Phase.OVER, Phase.WON]:
				break
			auto_step(run, rng)
		var again := RunController.begin_lesson("REPLAY-%d" % i) if lesson else new_run("REPLAY-%d" % i, 1, i % 3)
		for command: Array in run.s.commands.duplicate(true):
			check(Replay.apply(again, command), "replay rejected %s" % [command])
		same_state(again.s, run.s, "replay %d" % i)


func test_previews_never_change_state() -> void:
	var run := new_run()
	run.sit_down()
	for i in 4:
		var before := JSON.stringify(run.s.to_dict())
		for slot in run.options():
			run.preview(slot)
			run.one_away(run.option(slot))
		run.odds()
		run.standing()
		run.visible_patterns()
		same(JSON.stringify(run.s.to_dict()), before, "state")
		var shown := run.preview(0)
		run.crack(0)
		if run.s.phase == Phase.BOXING:
			run.keep(1)
		same(run.standing().luck, shown.luck, "what was shown is what happened")


func test_known_odds() -> void:
	same(snappedf(RunController.plate_chance(21, 6, 3), 0.01), 0.66, "the worked example: 6 of 21 clears 66% of the time")
	same(RunController.plate_chance(21, 0, 3), 0.0, "no outs")
	same(RunController.plate_chance(3, 1, 3), 1.0, "the whole bag is dealt")


func test_odds_count_a_box_that_a_send_back_would_unlock() -> void:
	var run := with_curse(Q.NONE, 8)
	var s := run.s
	s.ticket.assign([7, 8, 9, 22, 23, 24])
	s.heat.fill(0)
	for n in s.ticket:
		s.heat[n] = 5
	s.levels.fill(0)
	s.levels[Content.Pattern.SHORT_RUN] = 2
	s.fortunes.assign([F.R11])
	s.ages.assign([0])
	s.meal.assign([Cookie.make(7, 0, 0, 901), Cookie.make(16, 1, 0, 902), Cookie.make(8, 0, 0, 903), Cookie.make(30, 4, 0, 904)])
	s.plate.assign([Cookie.make(1, 0, 0, 905), Cookie.make(13, 0, 0, 906), Cookie.make(36, 0, 0, 907)])
	s.box = Cookie.make(9, 2, 0, 908)
	s.box_before = s.box
	s.send_backs = 1
	s.target = 9000
	run._env = null
	same(run.preview(RunController.BOX_SLOT).luck, 6800, "the boxed 9 now")
	same([run.odds().box, run.odds().chance], [true, 1.0], "after the last send-back it clears")
	run.send_back()
	same(run.preview(RunController.BOX_SLOT).luck, 10200, "and it really does")


func test_growth_preview_matches_growth() -> void:
	for i in 12:
		var run := new_run("GROW-%d" % i)
		run.sit_down()
		while run.s.meal.size() < 4:
			run.crack(0)
			if run.s.phase == Phase.BOXING:
				run.keep(1)
		run.s.target = 1
		var told := run.growth_if_cracked(2)
		run.crack(2)
		same(run.s.check.heat.map(func(h: Array) -> int: return h[0]), Array(told.heat), "numbers that heat up")
		same(run.s.check.level[0] if not run.s.check.level.is_empty() else 0, told.pattern, "pattern that levels up")


func test_charm_previews_tell_the_truth() -> void:
	for kind in Content.charms.size():
		var run := with_curse(Q.NONE, 4)
		var s := run.s
		s.fortunes.assign([F.C10, F.C11, F.R01])
		s.ages.assign([0, 0, 0])
		s.meal.assign([Cookie.make(10, 0, 0, 901), Cookie.make(11, 1, 0, 902)])
		s.charms.assign([kind])
		run._env = null
		var slot := 1 if Content.charms[kind].targets_cookie else -1
		var c := run.option(1)
		var value: int = {Content.Charm.THREAD: (Cookie.tag(c) + 1) % 5, Content.Charm.HORSESHOE: Cookie.num(c) - 1 if Cookie.num(c) > 1 else 2, Content.Charm.WISHBONE: 10}.get(kind, 0)
		var before := JSON.stringify(s.to_dict())
		var told := run.preview_charm(0, slot, value).luck
		same(JSON.stringify(s.to_dict()), before, "previewing %s changed something" % Content.charms[kind].name)
		check(run.use_charm(0, slot, value), Content.charms[kind].name)
		same(run.preview(1).luck if slot >= 0 else run.standing().luck, told, Content.charms[kind].name)


func test_a_finished_run_is_recorded_once() -> void:
	var p := Profile.new(false)
	var s := RunState.new()
	s.run_id = "a"
	s.phase = Phase.WON
	p.record_run(s)
	p.record_run(s)
	same([p.runs.size(), p.seat_wins[0]], [1, 1], "recorded twice")


func test_one_away_hint_from_the_wireframe() -> void:
	var run := with_curse(Q.NONE, 11)
	var s := run.s
	s.fortunes.clear()
	s.ages.clear()
	s.levels.fill(0)
	s.levels[Content.Pattern.SHORT_RUN] = 5
	s.levels[Content.Pattern.PAIR] = 2
	s.meal.assign([Cookie.make(7, 0, 0, 901), Cookie.make(8, 0, 0, 902), Cookie.make(24, 1, 0, 903)])
	var left: Array[int] = []
	for n: int in [6, 8, 9, 22, 23, 24, 25, 30]:
		left.append(Cookie.make(n, 0, 0, 910 + n))
	s.queue = left
	s.dealt = 0
	s.plate.assign([0, Cookie.make(23, 0, 0, 990), 0])
	s.box = 0
	run._env = null
	var hints := run.one_away(s.plate[1])
	same(hints[0], {"pattern": Content.Pattern.SHORT_RUN, "numbers": [6, 9, 22, 25]}, "short run")
	same(hints[1], {"pattern": Content.Pattern.PAIR, "numbers": [8, 23, 24]}, "pair")


func test_guided_first_day() -> void:
	var run := RunController.begin_lesson("FIRST")
	var s := run.s
	same(s.curses[3], Q.FATE_SEALED, "the first curse is always Fate is sealed")
	check(s.curses[6] != Q.FATE_SEALED, "and it does not come back on day 6")
	run.sit_down()
	for number: int in [7, 16, 8, 30]:
		var slot := s.plate.find_custom(func(c: int) -> bool: return Cookie.num(c) == number)
		check(slot >= 0, "%d is on the plate" % number)
		check(not run.swap_box(slot), "no box on day 1")
		run.crack(slot)
	same(s.plate.map(func(c: int) -> int: return Cookie.num(c)), [9, 30, 14], "the last plate")
	same([run.preview(0).luck, run.preview(1).luck, run.preview(2).luck], [1000, 1000, 200], "same Luck, two futures")
	run.crack(0)
	run.proceed()
	run.proceed()
	same([s.sealed[0].free, s.shop_charms.size()], [true, 0], "the first shop: a free cookie, no charms yet")
	check(not run.order(0, 7), "no special orders yet")
	run.next_day()
	run.sit_down()
	same(s.plate.filter(func(c: int) -> bool: return s.heat[Cookie.num(c)] > 0).size(), 2, "day 2 opens with two lucky numbers")
	run.crack(0)
	run.keep(1)
	run.crack(0)
	check(run.can_send_back(), "send back opens on the third plate")
	check(s.plate.all(func(c: int) -> bool: return s.heat[Cookie.num(c)] == 0), "which has nothing useful")


func test_a_missed_seven_comes_back() -> void:
	var run := RunController.begin_lesson("FIRST")
	run.sit_down()
	run.crack(1)
	run.crack(0)
	check(run.s.plate.any(func(c: int) -> bool: return Cookie.num(c) == 7), "the third plate offers another 7: %s" % [run.s.plate.map(Cookie.describe)])


func test_any_first_pick_still_reaches_two_futures() -> void:
	for a in 3:
		for b in 3:
			var run := RunController.begin_lesson("FIRST")
			run.sit_down()
			run.crack(0)
			run.crack(a)
			run.crack(1)
			run.crack(b)
			same([run.preview(0).luck, run.preview(1).luck], [1000, 1000], "picks %d and %d" % [a, b])


func test_matches_simulated_runs() -> void:
	var folder := OS.get_environment("TTC_GOLDEN")  # point this at a bigger set from cmd/v2golden to check more seeds
	var file := FileAccess.open((folder if folder != "" else "res://tests/golden") + "/runs.jsonl", FileAccess.READ)
	var days := 0
	while not file.eof_reached():
		var line := file.get_line()
		if line == "":
			continue
		for day: Dictionary in RunState._whole(JSON.parse_string(line)):
			_replay_day(day)
			days += 1
	check(days > 200, "only %d simulated days" % days)
	print("        compared %d simulated days" % days)


## Loads the simulator's state at dawn, deals the same plates, makes the same choices and compares the evening.
func _replay_day(day: Dictionary) -> void:
	var where := "day %d" % day.day
	var run := new_run()
	var s := run.s
	var before: Dictionary = day.before
	s.day = day.day
	s.curses = {day.day: day.curse} if day.curse > 0 else {}
	s.cash = before.cash
	s.heat.fill(0)
	s.ticket.clear()
	for h: Array in before.heat:
		s.heat[h[0]] = h[1]
		s.ticket.append(h[0])
	s.levels.assign(before.lv)
	s.fortunes.assign(before.f)
	s.ages.assign(before.ages)
	s.last_pattern = before.last
	s.house_day = 1 if before.saved else 0
	s.bag.clear()
	for t: Array in before.bag:
		s.bag.append(Cookie.make(t[0], t[1], 0, s.bag.size() + 1))
	s.box = Cookie.make(before.box[0], before.box[1], 0, 999) if not before.box.is_empty() else Cookie.NONE
	run._dawn()
	s.queue.clear()
	for p: Dictionary in day.plates:
		for t: Array in p.t:
			s.queue.append(Cookie.make(t[0], t[1], 0, 1000 + s.queue.size()))
	run.sit_down()
	var meal := 0
	for p: Dictionary in day.plates:
		if s.phase == Phase.SCORED:
			run.proceed()
		if p.m != meal or s.meal.is_empty():
			meal = p.m
			s.asleep.assign(p.get("off", []))
			run._env = null
		if p.get("jade", false) and s.jade_coins == 0:
			s.charms.push_front(Content.Charm.JADE)
			run.use_charm(0)
		if p.sb > s.send_backs:
			s.charms.push_front(Content.Charm.CLOVER)
			run.use_charm(0)
		same(s.send_backs, p.sb, where + " send-backs")
		if p.c < 0:
			check(run.send_back(), where + " send back")
			continue
		if p.k >= 0 and p.k < 3:
			run.swap_box(p.k)
			if p.c == RunController.BOX_SLOT:
				p.c = p.k
		elif p.k < 0:
			s.box = Cookie.NONE if p.c != RunController.BOX_SLOT else s.box
		check(run.crack(p.c), where + " crack")
		if s.phase == Phase.BOXING:
			run.leave()
	var after: Dictionary = day.after
	same(s.meals.map(func(m: Dictionary) -> int: return m.luck), day.lucks, where + " Luck")
	same(s.total, day.total, where + " total")
	same(s.outcome == RunState.Outcome.CLEARED, day.clear, where + " cleared")
	same(s.outcome == RunState.Outcome.HOUSE, day.house, where + " on the house")
	same(s.cash, after.cash, where + " cash")
	same(s.ages, _ints(after.ages), where + " ages")
	same(s.levels, _ints(after.lv), where + " levels")
	same(s.last_pattern, after.last, where + " last pattern")
	for h: Array in after.heat:
		same(s.heat[h[0]], h[1], where + " Heat of %d" % h[0])
	same([Cookie.num(s.box), Cookie.tag(s.box)] if s.boxed() else [], after.box, where + " box")


func _ints(a: Array) -> Array[int]:
	var out: Array[int] = []
	out.assign(a)
	return out
