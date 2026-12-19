# Changelog

All notable changes to this project are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project follows
[Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- A one-time request to star the project on GitHub, shown in the corner after the third successful operation, and a Star on GitHub link at the bottom of the navigation rail.

### Changed

- The navigation rail lists Platforms, Devices, Tools, Disk and Sites, so Devices sits second and Sites last.

### Added

- The app version at the bottom of the navigation rail. Once a day the app checks the GitHub releases and shows an
  **Update** item when a newer version exists. With a Homebrew install, **Update and restart** upgrades the cask,
  clears the quarantine mark and reopens the app; with a DMG install, **Download** opens the release page.

## [1.0.0-alpha.2] - 2026-12-18

### Added

- Install with Homebrew: `brew install --cask alexxbo/tap/sdk-manager-for-android`. The release workflow updates the cask.

### Changed

- New Material Design 3 look with a purple scheme that follows the macOS light or dark appearance: a navigation rail
  (Sites included), grouped SDK lists with system images, device cards with a More menu (cold boot, delete snapshot,
  always cold boot, wipe data and delete are available only on a stopped device) and in-window dialogs.

## [1.0.0-alpha.1] - 2026-12-18

### Added

- First public release: SDK Platforms and SDK Tools, update channels, devices (start, cold boot, stop, delete,
  delete Quick Boot snapshot, wipe data) and a Disk tab.
- A DMG release for Apple silicon and Intel Macs, ad-hoc signed, with a SHA-256 checksum.
- MIT licence, contributing guide, code of conduct and security policy.

### Changed

- The app is now called SDK Manager for Android, with bundle id `io.github.alexxbo.sdk-manager-for-android`.
