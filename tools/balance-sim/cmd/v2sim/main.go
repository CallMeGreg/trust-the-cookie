package main

import (
	"flag"
	"fmt"
	"math"
	"sort"
	"time"

	. "trustthecookie/v2"
)

func report(ru *Rules, p Player, n int, seed int64, kind int) *Summary {
	t0 := time.Now()
	s := Batch(ru, p, n, seed, kind, nil, nil)
	sv := s.Survival()
	fmt.Printf("\n### %s: %d runs, win rate %.1f%% (%s)\n", p.Name, n, 100*s.WinRate(), time.Since(t0).Round(time.Second))
	fmt.Print("day     ")
	for d := 1; d <= 12; d++ {
		fmt.Printf("%7d", d)
	}
	fmt.Print("\nalive%  ")
	for d := 1; d <= 12; d++ {
		fmt.Printf("%7.1f", 100*sv[d])
	}
	type agg struct{ n, clr, meals, sb, cash, heat, over, mu, house float64 }
	var a [13]agg
	picks, runs := 0.0, 0.0
	var pats, pc [NP]float64
	tp := 0.0
	for _, g := range s.Runs {
		runs++
		for i, r := range g.Stat.Days {
			x := &a[i+1]
			x.n++
			if r.Cleared {
				x.clr++
				x.over += math.Log(float64(r.Total) / float64(r.Target))
			}
			if r.House {
				x.house++
			}
			x.meals += float64(r.Meals)
			x.sb += float64(r.SB)
			x.cash += float64(r.Cash)
			x.heat += float64(r.Heat)
			x.mu += r.Mu
			picks += float64(r.Picks)
		}
		for i := range pats {
			pats[i] += float64(g.Stat.Pats[i])
			pc[i] += float64(g.Stat.PatClear[i])
			tp += float64(g.Stat.Pats[i])
		}
	}
	line := func(name string, f func(x *agg) float64) {
		fmt.Printf("\n%-8s", name)
		for d := 1; d <= 12; d++ {
			if a[d].n == 0 {
				fmt.Printf("%7s", "-")
				continue
			}
			fmt.Printf("%7.2f", f(&a[d]))
		}
	}
	line("clear%", func(x *agg) float64 { return 100 * x.clr / x.n })
	line("house%", func(x *agg) float64 { return 100 * x.house / x.n })
	line("meals", func(x *agg) float64 { return x.meals / x.n })
	line("sb used", func(x *agg) float64 { return x.sb / x.n })
	line("cash", func(x *agg) float64 { return x.cash / x.n })
	line("heat", func(x *agg) float64 { return x.heat / x.n })
	line("overshoot", func(x *agg) float64 { return math.Exp(x.over / math.Max(1, x.clr)) })
	line("exp meal", func(x *agg) float64 { return math.Exp(x.mu / x.n) })
	fmt.Print("\ntarget  ")
	for d := 0; d < 12; d++ {
		fmt.Printf("%7d", ru.Targets[d])
	}
	fmt.Printf("\npicks/run %.0f\npattern share of settlements:", picks/runs)
	for i := range pats {
		fmt.Printf(" %s %.1f%%", PatName[i], 100*pats[i]/tp)
	}
	wc := 0.0
	cnt := make([]float64, NF)
	for i, g := range s.Runs {
		if s.Won[i] {
			wc++
			for _, f := range g.B.F {
				cnt[f]++
			}
		}
	}
	if wc > 0 {
		id := make([]int, NF)
		for i := range id {
			id[i] = i
		}
		sort.Slice(id, func(x, y int) bool { return cnt[id[x]] > cnt[id[y]] })
		fmt.Print("\nfortunes in winning builds:")
		for _, f := range id {
			fmt.Printf(" %s %.0f%%", FName[f][:3], 100*cnt[f]/wc)
		}
	}
	var or [4]float64
	b, rs, br, sp := 0.0, 0.0, 0.0, 0.0
	for _, g := range s.Runs {
		for i := range or {
			or[i] += float64(g.Stat.Orders[i])
		}
		b += float64(g.Stat.Bought)
		rs += float64(g.Stat.Restocks)
		br += float64(g.Stat.Breaks)
		sp += float64(g.Stat.Spent)
	}
	fmt.Printf("\nper run: fortunes bought %.1f, orders spicy %.1f double %.1f 86 %.1f sub %.1f, restocks %.1f, lucky breaks %.2f, spent $%.0f\n", b/runs, or[0]/runs, or[1]/runs, or[2]/runs, or[3]/runs, rs/runs, br/runs, sp/runs)
	return s
}

func main() {
	n := flag.Int("n", 200, "runs")
	kind := flag.Int("ticket", -1, "ticket kind")
	who := flag.String("who", "all", "expert|casual|all")
	flag.Parse()
	ru := Std
	if *who == "all" || *who == "expert" {
		report(&ru, Quick, *n, 1, *kind)
	}
	if *who == "all" || *who == "casual" {
		report(&ru, Newbie, *n*4, 2, *kind)
	}
}
