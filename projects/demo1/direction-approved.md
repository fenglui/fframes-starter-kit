# direction-approved.md · neon-tetra-laser-douyin

- 状态：**已定稿**（用户选择「视觉：读下当前交付目录的创意 @fframes-video」）。
- 视觉母题：y≈1020 水平「光学共振轴」贯穿 8 幕；字幕板统一 y=1470–1700、深色底 `#0B1018` 0.88 alpha；单一深蓝底 `#071018` + 琥珀（鸟嘌呤）/ 蓝（470 nm 泵浦）/ 绿（~550 nm 出射）/ 珊瑚（口径边界）四色分工。
- 口径约束（全链路）：封面、角标、徽标、字幕、标题均带「离体固定细胞 / 外加染料 / 外部泵浦 / 活体尚未验证」；禁「鱼会自己发激光」「证明/推翻」。

## 路由结果

- 视觉路线：fframes（Rust/SVG 程序化动画，8 幕独立 Scene，1080×1920 / 30fps）。
- 工程目录：`neon-tetra-laser-fframes/`；源即成片，`cargo build --release` + `render -o ..\neon-tetra-laser_成片.mp4` 可复现。
- 音频：**做音频**（8 段中文配音，对应 `vo/s01.wav`…`s08.wav`，已嵌入工程 `media/`；逐幕 `AudioMap::from([("sNN.wav", Second(0.)..Eof)])` 以实测 VO 长度对齐，无硬 atempo；无 BGM、无音效）。
- 8 幕分工：S01 钩子（鱼 + 三道门槛 + 活体未验证印章）→ S02 激光三件套 → S03 鸟嘌呤叠层≈多层布拉格镜 → S04 荧光素 + 470 nm 泵浦 → S05 约 550 nm 绿光 / 4 鱼 7 测点 → S06 部分有序仍可激射 → S07 作者展望与边界 → S08 收束与 DOI。
- 时长基准：按 `narr/narration.json` 的 `vo_len_s`（8 条 WAV 实测长度）合计 **111.36s / 3341 帧**；验收链 `timeline` → `inspect --every 0.5s` → `strip -n 8` → `frame` → `audio analyze` → `render -o ..\neon-tetra-laser_成片.mp4` → `ffprobe`（H.264 + AAC；响度目标约 -14 LUFS / 真峰值 ≤ -1 dBTP）。
