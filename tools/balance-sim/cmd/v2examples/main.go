// Exact numbers for the worked examples, wireframes and mockups in the v2 documents.
package main

import (
	"fmt"
	"math"
	"math/rand"

	. "trustthecookie/v2"
)

func t(n int, tag int) Tile { return Tile{Num: int8(n), Tag: int8(tag)} }

func show(name string, e *Env, m Meal) Result {
	r := e.Score(&m)
	fmt.Printf("  %-34s Base %d x Pattern %d x Ticket %d x %.2f = %d   [%s, hits %d, break %v]\n", name, r.Base, r.Pattern, r.Ticket, r.Final, r.Luck, PatName[r.Pat], r.Hits, r.Break)
	return r
}

func odds(k, n int) float64 {
	if n-k < 3 {
		return 1
	}
	a, b := float64(n-k), float64(n)
	return 1 - a*(a-1)*(a-2)/(b*(b-1)*(b-2))
}

func main() {
	// ---------- HERO: Day 10, Lunch, plate 4 ----------
	b := Build{Bag: FreshBag(), SBMax: 3, Slots: 5, LastP: ShortRun, Cash: 4}
	for n, h := range map[int]int8{7: 7, 8: 5, 9: 3, 22: 4, 23: 7, 24: 6} {
		b.Heat[n] = h
	}
	b.Lv[ShortRun], b.Lv[Pair], b.Lv[SameDozen] = 5, 2, 1
	b.F = []int{C12, C08, C02, R01}
	e := &Env{B: &b, SB: 2, Prev: ShortRun, DawnCash: 4}
	e.Prep()
	var bf Meal
	for _, x := range []Tile{t(9, Wonder), t(26, Social), t(7, Wonder), t(26, Misfortune), t(12, Wealth)} {
		bf.Add(x)
	}
	fmt.Println("HERO day 11 target 100000")
	br := show("Breakfast 9 26 7 26 12", e, bf)
	var m Meal
	for _, x := range []Tile{t(7, Wealth), t(8, Wealth), t(24, Social)} {
		m.Add(x)
	}
	show("Lunch so far 7 8 24", e, m)
	plate := []Tile{t(6, Opportunity), t(23, Wealth), t(31, Social)}
	box := t(22, Wonder)
	for _, p := range append(plate, box) {
		x := m
		x.Add(p)
		show(fmt.Sprintf("crack %d %s", p.Num, TagName[p.Tag]), e, x)
	}
	a := m
	a.Add(plate[0])
	a.Add(box)
	show("A: 6 now, box 22 last", e, a)
	c := m
	c.Add(plate[1])
	c.Add(box)
	rc := show("B: 23 now, box 22 last", e, c)
	c2 := m
	c2.Add(plate[1])
	show("B after plate 4", e, c2)
	fmt.Printf("  breakfast %d + line B %d = %d (target 100000), line A total %d\n", br.Luck, rc.Luck, br.Luck+rc.Luck, br.Luck+func() int { x := e.Score(&a); return x.Luck }())
	// ---- plate 5 odds without the box: what if the box were empty? ----
	bag := []Tile{}
	used := map[Tile]int{}
	for _, x := range []Tile{t(9, Wonder), t(26, Social), t(7, Wonder), t(26, Misfortune), t(12, Wealth), t(7, Wealth), t(8, Wealth), t(24, Social), plate[0], plate[1], plate[2], box} {
		used[x]++
	}
	r := rand.New(rand.NewSource(10))
	for _, x := range b.Bag {
		if used[x] > 0 {
			used[x]--
			continue
		}
		bag = append(bag, x)
	}
	r.Shuffle(len(bag), func(i, j int) { bag[i], bag[j] = bag[j], bag[i] })
	// cleared away at breakfast and lunch so far: 5 plates x 2 + 3 plates x 2, less the boxed cookie, plus one send-back
	cleared := 5*2 + 3*2 - 1 + 3
	bag = bag[cleared:]
	need := 100000 - br.Luck
	outs := 0
	for _, x := range bag {
		y := c2
		y.Add(x)
		if e.Score(&y).Luck >= need {
			outs++
		}
	}
	fmt.Printf("  bag now %d cookies; need %d; outs from the bag after cracking 23: %d (a fresh plate clears %.0f%%)\n", len(bag), need, outs, 100*odds(outs, len(bag)))

	// ---------- ODDS: Day 8, Dinner, last plate ----------
	o := Build{Bag: FreshBag(), SBMax: 3, Slots: 5, LastP: Steady, Cash: 6}
	for n, h := range map[int]int8{4: 3, 9: 5, 14: 4, 19: 6, 24: 5, 29: 4} {
		o.Heat[n] = h
	}
	o.Lv[Steady], o.Lv[Pair], o.Lv[Parity] = 4, 1, 1
	o.F = []int{R02, C10, C13}
	eo := &Env{B: &o, SB: 1, Prev: Steady, DawnCash: 6}
	eo.Prep()
	fmt.Println("ODDS day 8 target 30000; ticket 4 9 14 19 24 29")
	var om Meal
	for _, x := range []Tile{t(19, Misfortune), t(30, Misfortune), t(14, Wonder), t(3, Social)} {
		om.Add(x)
	}
	show("Dinner so far 19 30 14 3", eo, om)
	for _, p := range []Tile{t(26, Social), t(17, Opportunity), t(34, Wealth), t(1, Wonder)} {
		x := om
		x.Add(p)
		show(fmt.Sprintf("last cookie %d %s", p.Num, TagName[p.Tag]), eo, x)
	}
	for _, sd := range []int64{1, 2, 3, 4, 5, 6} {
		rr := rand.New(rand.NewSource(sd))
		left := []Tile{}
		skip := map[Tile]int{t(19, Misfortune): 1, t(30, Misfortune): 1, t(14, Wonder): 1, t(3, Social): 1, t(26, Social): 1, t(17, Opportunity): 1, t(34, Wealth): 1, t(1, Wonder): 1}
		for _, x := range o.Bag {
			if skip[x] > 0 {
				skip[x]--
				continue
			}
			left = append(left, x)
		}
		rr.Shuffle(len(left), func(i, j int) { left[i], left[j] = left[j], left[i] })
		if sd == 1 {
			cnt := map[int]int{}
			tg := map[string]int{}
			for _, x := range left[:21] {
				cnt[int(x.Num)]++
				tg[TagName[x.Tag]]++
			}
			fmt.Println("  BAG LEFT", cnt, tg)
		}
		left = left[:21] // 72 - 45 drawn on fifteen plates - 6 on two send-backs
		for _, need := range []int{8650} {
			k := 0
			var list []int8
			for _, x := range left {
				y := om
				y.Add(x)
				if eo.Score(&y).Luck >= need {
					k++
					list = append(list, x.Num)
				}
			}
			fmt.Printf("  seed %d need %d: %d outs of %d left %v -> fresh plate clears %.0f%%\n", sd, need, k, len(left), list, 100*odds(k, len(left)))
		}
	}

	// ---------- CONTRARIAN, day 11 ----------
	g := Build{Bag: FreshBag(), SBMax: 3, Slots: 5, LastP: Pair, Cash: 3}
	for n, h := range map[int]int8{2: 5, 11: 4, 18: 6, 23: 7, 30: 4, 35: 5} {
		g.Heat[n] = h
	}
	g.Lv[ShortRun], g.Lv[Pair], g.Lv[Steady] = 3, 2, 3
	g.F = []int{C05, C09, A02, A06}
	e2 := &Env{B: &g, SB: 3, Prev: Pair, DawnCash: 3}
	e2.Prep()
	fmt.Println("CONTRARIAN day 11 target 100000; ticket 2 11 18 23 30 35")
	var q Meal
	for _, x := range []Tile{t(4, Social), t(13, Misfortune), t(20, Opportunity), t(25, Social), t(36, Wonder)} {
		q.Add(x)
	}
	show("4 13 20 25 36: nothing at all", e2, q)
	g2 := g
	g2.F = []int{C05, C09}
	e3 := &Env{B: &g2, SB: 3, Prev: Pair, DawnCash: 3}
	e3.Prep()
	show("same meal without the Ancients", e3, q)

	// ---------- FIRST MEAL, day 1 ----------
	f := Build{Bag: FreshBag(), SBMax: 3, Slots: 5, LastP: -1, Cash: 5}
	for _, n := range []int{7, 8, 9, 22, 23, 24} {
		f.Heat[n] = 1
	}
	f.F = []int{C06}
	e4 := &Env{B: &f, SB: 3, Prev: -1, DawnCash: 5}
	e4.Prep()
	fmt.Println("DAY 1 target 800; ticket 7 8 9 22 23 24; A familiar face")
	var d Meal
	for _, x := range []Tile{t(7, Wonder), t(16, Social), t(8, Wealth), t(30, Misfortune)} {
		d.Add(x)
	}
	show("7 16 8 30", e4, d)
	for _, p := range []Tile{t(9, Wonder), t(30, Opportunity), t(23, Wealth), t(14, Wealth)} {
		x := d
		x.Add(p)
		show(fmt.Sprintf("last cookie %d", p.Num), e4, x)
	}
	// chance to clear day 1 etc.
	_ = math.Pi
}
