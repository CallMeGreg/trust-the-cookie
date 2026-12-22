// Marginal power of every v2 fortune in early, mid and late builds (hindsight-optimal meals).
package main

import (
	"flag"
	"fmt"
	"math"
	"math/rand"
	"sort"
	"sync"

	. "trustthecookie/v2"
)

type ctx struct {
	heat int // extra heat to spread
	lv   int // pattern levels to spread
	f    int // other fortunes
	cash int
	age  int
}

var stages = map[string]ctx{"early": {0, 0, 0, 5, 1}, "mid": {13, 5, 2, 6, 3}, "late": {27, 10, 4, 8, 6}}

func main() {
	reps := flag.Int("reps", 60, "random builds per stage")
	flag.Parse()
	names := []string{"early", "mid", "late"}
	up := map[string][]float64{}
	var mu sync.Mutex
	var wg sync.WaitGroup
	for _, st := range names {
		c := stages[st]
		up[st] = make([]float64, NF)
		cnt := make([]float64, NF)
		for rep := 0; rep < *reps; rep++ {
			wg.Add(1)
			go func(rep int, st string) {
				defer wg.Done()
				r := rand.New(rand.NewSource(int64(rep)*37 + 5))
				b := Build{Bag: FreshBag(), SBMax: 3, Slots: 5, Cash: c.cash, LastP: Pair}
				tk := MakeTicket(rep%3, r)
				for _, n := range tk {
					b.Heat[n] = 1
				}
				for i := 0; i < c.heat; i++ {
					b.Heat[tk[r.Intn(6)]]++
				}
				mainP := []int{Pair, ShortRun, Parity, Steady, SameDozen}[r.Intn(5)]
				b.LastP = mainP
				for i := 0; i < c.lv; i++ {
					if i%3 < 2 {
						b.Lv[mainP]++
					} else {
						b.Lv[[]int{Pair, ShortRun, Parity, Steady, SameDozen, TwoPairs, LongRun}[r.Intn(7)]]++
					}
				}
				for len(b.F) < c.f {
					f := r.Intn(R01)
					if len(b.F) >= 2 {
						f = R01 + r.Intn(12)
					}
					ok := true
					for _, g := range b.F {
						ok = ok && g != f
					}
					if ok {
						b.F = append(b.F, f)
					}
				}
				seed := uint64(r.Int63())
				for f := 0; f < NF; f++ {
					has := false
					for _, g := range b.F {
						has = has || g == f
					}
					if has {
						continue
					}
					b.Age[f] = 0
					sb := 1
					if f == R11 {
						sb = 0
					}
					m0, _ := Est(&b, 0, sb, 120, seed, b.Cash, 1)
					b.F = append(b.F, f)
					if f == R12 {
						b.Age[f] = c.age
					}
					if f == A03 { // the player drags the best target into slot one
						bestv := -1.0
						for i := 0; i < len(b.F)-1 || i == 0; i++ {
							b.F[0], b.F[i] = b.F[i], b.F[0]
							m, _ := Est(&b, 0, sb, 120, seed, b.Cash, 1)
							bestv = math.Max(bestv, m)
							b.F[0], b.F[i] = b.F[i], b.F[0]
						}
						mu.Lock()
						up[st][f] += bestv - m0
						cnt[f]++
						mu.Unlock()
						b.F = b.F[:len(b.F)-1]
						continue
					}
					m1, _ := Est(&b, 0, sb, 120, seed, b.Cash, 1)
					b.F = b.F[:len(b.F)-1]
					mu.Lock()
					up[st][f] += m1 - m0
					cnt[f]++
					mu.Unlock()
				}
			}(rep, st)
		}
		wg.Wait()
		for f := range up[st] {
			up[st][f] /= math.Max(cnt[f], 1)
		}
	}
	for t, tn := range []string{"Common", "Rare", "Ancient"} {
		var id []int
		for f := 0; f < NF; f++ {
			if Rarity(f) == t {
				id = append(id, f)
			}
		}
		sort.Slice(id, func(i, j int) bool { return up["mid"][id[i]] > up["mid"][id[j]] })
		fmt.Printf("%-34s early    mid   late\n", tn)
		for _, f := range id {
			fmt.Printf("  %-32s", FName[f])
			for _, st := range names {
				fmt.Printf(" %+5.0f%%", 100*(math.Exp(up[st][f])-1))
			}
			fmt.Println()
		}
	}
}
