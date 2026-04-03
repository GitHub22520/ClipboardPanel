#!/bin/zsh
set -euo pipefail

if [[ $# -lt 2 ]]; then
    echo "Usage: $0 <app-path> <notary-profile>"
    exit 1
fi

APP_PATH="$1"
NOTARY_PROFILE="$2"
ZIP_PATH="${APP_PATH%.app}.zip"

ditto -c -k --keepParent "$APP_PATH" "$ZIP_PATH"
xcrun notarytool submit "$ZIP_PATH" --keychain-profile "$NOTARY_PROFILE" --wait
xcrun stapler staple "$APP_PATH"
