#!/bin/zsh
# Packs "SDK Manager for Android.app" (from scripts/build-app.sh) into a compressed DMG with an Applications link, plus a .sha256.
# VERSION names the files; output goes to dist/.
set -euo pipefail
cd "$(dirname "$0")/.."
VERSION="${VERSION:-0.0.0-dev}"
APP="SDK Manager for Android.app"
[[ -d "$APP" ]] || { echo "$APP not found: run scripts/build-app.sh first" >&2; exit 1; }
NAME="SDK-Manager-for-Android-$VERSION"
rm -rf dist
mkdir -p dist
STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
# ditto keeps the signature and extended attributes intact where cp -R can drop them.
ditto "$APP" "$STAGE/$APP"
ln -s /Applications "$STAGE/Applications"
hdiutil create -volname "SDK Manager for Android" -srcfolder "$STAGE" -format ULFO -ov "dist/$NAME.dmg" >/dev/null
(cd dist && shasum -a 256 "$NAME.dmg" > "$NAME.dmg.sha256")
echo "Built dist/$NAME.dmg"
