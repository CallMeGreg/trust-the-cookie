class_name Cook
## You never meet the cook. You see one handwritten line at the bottom of the check, reacting to how the day was won.

const LUCKY: PackedStringArray = ["Saw that from the kitchen.", "Never seen the bell ring itself before.", "Five for five. Pie's on me someday.", "I'd frame this one."]
const BREAKFAST: PackedStringArray = ["In and out before the coffee cooled.", "You didn't even open the menu.", "Quick one. I respect that.", "Barely warmed the seat."]
const CLOSE: PackedStringArray = ["Cut it close. I'd left the grill on for you.", "Last plate. I kept the light on.", "I was reaching for the lights.", "My ticket says you owed me one more minute."]
const CURSED: PackedStringArray = ["Strange night. You did fine.", "Sorry about the lights. They do that.", "Something was off with the oven. Not with you.", "Don't mention the draft. There's no draft."]
const HUGE: PackedStringArray = ["Leave some for the rest of us.", "That's more than the register goes up to.", "I had to turn the check over to fit it."]
const NO_HITS: PackedStringArray = ["Not one hit. Still got fed.", "Not one of your numbers. You eat anyway.", "Funny way to win."]
const BY_PATTERN := {
	Content.Pattern.LOOSE: ["Loose change still spends.", "A bit of everything. That's a diner."],
	Content.Pattern.PAIR: ["Two of the same. Good company for coffee.", "A pair. Table for two next time?"],
	Content.Pattern.PARITY: ["All even, or all odd. I like tidy.", "You sort your fries too?"],
	Content.Pattern.SHORT_RUN: ["One, two, three. Nice and easy.", "Neat little row. Refill?"],
	Content.Pattern.SAME_DOZEN: ["All from the same dozen. Like eggs.", "You found a shelf you like."],
	Content.Pattern.STEADY: ["You could set the clock by that.", "Even steps. My knees are jealous."],
	Content.Pattern.TWO_PAIRS: ["Two pairs. Somebody's on a double date.", "Pairs well with pie."],
	Content.Pattern.LONG_RUN: ["Four in a row. The fryer applauded.", "That's a long line for this hour."],
	Content.Pattern.TRIPLE: ["Three of them. I checked twice.", "Triple stack. Syrup's on the left."],
	Content.Pattern.PERFECT_RUN: ["Five in a row. I called my sister.", "Perfect. Don't tell anyone it happens here."],
	Content.Pattern.FULL_HOUSE: ["Full house. Quiet night, too.", "Every seat taken, on one plate."],
	Content.Pattern.FOUR: ["Four the same. Did you bake these?", "I only put two of those in."],
	Content.Pattern.FIVE: ["All five. I'm closing early.", "All five. I counted twice."],
}
const HOUSE: PackedStringArray = ["Forget it. Get some sleep.", "I rounded up. Don't make it a habit.", "You looked tired. It's covered."]
const LOST: PackedStringArray = ["Door's always open.", "Same stool tomorrow?", "It wasn't the cookies. It's never the cookies.", "I'll keep your cup."]
const WON: PackedStringArray = ["Nothing left for me to tell you. Your turn."]


static func line(s: RunState) -> String:
	var pool: Array = BY_PATTERN[Content.Pattern.LOOSE]
	if not s.meals.is_empty():
		var last: Dictionary = s.meals[-1]
		pool = BY_PATTERN[int(last.pattern_id)]
		if last["break"]:
			pool = LUCKY
		elif s.total >= s.target * 3:
			pool = HUGE
		elif int(last.hits) == 0:
			pool = NO_HITS
		elif s.meal_index == s.meals_max - 1 and s.plates > 0:
			pool = CLOSE
		elif s.curse() != Content.Curse.NONE:
			pool = CURSED
		elif s.meal_index == 0 and s.day % 3 == 1:
			pool = BREAKFAST
	return pick(pool, s)


## The same run always gets the same note.
static func pick(pool: Array, s: RunState) -> String:
	return pool[RngStream.new(s.seed_value, s.day, 77).below(pool.size())]
