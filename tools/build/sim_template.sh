#!/usr/bin/env bash
# Builds the iOS export template that runs in the simulator on Apple Silicon.
#
#   tools/build/sim_template.sh
#
# The simulator half of the official template only holds Intel code, which current simulator runtimes cannot run. This
# compiles that half for arm64 from the official source and puts it into a copy of the official template; everything for
# real devices stays byte for byte the official one. Takes about 5 minutes and 1.2 GB in the cache folder, once per Godot
# version. ios.sh runs it when it is needed.
#
# Only the debug library is replaced, and modules a 2D game does not use are left out, so a simulator build is for looking
# at layouts, not for measuring speed. Needs Xcode and python3.
set -euo pipefail

# shellcheck source=tools/build/lib.sh
. "$(dirname "$0")/lib.sh"

[ "$(uname -s)" = Darwin ] || die "The simulator template can only be built on a Mac."
[ -f "$TEMPLATES/ios.zip" ] || die "Export templates are missing. Run tools/build/setup.sh first."

source_dir=$CACHE/godot-$GODOT_VERSION
if [ ! -f "$source_dir/SConstruct" ]; then
	fetch "godot-$GODOT_VERSION.tar.xz" "$CACHE"
	tar -xf "$CACHE/godot-$GODOT_VERSION.tar.xz" -C "$CACHE"
	rm "$CACHE/godot-$GODOT_VERSION.tar.xz"
fi

scons=$CACHE/venv/bin/scons
if [ ! -x "$scons" ]; then
	python3 -m venv "$CACHE/venv"
	"$CACHE/venv/bin/pip" install --quiet --disable-pip-version-check scons==4.11.1
fi

# The simulator has no Metal or Vulkan driver in Godot, so only the Compatibility renderer is built.
options=(platform=ios target=template_debug arch=arm64 simulator=yes vulkan=no metal=no opengl3=yes accesskit=no debug_symbols=no)
for module in camera csg fbx gltf gridmap jolt_physics lightmapper_rd mobile_vr navigation_3d openxr raycast text_server_fb theora webxr; do
	options+=("module_${module}_enabled=no")
done
say "Compiling Godot $GODOT_VERSION for the arm64 simulator"
quietly sim-template "$scons" -C "$source_dir" "${options[@]}"

say "Assembling the template"
library=libgodot.ios.debug.xcframework
slice=$library/ios-arm64_x86_64-simulator
work=$BUILD/sim-template
rm -rf "$work"
mkdir -p "$work/$slice"
cp "$source_dir/bin/libgodot.ios.template_debug.arm64.simulator.a" "$work/$slice/libgodot.a"
unzip -q "$TEMPLATES/ios.zip" "$library/Info.plist" -d "$work"
index=0
while [ "$(plutil -extract "AvailableLibraries.$index.LibraryIdentifier" raw "$work/$library/Info.plist")" != "${slice#*/}" ]; do
	index=$((index + 1))
done
plutil -replace "AvailableLibraries.$index.SupportedArchitectures" -json '["arm64"]' "$work/$library/Info.plist"
cp "$TEMPLATES/ios.zip" "$work/ios.zip"
(cd "$work" && zip -q ios.zip "$slice/libgodot.a" "$library/Info.plist")
mv "$work/ios.zip" "$SIM_TEMPLATE"
rm -rf "$work"
say "Simulator template: $SIM_TEMPLATE"
