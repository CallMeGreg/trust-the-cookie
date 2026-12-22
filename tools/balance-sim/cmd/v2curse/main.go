// Bite of every curse: clear rate and Luck on a cursed day versus the same day uncursed.
package main

import (
	"flag"
	"fmt"
	"math"

	. "trustthecookie/v2"
)

func main() {
	n := flag.Int("n", 120, "runs")
	flag.Parse()
	run := func(c int, day int) (clr, luck, meals float64) {
		s := Batch(&Std, Quick, *n, 4242, -1, nil, func(g *Run) {
			g.Immortal = true
			for d := range g.Curses {
				g.Curses[d] = 0
			}
			g.Curses[day] = c
		})
		k := 0.0
		for _, g := range s.Runs {
			r := g.Stat.Days[day-1]
			if r.Cleared {
				clr++
			}
			meals += float64(r.Meals)
			for _, m := range g.Stat.Meals {
				if m.Day == day {
					luck += math.Log(float64(m.Luck) + 1)
					k++
				}
			}
		}
		N := float64(*n)
		return 100 * clr / N, math.Exp(luck / k), meals / N
	}
	for _, day := range []int{6, 9} {
		c0, l0, m0 := run(0, day)
		fmt.Printf("day %d uncursed: clear %.0f%% meals %.2f typical meal %.0f\n", day, c0, m0, l0)
		for c := Friday13; c <= SmallPlates; c++ {
			c1, l1, m1 := run(c, day)
			fmt.Printf("   %-20s clear %3.0f%%  meals %.2f  Luck per meal %+4.0f%%\n", CurseName[c], c1, m1, 100*(l1/l0-1))
		}
	}
	c0, l0, m0 := run(0, 12)
	fmt.Printf("day 12 uncursed: clear %.0f%% meals %.2f typical meal %.0f\n", c0, m0, l0)
	for c := LastWord; c <= UnluckyStars; c++ {
		c1, l1, m1 := run(c, 12)
		fmt.Printf("   %-20s clear %3.0f%%  meals %.2f  Luck per meal %+4.0f%%\n", CurseName[c], c1, m1, 100*(l1/l0-1))
	}
}
