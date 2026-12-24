# 03 · 实拍自动粗剪与强拍卡点混剪成片

[← 返回菜谱目录](./README.md)

这两类场景完全在本地桌面客户端原生运行（内置 `whisper-cli` + `ggml-base-q5_1.bin` + FFmpeg），**无需配置任何云端生视频 API Key**，视频渲染与剪辑合成费用均为 **¥0**。

---

## 4. 日常实拍口播与 Vlog 自动粗剪

- **输入方式**：一句话 + 实拍原片（支持 `.mp4` / `.mov` / `.mkv` / `.webm` / `.m4v`，单文件最大 2 GiB）
- **先准备**：直接提供手机/相机原片的本机路径（原生桌面端支持全盘零拷贝直读，也支持放入本地 `inbox/` 目录）
- **参考成本**：**¥0 云端费 · 0 API Key**
- **核心能力**：
  - 声明纯实拍（`is_ai_generated: false`）自动免打 AI 生成水印；
  - 内置 Whisper 本地词级转录，一键 `paper_edit` 自动删除口误、冷场与多余气口；
  - 同机位跳切自动叠加 1.15×–1.25× 眼线对齐微放大（`set_punch_in`），消除跳切生硬感，并支持随时 `undo` / `diff` 回滚。

### 一句话指令（中文）

```text
把本机实拍原片 [填入视频本地路径，例如 D:\raw\vlog_raw.mp4] 按纯实拍原片（storage_mode: "auto", is_ai_generated: false 免 AI 水印）零拷贝导入，跑一键 paper_edit 删口误和冷场、同机位跳切自动加眼线微放大，配清晰字幕和轻配乐直接出片。
```

### One-Sentence Prompt (English)

```text
Import [local path to vlog_raw.mp4] zero-copy (`storage_mode: "auto"`, `source_origin: "raw_capture"`, `is_ai_generated: false` so no AI watermark is added), run `paper_edit` to remove silences and verbal stumbles, apply eye-line punch-ins on jump cuts, burn clean subtitles, add subtle BGM, and deliver the master MP4.
```

- **公开工具与选项**：`project_manage` · `import_shot_media` · `edit_timeline(transcript / paper_edit / patch / preview / undo)` · `review_and_deliver(deliver_master)`

---

## 5. 自动化批量剪辑：强拍卡点混剪直出成片

- **输入方式**：一句话 + 多段本地素材
- **先准备**：准备好本机多段空镜、探店、活动花絮或录屏视频路径（原生桌面端支持跨盘零拷贝直读，也可放进 `inbox/`）
- **参考成本**：**¥0 云端费 · 0 API Key**（本地多轨微调、540p 快览与合片导出无水印 MP4 社区版永久免费）
- **核心能力**：
  - 调用 `hunt_audio` 从公开免版权曲库（CC0 / PDM / CC-BY）检索匹配纯器乐并缓存到本地长期复用；
  - 按鼓点强拍自动吸附切点（`beat_snap`）输出节奏混剪；
  - 支持在多轨剪辑台叠加画中画、Typst 标题卡与点位音效，用 540p 局部快览秒级确认节奏后一键直出无水印成片。

### 一句话指令（中文）

```text
零拷贝导入 [填入本地素材目录或文件列表] 里这几段实拍素材，用 hunt_audio 找一首免版权节奏感 BGM 自动按强拍卡点混剪成 30 秒成片，先跑一段 540p 快览给我确认节奏再合成最终无水印 MP4。
```

### One-Sentence Prompt (English)

```text
Import the raw clips from [local folder or file paths] zero-copy (`storage_mode: "auto"`), use `hunt_audio` to find a royalty-free upbeat instrumental track, assemble a 30-second beat-snapped montage, render a quick 540p preview to confirm pacing, and deliver the final watermark-free master MP4.
```

- **公开工具与选项**：`import_shot_media` · `voice_and_avatar(hunt_audio)` · `edit_timeline(patch / preview)` · `review_and_deliver(deliver_master)`
