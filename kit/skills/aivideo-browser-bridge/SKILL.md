---
name: aivideo-browser-bridge
description: >-
  Optional ego-lite browser companion skill for AI Video Studio: scrape story
  references, guide API key console setup, bridge web-member generated clips
  into `import_shot_media`, and prefill Douyin/Xiaohongshu publish drafts.
---

# AI Video Studio — 可选浏览器协作扩展（`ego-lite` Bridge）

> **可选能力说明**：AI Video Studio 核心功能 100% 走官方 API 与本地 Docker，不依赖本扩展。本 Skill 仅在用户主动要求用 **`ego-lite` (`ego-browser`)** 辅助采集参考素材、领取 API Key、导入网页会员已生成片段或预填发布草稿时启用。

## 安装与检查（可选）

- **检查是否已安装**：运行 `which ego-browser`（macOS/Linux）或 `ego-browser --version`；首次使用或升级后运行 `ego-browser skill` 读取当前版本操作手册。
- **官方下载**：官网 <https://lite.ego.app/> · 开源仓库 <https://github.com/citrolabs/ego-lite>（仓库内 `skills/ego-browser/` 提供 macOS / Windows 安装脚本与说明）。
- **Windows 快捷安装**：`winget install -e --id CitroLabs.EgoLite`
- **升级**：`ego-browser upgrade`

## 安全与合规硬红线（强制）

1. **绝不自动绕过任何验证或风控**：遇到登录验证、短信验证码、滑块拖动、CAPTCHA、Turnstile 或付款确认时，**立即暂停并 `handOff()` 交给用户人工完成**，严禁自动拖动或绕过。
2. **绝不自动点击公开发布**：抖音/小红书发布辅助**一律停在「存草稿」或由用户最终确认发布**。
3. **绝不记录或回显用户明文密码与 API Key**：帮用户打开控制台页面后，引导用户在 Studio Web「模型配置向导」中自行填入（自动加密落盘 `secrets.enc`）。

## 四大协作工作流

### 1. 参考素材、免版权配乐与故事灵感采集 -> Studio
- 使用 `ego-browser` 打开用户指定的公开参考页、剧本灵感或分镜参考图。
- 提取文本大纲后调用 `series_preprod(action:"ingest_source")` 或 `prompt_governance(action:"studio_notes_add")` 写入导演笔记。
- 将用户授权使用的参考图下载到宿主机 `./inbox/` 后，通过 `import_asset_image(source_path:"/data/inbox/...")` 或 `image_base64` 导入指定项目。
- 若 `voice_and_avatar(action:"catalog_list", kind:"bgm", query:"...")` 显示本地真实曲库未命中当前题材，可协助用户从免版税/CC0 音乐站挑 1 首匹配纯音乐下载到 `./inbox/`，再调 `voice_and_avatar(action:"bgm_import", project_id, source_path:"/data/inbox/...", save_to_catalog:true, category:"...", tags:[...])` 绑定项目并永久沉淀进本地曲库供后续项目复用。

### 2. 模型平台 API Key 控制台向导
- 当用户尚未获取 DeepSeek / 阿里云百炼（通义万相）/ 快手可灵 / MiniMax / 火山方舟 API Key 时，打开对应官方控制台页面并高亮指引到「API Key 管理」与「余额充值」页。
- 用户登录后自行创建 Key 并粘贴进 Studio `http://127.0.0.1:8790` 模型配置弹窗，随后调用 `setup_models(action:"probe")` 验证绿灯。

### 3. 实验性网页会员片段回流 -> `import_shot_media`
> **免责声明（Non-SLA Experimental Bridge）**：此工作流属于实验性辅助桥接，不提供任何稳定性 SLA，亦不承诺兼容第三方网页端改版或风控策略；所有登录、人机验证与生成确认必须由用户本人在浏览器中完成，并遵守对应平台服务条款。
- 用户在已登录的官方网页会员端（如可灵/海螺/即梦网页版）自行生成单镜 MP4 视频或配音音频后，将导出文件保存至宿主机 `./inbox/`（映射为容器内 `/data/inbox/<filename>`）。
- 调用 MCP 工具 **`import_shot_media`**:
  ```json
  {
    "project_id": "<pid>",
    "shot_key": "S03",
    "media_kind": "video",
    "source_path": "/data/inbox/s03_take.mp4",
    "rerun_downstream": true
  }
  ```
- Studio 会自动经 `ffprobe` 校验音视频流完整性、写入 SHA-256 不可变文件并晋升到 `S03`，随后以 0 云端费用重合成片与 `deliverable.zip`。

### 4. 发布包 -> 抖音 / 小红书草稿预填（止步存草稿）
- 先调用 `review_and_deliver(action:"publish_kit")` 确认已生成标题、文案、标签与封面图，或指导用户下载 `deliverable.zip` 解压至本地。
- 使用 `ego-browser` 打开抖音创作者服务平台或小红书创作服务平台上传页（若未登录则立即 `handOff()` 交给人工扫码登录）。
- 仅辅助预填标题、话题标签与简介，**停留在「保存草稿」页面并交回用户人工核查后自行点击发布**。
