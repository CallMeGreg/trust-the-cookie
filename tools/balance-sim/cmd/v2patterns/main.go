// Odds of making each pattern in one meal when chasing it from the first plate, under v2 rules
// (three-cookie plates, To-Go Box carried in, up to sb send-backs for this meal).
package main

import (
	"flag"
	"fmt"
	"math/rand"
	"runtime"
	"sync"

	. "trustthecookie/v2"
)

func main() {
	n := flag.Int("n", 4000, "meals per pattern")
	flag.Parse()
	saveV, saveI := PatVal, PatInc
	for _, cfg := range []struct {
		name  string
		sb    int
		noBox bool
		extra int
	}{{"no box, no send-backs", 0, true, 0}, {"box + 1 send-back", 1, false, 0}, {"box + 1 send-back, 3 Double Ups in bag", 1, false, 3}} {
		fmt.Println("==", cfg.name)
		for goal := 1; goal < NP; goal++ {
			for i := range PatVal {
				PatVal[i], PatInc[i] = 1, 0
			}
			PatVal[goal] = 1000
			var wg sync.WaitGroup
			nw := runtime.NumCPU()
			hits := make([]int, nw)
			for w := 0; w < nw; w++ {
				wg.Add(1)
				go func(w int) {
					defer wg.Done()
					r := rand.New(rand.NewSource(int64(w)*991 + int64(goal)))
					for i := 0; i < *n/nw; i++ {
						b := Build{Bag: FreshBag(), SBMax: cfg.sb, Slots: 5, LastP: -1}
						for x := 0; x < cfg.extra; x++ {
							k := int8(5 + 11*x)
							b.Bag = append(b.Bag, Tile{Num: k, Tag: 0}, Tile{Num: k, Tag: 1})
						}
						e := &Env{B: &b, SB: cfg.sb, Prev: -1}
						e.Prep()
						r.Shuffle(len(b.Bag), func(i, j int) { b.Bag[i], b.Bag[j] = b.Bag[j], b.Bag[i] })
						s := &State{E: e, PlateN: 3, NoBox: cfg.noBox, Bag: b.Bag, U: Util{Target: 50000, Mu: 1, Sig: 1}}
						if x := PlayMeal(s, Planner{R1: 12, R2: 24, R3: 40}, r); x.Luck >= 50000 {
							hits[w]++
						}
					}
				}(w)
			}
			wg.Wait()
			t := 0
			for _, h := range hits {
				t += h
			}
			fmt.Printf("  %-16s %6.1f%%\n", PatName[goal], 100*float64(t)/float64(*n/nw*nw))
		}
	}
	PatVal, PatInc = saveV, saveI
}
