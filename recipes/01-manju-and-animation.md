# 01 · AI 漫剧与多风格动画

[← 返回菜谱目录](./README.md)

---

## 1. AI 漫剧与小说推文

- **输入方式**：纯一句话 · 零素材
- **参考成本**：2.5D 动态漫（`motion_comic`）¥0 视频渲染费；如需全动态视频按官方模型秒价计费
- **适用平台**：红果短剧、番茄漫剧、抖音、快手、Bilibili（9:16 竖屏或 16:9 横屏）
- **核心能力**：自动锁定 2D 国漫角色定妆与赛璐璐墨线画风；先用 ¥0 视频渲染费的 2.5D 动态漫配合漫画气泡、贴纸、速度线与角色配音试水，跑出数据后再升级全动态视频。

### 一句话指令（中文）

```text
用 2D 高燃国漫（manju_2d_cel）把这段「[粘贴网文高潮]」做成 60 秒竖屏漫剧，先用 2.5D 动态漫（motion_comic，¥0 视频渲染费）出片，配燃向配音、漫画气泡和番茄漫剧字幕打包。
```

### One-Sentence Prompt (English)

```text
Turn this story climax "[paste novel excerpt]" into a 60-second 9:16 vertical motion comic using the 2D cel-shaded style (`manju_2d_cel`) and $0 video-render 2.5D `motion_comic` mode, with comic speech bubbles, stylized narration/TTS, and platform-safe subtitles.
```

- **公开工具与选项**：`project_manage` · `workflow_run` · `manju_action` · `manju_2d_cel` · `motion_comic` · `review_and_deliver`

---

## 2. 多风格动画

- **输入方式**：纯一句话 · 零素材
- **参考成本**：官方模型直连计费（生图与视频前先报人民币价，确认后渲染）
- **内置 7 套非写实锁风预设**：
  - `manju_2d_cel`（2D 国漫赛璐璐）
  - `anime_2d_jp`（日漫 2D）
  - `guoman_3d_cg`（3D 国漫 CG）
  - `webtoon_manhwa`（韩漫条漫）
  - `ink_wash_guofeng`（水墨国风）
  - `clay_stopmotion`（黏土毛毡定格）
  - `pixar_3d_stylized`（皮克斯 3D 风格化）
- **核心能力**：锁定全片非写实美术体系，自动跳过写实真人胶片滤镜，防止镜头切换时画风漂移回真人。

### 一句话指令（中文）

```text
用 [水墨国风 / 日漫2D / 3D国漫 / 黏土定格 / 皮克斯3D] 画风把「[雪夜小狐狸提灯推开古寺门]」做成 45 秒短片，先出角色和场景定妆图给我确认，再报人民币价渲染。
```

### One-Sentence Prompt (English)

```text
Create a 45-second animated short about "[a little fox carrying a lantern to an ancient temple gate on a snowy night]" using the [ink_wash_guofeng / anime_2d_jp / guoman_3d_cg / clay_stopmotion / pixar_3d_stylized] visual preset. Show me the character and scene plates plus the cost forecast before rendering video.
```

- **公开工具与选项**：`project_manage` · `media_generate` · `billing_ledger` · `workflow_run`
