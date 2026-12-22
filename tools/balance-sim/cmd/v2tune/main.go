// Finds daily targets that give the expert policy a chosen clear rate on every day.
package main

import (
	"flag"
	"fmt"
	"math"

	. "trustthecookie/v2"
)

var Want = [12]float64{0.995, 0.99, 0.965, 0.98, 0.975, 0.94, 0.965, 0.96, 0.91, 0.95, 0.94, 0.86}

func main() {
	n := flag.Int("n", 150, "runs per iteration")
	it := flag.Int("it", 8, "iterations")
	flag.Parse()
	ru := Std
	for k := 0; k < *it; k++ {
		s := Batch(&ru, Quick, *n, int64(1000*k+17), -1, nil, func(g *Run) { g.Immortal = true; g.R.House = false })
		var tot [12][]float64
		var clr, meals [12]float64
		for _, g := range s.Runs {
			for i, r := range g.Stat.Days {
				if r.Cleared {
					clr[i]++
				}
				meals[i] += float64(r.Meals)
				tot[i] = append(tot[i], r.PClear)
			}
		}
		fmt.Printf("iter %d targets %v\n   clear%%", k, ru.Targets)
		for i := range clr {
			fmt.Printf(" %5.1f", 100*clr[i]/float64(*n))
		}
		fmt.Print("\n   meals ")
		for i := range meals {
			fmt.Printf(" %5.2f", meals[i]/float64(*n))
		}
		fmt.Println()
		// logit step per day, damped
		for i := range clr {
			p := (clr[i] + 0.5) / (float64(*n) + 1)
			lg := func(x float64) float64 { return math.Log(x / (1 - x)) }
			step := 0.22 * (lg(p) - lg(Want[i]))
			if p > 0.995 && meals[i]/float64(*n) < 1.5 {
				step = 0.45
			}
			step = math.Max(-0.5, math.Min(0.6, step))
			ru.Targets[i] = int(float64(ru.Targets[i]) * math.Exp(step))
		}
	}
	fmt.Println("final", ru.Targets)
}
