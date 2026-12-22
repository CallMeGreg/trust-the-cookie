// GDD v0.1 page 13 wireframe: Day 6, turn 4, target 1,700, board 7-8-19, Bad karma. Can it still be won?
package main

import (
	"fmt"

	. "trustthecookie/v1"
)

func main() {
	for _, curse := range []int{BadKarma, NoCurse} {
		c := NewCtx(MaskOf(7, 12, 19, 24, 30, 36), []int{C08, R01, C12})
		c.Curse = curse
		c.Refresh()
		best := 0
		var bx, by, bp int
		for x := 0; x < 72; x++ {
			for y := 0; y < 72; y++ {
				if x == y {
					continue
				}
				for ts := 0; ts < 1; ts++ {
					var b Board
					b.Add(7, Wealth)
					b.Add(8, Social)
					b.Add(19, Social)
					b.Add(TileNum(x), TileTag(x))
					b.Add(TileNum(y), TileTag(y))
					cnt := map[int8]int{}
					ok := true
					for _, n := range b.Num {
						cnt[n]++
						if cnt[n] > 2 {
							ok = false
						}
					}
					if !ok {
						continue
					}
					for un := 0; un <= 1; un++ {
						if l, p := c.Score(&b, un); l > best {
							best, bx, by, bp = l, int(TileNum(x)), int(TileNum(y)), p
						}
					}
				}
			}
		}
		fmt.Printf("%s: best possible finish %d (take %d then %d, %s) vs target 1700\n", CurseName[curse], best, bx, by, PatternName[bp])
	}
}
