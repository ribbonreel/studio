---
name: aivideo-browser-bridge
description: >-
  Optional ego-lite browser companion skill for 影轴 / RibbonReel: scrape story
  references, product selling points, and literature into project_manage
  research materials, discover user-confirmed format-study reference clips for
  isolated reference_remake(action:"decompose") structure/rhythm analysis,
  guide API key console setup, bridge newly downloaded web-member clips via
  native direct local paths or inbox_dir / /api/v1/inbox/upload into
  import_shot_media, and prefill Douyin/Xiaohongshu publish drafts.
---

# 影轴（RibbonReel）— 浏览器伴侣扩展 Skill（ego-lite 协作桥）

> **安装前提**：本扩展 Skill 依赖本机已安装并启用 `ego-browser`（ego-lite）浏览器自动化能力；主导演编排仍以 `aivideo-director`（16 个 MCP 工具）为准。

## 安全与授权红线（强制）

1. **严禁自动绕过验证码 / 滑块 / 登录与支付确认**：遇登录、人机滑块、风控弹窗或充值确认时，立刻暂停并交还用户手动完成，再继续后续步骤。
2. **严禁抓取或回显密钥 / Cookie / 密码**：引导用户前往厂商控制台创建 API Key 时，只做页面导航与操作指引，让用户自行复制并粘贴进 Studio 设置向导；严禁读取浏览器保存的明文密码或打印任何密钥。
3. **严禁代点最终「发布 / 付款」按钮**：抖音 / 小红书 / B 站 / YouTube 发布助手只能做到**上传成品视频 + 填入标题/正文/话题标签并停在草稿/预览页**，由用户亲自核对后点击发布。
4. **严禁绕过反爬风控或擅自宣称原声克隆授权**：浏览器发现公开参考样本时严禁绕过登录、滑块、验证码或反爬限制；未经权利人明确授权，严禁将参考片原声导入声纹克隆或宣称已获原声/肖像克隆授权。

## 原生桌面客户端路径策略（全盘零拷贝直读 + Inbox 兜底）

1. **本机已有素材（默认直读，无需拷贝）**：原生桌面客户端支持安全直读本机任意磁盘路径（如 `D:\...`、`~/Downloads/...`，内置敏感凭据路径拦截）；调用 `import_shot_media(source_path, storage_mode:"auto")` 时，同盘走硬链接/APFS clonefile，跨盘自动原地引用（0 字节重复拷贝）。
2. **浏览器刚下载的网页素材 / 受限目录模式（Inbox 兜底）**：若刚从网页导出文件或运行在 `allow_local_paths: false` 受限目录模式，可推送至 `POST http://127.0.0.1:8790/api/v1/inbox/upload`（`multipart/form-data`，字段名 `file`；带 `Authorization: Bearer <STUDIO_API_TOKEN>`，回环免密可省略）或保存到 `<data_dir>/inbox`，再通过 `GET http://127.0.0.1:8790/api/v1/inbox` 获取规范素材路径传入各 MCP 导入工具的 `source_path`。

## 五大协作工作流

### 1. 参考素材、商品详情页卖点、文献与免版权配乐采集 -> Studio
- 使用 `ego-browser` 打开用户指定的公开参考页、商品详情页、论文/文章文献页、剧本灵感或分镜参考图。
- **文本/文献/卖点落盘**：
  - 公开网页文章可直接调 `project_manage(action:"compile_research_doc", project_id, material:{source_url:"..."})`（自动抓取正文 + N3 数字论据核验 + 四源预算）；
  - 需登录后才能看的商品页/动态页，由 `ego-browser` 提取提炼要点后调用 `project_manage(action:"collect_material", project_id, material:{material_type:"document", title, source_url, source_site, purpose, summary, excerpt, content_markdown, shot_keys})`、或 `series_preprod(action:"ingest_source")` / `prompt_governance(action:"studio_notes_add")` 写入项目资料台（严禁把整篇网页原文直接粘贴刷屏主对话）。
- **参考图落盘与晋升**：
  - 优先调 `project_manage(action:"hunt_visuals", project_id, ...)` 检索零 Key 商用安全图（Wikimedia/NASA）；
  - 需采集指定网页参考图时，调 `project_manage(action:"collect_material", project_id, material:{material_type:"image", title, source_url, image_url|source_path|image_base64, source_site, purpose, shot_keys})` 进入 N3「参考素材」看台，待用户采纳后通过 `project_manage(action:"promote_material", project_id, material:{key, target_type:"overlay_media"|"scene_plate"|"prop_plate"|"character_plate"|"keyframe_first"})` 晋升。
- **配乐获取铁律（真曲优先，禁擅自合成）**：先查 `voice_and_avatar(action:"catalog_list", kind:"bgm")` → 未命中先调 `voice_and_avatar(action:"hunt_audio", kind:"bgm", query:"...")` 自动联网下载 CC0/CC-BY 真曲 → 仍需手动挑免版权真曲时用浏览器下载（或获取真曲直链 `source_url`）后调 `voice_and_avatar(action:"bgm_import", project_id, source_path|source_url, save_to_catalog:true, category, tags)` 永久沉淀进本地曲库；**非用户明确要求，严禁用 Python/Node/FFmpeg（`lavfi`/`sine`/`aevalsrc`/PCM 脚本）自制合成 BGM 或擅自开启 AI 作曲**。

### 2. 模型平台 API Key 控制台向导
- 当用户尚未获取 DeepSeek / 阿里云百炼（通义万相）/ 快手可灵 / MiniMax / 火山方舟 / fal.ai API Key 时，打开对应官方控制台并指引到「API Key 管理」与「余额充值」页。
- 用户登录后自行创建 Key 并粘贴进 Studio `http://127.0.0.1:8790` 模型配置向导，随后调用 `setup_models(action:"probe")` 验证绿灯。

### 3. 网页会员站生视频桥接（即梦 / 可灵 / 海螺网页端 -> Studio 精剪交付）
- 用户选择用已有网页会员站生成视频片段时，先在 Studio 跑完分镜与关键帧（`export_image_briefs`），将对应首帧图与提示词填入网页端并交还用户点生成。
- 下载生成的 `.mp4` 后，原生桌面端可直接把下载路径传给 `import_shot_media(project_id, shot_key:"S01", source_path:"...", storage_mode:"auto", rerun_downstream:false)`（受限目录模式走 `/api/v1/inbox/upload`），全镜导入后由 Studio 统一完成 0-GPU 合成、配音混音、字幕与成品交付。

### 4. 一键预填分发草稿（抖音 / 小红书 / B 站 / YouTube）
- 先调用 `review_and_deliver(action:"publish_kit", project_id)` 产出平台适配成品 MP4、封面图与 `publish_kit.json`（标题、正文、话题标签）。
- 在 `ego-browser` 打开目标创作者发布页（已登录态），上传成品视频与封面，填入标题、描述与标签，停留在草稿预览页并提醒用户人工复核后点击发布。

### 5. 格式参考发现与合规入库（浏览器发现 -> 隔离拆解做纯结构/节奏客观学习）
- 面对用户希望学习的任意流行讲解、叙事或系列创作形态，外层 AI 导演可使用 `ego-browser` 在公开站点搜索并浏览 1~N 条同类参考样本，向用户简述候选样本特征并**先获得用户确认**（遇登录、滑块、验证码或反爬风控立即暂停交还用户，绝不绕过）。
- 用户确认并合规获取本机参考素材后，先用 `project_manage(action:"create")` 创建与正式创作项目隔离的临时调研项目 `study_pid`，再通过**原生桌面端本机直读路径**（或受限目录模式先上传至 `/api/v1/inbox/upload` 取得 Inbox 规范路径）逐条传入：
  `reference_remake(action:"decompose", project_id:study_pid, source_path:"...")`。
- 从返回 `blueprint.result.shots[]` 汇总每条样本的客观切镜时长、真实视觉转场（`transition_in`）与跨切点音频关系（`audio_relation`），可顺手调用 `edit_timeline(action:"rhythm_templates", template_op:"save", project_id:study_pid, ...)` 沉淀节奏模板，再切回干净的正式项目由 AI 导演自主设计全新选题、原创主讲人与声线；**绝不**在正式项目自动绑定参考片画面/动作，**绝不**将未授权参考原声导入声纹克隆或宣称拥有原声克隆授权。
