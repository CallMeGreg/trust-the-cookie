// How hard is each v0.1 pattern to make if you pursue it perfectly from pick one with two rerolls?
// Uses the day solver with a pseudo-score of 1 when the pattern is present.
package main

import (
	"fmt"

	. "trustthecookie/v1"
)

func main() {
	fmt.Println("pattern         +Base Mult  hitless-Luck  P(make it, dedicated pursuit)")
	pts := []struct{ b, m int }{{0, 1}, {15, 2}, {30, 3}, {40, 4}, {65, 5}, {100, 7}, {20, 3}, {40, 4}, {70, 6}, {25, 3}, {25, 3}, {55, 5}, {75, 6}}
	for p := 0; p < NumPatterns; p++ {
		pr := SolvePattern(1 << uint(p))
		fmt.Printf("%-14s  %4d  %3d   %6d        %6.2f%%\n", PatternName[p], pts[p].b, pts[p].m, (50+pts[p].b)*pts[p].m, 100*pr)
	}
	fmt.Printf("at least two distinct hits while ignoring patterns etc: see v1hits\n")
}
