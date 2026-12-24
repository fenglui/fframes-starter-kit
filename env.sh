# Activate the fframes-starter-kit environment in the CURRENT shell only.
# No profile edits, no absolute paths baked into the repo.
# Usage: source ./env.sh

KIT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEPS="$KIT_ROOT/.deps"

export RUSTUP_HOME="$DEPS/rustup"
export CARGO_HOME="$DEPS/cargo"
export CARGO_INSTALL_ROOT="$DEPS"
export FFMPEG_BINARIES_CACHE="$DEPS/ffmpeg-cache"
export PATH="$DEPS/cargo/bin:$DEPS/bin:$PATH"
export SKIA_BINARIES_URL="file://$KIT_ROOT/.deps/skia/{tag}/skia-binaries-{key}.tar.gz"
export FFMPEG_BINARIES_URL="file://$KIT_ROOT/.deps/ffmpeg-cache/{tag}/ffmpeg-{key}.tar.gz"

echo "fframes-starter-kit activated: $KIT_ROOT"
