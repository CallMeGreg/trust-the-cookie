#!/usr/bin/env bash
# Imports the project and tests it without a display: the rules, then the interface played with real input events. Exits with
# an error when something fails or a run ends without a verdict.
#
#   tools/build/test.sh              everything, about a minute
#   tools/build/test.sh <filter>     only rules tests whose "file:test" contains it, for example test_run.gd:test_box
#
# Needs only the editor (tools/build/setup.sh editor), no export templates.
set -euo pipefail

# shellcheck source=tools/build/lib.sh
. "$(dirname "$0")/lib.sh"

[ $# -le 1 ] || usage
find_godot

say "Importing the project"
quietly import "$GODOT" --headless --path "$GAME" --import

# run <verdict> <Godot arguments...>: shows what the run prints and expects its last word to match the verdict.
# --quit-after: a script that breaks before its own quit() would otherwise wait forever, and then leave with exit code 0.
run() {
	local verdict=$1 log=$BUILD/logs/test.log
	shift
	"$GODOT" --headless --path "$GAME" "$@" 2>&1 | tee "$log"
	grep -Eq "$verdict" "$log" || die "The tests failed or did not finish."
	! grep -q 'SCRIPT ERROR' "$log" || die "A script is broken, see above."
}

say "Testing the rules"
run '^[1-9][0-9]* passed, 0 failed' --quit-after 20000 -s tests/run_tests.gd ${1:+-- "$1"}
[ $# -eq 0 ] || exit 0

say "Testing quick and awkward fingers"
run '^drills: [1-9][0-9]* passed, 0 failed' --quit-after 60000 --fixed-fps 60 res://tests/ui_drills.tscn -- --no-save

say "Playing"
run '^ui bot: ok' --quit-after 200000 --fixed-fps 60 res://tests/ui_bot.tscn -- --no-save --runs=4 --easy
run '^ui bot: ok' --quit-after 200000 --fixed-fps 60 res://tests/ui_bot.tscn -- --no-save --runs=2 --easy --wide --pad
# --easy also fills the wallet. A bot that spends all it has finds dead ends, here on the smallest screen with the largest text.
run '^ui bot: ok' --quit-after 200000 --fixed-fps 60 res://tests/ui_bot.tscn -- --no-save --runs=6 --spend --steps=700 --size=750x1334 --text=2
