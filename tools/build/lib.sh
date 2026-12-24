# shellcheck shell=bash disable=SC2034
# Shared by the scripts in this folder. Sourced, never run.
#
# Environment, all optional:
#   GODOT       the editor to use (default: the cached one from setup.sh, then `godot` on PATH)
#   TTC_CACHE   where setup.sh and sim_template.sh keep the editor, the engine source and the simulator template
#   TTC_GAME    the Godot project to build (default: game/ in this repository)

GODOT_VERSION=4.8-stable
TEAM_ID=ACPF4NWF99
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
BUILD=$ROOT/build
GAME=${TTC_GAME:-$ROOT/game}

if [ "$(uname -s)" = Darwin ]; then
	CACHE=${TTC_CACHE:-$HOME/Library/Caches/trust-the-cookie}
	CACHED_GODOT=$CACHE/Godot.app/Contents/MacOS/Godot
	TEMPLATES="$HOME/Library/Application Support/Godot/export_templates/${GODOT_VERSION/-/.}"
else
	CACHE=${TTC_CACHE:-${XDG_CACHE_HOME:-$HOME/.cache}/trust-the-cookie}
	CACHED_GODOT=$CACHE/godot
	TEMPLATES="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/${GODOT_VERSION/-/.}"
fi
SIM_TEMPLATE=$CACHE/ios-$GODOT_VERSION-arm64-simulator.zip

say() {
	printf '\033[1m%s\033[0m\n' "$*"
}

die() {
	printf '%s\n' "$*" >&2
	exit 1
}

# Prints the header comment of the running script.
usage() {
	sed -n '2,/^[^#]/s/^# \{0,1\}//p' "$0"
	exit "${1:-1}"
}

find_godot() {
	if [ -n "${GODOT:-}" ]; then
		[ -x "$GODOT" ] || die "GODOT is set to $GODOT, which cannot be run."
	elif [ -x "$CACHED_GODOT" ]; then
		GODOT=$CACHED_GODOT
	else
		GODOT=$(command -v godot) || die "Godot not found. Run tools/build/setup.sh, or set GODOT to the editor."
	fi
	case $("$GODOT" --version) in
		"${GODOT_VERSION/-/.}".*) ;;
		*) die "This project needs Godot $GODOT_VERSION, but $GODOT is $("$GODOT" --version). Run tools/build/setup.sh." ;;
	esac
}

# flavor <test|prod>: the two apps that live side by side. ICON_NAME is what a phone shows under the icon.
flavor() {
	case $1 in
		test) APP_NAME="Cookie Test" ICON_NAME="Cookie Test" SLUG=CookieTest BUNDLE_ID=com.callmegreg.trustthecookie.test PRESET_SUFFIX=" Test" ;;
		prod) APP_NAME="Trust the Cookie" ICON_NAME="Cookie" SLUG=TrustTheCookie BUNDLE_ID=com.callmegreg.trustthecookie PRESET_SUFFIX="" ;;
		*) die "Say test or prod, not '$1'." ;;
	esac
}

# quietly <log name> <command...>: keeps the output in build/logs and shows it only when the command fails.
quietly() {
	local name=$1 log=$BUILD/logs/$1.log
	shift
	mkdir -p "$BUILD/logs"
	if ! "$@" >"$log" 2>&1; then
		{ grep -iE 'error|failed' "$log" || cat "$log"; } | tail -n 25 | cut -c 1-300 >&2
		die "$name failed. Full log: $log"
	fi
}

# stage <name>: exports run on a copy of the project, so they never disturb an open editor and can fill in per-build
# values without leaving changes behind. On APFS the copy is a clone: instant and free.
stage() {
	if [ ! -d "$GAME/.godot/imported" ]; then
		say "Importing the project"
		quietly import "$GODOT" --headless --path "$GAME" --import
	fi
	STAGE=$BUILD/stage/$1
	rm -rf "$STAGE"
	mkdir -p "$BUILD/stage"
	cp -cRp "$GAME" "$STAGE" 2>/dev/null || cp -Rp "$GAME" "$STAGE"
}

# set_option <preset> <option> <value>: changes one export option in the staged copy.
set_option() {
	awk -v preset="name=\"$1\"" -v key="$2" -v value="$3" '
		function finish() { if (inside && !done) { print key "=" value; done = 1 } inside = 0 }
		/^\[/ { finish(); section = $0 }
		$0 == preset { target = section; sub(/\]$/, ".options]", target) }
		$0 == target && target != "" { inside = 1 }
		inside && index($0, key "=") == 1 { print key "=" value; done = 1; next }
		{ print }
		END { finish(); exit !done }
	' "$STAGE/export_presets.cfg" >"$STAGE/export_presets.new" || die "No preset named $1 in export_presets.cfg."
	mv "$STAGE/export_presets.new" "$STAGE/export_presets.cfg"
}

# export_game <debug|release> <preset> <output> [more Godot options]
export_game() {
	local mode=$1 preset=$2 output=$3 log=$BUILD/logs/export-$2.log
	shift 3
	mkdir -p "$(dirname "$output")"
	rm -rf "$output"
	say "Exporting $preset ($mode)"
	quietly "export-$preset" "$GODOT" --headless --path "$STAGE" "$@" "--export-$mode" "$preset" "$output"
	[ -e "$output" ] || die "Godot reported no error but did not write $output. Full log: $log"

	# Godot exports scripts it cannot parse without complaint; the result starts to an empty screen.
	if grep -A 1 '^SCRIPT ERROR:' "$log" >&2; then
		die "The game has script errors. Full log: $log"
	fi
	grep '^ERROR:' "$log" >&2 || true
}

# fetch <file> <directory>: downloads an official Godot release file and checks it against checksums.txt.
fetch() {
	local sum
	sum=$(grep "  $1\$" "$ROOT/tools/build/checksums.txt") || die "No checksum for $1 in tools/build/checksums.txt."
	mkdir -p "$2"
	say "Downloading $1"
	curl -fL --retry 3 --progress-bar -o "$2/$1" "https://github.com/godotengine/godot-builds/releases/download/$GODOT_VERSION/$1"
	(cd "$2" && printf '%s\n' "$sum" | shasum -a 512 -c - >/dev/null) || {
		rm -f "$2/$1"
		die "$1 does not match its checksum and was deleted."
	}
}
