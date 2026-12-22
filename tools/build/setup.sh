#!/usr/bin/env bash
# Prepares a fresh machine: downloads the Godot editor and the export templates and checks both against checksums.txt.
#
#   tools/build/setup.sh           editor (70 MB) and export templates (1.3 GB, 2.1 GB unpacked)
#   tools/build/setup.sh editor    only the editor, which is all the tests need
#
# What is already there is left alone. Needs curl and unzip; works on macOS and on x86-64 Linux.
set -euo pipefail

# shellcheck source=tools/build/lib.sh
. "$(dirname "$0")/lib.sh"

case ${1:-all} in
	all | editor) ;;
	*) usage ;;
esac

downloads=$CACHE/downloads

if [ ! -x "$CACHED_GODOT" ]; then
	case $(uname -s)-$(uname -m) in
		Darwin-arm64) file=Godot_v${GODOT_VERSION}_macos.arm64.zip ;;
		Darwin-x86_64) file=Godot_v${GODOT_VERSION}_macos.x86_64.zip ;;
		Linux-x86_64) file=Godot_v${GODOT_VERSION}_linux.x86_64.zip ;;
		*) die "No editor download is set up for $(uname -sm). Install Godot $GODOT_VERSION and set GODOT." ;;
	esac
	fetch "$file" "$downloads"
	unzip -q -o "$downloads/$file" -d "$CACHE"
	if [ -f "$CACHE/${file%.zip}" ]; then
		mv "$CACHE/${file%.zip}" "$CACHED_GODOT"
	fi
	rm "$downloads/$file"
fi
unset GODOT
find_godot
say "Editor: $GODOT ($("$GODOT" --version))"

if [ "${1:-all}" = all ]; then
	if [ "$(cat "$TEMPLATES/version.txt" 2>/dev/null)" != "${GODOT_VERSION/-/.}" ]; then
		file=Godot_v${GODOT_VERSION}_export_templates.tpz
		fetch "$file" "$downloads"
		mkdir -p "$TEMPLATES"
		unzip -q -o -j "$downloads/$file" -d "$TEMPLATES"
		rm "$downloads/$file"
	fi
	say "Export templates: $TEMPLATES"
fi
rmdir "$downloads" 2>/dev/null || true
