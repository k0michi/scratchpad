#!/usr/bin/env bash
# Builds Scratchpad in release mode and wraps it into build/Scratchpad.app.
# Usage: scripts/bundle.sh [--install]   (--install copies the app to /Applications)
set -euo pipefail

cd "$(dirname "$0")/.."

swift build -c release
BIN_DIR="$(swift build -c release --show-bin-path)"

APP="build/Scratchpad.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN_DIR/Scratchpad" "$APP/Contents/MacOS/Scratchpad"
cp Support/Info.plist "$APP/Contents/Info.plist"

# Version from the latest x.y.z tag (0.0.0 if none); build number from commit count.
VERSION="$(git describe --tags --abbrev=0 --match '[0-9]*.[0-9]*.[0-9]*' 2>/dev/null || echo 0.0.0)"
BUILD="$(git rev-list --count HEAD 2>/dev/null || echo 1)"
/usr/libexec/PlistBuddy \
  -c "Set :CFBundleShortVersionString $VERSION" \
  -c "Set :CFBundleVersion $BUILD" \
  "$APP/Contents/Info.plist"

# Ad-hoc sign so Gatekeeper lets the locally built app run.
codesign --force --sign - "$APP"

echo "Built $APP ($VERSION, build $BUILD)"

if [[ "${1:-}" == "--install" ]]; then
  rm -rf /Applications/Scratchpad.app
  cp -R "$APP" /Applications/
  echo "Installed to /Applications/Scratchpad.app"
fi
