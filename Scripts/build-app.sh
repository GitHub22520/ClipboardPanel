#!/bin/zsh
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
export DEVELOPER_DIR

cd "$ROOT_DIR"

if [[ -f "$ROOT_DIR/Resources/AppIcon.icns/clipboard.png" ]]; then
  "$ROOT_DIR/Scripts/generate-app-icon.sh"
fi

swift build -c release

BIN_PATH="$(swift build -c release --show-bin-path)"
APP_DIR="$ROOT_DIR/.build/App/ClipboardPanel.app"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"

rm -rf "$APP_DIR"
mkdir -p "$MACOS_DIR"
mkdir -p "$RESOURCES_DIR"
cp "$BIN_PATH/ClipboardPanel" "$MACOS_DIR/ClipboardPanel"
cp "$ROOT_DIR/Sources/ClipboardPanelKit/Resources/Info.plist" "$CONTENTS_DIR/Info.plist"

if [[ -f "$ROOT_DIR/Sources/ClipboardPanelKit/Resources/AppIcon.icns" ]]; then
  cp "$ROOT_DIR/Sources/ClipboardPanelKit/Resources/AppIcon.icns" "$RESOURCES_DIR/AppIcon.icns"
fi

chmod +x "$MACOS_DIR/ClipboardPanel"
codesign --force --sign - "$APP_DIR"
codesign --verify --deep --strict --verbose=2 "$APP_DIR"

echo "Built app bundle at: $APP_DIR"
