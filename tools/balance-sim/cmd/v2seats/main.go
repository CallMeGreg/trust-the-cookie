// Win rates on each difficulty seat; every seat keeps the rules of the ones before it.
package main

import (
	"flag"
	"fmt"

	. "trustthecookie/v2"
)

func Seat(k int) Rules {
	r := Std
	if k >= 2 {
		r.House = false
	}
	if k >= 3 {
		for i := range r.Targets {
			r.Targets[i] = r.Targets[i] * 5 / 4
		}
	}
	if k >= 4 {
		r.SendBacks = 2
	}
	if k >= 5 {
		r.CurseOK = r.Major
		r.AllMajor = true
	}
	return r
}

func main() {
	n := flag.Int("n", 400, "expert runs")
	flag.Parse()
	for k := 1; k <= 5; k++ {
		r := Seat(k)
		e := Batch(&r, Quick, *n, 7000, -1, nil, nil)
		c := Batch(&r, Newbie, *n*4, 7001, -1, nil, nil)
		fmt.Printf("seat %d: expert %.0f%%  casual %.1f%%\n", k, 100*e.WinRate(), 100*c.WinRate())
	}
	r := Std
	for _, p := range []Player{CasualPicksSmartShop, ExpertPicksCasualShop} {
		s := Batch(&r, p, *n, 7002, -1, nil, nil)
		fmt.Printf("%s: %.0f%%\n", p.Name, 100*s.WinRate())
	}
	nb := Std
	nb.NoBox = true
	fmt.Printf("expert without the To-Go Box: %.0f%%\n", 100*Batch(&nb, Quick, *n, 7003, -1, nil, nil).WinRate())
	rd := Player{Name: "random taps", Pol: RandomPlay{}, Noise: 5, N: 4}
	sv := Batch(&r, rd, *n*4, 7004, -1, nil, nil).Survival()
	fmt.Printf("random tapping: survives day 1 %.0f%%, day 3 %.0f%%, day 6 %.1f%%\n", 100*sv[1], 100*sv[3], 100*sv[6])
}
