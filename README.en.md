# fframes-starter-kit / One-click fframes environment

[中文](README.md)

One-command setup for a complete local fframes environment. All dependencies live inside `.deps/` (relative paths) — **no global env vars, no shell profile edits, no global skill installs**. The kit is self-contained and relocatable.

> **Make videos with an agent**: Open this repository as the working directory, tell your agent your video request, and mention `@fframes-video` to create a project like `projects/demo1`.
> **用 agent 做视频**：将本仓库作为工作目录，直接对你的 agent 说需求，并 `@技能 fframes-video`，即可创建类似 `projects/demo1` 的项目。

## Quick start

### Option A: GitHub Release zip (dependencies included)

1. Download and extract `fframes-starter-kit-v1.5.0-<os>-<arch>.zip` for your OS/arch.
2. Activate the environment in your current shell (once per new terminal):

   ```powershell
   # Windows PowerShell
   . .\env.ps1
   ```

   ```sh
   # macOS / Linux
   source ./env.sh
   ```

3. Create and render your first video:

   ```sh
   cargo fframes new my-video --yes
   cd my-video
   cargo run --release -- timeline
   cargo run --release -- render -o out.mp4
   ```

On Windows you still need **MSVC Build Tools** and **LLVM/libclang** installed at the OS level (cannot be bundled into the repo). If missing, run `.\setup.ps1 -InstallPrereqs`.

### Option B: git clone (setup downloads dependencies)

The git repo is only a few KB; `.deps/` is gitignored. `setup` idempotently downloads and stages everything into `.deps/`, including Rust itself (no pre-installed cargo needed).

```powershell
# Windows PowerShell
.\setup.ps1
. .\env.ps1
```

```sh
# macOS / Linux
./setup.sh
source ./env.sh
```

Common flags:

| Flag | Meaning |
| --- | --- |
| `-Verify` / `--verify` | Check staged files only, no downloads |
| `-Smoke` / `--smoke` | Also run `cargo fframes new` + `timeline`/`inspect`/`render` (slow) |
| `-UseSystemRust` / `--use-system-rust` | Reuse system cargo, skip rustup bootstrap into `.deps/` |
| `-InstallPrereqs` / `--install-prereqs` | Try installing OS-level prerequisites (Windows winget: LLVM; macOS Xcode CLT; Linux apt) |

## Layout

```
.cargo/config.toml               # shared target-dir + [install] root + relative [env]
.agents/skills/fframes-video/    # official fframes-video skill (cross-agent project dir)
setup.ps1 / setup.sh             # one-click install into .deps/
env.ps1 / env.sh                 # activate environment in current shell only
package.ps1 / package.sh         # build per-platform release zip with full .deps/
README.md / README.en.md
.gitignore
```

`target-dir = "shared-target"` in `.cargo/config.toml` is inherited by Cargo from parent directories, so all video subprojects created anywhere under this kit share one build cache instead of duplicating `target/`. It is kept separate from `.deps/` (immutable dependencies only) and excluded from release packages.

> Note: `cargo clean` in any subproject clears the entire shared target.

## Dependency matrix

| OS / arch | FFmpeg | Skia (`0.153.3`) | Rust |
| --- | --- | --- | --- |
| Windows x64 / arm64 | BtbN `autobuild-2026-10-31-12-59` FFmpeg 9.0 **shared** (`FFMPEG_DIR` + `LIBCLANG_PATH` + PATH) | `skia-binaries` prebuilt (`vulkan`) | rustup 1.100.1 in `.deps/` |
| macOS x64 / arm64 | `dmtrKovalenko/rust-ffmpeg-sys` `binaries-9.0.0` prebuilt **static** | `skia-binaries` prebuilt (`metal`) | rustup 1.100.1 in `.deps/` |
| Linux x64 / arm64 | `dmtrKovalenko/rust-ffmpeg-sys` `binaries-9.0.0` prebuilt **static** | `skia-binaries` prebuilt (`vulkan`) | rustup 1.100.1 in `.deps/` |

### Environment variables

All set in the current shell only:

| Variable | Windows | macOS / Linux |
| --- | --- | --- |
| `RUSTUP_HOME` / `CARGO_HOME` / `CARGO_INSTALL_ROOT` | `.deps/rustup`, `.deps/cargo`, `.deps` | same |
| `PATH` prefix | `.deps/cargo/bin`, `.deps/bin`, `.deps/ffmpeg/bin` | `.deps/cargo/bin`, `.deps/bin` |
| `FFMPEG_DIR` | `.deps/ffmpeg` | — (static prebuilt) |
| `LIBCLANG_PATH` | `C:\Program Files\LLVM\bin` | — |
| `FFMPEG_BINARIES_CACHE` | — | `.deps/ffmpeg-cache` |
| `FFMPEG_BINARIES_URL` | — | `file://<root>/.deps/ffmpeg-cache/{tag}/ffmpeg-{key}.tar.gz` |
| `SKIA_BINARIES_URL` | `file://E:/.../.deps/skia/{tag}/skia-binaries-{key}.tar.gz` (two slashes) | `file://<root>/.deps/skia/{tag}/skia-binaries-{key}.tar.gz` |

On Windows use exactly two slashes in `file://` URLs (`file://E:/...`); three slashes produce `/E:/...` and `os error 123`.

## Official skill

Vendored at `.agents/skills/fframes-video/` — the cross-agent project skills directory recognized by Claude Code, Cursor, Codex, OpenCode and others. It covers writing videos (brief/design → `render_frame` → `timeline`/`inspect`/`strip`/`frame`/`preview`/`render`), not OS environment setup. To install globally for your user account (opt-in):

```sh
npx skills add https://fframes.studio
```

## Pitfalls

- **Do not** `cargo build --release` the entire upstream fframes workspace: examples trigger FFmpeg source builds on Windows and Skia may fall back to source builds. Use standalone projects from `cargo fframes new`.
- On Windows do **not** enable `h264`/`h265`/`vpx`/`opus` codec features: the BtbN GPL shared DLLs already include libx264 etc.; enabling them triggers an FFmpeg source build and failure.
- `--fframes-path` on Windows writes raw backslashes into generated `Cargo.toml`, causing `invalid path url`; pass forward slashes `E:/...` if you must use a local path.
- For Chinese `<text>`, put a CJK font in `media/` (with `include_media_dir!`) and use font-family `Noto Sans SC` (not `Noto Sans SC Medium`, which fontdb fails to match).
- `frame.animate(&fframes::timeline!(...))` requires a reference `&`.
- GPU **rendering** relies on the Skia Vulkan/Metal backend; hardware **encoding** (`h264_nvenc`, etc.) is independent — CPU rendering can still use hardware encoders.
- After adding files to `media/`, touch `src/lib.rs` or `build.rs` to trigger `rerun-if-changed`.

## Packaging

```powershell
.\package.ps1
```

```sh
./package.sh
```

Produces `fframes-starter-kit-v1.5.0-<os>-<arch>.zip` containing repo files + full `.deps/` (excluding the mutable `target/` build cache), ready to upload to GitHub Releases. End users unzip and just run `env` — no dependency downloads required.
