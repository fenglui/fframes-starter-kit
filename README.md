# fframes-starter-kit / fframes 一键环境

[English](README.en.md)

一键安装并激活 fframes 的完整本地环境。所有依赖都放在仓库内的 `.deps/`（相对路径），**不修改系统/用户环境变量、不改 shell profile、不改全局 skills**，适合分发给他人或在不同机器间整体搬移。

> **用 agent 做视频 / Make videos with an agent**：将本仓库作为工作目录，直接对你的 agent 说需求，并 `@技能 fframes-video`，即可创建类似 `projects/demo1` 的项目。
> Open this repository as the working directory, tell your agent your video request, and mention `@fframes-video` to create a project like `projects/demo1`.

## 快速开始

### 方式 A：从 GitHub Release zip（最省事，依赖已打包）

1. 下载对应系统/架构的 `fframes-starter-kit-v1.5.0-<os>-<arch>.zip` 并解压。
2. 激活当前 shell 环境（每次新开终端都要执行一次）：

   ```powershell
   # Windows PowerShell
   . .\env.ps1
   ```

   ```sh
   # macOS / Linux
   source ./env.sh
   ```

3. 创建并渲染第一个视频：

   ```sh
   cargo fframes new my-video --yes
   cd my-video
   cargo run --release -- timeline
   cargo run --release -- render -o out.mp4
   ```

Windows 上仍需已安装 **MSVC Build Tools** 和 **LLVM/libclang**（系统级前置，无法放进仓库）；Release 里若缺失，运行 `.\setup.ps1 -InstallPrereqs` 安装。

### 方式 B：从 git clone（依赖在 setup 时下载）

仓库本身只有几 KB，`.deps/` 被 gitignore。setup 会幂等下载/安装全部依赖到 `.deps/`，并自动初始化 Rust（小白无需预装 cargo）。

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

常用参数：

| 参数 | 说明 |
| --- | --- |
| `-Verify` / `--verify` | 只做静态自检，不下载 |
| `-Smoke` / `--smoke` | 额外跑一次 `cargo fframes new` + `timeline`/`inspect`/`render`（较慢） |
| `-UseSystemRust` / `--use-system-rust` | 复用系统已装 cargo，跳过 `.deps/` 内的 rustup 初始化 |
| `-InstallPrereqs` / `--install-prereqs` | 尝试安装 OS 级前置（Windows winget: LLVM；macOS Xcode CLT；Linux apt） |

## 目录结构

```
.cargo/config.toml               # 共享 target-dir + [install] root + 相对 [env]
.agents/skills/fframes-video/    # 官方 fframes-video skill（跨 agent 通用目录）
setup.ps1 / setup.sh             # 一键安装到 .deps/
env.ps1 / env.sh                 # 仅当前 shell 激活环境
package.ps1 / package.sh         # 生成含完整 .deps/ 的分平台 release zip
README.md / README.en.md
.gitignore
```

`.cargo/config.toml` 里的 `target-dir = "shared-target"` 会被 Cargo 向上继承，因此在本仓库根目录下任意子目录创建的视频项目共享同一份编译产物，避免多会话、多项目重复占空间；`shared-target/` 与仅放不变依赖的 `.deps/` 分离，打包时排除。

> 注意：`cargo clean` 在任一子项目里会清掉整个共享 target。

## 依赖矩阵

| OS / arch | FFmpeg | Skia (`0.153.3`) | Rust |
| --- | --- | --- | --- |
| Windows x64 / arm64 | BtbN `autobuild-2026-10-31-12-59` FFmpeg 9.0 **shared**（`FFMPEG_DIR` + `LIBCLANG_PATH` + PATH） | `skia-binaries` 预编译包（`vulkan`） | `.deps/` 内 rustup 1.100.1 |
| macOS x64 / arm64 | `dmtrKovalenko/rust-ffmpeg-sys` `binaries-9.0.0` **静态**预编译包 | `skia-binaries` 预编译包（`metal`） | `.deps/` 内 rustup 1.100.1 |
| Linux x64 / arm64 | `dmtrKovalenko/rust-ffmpeg-sys` `binaries-9.0.0` **静态**预编译包 | `skia-binaries` 预编译包（`vulkan`） | `.deps/` 内 rustup 1.100.1 |

### 环境变量

全部只在当前 shell 中设置：

| 变量 | Windows | macOS / Linux |
| --- | --- | --- |
| `RUSTUP_HOME` / `CARGO_HOME` / `CARGO_INSTALL_ROOT` | `.deps/rustup`, `.deps/cargo`, `.deps` | 同左 |
| `PATH` 前置 | `.deps/cargo/bin`, `.deps/bin`, `.deps/ffmpeg/bin` | `.deps/cargo/bin`, `.deps/bin` |
| `FFMPEG_DIR` | `.deps/ffmpeg` | —（静态预编译） |
| `LIBCLANG_PATH` | `C:\Program Files\LLVM\bin` | — |
| `FFMPEG_BINARIES_CACHE` | — | `.deps/ffmpeg-cache` |
| `FFMPEG_BINARIES_URL` | — | `file://<root>/.deps/ffmpeg-cache/{tag}/ffmpeg-{key}.tar.gz` |
| `SKIA_BINARIES_URL` | `file://E:/.../.deps/skia/{tag}/skia-binaries-{key}.tar.gz`（两个斜杠） | `file://<root>/.deps/skia/{tag}/skia-binaries-{key}.tar.gz` |

Windows `file://` 必须恰好两个斜杠（`file://E:/...`），三个斜杠会被剥成 `/E:/...` 导致 `os error 123`。

## 官方 skill

已 vendor 到 `.agents/skills/fframes-video/`，Claude Code / Cursor / Codex / OpenCode 等主流 agent 均识别该通用项目目录。它负责「怎么写视频」（brief/design → `render_frame` → `timeline`/`inspect`/`strip`/`frame`/`preview`/`render`），不覆盖 Windows 环境搭建。

若希望安装到用户全局目录（可选）：

```sh
npx skills add https://fframes.studio
```

## 常见坑

- **不要** `cargo build --release` 全量编译 fframes 仓库源码：examples 在 Windows 上会触发 FFmpeg 源码构建，Skia 也可能退回源码编译。做视频用 `cargo fframes new` 生成的独立项目即可。
- Windows 下**不要**启用 `h264`/`h265`/`vpx`/`opus` 等 codec feature：BtbN GPL shared DLL 已含 libx264 等，启用会触发 FFmpeg 源码构建并失败。
- `--fframes-path` 在 Windows 上会把反斜杠原样写进生成的 `Cargo.toml`，导致 `invalid path url`；若必须用本地路径，请传正斜杠 `E:/...`。
- 中文 `<text>` 需要把中文字体放到 `media/`（配合 `include_media_dir!`），font-family 用 `Noto Sans SC`（不要带 `Medium` 后缀，fontdb 匹配不到）。
- `frame.animate(&fframes::timeline!(...))` 需要传引用 `&`。
- GPU **渲染**靠 Skia Vulkan/Metal 后端；硬件**编码**（`h264_nvenc` 等）与渲染独立，CPU 渲染也能用硬件编码器。
- 向 `media/` 新增文件后需 touch `src/lib.rs` 或 `build.rs` 以触发 `rerun-if-changed`。

## 打 Release 包

```powershell
.\package.ps1
```

```sh
./package.sh
```

产出 `fframes-starter-kit-v1.5.0-<os>-<arch>.zip`，包含仓库文本 + 完整 `.deps/`（但排除可变的 `target/` 编译缓存），上传 GitHub Release 即可让终端用户解压后只执行 `env` 使用，无需联网下载依赖。
