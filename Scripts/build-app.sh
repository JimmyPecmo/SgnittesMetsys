#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
swift build -c release
BIN_DIR="$(swift build -c release --show-bin-path)"
APP="$PWD/dist/SgnittesMetsys.app"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN_DIR/SgnittesMetsys" "$APP/Contents/MacOS/"
cp Resources/Info.plist "$APP/Contents/Info.plist"
swift Scripts/make-icon.swift "$APP/Contents/Resources/AppIcon.icns"
codesign --force --sign - "$APP"
codesign --verify --strict "$APP"
ditto -c -k --sequesterRsrc --keepParent "$APP" "$PWD/dist/SgnittesMetsys.zip"
echo "Created $APP and dist/SgnittesMetsys.zip"
