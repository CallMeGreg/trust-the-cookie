package v2

import (
	"math"
)

func (g *Run) owned(f int) bool {
	for _, x := range g.B.F {
		if x == f {
			return true
		}
	}
	return false
}

func (g *Run) roll(rar int, not map[int]bool) int {
	var c []int
	for f := 0; f < NF; f++ {
		if Rarity(f) == rar && !g.owned(f) && !not[f] {
			c = append(c, f)
		}
	}
	if len(c) == 0 {
		return -1
	}
	return c[g.Rng.Intn(len(c))]
}

func (g *Run) rarity(day int) int {
	i := 0
	if day >= 4 {
		i = 1
	}
	if day >= 8 {
		i = 2
	}
	x := g.Rng.Float64()
	o := g.R.Rare[i]
	if x < o[0] {
		return 0
	}
	if x < o[0]+o[1] {
		return 1
	}
	return 2
}

// value is the shopper's estimate of a build's strength in log-Luck.
func (g *Run) value(seed uint64) float64 {
	daysLeft := float64(12 - g.Day)
	b := &g.B
	age := b.Age[R12]
	if g.owned(R12) {
		b.Age[R12] += int(daysLeft/2 + 0.5)
	}
	mu, sig := Est(b, 0, b.SBMax-1, g.N, seed, b.Cash, 1)
	b.Age[R12] = age
	v := mu - 0.15*sig
	if g.owned(R10) {
		v += 0.025 * float64(r10(b.Cash)) * daysLeft
	}
	if g.owned(C02) {
		v += 0.012 * daysLeft
	}
	for _, f := range b.F {
		v += g.Bias[f]
	}
	if g.Noise > 0 {
		v += g.Rng.NormFloat64() * g.Noise
	}
	return v
}

func min(a, b int) int {
	if a < b {
		return a
	}
	return b
}

// MinBag keeps three meals, every send-back and two clovers dealable.
const MinBag = 60

var sell = [3]int{2, 3, 4}

// withFortune evaluates adding f (replacing the least valuable slot if full).
func (g *Run) withFortune(f int, seed uint64) (float64, int) {
	b := &g.B
	if len(b.F) < b.Slots {
		b.F = append(b.F, f)
		v := g.value(seed)
		b.F = b.F[:len(b.F)-1]
		return v, -1
	}
	bv, bi := math.Inf(-1), -1
	for i := range b.F {
		old := b.F[i]
		b.F[i] = f
		if v := g.value(seed) + 0.03*float64(sell[Rarity(old)]); v > bv {
			bv, bi = v, i
		}
		b.F[i] = old
	}
	return bv, bi
}

func (g *Run) install(f, slot int) {
	b := &g.B
	b.Age[f] = 0
	if slot < 0 {
		b.F = append(b.F, f)
		return
	}
	old := b.F[slot]
	b.Cash += sell[Rarity(old)]
	b.F[slot] = f
}

func (g *Run) firstFortune() {
	not := map[int]bool{}
	bf, bv := -1, math.Inf(-1)
	seed := uint64(g.Rng.Int63())
	for i := 0; i < 3; i++ {
		f := g.roll(0, not)
		not[f] = true
		v, _ := g.withFortune(f, seed)
		if v > bv {
			bf, bv = f, v
		}
	}
	g.install(bf, -1)
}

func (g *Run) shop(day int) {
	b := &g.B
	restocks := 0
	ordered := false
	stock := func() (ck [2]int, slip int) {
		ck = [2]int{g.rarity(day), g.rarity(day)}
		slip = g.roll(g.rarity(day), nil)
		return
	}
	ck, slip := stock()
	ckOK := [2]bool{true, true}
	const lam = 0.035
	seed := uint64(g.Rng.Int63())
	buy := func(p int) { b.Cash -= p; g.Stat.Spent += p }
	for iter := 0; iter < 12; iter++ {
		base := g.value(seed)
		bestNet, act, arg, arg2 := 0.02, "", 0, 0
		// open slip
		if slip >= 0 && !g.owned(slip) {
			p := g.R.Price[Rarity(slip)] + g.R.SlipMarkup
			if b.Cash >= p {
				v, s := g.withFortune(slip, seed)
				if n := v - base - lam*float64(p); n > bestNet {
					bestNet, act, arg, arg2 = n, "slip", slip, s
				}
			}
		}
		// sealed cookies: value a random three-slip crack
		for i, r := range ck {
			p := g.R.Price[r]
			if !ckOK[i] || b.Cash < p {
				continue
			}
			tot, reps := 0.0, 2
			for q := 0; q < reps; q++ {
				bg := 0.0
				not := map[int]bool{}
				for s := 0; s < g.R.Slips; s++ {
					f := g.roll(r, not)
					if f < 0 {
						continue
					}
					not[f] = true
					if v, _ := g.withFortune(f, seed); v-base > bg {
						bg = v - base
					}
				}
				tot += bg
			}
			if n := tot/float64(reps) - lam*float64(p); n > bestNet {
				bestNet, act, arg = n, "cookie", i
			}
		}
		// special order
		cost := func(k int) int { return g.R.OrderCost + g.R.OrderStep*g.Ordered[k] }
		pay := func(k int) float64 {
			if b.Cash < cost(k) {
				return 99
			}
			return lam * float64(cost(k))
		}
		if !ordered && b.Cash >= g.R.OrderCost {
			var tk []int8
			for n := int8(1); n <= 36; n++ {
				if b.Heat[n] > 0 {
					tk = append(tk, n)
				}
			}
			for _, n := range tk {
				b.Heat[n] += int8(g.R.SpicyHeat)
				if v := g.value(seed) - base - pay(0); v > bestNet {
					bestNet, act, arg = v, "spicy", int(n)
				}
				b.Heat[n] -= int8(g.R.SpicyHeat)
				bg := b.Bag
				for i := 0; i < g.R.Dup; i++ {
					b.Bag = append(b.Bag[:len(b.Bag):len(b.Bag)], Tile{n, TagTable[n][i%2]})
				}
				if v := g.value(seed) - base - pay(1); v > bestNet {
					bestNet, act, arg = v, "double", int(n)
				}
				b.Bag = bg
			}
			// 86: try a few random pairs of off-ticket numbers
			if len(b.Bag) >= MinBag+4 {
				for q := 0; q < 4; q++ {
					x, y := int8(1+g.Rng.Intn(36)), int8(1+g.Rng.Intn(36))
					if x == y || b.Heat[x] > 0 || b.Heat[y] > 0 {
						continue
					}
					bg := b.Bag
					b.Bag = without(bg, x, y)
					if len(b.Bag) >= MinBag {
						if v := g.value(seed) - base - pay(2); v > bestNet {
							bestNet, act, arg, arg2 = v, "86", int(x), int(y)
						}
					}
					b.Bag = bg
				}
			}
			// substitution: any number for any number, Heat moves across; try neighbours of the ticket
			for q := 0; q < 8; q++ {
				lo, near := tk[g.Rng.Intn(len(tk))], tk[g.Rng.Intn(len(tk))]
				nn := near + int8([]int{-2, -1, 1, 2}[g.Rng.Intn(4)])
				if nn < 1 || nn > 36 || b.Heat[nn] > 0 || lo == near {
					continue
				}
				h := b.Heat[lo]
				b.Heat[lo], b.Heat[nn] = 0, h
				if v := g.value(seed) - base - pay(3); v > bestNet {
					bestNet, act, arg, arg2 = v, "sub", int(lo), int(nn)
				}
				b.Heat[lo], b.Heat[nn] = h, 0
			}
		}
		switch act {
		case "slip":
			buy(g.R.Price[Rarity(arg)] + g.R.SlipMarkup)
			g.install(arg, arg2)
			g.Stat.Bought++
			slip = -1
		case "cookie":
			r := ck[arg]
			buy(g.R.Price[r])
			ckOK[arg] = false
			not := map[int]bool{}
			bf, bs, bv := -1, -1, base
			for s := 0; s < g.R.Slips; s++ {
				f := g.roll(r, not)
				if f < 0 {
					continue
				}
				not[f] = true
				if v, sl := g.withFortune(f, seed); v > bv {
					bf, bs, bv = f, sl, v
				}
			}
			if bf >= 0 {
				g.install(bf, bs)
				g.Stat.Bought++
			}
		case "spicy":
			buy(cost(0))
			b.Heat[arg] += int8(g.R.SpicyHeat)
			ordered = true
			g.Ordered[0]++
			g.Stat.Orders[0]++
		case "double":
			buy(cost(1))
			for i := 0; i < g.R.Dup; i++ {
				b.Bag = append(b.Bag, Tile{int8(arg), TagTable[arg][i%2]})
			}
			ordered = true
			g.Ordered[1]++
			g.Stat.Orders[1]++
		case "86":
			buy(cost(2))
			b.Bag = without(b.Bag, int8(arg), int8(arg2))
			ordered = true
			g.Ordered[2]++
			g.Stat.Orders[2]++
		case "sub":
			buy(cost(3))
			b.Heat[arg], b.Heat[arg2] = 0, b.Heat[arg]
			ordered = true
			g.Ordered[3]++
			g.Stat.Orders[3]++
		default:
			rc := g.R.Restock + restocks
			if g.Smart && restocks < 3 && b.Cash >= rc+g.R.Price[0]+1 && day < 11 || g.Smart && day == 11 && b.Cash >= rc+g.R.Price[0]+1 && restocks < 4 {
				buy(rc)
				restocks++
				g.Stat.Restocks++
				ck, slip = stock()
				ckOK = [2]bool{true, true}
				continue
			}
			// leftover cash: charms for the next day
			for g.Jade+g.Clover < 2 && b.Cash >= 3 && (g.Curses[day+1] != 0 || b.Cash >= 6) {
				if g.Jade == 0 || b.Cash >= 8 {
					buy(3)
					g.Jade++
				} else {
					buy(2)
					g.Clover++
				}
			}
			return
		}
	}
}

func without(bag []Tile, xs ...int8) []Tile {
	out := make([]Tile, 0, len(bag))
	for _, t := range bag {
		keep := true
		for _, x := range xs {
			if t.Num == x {
				keep = false
			}
		}
		if keep {
			out = append(out, t)
		}
	}
	return out
}
