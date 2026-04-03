#!/bin/zsh
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
SOURCE_PNG="$ROOT_DIR/Resources/AppIcon.icns/clipboard.png"
OUTPUT_ICNS="$ROOT_DIR/Sources/ClipboardPanelKit/Resources/AppIcon.icns"

if [[ ! -f "$SOURCE_PNG" ]]; then
  echo "Source icon not found: $SOURCE_PNG" >&2
  exit 1
fi

TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/clipboardpanel-icon.XXXXXX")"
ICONSET_DIR="$TMP_DIR/AppIcon.iconset"

cleanup() {
  rm -rf "$TMP_DIR"
}
trap cleanup EXIT

mkdir -p "$ICONSET_DIR"

render_icon() {
  local size="$1"
  local scale="$2"
  local output_name="$3"
  local pixel_size=$(( size * scale ))

  sips -z "$pixel_size" "$pixel_size" "$SOURCE_PNG" --out "$ICONSET_DIR/$output_name" >/dev/null
}

render_icon 16 1 "icon_16x16.png"
render_icon 16 2 "icon_16x16@2x.png"
render_icon 32 1 "icon_32x32.png"
render_icon 32 2 "icon_32x32@2x.png"
render_icon 128 1 "icon_128x128.png"
render_icon 128 2 "icon_128x128@2x.png"
render_icon 256 1 "icon_256x256.png"
render_icon 256 2 "icon_256x256@2x.png"
render_icon 512 1 "icon_512x512.png"
render_icon 512 2 "icon_512x512@2x.png"

iconutil -c icns "$ICONSET_DIR" -o "$OUTPUT_ICNS"

echo "Generated app icon at: $OUTPUT_ICNS"
