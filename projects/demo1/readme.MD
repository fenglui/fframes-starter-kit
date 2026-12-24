# demo1 · 制作流程 / Production Workflow

> **最简用法 / Quickest path**：将本仓库作为工作目录，直接对你的 agent 说需求，并 `@技能 fframes-video`，即可创建类似 demo1 的项目。
> Open this repository as the working directory, tell your agent your video request, and mention `@fframes-video` to create a project like demo1.

本目录保留 demo1 的需求与事实文档；成片工程（由 `fframes-video` 技能生成的 Rust/SVG 项目）与原始配音不入库，按下面流程在本地重建。

Docs: requirements, facts, and approved direction. The generated fframes project and raw VO are not tracked; rebuild locally with the workflow below.

## 需求文档 / Source docs

| 文件 | 用途 |
|---|---|
| `spec.md` | 选题、口径红线、8 镜定式、交付规范 |
| `direction-approved.md` | 已定稿视觉方案、音频与时长基准、验收链 |
| `product-facts.md` | 论文事实核对与禁用表述 |
| `导演稿.md` / `解说稿.md` | 分镜创意与逐幕配音/字幕文案 |
| `narr/narration.json` | 唯一事实源：`vo_len_s`、`vo`、`caption`、`visual` |
| `article/source.md` | 原始新闻稿要点 |

## 制作流程 / Production steps

1. **激活环境 / Activate kit env**（在仓库根目录）:
   `powershell: . .\env.ps1`（macOS/Linux: `source ./env.sh`）
2. **读规范 / Read the skill**: `.agents/skills/fframes-video/SKILL.md`（及 `references/`）。
3. **生成工程 / Scaffold project**（在 `projects/demo1/` 下）:
   `cargo-fframes new neon-tetra-laser-fframes --format portrait --fps 30 --backend skia-vulkan --yes`
4. **准备素材 / Stage media** into `neon-tetra-laser-fframes/media/`:
   - `vo/s01.wav`…`s08.wav`（24 kHz 单声道，实测时长见 `narr/narration.json` 的 `vo_len_s`）
   - 中文字体 `Noto Sans SC`（`font-family` 用 `Noto Sans SC`，不要带 `Medium` 后缀）
5. **实现 8 幕 / Implement 8 scenes** in `src/lib.rs`:
   - 按 `direction-approved.md` 的视觉母题（y≈1020 光学共振轴、y=1470–1700 字幕板 `#0B1018` 0.88 alpha、深蓝底 `#071018` + 琥珀/蓝/绿/珊瑚四色）
   - 按 `vo_len_s` 逐幕设 `Duration::Seconds`，`Video::duration() = Duration::Auto`，每幕 `AudioMap::from([("sNN.wav", Second(0.)..Eof)])`
   - 字幕取 `src/captions.rs` 的 `CAPTIONS`（来自 `narr/narration.json` 的 `caption`，`｜` 硬断 ≤2 行）；`frame.animate(&timeline!(...))` 需传引用
6. **验收 / Verify**（在 `neon-tetra-laser-fframes/` 下，加 `--offline` 可跳过联网）:
   ```
   cargo run --release -- timeline
   cargo run --release -- inspect --every 0.5s
   cargo run --release -- strip -n 8 --width 360
   cargo run --release -- frame 1s,50%,end
   cargo run --release -- audio analyze
   cargo run --release -- render -o ..\neon-tetra-laser_成片.mp4
   ffprobe -v error -show_entries format=duration,size -show_entries stream=codec_name,width,height,r_frame_rate -of default=noprint_wrappers=1 ..\neon-tetra-laser_成片.mp4
   ```
7. **口径复核 / Boundary check**: 封面、角标、字幕、标题全链路带「离体固定细胞 / 外加染料 / 外部泵浦 / 活体尚未验证」；禁「鱼会自己发激光」「证明/推翻」。

## 注意 / Notes

- 逐幕 `Duration::Seconds` 在 30fps 会向下取整帧数，实际成片 111.30s / 3339 帧，与文档 111.36s / 3341 帧相差 2 帧；若需严格一致，用帧数表达时长。
- 生成工程时务必先激活 kit env，否则系统 `SKIA_BINARIES_URL` 可能触发 Skia 源码构建失败。
- 根目录 `.cargo/config.toml` 的 `shared-target` 自动为本项目复用编译缓存；`covers/` 待产出。
