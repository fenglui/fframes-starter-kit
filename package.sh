#!/usr/bin/env bash
# Package the starter kit into a per-platform release zip containing repo files + full .deps/.
# Usage: ./package.sh [--no-setup]

set -euo pipefail

KIT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
NO_SETUP=false
[[ "${1:-}" == "--no-setup" ]] && NO_SETUP=true
[[ "$NO_SETUP" == true ]] || "$KIT_ROOT/setup.sh"

OS="$(uname -s | tr '[:upper:]' '[:lower:]')"
ARCH="$(uname -m)"
case "$ARCH" in x86_64|amd64) ARCH='x64' ;; aarch64|arm64) ARCH='arm64' ;; esac
ZIP="$(cd "$(dirname "$KIT_ROOT")" && pwd)/fframes-starter-kit-v1.5.0-${OS}-${ARCH}.zip"

if command -v zip >/dev/null 2>&1; then
    (cd "$KIT_ROOT" && zip -q -r "$ZIP" . \
        -x './.git/*' './shared-target/*' './.deps/rustup-init*' \
           './.deps/.tmp-ffmpeg/*' './.package-stage/*' './smoke-video/*')
else
    (cd "$KIT_ROOT" && tar -a -cf "$ZIP" \
        --exclude='./.git' --exclude='./shared-target' \
        --exclude='./.deps/rustup-init*' --exclude='./.deps/.tmp-ffmpeg' \
        --exclude='./.package-stage' --exclude='./smoke-video' .)
fi
echo "Created $ZIP"
