// Decision quality in v0.1: how often is the pick automatic, how often is it dead, does the bag matter?
package main

import (
	"fmt"
	"math"
	"math/rand"

	. "trustthecookie/v1"
)

func randTicket(r *rand.Rand) uint64 {
	var m uint64
	for _, x := range r.Perm(36)[:6] {
		m |= 1 << uint(x+1)
	}
	return m
}

func main() {
	type sc struct {
		name string
		f    []int
		t    int
	}
	scs := []sc{
		{"D1, one common (C07)", []int{C07}, 150},
		{"D3, two commons (C07,C08)", []int{C07, C08}, 500},
		{"D5, C07,C08,C05", []int{C07, C08, C05}, 1100},
		{"D6, C07,C08,C05,C10", []int{C07, C08, C05, C10}, 1700},
		{"D7, C07,C08,R11,C05", []int{C07, C08, R11, C05}, 2600},
		{"D8, C07,C08,R11,R03", []int{C07, C08, R11, R03}, 4000},
		{"D9, C07,C08,R11,R03,R05", []int{C07, C08, R11, R03, R05}, 6500},
	}
	for _, x := range scs {
		var picks, agreeHit, trivial, dead, won, tot, forced5 [6]int
		var lossDead, lossTot, winEarly, winTot int
		r := rand.New(rand.NewSource(11))
		matchWin, greedyWin, planWin, randWin := 0, 0, 0, 0
		reps := 0
		var pred float64
		for tk := 0; tk < 6; tk++ {
			ticket := randTicket(r)
			c := NewCtx(ticket, x.f)
			c.Yday = MaskOf(3, 9, 15, 21, 27)
			s := Solve(c, []int{x.t})
			pred += s.PClear(0) / 6
			pl := s.Planner(0)
			for n := 0; n < 3000; n++ {
				reps++
				d := NewDay(c, r)
				decidedDead, decidedWon := -1, -1
				for d.B.N < 5 {
					o := d.Draw3()
					k := d.B.N
					i := pl(d, o, r)
					if i < 0 {
						d.Rerolls--
						continue
					}
					var v [3]float64
					bestv, worst, second := -1.0, 9.0, -1.0
					for j := range o {
						v[j] = s.Value(d.Ids, o[j], d.Rerolls, 0)
						if v[j] > bestv {
							second = bestv
							bestv = v[j]
						} else if v[j] > second {
							second = v[j]
						}
						worst = math.Min(worst, v[j])
					}
					picks[k]++
					// "match-first" agreement: does taking a hit (highest provisional among hits) land within 0.5pt of best?
					h := MatchFirst(&Day{C: c, B: d.B, Ids: d.Ids, Rerolls: 0}, o, r)
					if bestv-v[h] <= 0.005 {
						agreeHit[k]++
					}
					if bestv-worst < 0.005 {
						trivial[k]++ // all three choices equally good
						if bestv > 0.995 {
							won[k]++
						}
						if bestv < 0.005 {
							dead[k]++
						}
					}
					_ = forced5
					tot[k]++
					d.Take(o[i])
					if d.B.N < 5 {
						sv := s.StateValue(d.Ids, d.Rerolls, 0)
						if sv < 0.005 && decidedDead < 0 {
							decidedDead = d.B.N
						}
						if sv > 0.995 && decidedWon < 0 {
							decidedWon = d.B.N
						}
					}
				}
				l, _ := c.Score(&d.B, d.Rerolls)
				if l >= x.t {
					planWin++
					winTot++
					if decidedWon >= 0 {
						winEarly++
					}
				} else {
					lossTot++
					if decidedDead >= 0 {
						lossDead++
					}
				}
				if l, _ := Play(c, MatchFirst, r); l >= x.t {
					matchWin++
				}
				if l, _ := Play(c, Greedy(x.t), r); l >= x.t {
					greedyWin++
				}
				if l, _ := Play(c, Random, r); l >= x.t {
					randWin++
				}
			}
		}
		p := func(a, b int) float64 { return 100 * float64(a) / math.Max(1, float64(b)) }
		fmt.Printf("\n%s target %d\n  clear%%: planner %.1f (table %.1f)  greedy-preview %.1f  match-first %.1f  random %.1f\n", x.name, x.t,
			p(planWin, reps), 100*pred, p(greedyWin, reps), p(matchWin, reps), p(randWin, reps))
		sa, st, sp := 0, 0, 0
		for k := 0; k < 5; k++ {
			fmt.Printf("  pick %d: 'take the hit' is best or tied %.0f%%   all 3 options equal %.0f%% (already won %.0f%%, already lost %.0f%%)\n", k+1,
				p(agreeHit[k], picks[k]), p(trivial[k], picks[k]), p(won[k], picks[k]), p(dead[k], picks[k]))
			sa += agreeHit[k]
			st += trivial[k]
			sp += picks[k]
		}
		fmt.Printf("  overall: take-the-hit best/tied %.0f%%, all-equal %.0f%%; wins decided before last pick %.0f%%; losses decided before last pick %.0f%%\n",
			p(sa, sp), p(st, sp), p(winEarly, winTot), p(lossDead, lossTot))
	}
	// Does the finite bag matter? spread of live hit odds at the fifth offer.
	r := rand.New(rand.NewSource(3))
	var xs []float64
	for n := 0; n < 200000; n++ {
		tk := randTicket(r)
		d := NewDay(NewCtx(tk, nil), r)
		for d.B.N < 4 {
			o := d.Draw3()
			i := MatchFirst(d, o, r)
			if i < 0 {
				d.Rerolls--
				continue
			}
			d.Take(o[i])
		}
		k := 0
		for _, id := range d.Bag {
			if tk>>uint(TileNum(id))&1 == 1 {
				k++
			}
		}
		n := float64(len(d.Bag))
		a := n - float64(k)
		xs = append(xs, 1-a*(a-1)*(a-2)/(n*(n-1)*(n-2)))
	}
	m, sd := 0.0, 0.0
	for _, x := range xs {
		m += x
	}
	m /= float64(len(xs))
	for _, x := range xs {
		sd += (x - m) * (x - m)
	}
	sd = math.Sqrt(sd / float64(len(xs)))
	fmt.Printf("\nHit odds of the 5th offer after perfect card counting: mean %.1f%% sd %.1f pts (fresh bag 42.6%%)\n", 100*m, 100*sd)
}
