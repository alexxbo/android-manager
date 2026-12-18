# Security policy

## Supported versions

Only the latest release receives fixes. The project is in alpha: expect changes between releases.

## Reporting a vulnerability

Please report privately through GitHub: open the repository's **Security** tab, choose **Report a vulnerability**
and describe the problem. Do not open a public issue for it.

Include the app version (shown in the app and in the release name), your macOS version and the steps to reproduce.
You can expect a first answer within a week. Fixes ship in a new release and are credited in `CHANGELOG.md` unless you
prefer otherwise.

## Scope

The app runs Google's Android CLI and `qemu-img` on your behalf and deletes files inside the SDK and AVD folders you
point it at. Reports about unintended file deletion, command injection through names or paths, or the release
artifacts are in scope. Problems in the Android CLI or the emulator belong to Google.

## Release builds

Release builds are ad-hoc signed, not notarized. Check a download against the `.sha256` file published with each
release.
