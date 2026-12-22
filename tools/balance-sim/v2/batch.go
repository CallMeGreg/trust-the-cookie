package v2

import (
	"runtime"
	"sync"
)

type Player struct {
	Name  string
	Pol   Policy
	Smart bool
	Noise float64
	N     int
}

var Expert = Player{"expert", Planner{7, 12, 24}, true, 0, 32}
var Quick = Player{"expert-lite", Planner{4, 7, 14}, true, 0, 20}
var Newbie = Player{"casual", Casual{}, false, 0.35, 8}
var CasualPicksSmartShop = Player{"casual picks, expert shop", Casual{}, true, 0, 24}
var ExpertPicksCasualShop = Player{"expert picks, casual shop", Planner{7, 12, 24}, false, 0.35, 8}

type Summary struct {
	Runs    []*Run
	Won     []bool
	Reached []int
}

// Batch plays n seeded runs in parallel. kind -1 cycles through the three ticket shapes.
func Batch(ru *Rules, p Player, n int, seed int64, kind int, bias Bias, mod func(*Run)) *Summary {
	s := &Summary{Runs: make([]*Run, n), Won: make([]bool, n), Reached: make([]int, n)}
	var wg sync.WaitGroup
	ch := make(chan int)
	for w := 0; w < runtime.NumCPU(); w++ {
		wg.Add(1)
		go func() {
			defer wg.Done()
			for i := range ch {
				k := kind
				if k < 0 {
					k = i % 3
				}
				g := NewRun(ru, seed+int64(i)*7919, p.Pol, p.Smart, k)
				g.Noise, g.N, g.Bias = p.Noise, p.N, bias
				if mod != nil {
					mod(g)
				}
				s.Won[i], s.Reached[i] = g.Play()
				s.Runs[i] = g
			}
		}()
	}
	for i := 0; i < n; i++ {
		ch <- i
	}
	close(ch)
	wg.Wait()
	return s
}

func (s *Summary) WinRate() float64 {
	w := 0
	for _, x := range s.Won {
		if x {
			w++
		}
	}
	return float64(w) / float64(len(s.Won))
}

// Survival[d] is the share of runs still alive after day d (1..12).
func (s *Summary) Survival() (o [13]float64) {
	for d := 1; d <= 12; d++ {
		c := 0
		for _, r := range s.Reached {
			if r > d {
				c++
			}
		}
		o[d] = float64(c) / float64(len(s.Reached))
	}
	o[0] = 1
	return
}
