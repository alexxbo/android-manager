# Android Manager

A small native Mac app (SwiftUI, macOS 14+) that manages the Android SDK and emulator devices without
opening an IDE: SDK Platforms, SDK Tools, update channels, devices (start, cold boot, stop, delete,
delete Quick Boot snapshot, wipe data, show in Finder) and a Disk tab with sizes and unused packages.

It uses Google's Android CLI (`brew install --cask android-cli`) as its engine. The default SDK is `~/Library/Android/sdk`
and can be changed in the app.

```sh
scripts/build-app.sh                 # builds "Android Manager.app" (ad-hoc signed)
swift test --skip JourneyTests       # unit tests
```

The app icon is built from the SVG layers in `icon/AppIcon.icon` with `actool` from Xcode 26 or later;
with an older Xcode the app gets the generic icon.

Journey tests use the real CLI and an emulator in a scratch folder: set `AM_SCRATCH_ROOT` to a folder
containing `home/` and `sdk/`. See `AGENTS.md` for details and the device creation recipe.

## Credits

The app icon is drawn after the sample icon on Android's
[adaptive icons](https://developer.android.com/develop/ui/compose/system/icon_design_adaptive) page.
The Android robot is reproduced or modified from work created and shared by Google and used according to terms
described in the [Creative Commons 3.0 Attribution License](https://creativecommons.org/licenses/by/3.0/).
Android is a trademark of Google LLC.
