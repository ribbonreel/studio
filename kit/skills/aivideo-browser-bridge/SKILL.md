---
name: aivideo-browser-bridge
description: >-
  Optional ego-lite browser companion skill for AI Video Studio: scrape story
  references, product selling points, and literature, guide API key console
  setup, upload or bridge web-member clips via the native desktop inbox_dir /
  `/api/v1/inbox/upload` into `import_shot_media`, and prefill
  Douyin/Xiaohongshu publish drafts.
---

# AI Video Studio — 可选浏览器协作扩展（`ego-lite` Bridge）

> **可选能力说明**：AI Video Studio 核心功能 100% 走官方 API 与本地原生桌面客户端（内置 `aivideo` sidecar，监听 `http://127.0.0.1:8790`），不依赖本扩展。本 Skill 仅在用户主动要求用 **`ego-lite` (`ego-browser`)** 辅助采集参考素材/商品卖点/文献、领取 API Key、回流网页会员片段或预填发布草稿时启用。

## 安装与检查（可选）

- **检查是否已安装**：运行 `which ego-browser`（macOS/Linux）或 `ego-browser --version`；首次使用或升级后运行 `ego-browser skill` 读取当前版本操作手册。
- **官方下载**：官网 <https://lite.ego.app/> · 开源仓库 <https://github.com/citrolabs/ego-lite>（仓库内 `skills/ego-browser/` 提供 macOS / Windows 安装脚本与说明）。
- **Windows 快捷安装**：`winget install -e --id CitroLabs.EgoLite`
- **升级**：`ego-browser upgrade`

## 安全与合规硬红线（强制）

1. **绝不自动绕过任何验证或风控**：遇到登录验证、短信验证码、滑块拖动、CAPTCHA、Turnstile 或付款确认时，**立即暂停并 `handOff()` 交给用户人工完成**，严禁自动拖动或绕过。
2. **绝不自动点击公开发布**：抖音/小红书发布辅助**一律停在「存草稿」或由用户最终确认发布**。
3. **绝不记录或回显用户明文密码与 API Key**：帮用户打开控制台页面后，引导用户在 Studio Web「模型配置向导」中自行填入（自动加密落盘 `secrets.enc`）。

## 原生桌面客户端 Inbox 优先路径（默认）

原生桌面客户端内置受限收件箱目录 **`inbox_dir`**（即本机 `<data_dir>/inbox`，可通过桌面托盘/看台直接打开）并提供本地 HTTP 收件箱接口（均带 `Authorization: Bearer <STUDIO_API_TOKEN>`，若已开启回环免密则本机 `127.0.0.1` 免头）：

1. **上传至桌面端收件箱**：将 `ego-browser` 下载或导出的图片/音频/视频直接推送到 `POST http://127.0.0.1:8790/api/v1/inbox/upload`（`multipart/form-data`，字段名 `file`；支持 `.mp4/.mov/.mkv/.webm/.m4v/.mp3/.wav/.m4a/.png/.jpg/.jpeg/.webp`），响应返回包含 `filename` 与规范 `container_path` 的文件元数据；也可直接保存到原生桌面客户端的 `inbox_dir`。
2. **列出并获取规范路径**：随时调用 `GET http://127.0.0.1:8790/api/v1/inbox` 查看 `inbox_dir` 中已有素材清单，取返回的 `container_path`（或桌面端本地 `inbox_dir` 文件路径）传给各 MCP 导入工具的 `source_path`。

## 四大协作工作流

### 1. 参考素材、商品详情页卖点、文献与免版权配乐采集 -> Studio
- 使用 `ego-browser` 打开用户指定的公开参考页、商品详情页、论文/文章文献页、剧本灵感或分镜参考图。
- 提取文本大纲、核心卖点或文献要点后，调用 `series_preprod(action:"ingest_source")`、`research_materials(action:"collect")` 或 `prompt_governance(action:"studio_notes_add")` 写入项目资料台或导演笔记。
- 将用户授权使用的参考图/商品实拍图上传至 `POST http://127.0.0.1:8790/api/v1/inbox/upload`（或保存至桌面端 `inbox_dir`），通过 `GET http://127.0.0.1:8790/api/v1/inbox` 取得 `container_path` 后，调用 `import_asset_image(source_path:"<container_path>")` 或 `image_base64` 导入指定项目。
- 若 `voice_and_avatar(action:"catalog_list", kind:"bgm", query:"...")` 显示本地真实曲库未命中当前题材，可协助用户从免版税/CC0 音乐站挑 1 首匹配纯音乐上传至 `POST http://127.0.0.1:8790/api/v1/inbox/upload`（或放入 `inbox_dir`），再调 `voice_and_avatar(action:"bgm_import", project_id, source_path:"<container_path>", save_to_catalog:true, category:"...", tags:[...])` 绑定项目并永久沉淀进本地曲库供后续项目复用。

### 2. 模型平台 API Key 控制台向导
- 当用户尚未获取 DeepSeek / 阿里云百炼（通义万相）/ 快手可灵 / MiniMax / 火山方舟 / fal.ai（生图、视频及可选 `lipsync` 唇形修复）API Key 时，打开对应官方控制台页面并高亮指引到「API Key 管理」与「余额充值」页。
- 用户登录后自行创建 Key 并粘贴进 Studio `http://127.0.0.1:8790` 模型配置向导，随后调用 `setup_models(action:"probe")` 验证绿灯。

### 3. 实验性网页会员片段回流 -> `import_shot_media`
> **免责声明（Non-SLA Experimental Bridge）**：此工作流属于实验性辅助桥接，不提供任何稳定性 SLA，亦不承诺兼容第三方网页端改版或风控策略；所有登录、人机验证与生成确认必须由用户本人在浏览器中完成，并遵守对应平台服务条款。
- 用户在已登录的官方网页会员端（如可灵/海螺/即梦网页版）自行生成单镜 MP4 视频或配音音频后，通过 `POST http://127.0.0.1:8790/api/v1/inbox/upload` 上传或直接保存至原生桌面客户端 `inbox_dir`。
- 通过 `GET http://127.0.0.1:8790/api/v1/inbox` 确认文件并取得 `container_path` 后，调用 MCP 工具 **`import_shot_media`**:
  ```json
  {
    "project_id": "<pid>",
    "shot_key": "S03",
    "media_kind": "video",
    "source_path": "<container_path>",
    "rerun_downstream": true
  }
  ```
- Studio 会自动经 `ffprobe` 校验音视频流完整性、写入 SHA-256 不可变文件并晋升到 `S03`，随后以 0 云端费用重合成片与 `deliverable.zip`。

### 4. 发布包 -> 抖音 / 小红书草稿预填（止步存草稿）
- 先调用 `review_and_deliver(action:"publish_kit")` 确认已生成标题、文案、标签与封面图，或指导用户下载 `deliverable.zip` 解压至本地。
- 使用 `ego-browser` 打开抖音创作者服务平台或小红书创作服务平台上传页（若未登录则立即 `handOff()` 交给人工扫码登录）。
- 仅辅助预填标题、话题标签与简介，**停留在「保存草稿」页面并交回用户人工核查后自行点击发布**。
