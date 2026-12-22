// Starting perks: find one that brings each ticket shape level.
package main

import (
	"flag"
	"fmt"

	. "trustthecookie/v2"
)

func main() {
	n := flag.Int("n", 600, "runs")
	flag.Parse()
	for _, c := range []struct {
		k int
		p string
	}{{0, ""}, {1, ""}, {2, "$4"}} {
		r := Std
		r.Perk[c.k] = c.p
		e := Batch(&r, Quick, *n, 51000, c.k, nil, nil).WinRate()
		w := Batch(&r, Newbie, *n*4, 52000, c.k, nil, nil).WinRate()
		fmt.Printf("%-10s perk %-8q expert %.1f%%  casual %.1f%%\n", []string{"Neighbors", "Ladder", "Scatter"}[c.k], c.p, 100*e, 100*w)
	}
}
