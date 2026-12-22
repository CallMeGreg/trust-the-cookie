// Fortune power and curse bite in v0.1 under mean-maximising near-optimal play.
package main

import (
	"fmt"
	"sort"

	. "trustthecookie/v1"
)

func main() {
	tks := []uint64{MaskOf(7, 12, 19, 24, 30, 36), MaskOf(3, 9, 15, 21, 27, 33), MaskOf(7, 8, 9, 12, 24, 36)}
	mean := func(b []int, curse int, mod func(*Ctx)) float64 {
		t := 0.0
		for _, tk := range tks {
			c := NewCtx(tk, b)
			c.DawnCash, c.R12 = 8, 15
			c.Yday = MaskOf(7, 12, 9, 21, 24)
			c.Curse = curse
			c.Refresh()
			if mod != nil {
				mod(c)
			}
			t += SolveMean(c)
		}
		return t / float64(len(tks))
	}
	base := mean([]int{C08}, 0, nil)
	base7 := mean([]int{C07}, 0, nil)
	type row struct {
		f int
		u float64
	}
	var rows []row
	for f := 0; f < NumFortunes; f++ {
		if f == R10 {
			continue
		}
		var u float64
		if f == C08 {
			u = mean([]int{C07, C08}, 0, nil)/base7 - 1
		} else {
			u = mean([]int{C08, f}, 0, nil)/base - 1
		}
		rows = append(rows, row{f, u})
	}
	fmt.Printf("baseline {C08} mean Luck %.0f\n", base)
	for _, tier := range []struct {
		n      string
		lo, hi int
	}{{"Common", C01, C12}, {"Rare", R01, R12}, {"Ancient", A01, A06}} {
		var t []row
		for _, r := range rows {
			if r.f >= tier.lo && r.f <= tier.hi {
				t = append(t, r)
			}
		}
		sort.Slice(t, func(i, j int) bool { return t[i].u > t[j].u })
		fmt.Println(tier.n)
		for _, r := range t {
			fmt.Printf("  %+6.1f%%  %s\n", 100*r.u, FortuneName[r.f])
		}
	}
	b := []int{C08, C07, R03, C10}
	b0 := mean(b, 0, nil)
	fmt.Printf("\nCurse bite on a typical mid-run build (C08,C07,R03,C10; tickets without 13), mean Luck %.0f\n", b0)
	for q := 1; q < NumCurses; q++ {
		m := mean(b, q, nil)
		fmt.Printf("  %+6.1f%%  %s\n", 100*(m/b0-1), CurseName[q])
	}
	// Empty promises, played by someone who drags their worst fortune to slot one
	worst := 0.0
	for i := range b {
		o := append([]int{b[i]}, append(append([]int{}, b[:i]...), b[i+1:]...)...)
		if m := mean(o, EmptyPromises, nil); m > worst {
			worst = m
		}
	}
	fmt.Printf("  %+6.1f%%  Finale: Empty promises after a free drag-reorder\n", 100*(worst/b0-1))
	junk := append([]int{A04}, b...)
	fmt.Printf("  %+6.1f%%  Finale: Empty promises with any filler fortune parked in slot one\n", 100*(mean(junk, EmptyPromises, nil)/mean(b, 0, nil)-1))
	t13 := MaskOf(7, 13, 19, 24, 30, 36)
	c0 := NewCtx(t13, b)
	a := SolveMean(c0)
	c1 := NewCtx(t13, b)
	c1.Curse = Friday13
	c1.Refresh()
	fmt.Printf("  %+6.1f%%  Friday the 13th when 13 IS on the ticket (1 run in 6)\n", 100*(SolveMean(c1)/a-1))
}
