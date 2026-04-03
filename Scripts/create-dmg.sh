#!/bin/zsh
set -euo pipefail

if [[ $# -lt 2 ]]; then
    echo "Usage: $0 <app-path> <output-dmg> [developer-id-application]"
    exit 1
fi

APP_PATH="$1"
OUTPUT_DMG="$2"
SIGN_IDENTITY="${3:-}"
ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/clipboardpanel-dmg.XXXXXX")"
STAGING_DIR="$WORK_DIR/staging"
RW_DMG="$WORK_DIR/ClipboardPanel-temp.dmg"
BACKGROUND_DIR="$STAGING_DIR/.background"
BACKGROUND_PATH="$BACKGROUND_DIR/background.png"
ICON_SOURCE="$ROOT_DIR/Resources/AppIcon.icns/clipboard.png"
ICON_ICNS="$ROOT_DIR/Sources/ClipboardPanelKit/Resources/AppIcon.icns"
VOLUME_NAME="Clipboard Panel"
APP_NAME="$(basename "$APP_PATH")"
DEVICE=""
MOUNT_DIR=""

cleanup() {
    if [[ -n "$DEVICE" ]]; then
        hdiutil detach "$DEVICE" -quiet || true
    fi
    rm -rf "$WORK_DIR"
}
trap cleanup EXIT

if [[ ! -d "$APP_PATH" ]]; then
    echo "App not found: $APP_PATH" >&2
    exit 1
fi

mkdir -p "$STAGING_DIR"
mkdir -p "$BACKGROUND_DIR"
cp -R "$APP_PATH" "$STAGING_DIR/"
ln -s /Applications "$STAGING_DIR/Applications"
rm -f "$OUTPUT_DMG"

if [[ -f "$ICON_SOURCE" ]]; then
    swift "$ROOT_DIR/Scripts/generate-dmg-background.swift" "$BACKGROUND_PATH" "$ICON_SOURCE"
fi

if [[ -f "$ICON_ICNS" ]]; then
    cp "$ICON_ICNS" "$STAGING_DIR/.VolumeIcon.icns"
fi

hdiutil create \
    -volname "$VOLUME_NAME" \
    -srcfolder "$STAGING_DIR" \
    -ov \
    -format UDRW \
    "$RW_DMG" >/dev/null

ATTACH_OUTPUT="$(hdiutil attach -readwrite -noverify -noautoopen "$RW_DMG")"
MOUNT_LINE="$(echo "$ATTACH_OUTPUT" | awk '/\/Volumes\// { line=$0 } END { print line }')"
DEVICE="$(echo "$MOUNT_LINE" | awk '{ print $1 }')"
MOUNT_DIR="$(echo "$MOUNT_LINE" | awk '{ $1=""; $2=""; sub(/^[ \t]+/, ""); print }')"

if [[ -z "$DEVICE" || -z "$MOUNT_DIR" ]]; then
    echo "Failed to attach read-write DMG" >&2
    exit 1
fi

MOUNTED_VOLUME_NAME="$(basename "$MOUNT_DIR")"

if [[ -f "$MOUNT_DIR/.VolumeIcon.icns" ]]; then
    SetFile -a C "$MOUNT_DIR"
    SetFile -a V "$MOUNT_DIR/.VolumeIcon.icns"
fi

if [[ -f "$MOUNT_DIR/.background/background.png" ]]; then
    SetFile -a V "$MOUNT_DIR/.background"

    osascript <<EOF
tell application "Finder"
    tell disk "$MOUNTED_VOLUME_NAME"
        open
        set current view of container window to icon view
        set toolbar visible of container window to false
        set statusbar visible of container window to false
        set the bounds of container window to {160, 120, 880, 600}
        set viewOptions to the icon view options of container window
        set arrangement of viewOptions to not arranged
        set icon size of viewOptions to 128
        set text size of viewOptions to 14
        set background picture of viewOptions to file ".background:background.png"
        set position of item "$APP_NAME" of container window to {170, 250}
        set position of item "Applications" of container window to {520, 250}
        close
        open
        update without registering applications
    end tell
end tell
EOF

    sleep 1
fi

sync
hdiutil detach "$DEVICE" >/dev/null
DEVICE=""
MOUNT_DIR=""

hdiutil convert "$RW_DMG" \
    -ov \
    -format UDZO \
    -imagekey zlib-level=9 \
    -o "$OUTPUT_DMG" >/dev/null

if [[ -n "$SIGN_IDENTITY" ]]; then
    codesign --force --sign "$SIGN_IDENTITY" "$OUTPUT_DMG"
    codesign --verify --verbose=2 "$OUTPUT_DMG"
fi

echo "Created DMG at: $OUTPUT_DMG"
