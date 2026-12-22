#!/usr/bin/env bash
# Imports the project and runs the headless tests. Exits with an error when a test fails or the run ends without a verdict.
#
#   tools/build/test.sh [filter]     filter: part of "file:test", for example test_scoring or test_run.gd:test_box
#
# Needs only the editor (tools/build/setup.sh editor), no export templates and no display.
set -euo pipefail

# shellcheck source=tools/build/lib.sh
. "$(dirname "$0")/lib.sh"

[ $# -le 1 ] || usage
find_godot

say "Importing the project"
quietly import "$GODOT" --headless --path "$GAME" --import

say "Running the tests"
log=$BUILD/logs/test.log
# --quit-after: a runner that breaks before its own quit() would otherwise wait forever, and then leave with exit code 0.
"$GODOT" --headless --path "$GAME" --quit-after 20000 -s tests/run_tests.gd ${1:+-- "$1"} 2>&1 | tee "$log"
grep -Eq '^[1-9][0-9]* passed, 0 failed' "$log" || die "The tests did not finish."
