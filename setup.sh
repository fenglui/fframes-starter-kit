#!/usr/bin/env bash
# One-click setup for fframes-starter-kit (macOS / Linux).
# Stages everything into .deps/ relative to this file; never writes global env vars or shell profiles.
# Usage: ./setup.sh [--verify] [--smoke] [--use-system-rust] [--install-prereqs]

set -euo pipefail

KIT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEPS="$KIT_ROOT/.deps"
# shellcheck source=env.sh
source "$KIT_ROOT/env.sh"

VERIFY=false
SMOKE=false
USE_SYSTEM_RUST=false
INSTALL_PREREQS=false
for arg in "$@"; do
    case "$arg" in
        --verify) VERIFY=true ;;
        --smoke) SMOKE=true ;;
        --use-system-rust) USE_SYSTEM_RUST=true ;;
        --install-prereqs) INSTALL_PREREQS=true ;;
        *) echo "Unknown flag: $arg" >&2; exit 2 ;;
    esac
done

OS="$(uname -s)"
ARCH="$(uname -m)"
case "$ARCH" in
    x86_64|amd64) RUST_ARCH='x86_64' ;;
    aarch64|arm64) RUST_ARCH='aarch64' ;;
    *) echo "Unsupported arch: $ARCH" >&2; exit 1 ;;
esac
case "$OS:$RUST_ARCH" in
    Darwin:x86_64)  TARGET='x86_64-apple-darwin';      SKIA_EXTRA='metal';   FFMPEG_EXTRA='videotoolbox' ;;
    Darwin:aarch64) TARGET='aarch64-apple-darwin';     SKIA_EXTRA='metal';   FFMPEG_EXTRA='videotoolbox' ;;
    Linux:x86_64)   TARGET='x86_64-unknown-linux-gnu'; SKIA_EXTRA='vulkan';  FFMPEG_EXTRA='' ;;
    Linux:aarch64)  TARGET='aarch64-unknown-linux-gnu';SKIA_EXTRA='vulkan';  FFMPEG_EXTRA='' ;;
    *) echo "Unsupported platform: $OS/$ARCH" >&2; exit 1 ;;
esac

TOOLCHAIN='1.100.1'
SKIA_TAG='0.153.3'
SKIA_KEY='b7f043e0b1e2a850e702'
FFMPEG_TAG='binaries-9.0.0'
SKIA_FEATURES="ganesh-jpegd-jpege-pdf-svg-textlayout-${SKIA_EXTRA}-webpd-webpe"
SKIA_ASSET="skia-binaries-${SKIA_KEY}-${TARGET}-${SKIA_FEATURES}.tar.gz"
SKIA_ARCHIVE="$DEPS/skia/$SKIA_TAG/$SKIA_ASSET"
FFMPEG_KEY="${TARGET}-avcodec-avdevice-avfilter-avformat-gpl-swresample-swscale${FFMPEG_EXTRA:+-${FFMPEG_EXTRA}}-x264-x265"
FFMPEG_ARCHIVE="$DEPS/ffmpeg-cache/$FFMPEG_TAG/ffmpeg-${FFMPEG_KEY}.tar.gz"

fetch() {
    local url="$1" dest="$2"
    [[ -s "$dest" ]] && return
    mkdir -p "$(dirname "$dest")"
    echo "Downloading $url"
    curl --fail --location --silent --show-error --retry 3 -o "$dest" "$url"
}

if [[ "$VERIFY" == true ]]; then
    failed=0
    check() {
        if eval "$2"; then echo "OK   $1"; else echo "MISS $1"; failed=$((failed + 1)); fi
    }
    check "skill" "[[ -f '$KIT_ROOT/.agents/skills/fframes-video/SKILL.md' ]]"
    check "cargo ($TOOLCHAIN)" "[[ -x '$DEPS/cargo/bin/cargo' ]] && '$DEPS/cargo/bin/cargo' --version >/dev/null 2>&1"
    check "cargo-fframes" "[[ -x '$DEPS/bin/cargo-fframes' ]]"
    check "FFmpeg static archive" "[[ -s '$FFMPEG_ARCHIVE' ]]"
    check "Skia prebuilt archive" "[[ -s '$SKIA_ARCHIVE' ]]"
    if (( failed > 0 )); then echo "$failed check(s) failed. Run ./setup.sh first." >&2; exit 1; fi
    echo "All checks passed."
else
    # 1. Rust toolchain inside .deps/ (no global rustup / PATH changes)
    if [[ "$USE_SYSTEM_RUST" == false ]] && { [[ -x "$DEPS/cargo/bin/cargo" ]] && "$DEPS/cargo/bin/cargo" --version >/dev/null 2>&1; }; then
        : # local toolchain ready
    elif [[ "$USE_SYSTEM_RUST" == false ]]; then
        INIT="$DEPS/rustup-init"
        fetch "https://static.rust-lang.org/rustup/dist/${TARGET}/rustup-init" "$INIT"
        chmod +x "$INIT"
        echo "Bootstrapping rustup into .deps/"
        "$INIT" --no-modify-path -y --default-toolchain none
        "$DEPS/cargo/bin/rustup" toolchain install "$TOOLCHAIN" --profile minimal
        "$DEPS/cargo/bin/rustup" default "$TOOLCHAIN"
    fi

    # 2. OS-level prerequisites (cannot be relocated into the repo)
    if [[ "$OS" == "Darwin" ]] && ! xcode-select -p >/dev/null 2>&1; then
        if [[ "$INSTALL_PREREQS" == true ]]; then xcode-select --install || true; fi
        echo "WARN Xcode Command Line Tools missing; run: xcode-select --install" >&2
    fi
    if [[ "$OS" == "Linux" ]] && ! command -v cc >/dev/null 2>&1; then
        if [[ "$INSTALL_PREREQS" == true && "$(id -u)" -eq 0 ]]; then
            apt-get update && apt-get install -y build-essential pkg-config curl
        fi
        echo "WARN C toolchain missing; install build-essential pkg-config curl" >&2
    fi

    # 3. Prebuilt static FFmpeg + Skia archives (cached under .deps/, used via file:// URLs)
    fetch "https://github.com/dmtrKovalenko/rust-ffmpeg-sys/releases/download/${FFMPEG_TAG}/ffmpeg-${FFMPEG_KEY}.tar.gz" "$FFMPEG_ARCHIVE"
    fetch "https://github.com/rust-skia/skia-binaries/releases/download/${SKIA_TAG}/${SKIA_ASSET}" "$SKIA_ARCHIVE"

    # 4. cargo-fframes into .deps/bin (config.toml sets [install] root)
    if [[ ! -x "$DEPS/bin/cargo-fframes" ]]; then
        echo "Installing cargo-fframes into .deps/bin..."
        cargo install cargo-fframes --version 1.5.0 --locked
    fi

    echo "Setup complete. Activate with: source ./env.sh"
fi

if [[ "$SMOKE" == true ]]; then
    if [[ ! -d "$KIT_ROOT/smoke-video" ]]; then
        (cd "$KIT_ROOT" && cargo-fframes new smoke-video --yes)
    fi
    (cd "$KIT_ROOT/smoke-video" && cargo run --release -- timeline && cargo run --release -- inspect && cargo run --release -- render -o out.mp4)
    echo "Smoke test passed."
fi
