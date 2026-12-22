// Oracle bound: hand the player the best five fortunes that exist (free, from dawn), a strong ticket,
// $30 in the bank, maxed counters and a favourable yesterday, then play near-optimally. The winning
// build for each late day is then replayed live, with the real depleting bag, to get honest odds.
package main

import (
	"fmt"
	"math/bits"
	"math/rand"
	"runtime"
	"sort"
	"sync"
	"time"

	. "trustthecookie/v1"
)

type sol struct {
	b []int
	t uint64
	p float64
}

func mk(b []int, tk uint64) *Ctx {
	c := NewCtx(tk, b)
	c.DawnCash, c.R12 = 30, 50
	n := 0
	for m := tk; m != 0 && n < 5; m &= m - 1 {
		c.Yday |= 1 << uint(bits.TrailingZeros64(m))
		n++
	}
	return c
}
func names(b []int) (s string) {
	for _, f := range b {
		s += " " + FortuneName[f][:3]
	}
	return
}
func nums(t uint64) (s string) {
	for m := t; m != 0; m &= m - 1 {
		s += fmt.Sprint(" ", bits.TrailingZeros64(m))
	}
	return
}

func main() {
	t0 := time.Now()
	r := rand.New(rand.NewSource(8))
	var best [5]sol
	seen := map[string]bool{}
	solves := 0
	try := func(b []int, t uint64) {
		s := append([]int{}, b...)
		sort.Ints(s)
		k := fmt.Sprint(s, t)
		if seen[k] {
			return
		}
		seen[k] = true
		solves++
		x := Solve(mk(b, t), Targets[7:12])
		for d := range best {
			if p := x.PClear(d); p > best[d].p {
				best[d] = sol{append([]int{}, b...), t, p}
			}
		}
	}
	tA, tB, tC := MaskOf(8, 13, 14, 15, 23, 24), MaskOf(5, 10, 15, 20, 25, 30), MaskOf(3, 9, 15, 21, 27, 33)
	for _, b := range [][]int{{R01, R03, R05, A06, R11}, {R01, C07, R05, A06, R11}, {R01, R03, R05, C08, R11}, {R03, R11, C08, C07, C05}, {R03, R11, R05, C08, C07}, {R01, R05, R11, C08, C07}, {R01, R02, C04, C08, R11}} {
		for _, t := range []uint64{tA, tB, tC} {
			try(b, t)
		}
	}
	pool := []int{C03, C05, C07, C08, C10, R01, R03, R05, R06, R11, R12, A01, A05, A06}
	for _, d := range []int{4, 3, 2, 1, 0} {
		cur := best[d]
		for _, slot := range r.Perm(5) {
			for _, f := range pool {
				b := append([]int{}, cur.b...)
				dup := false
				for _, g := range b {
					dup = dup || g == f
				}
				if !dup {
					b[slot] = f
					try(b, cur.t)
				}
			}
			cur = best[d]
		}
		fmt.Printf("day %2d pass done: %d solves %s, best so far", d+8, solves, time.Since(t0).Round(time.Second))
		for i := range best {
			fmt.Printf("  D%d %.1f%%", i+8, 100*best[i].p)
		}
		fmt.Println()
	}
	prod := 1.0
	for d := range best {
		x := best[d]
		s := Solve(mk(x.b, x.t), []int{Targets[7+d]})
		n := 40000
		var wg sync.WaitGroup
		nw := runtime.NumCPU()
		w := make([]int, nw)
		for i := 0; i < nw; i++ {
			wg.Add(1)
			go func(i int) {
				defer wg.Done()
				rr := rand.New(rand.NewSource(int64(i) + 1))
				for j := 0; j < n/nw; j++ {
					if l, _ := Play(s.Ctx, s.Planner(0), rr); l >= Targets[7+d] {
						w[i]++
					}
				}
			}(i)
		}
		wg.Wait()
		t := 0
		for _, v := range w {
			t += v
		}
		live := float64(t) / float64(n/nw*nw)
		prod *= live
		fmt.Printf("day %2d target %6d: table %.2f%%  LIVE %.2f%%  build%s  ticket%s\n", d+8, Targets[7+d], 100*x.p, 100*live, names(x.b), nums(x.t))
	}
	fmt.Printf("Clearing days 8-12 with a different ideal free build every day: %.4f%%\n", 100*prod)
	s := Solve(mk([]int{R01, R02, C04, C08}, tC), Targets[:])
	fmt.Print("GDD Example C build on its own ticket: ")
	for d := range Targets {
		fmt.Printf(" D%d %.1f%%", d+1, 100*s.PClear(d))
	}
	fmt.Println()
}
