package v2

import (
	"math"
	"math/rand"
	"sort"
)

// Util converts a meal's Luck into the player's goal: clear today, then grow, then get paid.
type Util struct {
	Sum, Target int
	Left        int // meals left after this one
	Mu, Sig     float64
	WHeat, WLv  float64
	WMeal       float64
	Best        bool // only the best single meal counts (The last word)
	Luck        bool // audit mode: value is plain Luck, ignoring the target
}

func phi(z float64) float64 { return 0.5 * math.Erfc(-z/math.Sqrt2) }

func (u *Util) g(m int, need float64) float64 {
	if need <= 0 {
		return 1
	}
	if m <= 0 {
		return 0
	}
	mu, s := u.Mu, u.Sig
	if u.Best {
		return 1 - math.Pow(1-phi((mu-math.Log(need))/s), float64(m))
	}
	if m > 1 {
		mean := math.Exp(mu + s*s/2)
		v := (math.Exp(s*s) - 1) * mean * mean
		M, V := float64(m)*mean, float64(m)*v
		s2 := math.Log(1 + V/(M*M))
		mu, s = math.Log(M)-s2/2, math.Sqrt(s2)
	}
	return phi((mu - math.Log(need)) / s)
}

func (u *Util) Val(r *Result) float64 {
	if u.Luck {
		return float64(r.Luck)
	}
	need := u.Target - u.Sum - r.Luck
	if u.Best {
		need = u.Target - r.Luck
	}
	if need <= 0 {
		v := 1 + u.WMeal*float64(u.Left) + u.WHeat*float64(r.Distinct)
		if r.Pat != Loose {
			v += u.WLv * float64(PatInc[r.Pat]) / float64(PatVal[r.Pat]) * 2
		}
		return v
	}
	if u.Best {
		need = u.Target
	}
	return u.g(u.Left, float64(need))*(1+2.5*u.WHeat) + 1e-5*float64(r.Luck)/float64(u.Target)
}

type State struct {
	E      *Env
	M      Meal
	Plate  []Tile
	Box    Tile
	HasBox bool
	NoBox  bool // curse: box unavailable
	Bag    []Tile
	U      Util
	PlateN int
}

func (s *State) draw(r *rand.Rand) {
	n := s.PlateN
	s.Plate = s.Plate[:0]
	for i := 0; i < n && len(s.Bag) > 0; i++ {
		s.Plate = append(s.Plate, s.Bag[len(s.Bag)-1])
		s.Bag = s.Bag[:len(s.Bag)-1]
	}
}

// Action: crack option c (index into plate, or len(plate) for the box); keep option k in the box
// (-1 keeps nothing); or send the plate back.
type Action struct {
	C, K     int
	SendBack bool
}

type Policy interface {
	Act(s *State, r *rand.Rand) Action
}

func (s *State) options(buf []Tile) []Tile {
	buf = append(buf[:0], s.Plate...)
	if s.HasBox && !s.NoBox {
		buf = append(buf, s.Box)
	}
	return buf
}

func best(e *Env, m *Meal, plates [][3]Tile, np int, box Tile, has bool, i int) Result {
	if i == len(plates) {
		return e.Score(m)
	}
	r := Result{Luck: -1}
	n := m.N
	for j := 0; j < np; j++ {
		m.N = n
		m.Add(plates[i][j])
		if x := best(e, m, plates, np, box, has, i+1); x.Luck > r.Luck {
			r = x
		}
	}
	if has {
		m.N = n
		m.Add(box)
		if x := best(e, m, plates, np, box, false, i+1); x.Luck > r.Luck {
			r = x
		}
	}
	m.N = n
	return r
}

// Planner is a strong heuristic player: hindsight sampling on picks 1-3, exact outs on picks 4-5.
type Planner struct {
	R1, R2, R3 int
}

func (p Planner) Act(s *State, r *rand.Rand) Action {
	var ob [4]Tile
	opt := s.options(ob[:0])
	k := s.M.N
	np := s.PlateN
	depSB := s.E.has(C11) || s.E.has(R11)
	switch {
	case k == 4:
		bi, bv := 0, -1.0
		for i, t := range opt {
			m := s.M
			m.Add(t)
			x := s.E.Score(&m)
			if v := s.U.Val(&x); v > bv {
				bi, bv = i, v
			}
		}
		if s.E.SB > 0 && len(s.Bag) >= np {
			if v := s.lastPlate(&s.M, s.Box, s.HasBox && !s.NoBox, s.E.SB-1, depSB); v-s.sbCost() > bv {
				return Action{SendBack: true}
			}
		}
		// carry the best remaining cookie: prefer hot lucky numbers
		return Action{C: bi, K: s.bestKeep(opt, bi)}
	case k == 3:
		ba, bv := Action{}, -1.0
		for i := range opt {
			m := s.M
			m.Add(opt[i])
			vals := s.lastVals(&m)
			for j := range opt {
				if j == i {
					continue
				}
				if s.NoBox && j != i && j > 0 {
					break
				}
				v := s.lastFrom(&m, vals, opt[j], !s.NoBox, s.E.SB)
				if v > bv {
					ba, bv = Action{C: i, K: j}, v
				}
			}
			if len(opt) == 1 {
				ba = Action{C: 0, K: -1}
			}
		}
		if s.NoBox {
			ba.K = -1
		}
		if s.E.SB > 0 && len(s.Bag) >= 2*np {
			sv := 0.0
			const R = 5
			for q := 0; q < R; q++ {
				var pl [4]Tile
				o2 := pl[:0]
				for j := 0; j < np; j++ {
					o2 = append(o2, s.Bag[r.Intn(len(s.Bag))])
				}
				if s.HasBox && !s.NoBox {
					o2 = append(o2, s.Box)
				}
				b2 := -1.0
				for i := range o2 {
					m := s.M
					m.Add(o2[i])
					vals := s.lastVals(&m)
					for j := range o2 {
						if j == i {
							continue
						}
						if v := s.lastFrom(&m, vals, o2[j], !s.NoBox, s.E.SB-1); v > b2 {
							b2 = v
						}
						if s.NoBox {
							break
						}
					}
				}
				sv += b2
			}
			if sv/R-s.sbCost()-0.01 > bv {
				return Action{SendBack: true}
			}
		}
		return ba
	default:
		R := p.R1
		if k == 1 {
			R = p.R2
		} else if k == 2 {
			R = p.R3
		}
		m := 4 - k
		need := m * np
		type pair struct{ c, k int }
		var pairs []pair
		for i := range opt {
			if s.NoBox || len(opt) == 1 {
				pairs = append(pairs, pair{i, -1})
				continue
			}
			for j := range opt {
				if j != i {
					pairs = append(pairs, pair{i, j})
				}
			}
		}
		sum := make([]float64, len(pairs))
		plates := make([][3]Tile, m)
		n := len(s.Bag)
		if n < need {
			return Action{C: 0, K: -1}
		}
		var saveSB = s.E.SB
		for q := 0; q < R; q++ {
			for i := 0; i < need; i++ { // partial shuffle: a random future consistent with the known bag
				j := i + r.Intn(n-i)
				s.Bag[i], s.Bag[j] = s.Bag[j], s.Bag[i]
				plates[i/np][i%np] = s.Bag[i]
			}
			for i, pr := range pairs {
				ml := s.M
				ml.Add(opt[pr.c])
				var bx Tile
				if pr.k >= 0 {
					bx = opt[pr.k]
				}
				x := best(s.E, &ml, plates, np, bx, pr.k >= 0, 0)
				sum[i] += s.U.Val(&x)
			}
		}
		s.E.SB = saveSB
		bi := 0
		for i := range sum {
			if sum[i] > sum[bi] {
				bi = i
			}
		}
		// Would a fresh plate be better on average? (picks 2 and 3 only)
		if k >= 1 && s.E.SB > 0 && n >= need+np {
			alt, reps, RR := 0.0, 5, R/3+1
			for q := 0; q < reps; q++ {
				for i := 0; i < np; i++ {
					j := i + r.Intn(n-i)
					s.Bag[i], s.Bag[j] = s.Bag[j], s.Bag[i]
				}
				var pl [4]Tile
				o2 := pl[:0]
				o2 = append(o2, s.Bag[:np]...)
				if s.HasBox && !s.NoBox {
					o2 = append(o2, s.Box)
				}
				b2 := 0.0
				var acc [16]float64
				for z := 0; z < RR; z++ {
					for i := 0; i < need; i++ {
						j := np + i + r.Intn(n-np-i)
						s.Bag[np+i], s.Bag[j] = s.Bag[j], s.Bag[np+i]
						plates[i/np][i%np] = s.Bag[np+i]
					}
					x := 0
					for a := range o2 {
						for b := range o2 {
							if a == b {
								continue
							}
							ml := s.M
							ml.Add(o2[a])
							y := best(s.E, &ml, plates, np, o2[b], !s.NoBox, 0)
							acc[x] += s.U.Val(&y)
							x++
							if s.NoBox {
								break
							}
						}
					}
				}
				for _, v := range acc {
					if v > b2 {
						b2 = v
					}
				}
				alt += b2 / float64(RR)
			}
			// maxima over noisy estimates are optimistic; demand a clear margin
			if alt/float64(reps)-s.sbCost()-0.03 > sum[bi]/float64(R) {
				return Action{SendBack: true}
			}
		}
		return Action{C: pairs[bi].c, K: pairs[bi].k}
	}
}

func (s *State) sbCost() float64 {
	if s.U.Left == 0 {
		return 0
	}
	return 0.012
}

func (s *State) bestKeep(opt []Tile, used int) int {
	if s.NoBox {
		return -1
	}
	bi, bh := -1, -1
	for i, t := range opt {
		if i == used {
			continue
		}
		if h := int(s.E.B.Heat[t.Num]); h > bh {
			bi, bh = i, h
		}
	}
	return bi
}

// lastVals returns sorted utilities over every tile still in the bag as the fifth cookie.
func (s *State) lastVals(m *Meal) []float64 {
	v := make([]float64, len(s.Bag))
	for i, t := range s.Bag {
		x := *m
		x.Add(t)
		r := s.E.Score(&x)
		v[i] = s.U.Val(&r)
	}
	sort.Float64s(v)
	return v
}

func (s *State) lastFrom(m *Meal, vals []float64, box Tile, has bool, sb int) float64 {
	bv := -1.0
	if has {
		x := *m
		x.Add(box)
		r := s.E.Score(&x)
		bv = s.U.Val(&r)
	}
	v := emax(vals, s.PlateN, bv)
	c := s.sbCost()
	for i := 0; i < sb; i++ {
		v = emax(vals, s.PlateN, math.Max(bv, v-c))
	}
	return v
}

func (s *State) lastPlate(m *Meal, box Tile, has bool, sb int, dep bool) float64 {
	save := s.E.SB
	if dep {
		s.E.SB = sb
	}
	v := s.lastFrom(m, s.lastVals(m), box, has, sb)
	s.E.SB = save
	return v
}

// emax is E[max(floor, max of k draws without replacement)] over sorted values.
func emax(v []float64, k int, floor float64) float64 {
	n := len(v)
	e := 0.0
	if k == 2 {
		den := float64(n*(n-1)) / 2
		for i := 1; i < n; i++ {
			e += math.Max(v[i], floor) * float64(i)
		}
		return e / den
	}
	if n < 3 {
		return floor
	}
	den := float64(n*(n-1)*(n-2)) / 6
	for i := 2; i < n; i++ {
		e += math.Max(v[i], floor) * float64(i*(i-1)/2)
	}
	return e / den
}

// Casual plays like a new player: take a lucky number when you see one, otherwise follow the
// on-screen provisional Luck; box a spare hit; send back only when a plate offers nothing.
type Casual struct{}

func (Casual) Act(s *State, r *rand.Rand) Action {
	var ob [4]Tile
	opt := s.options(ob[:0])
	cur := s.E.Score(&s.M)
	bi, bs, bh := 0, -1.0, false
	for i, t := range opt {
		m := s.M
		m.Add(t)
		x := s.E.Score(&m)
		h := s.E.heat[t.Num] > 0
		v := float64(x.Luck)
		if (h && !bh) || (h == bh && v > bs) {
			bi, bs, bh = i, v, h
		}
	}
	if !bh && s.E.SB > 0 && s.M.N >= 2 && len(s.Bag) >= 3*(6-s.M.N) {
		m := s.M
		m.Add(opt[bi])
		if x := s.E.Score(&m); x.Pattern <= cur.Pattern {
			return Action{SendBack: true}
		}
	}
	k := -1
	if !s.NoBox {
		for i, t := range opt {
			if i != bi && s.E.heat[t.Num] > 0 {
				k = i
			}
		}
		if k < 0 && s.HasBox && bi != len(opt)-1 {
			k = len(opt) - 1
		}
	}
	return Action{C: bi, K: k}
}

type RandomPlay struct{}

func (RandomPlay) Act(s *State, r *rand.Rand) Action {
	n := len(s.Plate)
	return Action{C: r.Intn(n), K: -1}
}

// PlayMeal runs one meal to settlement.
func PlayMeal(s *State, p Policy, r *rand.Rand) Result {
	s.M = Meal{}
	for s.M.N < 5 {
		s.draw(r)
		for {
			a := p.Act(s, r)
			if a.SendBack && s.E.SB > 0 && len(s.Bag) >= s.PlateN {
				s.E.SB--
				s.draw(r)
				continue
			}
			var ob [4]Tile
			opt := s.options(ob[:0])
			if a.C >= len(opt) {
				a.C = 0
			}
			s.M.Add(opt[a.C])
			if !s.NoBox {
				if a.K >= 0 && a.K != a.C && a.K < len(opt) {
					s.Box, s.HasBox = opt[a.K], true
				} else {
					s.HasBox = false
				}
			}
			break
		}
	}
	return s.E.Score(&s.M)
}

// Values rates every crack option (plate cookies, then the box) by its best follow-up, with R sampled
// futures on picks 1-3 and exact arithmetic on picks 4-5. Used to audit decisions, not to play.
func Values(s *State, r *rand.Rand, R int) []float64 {
	v, _ := PairValues(s, r, R)
	return v
}

// PairValues also rates every (crack, keep) pair; pairs[c][k] is meaningful for k != c.
func PairValues(s *State, r *rand.Rand, R int) ([]float64, [4][4]float64) {
	var pv [4][4]float64
	var ob [4]Tile
	opt := s.options(ob[:0])
	out := make([]float64, len(opt))
	k, np := s.M.N, s.PlateN
	switch k {
	case 4:
		for i, t := range opt {
			m := s.M
			m.Add(t)
			x := s.E.Score(&m)
			out[i] = s.U.Val(&x)
			for j := range pv[i] {
				pv[i][j] = out[i]
			}
		}
	case 3:
		for i := range opt {
			m := s.M
			m.Add(opt[i])
			vals := s.lastVals(&m)
			out[i] = s.lastFrom(&m, vals, Tile{}, false, s.E.SB)
			for j := range opt {
				if j != i && !s.NoBox {
					pv[i][j] = s.lastFrom(&m, vals, opt[j], true, s.E.SB)
					out[i] = math.Max(out[i], pv[i][j])
				}
			}
		}
	default:
		m := 4 - k
		need, n := m*np, len(s.Bag)
		if n < need {
			return nil, pv
		}
		sum := make([][4]float64, len(opt))
		plates := make([][3]Tile, m)
		bag := append([]Tile{}, s.Bag...)
		for q := 0; q < R; q++ {
			for i := 0; i < need; i++ {
				j := i + r.Intn(n-i)
				bag[i], bag[j] = bag[j], bag[i]
				plates[i/np][i%np] = bag[i]
			}
			for i := range opt {
				for j := range opt {
					if j == i {
						continue
					}
					ml := s.M
					ml.Add(opt[i])
					x := best(s.E, &ml, plates, np, opt[j], !s.NoBox, 0)
					sum[i][j] += s.U.Val(&x)
				}
			}
		}
		for i := range opt {
			for j := range opt {
				pv[i][j] = sum[i][j] / float64(R)
				out[i] = math.Max(out[i], pv[i][j])
			}
		}
	}
	return out, pv
}
