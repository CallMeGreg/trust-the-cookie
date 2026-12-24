#!/usr/bin/env bash
# Builds the iOS and iPadOS app and puts it on a simulator, a device or TestFlight.
#
#   tools/build/ios.sh <test|prod> sim [name or UDID]      a simulator: the named one, else the booted one, else an iPhone
#   tools/build/ios.sh <test|prod> device [name or UDID]   a connected iPhone or iPad
#   tools/build/ios.sh <test|prod> archive [build number]  signed release archive in build/ios, nothing leaves the Mac
#   tools/build/ios.sh <test|prod> upload [build number]   the same archive, sent to App Store Connect
#
# test is "Cookie Test", prod is "Trust the Cookie"; they install side by side and keep separate saves.
# App Store Connect wants a higher build number every time, so the default is the UTC time, for example 20261222.1437.
# Signing is automatic and uses the account signed in to Xcode. Set ASC_KEY_PATH, ASC_KEY_ID and ASC_ISSUER_ID to use an
# App Store Connect API key instead. Set CI to build without opening a simulator window.
set -euo pipefail

# shellcheck source=tools/build/lib.sh
. "$(dirname "$0")/lib.sh"

[ $# -ge 2 ] && [ $# -le 3 ] || usage
flavor "$1"
target=$2
argument=${3:-}
case $target in sim | device | archive | upload) ;; *) usage ;; esac
[ "$(uname -s)" = Darwin ] || die "iOS builds need a Mac with Xcode."
find_godot

out=$BUILD/ios/$1
app_project=(-quiet -project "$out/$SLUG.xcodeproj" -scheme "$SLUG" -derivedDataPath "$out/derived")
signing=(-allowProvisioningUpdates)
if [ -n "${ASC_KEY_PATH:-}${ASC_KEY_ID:-}${ASC_ISSUER_ID:-}" ]; then
	[ -f "${ASC_KEY_PATH:-}" ] && [ -n "${ASC_KEY_ID:-}" ] && [ -n "${ASC_ISSUER_ID:-}" ] ||
		die "ASC_KEY_PATH (an existing .p8 file), ASC_KEY_ID and ASC_ISSUER_ID go together."
	key=$(cd "$(dirname "$ASC_KEY_PATH")" && pwd)/$(basename "$ASC_KEY_PATH") # xcodebuild wants the full path
	signing+=(-authenticationKeyPath "$key" -authenticationKeyID "$ASC_KEY_ID" -authenticationKeyIssuerID "$ASC_ISSUER_ID")
fi

# xcode_project <debug|release>: writes the Xcode project and fixes what Godot's exporter cannot express.
xcode_project() {
	stage "ios-$SLUG"
	if [ "$target" = sim ]; then
		[ -f "$SIM_TEMPLATE" ] || "$ROOT/tools/build/sim_template.sh"
		set_option "iOS$PRESET_SUFFIX" custom_template/debug "\"$SIM_TEMPLATE\""
	fi
	mkdir -p "$out"
	find "$out" -mindepth 1 -maxdepth 1 ! -name derived -exec rm -rf {} +
	export_game "$1" "iOS$PRESET_SUFFIX" "$out/$SLUG.xcodeproj"

	# An iPhone is held upright; an iPad turns every way and its window can take any size.
	local plist=$out/$SLUG/$SLUG-Info.plist portrait=UIInterfaceOrientationPortrait landscape=UIInterfaceOrientationLandscape
	plutil -remove UIRequiresFullScreen "$plist"
	plutil -replace UISupportedInterfaceOrientations -json "[\"$portrait\"]" "$plist"
	plutil -replace UISupportedInterfaceOrientations~ipad -json \
		"[\"$portrait\", \"${portrait}UpsideDown\", \"${landscape}Left\", \"${landscape}Right\"]" "$plist"

	# "Trust the Cookie" only just fits under an icon. Beside the dot of a TestFlight or updated app it becomes "TrusttheCo...".
	plutil -replace CFBundleDisplayName -string "$ICON_NAME" "$plist"

	# The exporter asks for these with an empty reason even though nothing in the app can use them.
	plutil -remove NSCameraUsageDescription "$plist"
	plutil -remove NSPhotoLibraryUsageDescription "$plist"
}

run_in_simulator() {
	local udid
	udid=$(xcrun simctl list devices available --json | jq -r --arg want "$argument" '
		[.devices | to_entries[] | select(.key | contains(".iOS-")) | .value[]]
		| if $want != "" then map(select(.name == $want or .udid == $want))
		  else map(select(.state == "Booted")) + map(select(.name | startswith("iPhone"))) end
		| first | .udid // empty')
	[ -n "$udid" ] || die "No simulator ${argument:+named $argument }found. See: xcrun simctl list devices"
	xcode_project debug
	say "Compiling"
	quietly "xcode-$SLUG" xcodebuild "${app_project[@]}" -configuration Debug -destination "platform=iOS Simulator,id=$udid" build
	say "Installing $APP_NAME"
	xcrun simctl bootstatus "$udid" -b >/dev/null
	# Since Xcode 27 simulators are shown by Device Hub instead of an app of their own.
	[ -n "${CI:-}" ] || open -b com.apple.dt.Devices 2>/dev/null || open -a Simulator
	xcrun simctl install "$udid" "$out/derived/Build/Products/Debug-iphonesimulator/$SLUG.app"
	xcrun simctl launch --terminate-running-process "$udid" "$BUNDLE_ID"
}

run_on_device() {
	local list=$BUILD/logs/devices.json udid
	mkdir -p "$BUILD/logs"
	xcrun devicectl list devices --json-output "$list" >/dev/null
	udid=$(jq -r --arg want "$argument" '
		[.result.devices[] | (.properties.hardware // .hardwareProperties) as $hw
		| {udid: $hw.udid, physical: ($hw.reality == "physical"), os: $hw.platform,
		   name: (.properties.state.name // .deviceProperties.name),
		   state: (.properties.connection.state // .connectionProperties.tunnelState)}
		| select(.physical and .os == "iOS" and .state != "unavailable")
		| select($want == "" or .name == $want or .udid == $want)]
		| first | .udid // empty' "$list")
	[ -n "$udid" ] || die "No iPhone or iPad ${argument:+named $argument }is connected. Plug it in, unlock it, trust this Mac and turn on
Settings > Privacy & Security > Developer Mode. See: xcrun devicectl list devices"
	xcode_project debug
	say "Compiling and signing"
	quietly "xcode-$SLUG" xcodebuild "${app_project[@]}" -configuration Debug -destination "id=$udid" \
		"${signing[@]}" -allowProvisioningDeviceRegistration build
	say "Installing $APP_NAME"
	xcrun devicectl device install app --device "$udid" "$out/derived/Build/Products/Debug-iphoneos/$SLUG.app"
	xcrun devicectl device process launch --device "$udid" --terminate-existing "$BUNDLE_ID"
}

archive() {
	local number=${argument:-$(date -u +%Y%m%d.%H%M)}
	[[ $number =~ ^[0-9]+(\.[0-9]+){0,2}$ ]] || die "A build number is one to three numbers with dots between them, not '$number'."
	xcode_project release
	say "Archiving build $number"
	quietly "xcode-$SLUG" xcodebuild "${app_project[@]}" -configuration Release -destination generic/platform=iOS \
		-archivePath "$out/$SLUG.xcarchive" "${signing[@]}" "CURRENT_PROJECT_VERSION=$number" archive
	say "Archive: $out/$SLUG.xcarchive"
}

upload() {
	cat >"$out/upload.plist" <<-END
		<?xml version="1.0" encoding="UTF-8"?>
		<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
		<plist version="1.0">
		<dict>
			<key>method</key><string>app-store-connect</string>
			<key>destination</key><string>upload</string>
			<key>signingStyle</key><string>automatic</string>
			<key>manageAppVersionAndBuildNumber</key><false/>
		</dict>
		</plist>
	END
	say "Uploading $APP_NAME to App Store Connect"
	quietly "upload-$SLUG" xcodebuild -exportArchive -archivePath "$out/$SLUG.xcarchive" \
		-exportOptionsPlist "$out/upload.plist" -exportPath "$out/upload" "${signing[@]}"
	say "Uploaded. It shows up in TestFlight once Apple has processed it."
}

case $target in
	sim) run_in_simulator ;;
	device) run_on_device ;;
	archive) archive ;;
	upload)
		archive
		upload
		;;
esac
