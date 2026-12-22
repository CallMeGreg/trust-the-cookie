// Package v2 implements the Trust the Cookie GDD v2 rules.
package v2

import "math/bits"

const (
	Wealth = iota
	Social
	Wonder
	Opportunity
	Misfortune
)

var TagName = [5]string{"Wealth", "Social", "Wonder", "Opportunity", "Misfortune"}

// TagTable gives the two tags printed on each number's two cookies.
var TagTable = [37][2]int8{{}, {Opportunity, Wonder}, {Social, Social}, {Social, Opportunity}, {Misfortune, Social}, {Misfortune, Wonder}, {Opportunity, Misfortune}, {Wealth, Wonder}, {Wealth, Wealth}, {Wonder, Misfortune}, {Opportunity, Wealth}, {Wonder, Opportunity}, {Wealth, Social}, {Misfortune, Misfortune}, {Wonder, Wealth}, {Wealth, Social}, {Misfortune, Social}, {Opportunity, Wealth}, {Misfortune, Wonder}, {Opportunity, Misfortune}, {Wonder, Opportunity}, {Opportunity, Wealth}, {Social, Wonder}, {Wealth, Social}, {Social, Wonder}, {Social, Wealth}, {Social, Misfortune}, {Misfortune, Opportunity}, {Opportunity, Wonder}, {Wealth, Social}, {Opportunity, Misfortune}, {Social, Wealth}, {Opportunity, Misfortune}, {Social, Wonder}, {Wealth, Opportunity}, {Wonder, Misfortune}, {Wonder, Wealth}}

type Tile struct{ Num, Tag int8 }

func FreshBag() []Tile {
	b := make([]Tile, 0, 96)
	for n := int8(1); n <= 36; n++ {
		b = append(b, Tile{n, TagTable[n][0]}, Tile{n, TagTable[n][1]})
	}
	return b
}

const (
	Loose = iota
	Pair
	Parity
	ShortRun
	SameDozen
	Steady
	TwoPairs
	LongRun
	Triple
	PerfectRun
	FullHouse
	Four
	Five
	NP
)

var PatName = [NP]string{"Loose change", "Pair", "Odd / Even", "Short run", "Same dozen", "Steady steps",
	"Two pairs", "Long run", "Triple", "Perfect run", "Full house", "Four of a kind", "Five of a kind"}

// Every level adds exactly half the printed value; Loose change never levels.
var PatVal = [NP]int{1, 2, 2, 4, 6, 6, 8, 10, 10, 20, 20, 24, 40}
var PatInc = [NP]int{0, 1, 1, 2, 3, 3, 4, 5, 5, 10, 10, 12, 20}

const (
	C01 = iota
	C02
	C03
	C04
	C05
	C06
	C07
	C08
	C09
	C10
	C11
	C12
	C13
	C14
	R01
	R02
	R03
	R04
	R05
	R06
	R07
	R08
	R09
	R10
	R11
	R12
	A01
	A02
	A03
	A04
	A05
	A06
	NF
)

var FName = [NF]string{"C01 Good things come in threes", "C02 Every penny counts", "C03 The lowly shall rise",
	"C04 Odds are in your favor", "C05 A balanced life", "C06 A familiar face", "C07 Seek new horizons",
	"C08 Lucky streak", "C09 A friend in need", "C10 Silver linings", "C11 Patience pays", "C12 Small steps",
	"C13 Wish upon a star", "C14 Opportunity knocks",
	"R01 Good company", "R02 Keep in step", "R03 Two wrongs make a right", "R04 Less is more",
	"R05 History repeats itself", "R06 A penny saved", "R07 Life comes full circle", "R08 A change of heart",
	"R09 The early bird", "R10 Money makes money", "R11 Nothing ventured", "R12 Good things take time",
	"A01 Make your own luck", "A02 Fortune favors the bold", "A03 Lightning strikes twice",
	"A04 All roads lead home", "A05 The more the merrier", "A06 The end is the beginning"}

func Rarity(f int) int {
	switch {
	case f < R01:
		return 0
	case f < A01:
		return 1
	}
	return 2
}

const (
	NoCurse = iota
	Friday13
	BrokenMirror
	BadKarma
	Mercury
	FateSealed
	HouseDivided
	SmallPlates
	LastWord
	EmptyPromises
	UnluckyStars
	NCurse
)

var CurseName = [NCurse]string{"none", "Friday the 13th", "Broken mirror", "Bad karma", "Mercury retrograde",
	"Fate is sealed", "A house divided", "Slow kitchen", "The last word", "Empty promises", "Unlucky stars"}

// Ticket0 is the Ticket factor of a meal with no hits.
var Ticket0 = 2

// Tunable effect sizes, one place.
var K = struct {
	C01, C02, C03, C04, C05a, C05b, C06, C07, C08, C09, C10, C11, C12, C13, C14 int
	R01, R03, R04, R05, R07tag, R07num, R11, R12, Break                         float64
	R06per, R06cap, R09, R10per, R10cap, A02, A05                               int
}{
	C01: 30, C02: 8, C03: 8, C04: 6, C05a: 20, C05b: 40, C06: 3, C07: 2, C08: 1, C09: 6, C10: 12, C11: 1, C12: 5, C13: 1, C14: 1,
	R01: 0.2, R03: 2, R04: 0.25, R05: 2, R07tag: 1.5, R07num: 4, R11: 1.5, R12: 0.1, Break: 2,
	R06per: 3, R06cap: 75, R09: 4, R10per: 5, R10cap: 5, A02: 6, A05: 3,
}

type Meal struct {
	N int
	T [5]Tile
}

func (m *Meal) Add(t Tile) { m.T[m.N] = t; m.N++ }

type Build struct {
	Heat   [38]int8 // index by number; 0 = not on ticket
	Lv     [NP]int
	F      []int
	Age    [NF]int
	Cash   int
	Bag    []Tile
	LastP  int // pattern of the most recent meal, across days
	SBMax  int
	Slots  int
	Ticket string
}

// Env is everything a meal needs to be scored.
type Env struct {
	B        *Build
	Curse    int
	SB       int // send-backs left right now
	Prev     int
	Off      uint64
	XBase    int
	XMul     float64
	DawnCash int

	mask  uint64
	hot   int8
	hotH  int
	dbl   uint64 // fortunes counted twice by A03
	top   int    // Heat of the K.A02 hottest numbers
	bestP int
	heat  [38]int8
	lv    [NP]int
}

func (e *Env) has(f int) bool { return e.mask>>uint(f)&1 == 1 }

// Prep caches derived values; call after any change to build, curse or disabled fortunes.
func (e *Env) Prep() {
	if e.XMul == 0 {
		e.XMul = 1
	}
	e.heat, e.lv = e.B.Heat, e.B.Lv
	e.hot, e.hotH = 0, 0
	for n := int8(1); n <= 36; n++ {
		if int(e.heat[n]) > e.hotH {
			e.hot, e.hotH = n, int(e.heat[n])
		}
	}
	if e.Curse == Friday13 {
		e.heat[e.hot] = 0
		e.hot, e.hotH = 0, 0
		for n := int8(1); n <= 36; n++ {
			if int(e.heat[n]) > e.hotH {
				e.hot, e.hotH = n, int(e.heat[n])
			}
		}
	}
	if e.Curse == UnluckyStars {
		for n := range e.heat {
			e.heat[n] = (e.heat[n] + 1) / 2
		}
		e.hotH = (e.hotH + 1) / 2
	}
	var hs [38]int
	for n := 1; n <= 36; n++ {
		hs[n] = int(e.heat[n])
	}
	e.top = 0
	for i := 0; i < K.A02; i++ {
		b := 0
		for n := range hs {
			if hs[n] > hs[b] {
				b = n
			}
		}
		e.top += hs[b]
		hs[b] = 0
	}
	e.bestP = 1
	for p := range e.lv {
		if e.lv[p] > 0 {
			if v := e.patv(p); v > e.bestP {
				e.bestP = v
			}
		}
	}
	e.mask, e.dbl = 0, 0
	for _, f := range e.B.F {
		if e.Off>>uint(f)&1 == 0 {
			e.mask |= 1 << uint(f)
		}
	}
	if e.has(A03) {
		n := 0
		for _, f := range e.B.F {
			if f != A03 && Rarity(f) < 2 && e.Off>>uint(f)&1 == 0 && n < 2 {
				e.dbl |= 1 << uint(f)
				n++
			}
		}
	}
}

// patv is a pattern's printed value plus its levels (which Bad karma ignores).
func (e *Env) patv(p int) int {
	if e.Curse == BadKarma {
		return PatVal[p]
	}
	return PatVal[p] + e.lv[p]*PatInc[p]
}

func Patterns(m *Meal) (el uint16) {
	n := m.N
	var s [5]int8
	for i := 0; i < n; i++ {
		v := m.T[i].Num
		j := i
		for j > 0 && v < s[j-1] {
			s[j] = s[j-1]
			j--
		}
		s[j] = v
	}
	el = 1 << Loose
	if n < 2 {
		return
	}
	var u [5]int8
	nu, odd := 0, int8(0)
	run, best, grp, dups, maxg := 1, 1, 1, 0, 1
	for i := 0; i < n; i++ {
		odd += s[i] & 1
		if i > 0 && s[i] == s[i-1] {
			grp++
			if grp == 2 {
				dups++
			}
			if grp > maxg {
				maxg = grp
			}
			continue
		}
		grp = 1
		if nu > 0 && s[i]-u[nu-1] == 1 {
			run++
			if run > best {
				best = run
			}
		} else {
			run = 1
		}
		u[nu] = s[i]
		nu++
	}
	if dups >= 1 {
		el |= 1 << Pair
		if dups >= 2 {
			el |= 1 << TwoPairs
			if maxg >= 3 {
				el |= 1 << FullHouse
			}
		}
		if maxg >= 3 {
			el |= 1 << Triple
			if maxg >= 4 {
				el |= 1 << Four
				if maxg >= 5 {
					el |= 1 << Five
				}
			}
		}
	}
	if best >= 3 {
		el |= 1 << ShortRun
		if best >= 4 {
			el |= 1 << LongRun
			if best >= 5 {
				el |= 1 << PerfectRun
			}
		}
	}
	if n == 5 {
		if odd == 0 || odd == 5 {
			el |= 1 << Parity
		}
		if (s[0]-1)/12 == (s[4]-1)/12 {
			el |= 1 << SameDozen
		}
	}
	if nu >= 4 && steady4(&u, nu) {
		el |= 1 << Steady
	}
	return
}

// steady4 reports four distinct values in equal steps of two or more.
func steady4(u *[5]int8, n int) bool {
	if n == 4 {
		d := u[1] - u[0]
		return d >= 2 && u[2]-u[1] == d && u[3]-u[2] == d
	}
	for skip := 0; skip < 5; skip++ {
		var w [4]int8
		k := 0
		for i := 0; i < 5; i++ {
			if i != skip {
				w[k] = u[i]
				k++
			}
		}
		d := w[1] - w[0]
		if d >= 2 && w[2]-w[1] == d && w[3]-w[2] == d {
			return true
		}
	}
	return false
}

// steady3 reports any three different numbers in equal steps of two or more (Keep in step).
func steady3(cnt *[38]int8) bool {
	for a := 1; a <= 32; a++ {
		if cnt[a] == 0 {
			continue
		}
		for d := 2; a+2*d <= 36; d++ {
			if cnt[a+d] > 0 && cnt[a+2*d] > 0 {
				return true
			}
		}
	}
	return false
}

type Result struct {
	Luck                  int
	Pat                   int
	Base, Pattern, Ticket int
	Final                 float64
	Hits, Distinct        int
	Break                 bool
}

// Score settles a meal (or gives the provisional value of a partial one).
func (e *Env) Score(m *Meal) Result {
	n := m.N
	var tc [5]int
	var cnt [38]int8
	hits, distinct, low, odd, dozens, oneaway := 0, 0, 0, 0, 0, 0
	tick, blanks := 0, 0
	var seen uint64
	rep := false
	miss := false
	for i := 0; i < n; i++ {
		cnt[m.T[i].Num]++
	}
	for i := 0; i < n; i++ {
		t := m.T[i]
		v := t.Num
		if cnt[v] > 1 {
			rep = true
		}
		blank := e.Curse == BrokenMirror && t.Tag == Misfortune
		if blank {
			blanks++
		}
		if h := int(e.heat[v]); h > 0 && !blank {
			hits++
			if seen>>uint(v)&1 == 0 {
				seen |= 1 << uint(v)
				distinct++
			}
			if cnt[v] > 1 && e.has(A05) {
				h *= K.A05
			}
			if i == 0 && e.has(R09) {
				k := int(K.R09)
				if e.dbl>>R09&1 == 1 {
					k = 2*k - 1
				}
				h *= k
			}
			tick += h
		} else {
			miss = true
			if e.has(R08) {
				a := e.heat[v-1]
				if v == 1 {
					a = 0
				}
				if b := e.heat[v+1]; b > a {
					a = b
				}
				if a > 0 {
					oneaway += (int(a) + 1) / 2
				}
			}
		}
		if v <= 12 {
			low++
		}
		odd += int(v & 1)
		dozens |= 1 << uint((v-1)/12)
		tc[t.Tag]++
	}
	mult := func(f, x int) int {
		if e.dbl>>uint(f)&1 == 1 {
			return 2 * x
		}
		return x
	}
	pow := func(f int, x float64) float64 {
		if e.dbl>>uint(f)&1 == 1 {
			return x * x
		}
		return x
	}
	kinds := 0
	for _, c := range tc {
		if c > 0 {
			kinds++
		}
	}
	if e.has(A04) {
		for i := range tc {
			tc[i] = n
		}
		kinds = 5
		if n < 5 {
			kinds = n
		}
	}
	base := 10*(n-blanks) + e.XBase
	pat := 0
	fin := e.XMul
	if e.mask != 0 {
		if e.has(R08) {
			tick += mult(R08, oneaway)
		}
		if e.has(C01) {
			for _, c := range tc {
				if c >= 3 {
					base += mult(C01, K.C01)
					break
				}
			}
		}
		if e.has(C02) {
			base += mult(C02, K.C02*tc[Wealth])
		}
		if e.has(C03) {
			base += mult(C03, K.C03*low)
		}
		if e.has(C04) && n == 5 && odd == 5 {
			pat += mult(C04, K.C04)
		}
		if e.has(C05) {
			if kinds == 4 {
				base += mult(C05, K.C05a)
			} else if kinds == 5 {
				base += mult(C05, K.C05b)
			}
		}
		if e.has(C06) && rep {
			pat += mult(C06, K.C06)
		}
		if e.has(C07) && dozens == 7 {
			pat += mult(C07, K.C07)
		}
		if e.has(C08) {
			tick += mult(C08, K.C08*hits)
		}
		if e.has(C09) {
			base += mult(C09, K.C09*tc[Social]*tc[Social])
		}
		if e.has(C10) {
			base += mult(C10, K.C10*tc[Misfortune])
		}
		if e.has(C11) {
			tick += mult(C11, K.C11*e.SB)
		}
		if e.has(C13) {
			pat += mult(C13, K.C13*tc[Wonder])
		}
		if e.has(C14) {
			tick += mult(C14, K.C14*tc[Opportunity])
		}
		if e.has(R06) {
			b := K.R06per * e.DawnCash
			if b > K.R06cap {
				b = K.R06cap
			}
			base += mult(R06, b)
		}
		if e.has(R01) {
			fin *= pow(R01, 1+K.R01*float64(distinct))
		}
		if e.has(R03) && tc[Misfortune] == 2 {
			fin *= pow(R03, K.R03)
		}
		if e.has(R04) {
			fin *= pow(R04, 1+K.R04*float64(e.B.Slots-len(e.B.F)))
		}
		if e.has(R07) && n == 5 {
			if m.T[0].Num == m.T[4].Num {
				fin *= pow(R07, K.R07num)
			} else if m.T[0].Tag == m.T[4].Tag || e.has(A04) {
				fin *= pow(R07, K.R07tag)
			}
		}
		if e.has(R11) && e.SB == 0 {
			fin *= pow(R11, K.R11)
		}
		if e.has(R12) {
			fin *= pow(R12, 1+K.R12*float64(e.B.Age[R12]))
		}
		if e.has(A01) && miss {
			tick += e.hotH
		}
		if e.has(A02) && hits == 0 {
			tick += e.top
		}
	}
	lb := n == 5 && hits == 5
	if lb {
		fin *= K.Break
	}
	ticket := Ticket0 + tick
	el := Patterns(m)
	if e.has(R02) && steady3(&cnt) {
		el |= 1 << Steady
	}
	r := Result{Luck: -1}
	for ; el != 0; el &= el - 1 {
		p := bits.TrailingZeros16(el)
		pv := e.patv(p)
		f := fin
		if p == Loose && e.has(A06) && n == 5 && e.bestP > pv {
			pv = e.bestP
		}
		pv += pat
		if e.mask != 0 {
			if e.has(C12) && (p == ShortRun || p == LongRun || p == PerfectRun) {
				pv += mult(C12, K.C12)
			}
			if e.has(R05) && n == 5 && p == e.Prev && p != Loose {
				f *= pow(R05, K.R05)
			}
		}
		if l := int(float64(base*pv*ticket)*f + 1e-9); l > r.Luck {
			r = Result{Luck: l, Pat: p, Base: base, Pattern: pv, Ticket: ticket, Final: f, Hits: hits, Distinct: distinct, Break: lb}
		}
	}
	return r
}
