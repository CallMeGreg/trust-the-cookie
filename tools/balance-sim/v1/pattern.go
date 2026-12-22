package v1

import "slices"

// SolvePattern returns the best achievable probability of finishing the day with any pattern in
// mask, using exact induction on number multisets (tags are irrelevant to patterns).
func SolvePattern(mask uint16) float64 {
	return SolveNums(func(b *Board) bool { return Eligible(b)&mask != 0 }, 2)
}

// SolveNums maximises P(good(final board)) over number-only play with the given rerolls.
func SolveNums(good func(b *Board) bool, rerolls int) float64 {
	memo := map[[5]int8][3]float32{}
	var rec func(b [5]int8, k int) [3]float32
	rec = func(b [5]int8, k int) (out [3]float32) {
		if v, ok := memo[b]; ok {
			return v
		}
		var cnt [37]int
		for i := 0; i < k; i++ {
			cnt[b[i]]++
		}
		type wv struct {
			v [3]float32
			w int
		}
		var next []wv
		n := 0
		for x := 1; x <= 36; x++ {
			w := 2 - cnt[x]
			if w <= 0 {
				continue
			}
			nb := b
			nb[k] = int8(x)
			for j := k; j > 0 && nb[j] < nb[j-1]; j-- {
				nb[j], nb[j-1] = nb[j-1], nb[j]
			}
			var v [3]float32
			if k == 4 {
				bd := Board{N: 5, Num: nb}
				if good(&bd) {
					v = [3]float32{1, 1, 1}
				}
			} else {
				v = rec(nb, k+1)
			}
			next = append(next, wv{v, w})
			n += w
		}
		floor := float32(-1)
		den := float64(n*(n-1)*(n-2)) / 6
		vals := make([]float32, 0, 72)
		for r := 0; r <= rerolls; r++ {
			vals = vals[:0]
			for _, x := range next {
				for j := 0; j < x.w; j++ {
					vals = append(vals, x.v[r])
				}
			}
			slices.Sort(vals)
			e := 0.0
			for i := 2; i < len(vals); i++ {
				v := vals[i]
				if v < floor {
					v = floor
				}
				e += float64(v) * float64(i*(i-1)/2)
			}
			floor = float32(e / den)
			out[r] = floor
		}
		memo[b] = out
		return
	}
	// board positions are sorted within the first k entries; unused entries stay 0 at the tail
	r := rec([5]int8{}, 0)
	return float64(r[rerolls])
}
