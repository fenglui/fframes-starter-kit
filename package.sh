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
           './.deps/.tmp-ffmpeg/*' './.deps/cargo/registry/*' \
           './projects/demo1/neon-tetra-laser-fframes/*' './projects/demo1/vo/*' \
           './projects/demo1/*.mp4' './*.mp4' './strip.png' \
           './.package-stage/*' './smoke-video/*')
else
    (cd "$KIT_ROOT" && tar -a -cf "$ZIP" \
        --exclude='./.git' --exclude='./shared-target' \
        --exclude='./.deps/rustup-init*' --exclude='./.deps/.tmp-ffmpeg' \
        --exclude='./.deps/cargo/registry' \
        --exclude='./projects/demo1/neon-tetra-laser-fframes' \
        --exclude='./projects/demo1/vo' \
        --exclude='./projects/demo1/*.mp4' --exclude='./*.mp4' --exclude='./strip.png' \
        --exclude='./.package-stage' --exclude='./smoke-video' .)
fi
echo "Created $ZIP"
