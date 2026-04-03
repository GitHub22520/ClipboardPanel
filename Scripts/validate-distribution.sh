#!/bin/zsh
set -euo pipefail

if [[ $# -lt 1 ]]; then
    echo "Usage: $0 <app-path>"
    exit 1
fi

APP_PATH="$1"

if [[ ! -d "$APP_PATH" ]]; then
    echo "App bundle not found: $APP_PATH"
    exit 1
fi

echo "== Info.plist =="
plutil -p "$APP_PATH/Contents/Info.plist"

echo
echo "== codesign verify =="
codesign --verify --deep --strict --verbose=2 "$APP_PATH"

echo
echo "== codesign details =="
codesign -dv --verbose=4 "$APP_PATH" 2>&1

echo
echo "== Gatekeeper assess =="
if spctl --assess -vv "$APP_PATH"; then
    echo "Gatekeeper assessment passed."
else
    echo "Gatekeeper assessment did not pass."
    echo "If the signature is ad-hoc or not notarized, this is expected for local development builds."
fi
