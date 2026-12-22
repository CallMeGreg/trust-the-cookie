// Re-check of the ceiling with every charm in play (two per day) and a much deeper search.
package main

import (
	"fmt"
	"math/bits"
	"math/rand"
	"runtime"
	"sync"

	. "trustthecookie/v1"
)

const (
	none = iota
	jade
	penny
	shoe
	wish
	thread
	cat
	nCharm
)

type ch struct{ t, i, p int }
type cand struct {
	id [5]int
	tk [6]int
	un int
	c  [2]ch
}

func eval(c *Ctx, k *cand) int {
	var b Board
	for i := 0; i < 5; i++ {
		b.Add(TileNum(k.id[i]), TileTag(k.id[i]))
	}
	for _, x := range k.c {
		switch x.t {
		case jade:
			b.XM += 2
		case penny:
			b.XB += 15
		case shoe:
			n := int(b.Num[x.i]) + 1 - 2*(x.p&1)
			if n >= 1 && n <= 36 {
				b.Num[x.i] = int8(n)
			}
		case wish: // copy a number from an earlier slot (already on the board)
			if x.i > 0 {
				b.Num[x.i] = b.Num[x.p%x.i]
			}
		case thread:
			b.Tag[x.i] = int8(x.p % 5)
		case cat:
			b.Tag[x.i] = Misfortune
			b.XB += 10
		}
	}
	c.Ticket = 0
	for _, n := range k.tk {
		c.Ticket |= 1 << uint(n)
	}
	c.Yday = 0
	for i := 0; i < 5; i++ {
		c.Yday |= 1 << uint(b.Num[i])
	}
	v, _ := c.Score(&b, k.un)
	return v
}

func climb(c *Ctx, r *rand.Rand, restarts int, charms bool) int {
	best := 0
	for s := 0; s < restarts; s++ {
		var k cand
		copy(k.id[:], r.Perm(72)[:5])
		q := r.Perm(36)
		for i := range k.tk {
			k.tk[i] = q[i] + 1
		}
		k.un = r.Intn(3)
		if s%3 == 0 {
			st := 1 + r.Intn(6)
			a := 1 + r.Intn(36-5*st)
			for i := range k.tk {
				k.tk[i] = a + i*st
			}
			for i := range k.id {
				k.id[i] = (k.tk[i]-1)*2 + r.Intn(2)
			}
		} else if s%3 == 1 {
			a, b := r.Intn(36), r.Intn(36)
			if a != b {
				k.id = [5]int{a * 2, b * 2, b*2 + 1, r.Intn(72), a*2 + 1}
				k.tk[0], k.tk[1] = a+1, b+1
			}
		}
		if charms {
			for i := range k.c {
				k.c[i] = ch{r.Intn(nCharm), r.Intn(5), r.Intn(20)}
			}
		}
		valid := func(t *cand) bool {
			for i := 0; i < 5; i++ {
				for j := 0; j < i; j++ {
					if t.id[i] == t.id[j] {
						return false
					}
				}
			}
			for i := 0; i < 6; i++ {
				for j := 0; j < i; j++ {
					if t.tk[i] == t.tk[j] {
						return false
					}
				}
			}
			return true
		}
		if !valid(&k) {
			continue
		}
		cur := eval(c, &k)
		for stale := 0; stale < 400; {
			t := k
			for reps := 1 + r.Intn(2); reps > 0; reps-- {
				m := r.Intn(10)
				if charms {
					m = r.Intn(13)
				}
				switch {
				case m < 4:
					t.id[r.Intn(5)] = r.Intn(72)
				case m < 6:
					i, j := r.Intn(5), r.Intn(5)
					t.id[i], t.id[j] = t.id[j], t.id[i]
				case m < 8:
					t.tk[r.Intn(6)] = 1 + r.Intn(36)
				case m < 9:
					t.id[r.Intn(5)] = (t.tk[r.Intn(6)]-1)*2 + r.Intn(2)
				case m < 10:
					t.un = r.Intn(3)
				default:
					t.c[r.Intn(2)] = ch{r.Intn(nCharm), r.Intn(5), r.Intn(20)}
				}
			}
			if !valid(&t) {
				continue
			}
			v := eval(c, &t)
			if v > cur {
				stale = 0
			} else {
				stale++
			}
			if v >= cur {
				cur, k = v, t
			}
		}
		if cur > best {
			best = cur
		}
	}
	return best
}

func main() {
	var builds [][]int
	for m := uint32(0); m < 1<<30; m++ {
		if bits.OnesCount32(m) == 5 {
			var s []int
			for x := m; x != 0; x &= x - 1 {
				s = append(s, bits.TrailingZeros32(x))
			}
			builds = append(builds, s)
		}
	}
	a := make([]int, len(builds))
	b := make([]int, len(builds))
	var wg sync.WaitGroup
	nw := runtime.NumCPU()
	for w := 0; w < nw; w++ {
		wg.Add(1)
		go func(w int) {
			defer wg.Done()
			r := rand.New(rand.NewSource(int64(w) + 777))
			for i := w; i < len(builds); i += nw {
				c := NewCtx(0, builds[i])
				c.DawnCash, c.R12 = 30, 50
				a[i] = climb(c, r, 60, false)
				b[i] = climb(c, r, 60, true)
				if b[i] < a[i] {
					b[i] = a[i]
				}
			}
		}(w)
	}
	wg.Wait()
	for d, t := range Targets {
		n, m := 0, 0
		for i := range a {
			if a[i] >= t {
				n++
			}
			if b[i] >= t {
				m++
			}
		}
		fmt.Printf("day %2d %6d  no charms %6d (%.2f%%)   best two charms %6d (%.2f%%)\n", d+1, t, n, 100*float64(n)/float64(len(a)), m, 100*float64(m)/float64(len(a)))
	}
	arch := []struct {
		name string
		core []int
	}{
		{"Numerologist", []int{C12, C08}},
		{"Pattern purist", []int{R02, C07, R01}},
		{"The contrarian", []int{A02, A06}},
		{"Bad luck engine", []int{C10, R03, A04}},
		{"The miser", []int{R06, R10, C11}},
		{"Double take", []int{C06, R07, A05}},
		{"GDD Example C", []int{R01, R02, C04, C08}},
	}
	for _, x := range arch {
		ba, bb := 0, 0
		for i, bl := range builds {
			ok := true
			for _, f := range x.core {
				h := false
				for _, g := range bl {
					h = h || g == f
				}
				ok = ok && h
			}
			if ok {
				if a[i] > ba {
					ba = a[i]
				}
				if b[i] > bb {
					bb = b[i]
				}
			}
		}
		fmt.Printf("%-16s best fillers, no charms %6d   best fillers + best two charms %6d\n", x.name, ba, bb)
	}
}
