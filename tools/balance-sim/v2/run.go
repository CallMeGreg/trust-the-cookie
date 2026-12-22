package v2

import (
	"math"
	"math/rand"
	"sort"
)

// Rules holds every run-level number so the tuner can sweep them.
type Rules struct {
	Targets    [12]int
	StartCash  int
	Pay        int
	PayCurse   int // extra on cursed days
	PayMeal    int // per unserved meal
	Price      [3]int
	SlipMarkup int
	OrderCost  int
	OrderStep  int
	Restock    int
	SendBacks  int
	Rare       [3][3]float64 // by act group: C/R/A odds
	House      bool          // On the house: one save per run
	HouseFrac  float64
	StartHeat  int
	SpicyHeat  int
	Dup        int
	CurseOK    []int // minor pool: days 3 and 6
	Major      []int // day 9
	FinaleOK   []int
	Slips      int
	NoBox      bool
	CursedDays [4]int
	LastWordT  float64
	Perk       [3]string // starting perk per ticket shape: "", "$n", "heat n"
	AllMajor   bool      // hardest seat: days 3, 6 and 9 use all three major curses
}

var Std = Rules{
	Targets:   [12]int{800, 2000, 3500, 6500, 10000, 13000, 21000, 30000, 35000, 65000, 100000, 150000},
	StartCash: 5, Pay: 4, PayCurse: 2, PayMeal: 1,
	Price: [3]int{4, 6, 9}, SlipMarkup: 1, OrderCost: 3, OrderStep: 1, Restock: 2,
	SendBacks: 3,
	Rare:      [3][3]float64{{0.80, 0.20, 0}, {0.55, 0.38, 0.07}, {0.35, 0.50, 0.15}},
	House:     true, HouseFrac: 0.75, StartHeat: 1, SpicyHeat: 3, Dup: 2,
	CurseOK:    []int{BrokenMirror, BadKarma, FateSealed, HouseDivided},
	Major:      []int{Friday13, Mercury, SmallPlates},
	FinaleOK:   []int{LastWord, EmptyPromises, UnluckyStars},
	Slips:      3,
	CursedDays: [4]int{3, 6, 9, 12},
	LastWordT:  1,
	Perk:       [3]string{"", "", "$4"},
}

type Bias map[int]float64 // archetype pursuit: extra log-value for named fortunes

type Run struct {
	R             *Rules
	B             Build
	Rng           *rand.Rand
	Pol           Policy
	Smart         bool
	Noise         float64
	Bias          Bias
	Curses        [13]int
	Box           Tile
	HasBox        bool
	Jade          int
	Clover        int
	Saved         bool
	Day           int
	Ordered       [4]int // spicy, double, 86, sub bought so far
	Stat          Stats
	N             int     // samples per shop evaluation
	Immortal      bool    // tuning mode: failed days do not end the run
	TargetP       float64 // test mode: set each day's target so the estimated clear chance is this
	Gift, GiftDay int     // test mode: install this fortune for free after GiftDay
	Hook          func(g *Run, stage string) // called before ("dawn") and after ("dusk") every day; nil when unused
}

type DayRec struct {
	Meals, Total, SB, Target int
	Mu, Sig                  float64
	Cleared, House           bool
	Cash                     int
	Heat                     int
	Picks                    int
	PClear                   float64
}

type Stats struct {
	Days     []DayRec
	Pats     [NP]int
	PatClear [NP]int
	Meals    []MealRec
	Bought   int
	Orders   [4]int
	Restocks int
	Breaks   int
	Spent    int
	Earned   int
}
type MealRec struct {
	Day, Idx, Hits, Pat, Luck int
	Mu, Sig                   float64
}

// Tickets: 0 Neighbors (two runs of three), 1 Ladder (equal steps), 2 Scatter (spread out).
func MakeTicket(kind int, r *rand.Rand) (t []int) {
	switch kind {
	case 0:
		a := 1 + r.Intn(34)
		for {
			b := 1 + r.Intn(34)
			if b >= a+4 || b <= a-4 {
				t = []int{a, a + 1, a + 2, b, b + 1, b + 2}
				break
			}
		}
	case 1:
		d := 2 + r.Intn(5)
		a := 1 + r.Intn(36-5*d)
		for i := 0; i < 6; i++ {
			t = append(t, a+i*d)
		}
	case 2:
		for {
			p := r.Perm(36)[:6]
			sort.Ints(p)
			ok, odd := true, 0
			for i := range p {
				p[i]++
				odd += p[i] & 1
				if i > 0 && p[i]-p[i-1] < 3 {
					ok = false
				}
			}
			if ok && odd >= 2 && odd <= 4 {
				t = p
				break
			}
		}
	default:
		for _, x := range r.Perm(36)[:6] {
			t = append(t, x+1)
		}
	}
	sort.Ints(t)
	return
}

func NewRun(ru *Rules, seed int64, pol Policy, smart bool, kind int) *Run {
	g := &Run{R: ru, Rng: rand.New(rand.NewSource(seed)), Pol: pol, Smart: smart, N: 40}
	g.B.Bag = FreshBag()
	g.B.SBMax, g.B.Slots, g.B.Cash, g.B.LastP = ru.SendBacks, 5, ru.StartCash, -1
	tk := MakeTicket(kind, g.Rng)
	for _, n := range tk {
		g.B.Heat[n] = int8(ru.StartHeat)
	}
	if kind >= 0 && kind < 3 {
		switch p := ru.Perk[kind]; {
		case p == "":
		case p[0] == '$':
			g.B.Cash += int(p[1] - '0')
		case p[0] == 'h': // the first n numbers start one hotter
			for i := 0; i < int(p[5]-'0'); i++ {
				g.B.Heat[tk[g.Rng.Intn(6)]]++
			}
		}
	}
	std := g.Rng.Perm(len(ru.CurseOK))
	for i, d := range ru.CursedDays {
		if i < 2 {
			g.Curses[d] = ru.CurseOK[std[i%len(std)]]
		} else if i == 2 && ru.AllMajor {
			g.Curses[d] = ru.Major[std[2]]
		} else if i == 2 {
			g.Curses[d] = ru.Major[g.Rng.Intn(len(ru.Major))]
		} else {
			g.Curses[d] = ru.FinaleOK[g.Rng.Intn(len(ru.FinaleOK))]
		}
	}
	return g
}

func mix(x uint64) uint64 {
	x ^= x >> 30
	x *= 0xbf58476d1ce4e5b9
	x ^= x >> 27
	x *= 0x94d049bb133111eb
	return x ^ x>>31
}

// Est returns the mean and spread of log Luck for one meal with hindsight-perfect choices.
func Est(b *Build, curse, sb, n int, seed uint64, cash int, xmul float64) (mu, sig float64) {
	e := Env{B: b, Curse: curse, SB: sb, Prev: b.LastP, DawnCash: cash, XMul: xmul}
	e.Prep()
	type kt struct {
		k uint64
		t Tile
	}
	var sel [15]kt
	var cnt [37][5]int
	ids := make([]uint64, len(b.Bag))
	for i, t := range b.Bag {
		ids[i] = uint64(t.Num)<<16 | uint64(t.Tag)<<8 | uint64(cnt[t.Num][t.Tag])
		cnt[t.Num][t.Tag]++
	}
	s, s2 := 0.0, 0.0
	plates := make([][3]Tile, 5)
	for j := 0; j < n; j++ {
		m := 0
		for i, t := range b.Bag {
			k := mix(ids[i]*0x9e3779b97f4a7c15 + seed*31 + uint64(j)*0x2545f4914f6cdd1d)
			if m < 15 {
				x := m
				for x > 0 && sel[x-1].k > k {
					sel[x] = sel[x-1]
					x--
				}
				sel[x] = kt{k, t}
				m++
			} else if k < sel[14].k {
				x := 14
				for x > 0 && sel[x-1].k > k {
					sel[x] = sel[x-1]
					x--
				}
				sel[x] = kt{k, t}
			}
		}
		for i := 0; i < 15; i++ {
			plates[i%5][i/5] = sel[i].t
		}
		e.Prev = -1
		if e.has(R05) && j%2 == 0 {
			e.Prev = b.LastP
		}
		var ml Meal
		x := best(&e, &ml, plates, 3, Tile{}, false, 0)
		l := math.Log(float64(x.Luck) + 1)
		s += l
		s2 += l * l
	}
	mu = s / float64(n)
	sig = math.Sqrt(math.Max(s2/float64(n)-mu*mu, 0.01))
	return
}

func (g *Run) PlayDay(d int) bool {
	g.Day = d
	b := &g.B
	curse := g.Curses[d]
	e := &Env{B: b, Curse: curse, SB: b.SBMax, Prev: b.LastP, DawnCash: b.Cash}
	target := g.R.Targets[d-1]
	st := &State{E: e, PlateN: 3, NoBox: g.R.NoBox}
	meals := 3
	best := false
	switch curse {
	case Mercury:
		st.PlateN = 2
	case FateSealed:
		e.SB = 0
	case SmallPlates:
		meals = 2
	case LastWord:
		best = true
		target = int(float64(target) * g.R.LastWordT)
	}
	e.Prep()
	bag := append([]Tile{}, b.Bag...)
	if g.HasBox {
		for i, t := range bag {
			if t == g.Box {
				bag[i] = bag[len(bag)-1]
				bag = bag[:len(bag)-1]
				break
			}
		}
		st.Box, st.HasBox = g.Box, true
	}
	g.Rng.Shuffle(len(bag), func(i, j int) { bag[i], bag[j] = bag[j], bag[i] })
	st.Bag = bag
	mu, sig := Est(b, curse, e.SB, 32, uint64(g.Rng.Int63()), b.Cash, 1)
	if curse == HouseDivided || curse == EmptyPromises {
		mu -= 0.3
	}
	total, top := 0, 0
	rec := DayRec{Target: target, Mu: mu, Sig: sig, Cash: b.Cash}
	for n := 1; n <= 36; n++ {
		rec.Heat += int(b.Heat[n])
	}
	jade, clover := 0, 0
	if curse != FateSealed {
		jade, clover = g.Jade, g.Clover
	}
	w := Util{Mu: mu, Sig: sig, Target: target, Best: best}
	if g.TargetP > 0 {
		lo, hi := 1.0, 1e9
		for i := 0; i < 60; i++ {
			m := math.Sqrt(lo * hi)
			if w.g(meals, m) > g.TargetP {
				lo = m
			} else {
				hi = m
			}
		}
		target = int(lo)
		w.Target, rec.Target = target, target
	}
	left := float64(12-d) / 11
	w.WHeat, w.WLv, w.WMeal = 0.012*left, 0.012*left, 0.008*left
	rec.PClear = w.g(meals, float64(target))
	for m := 0; m < meals; m++ {
		e.Off = 0
		if curse == HouseDivided {
			for i, f := range b.F {
				if i%2 == m%2 {
					e.Off |= 1 << uint(f)
				}
			}
		}
		if curse == EmptyPromises && len(b.F) > 0 {
			e.Off |= 1 << uint(b.F[g.Rng.Intn(len(b.F))])
		}
		e.XMul = 1
		w.Sum, w.Left = total, meals-1-m
		if jade > 0 && w.g(w.Left+1, float64(target-total)) < 0.93 {
			jade--
			g.Jade--
			e.XMul = 1.5
		}
		if clover > 0 && w.Left == 0 {
			clover--
			g.Clover--
			e.SB++
		}
		e.Prep()
		st.U = w
		r := PlayMeal(st, g.Pol, g.Rng)
		rec.Picks += 5
		g.Stat.Pats[r.Pat]++
		g.Stat.Meals = append(g.Stat.Meals, MealRec{d, m, r.Hits, r.Pat, r.Luck, mu, sig})
		if r.Break {
			g.Stat.Breaks++
		}
		total += r.Luck
		if r.Luck > top {
			top = r.Luck
		}
		e.Prev = r.Pat
		b.LastP = r.Pat
		rec.Meals = m + 1
		got := total
		if best {
			got = top
		}
		if got >= target {
			rec.Cleared = true
			seen := map[int8]bool{}
			for _, t := range st.M.T {
				if b.Heat[t.Num] > 0 && !seen[t.Num] {
					seen[t.Num] = true
					b.Heat[t.Num]++
				}
			}
			if r.Pat != Loose {
				b.Lv[r.Pat]++
			}
			g.Stat.PatClear[r.Pat]++
			pay := g.R.Pay + g.R.PayMeal*(meals-1-m)
			if curse != 0 {
				pay += g.R.PayCurse
			}
			if e.has(R10) {
				pay += r10(rec.Cash)
			}
			if e.has(C02) {
				w := 0
				for _, t := range st.M.T {
					if t.Tag == Wealth {
						w++
					}
				}
				if w >= 2 || e.has(A04) {
					pay++
				}
			}
			b.Cash += pay
			g.Stat.Earned += pay
			for _, f := range b.F {
				b.Age[f]++
			}
			break
		}
	}
	rec.Total, rec.SB = total, b.SBMax-e.SB
	g.Box, g.HasBox = st.Box, st.HasBox && !st.NoBox
	if st.NoBox {
		g.HasBox = false
	}
	ok := rec.Cleared
	if !ok && g.R.House && !g.Saved && d < 12 && float64(total) >= g.R.HouseFrac*float64(target) {
		g.Saved, rec.House, ok = true, true, true
	}
	g.Stat.Days = append(g.Stat.Days, rec)
	return ok
}

// r10 is Money makes money: $2 a day, plus $1 for every $5 held at dawn, capped.
func r10(cash int) int { return min(2+cash/K.R10per, K.R10cap) }

func seedOf(g *Run) int64 { return g.Rng.Int63() }

func (g *Run) hook(d int, stage string) {
	if g.Hook != nil {
		g.Day = d
		g.Hook(g, stage)
	}
}

func (g *Run) Play() (won bool, reached int) {
	g.firstFortune()
	for d := 1; d <= 12; d++ {
		g.hook(d, "dawn")
		ok := g.PlayDay(d)
		g.hook(d, "dusk")
		if !ok {
			if !g.Immortal {
				return false, d
			}
			g.B.Cash += g.R.Pay
		}
		if g.GiftDay == d && g.Gift >= 0 && !g.owned(g.Gift) {
			_, slot := g.withFortune(g.Gift, uint64(seedOf(g)))
			g.install(g.Gift, slot)
		}
		if d < 12 {
			g.shop(d)
		}
	}
	return true, 13
}
