package v1

import (
	"math"
	"runtime"
	"slices"
	"sync"
)

// Solver computes the near-optimal probability of clearing a target in one v0.1 day by exact
// backward induction over every set of locked tiles. The only approximation is that declined
// tiles are treated as unseen, so the bag is "72 minus the board" at every pick.
type Solver struct {
	Ctx     *Ctx
	Targets []int
	Order   bool // state must remember which tile was first (R07, R09)
	W       [5][]float32
	nr, nt  int
}

var binom [73][6]int

func init() {
	for n := 0; n <= 72; n++ {
		binom[n][0] = 1
		for k := 1; k <= 5; k++ {
			if n > 0 {
				binom[n][k] = binom[n-1][k-1] + binom[n-1][k]
			}
		}
	}
}

func rank(s []int) int {
	r := 0
	for i, v := range s {
		r += binom[v][i+1]
	}
	return r
}

func parallel(n int, f func(lo, hi int)) {
	nw := runtime.NumCPU() * 8
	if n < nw {
		f(0, n)
		return
	}
	var wg sync.WaitGroup
	sem := make(chan struct{}, runtime.NumCPU())
	for w := 0; w < nw; w++ {
		lo, hi := n*w/nw, n*(w+1)/nw
		wg.Add(1)
		sem <- struct{}{}
		go func() {
			defer func() { <-sem; wg.Done() }()
			f(lo, hi)
		}()
	}
	wg.Wait()
}

func unrank(r, k int, s []int) {
	for i := k; i >= 1; i-- {
		v := i - 1
		for v < 71 && binom[v+1][i] <= r {
			v++
		}
		s[i-1] = v
		r -= binom[v][i]
	}
}

func hitAny(n, k int) float64 { // P(at least one of k good tiles in 3 of n)
	if n-k < 3 {
		return 1
	}
	a, b, c := float64(n-k), float64(n), 0.0
	c = a * (a - 1) * (a - 2) / (b * (b - 1) * (b - 2))
	return 1 - c
}

// idx: state layout [rank*variants+first][r][t]
func (s *Solver) at(k int, rk, first, r, t int) *float32 {
	v := 1
	if s.Order {
		v = k
		if v == 0 {
			v = 1
		}
	}
	return &s.W[k][((rk*v+first)*s.nr+r)*s.nt+t]
}

func Solve(c *Ctx, targets []int) *Solver {
	s := &Solver{Ctx: c, Targets: targets, nr: c.Allow + 1, nt: len(targets)}
	s.Order = c.has(R07) || c.has(R09)
	depR := c.has(R11) || c.has(C11)
	for k := 0; k <= 4; k++ {
		v := 1
		if s.Order && k > 0 {
			v = k
		}
		s.W[k] = make([]float32, binom[72][k]*v*s.nr*s.nt)
	}
	// layer 4: exact outs
	parallel(binom[72][4], func(lo, hi int) {
		var ids [4]int
		outs := make([]int, s.nr*s.nt)
		for rk := lo; rk < hi; rk++ {
			unrank(rk, 4, ids[:])
			vs := 1
			if s.Order {
				vs = 4
			}
			for f := 0; f < vs; f++ {
				var b Board
				b.Add(TileNum(ids[f]), TileTag(ids[f]))
				for i, id := range ids {
					if i != f {
						b.Add(TileNum(id), TileTag(id))
					}
				}
				for i := range outs {
					outs[i] = 0
				}
				for a := 0; a < 72; a++ {
					if a == ids[0] || a == ids[1] || a == ids[2] || a == ids[3] {
						continue
					}
					b.N = 4
					b.Add(TileNum(a), TileTag(a))
					if depR {
						for r := 0; r < s.nr; r++ {
							l, _ := c.Score(&b, r)
							for t, tg := range targets {
								if l >= tg {
									outs[r*s.nt+t]++
								}
							}
						}
					} else {
						l, _ := c.Score(&b, 0)
						for t, tg := range targets {
							if l >= tg {
								outs[t]++
							}
						}
					}
				}
				for t := range targets {
					miss := 1.0
					for r := 0; r < s.nr; r++ {
						o := outs[t]
						if depR {
							o = outs[r*s.nt+t]
						}
						miss *= 1 - hitAny(68, o)
						*s.at(4, rk, f, r, t) = float32(1 - miss)
					}
				}
			}
		}
	})
	for k := 3; k >= 0; k-- {
		kk := k
		parallel(binom[72][kk], func(lo, hi int) {
			ids := make([]int, kk)
			up := make([]int, kk+1)
			vals := make([]float32, 0, 72)
			ranks := make([]int, 0, 72)
			pos := make([]int, 0, 72)
			for rk := lo; rk < hi; rk++ {
				unrank(rk, kk, ids)
				ranks, pos = ranks[:0], pos[:0]
				for a := 0; a < 72; a++ {
					j, dup := 0, false
					for _, id := range ids {
						if id == a {
							dup = true
						}
						if id < a {
							j++
						}
					}
					if dup {
						continue
					}
					copy(up, ids[:j])
					up[j] = a
					copy(up[j+1:], ids[j:])
					ranks = append(ranks, rank(up))
					pos = append(pos, j)
				}
				vs := 1
				if s.Order && kk > 0 {
					vs = kk
				}
				for f := 0; f < vs; f++ {
					for t := 0; t < s.nt; t++ {
						floor := float32(-1)
						for r := 0; r < s.nr; r++ {
							vals = vals[:0]
							for i, u := range ranks {
								nf := 0
								if s.Order {
									nf = f
									if kk == 0 {
										nf = 0
									} else if pos[i] <= f {
										nf = f + 1
									}
								}
								vals = append(vals, *s.at(kk+1, u, nf, r, t))
							}
							slices.Sort(vals)
							n := len(vals)
							den := float64(n*(n-1)*(n-2)) / 6
							e := 0.0
							for i := 2; i < n; i++ {
								v := vals[i]
								if v < floor {
									v = floor
								}
								e += float64(v) * float64(i*(i-1)/2)
							}
							e /= den
							w := float32(e)
							*s.at(kk, rk, f, r, t) = w
							floor = w
						}
					}
				}
			}
		})
	}
	return s
}

// PClear is the start-of-day clear probability for target t with the full reroll allowance.
func (s *Solver) PClear(t int) float64 {
	return float64(*s.at(0, 0, 0, s.nr-1, t))
}

func Round(x float64, d int) float64 { p := math.Pow(10, float64(d)); return math.Round(x*p) / p }
