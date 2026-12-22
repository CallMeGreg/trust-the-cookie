// Package v1 implements the rules of the Trust the Cookie GDD v0.1 (then titled Lucky Break) exactly as written.
package v1

import "math/bits"

// Event tags, in the order the GDD cycles them (i mod 5).
const (
	Wealth = iota
	Social
	Wonder
	Opportunity
	Misfortune
)

// Fortune IDs. C01..C12 = 0..11, R01..R12 = 12..23, A01..A06 = 24..29.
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
	NumFortunes
)

var FortuneName = [NumFortunes]string{
	"C01 Good things come in threes", "C02 Every penny counts", "C03 The lowly shall rise",
	"C04 Odds are in your favor", "C05 A balanced life", "C06 A familiar face",
	"C07 Seek new horizons", "C08 Lucky streak", "C09 A friend in need", "C10 Silver linings",
	"C11 Patience pays", "C12 Small steps", "R01 Good company", "R02 Keep in step",
	"R03 Two wrongs make a right", "R04 Less is more", "R05 History repeats itself",
	"R06 A penny saved", "R07 Life comes full circle", "R08 A change of heart",
	"R09 The early bird", "R10 Money makes money", "R11 Nothing ventured",
	"R12 Good things take time", "A01 Make your own luck", "A02 Fortune favors the bold",
	"A03 Lightning strikes twice", "A04 All roads lead home", "A05 The more the merrier",
	"A06 The end is the beginning",
}

// Patterns in the GDD's listed (tie-break) order.
const (
	Loose = iota
	Pair
	TwoPairs
	Triple
	Four
	Five
	ShortRun
	LongRun
	PerfectRun
	Parity
	SameDozen
	SteadySteps
	FullHouse
	NumPatterns
)

var PatternName = [NumPatterns]string{"Loose change", "Pair", "Two pairs", "Triple", "Four", "Five",
	"Short run", "Long run", "Perfect run", "Odd / Even", "Same dozen", "Steady steps", "Full house"}
var patBase = [NumPatterns]int{0, 15, 30, 40, 65, 100, 20, 40, 70, 25, 25, 55, 75}
var patMult = [NumPatterns]int{1, 2, 3, 4, 5, 7, 3, 4, 6, 3, 3, 5, 6}

const (
	NoCurse = iota
	Friday13
	BrokenMirror
	BadKarma
	MercuryRetrograde
	FateSealed
	HouseDivided
	LastWord
	EmptyPromises
	UnluckyStars
	NumCurses
)

var CurseName = [NumCurses]string{"(none)", "Friday the 13th", "Broken mirror", "Bad karma",
	"Mercury retrograde", "Fate is sealed", "A house divided", "Finale: The last word",
	"Finale: Empty promises", "Finale: Unlucky stars"}

var Targets = [12]int{150, 300, 500, 750, 1100, 1700, 2600, 4000, 6500, 9500, 15000, 24000}

// Tile i has number i/2+1 and tag i%5, per the GDD content model.
func TileNum(i int) int8 { return int8(i/2 + 1) }
func TileTag(i int) int8 { return int8(i % 5) }

type Board struct {
	N      int
	Num    [5]int8
	Tag    [5]int8
	XB, XM int // charm bonuses attached to locked tiles
}

func (b *Board) Add(num, tag int8) {
	b.Num[b.N], b.Tag[b.N] = num, tag
	b.N++
}

type Ctx struct {
	Ticket   uint64
	Slots    []int // equipped fortunes, left to right
	Mask     uint32
	DawnCash int
	Allow    int // reroll allowance today
	Yday     uint64
	R12      int
	Curse    int
	XB, XM   int // whole-day charm bonuses (Lucky penny / Jade coin)
	doubled  int
}

func NewCtx(ticket uint64, slots []int) *Ctx {
	c := &Ctx{Ticket: ticket, Slots: slots, Allow: 2, DawnCash: 5}
	c.Refresh()
	return c
}

// Refresh derives the active mask after Slots or Curse change.
func (c *Ctx) Refresh() {
	c.Mask, c.doubled = 0, -1
	for i, f := range c.Slots {
		if c.Curse == EmptyPromises && i == 0 {
			continue
		}
		c.Mask |= 1 << uint(f)
	}
	if c.has(A03) {
		for i, f := range c.Slots {
			if c.Curse == EmptyPromises && i == 0 {
				continue
			}
			if f < A01 {
				c.doubled = f
				break
			}
		}
	}
	c.Allow = 2
	if c.Curse == MercuryRetrograde {
		c.Allow = 1
	}
}

func (c *Ctx) has(f int) bool { return c.Mask>>uint(f)&1 == 1 }

func MaskOf(nums ...int) uint64 {
	var m uint64
	for _, n := range nums {
		m |= 1 << uint(n)
	}
	return m
}

func Eligible(b *Board) (e uint16) {
	n := b.N
	s := b.Num
	for i := 1; i < n; i++ {
		for j := i; j > 0 && s[j] < s[j-1]; j-- {
			s[j], s[j-1] = s[j-1], s[j]
		}
	}
	e = 1 << Loose
	run, best, grp, dups, maxg := 1, 1, 1, 0, 1
	odd := 0
	for i := 0; i < n; i++ {
		odd += int(s[i] & 1)
		if i == 0 {
			continue
		}
		switch s[i] - s[i-1] {
		case 0:
			grp++
			if grp == 2 {
				dups++
			}
			if grp > maxg {
				maxg = grp
			}
		case 1:
			run++
			grp = 1
			if run > best {
				best = run
			}
		default:
			run, grp = 1, 1
		}
	}
	if n == 0 {
		return
	}
	if dups >= 1 {
		e |= 1 << Pair
	}
	if dups >= 2 {
		e |= 1 << TwoPairs
	}
	if maxg >= 3 {
		e |= 1 << Triple
		if maxg >= 4 {
			e |= 1 << Four
		}
		if maxg >= 5 {
			e |= 1 << Five
		}
		if dups >= 2 && n == 5 {
			e |= 1 << FullHouse
		}
	}
	if best >= 3 {
		e |= 1 << ShortRun
	}
	if best >= 4 {
		e |= 1 << LongRun
	}
	if best >= 5 {
		e |= 1 << PerfectRun
	}
	if n == 5 {
		if odd == 0 || odd == 5 {
			e |= 1 << Parity
		}
		if (s[0]-1)/12 == (s[4]-1)/12 {
			e |= 1 << SameDozen
		}
		d := s[1] - s[0]
		if d >= 2 && s[2]-s[1] == d && s[3]-s[2] == d && s[4]-s[3] == d {
			e |= 1 << SteadySteps
		}
	}
	return
}

// Score returns the settled Luck (or provisional Luck for a partial board) and winning pattern.
func (c *Ctx) Score(b *Board, unused int) (int, int) {
	n := b.N
	var seen uint64
	hits, uhits, distinct, low, odd, near, oldb, repTicket := 0, 0, 0, 0, 0, 0, 0, 0
	repeated := false
	firstMiss := false
	var tc [5]int
	for i := 0; i < n; i++ {
		v := b.Num[i]
		bit := uint64(1) << uint(v)
		if c.Ticket&bit != 0 {
			hits++
			if seen&bit == 0 {
				distinct++
			} else {
				repTicket++
			}
			switch {
			case c.Curse == Friday13 && v == 13:
			case c.Curse == BadKarma && seen&bit != 0:
			default:
				uhits++
			}
		} else {
			firstMiss = true
			if c.Ticket&(bit<<1|bit>>1) != 0 {
				near++
			}
		}
		if seen&bit != 0 {
			repeated = true
		}
		seen |= bit
		if v <= 12 {
			low++
		}
		odd += int(v & 1)
		if c.Yday&bit != 0 {
			oldb++
		}
		tc[b.Tag[i]]++
	}
	realMis := tc[Misfortune]
	if c.has(A04) && n == 5 {
		ft := b.Tag[4]
		for t := range tc {
			if int8(t) != ft {
				tc[t]++
			}
		}
	}
	var fb, fm [NumFortunes]int
	if c.Mask != 0 {
		if c.has(C01) {
			for _, k := range tc {
				if k >= 3 {
					fb[C01] = 20
				}
			}
		}
		if c.has(C02) {
			fb[C02] = 8 * tc[Wealth]
		}
		if c.has(C03) {
			fb[C03] = 7 * low
		}
		if c.has(C04) && n == 5 && odd == 5 {
			fm[C04] = 2
		}
		if c.has(C05) && n == 5 && (odd == 2 || odd == 3) {
			fm[C05] = 3
		}
		if c.has(C06) && repeated {
			fm[C06] = 3
		}
		if c.has(C07) && n == 5 && !repeated {
			fm[C07] = 3
		}
		if c.has(C08) {
			fm[C08] = hits
		}
		if c.has(C09) {
			fb[C09] = 12 * tc[Social]
		}
		if c.has(C10) {
			fb[C10] = 15 * tc[Misfortune]
		}
		if c.has(C11) {
			fm[C11] = 2 * unused
		}
		if c.has(R05) {
			fb[R05] = 20 * oldb
		}
		if c.has(R06) {
			fb[R06] = 2 * c.DawnCash
			if fb[R06] > 60 {
				fb[R06] = 60
			}
		}
		if c.has(R08) {
			fm[R08] = near
		}
		if c.has(R09) && n > 0 && c.Ticket>>uint(b.Num[0])&1 == 1 {
			fm[R09] = 4
		}
		if c.has(R12) {
			fb[R12] = c.R12
		}
		if c.has(A05) {
			fm[A05] = 4 * repTicket
		}
	}
	perHit := 2
	if c.Curse == UnluckyStars {
		perHit = 1
	}
	if c.has(A01) && firstMiss {
		uhits++
	}
	base := 10*n + b.XB + c.XB
	mult := perHit*uhits + b.XM + c.XM
	for m := c.Mask; m != 0; m &= m - 1 {
		f := bits.TrailingZeros32(m)
		k := 1
		if f == c.doubled {
			k = 2
		}
		base += k * fb[f]
		mult += k * fm[f]
	}
	if c.Curse == BrokenMirror {
		base -= 10 * realMis
	}
	num, den := 1, 1
	if c.has(R01) && distinct >= 4 {
		num *= 2
	}
	if c.has(R03) && tc[Misfortune] == 2 {
		num *= 2
	}
	if c.has(R04) {
		num *= 4 + (5 - len(c.Slots))
		den *= 4
	}
	if c.has(R07) && n == 5 && b.Num[0] == b.Num[4] {
		num *= 2
	}
	if c.has(R11) && unused == 0 {
		num *= 2
	}
	if c.has(A02) && hits == 0 {
		num *= 3
	}
	if c.Curse == LastWord {
		num *= 3
		den *= 4
	}
	best, bp := -1, 0
	for e := Eligible(b); e != 0; e &= e - 1 {
		p := bits.TrailingZeros16(e)
		pb := patBase[p]
		if c.Curse == HouseDivided {
			pb /= 2
		}
		if p == ShortRun || p == LongRun {
			if c.has(C12) {
				pb += 25
				if c.doubled == C12 {
					pb += 25
				}
			}
		}
		B, M, F := base+pb, mult+patMult[p], num
		if p == SteadySteps && c.has(R02) {
			F *= 2
		}
		if p == Loose && n == 5 && !repeated && c.has(A06) {
			F *= 3
		}
		if B < 0 {
			B = 0
		}
		if M < 1 {
			M = 1
		}
		if l := B * M * F / den; l > best {
			best, bp = l, p
		}
	}
	return best, bp
}
