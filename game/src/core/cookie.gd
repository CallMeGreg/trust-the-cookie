class_name Cookie
## A cookie is a plain int, so bags, plates and saves stay cheap and comparable:
## uid << 11 | event << 9 | tag << 6 | number. Zero means "no cookie".

const NONE := 0


static func make(number: int, tag_id: int, event_id: int, uid_: int) -> int:
	return uid_ << 11 | event_id << 9 | tag_id << 6 | number


static func num(c: int) -> int:
	return c & 63


static func tag(c: int) -> int:
	return (c >> 6) & 7


static func event(c: int) -> int:
	return (c >> 9) & 3


static func uid(c: int) -> int:
	return c >> 11


static func with_num(c: int, number: int) -> int:
	return (c & ~63) | number


static func with_tag(c: int, tag_id: int) -> int:
	return (c & ~(7 << 6)) | tag_id << 6


static func event_text(c: int) -> String:
	return Content.EVENTS[num(c)][event(c)] if num(c) > 0 else ""


static func describe(c: int) -> String:
	return "%d %s" % [num(c), Content.TAG_NAMES[tag(c)]]
