package v1

import "math/rand"

// Day is a live v0.1 day with a real, depleting bag.
type Day struct {
	C       *Ctx
	Bag     []int // remaining tile ids in draw order (draw from the end)
	B       Board
	Ids     []int
	Rerolls int
}

func NewDay(c *Ctx, r *rand.Rand) *Day {
	return &Day{C: c, Bag: r.Perm(72), Rerolls: c.Allow}
}
func (d *Day) Draw3() [3]int {
	n := len(d.Bag)
	o := [3]int{d.Bag[n-1], d.Bag[n-2], d.Bag[n-3]}
	d.Bag = d.Bag[:n-3]
	return o
}
func (d *Day) Take(id int) {
	d.B.Add(TileNum(id), TileTag(id))
	d.Ids = append(d.Ids, id)
}

// Outs counts tiles in the live bag that would clear target t as the final pick.
func (d *Day) Outs(t int) int {
	k := 0
	for _, id := range d.Bag {
		b := d.B
		b.Add(TileNum(id), TileTag(id))
		if l, _ := d.C.Score(&b, d.Rerolls); l >= t {
			k++
		}
	}
	return k
}

// Policy returns the index of the chosen offer, or -1 to reroll.
type Policy func(d *Day, o [3]int, r *rand.Rand) int

func Random(d *Day, o [3]int, r *rand.Rand) int { return r.Intn(3) }

func (d *Day) scoreWith(id int) int {
	b := d.B
	b.Add(TileNum(id), TileTag(id))
	l, _ := d.C.Score(&b, d.Rerolls)
	return l
}

func isHit(d *Day, id int) bool { return d.C.Ticket>>uint(TileNum(id))&1 == 1 }

// MatchFirst takes a ticket hit whenever one is offered (best provisional score among hits),
// otherwise rerolls while it can, otherwise takes the best provisional score.
func MatchFirst(d *Day, o [3]int, r *rand.Rand) int {
	bi, bv, hit := -1, -1, false
	for i, id := range o {
		h, v := isHit(d, id), d.scoreWith(id)
		if (h && !hit) || (h == hit && v > bv) {
			bi, bv, hit = i, v, h
		}
	}
	if !hit && d.Rerolls > 0 {
		return -1
	}
	return bi
}

// Greedy follows the on-screen provisional Luck: take the biggest number shown; reroll only on the
// last pick if nothing clears.
func Greedy(target int) Policy {
	return func(d *Day, o [3]int, r *rand.Rand) int {
		bi, bv := 0, -1
		for i, id := range o {
			if v := d.scoreWith(id); v > bv {
				bi, bv = i, v
			}
		}
		if d.B.N == 4 && bv < target && d.Rerolls > 0 {
			return -1
		}
		return bi
	}
}

// Play runs a whole day and returns final Luck and unused rerolls.
func Play(c *Ctx, p Policy, r *rand.Rand) (int, int) {
	d := NewDay(c, r)
	for d.B.N < 5 {
		o := d.Draw3()
		i := p(d, o, r)
		if i < 0 {
			d.Rerolls--
			continue
		}
		d.Take(o[i])
	}
	l, _ := c.Score(&d.B, d.Rerolls)
	return l, d.Rerolls
}

// Planner plays from a solved value table, using exact live-bag outs on the last pick.
func (s *Solver) Planner(t int) Policy {
	return func(d *Day, o [3]int, r *rand.Rand) int {
		bi, bv := 0, -1.0
		k := len(d.Ids)
		for i, id := range o {
			v := s.Value(d.Ids, id, d.Rerolls, t)
			if v > bv {
				bi, bv = i, v
			}
		}
		if d.Rerolls > 0 {
			if k == 4 {
				l := d.scoreWith(o[bi])
				if l < s.Targets[t] {
					return -1
				}
				return bi
			}
			if s.StateValue(d.Ids, d.Rerolls-1, t) > bv+1e-9 {
				return -1
			}
		}
		return bi
	}
}

// StateValue is P(clear) when about to see an offer with ids locked and r rerolls left.
func (s *Solver) StateValue(ids []int, r, t int) float64 {
	k := len(ids)
	if k == 0 {
		return float64(*s.at(0, 0, 0, r, t))
	}
	so := append([]int{}, ids...)
	for i := 1; i < k; i++ {
		for j := i; j > 0 && so[j] < so[j-1]; j-- {
			so[j], so[j-1] = so[j-1], so[j]
		}
	}
	f := 0
	if s.Order {
		for i, v := range so {
			if v == ids[0] {
				f = i
			}
		}
	}
	return float64(*s.at(k, rank(so), f, r, t))
}

// Value is P(clear) after taking id. For the fifth tile it is 1 or 0.
func (s *Solver) Value(ids []int, id, r, t int) float64 {
	if len(ids) == 4 {
		var b Board
		for _, x := range ids {
			b.Add(TileNum(x), TileTag(x))
		}
		b.Add(TileNum(id), TileTag(id))
		l, _ := s.Ctx.Score(&b, r)
		if l >= s.Targets[t] {
			return 1 + float64(l)*1e-12
		}
		return float64(l) * 1e-12
	}
	return s.StateValue(append(append([]int{}, ids...), id), r, t)
}
