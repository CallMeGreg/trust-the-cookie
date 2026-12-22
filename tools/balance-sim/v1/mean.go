package v1

import "slices"

// SolveMean returns the expected settled Luck under play that maximises expected Luck.
func SolveMean(c *Ctx) float64 {
	s := SolveMeanTable(c)
	return float64(*s.at(0, 0, 0, s.nr-1, 0))
}

// MeanValue is the expected settled Luck after taking tile id with r rerolls left.
func (s *Solver) MeanValue(ids []int, id, r int) float64 {
	if len(ids) == 4 {
		var b Board
		for _, x := range ids {
			b.Add(TileNum(x), TileTag(x))
		}
		b.Add(TileNum(id), TileTag(id))
		l, _ := s.Ctx.Score(&b, r)
		return float64(l)
	}
	return s.StateValue(append(append([]int{}, ids...), id), r, 0)
}

// SolveMeanTable fills the value table for play that maximises expected Luck.
func SolveMeanTable(c *Ctx) *Solver {
	s := &Solver{Ctx: c, nr: c.Allow + 1, nt: 1}
	s.Order = c.has(R07) || c.has(R09)
	depR := c.has(R11) || c.has(C11)
	for k := 0; k <= 4; k++ {
		v := 1
		if s.Order && k > 0 {
			v = k
		}
		s.W[k] = make([]float32, binom[72][k]*v*s.nr)
	}
	emax := func(vals []float32, floor float32) float32 {
		slices.Sort(vals)
		n := len(vals)
		e, den := 0.0, float64(n*(n-1)*(n-2))/6
		for i := 2; i < n; i++ {
			v := vals[i]
			if v < floor {
				v = floor
			}
			e += float64(v) * float64(i*(i-1)/2)
		}
		return float32(e / den)
	}
	parallel(binom[72][4], func(lo, hi int) {
		var ids [4]int
		buf := make([]float32, 0, 72)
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
				floor := float32(-1)
				for r := 0; r < s.nr; r++ {
					if r == 0 || depR {
						buf = buf[:0]
						for a := 0; a < 72; a++ {
							if a == ids[0] || a == ids[1] || a == ids[2] || a == ids[3] {
								continue
							}
							b.N = 4
							b.Add(TileNum(a), TileTag(a))
							l, _ := c.Score(&b, r)
							buf = append(buf, float32(l))
						}
					}
					w := emax(buf, floor)
					*s.at(4, rk, f, r, 0) = w
					floor = w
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
			for rk := lo; rk < hi; rk++ {
				unrank(rk, kk, ids)
				vs := 1
				if s.Order && kk > 0 {
					vs = kk
				}
				for f := 0; f < vs; f++ {
					floor := float32(-1)
					for r := 0; r < s.nr; r++ {
						vals = vals[:0]
						for a := 0; a < 72; a++ {
							j, dup := 0, false
							for _, id := range ids {
								dup = dup || id == a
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
							nf := 0
							if s.Order && kk > 0 {
								nf = f
								if j <= f {
									nf = f + 1
								}
							}
							vals = append(vals, *s.at(kk+1, rank(up), nf, r, 0))
						}
						w := emax(vals, floor)
						*s.at(kk, rk, f, r, 0) = w
						floor = w
					}
				}
			}
		})
	}
	return s
}
