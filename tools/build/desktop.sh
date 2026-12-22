#!/usr/bin/env bash
# Builds the desktop versions into build/desktop/. Each folder holds exactly what belongs in one Steam depot.
#
#   tools/build/desktop.sh prod macos|windows|linux|all
#   tools/build/desktop.sh test macos        "Cookie Test", a debug build with its own saves
#   tools/build/desktop.sh prod appstore     the sandboxed build for the Mac App Store
#
# Without certificates a macOS build is signed ad hoc, which is enough for this Mac. For distribution set:
#   MACOS_SIGN_IDENTITY        macos: "Developer ID Application: ..."   appstore: "Apple Distribution: ..."
#   NOTARY_PROFILE             macos: a profile saved with `xcrun notarytool store-credentials`; the app is then notarized
#   MACOS_INSTALLER_IDENTITY   appstore: "3rd Party Mac Developer Installer: ..."
#   MACOS_PROFILE              appstore: path of the Mac App Store provisioning profile
#   BUILD_NUMBER               appstore: must rise with every upload (default: the UTC time)
set -euo pipefail

# shellcheck source=tools/build/lib.sh
. "$(dirname "$0")/lib.sh"

[ $# -eq 2 ] || usage
flavor "$1"
case $1-$2 in
	prod-macos | prod-windows | prod-linux | prod-all | prod-appstore | test-macos) ;;
	test-*) die "Only macOS has a test build on the desktop." ;;
	*) usage ;;
esac
find_godot

mode=release
[ "$1" = prod ] || mode=debug

# fresh <folder>: an empty output folder, so nothing stale ends up in a depot.
fresh() {
	out=$BUILD/desktop/$1
	rm -rf "$out"
	mkdir -p "$out"
}

mac_app() {
	[ "$(uname -s)" = Darwin ] || die "macOS builds are signed with Apple's tools and need a Mac."
	fresh "$1"
	app="$out/$APP_NAME.app"
	export_game $mode "macOS$PRESET_SUFFIX" "$app"
}

macos() {
	[ -z "${NOTARY_PROFILE:-}" ] || [ -n "${MACOS_SIGN_IDENTITY:-}" ] ||
		die "Apple only notarizes apps signed with a Developer ID. Set MACOS_SIGN_IDENTITY too."
	mac_app "$1"
	if [ -n "${MACOS_SIGN_IDENTITY:-}" ]; then
		say "Signing with $MACOS_SIGN_IDENTITY"
		codesign --force --deep --timestamp --options runtime --entitlements "$ROOT/tools/build/macos/direct.entitlements" \
			--sign "$MACOS_SIGN_IDENTITY" "$app"
	fi
	if [ -n "${NOTARY_PROFILE:-}" ]; then
		say "Notarizing (this waits for Apple)"
		ditto -c -k --keepParent "$app" "$BUILD/notarize.zip"
		xcrun notarytool submit "$BUILD/notarize.zip" --keychain-profile "$NOTARY_PROFILE" --wait
		rm "$BUILD/notarize.zip"
		xcrun stapler staple "$app"
	fi
	codesign --verify --deep --strict "$app"
	say "$app"
}

appstore() {
	local entitlements=$BUILD/desktop/appstore.entitlements identity=${MACOS_SIGN_IDENTITY:--}
	if [ "$identity" != - ]; then
		[ -f "${MACOS_PROFILE:-}" ] && [ -n "${MACOS_INSTALLER_IDENTITY:-}" ] ||
			die "A Mac App Store build also needs MACOS_PROFILE and MACOS_INSTALLER_IDENTITY."
	fi
	mac_app appstore
	cp "$ROOT/tools/build/macos/app-store.entitlements" "$entitlements"
	plutil -replace CFBundleVersion -string "${BUILD_NUMBER:-$(date -u +%Y%m%d.%H%M)}" "$app/Contents/Info.plist"
	if [ "$identity" != - ]; then
		cp "$MACOS_PROFILE" "$app/Contents/embedded.provisionprofile"
		plutil -insert 'com\.apple\.application-identifier' -string "$TEAM_ID.$BUNDLE_ID" "$entitlements"
		plutil -insert 'com\.apple\.developer\.team-identifier' -string "$TEAM_ID" "$entitlements"
	fi
	codesign --force --deep --options runtime --entitlements "$entitlements" --sign "$identity" "$app"
	rm "$entitlements"
	if [ "$identity" = - ]; then
		say "$app (sandboxed, but signed ad hoc: for trying out, not for uploading)"
	else
		productbuild --component "$app" /Applications --sign "$MACOS_INSTALLER_IDENTITY" "$out/$SLUG.pkg"
		say "$out/$SLUG.pkg is ready for Apple's Transporter app"
	fi
}

windows() {
	fresh windows
	export_game $mode Windows "$out/$SLUG.exe"
	say "$out"
}

linux() {
	fresh linux
	export_game $mode Linux "$out/$SLUG.x86_64"
	say "$out"
}

stage "desktop-$SLUG"
case $2 in
	macos) macos "macos${PRESET_SUFFIX:+-test}" ;;
	appstore) appstore ;;
	windows) windows ;;
	linux) linux ;;
	all)
		macos macos
		windows
		linux
		;;
esac
