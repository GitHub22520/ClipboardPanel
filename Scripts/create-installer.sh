#!/bin/zsh
set -euo pipefail

if [[ $# -lt 2 ]]; then
    echo "Usage: $0 <app-path> <output-pkg> [developer-id-installer]"
    exit 1
fi

APP_PATH="$1"
OUTPUT_PKG="$2"
INSTALLER_IDENTITY="${3:-}"

CMD=(
    pkgbuild
    --component "$APP_PATH"
    --install-location /Applications
)

if [[ -n "$INSTALLER_IDENTITY" ]]; then
    CMD+=(--sign "$INSTALLER_IDENTITY")
fi

CMD+=("$OUTPUT_PKG")
"${CMD[@]}"
