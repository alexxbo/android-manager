<div align="center">

<img src="docs/images/icon.png" width="128" height="128" alt="SDK Manager for Android app icon">

# SDK Manager for Android

**Manage the Android SDK and emulator devices on your Mac, without opening an IDE.**

[![CI](https://github.com/alexxbo/sdk-manager-for-android/actions/workflows/ci.yml/badge.svg)](https://github.com/alexxbo/sdk-manager-for-android/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/alexxbo/sdk-manager-for-android?include_prereleases)](https://github.com/alexxbo/sdk-manager-for-android/releases)
[![License: MIT](https://img.shields.io/github/license/alexxbo/sdk-manager-for-android)](LICENSE)
![macOS 14+](https://img.shields.io/badge/macOS-14%2B-blue)

[**Download**](https://github.com/alexxbo/sdk-manager-for-android/releases) ·
[Install](#install) ·
[Build from source](#build-from-source) ·
[Support](#support)

</div>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/platforms-dark.png">
  <img src="docs/images/platforms-light.png" alt="SDK Platforms tab: packages grouped by API level, with the installed platform and system image marked Installed">
</picture>

## Features

- **SDK Platforms and SDK Tools.** Install, update and remove packages from the Stable, Beta or Canary channel,
  with platforms and system images grouped by API level.
- **Devices.** Start, cold boot or stop an emulator, wipe its data, delete its Quick Boot snapshot, delete it or show
  it in Finder.
- **Disk.** See how much space packages and devices take, and which packages none of your projects use.
- **Native.** A small SwiftUI app in Material Design 3 that follows the macOS light or dark appearance.
- **No downloader of its own.** It drives Google's Android CLI, the same `android` command you can run yourself.

<table>
  <tr>
    <td width="50%"><img src="docs/images/devices-dark.png" alt="Devices tab in dark mode: three emulators, two stopped with a Quick Boot snapshot and one running"></td>
    <td width="50%"><img src="docs/images/device-menu-light.png" alt="Device menu in light mode: Cold boot, Delete snapshot, Always cold boot, Wipe data, Delete and Show in Finder"></td>
  </tr>
  <tr>
    <td align="center">Devices</td>
    <td align="center">Device actions</td>
  </tr>
  <tr>
    <td width="50%"><img src="docs/images/disk-light.png" alt="Disk tab in light mode: space taken by SDK packages and devices, and the list of packages and devices by size"></td>
    <td width="50%"><img src="docs/images/confirm-changes-dark.png" alt="Confirm SDK changes dialog in dark mode: one package to remove and one to install, with Cancel and Apply"></td>
  </tr>
  <tr>
    <td align="center">Disk</td>
    <td align="center">Confirm before any change</td>
  </tr>
</table>

## Requirements

- macOS 14 or later, Apple silicon or Intel.
- Google's Android CLI, the engine the app drives: `brew install --cask android-cli`.

The default SDK is `~/Library/Android/sdk` and can be changed in the app.

## Install

1. Download `SDK-Manager-for-Android-<version>.dmg` from the [latest release](https://github.com/alexxbo/sdk-manager-for-android/releases).
2. Open the DMG and drag **SDK Manager for Android** to **Applications**.

> [!IMPORTANT]
> **macOS blocks the first launch.** The app is not signed with an Apple Developer ID or notarized by Apple.
> Allow it once:
>
> 1. Open the app. When macOS says it cannot verify the app, click **Done**, not **Move to Trash**.
> 2. Open **System Settings > Privacy & Security**, scroll to **Security** and click **Open Anyway**.
>    The button stays for about an hour after step 1.
> 3. Confirm with **Open Anyway** and your password or Touch ID.
>
> After that, the app opens normally.

Each release has a `.sha256` file to check the download: `shasum -a 256 -c SDK-Manager-for-Android-<version>.dmg.sha256`.

## Support

[![ko-fi](https://ko-fi.com/img/githubbutton_sm.svg)](https://ko-fi.com/O8E62CO6K8)

Donations go toward an Apple Developer account, so the app can be signed and installed without the steps above,
and toward supporting the developer.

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

## Restoring IntelliJ IDEA

IntelliJ IDEA was uninstalled from the development Mac, but its settings, keymaps and plugins, including the Android
plugin, were kept in `~/Library/Application Support/JetBrains`. To bring the IDE back with those settings:

```sh
brew install --cask intellij-idea
```

A newer major version offers to import the kept settings on its first start.

## License

[MIT](LICENSE). The files in `Tests/AndroidManagerCoreTests/Fixtures/real-sdk` are Google's SDK package files, kept as
test data under Google's terms.

## Credits

The app icon is drawn after the sample icon on Android's
[adaptive icons](https://developer.android.com/develop/ui/compose/system/icon_design_adaptive) page.
The Android robot is reproduced or modified from work created and shared by Google and used according to terms
described in the [Creative Commons 3.0 Attribution License](https://creativecommons.org/licenses/by/3.0/).
Android is a trademark of Google LLC.

### Fonts

The app bundles [Roboto](https://github.com/googlefonts/roboto-classic), [Roboto Mono](https://github.com/googlefonts/robotomono)
and [Roboto Flex](https://github.com/TypeNetwork/Roboto-Flex) under the SIL Open Font License 1.1
(`Sources/AndroidManager/Resources/Fonts/OFL.txt`, with each font's copyright line), and a subset of
[Material Symbols](https://github.com/google/material-design-icons) under the Apache License 2.0
(`Sources/AndroidManager/Resources/Fonts/LICENSE-Apache-2.0.txt`).
