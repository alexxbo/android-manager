#!/bin/zsh
# Builds "Android Manager.app" next to the package. No Developer ID signing: the linker's ad-hoc signature is kept.
set -euo pipefail
cd "$(dirname "$0")/.."
swift build -c release
APP="Android Manager.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp .build/release/AndroidManager "$APP/Contents/MacOS/AndroidManager"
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
</dict></plist>
PLIST
echo "Built $APP"
