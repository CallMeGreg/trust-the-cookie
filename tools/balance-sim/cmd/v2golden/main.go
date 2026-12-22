// Golden data for the Godot port: random scoring cases and full runs, replayed by game/tests.
package main

import (
	"bufio"
	"encoding/json"
	"flag"
	"math"
	"math/rand"
	"os"
	"path/filepath"

	. "trustthecookie/v2"
)

type caseRow struct {
	Heat   [][2]int `json:"heat"`
	Lv     []int    `json:"lv"`
	F      []int    `json:"f"`
	Off    []int    `json:"off"`
	Age    int      `json:"age"`
	Curse  int      `json:"curse"`
	SB     int      `json:"sb"`
	Prev   int      `json:"prev"`
	XBase  int      `json:"xbase"`
	Jade   int      `json:"jade"`
	Cash   int      `json:"cash"`
	Meal   [][2]int `json:"meal"`
	Expect []int    `json:"want"` // luck, pattern id, base, pattern, ticket, hits, distinct, lucky break
	Final  float64  `json:"final"`
}

func lucky(r *rand.Rand, tk []int) int { return tk[r.Intn(len(tk))] }

func scoreCase(r *rand.Rand) caseRow {
	b := Build{Bag: FreshBag(), SBMax: 3, Slots: 5}
	tk := MakeTicket(r.Intn(4), r)
	c := caseRow{Age: r.Intn(12), Curse: r.Intn(NCurse), SB: r.Intn(4), Prev: r.Intn(NP+1) - 1, Cash: r.Intn(41)}
	for _, n := range tk {
		h := 1 + r.Intn(1+r.Intn(14))
		b.Heat[n] = int8(h)
		c.Heat = append(c.Heat, [2]int{n, h})
	}
	for p := 1; p < NP; p++ {
		if r.Intn(3) == 0 {
			b.Lv[p] = r.Intn(8)
		}
	}
	c.Lv = b.Lv[:]
	b.F = r.Perm(NF)[:r.Intn(6)]
	c.F = append([]int{}, b.F...)
	b.Age[R12] = c.Age
	e := Env{B: &b, Curse: c.Curse, SB: c.SB, Prev: c.Prev, DawnCash: c.Cash, XMul: 1}
	c.Off = []int{}
	for _, f := range b.F {
		if r.Intn(6) == 0 {
			e.Off |= 1 << uint(f)
			c.Off = append(c.Off, f)
		}
	}
	c.XBase = []int{0, 0, 0, 20, 25, 45}[r.Intn(6)]
	e.XBase = c.XBase
	c.Jade = []int{0, 0, 0, 1, 2}[r.Intn(5)]
	for i := 0; i < c.Jade; i++ {
		e.XMul *= 1.5
	}
	e.Prep()
	var m Meal
	n := 5
	if r.Intn(5) == 0 {
		n = 1 + r.Intn(5)
	}
	style := r.Intn(6)
	step := 1 + r.Intn(4)
	for i := 0; i < n; i++ {
		v := 1 + r.Intn(36)
		switch {
		case style == 0 || style < 4 && r.Intn(2) == 0:
			v = lucky(r, tk)
		case style == 1 && i > 0:
			v = int(m.T[i-1].Num) + step
		case style == 2 && i > 0:
			v = int(m.T[r.Intn(i)].Num)
		case style == 4:
			v = 1 + 2*r.Intn(18)
		}
		if v > 36 {
			v -= 36
		}
		t := r.Intn(5)
		if r.Intn(3) == 0 && i > 0 {
			t = int(m.T[r.Intn(i)].Tag)
		}
		m.Add(Tile{Num: int8(v), Tag: int8(t)})
		c.Meal = append(c.Meal, [2]int{v, t})
	}
	x := e.Score(&m)
	brk := 0
	if x.Break {
		brk = 1
	}
	c.Expect = []int{x.Luck, x.Pat, x.Base, x.Pattern, x.Ticket, x.Hits, x.Distinct, brk}
	c.Final = math.Round(x.Final*1e9) / 1e9
	return c
}

type snapshot struct {
	Cash   int      `json:"cash"`
	Heat   [][2]int `json:"heat"`
	Lv     []int    `json:"lv"`
	F      []int    `json:"f"`
	Ages   []int    `json:"ages"`
	Bag    [][2]int `json:"bag"`
	Box    []int    `json:"box"`
	Last   int      `json:"last"`
	Saved  bool     `json:"saved"`
	Jade   int      `json:"jade"`
	Clover int      `json:"clover"`
}

func snap(g *Run) snapshot {
	s := snapshot{Cash: g.B.Cash, Last: g.B.LastP, Saved: g.Saved, Jade: g.Jade, Clover: g.Clover, Box: []int{}, F: []int{}, Ages: []int{}}
	for n := 1; n <= 36; n++ {
		if g.B.Heat[n] > 0 {
			s.Heat = append(s.Heat, [2]int{n, int(g.B.Heat[n])})
		}
	}
	s.Lv = append(s.Lv, g.B.Lv[:]...)
	for _, f := range g.B.F {
		s.F = append(s.F, f)
		s.Ages = append(s.Ages, g.B.Age[f])
	}
	for _, t := range g.B.Bag {
		s.Bag = append(s.Bag, [2]int{int(t.Num), int(t.Tag)})
	}
	if g.HasBox {
		s.Box = []int{int(g.Box.Num), int(g.Box.Tag)}
	}
	return s
}

// plateRow is one plate as dealt and what the bot did with it. C is the option cracked (3 is the box, -1 a send-back),
// K the option kept.
type plateRow struct {
	Meal  int      `json:"m"`
	Tiles [][2]int `json:"t"`
	SB    int      `json:"sb"`
	Jade  bool     `json:"jade,omitempty"`
	Off   []int    `json:"off,omitempty"`
	C     int      `json:"c"`
	K     int      `json:"k"`
}

type dayRow struct {
	Day    int        `json:"day"`
	Curse  int        `json:"curse"`
	Before snapshot   `json:"before"`
	Plates []plateRow `json:"plates"`
	After  snapshot   `json:"after"`
	Lucks  []int      `json:"lucks"`
	Total  int        `json:"total"`
	Clear  bool       `json:"clear"`
	House  bool       `json:"house"`
}

type recorder struct {
	inner Policy
	rows  *[]plateRow
	meal  int
	last  int
}

func (p *recorder) Act(s *State, r *rand.Rand) Action {
	if s.M.N < p.last {
		p.meal++
	}
	p.last = s.M.N
	row := plateRow{Meal: p.meal, SB: s.E.SB, Jade: s.E.XMul > 1, C: -1, K: -1}
	for _, t := range s.Plate {
		row.Tiles = append(row.Tiles, [2]int{int(t.Num), int(t.Tag)})
	}
	for f := 0; f < NF; f++ {
		if s.E.Off>>uint(f)&1 == 1 {
			row.Off = append(row.Off, f)
		}
	}
	a := p.inner.Act(s, r)
	n := len(s.Plate)
	opts := n
	if s.HasBox {
		opts++
	}
	slot := func(i int) int {
		if i == n {
			return 3
		}
		return i
	}
	if !(a.SendBack && s.E.SB > 0 && len(s.Bag) >= s.PlateN) {
		if a.C >= opts {
			a.C = 0
		}
		row.C = slot(a.C)
		if a.K >= 0 && a.K != a.C && a.K < opts {
			row.K = slot(a.K)
		}
	}
	*p.rows = append(*p.rows, row)
	return a
}

func trace(p Player, seed int64, kind int) []dayRow {
	g := NewRun(&Std, seed, p.Pol, p.Smart, kind)
	g.Noise, g.N = p.Noise, p.N
	rec := &recorder{inner: p.Pol, last: -1}
	g.Pol = rec
	var out []dayRow
	g.Hook = func(g *Run, stage string) {
		if stage == "dawn" {
			out = append(out, dayRow{Day: g.Day, Curse: g.Curses[g.Day], Before: snap(g)})
			rec.rows, rec.meal, rec.last = &out[len(out)-1].Plates, 0, -1
			return
		}
		d := &out[len(out)-1]
		st := g.Stat.Days[len(g.Stat.Days)-1]
		d.After, d.Total, d.Clear, d.House = snap(g), st.Total, st.Cleared, st.House
		for _, m := range g.Stat.Meals {
			if m.Day == g.Day {
				d.Lucks = append(d.Lucks, m.Luck)
			}
		}
	}
	g.Play()
	return out
}

func lines(path string, n int, row func(i int) any) {
	f, err := os.Create(path)
	if err != nil {
		panic(err)
	}
	defer f.Close()
	w := bufio.NewWriter(f)
	defer w.Flush()
	for i := 0; i < n; i++ {
		b, err := json.Marshal(row(i))
		if err != nil {
			panic(err)
		}
		w.Write(b)
		w.WriteByte('\n')
	}
}

func main() {
	out := flag.String("out", "../../game/tests/golden", "output folder")
	cases := flag.Int("cases", 4000, "scoring cases")
	casual := flag.Int("casual", 40, "casual runs")
	expert := flag.Int("expert", 10, "expert runs")
	flag.Parse()
	r := rand.New(rand.NewSource(20261222))
	lines(filepath.Join(*out, "scores.jsonl"), *cases, func(int) any { return scoreCase(r) })
	lines(filepath.Join(*out, "runs.jsonl"), *casual+*expert, func(i int) any {
		if i < *casual {
			return trace(Newbie, 9000+int64(i)*7919, i%3)
		}
		return trace(Quick, 9000+int64(i)*7919, i%3)
	})
}
