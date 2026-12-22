// Can each named build win when a player leans towards it? Same expert bot, small shopping bias.
package main

import (
	"flag"
	"fmt"

	. "trustthecookie/v2"
)

type arch struct {
	name string
	kind int
	f    []int
}

var Archs = []arch{
	{"Numerologist", 0, []int{C12, R05, R01, C08, R12}},
	{"The metronome", 1, []int{R02, R05, C13, C04}},
	{"The contrarian", 2, []int{A02, A06, C05, C09, C10}},
	{"Bad luck engine", -1, []int{C10, R03, A04, C01}},
	{"The miser", -1, []int{R06, R10, C02, R12}},
	{"Double take", -1, []int{C06, R07, A05, R09}},
	{"Social butterfly", -1, []int{C09, C01, A04, R07}},
	{"The early bird", -1, []int{R09, A01, C08, R01}},
}

func main() {
	n := flag.Int("n", 120, "runs per build")
	bias := flag.Float64("bias", 0.25, "log-value bias")
	flag.Parse()
	base := Batch(&Std, Quick, *n, 900, -1, nil, nil)
	fmt.Printf("%-20s win %.0f%%\n", "no preference", 100*base.WinRate())
	for k := 0; k < 3; k++ {
		s := Batch(&Std, Quick, *n, 901, k, nil, nil)
		fmt.Printf("ticket %-13s win %.0f%%\n", []string{"Neighbors", "Ladder", "Scatter"}[k], 100*s.WinRate())
	}
	for _, a := range Archs {
		b := Bias{}
		for _, f := range a.f {
			b[f] = *bias
		}
		s := Batch(&Std, Quick, *n, 900, a.kind, b, nil)
		// how many of the build's pieces did winners end with?
		c, w := 0, 0
		for i, g := range s.Runs {
			if s.Won[i] {
				w++
				for _, f := range g.B.F {
					for _, x := range a.f {
						if f == x {
							c++
						}
					}
				}
			}
		}
		fmt.Printf("%-20s win %.0f%%   core pieces in winning builds %.1f of 5 slots\n", a.name, 100*s.WinRate(), float64(c)/float64(max(1, w)))
	}
}
