# Balance simulator

A headless version of the Trust the Cookie rules, used to test v0.1 and tune v2. Every balance number in the
design documents comes from here.

- `v1/` implements the v0.1 rules as written, with a near-exact day solver.
- `v2/` implements the v2 rules, two bots (expert and casual), the shop and full runs.
- `v2/rules_test.go` pins every fortune, curse, pattern and worked example in the v2 document. Port these
  first when moving the scoring engine to Godot.

Needs Go 1.21 or later.

```sh
go test ./...
go run ./cmd/v2sim -n 200      # play full runs with both bots and print a day-by-day table
go run ./cmd/v2tune            # find daily targets for the clear rates set in cmd/v2tune
```

To change the game, edit the effect sizes in `K` (`v2/rules.go`) or the targets, prices and odds in `Std`
(`v2/run.go`), then run the tests, `v2tune` and `v2sim`.

## Which command backs which claim

| Command | Used for |
|---|---|
| `v1ceiling` | Best possible Luck for all 142,506 v0.1 builds (about 4 minutes) |
| `v1oracle` | Odds of Days 8 to 12 with an ideal free build |
| `v1patterns`, `v2patterns` | Chance of making each pattern |
| `v1power`, `v2power` | How much each fortune adds; v0.1 curse effects |
| `v1solve` | Starting tickets with no fortunes |
| `v1decide` | Days already won or lost before the last pick |
| `v1runs` | Full v0.1 runs with shopping |
| `v1_assemble.py` | Chance of finding a planned v0.1 build in the shop (`python3 v1_assemble.py`) |
| `v1wire` | The v0.1 wireframe cannot be won |
| `fair` | How often a one-line rule picks well, both versions at equal difficulty |
| `v2final` | Survival curves, fortune presence, meals and Heat |
| `v2seats`, `v2arch`, `v2perk`, `v2curse` | Difficulty seats, named builds, ticket shapes, curses |
| `decisions` | How often the box is used and the last pick passes on Luck |
| `v2examples` | Exact numbers in the worked examples and screens |

The bots are stand-ins for people. Six of the eight charms are not modeled yet.
