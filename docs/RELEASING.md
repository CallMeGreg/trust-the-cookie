# Building and releasing

Everything goes through the scripts in `tools/build`. Each one explains itself when run without arguments and writes only to
`build/`, which Git ignores. They export a copy of the project, so the Godot editor can stay open.

## Two apps

|                      | Cookie Test (`test`)                  | Trust the Cookie (`prod`)        |
|----------------------|---------------------------------------|----------------------------------|
| Under a phone's icon | Cookie Test                           | Cookie                           |
| Bundle id            | `com.callmegreg.trustthecookie.test`  | `com.callmegreg.trustthecookie`  |
| For                  | play-testing                          | the App Store                    |
| Feature tag          | `playtest`: play-test log and tools   | none                             |
| Files in the Files app | yes, to fetch `playtest.jsonl`      | no                               |

They are separate apps to the system: both can be on one phone, each with its own saves. Export through the scripts rather than
Godot's Export window for iOS: they make the iPhone portrait-only and the iPad freely resizable, which Godot cannot express.

## Every day

```sh
tools/build/test.sh                 # rules, then the interface played with real input
tools/build/ios.sh test sim         # in a simulator
tools/build/ios.sh test device      # on a connected iPhone, signed automatically
tools/build/ios.sh test upload      # to TestFlight
tools/build/desktop.sh test macos   # on this Mac
```

A new machine first needs `tools/build/setup.sh` (editor and export templates). The first simulator build also compiles an arm64
simulator template, about 5 minutes, because the official one only holds Intel code.

To read a play-test log on the phone: Files > On My iPhone > Cookie Test > `playtest.jsonl`.

## App Store Connect, once

1. Sign in at appstoreconnect.apple.com and accept any pending agreement. Uploads fail while one is open.
2. Apps > + > New App, twice. Both bundle ids are already registered and show up in the list. Store names must be unique across the
   whole App Store, so the test app may need something like "Cookie Test by CallMeGreg"; the name under the icon stays the same.
3. Upload each app once: `tools/build/ios.sh test upload`, `tools/build/ios.sh prod upload`. The first upload lets Xcode create a
   distribution certificate that Apple keeps in the cloud.
4. TestFlight > Internal Testing > + : add yourself. New builds then arrive on your phone without a review. Testers outside your
   team need an external group, whose first build Apple reviews.
5. For the real release of Trust the Cookie: App Privacy is "Data Not Collected" (the game has no network code), the age rating
   questionnaire, screenshots for a 6.9" iPhone and a 13" iPad, and a privacy policy URL. The game has no credits page: its font
   and engine licenses are in `game/credits.txt`, which ships inside the app, and belong on the support page too. Never submit
   Cookie Test for review.

## Releasing a version

1. Raise `config/version` in `game/project.godot`. Every platform reads its version from there.
2. `tools/build/test.sh`, then `tools/build/ios.sh prod upload`. The build number is the UTC time, so it always rises.
3. Pick the build in App Store Connect and submit it.

Uploads use the account signed in to Xcode. To upload without it, create a key under Users and Access > Integrations and set
`ASC_KEY_PATH`, `ASC_KEY_ID` and `ASC_ISSUER_ID`. Keep the key out of the repository.

## Mac

`tools/build/desktop.sh prod macos` makes a universal app, signed ad hoc: fine here, blocked by Gatekeeper on other Macs. To give it
to others or to Steam, create a Developer ID Application certificate in Xcode > Settings > Accounts, store your notarization login
once with `xcrun notarytool store-credentials`, and set `MACOS_SIGN_IDENTITY` and `NOTARY_PROFILE`.

`tools/build/desktop.sh prod appstore` makes the sandboxed Mac App Store build. It needs an Apple Distribution and a Mac Installer
certificate and a Mac App Store profile; the script's header names the variables. Add macOS to the existing app record, not a new
one: with the same bundle id one purchase covers iPhone, iPad and Mac. Saves of the sandboxed and the Steam version are separate.

## Android

`tools/build/android.sh test apk` builds a debug APK and installs it on a phone connected over adb. If the Android SDK is missing the
script says how to get it; Godot can install it from Project > Export > "Setup Android Build".

For Google Play, make an upload key as the script describes, back it up outside the repository, and run
`tools/build/android.sh prod aab`. A personal Play account created after 13 November 2023 must first run a closed test with at least
12 testers for 14 days. The Data safety form is "no data collected".

## Steam

`tools/build/desktop.sh prod all` fills `build/desktop/windows`, `linux` and `macos`. Make one depot per folder, upload with SteamPipe,
and set the launch options to `TrustTheCookie.exe`, `TrustTheCookie.x86_64` and `Trust the Cookie.app`. The Linux build is what a Steam
Deck runs. The macOS depot must be the signed and notarized app.

Steamworks itself is not built in. Steam Cloud can still sync saves by folder (Auto-Cloud): `TrustTheCookie` under
`WinAppDataRoaming`, `MacAppSupport` and `LinuxXdgDataHome`, files `*.json`.

**AI content.** The current art was made with an image generator, and the music and sounds were composed and mixed by code an AI agent
wrote. Valve requires that to be disclosed in the Content Survey under "Pre-generated", for the game and for the store page images.
The text is public. A starting point, to be kept true:

> The illustrations, sprites and icons were made with an AI image generator during development. The music and sound effects were
> composed and mixed with AI-written code, from free recordings and synthesis. The game does not generate anything with AI while it
> runs.

## Not automated

- Store records, texts, prices, screenshots, reviews and Steam uploads.
- Certificates other than the ones Xcode manages, the Android SDK and its license, the Play upload key.
- Builds in CI: it only runs the tests. Everything that needs signing is built on this Mac.
- The haptics plugin is committed as a binary. After changing `tools/ios-haptics/cookie_haptics.mm`, or Godot itself, run
  `tools/ios-haptics/build.sh`.
- Moving to another Godot version: change `GODOT_VERSION` in `tools/build/lib.sh`, `checksums.txt`, and rebuild the plugin.
