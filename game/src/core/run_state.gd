class_name RunState
extends RefCounted
## One run, complete. Plain data only: RunController is the only thing that changes it, and to_dict()/from_dict() must
## round-trip every field so that saving between any two commands changes nothing.

enum Phase {
	DAWN,  ## Today's target is on screen, nothing dealt yet.
	TABLE,  ## A plate is on the table.
	BOXING,  ## A cookie was cracked and the To-Go Box is empty: keep one of the others, or none.
	SCORED,  ## Five cookies cracked, the meal's sum is on screen.
	CHECK,  ## Day cleared: growth and pay.
	HOUSE,  ## A near miss, covered once per run.
	SHOP,
	SLIPS,  ## A sealed cookie is open: three slips, keep one or none.
	OVER,
	WON,
}
enum Outcome { NEXT_MEAL, CLEARED, HOUSE, OVER }

const INT_FIELDS: PackedStringArray = [
	"seed_value", "seat", "shape", "phase", "day", "cash", "next_uid", "box", "last_pattern", "house_day", "target", "total",
	"best_today", "send_backs", "meal_index", "meals_max", "dawn_cash", "dealt", "box_before", "extra_base", "jade_coins",
	"peek", "outcome", "restocks", "slips_rarity", "lucky_breaks", "cracks", "best_meal", "best_meal_day",
	"best_meal_index", "last_left", "last_outs", "plates", "first_fortune",
]
const LIST_FIELDS: PackedStringArray = [
	"ticket", "heat", "levels", "fortunes", "ages", "charms", "bag", "orders", "queue", "meal", "plate", "asleep",
	"slips", "seen",
]

var run_id := ""  # names this run in the journal, so its result can never be counted twice
var seed_text := ""
var seed_value := 0
var seat := 1
var shape := 0
var lesson := false
var phase: int = Phase.DAWN
var day := 1
var cash := Content.START_CASH

var ticket: Array[int] = []
var heat: Array[int] = []  # by number, 0..37
var levels: Array[int] = []  # by pattern
var fortunes: Array[int] = []  # in slot order
var ages: Array[int] = []  # days cleared since each was taken, same order
var charms: Array[int] = []
var bag: Array[int] = []  # every cookie the run owns
var next_uid := 1
var first_fortune := 0
var box := Cookie.NONE
var last_pattern := -1
var orders: Array[int] = [0, 0, 0, 0]  # how often each special order was bought
var house_day := 0
var curses := {}  # day -> curse

# Today.
var queue: Array[int] = []  # today's cookies in the order they are dealt
var dealt := 0
var target := 0
var total := 0
var best_today := 0
var send_backs := 0
var meal_index := 0
var meals_max := 3
var dawn_cash := 0
var meals: Array = []  # one dictionary per scored meal

# This meal.
var meal: Array[int] = []
var plate: Array[int] = []  # always three slots; 0 is an empty spot
var plates := 0  # plates dealt this meal, send-backs included
var box_before := Cookie.NONE  # what the box held when this plate was dealt
var extra_base := 0
var jade_coins := 0
var peek := 0  # upcoming plates the Crystal ball still shows
var asleep: Array[int] = []
var outcome: int = Outcome.NEXT_MEAL
var check := {}  # what grew and what was paid

# Shop.
var sealed: Array = []  # {rarity, sold, free}
var open_slip := {}  # {fortune, sold}
var shop_charms: Array = []  # {charm, sold, free}
var order_done := false
var free_order := -1
var restocks := 0
var slips: Array[int] = []
var slips_rarity := 0

# For the summary and the journal.
var lucky_breaks := 0
var cracks := 0
var best_meal := 0
var best_meal_day := 0
var best_meal_index := 0
var last_left := 0
var last_outs := -1
var history: Array = []  # one dictionary per finished day
var seen: Array[int] = []  # fortunes held at any point
var gave_up := false
var written := ""
var commands: Array = []


func _init() -> void:
	heat.resize(38)
	heat.fill(0)
	levels.resize(Content.patterns.size())
	levels.fill(0)


func curse() -> int:
	return curses.get(day, Content.Curse.NONE)


func next_cursed_day() -> int:
	for d in Content.CURSED_DAYS:
		if d > day:
			return d
	return 0


func boxed() -> bool:
	return box != Cookie.NONE


func remaining() -> Array[int]:
	return queue.slice(dealt)


func hottest_number() -> int:
	return ScoreEnv.hottest(PackedInt32Array(heat))


func to_dict() -> Dictionary:
	var d := {"version": Content.VERSION, "run_id": run_id, "seed_text": seed_text, "lesson": lesson, "order_done": order_done,
		"free_order": free_order, "gave_up": gave_up, "written": written}
	for key in INT_FIELDS:
		d[key] = get(key)
	d["seed_value"] = str(seed_value)  # JSON numbers are doubles and would lose the low bits
	for key in LIST_FIELDS:
		d[key] = (get(key) as Array).duplicate()
	var by_day := {}
	for k: int in curses:
		by_day[str(k)] = curses[k]
	d["curses"] = by_day
	for key: String in ["meals", "check", "sealed", "open_slip", "shop_charms", "history", "commands"]:
		d[key] = get(key).duplicate(true)
	return d


static func from_dict(d: Dictionary) -> RunState:
	if int(d.get("version", 0)) != Content.VERSION:
		return null
	var s := RunState.new()
	s.run_id = str(d.get("run_id", ""))
	s.seed_text = str(d.seed_text)
	s.lesson = bool(d.lesson)
	s.order_done = bool(d.order_done)
	s.free_order = int(d.free_order)
	s.gave_up = bool(d.gave_up)
	s.written = str(d.written)
	for key in INT_FIELDS:
		s.set(key, int(d[key]))
	s.seed_value = str(d.seed_value).to_int()
	for key in LIST_FIELDS:
		var list: Array[int] = []
		for v: Variant in d[key]:
			list.append(int(v))
		s.set(key, list)
	for k: String in d.curses:
		s.curses[k.to_int()] = int(d.curses[k])
	for key: String in ["meals", "check", "sealed", "open_slip", "shop_charms", "history", "commands"]:
		s.set(key, _whole(d[key]))
	return s


## JSON turns every number into a float. All numbers in a run are whole, so turn them back.
static func _whole(v: Variant) -> Variant:
	match typeof(v):
		TYPE_FLOAT:
			return int(v)
		TYPE_ARRAY:
			return (v as Array).map(_whole)
		TYPE_DICTIONARY:
			var out := {}
			for k: Variant in v:
				out[k] = _whole(v[k])
			return out
	return v
