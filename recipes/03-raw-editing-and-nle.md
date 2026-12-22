# 03 · 实拍自动粗剪与专业 NLE 工程导出

[← 返回菜谱目录](./README.md)

这两类场景完全在本地容器运行（内置 `whisper-cli` + `ggml-base-q5_1.bin` + FFmpeg），**无需配置任何云端生视频 API Key**，视频渲染与剪辑合成费用均为 **¥0**。

---

## 4. 日常实拍口播与 Vlog 自动粗剪

- **输入方式**：一句话 + 实拍原片（支持 `.mp4` / `.mov` / `.mkv` / `.webm` / `.m4v`，单文件最大 2 GiB）
- **先准备**：把手机或相机拍的原片放进安装目录 `./inbox/`（例如 `./inbox/vlog_raw.mp4`）
- **参考成本**：**¥0 云端费 · 0 API Key**
- **核心能力**：
  - 声明纯实拍（`is_ai_generated: false`）自动免打 AI 生成水印；
  - 内置 Whisper 本地词级转录，一键 `paper_edit` 自动删除口误、冷场与多余气口；
  - 同机位跳切自动叠加 1.15×–1.25× 眼线对齐微放大（`set_punch_in`），消除跳切生硬感，并支持随时 `undo` / `diff` 回滚。

### 一句话指令（中文）

```text
把 ./inbox/[vlog_raw.mp4] 按纯实拍原片（is_ai_generated: false 免 AI 水印）导入，跑一键 paper_edit 删口误和冷场、同机位跳切自动加眼线微放大，配清晰字幕和轻配乐直接出片。
```

### One-Sentence Prompt (English)

```text
Import ./inbox/[vlog_raw.mp4] as pure real footage (`source_origin: "raw_capture"`, `is_ai_generated: false` so no AI watermark is added), run `paper_edit` to remove silences and verbal stumbles, apply eye-line punch-ins on jump cuts, burn clean subtitles, add subtle BGM, and deliver the master MP4.
```

- **公开工具与选项**：`project_manage` · `import_shot_media` · `edit_timeline(transcript / paper_edit / patch / undo)` · `review_and_deliver(deliver_master)`

---

## 5. 自动化批量剪辑：强拍卡点混剪与导出专业工程

- **输入方式**：一句话 + 多段本地素材
- **先准备**：把多段空镜、探店、活动花絮或录屏视频放进 `./inbox/`
- **参考成本**：**¥0 云端费 · 0 API Key**（注：导出专业 NLE 工程 `export_nle` 为 Pro / 7 天试用功能；本地直接合片导出 MP4 社区版永久免费）
- **核心能力**：
  - 调用 `hunt_audio` 从公开免版权曲库（CC0 / PDM / CC-BY）检索匹配纯器乐并缓存到本地长期复用；
  - 按鼓点强拍自动吸附切点（`beat_snap`）输出节奏混剪；
  - 一键导出 **DaVinci Resolve（`.otio`）** 或 **Premiere Pro（`.xmeml`）** 非线性剪辑工程，方便进专业软件继续精调调色与特效。

### 一句话指令（中文）

```text
导入 ./inbox/ 里这几段实拍素材，用 hunt_audio 找一首免版权节奏感 BGM 自动按强拍卡点混剪成 30 秒成片，并顺便导出一份 [DaVinci .otio / Premiere .xml] 工程方便我二改。
```

### One-Sentence Prompt (English)

```text
Import the raw clips from ./inbox/, use `hunt_audio` to find a royalty-free upbeat instrumental track, assemble a 30-second beat-snapped montage, and also export a [DaVinci Resolve .otio / Premiere Pro .xmeml] project file for further finishing.
```

- **公开工具与选项**：`import_shot_media` · `voice_and_avatar(hunt_audio)` · `edit_timeline(patch / beat_snap / export_nle)` · `review_and_deliver`
