#!/bin/zsh
set -euo pipefail

if [[ $# -lt 2 ]]; then
    echo "Usage: $0 <app-path> <developer-id-application>"
    exit 1
fi

APP_PATH="$1"
SIGN_IDENTITY="$2"

codesign \
    --force \
    --deep \
    --options runtime \
    --timestamp \
    --sign "$SIGN_IDENTITY" \
    "$APP_PATH"

codesign --verify --deep --strict --verbose=2 "$APP_PATH"
