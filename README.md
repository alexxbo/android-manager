# SDK Manager for Android

[![CI](https://github.com/alexxbo/sdk-manager-for-android/actions/workflows/ci.yml/badge.svg)](https://github.com/alexxbo/sdk-manager-for-android/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/alexxbo/sdk-manager-for-android?include_prereleases)](https://github.com/alexxbo/sdk-manager-for-android/releases)
[![License: MIT](https://img.shields.io/github/license/alexxbo/sdk-manager-for-android)](LICENSE)
![macOS 14+](https://img.shields.io/badge/macOS-14%2B-blue)

A small native Mac app (SwiftUI) that manages the Android SDK and emulator devices without
opening an IDE: SDK Platforms, SDK Tools, update channels, devices (start, cold boot, stop, delete,
delete Quick Boot snapshot, wipe data, show in Finder) and a Disk tab with sizes and unused packages.

## Requirements

- macOS 14 or later, Apple silicon or Intel.
- Google's Android CLI, the engine the app drives: `brew install --cask android-cli`.

The default SDK is `~/Library/Android/sdk` and can be changed in the app.

## Install

1. Download `SDK-Manager-for-Android-<version>.dmg` from the [latest release](https://github.com/alexxbo/sdk-manager-for-android/releases).
2. Open the DMG and drag **SDK Manager for Android** to **Applications**.
3. Release builds are ad-hoc signed, not notarized by Apple, so macOS blocks the first launch. Open the app once,
   then open **System Settings > Privacy & Security**, scroll to the message about "SDK Manager for Android", click
   **Open Anyway** and confirm. Later launches open normally.

Each release has a `.sha256` file to check the download: `shasum -a 256 -c SDK-Manager-for-Android-<version>.dmg.sha256`.

## Build from source

```sh
scripts/build-app.sh                 # builds "SDK Manager for Android.app", universal and ad-hoc signed
scripts/make-dmg.sh                  # dist/*.dmg and its .sha256
swift test --skip JourneyTests       # unit tests
```

`VERSION` and `BUILD` environment variables set the app version and build number (default `0.0.0-dev`).
The app icon is built from the SVG layers in `icon/AppIcon.icon` with `actool` from Xcode 26 or later;
with an older Xcode the app gets the generic icon. See [CONTRIBUTING.md](CONTRIBUTING.md) for the test rules,
including the journey tests that use a real emulator in a scratch folder.

## License

[MIT](LICENSE). The files in `Tests/AndroidManagerCoreTests/Fixtures/real-sdk` are Google's SDK package files, kept as
test data under Google's terms.

## Credits

The app icon is drawn after the sample icon on Android's
[adaptive icons](https://developer.android.com/develop/ui/compose/system/icon_design_adaptive) page.
The Android robot is reproduced or modified from work created and shared by Google and used according to terms
described in the [Creative Commons 3.0 Attribution License](https://creativecommons.org/licenses/by/3.0/).
Android is a trademark of Google LLC.

## Fonts

The app bundles [Roboto](https://github.com/googlefonts/roboto-classic), [Roboto Mono](https://github.com/googlefonts/robotomono)
and [Roboto Flex](https://github.com/TypeNetwork/Roboto-Flex) under the SIL Open Font License 1.1
(`Sources/AndroidManager/Resources/Fonts/OFL.txt`, with each font's copyright line), and a subset of
[Material Symbols](https://github.com/google/material-design-icons) under the Apache License 2.0
(`Sources/AndroidManager/Resources/Fonts/LICENSE-Apache-2.0.txt`).
