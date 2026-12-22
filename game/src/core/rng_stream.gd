class_name RngStream
extends RefCounted
## SplitMix64. Written out here instead of using RandomNumberGenerator so a seed gives the same run on every platform
## and in every future engine version.

enum Id { TICKET, FIRST_FORTUNE, CURSE, BAG, SHOP, SLIPS, SLEEP, SEED }

const _GOLDEN := -7046029254386353131  # 0x9e3779b97f4a7c15
const _M1 := -4658895280553007687  # 0xbf58476d1ce4e5b9
const _M2 := -7723592293110705685  # 0x94d049bb133111eb

var _state: int


func _init(seed_: int, day := 0, stream := 0, salt := 0) -> void:
	_state = combine(seed_, day, stream, salt)


static func mix(x: int) -> int:
	x = (x ^ ((x >> 30) & 0x3ffffffff)) * _M1
	x = (x ^ ((x >> 27) & 0x1fffffffff)) * _M2
	return x ^ ((x >> 31) & 0x1ffffffff)


static func combine(seed_: int, a := 0, b := 0, c := 0) -> int:
	var h := mix(seed_ + _GOLDEN)
	h = mix(h ^ (a + 1) * _GOLDEN)
	h = mix(h ^ (b + 1) * _M1)
	return mix(h ^ (c + 1) * _M2)


static func hash_text(text: String) -> int:
	var h := -3750763034362895579  # FNV-1a offset basis
	for b in text.to_utf8_buffer():
		h = (h ^ b) * 1099511628211
	return mix(h)


## A key that depends only on its arguments. Sorting by keys instead of shuffling means that adding or removing one item
## never changes the order of the others: buying something never changes tomorrow's cookies.
static func sort_key(seed_: int, a: int, b: int, c: int) -> int:
	return combine(seed_, a, b, c) & 0x7fffffffffffffff


func next() -> int:
	_state += _GOLDEN
	return mix(_state)


func below(n: int) -> int:
	return (((next() >> 32) & 0xffffffff) * n) >> 32


func unit() -> float:
	return float((next() >> 11) & 0x1fffffffffffff) / 9007199254740992.0


func shuffled(items: Array) -> Array:
	var out := items.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var j := below(i + 1)
		var t: Variant = out[i]
		out[i] = out[j]
		out[j] = t
	return out
