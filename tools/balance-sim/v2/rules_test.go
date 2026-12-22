package v2

import (
	"math/rand"
	"testing"
)

func c(n, tag int) Tile { return Tile{Num: int8(n), Tag: int8(tag)} }

type fix struct {
	heat  map[int]int
	lv    map[int]int
	f     []int
	curse int
	sb    int
	prev  int
	cash  int
	age   int
	meal  []Tile
}

func (x fix) score() Result {
	b := Build{Bag: FreshBag(), SBMax: 3, Slots: 5, F: x.f, Cash: x.cash}
	for n, h := range x.heat {
		b.Heat[n] = int8(h)
	}
	for p, l := range x.lv {
		b.Lv[p] = l
	}
	b.Age[R12] = x.age
	e := Env{B: &b, Curse: x.curse, SB: x.sb, Prev: x.prev, DawnCash: x.cash}
	e.Prep()
	var m Meal
	for _, t := range x.meal {
		m.Add(t)
	}
	return e.Score(&m)
}

func hero(f ...int) fix {
	if f == nil {
		f = []int{C12, C08, C02, R01}
	}
	return fix{heat: map[int]int{7: 7, 8: 5, 9: 3, 22: 4, 23: 7, 24: 6}, lv: map[int]int{ShortRun: 5, Pair: 2, SameDozen: 1}, f: f, sb: 2, prev: ShortRun, cash: 4}
}

// Worked examples printed in the v2 documents and wireframes.
func TestDocumentExamples(t *testing.T) {
	seven := []Tile{c(7, Wealth), c(8, Wealth), c(24, Social)}
	w := func(x fix, extra ...Tile) fix { x.meal = append(append([]Tile{}, x.meal...), extra...); return x }
	h := hero()
	h.meal = seven
	bf := hero()
	bf.meal = []Tile{c(9, Wonder), c(26, Social), c(7, Wonder), c(26, Misfortune), c(12, Wealth)}
	d1 := fix{heat: map[int]int{7: 1, 8: 1, 9: 1, 22: 1, 23: 1, 24: 1}, f: []int{C06}, sb: 3, prev: -1, cash: 5,
		meal: []Tile{c(7, Wonder), c(16, Social), c(8, Wealth), c(30, Misfortune)}}
	d8 := fix{heat: map[int]int{4: 3, 9: 5, 14: 4, 19: 6, 24: 5, 29: 4}, lv: map[int]int{Steady: 4, Pair: 1, Parity: 1}, f: []int{R02, C10, C13}, sb: 1, prev: Steady,
		meal: []Tile{c(19, Misfortune), c(30, Misfortune), c(14, Wonder), c(3, Social)}}
	con := fix{heat: map[int]int{2: 5, 11: 4, 18: 6, 23: 7, 30: 4, 35: 5}, lv: map[int]int{ShortRun: 3, Pair: 2, Steady: 3}, f: []int{C05, C09, A02, A06}, prev: Pair,
		meal: []Tile{c(4, Social), c(13, Misfortune), c(20, Opportunity), c(25, Social), c(36, Wonder)}}
	plain := con
	plain.f = []int{C05, C09}
	for _, x := range []struct {
		name           string
		f              fix
		b, p, k, total int
	}{
		{"day 1 board", d1, 40, 1, 4, 160},
		{"day 1 take 9", w(d1, c(9, Wonder)), 50, 4, 5, 1000},
		{"day 1 take 30", w(d1, c(30, Opportunity)), 50, 5, 4, 1000},
		{"day 1 take 14", w(d1, c(14, Wealth)), 50, 1, 4, 200},
		{"day 8 board", d8, 64, 2, 12, 1536},
		{"day 8 take 26", w(d8, c(26, Social)), 74, 2, 12, 1776},
		{"day 8 box 1", w(d8, c(1, Wonder)), 74, 3, 12, 2664},
		{"day 8 out 22", w(d8, c(22, Social)), 74, 19, 12, 16872},
		{"day 11 breakfast", bf, 58, 4, 14, 4547},
		{"day 11 lunch so far", h, 46, 1, 23, 1692},
		{"day 11 crack 23", w(h, c(23, Wealth)), 64, 1, 31, 3571},
		{"day 11 crack 6", w(h, c(6, Opportunity)), 56, 19, 23, 39155},
		{"day 11 6 then 22", w(h, c(6, Opportunity), c(22, Wonder)), 66, 19, 28, 63201},
		{"day 11 23 then 22", w(h, c(23, Wealth), c(22, Wonder)), 74, 19, 36, 202464},
		{"contrarian", con, 94, 15, 33, 46530},
		{"contrarian without Ancients", plain, 94, 1, 2, 188},
	} {
		r := x.f.score()
		if r.Base != x.b || r.Pattern != x.p || r.Ticket != x.k || r.Luck != x.total {
			t.Errorf("%s: got %d x %d x %d x %v = %d, want %d x %d x %d = %d", x.name, r.Base, r.Pattern, r.Ticket, r.Final, r.Luck, x.b, x.p, x.k, x.total)
		}
	}
}

func TestFortunes(t *testing.T) {
	H := map[int]int{10: 2, 20: 3, 30: 4}
	// 1 5 12 26 33: no pattern, no hit, tags W S O P M unless stated
	blank := []Tile{c(1, Wealth), c(5, Social), c(12, Wonder), c(26, Opportunity), c(33, Misfortune)}
	tags := func(a ...int) []Tile {
		o := append([]Tile{}, blank...)
		for i, x := range a {
			o[i].Tag = int8(x)
		}
		return o
	}
	nums := func(a ...int) []Tile {
		o := append([]Tile{}, blank...)
		for i, x := range a {
			o[i].Num = int8(x)
		}
		return o
	}
	for _, x := range []struct {
		name  string
		f     fix
		b, p  int
		tk    int
		final float64
	}{
		{"baseline", fix{meal: blank}, 50, 1, 2, 1},
		{"C01 three share a tag", fix{f: []int{C01}, meal: tags(0, 0, 0)}, 80, 1, 2, 1},
		{"C02 per Wealth", fix{f: []int{C02}, meal: tags(0, 0)}, 66, 1, 2, 1},
		{"C03 per low number", fix{f: []int{C03}, meal: blank}, 74, 1, 2, 1},
		{"C04 all odd", fix{f: []int{C04}, meal: nums(1, 5, 11, 25, 33)}, 50, 8, 2, 1},
		{"C04 not on all even", fix{f: []int{C04}, meal: nums(2, 6, 12, 26, 34)}, 50, 2, 2, 1},
		{"C05 five tags", fix{f: []int{C05}, meal: blank}, 90, 1, 2, 1},
		{"C05 four tags", fix{f: []int{C05}, meal: tags(1)}, 70, 1, 2, 1},
		{"C06 repeat", fix{f: []int{C06}, meal: nums(5, 5)}, 50, 5, 2, 1},
		{"C07 three dozens", fix{f: []int{C07}, meal: nums(1, 5, 14)}, 50, 3, 2, 1},
		{"C08 per hit", fix{heat: H, f: []int{C08}, meal: nums(10, 20)}, 50, 1, 9, 1},
		{"C09 squares", fix{f: []int{C09}, meal: tags(1, 1, 1)}, 104, 1, 2, 1},
		{"C10 per Misfortune", fix{f: []int{C10}, meal: tags(4)}, 74, 1, 2, 1},
		{"C11 per send-back left", fix{f: []int{C11}, sb: 3, meal: blank}, 50, 1, 5, 1},
		{"C12 run", fix{f: []int{C12}, meal: nums(1, 2, 3)}, 50, 9, 2, 1},
		{"C13 per Wonder", fix{f: []int{C13}, meal: tags(2)}, 50, 3, 2, 1},
		{"C14 per Opportunity", fix{f: []int{C14}, meal: tags(3)}, 50, 1, 4, 1},
		{"R01 per different lucky number", fix{heat: H, f: []int{R01}, meal: nums(10, 20)}, 50, 1, 7, 1.4},
		{"R02 three in step", fix{f: []int{R02}, meal: nums(1, 8, 15, 27, 36)}, 50, 6, 2, 1},
		{"R03 exactly two Misfortune", fix{f: []int{R03}, meal: tags(4)}, 50, 1, 2, 2},
		{"R03 not three", fix{f: []int{R03}, meal: tags(4, 4)}, 50, 1, 2, 1},
		{"R04 four empty slots", fix{f: []int{R04}, meal: blank}, 50, 1, 2, 2},
		{"R05 same pattern", fix{f: []int{R05}, prev: Pair, meal: nums(5, 5)}, 50, 2, 2, 2},
		{"R05 never Loose change", fix{f: []int{R05}, prev: Loose, meal: blank}, 50, 1, 2, 1},
		{"R06 per dollar", fix{f: []int{R06}, cash: 10, meal: blank}, 80, 1, 2, 1},
		{"R06 cap", fix{f: []int{R06}, cash: 40, meal: blank}, 125, 1, 2, 1},
		{"R07 same tag", fix{f: []int{R07}, meal: tags(4)}, 50, 1, 2, 1.5},
		{"R07 same number", fix{f: []int{R07}, meal: nums(33)}, 50, 2, 2, 4},
		{"R08 near miss rounds up", fix{heat: H, f: []int{R08}, meal: nums(21)}, 50, 1, 4, 1},
		{"R09 first hit x4", fix{heat: H, f: []int{R09}, meal: nums(20)}, 50, 1, 14, 1},
		{"R11 no send-backs left", fix{f: []int{R11}, sb: 0, meal: blank}, 50, 1, 2, 1.5},
		{"R11 idle with one left", fix{f: []int{R11}, sb: 1, meal: blank}, 50, 1, 2, 1},
		{"R12 five days", fix{f: []int{R12}, age: 5, meal: blank}, 50, 1, 2, 1.5},
		{"A01 first miss", fix{heat: H, f: []int{A01}, meal: nums(10)}, 50, 1, 8, 1},
		{"A02 no hits", fix{heat: H, f: []int{A02}, meal: blank}, 50, 1, 11, 1},
		{"A02 idle with a hit", fix{heat: H, f: []int{A02}, meal: nums(10)}, 50, 1, 4, 1},
		{"A03 doubles two", fix{f: []int{A03, C10, R04}, meal: tags(4)}, 98, 1, 2, 2.25},
		{"A04 every tag", fix{f: []int{A04, C10, C13}, meal: blank}, 110, 6, 2, 1},
		{"A05 repeats", fix{heat: H, f: []int{A05}, meal: nums(10, 10)}, 50, 2, 14, 1},
		{"A06 no pattern", fix{lv: map[int]int{ShortRun: 2}, f: []int{A06}, meal: blank}, 50, 8, 2, 1},
		{"A06 also lifts a meal with a weaker pattern", fix{lv: map[int]int{ShortRun: 2}, f: []int{A06}, meal: nums(5, 5)}, 50, 8, 2, 1},
		{"Broken mirror: a blank is not a different lucky number", fix{heat: H, f: []int{R01}, curse: BrokenMirror, meal: []Tile{c(10, Wealth), c(20, Misfortune), c(12, Wonder), c(26, Opportunity), c(33, Social)}}, 40, 1, 4, 1.2},
		{"Lucky Break", fix{heat: map[int]int{1: 1, 5: 1, 12: 1, 26: 1, 33: 1}, meal: blank}, 50, 1, 7, 2},
	} {
		r := x.f.score()
		if r.Base != x.b || r.Pattern != x.p || r.Ticket != x.tk || r.Final < x.final-1e-9 || r.Final > x.final+1e-9 {
			t.Errorf("%s: got %d x %d x %d x %v (%s), want %d x %d x %d x %v", x.name, r.Base, r.Pattern, r.Ticket, r.Final, PatName[r.Pat], x.b, x.p, x.tk, x.final)
		}
	}
}

func TestCurses(t *testing.T) {
	H := map[int]int{10: 2, 20: 5, 30: 4}
	m := []Tile{c(10, Wealth), c(20, Misfortune), c(30, Social), c(3, Wonder), c(4, Misfortune)}
	base := fix{heat: H, lv: map[int]int{Pair: 2}, meal: m}
	with := func(q int) fix { x := base; x.curse = q; return x }
	if r := with(Friday13).score(); r.Ticket != 8 || r.Hits != 2 {
		t.Errorf("Friday the 13th: ticket %d hits %d", r.Ticket, r.Hits)
	}
	if r := with(BrokenMirror).score(); r.Base != 30 || r.Ticket != 8 {
		t.Errorf("Broken mirror: base %d ticket %d", r.Base, r.Ticket)
	}
	if r := with(UnluckyStars).score(); r.Ticket != 2+1+3+2 {
		t.Errorf("Unlucky stars: ticket %d", r.Ticket)
	}
	p := base
	p.meal = []Tile{c(3, 0), c(3, 0), c(8, 0), c(15, 0), c(28, 0)}
	if r := p.score(); r.Pattern != 4 {
		t.Errorf("levelled pair scores %d", r.Pattern)
	}
	p.curse = BadKarma
	if r := p.score(); r.Pattern != 2 {
		t.Errorf("Bad karma pair scores %d", r.Pattern)
	}
}

func TestPatterns(t *testing.T) {
	for _, x := range []struct {
		n    []int
		want int
	}{
		{[]int{1, 5, 12, 26, 33}, Loose}, {[]int{5, 5, 12, 26, 33}, Pair}, {[]int{1, 5, 11, 25, 33}, Parity},
		{[]int{7, 8, 9, 26, 33}, ShortRun}, {[]int{1, 4, 6, 9, 12}, SameDozen}, {[]int{4, 9, 14, 19, 36}, Steady},
		{[]int{4, 9, 14, 19, 24}, Steady}, {[]int{5, 5, 12, 12, 33}, TwoPairs}, {[]int{7, 8, 9, 10, 33}, LongRun},
		{[]int{5, 5, 5, 12, 33}, Triple}, {[]int{7, 8, 9, 10, 11}, PerfectRun}, {[]int{5, 5, 5, 12, 12}, FullHouse},
		{[]int{5, 5, 5, 5, 12}, Four}, {[]int{5, 5, 5, 5, 5}, Five},
	} {
		m := []Tile{}
		for i, n := range x.n {
			m = append(m, c(n, i))
		}
		if r := (fix{meal: m}).score(); r.Pat != x.want {
			t.Errorf("%v scored %s, want %s", x.n, PatName[r.Pat], PatName[x.want])
		}
	}
	for p := 1; p < NP; p++ {
		if PatInc[p]*2 != PatVal[p] {
			t.Errorf("%s: a level must add half the printed value", PatName[p])
		}
	}
}

func TestBagAndTickets(t *testing.T) {
	var n [37]int
	var g [5]int
	for _, x := range FreshBag() {
		n[x.Num]++
		g[x.Tag]++
	}
	for i := 1; i <= 36; i++ {
		if n[i] != 2 {
			t.Fatalf("%d has %d copies", i, n[i])
		}
	}
	if g != [5]int{15, 15, 14, 14, 14} {
		t.Fatalf("tag totals %v", g)
	}
	r := rand.New(rand.NewSource(1))
	for i := 0; i < 3000; i++ {
		tk := MakeTicket(i%3, r)
		if len(tk) != 6 {
			t.Fatal("ticket size")
		}
		for j := range tk {
			if tk[j] < 1 || tk[j] > 36 || (j > 0 && tk[j] <= tk[j-1]) {
				t.Fatalf("bad ticket %v", tk)
			}
			if i%3 == 2 && j > 0 && tk[j]-tk[j-1] < 3 {
				t.Fatalf("scatter too close %v", tk)
			}
		}
	}
}
