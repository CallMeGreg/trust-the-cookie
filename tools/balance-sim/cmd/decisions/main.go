// Like-for-like decision quality, v0.1 versus v2, on days 3 to 7. The same yardstick for both games:
// a lucky number is "worth passing on" when some other cookie is better by at least two points of the
// player's chance to clear the day, and a pick "barely matters" when every option is within two points.
package main

import (
	"fmt"
	"math/rand"
	"sync/atomic"

	v1 "trustthecookie/v1"
	v2 "trustthecookie/v2"
)

const margin = 0.02

type cnt struct{ offered, pass, picks, flat, last, less, lessClear, box, sb int64 }

func pc(a, b int64) float64 { return 100 * float64(a) / float64(b) }

// audit updates c given option values and which options are lucky.
func (c *cnt) audit(v []float64, lucky []bool) {
	best, worst, bh, h := -1.0, 9.0, -1.0, 0
	for i, x := range v {
		if x > best {
			best = x
		}
		if x < worst {
			worst = x
		}
		if lucky[i] {
			h++
			if x > bh {
				bh = x
			}
		}
	}
	atomic.AddInt64(&c.picks, 1)
	if best-worst < margin {
		atomic.AddInt64(&c.flat, 1)
	}
	if h > 0 && h < len(v) {
		atomic.AddInt64(&c.offered, 1)
		if best-bh >= margin {
			atomic.AddInt64(&c.pass, 1)
		}
	}
}

type probe struct {
	in v2.Policy
	c  *[13]cnt
	d  *int
	r  *rand.Rand
}

func (p probe) Act(s *v2.State, r *rand.Rand) v2.Action {
	a := p.in.Act(s, r)
	c := &p.c[*p.d]
	if a.SendBack {
		atomic.AddInt64(&c.sb, 1)
		return a
	}
	opt := append([]v2.Tile{}, s.Plate...)
	if s.HasBox && !s.NoBox {
		opt = append(opt, s.Box)
	}
	if *p.d >= 3 && *p.d <= 7 {
		if v := v2.Values(s, p.r, 600); v != nil {
			l := make([]bool, len(opt))
			for i, t := range opt {
				l[i] = s.E.B.Heat[t.Num] > 0
			}
			c.audit(v, l)
		}
	}
	atomic.AddInt64(&p.c[0].picks, 1)
	if a.C == len(s.Plate) {
		atomic.AddInt64(&p.c[0].box, 1)
	}
	if s.M.N == 4 {
		best, got := -1, 0
		for i, t := range opt {
			m := s.M
			m.Add(t)
			l := s.E.Score(&m).Luck
			if l > best {
				best = l
			}
			if i == a.C {
				got = l
			}
		}
		atomic.AddInt64(&p.c[0].last, 1)
		if got < best {
			atomic.AddInt64(&p.c[0].less, 1)
			if s.U.Sum+got >= s.U.Target {
				atomic.AddInt64(&p.c[0].lessClear, 1)
			}
		}
	}
	return a
}

func main() {
	r := rand.New(rand.NewSource(12))
	var A cnt
	fmt.Println("v0.1, near-optimal player")
	for _, x := range []struct {
		n string
		f []int
		t int
	}{{"day 3", []int{v1.C07, v1.C08}, 500}, {"day 4", []int{v1.C07, v1.C08, v1.C05}, 750}, {"day 5", []int{v1.C07, v1.C08, v1.C05}, 1100}, {"day 6", []int{v1.C07, v1.C08, v1.C05, v1.C10}, 1700}, {"day 7", []int{v1.C07, v1.C08, v1.R11, v1.C05}, 2600}} {
		var c cnt
		for tk := 0; tk < 6; tk++ {
			var m uint64
			for _, q := range r.Perm(36)[:6] {
				m |= 1 << uint(q+1)
			}
			cx := v1.NewCtx(m, x.f)
			s := v1.Solve(cx, []int{x.t})
			pl := s.Planner(0)
			for n := 0; n < 4000; n++ {
				d := v1.NewDay(cx, r)
				for d.B.N < 5 {
					o := d.Draw3()
					i := pl(d, o, r)
					if i < 0 {
						d.Rerolls--
						continue
					}
					v, l := make([]float64, 3), make([]bool, 3)
					for j, id := range o {
						v[j] = s.Value(d.Ids, id, d.Rerolls, 0)
						l[j] = m>>uint(v1.TileNum(id))&1 == 1
					}
					c.audit(v, l)
					d.Take(o[i])
				}
			}
		}
		fmt.Printf("  %s: lucky number worth passing on %.0f%% of the time; %.0f%% of picks barely matter\n", x.n, pc(c.pass, c.offered), pc(c.flat, c.picks))
		A.pass, A.offered, A.flat, A.picks = A.pass+c.pass, A.offered+c.offered, A.flat+c.flat, A.picks+c.picks
	}
	fmt.Printf("  v1 ALL: pass %.0f%% flat %.0f%%\n", pc(A.pass, A.offered), pc(A.flat, A.picks))

	var c [13]cnt
	n := 120
	ru := v2.Std
	s := v2.Batch(&ru, v2.Expert, n, 555, -1, nil, func(g *v2.Run) {
		g.Pol = probe{g.Pol, &c, &g.Day, rand.New(rand.NewSource(int64(g.B.Heat[7])*17 + int64(g.Curses[3])*101 + int64(g.Curses[9])*7 + 1))}
	})
	fmt.Printf("v2, expert bot, %d runs, win %.0f%%\n", n, 100*s.WinRate())
	var t cnt
	for d := 3; d <= 7; d++ {
		x := c[d]
		fmt.Printf("  day %d: lucky number worth passing on %.0f%% of the time; %.0f%% of picks barely matter\n", d, pc(x.pass, x.offered), pc(x.flat, x.picks))
		t.pass, t.offered, t.flat, t.picks = t.pass+x.pass, t.offered+x.offered, t.flat+x.flat, t.picks+x.picks
	}
	z := c[0]
	fmt.Printf("  v2 ALL: pass %.0f%% flat %.0f%%\n", pc(t.pass, t.offered), pc(t.flat, t.picks))
	fmt.Printf("  v2 whole run: last pick below max Luck %.0f%% (of those, still clears %.0f%%); box cookie cracked %.0f%% of picks\n", pc(z.less, z.last), pc(z.lessClear, z.less), pc(z.box, z.picks))
}
