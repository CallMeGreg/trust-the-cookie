#!/usr/bin/env bash
# Builds the CookieHaptics iOS plugin into game/ios/plugins/cookie_haptics/ (device and simulator, both arm64).
#
#   tools/ios-haptics/build.sh
#
# The result is committed, so this is only needed after changing cookie_haptics.mm or moving to another Godot version.
# It compiles against the headers of the engine source, which tools/build/sim_template.sh downloads and configures.
# GODOT_SOURCE points it at another source tree.
#
# Debug and release differ because the engine's own objects are laid out differently in the two.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=tools/build/lib.sh
. "$here/../build/lib.sh"

source_dir=${GODOT_SOURCE:-$CACHE/godot-$GODOT_VERSION}
[ -f "$source_dir/core/version_generated.gen.h" ] ||
	die "No configured engine source in $source_dir. Run tools/build/sim_template.sh first."

out=$ROOT/game/ios/plugins/cookie_haptics
work=$BUILD/ios-haptics

# library <debug|release> <sdk> <minimum version flag>
library() {
	local dir=$work/$1/$2 defines=(-DNDEBUG -DIOS_ENABLED -DAPPLE_EMBEDDED_ENABLED -DUNIX_ENABLED -DTHREADS_ENABLED)
	[ "$1" = release ] || defines+=(-DDEBUG_ENABLED)
	mkdir -p "$dir"
	xcrun --sdk "$2" clang++ -c "$here/cookie_haptics.mm" -o "$dir/cookie_haptics.o" -arch arm64 "$3" \
		-std=gnu++17 -fobjc-arc -fno-exceptions -fvisibility=hidden -Os -Wall -Wno-ambiguous-macro \
		-I"$source_dir" -I"$source_dir/platform/ios" "${defines[@]}" \
		-ffile-prefix-map="$here/=" -ffile-prefix-map="$source_dir/="
	xcrun --sdk "$2" libtool -static -o "$dir/libcookie_haptics.a" "$dir/cookie_haptics.o"
}

export ZERO_AR_DATE=1 # with the prefix maps above: the same input gives the same bytes on any machine
rm -rf "$work"
for target in debug release; do
	library $target iphoneos -miphoneos-version-min=15.0
	library $target iphonesimulator -mios-simulator-version-min=15.0
	rm -rf "$out/cookie_haptics.$target.xcframework"
	quietly "haptics-$target" xcodebuild -create-xcframework \
		-library "$work/$target/iphoneos/libcookie_haptics.a" \
		-library "$work/$target/iphonesimulator/libcookie_haptics.a" \
		-output "$out/cookie_haptics.$target.xcframework"
done
rm -rf "$work"
du -sh "$out"/*.xcframework
