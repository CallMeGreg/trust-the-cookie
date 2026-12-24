#!/usr/bin/env bash
# Builds the Android app into build/android/.
#
#   tools/build/android.sh <test|prod> apk                 debug APK for sideloading; goes straight onto a phone connected over adb
#   tools/build/android.sh <test|prod> aab [version code]  signed release bundle for Google Play
#
# test is "Cookie Test", prod is "Trust the Cookie"; they install side by side and keep separate saves.
# Needs the Android SDK and Java 17 and explains how to get them. The first bundle also downloads Gradle.
# The bundle is signed with your upload key, which Godot reads from these variables:
#   GODOT_ANDROID_KEYSTORE_RELEASE_PATH, GODOT_ANDROID_KEYSTORE_RELEASE_USER (the alias), GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD
# Google Play wants a higher version code every time, so the default is the number of minutes since 1970.
set -euo pipefail

# shellcheck source=tools/build/lib.sh
. "$(dirname "$0")/lib.sh"

[ $# -ge 2 ] && [ $# -le 3 ] || usage
flavor "$1"
case $2 in apk | aab) ;; *) usage ;; esac
find_godot

if [ "$(uname -s)" = Darwin ]; then
	godot_data="$HOME/Library/Application Support/Godot"
	settings="$godot_data/editor_settings-${GODOT_VERSION%-*}.tres"
else
	godot_data="${XDG_DATA_HOME:-$HOME/.local/share}/godot"
	settings="${XDG_CONFIG_HOME:-$HOME/.config}/godot/editor_settings-${GODOT_VERSION%-*}.tres"
fi

# editor_path <setting> <value until it is set>: where the Godot editor looks for a tool.
editor_path() {
	if grep -q "^$1 = " "$settings" 2>/dev/null; then
		sed -n "s|^$1 = \"\(.*\)\"\$|\1|p" "$settings"
	else
		printf '%s\n' "$2"
	fi
}

java=$(editor_path export/android/java_sdk_path "${JAVA_HOME:-$godot_data/java-sdk-17}")
sdk=$(editor_path export/android/android_sdk_path "${ANDROID_HOME:-$godot_data/android-sdk}")
missing=()
[ -x "$java/bin/java" ] || missing+=("Java 17")
for package in platform-tools build-tools/36.1.0 platforms/android-36 cmdline-tools/latest; do
	[ -d "$sdk/$package" ] || missing+=("Android SDK package ${package/\//;}")
done
if [ ${#missing[@]} -gt 0 ]; then
	printf 'Missing: %s\n' "${missing[@]}" >&2
	die "
The easy way: open the project in Godot, go to Project > Export, pick an Android preset and click \"Setup Android Build\".
It downloads all of the above from Adoptium and Google and remembers where it is. By doing so you agree to Google's
Android SDK license: https://developer.android.com/studio/terms

If you already have them, enter their folders in Editor Settings > Export > Android:
  Java SDK Path     now: ${java:-not set}
  Android SDK Path  now: ${sdk:-not set}"
fi

out=$BUILD/android
preset="Android$PRESET_SUFFIX"

apk() {
	local file=$out/$SLUG.apk
	stage "android-$SLUG"
	set_option "$preset" gradle_build/use_gradle_build false
	set_option "$preset" gradle_build/export_format 0
	set_option "$preset" gradle_build/target_sdk '""' # the prebuilt template already targets Android 16 (36)
	set_option "$preset" package/name "\"$ICON_NAME\""
	export_game debug "$preset" "$file"
	say "$file"
	if [ "$("$sdk/platform-tools/adb" get-state 2>/dev/null)" = device ]; then
		say "Installing on the connected phone"
		"$sdk/platform-tools/adb" install -r "$file"
		"$sdk/platform-tools/adb" shell monkey -p "$BUNDLE_ID" -c android.intent.category.LAUNCHER 1 >/dev/null
	else
		say "Copy it to a phone and open it there, or connect one with USB debugging on and run this again."
	fi
}

aab() {
	local file=$out/$SLUG.aab code=${1:-$(($(date +%s) / 60))}
	[[ $code =~ ^[1-9][0-9]*$ ]] || die "A version code is a whole number, not '$code'."
	[ -f "${GODOT_ANDROID_KEYSTORE_RELEASE_PATH:-}" ] && [ -n "${GODOT_ANDROID_KEYSTORE_RELEASE_USER:-}" ] &&
		[ -n "${GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD:-}" ] || die "Google Play needs a bundle signed with your upload key. Make one once and keep it safe:
  $java/bin/keytool -genkeypair -v -keystore upload.keystore -alias upload -keyalg RSA -keysize 2048 -validity 10000
then set GODOT_ANDROID_KEYSTORE_RELEASE_PATH (the file), GODOT_ANDROID_KEYSTORE_RELEASE_USER (upload) and
GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD, and run this again. Never commit the file or the password."
	stage "android-$SLUG"
	set_option "$preset" gradle_build/use_gradle_build true
	set_option "$preset" gradle_build/export_format 1
	set_option "$preset" version/code "$code"
	set_option "$preset" package/name "\"$ICON_NAME\""
	export_game release "$preset" "$file" --install-android-build-template
	say "$file (version code $code)"
}

case $2 in
	apk) apk ;;
	aab) aab "${3:-}" ;;
esac
