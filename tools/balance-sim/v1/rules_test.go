package v1

import "testing"

func board(nums []int, tags []int) *Board {
	b := &Board{}
	for i, n := range nums {
		b.Add(int8(n), int8(tags[i]))
	}
	return b
}

// Every worked example printed in GDD v0.1, plus its wireframe.
func TestGDDExamples(t *testing.T) {
	T := MaskOf(7, 12, 19, 24, 30, 36)
	tg := []int{0, 1, 2, 3, 0}
	cases := []struct {
		name   string
		ticket uint64
		f      []int
		nums   []int
		want   int
		pat    int
	}{
		{"A/9", T, nil, []int{7, 8, 19, 24, 9}, 630, ShortRun},
		{"A/19", T, nil, []int{7, 8, 19, 24, 19}, 650, Pair},
		{"A/12", T, nil, []int{7, 8, 19, 24, 12}, 450, Loose},
		{"A/12 good company", T, []int{R01}, []int{7, 8, 19, 24, 12}, 900, Loose},
		{"B/9", T, nil, []int{5, 6, 7, 8, 9}, 960, PerfectRun},
		{"B/12", T, nil, []int{5, 6, 7, 8, 12}, 720, LongRun},
		{"C", MaskOf(3, 9, 15, 21, 27, 33), []int{R01, R02, C04, C08}, []int{3, 9, 15, 21, 27}, 9240, SteadySteps},
		{"wireframe", T, []int{C08, R01, C12}, []int{7, 8, 19}, 210, Loose},
	}
	for _, c := range cases {
		got, p := NewCtx(c.ticket, c.f).Score(board(c.nums, tg), 1)
		if got != c.want || p != c.pat {
			t.Errorf("%s: got %d (%s) want %d (%s)", c.name, got, PatternName[p], c.want, PatternName[c.pat])
		}
	}
}

func TestBagMakeup(t *testing.T) {
	var nums [37]int
	var tags [5]int
	for i := 0; i < 72; i++ {
		nums[TileNum(i)]++
		tags[TileTag(i)]++
	}
	for n := 1; n <= 36; n++ {
		if nums[n] != 2 {
			t.Fatalf("number %d has %d copies", n, nums[n])
		}
	}
	if tags != [5]int{15, 15, 14, 14, 14} {
		t.Fatalf("tags %v", tags)
	}
}
