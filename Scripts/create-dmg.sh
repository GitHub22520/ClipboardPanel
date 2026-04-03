#!/bin/zsh
set -euo pipefail

if [[ $# -lt 2 ]]; then
    echo "Usage: $0 <app-path> <output-dmg> [developer-id-application]"
    exit 1
fi

APP_PATH="$1"
OUTPUT_DMG="$2"
SIGN_IDENTITY="${3:-}"
WORK_DIR="$(mktemp -d)"
STAGING_DIR="$WORK_DIR/staging"
VOLUME_NAME="Clipboard Panel"

mkdir -p "$STAGING_DIR"
cp -R "$APP_PATH" "$STAGING_DIR/"
ln -s /Applications "$STAGING_DIR/Applications"
rm -f "$OUTPUT_DMG"

hdiutil create \
    -volname "$VOLUME_NAME" \
    -srcfolder "$STAGING_DIR" \
    -ov \
    -format UDZO \
    "$OUTPUT_DMG"

if [[ -n "$SIGN_IDENTITY" ]]; then
    codesign --force --sign "$SIGN_IDENTITY" "$OUTPUT_DMG"
    codesign --verify --verbose=2 "$OUTPUT_DMG"
fi

rm -rf "$WORK_DIR"
echo "Created DMG at: $OUTPUT_DMG"
