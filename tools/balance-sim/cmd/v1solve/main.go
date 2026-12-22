package main

import (
	"fmt"
	"time"

	. "trustthecookie/v1"
)

func main() {
	tick := map[string]uint64{
		"cluster 7-12":                MaskOf(7, 8, 9, 10, 11, 12),
		"GDD 7,8,9,12,24,36":          MaskOf(7, 8, 9, 12, 24, 36),
		"GDD AP 3,9,15,21,27,33":      MaskOf(3, 9, 15, 21, 27, 33),
		"GDD spread 2,11,18,23,30,35": MaskOf(2, 11, 18, 23, 30, 35),
	}
	order := []string{"cluster 7-12", "GDD 7,8,9,12,24,36", "GDD AP 3,9,15,21,27,33", "GDD spread 2,11,18,23,30,35"}
	t0 := time.Now()
	fmt.Println("== P(clear) with NO fortunes, near-optimal play, 2 rerolls ==")
	for _, k := range order {
		s := Solve(NewCtx(tick[k], nil), Targets[:6])
		fmt.Printf("%-30s", k)
		for t := 0; t < 6; t++ {
			fmt.Printf(" D%d %5.1f%%", t+1, 100*s.PClear(t))
		}
		fmt.Println()
	}
	fmt.Println(time.Since(t0))
}
