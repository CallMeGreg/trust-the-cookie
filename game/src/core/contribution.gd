class_name Contribution
## What each fortune is doing to a meal right now, in a few characters: "+24 Base", "×1.6 Final". Fortunes that change a rule
## instead of adding something are measured by scoring the meal again without them.

## Returns fortune id -> [amount, factor]. A fortune that does nothing has an empty amount.
static func all(run: RunController, meal: Array[int]) -> Dictionary:
	var env := run.env()
	var r := Scoring.score(env, meal, true)
	var out := {}
	for f in env.fortunes:
		if env.asleep.has(f):
			out[f] = ["asleep", ""]
			continue
		var found: Array = ["", ""]
		for group: Array in [[r.base_lines, "Base"], [r.pattern_lines, "Pattern"], [r.ticket_lines, "Ticket"], [r.final_lines, "Final"]]:
			for line: Array in group[0]:
				if line[2] == f and found[0] == "":
					found = ["=" + line[1] if f == Content.Fortune.A06 else line[1], group[1]]
		if found[0] == "":
			if f == Content.Fortune.R10:
				found = ["$%d" % mini(2 + env.dawn_cash / 5, 5), "on clear"]
			else:
				var bare := Scoring.score(_without(env, f), meal).luck
				if bare > 0 and r.luck > bare:
					found = ["×" + ScoreResult.ratio_text(r.luck, bare), "Luck"]
		out[f] = found
	return out


static func _without(env: ScoreEnv, f: int) -> ScoreEnv:
	var e := ScoreEnv.new()
	for key: String in ["heat", "levels", "good_things_age", "curse", "send_backs", "last_pattern", "asleep", "extra_base", "jade_coins", "dawn_cash"]:
		e.set(key, env.get(key))
	e.slots = env.slots - 1  # keep the number of empty slots the same, so Less is more is not credited
	e.fortunes = env.fortunes.filter(func(x: int) -> bool: return x != f)
	return e.prepare()
