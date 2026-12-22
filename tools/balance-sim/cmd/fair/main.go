// Fair decision audit. Two yardsticks that do not depend on how hard each version happens to be:
//
//	A. expected Luck of the hand: is some non-hit at least 5% better than the best lucky number?
//	B. chance to clear, with both games' targets set so a strong player clears about 70% of days.
package main

import (
	"flag"
	"fmt"
	"math"
	"math/rand"
	"strings"
	"sync/atomic"

	v1 "trustthecookie/v1"
	v2 "trustthecookie/v2"
)

type cnt struct{ offered, pass, picks, flat, rule, ruled [5]int64 }

// simple records whether the one-line rule landed within the margin of the best action.
func (c *cnt) simple(k int, got, best float64) {
	atomic.AddInt64(&c.ruled[k], 1)
	if got >= best*0.95 {
		atomic.AddInt64(&c.rule[k], 1)
	}
}

func (c *cnt) add(k int, v []float64, lucky []bool, rel bool, margin float64) {
	best, worst, bh, h := -1.0, math.Inf(1), -1.0, 0
	for i, x := range v {
		best, worst = math.Max(best, x), math.Min(worst, x)
		if lucky[i] {
			h++
			bh = math.Max(bh, x)
		}
	}
	m := margin
	if rel {
		m = margin * best
	}
	atomic.AddInt64(&c.picks[k], 1)
	if best-worst < m {
		atomic.AddInt64(&c.flat[k], 1)
	}
	if h > 0 && h < len(v) {
		atomic.AddInt64(&c.offered[k], 1)
		if best-bh >= m {
			atomic.AddInt64(&c.pass[k], 1)
		}
	}
}

func (c *cnt) show(name string) {
	fmt.Printf("%-34s", name)
	var a, b, d, e int64
	for k := 0; k < 5; k++ {
		fmt.Printf("  %2.0f/%2.0f", 100*float64(c.pass[k])/float64(c.offered[k]+1), 100*float64(c.flat[k])/float64(c.picks[k]+1))
		a, b, d, e = a+c.pass[k], b+c.offered[k], d+c.flat[k], e+c.picks[k]
	}
	fmt.Printf("   ALL pass %.0f%% flat %.0f%%\n", 100*float64(a)/float64(b), 100*float64(d)/float64(e))
	if c.ruled[0] > 0 {
		var x, y int64
		fmt.Printf("%-34s", "      simple rule is a top choice")
		for k := 0; k < 5; k++ {
			fmt.Printf("  %5.0f", 100*float64(c.rule[k])/float64(c.ruled[k]))
			x, y = x+c.rule[k], y+c.ruled[k]
		}
		fmt.Printf("   ALL %.0f%%\n", 100*float64(x)/float64(y))
	}
}

type probe struct {
	in   v2.Policy
	a, b *cnt
	r    *rand.Rand
	d    *int
	R    int
}

func (p probe) Act(s *v2.State, r *rand.Rand) v2.Action {
	a := p.in.Act(s, r)
	if a.SendBack || *p.d < 3 || *p.d > 9 {
		return a
	}
	opt := append([]v2.Tile{}, s.Plate...)
	if s.HasBox && !s.NoBox {
		opt = append(opt, s.Box)
	}
	l := make([]bool, len(opt))
	for i, t := range opt {
		l[i] = s.E.B.Heat[t.Num] > 0
	}
	k := s.M.N
	if v := v2.Values(s, p.r, p.R); v != nil {
		p.b.add(k, v, l, false, 0.02)
	}
	u := s.U
	s.U.Luck = true
	if v, pv := v2.PairValues(s, p.r, p.R); v != nil {
		p.a.add(k, v, l, true, 0.05)
		sb := s.E.SB
		s.E.SB = 0 // the rule never gets to send back here; we are rating picks
		c := v2.Casual{}.Act(s, p.r)
		s.E.SB = sb
		got, best := 0.0, 0.0
		for i := range v {
			best = math.Max(best, v[i])
		}
		switch {
		case k == 4:
			got = v[c.C]
		case c.K >= 0:
			got = pv[c.C][c.K]
		default: // the rule left the box empty: rate it with the worst cookie kept
			got = math.Inf(1)
			for j := range v {
				if j != c.C {
					got = math.Min(got, pv[c.C][j])
				}
			}
		}
		p.a.simple(k, got, best)
	}
	s.U = u
	return a
}

func main() {
	n := flag.Int("n", 40, "v2 runs")
	tp := flag.Float64("tp", 0.7, "v2 estimated clear chance")
	R := flag.Int("R", 1000, "samples per audited v2 pick")
	skip := flag.Bool("skip1", false, "skip v0.1")
	t0 := flag.Int("t0", 2, "Ticket factor with no hits")
	pats := flag.String("pats", "", "comma-separated pattern values (even)")
	flag.Parse()
	v2.Ticket0 = *t0
	if *pats != "" {
		for i, x := range strings.Split(*pats, ",") {
			fmt.Sscan(x, &v2.PatVal[i])
			v2.PatInc[i] = v2.PatVal[i] / 2
		}
		v2.PatInc[0] = 0
	}
	fmt.Println("each cell: % of offered lucky numbers worth passing on / % of picks that barely matter, by pick 1..5")
	if !*skip {
		r := rand.New(rand.NewSource(5))
		var a, b cnt
		clr, tot := 0, 0
		for _, f := range [][]int{{v1.C07, v1.C08}, {v1.C07, v1.C08, v1.C05}, {v1.C07, v1.C08, v1.C05, v1.C10}, {v1.C07, v1.C08, v1.R11, v1.C05}, {v1.C07, v1.C08, v1.R11, v1.R03}} {
			for tk := 0; tk < 5; tk++ {
				var m uint64
				for _, q := range r.Perm(36)[:6] {
					m |= 1 << uint(q+1)
				}
				cx := v1.NewCtx(m, f)
				var ts []int
				for i := 0; i < 16; i++ {
					ts = append(ts, int(200*math.Pow(1.22, float64(i))))
				}
				g := v1.Solve(cx, ts)
				bt, bd := 0, 9.0
				for i := range ts {
					if d := math.Abs(g.PClear(i) - 0.7); d < bd {
						bt, bd = i, d
					}
				}
				s := v1.Solve(cx, []int{ts[bt]})
				mt := v1.SolveMeanTable(cx)
				pl := s.Planner(0)
				for q := 0; q < 1500; q++ {
					d := v1.NewDay(cx, r)
					for d.B.N < 5 {
						o := d.Draw3()
						i := pl(d, o, r)
						if i < 0 {
							d.Rerolls--
							continue
						}
						v, w, l := make([]float64, 3), make([]float64, 3), make([]bool, 3)
						for j, id := range o {
							v[j] = s.Value(d.Ids, id, d.Rerolls, 0)
							w[j] = mt.MeanValue(d.Ids, id, d.Rerolls)
							l[j] = m>>uint(v1.TileNum(id))&1 == 1
						}
						b.add(d.B.N, v, l, false, 0.02)
						a.add(d.B.N, w, l, true, 0.05)
						ru := v1.MatchFirst(&v1.Day{C: cx, B: d.B, Ids: d.Ids}, o, r)
						a.simple(d.B.N, w[ru], math.Max(w[0], math.Max(w[1], w[2])))
						d.Take(o[i])
					}
					tot++
					if x, _ := cx.Score(&d.B, d.Rerolls); x >= ts[bt] {
						clr++
					}
				}
			}
		}
		fmt.Printf("v0.1 clears %.0f%% of these days\n", 100*float64(clr)/float64(tot))
		a.show("v0.1  A expected Luck, 5%")
		b.show("v0.1  B clear chance, 2 pts")
	}
	var a, b cnt
	s := v2.Batch(&v2.Std, v2.Expert, *n, 555, -1, nil, func(g *v2.Run) {
		g.Immortal, g.TargetP = true, *tp
		g.Pol = probe{g.Pol, &a, &b, rand.New(rand.NewSource(int64(g.Curses[3])*101 + int64(g.Curses[9])*7 + int64(g.B.Heat[9]) + 1)), &g.Day, *R}
	})
	c, t := 0.0, 0.0
	for _, g := range s.Runs {
		for i, d := range g.Stat.Days {
			if i >= 2 && i <= 8 {
				t++
				if d.Cleared {
					c++
				}
			}
		}
	}
	fmt.Printf("v2 clears %.0f%% of these days\n", 100*c/t)
	a.show("v2    A expected Luck, 5%")
	b.show("v2    B clear chance, 2 pts")
}
