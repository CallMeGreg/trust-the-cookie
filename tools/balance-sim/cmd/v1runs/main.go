// Whole v0.1 runs. The shopper is greedy on estimated log-Luck; each day is then scored with the
// exact near-optimal clear probability, so a "path" yields a survival curve instead of one win/loss.
package main

import (
	"flag"
	"fmt"
	"math"
	"math/rand"

	. "trustthecookie/v1"
)

type run struct {
	r      *rand.Rand
	ticket []int
	f      []int
	cash   int
	r12    int
	yday   uint64
	jade   int
	penny  int
}

func (g *run) ctx() *Ctx {
	var m uint64
	for _, n := range g.ticket {
		m |= 1 << uint(n)
	}
	c := NewCtx(m, g.f)
	c.DawnCash, c.R12, c.Yday = g.cash, g.r12, g.yday
	return c
}

// est: hindsight-best Luck over sampled five-plate days (common random numbers via seed).
func (g *run) est(seed int64, n int) float64 {
	r := rand.New(rand.NewSource(seed))
	c := g.ctx()
	un := 1
	if c.Mask>>R11&1 == 1 {
		un = 0
	} else if c.Mask>>C11&1 == 1 {
		un = 2
	}
	t := 0.0
	for i := 0; i < n; i++ {
		p := r.Perm(72)[:15]
		best := 0
		var rec func(k int, b Board)
		rec = func(k int, b Board) {
			if k == 5 {
				if l, _ := c.Score(&b, un); l > best {
					best = l
				}
				return
			}
			for j := 0; j < 3; j++ {
				x := b
				x.Add(TileNum(p[k*3+j]), TileTag(p[k*3+j]))
				rec(k+1, x)
			}
		}
		rec(0, Board{})
		t += math.Log(float64(best) + 1)
	}
	return t / float64(n)
}

func rar(f int) int {
	if f < R01 {
		return 0
	}
	if f < A01 {
		return 1
	}
	return 2
}

var price = [3]int{4, 6, 8}
var sell = [3]int{1, 2, 3}

func (g *run) has(f int) bool {
	for _, x := range g.f {
		if x == f {
			return true
		}
	}
	return false
}
func (g *run) roll(q int, not int) int {
	for i := 0; i < 200; i++ {
		f := g.r.Intn(NumFortunes)
		if rar(f) == q && !g.has(f) && f != not {
			return f
		}
	}
	return -1
}
func (g *run) with(f int, seed int64) (float64, int) {
	if len(g.f) < 5 {
		g.f = append(g.f, f)
		v := g.est(seed, 24)
		g.f = g.f[:len(g.f)-1]
		return v, -1
	}
	bv, bi := -1.0, 0
	for i := range g.f {
		o := g.f[i]
		g.f[i] = f
		if v := g.est(seed, 24); v > bv {
			bv, bi = v, i
		}
		g.f[i] = o
	}
	return bv, bi
}
func (g *run) install(f, s int) {
	if s < 0 {
		g.f = append(g.f, f)
		return
	}
	g.cash += sell[rar(g.f[s])] // generous: the player always remembers to sell first
	g.f[s] = f
}

func (g *run) shop(day int) {
	odds := [][3]float64{{.8, .2, 0}, {.6, .35, .05}, {.45, .45, .1}}[map[bool]int{true: 0, false: map[bool]int{true: 1, false: 2}[day <= 7]}[day <= 3]]
	q := func() int {
		x := g.r.Float64()
		if x < odds[0] {
			return 0
		}
		if x < odds[0]+odds[1] {
			return 1
		}
		return 2
	}
	ck := [2]int{q(), q()}
	ok := [2]bool{true, true}
	direct := g.roll(q(), -1)
	edited := false
	seed := g.r.Int63()
	const lam = 0.03
	for it := 0; it < 6; it++ {
		base := g.est(seed, 24)
		bn, act, a1, a2 := 0.02, "", 0, 0
		if direct >= 0 && !g.has(direct) && g.cash >= price[rar(direct)]+1 {
			v, s := g.with(direct, seed)
			if n := v - base - lam*float64(price[rar(direct)]+1); n > bn {
				bn, act, a1, a2 = n, "direct", direct, s
			}
		}
		for i := range ck {
			if !ok[i] || g.cash < price[ck[i]] {
				continue
			}
			t := 0.0
			for z := 0; z < 3; z++ {
				x := g.roll(ck[i], -1)
				y := g.roll(ck[i], x)
				b := 0.0
				for _, f := range []int{x, y} {
					if f >= 0 {
						if v, _ := g.with(f, seed); v-base > b {
							b = v - base
						}
					}
				}
				t += b / 3
			}
			if n := t - lam*float64(price[ck[i]]); n > bn {
				bn, act, a1 = n, "cookie", i
			}
		}
		if !edited && g.cash >= 3 {
			for z := 0; z < 3; z++ {
				nn := 1 + g.r.Intn(36)
				dup := false
				for _, t := range g.ticket {
					dup = dup || t == nn
				}
				if dup {
					continue
				}
				for i := range g.ticket {
					o := g.ticket[i]
					g.ticket[i] = nn
					if n := g.est(seed, 24) - base - lam*3; n > bn {
						bn, act, a1, a2 = n, "edit", i, nn
					}
					g.ticket[i] = o
				}
			}
		}
		switch act {
		case "direct":
			g.cash -= price[rar(a1)] + 1
			g.install(a1, a2)
			direct = -1
		case "cookie":
			g.cash -= price[ck[a1]]
			ok[a1] = false
			x := g.roll(ck[a1], -1)
			y := g.roll(ck[a1], x)
			bf, bs, bv := -1, -1, base
			for _, f := range []int{x, y} {
				if f >= 0 {
					if v, s := g.with(f, seed); v > bv {
						bf, bs, bv = f, s, v
					}
				}
			}
			if bf >= 0 {
				g.install(bf, bs)
			}
		case "edit":
			g.cash -= 3
			g.ticket[a1] = a2
			edited = true
		default:
			g.jade, g.penny = 0, 0
			for g.jade+g.penny < 2 && g.cash >= 3 {
				g.cash -= 3
				g.jade++
			}
			return
		}
	}
}

func main() {
	n := flag.Int("n", 60, "paths; the review used 50")
	flag.Parse()
	var surv [13]float64
	var clr [13]float64
	for i := 0; i < *n; i++ {
		g := &run{r: rand.New(rand.NewSource(int64(i)*101 + 3)), cash: 5}
		best := -1.0
		for z := 0; z < 3; z++ {
			var t []int
			for _, x := range g.r.Perm(36)[:6] {
				t = append(t, x+1)
			}
			o := g.ticket
			g.ticket = t
			if v := g.est(77, 40); v > best {
				best = v
			} else {
				g.ticket = o
			}
		}
		bf, bv := -1, -1.0
		for z, not := 0, -1; z < 3; z++ {
			f := g.roll(0, not)
			not = f
			if v, _ := g.with(f, 78); v > bv {
				bf, bv = f, v
			}
		}
		g.install(bf, -1)
		s := 1.0
		for d := 1; d <= 12; d++ {
			c := g.ctx()
			c.XM, c.XB = 2*g.jade, 15*g.penny
			p := Solve(c, []int{Targets[d-1]}).PClear(0)
			s *= p
			surv[d] += s
			clr[d] += p
			// record yesterday's board for R05: assume it hit the first five ticket numbers it could
			g.yday = 0
			for _, x := range g.ticket[:3] {
				g.yday |= 1 << uint(x)
			}
			if g.has(R12) {
				g.r12 += 5
			}
			g.cash += 5
			if g.has(R10) {
				g.cash += int(math.Min(3, float64(g.cash/5)))
			}
			if d < 12 {
				g.shop(d)
			}
		}
		if (i+1)%10 == 0 {
			fmt.Printf("%3d paths: alive after day", i+1)
			for d := 1; d <= 12; d++ {
				fmt.Printf(" %d:%.2f%%", d, 100*surv[d]/float64(i+1))
			}
			fmt.Println()
		}
	}
	fmt.Print("clear chance if you reach the day:")
	for d := 1; d <= 12; d++ {
		fmt.Printf(" %d:%.1f%%", d, 100*clr[d]/float64(*n))
	}
	fmt.Println()
}
