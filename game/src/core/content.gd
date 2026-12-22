class_name Content
## Every rule, number and line of text in the game. Values come from the design document (v2) and the balance simulator
## in tools/balance-sim; change them there first, then here.

const VERSION := 1

enum Tag { WEALTH, SOCIAL, WONDER, OPPORTUNITY, MISFORTUNE }
enum Pattern {
	LOOSE, PAIR, PARITY, SHORT_RUN, SAME_DOZEN, STEADY, TWO_PAIRS, LONG_RUN, TRIPLE, PERFECT_RUN, FULL_HOUSE, FOUR, FIVE,
}
enum Fortune {
	C01, C02, C03, C04, C05, C06, C07, C08, C09, C10, C11, C12, C13, C14,
	R01, R02, R03, R04, R05, R06, R07, R08, R09, R10, R11, R12,
	A01, A02, A03, A04, A05, A06,
}
enum Rarity { COMMON, RARE, ANCIENT }
enum Curse {
	NONE, FRIDAY_13, BROKEN_MIRROR, BAD_KARMA, MERCURY, FATE_SEALED, HOUSE_DIVIDED, SLOW_KITCHEN, LAST_WORD,
	EMPTY_PROMISES, UNLUCKY_STARS,
}
enum Charm { CLOVER, PENNY, CRYSTAL, THREAD, CAT, HORSESHOE, WISHBONE, JADE }
enum Order { EXTRA_SPICY, DOUBLE_UP, EIGHTY_SIX, SUBSTITUTION }
enum Shape { NEIGHBORS, LADDER, SCATTER }

const TAG_NAMES: PackedStringArray = ["Wealth", "Social", "Wonder", "Opportunity", "Misfortune"]
const MEAL_NAMES: PackedStringArray = ["Breakfast", "Lunch", "Dinner"]
const RARITY_NAMES: PackedStringArray = ["Common", "Rare", "Ancient"]

const DAYS := 12
const MEAL_SIZE := 5
const SLOTS := 5
const MAX_CHARMS := 2
const TARGETS: PackedInt32Array = [800, 2000, 3500, 6500, 10000, 13000, 21000, 30000, 35000, 65000, 100000, 150000]
const CURSED_DAYS: PackedInt32Array = [3, 6, 9, 12]
const START_CASH := 5
const SCATTER_CASH := 4
const SEND_BACKS := 3
const START_HEAT := 1
const BASE_PER_COOKIE := 10
const TICKET_START := 2
const LUCKY_BREAK_FINAL := 2

const PAY_CLEAR := 4
const PAY_CURSED := 2
const PAY_UNSERVED := 1

const PRICE: PackedInt32Array = [4, 6, 9]
const SELL: PackedInt32Array = [2, 3, 4]
const SLIP_MARKUP := 1
const ORDER_PRICE := 3
const RESTOCK_PRICE := 2
const SPICY_HEAT := 3
const MIN_BAG := 60
const SLIPS_PER_COOKIE := 3
const HOUSE_NUM := 3  # On the house covers a miss at 3/4 of the target or better.
const HOUSE_DEN := 4

## Percent chance of Common, Rare, Ancient after days 1-3, 4-7 and 8-11.
const RARITY_ODDS := [[80, 20, 0], [55, 38, 7], [35, 50, 15]]

const MINOR_CURSES: PackedInt32Array = [Curse.BROKEN_MIRROR, Curse.BAD_KARMA, Curse.FATE_SEALED, Curse.HOUSE_DIVIDED]
const MAJOR_CURSES: PackedInt32Array = [Curse.FRIDAY_13, Curse.MERCURY, Curse.SLOW_KITCHEN]
const FINALE_CURSES: PackedInt32Array = [Curse.LAST_WORD, Curse.EMPTY_PROMISES, Curse.UNLUCKY_STARS]


class PatternDef:
	extends Resource
	var id: int
	var name: String
	var needs: String
	var value: int
	var per_level: int

	func _init(id_: int, name_: String, needs_: String, value_: int, per_level_: int) -> void:
		id = id_
		name = name_
		needs = needs_
		value = value_
		per_level = per_level_


class FortuneDef:
	extends Resource
	var id: int
	var key: String
	var name: String
	var effect: String
	var brief: String
	var rarity: int

	func _init(id_: int, key_: String, name_: String, effect_: String, brief_: String) -> void:
		id = id_
		key = key_
		name = name_
		effect = effect_
		brief = brief_
		rarity = {"C": Rarity.COMMON, "R": Rarity.RARE, "A": Rarity.ANCIENT}[key_[0]]


class CurseDef:
	extends Resource
	var id: int
	var key: String
	var name: String
	var effect: String
	var brief: String

	func _init(id_: int, key_: String, name_: String, effect_: String, brief_: String) -> void:
		id = id_
		key = key_
		name = name_
		effect = effect_
		brief = brief_


class CharmDef:
	extends Resource
	var id: int
	var key: String
	var name: String
	var effect: String
	var price: int
	var targets_cookie: bool

	func _init(id_: int, key_: String, name_: String, effect_: String, price_: int, targets: bool) -> void:
		id = id_
		key = key_
		name = name_
		effect = effect_
		price = price_
		targets_cookie = targets


class OrderDef:
	extends Resource
	var id: int
	var key: String
	var name: String
	var effect: String
	var help: String

	func _init(id_: int, key_: String, name_: String, effect_: String, help_: String) -> void:
		id = id_
		key = key_
		name = name_
		effect = effect_
		help = help_


class ShapeDef:
	extends Resource
	var id: int
	var name: String
	var good_at: String
	var bonus: String

	func _init(id_: int, name_: String, good_at_: String, bonus_: String) -> void:
		id = id_
		name = name_
		good_at = good_at_
		bonus = bonus_


class SeatDef:
	extends Resource
	var id: int
	var name: String
	var adds: String

	func _init(id_: int, name_: String, adds_: String) -> void:
		id = id_
		name = name_
		adds = adds_


static var patterns: Array[PatternDef] = [
	PatternDef.new(Pattern.LOOSE, "Loose change", "nothing, every meal has it", 1, 0),
	PatternDef.new(Pattern.PAIR, "Pair", "two the same", 2, 1),
	PatternDef.new(Pattern.PARITY, "Odd / Even", "all five odd, or all even", 2, 1),
	PatternDef.new(Pattern.SHORT_RUN, "Short run", "three in a row", 4, 2),
	PatternDef.new(Pattern.SAME_DOZEN, "Same dozen", "all in 1–12, 13–24 or 25–36", 6, 3),
	PatternDef.new(Pattern.STEADY, "Steady steps", "four in equal steps of 2+", 6, 3),
	PatternDef.new(Pattern.TWO_PAIRS, "Two pairs", "two different pairs", 8, 4),
	PatternDef.new(Pattern.LONG_RUN, "Long run", "four in a row", 10, 5),
	PatternDef.new(Pattern.TRIPLE, "Triple", "three the same", 10, 5),
	PatternDef.new(Pattern.PERFECT_RUN, "Perfect run", "five in a row", 20, 10),
	PatternDef.new(Pattern.FULL_HOUSE, "Full house", "three the same, two the same", 20, 10),
	PatternDef.new(Pattern.FOUR, "Four of a kind", "four the same", 24, 12),
	PatternDef.new(Pattern.FIVE, "Five of a kind", "five the same", 40, 20),
]

static var fortunes: Array[FortuneDef] = [
	FortuneDef.new(Fortune.C01, "C01", "Good things come in threes",
			"+30 Base if three or more cookies share a tag.", "+30 Base if 3 share a tag"),
	FortuneDef.new(Fortune.C02, "C02", "Every penny counts",
			"+8 Base per Wealth cookie. A clearing meal with two or more also pays $1.", "+8 Base per Wealth"),
	FortuneDef.new(Fortune.C03, "C03", "The lowly shall rise",
			"+8 Base for each number from 1 to 12.", "+8 Base per number 1–12"),
	FortuneDef.new(Fortune.C04, "C04", "Odds are in your favor",
			"+6 Pattern if all five numbers are odd.", "+6 Pattern if all odd"),
	FortuneDef.new(Fortune.C05, "C05", "A balanced life",
			"+20 Base if the meal has four different tags, +40 if it has all five.", "+20 or +40 Base for 4 or 5 tags"),
	FortuneDef.new(Fortune.C06, "C06", "A familiar face",
			"+3 Pattern if any number repeats.", "+3 Pattern on a repeat"),
	FortuneDef.new(Fortune.C07, "C07", "Seek new horizons",
			"+2 Pattern if the meal has a number from each dozen (1–12, 13–24, 25–36).", "+2 Pattern with all dozens"),
	FortuneDef.new(Fortune.C08, "C08", "Lucky streak",
			"+1 Ticket for every hit.", "+1 Ticket per hit"),
	FortuneDef.new(Fortune.C09, "C09", "A friend in need",
			"Each Social cookie gives +6 Base for every Social cookie in the meal. One gives 6, two give 24, three give 54.",
			"+6 Base, Social squared"),
	FortuneDef.new(Fortune.C10, "C10", "Silver linings",
			"+12 Base per Misfortune cookie.", "+12 Base per Misfortune"),
	FortuneDef.new(Fortune.C11, "C11", "Patience pays",
			"+1 Ticket for each send-back you have left.", "+1 Ticket per send-back left"),
	FortuneDef.new(Fortune.C12, "C12", "Small steps",
			"+5 Pattern when the meal scores a run of any length.", "+5 Pattern on a run"),
	FortuneDef.new(Fortune.C13, "C13", "Wish upon a star",
			"+1 Pattern per Wonder cookie.", "+1 Pattern per Wonder"),
	FortuneDef.new(Fortune.C14, "C14", "Opportunity knocks",
			"+1 Ticket per Opportunity cookie.", "+1 Ticket per Opportunity"),
	FortuneDef.new(Fortune.R01, "R01", "Good company",
			"Final +0.2× for each different lucky number in the meal.", "+0.2× per lucky number"),
	FortuneDef.new(Fortune.R02, "R02", "Keep in step",
			"Steady steps needs only three numbers in equal steps, not four.", "Steady steps needs only 3"),
	FortuneDef.new(Fortune.R03, "R03", "Two wrongs make a right",
			"Final ×2 if exactly two cookies are Misfortune.", "×2 with exactly 2 Misfortune"),
	FortuneDef.new(Fortune.R04, "R04", "Less is more",
			"Final +0.25× for each empty fortune slot.", "+0.25× per empty slot"),
	FortuneDef.new(Fortune.R05, "R05", "History repeats itself",
			"Final ×2 when a meal scores the same pattern as your last meal, even from yesterday. Loose change never counts.",
			"×2 for the same pattern again"),
	FortuneDef.new(Fortune.R06, "R06", "A penny saved",
			"+3 Base for every $1 you hold at dawn, up to +75.", "+3 Base per $1 at dawn"),
	FortuneDef.new(Fortune.R07, "R07", "Life comes full circle",
			"Final ×1.5 if your first and last cookies share a tag. ×4 if they share a number.",
			"×1.5 or ×4 if first matches last"),
	FortuneDef.new(Fortune.R08, "R08", "A change of heart",
			"A cookie one away from a lucky number adds half that number's Heat to Ticket, rounded up. It is not a hit.",
			"Near misses add half Heat"),
	FortuneDef.new(Fortune.R09, "R09", "The early bird",
			"If your first cookie is a hit, its Heat counts four times.", "First hit counts Heat ×4"),
	FortuneDef.new(Fortune.R10, "R10", "Money makes money",
			"Clearing a day pays $2 more, plus $1 for every $5 you held at dawn. Up to $5.", "Clearing pays $2 to $5 more"),
	FortuneDef.new(Fortune.R11, "R11", "Nothing ventured",
			"Final ×1.5 while you have no send-backs left.", "×1.5 with no send-backs left"),
	FortuneDef.new(Fortune.R12, "R12", "Good things take time",
			"Final +0.1× for each day cleared since you took it.", "+0.1× per day cleared"),
	FortuneDef.new(Fortune.A01, "A01", "Make your own luck",
			"Your first miss each meal adds your hottest number's Heat to Ticket.", "First miss adds your top Heat"),
	FortuneDef.new(Fortune.A02, "A02", "Fortune favors the bold",
			"If a meal has no hits, the Heat of your whole ticket counts instead.", "No hits: the whole ticket counts"),
	FortuneDef.new(Fortune.A03, "A03", "Lightning strikes twice",
			"Your two leftmost fortunes count twice. Bonuses double; multipliers apply twice. Skips Ancients.",
			"Your two leftmost count twice"),
	FortuneDef.new(Fortune.A04, "A04", "All roads lead home",
			"Every cookie counts as every tag for your fortunes.", "Every cookie is every tag"),
	FortuneDef.new(Fortune.A05, "A05", "The more the merrier",
			"When a lucky number appears more than once in a meal, each copy's Heat counts three times.",
			"Repeated lucky numbers: Heat ×3"),
	FortuneDef.new(Fortune.A06, "A06", "The end is the beginning",
			"Loose change scores as your best leveled pattern. Every meal qualifies for Loose change.",
			"Loose change scores as your best"),
]

static var curses: Array[CurseDef] = [
	CurseDef.new(Curse.NONE, "", "", "", ""),
	CurseDef.new(Curse.FRIDAY_13, "friday_13", "Friday the 13th",
			"Your hottest lucky number is a miss today. If two tie, the lower one.", "your hottest number is a miss"),
	CurseDef.new(Curse.BROKEN_MIRROR, "broken_mirror", "Broken mirror",
			"Misfortune cookies give no Base and can't hit. They still count for patterns and tags.",
			"Misfortune gives no Base, can't hit"),
	CurseDef.new(Curse.BAD_KARMA, "bad_karma", "Bad karma",
			"Pattern levels don't count today. Every pattern scores its printed value.", "pattern levels don't count"),
	CurseDef.new(Curse.MERCURY, "mercury", "Mercury retrograde",
			"Plates hold two cookies instead of three.", "plates hold only two cookies"),
	CurseDef.new(Curse.FATE_SEALED, "fate_is_sealed", "Fate is sealed",
			"No send-backs and no charms today.", "no send-backs, no charms"),
	CurseDef.new(Curse.HOUSE_DIVIDED, "house_divided", "A house divided",
			"Fortunes in slots 1, 3 and 5 sleep at Breakfast and Dinner. Slots 2 and 4 sleep at Lunch.",
			"your fortunes take turns sleeping"),
	CurseDef.new(Curse.SLOW_KITCHEN, "slow_kitchen", "Slow kitchen",
			"Only two meals are served today.", "only two meals are served"),
	CurseDef.new(Curse.LAST_WORD, "last_word", "The last word",
			"Meals don't add up. Only your single best meal counts toward the target.", "only your best meal counts"),
	CurseDef.new(Curse.EMPTY_PROMISES, "empty_promises", "Empty promises",
			"One random fortune sleeps at each meal. You see which before the first plate.", "one fortune sleeps each meal"),
	CurseDef.new(Curse.UNLUCKY_STARS, "unlucky_stars", "Unlucky stars",
			"Heat counts half today, rounded up.", "Heat counts half"),
]

static var charms: Array[CharmDef] = [
	CharmDef.new(Charm.CLOVER, "clover", "Four-leaf clover", "One extra send-back today.", 2, false),
	CharmDef.new(Charm.PENNY, "penny", "Lucky penny", "+25 Base for this meal.", 2, false),
	CharmDef.new(Charm.CRYSTAL, "crystal", "Crystal ball", "See the next two plates, in order.", 2, false),
	CharmDef.new(Charm.THREAD, "thread", "Red thread", "Change one cookie's tag to any other.", 2, true),
	CharmDef.new(Charm.CAT, "cat", "Black cat", "Turn one cookie into Misfortune. +20 Base for this meal.", 2, true),
	CharmDef.new(Charm.HORSESHOE, "horseshoe", "Horseshoe", "Move one cookie's number up or down by 1.", 3, true),
	CharmDef.new(Charm.WISHBONE, "wishbone", "Wishbone", "One cookie copies a number already in this meal.", 3, true),
	CharmDef.new(Charm.JADE, "jade", "Jade coin", "Final ×1.5 for this meal.", 3, false),
]

static var orders: Array[OrderDef] = [
	OrderDef.new(Order.EXTRA_SPICY, "extra_spicy", "Extra spicy", "+3 Heat on one lucky number", "Tap a lucky number."),
	OrderDef.new(Order.DOUBLE_UP, "double_up", "Double up", "Two more copies of a number",
			"Tap any number. Two more copies join your bag for the rest of the run."),
	OrderDef.new(Order.EIGHTY_SIX, "86_it", "86 it", "Remove two numbers from the bag",
			"Tap two numbers that are not on your ticket. Every copy leaves your bag for good."),
	OrderDef.new(Order.SUBSTITUTION, "substitution", "Substitution", "Swap a lucky number, keep its Heat",
			"Tap the lucky number to give up, then the number to take."),
]

static var shapes: Array[ShapeDef] = [
	ShapeDef.new(Shape.NEIGHBORS, "Neighbors", "Two runs of three. Hits and runs line up.", "No starting bonus"),
	ShapeDef.new(Shape.LADDER, "Ladder", "Equal steps. Suits Steady steps and Odd / Even.", "No starting bonus"),
	ShapeDef.new(Shape.SCATTER, "Scatter", "Nothing adjacent. Suits pairs, tags and near misses.", "Starts with $4 extra"),
]

static var seats: Array[SeatDef] = [
	SeatDef.new(1, "Counter", "The standard game, with one save on the house."),
	SeatDef.new(2, "Booth", "No save. The first miss ends the run."),
	SeatDef.new(3, "Corner table", "Every target is 25% higher."),
	SeatDef.new(4, "Window", "Two send-backs a day instead of three."),
	SeatDef.new(5, "Chef's table", "Days 3, 6 and 9 all draw from the major curses."),
]

## The two tags printed on each number's two cookies. Index 0 is unused.
const TAGS := [
	[0, 0], [3, 2], [1, 1], [1, 3], [4, 1], [4, 2], [3, 4], [0, 2], [0, 0], [2, 4], [3, 0], [2, 3], [0, 1],
	[4, 4], [2, 0], [0, 1], [4, 1], [3, 0], [4, 2], [3, 4], [2, 3], [3, 0], [1, 2], [0, 1], [1, 2],
	[1, 0], [1, 4], [4, 3], [3, 2], [0, 1], [3, 4], [1, 0], [3, 4], [1, 2], [0, 3], [2, 4], [2, 0],
]

const EVENTS := [
	["", ""],
	["First in line", "First snow"],
	["Table for two", "Share an umbrella"],
	["Three's company", "Third time lucky"],
	["Lose one glove", "Join a quartet"],
	["Stub a toe", "Find a starfish"],
	["A spare seat opens", "Spill the tea"],
	["Find a lucky penny", "Spot a rainbow"],
	["Double your change", "Win a free lunch"],
	["On cloud nine", "A stitch too late"],
	["Get top marks", "Find ten dollars"],
	["11:11 on the clock", "Eleventh-hour offer"],
	["A dozen on the house", "Dinner for twelve"],
	["Walk under a ladder", "Break a mirror"],
	["Find a love letter", "Refund in the post"],
	["Fifteen percent tip", "Fifteen minutes of fame"],
	["Chip a tooth", "Sweet sixteen party"],
	["Catch an early train", "Sell an old book"],
	["Lose at mini golf", "Hole in one"],
	["Find an open door", "Miss the last bus"],
	["See a shooting star", "Discover a shortcut"],
	["Key to the door", "A forgotten bill"],
	["Meet your double", "See two moons"],
	["Change in a coat", "Two share a birthday"],
	["Talk all night", "Midnight sun"],
	["Secret Santa", "Quarter in the couch"],
	["A pen pal writes", "Soup on your shirt"],
	["Key snaps in lock", "Backstage pass"],
	["A second interview", "Full moon rises"],
	["Leap-year bonus", "Leap-day wedding"],
	["Thirty-day trial", "Late by a minute"],
	["New Year's Eve party", "Year-end bonus"],
	["Break the ice", "Slip on the ice"],
	["Old record, new friend", "A strange melody"],
	["Sell a painting", "Right place, right time"],
	["Perfect photograph", "Blurry photograph"],
	["Double rainbow", "Pot of gold"],
]

const ALL_TAGS := 0b11111

## Which tags a fortune cares about, as a bit mask.
const FORTUNE_TAGS := {
	Fortune.C01: ALL_TAGS, Fortune.C02: 1 << Tag.WEALTH, Fortune.C05: ALL_TAGS, Fortune.C09: 1 << Tag.SOCIAL,
	Fortune.C10: 1 << Tag.MISFORTUNE, Fortune.C13: 1 << Tag.WONDER, Fortune.C14: 1 << Tag.OPPORTUNITY,
	Fortune.R03: 1 << Tag.MISFORTUNE, Fortune.R07: ALL_TAGS,
}


static func fresh_bag() -> PackedInt32Array:
	var bag := PackedInt32Array()
	for n in range(1, 37):
		for e in 2:
			bag.append(Cookie.make(n, TAGS[n][e], e, bag.size() + 1))
	return bag


static func fortune_by_key(key: String) -> int:
	for f in fortunes:
		if f.key == key:
			return f.id
	return -1


static func fortunes_of(rarity: int) -> Array[int]:
	var out: Array[int] = []
	for f in fortunes:
		if f.rarity == rarity:
			out.append(f.id)
	return out


## Startup check. Returns a list of problems; an empty list means the content is sound.
static func validate() -> PackedStringArray:
	var bad := PackedStringArray()
	for table: Array in [patterns, fortunes, charms, orders, shapes]:
		for i in table.size():
			if table[i].id != i:
				bad.append("%s has id %d at index %d" % [table[i].name, table[i].id, i])
	for i in range(1, curses.size()):
		if curses[i].id != i:
			bad.append("curse %s is out of order" % curses[i].name)
	for p in range(1, patterns.size()):
		if patterns[p].per_level * 2 != patterns[p].value:
			bad.append("%s: a level must add half the printed value" % patterns[p].name)
	if fortunes.size() != 32 or TAGS.size() != 37 or EVENTS.size() != 37:
		bad.append("content table has the wrong size")
	var tag_count := [0, 0, 0, 0, 0]
	for c in fresh_bag():
		tag_count[Cookie.tag(c)] += 1
	if tag_count != [15, 15, 14, 14, 14]:
		bad.append("tag totals are %s" % [tag_count])
	for row in RARITY_ODDS:
		if row[0] + row[1] + row[2] != 100:
			bad.append("rarity odds must add up to 100")
	return bad
