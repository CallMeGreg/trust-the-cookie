class_name Coach
## The notes of the guided first run. They point out consequences and leave the choice alone; they never say what is best.
## The words are always the same: crack, box, send back, hit, Heat, pattern, Luck.

## {title, text, step} or an empty dictionary.
static func table_note(run: RunController, picked: int) -> Dictionary:
	var s := run.s
	if not s.lesson:
		return {}
	if s.day == 1 and s.meal_index == 0:
		return _first_meal(run, picked)
	if s.day == 2 and s.meal_index == 0:
		if s.phase == RunState.Phase.BOXING:
			return {} if picked >= 0 else _note("Box one for later.", "It waits through every plate, meal and night until you crack it or swap it.")
		if s.meal.is_empty() and s.plates == 1 and picked < 0 and s.box == s.box_before:
			var hits := s.plate.filter(func(c: int) -> bool: return run.env().is_hit(c)).map(func(c: int) -> int: return Cookie.num(c))
			if hits.size() >= 2:
				return _note("The To-Go Box is open.", "%d and %d are both lucky. Which one do you want now, and which one later? Crack one, box the other." % hits.slice(0, 2))
		if s.meal.size() == 2 and picked < 0 and s.send_backs == Content.SEND_BACKS:
			return _note("Nothing you want? Send it back.", "Three new cookies arrive and your box stays as it is. You get %d send-backs a day." % Content.SEND_BACKS)
	return {}


static func _first_meal(run: RunController, picked: int) -> Dictionary:
	var s := run.s
	match s.meal.size():
		0:
			if picked < 0:
				return _note("Tap a cookie.", "Every cookie holds a number. The first tap shows what it would do. Nothing is final until you crack it.", 1)
			return _note("Tap again to crack it.", "Five cracked cookies make a meal.", 1)
		1:
			var c := s.meal[0]
			if run.env().is_hit(c):
				return _note("%d is on your ticket. That's a hit." % Cookie.num(c), "Every hit adds that number's Heat, the little pepper, to Ticket. None of these three is on your ticket.", 2)
			return _note("Look for your ticket numbers.", "A cookie marked LUCKY is on your ticket. Cracking it is a hit, and adds its Heat to Ticket.", 2)
		2:
			return _note("Three numbers multiply.", "Base × Pattern × Ticket makes your Luck. Today needs %s." % Style.number(s.target), 3)
		3:
			return _note("Now look for a pattern.", "Repeats, runs and equal steps raise Pattern. Tap Pattern up there to see them all.", 4)
		4:
			return _two_futures(run)
	return {}


static func _two_futures(run: RunController) -> Dictionary:
	var s := run.s
	var ways: Array = []
	for slot in run.options():
		var r := run.preview(slot)
		if run.clears(r.luck):
			ways.append([Cookie.num(run.option(slot)), r])
	if ways.size() < 2:
		if ways.size() == 1:
			return _note("%d clears the day." % ways[0][0], "The number under each cookie is the exact Luck it would make.", 5)
		return _note("Not enough yet, and that's fine.", "What you make here is banked. Lunch and Dinner are still to come.", 5)
	var parts: PackedStringArray = []
	for w: Array in ways.slice(0, 2):
		var r: ScoreResult = w[1]
		parts.append("%d makes a %s and heats %s." % [w[0], Content.patterns[r.pattern_id].name, _count_words(r.distinct)])
	return _note("Both clear the day.", " ".join(parts) + " What wins gets stronger, so pick the one you want more of.", 5)


static func _count_words(n: int) -> String:
	return ["no lucky numbers", "one lucky number", "two lucky numbers", "three lucky numbers", "four lucky numbers", "five lucky numbers"][n]


static func _note(title: String, text: String, step := 0) -> Dictionary:
	return {"title": title, "text": text, "step": step}
