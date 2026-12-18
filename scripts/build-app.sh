#!/bin/zsh
# Builds "Android Manager.app" next to the package. No Developer ID signing: the linker's ad-hoc signature is kept.
set -euo pipefail
cd "$(dirname "$0")/.."
swift build -c release
APP="Android Manager.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp .build/release/AndroidManager "$APP/Contents/MacOS/AndroidManager"
# The icon is compiled from the layered SVG source in icon/AppIcon.icon. Only actool from Xcode 26 or later reads
# .icon, so with an older Xcode the build goes on with the generic app icon instead of failing. actool can resolve a
# relative path against a folder other than the current one, so every path it gets is absolute.
ICON_KEYS=""
if out=$(xcrun actool "$PWD/icon/AppIcon.icon" --compile "$PWD/$APP/Contents/Resources" --app-icon AppIcon \
    --platform macosx --target-device mac --minimum-deployment-target 14.0 \
    --output-partial-info-plist "$PWD/.build/AppIcon-partial.plist" 2>&1) && [[ -f "$APP/Contents/Resources/Assets.car" ]]; then
  ICON_KEYS="<key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundleIconName</key><string>AppIcon</string>"
else
  print -r -- "$out" >&2
  echo "No app icon: compiling icon/AppIcon.icon needs actool from Xcode 26 or later" >&2
fi
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleIdentifier</key><string>app.android-manager</string>
  <key>CFBundleName</key><string>Android Manager</string>
  <key>CFBundleDisplayName</key><string>Android Manager</string>
  <key>CFBundleExecutable</key><string>AndroidManager</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>NSRequiresAquaSystemAppearance</key><false/>
  $ICON_KEYS
</dict></plist>
PLIST
echo "Built $APP"
