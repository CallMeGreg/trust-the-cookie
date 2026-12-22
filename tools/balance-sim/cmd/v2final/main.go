// Headline v2 numbers, written as JSON for the charts and tables in the documents.
package main

import (
	"encoding/json"
	"flag"
	"math"
	"os"
	"sort"

	. "trustthecookie/v2"
)

type out struct {
	Name     string
	Runs     int
	Win      float64
	Survival []float64
	Clear    []float64
	House    []float64
	Meals    []float64
	Over     []float64
	Heat     []float64
	Meal     []float64
	Picks    float64
	FullPick float64
	Patterns map[string]float64
	Presence map[string]float64
	Breaks   float64
	Spent    float64
	Bought   float64
	Orders   [4]float64
	Restocks float64
}

func main() {
	n := flag.Int("n", 1000, "expert runs; casual runs four times as many")
	flag.Parse()
	var res []out
	for i, p := range []Player{Quick, Newbie} {
		k := *n
		if i == 1 {
			k *= 4
		}
		r := Std
		s := Batch(&r, p, k, 90210+int64(i), -1, nil, nil)
		o := out{Name: p.Name, Runs: k, Win: s.WinRate(), Patterns: map[string]float64{}, Presence: map[string]float64{}}
		sv := s.Survival()
		o.Survival = sv[1:]
		cnt := make([]float64, 12)
		o.Clear, o.House, o.Meals, o.Over, o.Heat, o.Meal = make([]float64, 12), make([]float64, 12), make([]float64, 12), make([]float64, 12), make([]float64, 12), make([]float64, 12)
		var over [12][]float64
		wins, tp, full := 0.0, 0.0, 0.0
		for j, g := range s.Runs {
			pk := 0.0
			for d, x := range g.Stat.Days {
				cnt[d]++
				if x.Cleared {
					o.Clear[d]++
					over[d] = append(over[d], float64(x.Total)/float64(x.Target))
				}
				if x.House {
					o.House[d]++
				}
				o.Meals[d] += float64(x.Meals)
				o.Heat[d] += float64(x.Heat)
				pk += float64(x.Picks)
			}
			o.Picks += pk
			if len(g.Stat.Days) == 12 {
				full++
				o.FullPick += pk
			}
			for q, c := range g.Stat.Pats {
				o.Patterns[PatName[q]] += float64(c)
				tp += float64(c)
			}
			o.Breaks += float64(g.Stat.Breaks)
			o.Spent += float64(g.Stat.Spent)
			o.Bought += float64(g.Stat.Bought)
			o.Restocks += float64(g.Stat.Restocks)
			for q := range o.Orders {
				o.Orders[q] += float64(g.Stat.Orders[q])
			}
			if s.Won[j] {
				wins++
				for _, f := range g.B.F {
					o.Presence[FName[f]]++
				}
			}
		}
		for d := range cnt {
			c := math.Max(cnt[d], 1)
			o.Clear[d] /= c
			o.House[d] /= c
			o.Meals[d] /= c
			o.Heat[d] /= c
			sort.Float64s(over[d])
			if len(over[d]) > 0 {
				o.Over[d] = over[d][len(over[d])/2]
			}
		}
		N := float64(k)
		o.Picks /= N
		o.FullPick /= math.Max(full, 1)
		o.Breaks /= N
		o.Spent /= N
		o.Bought /= N
		o.Restocks /= N
		for q := range o.Orders {
			o.Orders[q] /= N
		}
		for q := range o.Patterns {
			o.Patterns[q] /= tp
		}
		for q := range o.Presence {
			o.Presence[q] /= wins
		}
		res = append(res, o)
	}
	e := json.NewEncoder(os.Stdout)
	e.SetIndent("", " ")
	e.Encode(res)
}
