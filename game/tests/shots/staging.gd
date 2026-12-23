class_name Staging
## Puts the game into the situations drawn in the wireframes and mockups.

const ALL: PackedStringArray = ["title", "title_new", "how", "ticket", "first_fortune", "dawn", "dawn_curse", "dawn_fog", "dawn_storm", "dawn_clear",
	"first_plate", "two_futures", "table", "table_pick", "table_boxing", "table_boxing_three", "table_last", "charm", "charm_pick", "bag", "patterns", "fortune", "factor",
	"scored", "lucky_break", "check", "check_first", "house", "shop", "shop_calm", "shop_first", "shop_pick", "slips_sealed", "slips", "order", "order_sub",
	"replace", "over", "won", "journal", "journal_numbers", "journal_slips", "settings", "glossary", "pause", "seats"]

const W := 0
const S := 1
const O := 2
const D := 3
const M := 4
const F := Content.Fortune
const P := Content.Pattern


static func c(number: int, tag: int, uid := 0) -> int:
	var event := 0 if Content.TAGS[number][0] == tag else 1
	return Cookie.make(number, tag, event, uid if uid > 0 else 100 + number * 2 + event)


## Day 11, Lunch, fourth plate: the hero example from the design document.
static func hero() -> RunController:
	var run := RunController.begin("7K4-QXL", 1, 0, F.C12)
	var s := run.s
	s.day = 11
	s.curses = {3: Content.Curse.BAD_KARMA, 6: Content.Curse.BROKEN_MIRROR, 9: Content.Curse.MERCURY, 12: Content.Curse.LAST_WORD}
	s.cash = 4
	_ticket(s, {7: 7, 8: 5, 9: 3, 22: 4, 23: 7, 24: 6})
	s.levels[P.SHORT_RUN] = 5
	s.levels[P.PAIR] = 2
	s.levels[P.SAME_DOZEN] = 1
	s.fortunes.assign([F.C12, F.C08, F.C02, F.R01])
	s.ages.assign([6, 5, 4, 2])
	s.charms.assign([Content.Charm.JADE, Content.Charm.HORSESHOE])
	run._dawn()
	s.phase = RunState.Phase.TABLE
	s.meal_index = 1
	s.last_pattern = P.SHORT_RUN
	s.send_backs = 2
	s.total = 4547
	s.best_today = 4547
	var breakfast: Array[int] = [c(9, O), c(26, S), c(7, O), c(26, M), c(12, W)]
	var record := Scoring.score(run.env(), breakfast, true).to_dict()
	record.cookies = breakfast
	record.name = "Breakfast"
	s.meals = [record]
	s.meal.assign([c(7, W), c(8, W), c(24, S)])
	s.plate.assign([c(6, D), c(23, W), c(31, S)])
	s.box = c(22, O)
	s.box_before = s.box
	s.plates = 4
	_remove_dealt(s, breakfast + s.meal + s.plate + [s.box])
	s.dealt = 18
	run._env = null
	return run


## Day 8, Dinner, last plate: known odds.
static func last_cookie() -> RunController:
	var run := RunController.begin("7K4-QXL", 1, 1, F.R02)
	var s := run.s
	s.day = 8
	s.curses = {9: Content.Curse.MERCURY}
	s.cash = 6
	_ticket(s, {4: 3, 9: 5, 14: 4, 19: 6, 24: 5, 29: 4})
	s.levels[P.STEADY] = 4
	s.levels[P.PAIR] = 1
	s.levels[P.PARITY] = 1
	s.fortunes.assign([F.R02, F.C10, F.C13])
	s.ages.assign([3, 5, 2])
	run._dawn()
	s.phase = RunState.Phase.TABLE
	s.meal_index = 2
	s.last_pattern = P.STEADY
	s.send_backs = 1
	s.total = 21350
	s.meals = [{"luck": 6580, "name": "Breakfast"}, {"luck": 14770, "name": "Lunch"}]
	s.meal.assign([c(19, M), c(30, M), c(14, O), c(3, S)])
	s.plate.assign([c(26, S), c(17, D), c(34, W)])
	s.box = c(1, O)
	s.box_before = s.box
	var left: Array[int] = []
	for n: int in [5, 7, 9, 12, 12, 18, 19, 20, 22, 24, 25, 27, 28, 29, 30, 31, 33, 33, 35, 35, 36]:
		left.append(c(n, Content.TAGS[n][1 if left.any(func(x: int) -> bool: return Cookie.num(x) == n) else 0]))
	s.queue = left
	s.dealt = 0
	run._env = null
	return run


static func _ticket(s: RunState, heat: Dictionary) -> void:
	s.heat.fill(0)
	s.ticket.clear()
	for n: int in heat:
		s.ticket.append(n)
		s.heat[n] = heat[n]


static func _remove_dealt(s: RunState, gone: Array) -> void:
	for x: int in gone:
		var i := s.queue.find_custom(func(q: int) -> bool: return Cookie.num(q) == Cookie.num(x) and Cookie.tag(q) == Cookie.tag(x))
		if i >= 0:
			s.queue.remove_at(i)


static func use(run: RunController) -> void:
	App.run = run


static func shop_run(first := false) -> RunController:
	var run := hero()
	var s := run.s
	s.phase = RunState.Phase.SHOP
	s.cash = 10
	s.heat[7] = 8
	s.heat[8] = 6
	s.heat[22] = 5
	s.heat[23] = 8
	s.heat[24] = 7
	s.charms.assign([])
	s.sealed = [{"rarity": 1, "sold": false, "free": false}, {"rarity": 0, "sold": false, "free": false}]
	s.open_slip = {"fortune": F.R05, "sold": false}
	s.shop_charms = [{"charm": Content.Charm.WISHBONE, "sold": false, "free": false}, {"charm": Content.Charm.CLOVER, "sold": false, "free": false}]
	s.orders.assign([1, 2, 0, 0])
	if first:
		run = RunController.begin_lesson("FIRST")
		run.sit_down()
		for number: int in [7, 16, 8, 30, 9]:
			run.crack(run.s.plate.find_custom(func(x: int) -> bool: return Cookie.num(x) == number))
		run.proceed()
		run.proceed()
	return run


static func stage(scene: String, main: Main) -> void:
	App.profile = Profile.new(false)
	App.profile.taught = true
	for lesson: String in ["charms", "curse", "orders"]:
		App.profile.heard[lesson] = true
	App.run = null
	match scene:
		"title":
			use(hero())
			main._swap("title", false)
		"title_new":
			App.profile.taught = false
			main._swap("title", false)
		"how":
			App.profile.taught = false
			main._swap("how", false)
		"ticket":
			load("res://src/screens/ticket_screen.gd").seed_text = "7K4-QXL"
			main._swap("ticket", false)
		"first_fortune":
			TicketScreenChoice.seed_text = "7K4-QXL"
			main._swap("first_fortune", false)
			main.screen._choose(0)
		"dawn", "dawn_curse", "dawn_fog", "dawn_storm", "dawn_clear":
			var run := hero()
			var s := run.s
			s.day = {"dawn": 2, "dawn_curse": 6, "dawn_fog": 5, "dawn_storm": 8, "dawn_clear": 10}[scene]
			s.curses[6] = Content.Curse.BAD_KARMA
			run._dawn()
			use(run)
			main._swap("dawn", false)
		"first_plate", "two_futures":
			var run := RunController.begin_lesson("FIRST")
			run.sit_down()
			if scene == "two_futures":
				for number: int in [7, 16, 8, 30]:
					run.crack(run.s.plate.find_custom(func(x: int) -> bool: return Cookie.num(x) == number))
			use(run)
			main._swap("table", false)
		"table", "table_pick", "bag", "patterns", "fortune", "factor", "glossary", "pause", "charm", "charm_pick":
			use(hero())
			main._swap("table", false)
			match scene:
				"table_pick": main.screen._pick(1)
				"bag": main.open_sheet(BagSheet.new())
				"patterns": main.open_sheet(PatternSheet.new())
				"fortune": main.open_sheet(FortuneSheet.new(F.R01, 3))
				"factor": main.open_sheet(FactorSheet.new(2))
				"pause": main.open_sheet(PauseSheet.new())
				"glossary": main.open_sheet(GlossarySheet.new())
				"charm": main.screen._use_charm(0)
				"charm_pick":
					main.screen._use_charm(1)
					main.screen._charm_panel.aim(2)
		"table_boxing", "table_boxing_three":
			var run := hero()
			if scene == "table_boxing":
				run.s.box = 0
				run.s.box_before = 0
			run.crack(1 if scene == "table_boxing" else 3)
			use(run)
			main._swap("table", false)
		"table_last":
			use(last_cookie())
			main._swap("table", false)
		"scored", "lucky_break":
			var run := hero()
			if scene == "scored":
				run.crack(0)
				run.s.plate.assign([c(34, D), c(1, D), c(12, S)])
				run.crack(3)
			else:
				run.crack(1)
				run.crack(3)
			use(run)
			main._swap("table", false)
			main.screen._open_score(false)
		"check", "check_first":
			var run := hero()
			if scene == "check":
				run.crack(1)
				run.crack(3)
			else:
				run = RunController.begin_lesson("FIRST")
				run.sit_down()
				for number: int in [7, 16, 8, 30, 9]:
					run.crack(run.s.plate.find_custom(func(x: int) -> bool: return Cookie.num(x) == number))
			run.proceed()
			use(run)
			main._swap("check", false)
		"house":
			var run := hero()
			run.s.day = 5
			run.s.target = 10000
			run.s.total = 8420
			run.s.phase = RunState.Phase.HOUSE
			use(run)
			main._swap("house", false)
		"shop", "shop_calm", "shop_pick", "replace":
			use(shop_run())
			if scene == "shop_calm":
				App.run.s.day = 10
			main._swap("shop", false)
			if scene == "shop_pick":
				main.screen._tap(1, 0)
			if scene == "replace":
				App.run.s.fortunes.append(F.C13)
				App.run.s.ages.append(1)
				main.open_sheet(ReplaceSheet.new(F.R05, func(_i: int) -> void: pass))
		"shop_first":
			use(shop_run(true))
			main._swap("shop", false)
		"slips_sealed", "slips":
			var run := shop_run()
			run.buy_cookie(0)
			run.s.slips.assign([F.R09, F.R06, F.R07])
			use(run)
			main._swap("slips", false)
			if scene == "slips":
				main.screen._cookie.snap()
				Juice.finish_all()
				main.screen._choose(0)
		"order", "order_sub":
			use(shop_run())
			OrderChoice.kind = 0 if scene == "order" else 3
			main._swap("order", false)
			main.screen._choose(23)
			if scene == "order_sub":
				main.screen._choose(9)
				main.screen._choose(21)
		"over":
			var run := hero()
			var s := run.s
			s.day = 9
			s.phase = RunState.Phase.OVER
			s.target = 35000
			s.total = 28310
			s.last_outs = 7
			s.last_left = 36
			s.house_day = 5
			s.best_meal = 15980
			s.best_meal_day = 9
			s.best_meal_index = 1
			use(run)
			main._swap("over", false)
		"won":
			var run := hero()
			run.s.day = 12
			run.s.phase = RunState.Phase.WON
			run.s.best_meal = 202464
			run.s.lucky_breaks = 2
			run.s.heat[23] = 12
			use(run)
			main._swap("won", false)
		"journal", "journal_numbers", "journal_slips":
			var p := App.profile
			for pair: Array in [["C06", 12], ["R01", 9], ["C12", 8], ["R09", 5], ["A04", 1], ["C02", 0], ["C08", 3], ["R05", 0]]:
				p.fortunes[pair[0]] = pair[1]
			for n in 20:
				p.numbers["%d:%d" % [n * 7 % 36 + 1, n % 2]] = 1
			p.seat_wins.assign([4, 1, 0, 0, 0])
			p.slips = [{"text": "Trust the cookie, not the oven.", "date": "2026-12-22", "seat": 1}, {"text": "Someone saves you the window seat.", "date": "2026-12-20", "seat": 2}]
			load("res://src/screens/journal_screen.gd").tab = {"journal": 0, "journal_numbers": 1, "journal_slips": 3}[scene]
			main._swap("journal", false)
		"settings":
			main._swap("settings", false)
		"seats":
			App.profile.seat_wins.assign([2, 0, 0, 0, 0])
			main._swap("ticket", false)
			main.open_sheet(SeatSheet.new(1, func(_n: int) -> void: pass))
