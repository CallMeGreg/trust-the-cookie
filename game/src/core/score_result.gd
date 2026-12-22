class_name ScoreResult
extends RefCounted

var luck := 0
var pattern_id := 0
var base := 0
var pattern := 0
var ticket := 0
var final_num := 1
var final_den := 1
var hits := 0
var distinct := 0
var lucky_break := false
## Filled only when itemizing. Each line is [label, amount_text, fortune_id or -1].
var base_lines: Array = []
var pattern_lines: Array = []
var ticket_lines: Array = []
var final_lines: Array = []
## Indices of the cookies that form the scoring pattern.
var members: PackedInt32Array = []


func has_final() -> bool:
	return final_num != final_den


func final_text() -> String:
	return ratio_text(final_num, final_den)


## Shows a ratio with as few digits as it needs, two at most: 2, 1.6, 2.25.
static func ratio_text(num: int, den: int) -> String:
	var hundredths := (num * 200 + den) / (den * 2)
	if hundredths % 100 == 0:
		return str(hundredths / 100)
	if hundredths % 10 == 0:
		return "%d.%d" % [hundredths / 100, hundredths / 10 % 10]
	return "%d.%02d" % [hundredths / 100, hundredths % 100]


func to_dict() -> Dictionary:
	return {
		"luck": luck, "pattern_id": pattern_id, "base": base, "pattern": pattern, "ticket": ticket, "num": final_num,
		"den": final_den, "hits": hits, "distinct": distinct, "break": lucky_break, "members": Array(members),
		"base_lines": base_lines, "pattern_lines": pattern_lines, "ticket_lines": ticket_lines, "final_lines": final_lines,
	}


static func from_dict(d: Dictionary) -> ScoreResult:
	var r := ScoreResult.new()
	r.luck = int(d.luck)
	r.pattern_id = int(d.pattern_id)
	r.base = int(d.base)
	r.pattern = int(d.pattern)
	r.ticket = int(d.ticket)
	r.final_num = int(d.num)
	r.final_den = int(d.den)
	r.hits = int(d.hits)
	r.distinct = int(d.distinct)
	r.lucky_break = bool(d["break"])
	r.members = PackedInt32Array(d.members)
	for key: String in ["base_lines", "pattern_lines", "ticket_lines", "final_lines"]:
		var lines: Array = []
		for line: Array in d[key]:
			lines.append([str(line[0]), str(line[1]), int(line[2])])
		r.set(key, lines)
	return r
