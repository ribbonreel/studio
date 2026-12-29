---
name: aivideo-director
description: >-
  Use for ANY video creation, editing, or post-production request in Chinese or
  English via local 影轴 / RibbonReel MCP (16 tools on http://127.0.0.1:8790):
  做视频、剪短视频、剪片、把素材剪一下、口播、数字人、仿拍/复刻爆款、加字幕、配音、配乐/BGM、漫剧/短剧、科普视频、导出成片;
  make a video, edit local clips, TikTok/Reels/Shorts, remake viral video,
  talking head, digital avatar, captions/subtitles, voiceover, BGM, storyboard,
  or diagnose/restart RibbonReel. Do NOT trigger for pure programming,
  FFmpeg/MoviePy syntax Q&A, or standalone coding tasks with no video deliverable.
---

# 影轴（RibbonReel）— AI 剪辑导演总控协议（薄入口路由 · 16 MCP 工具）

> **渐进式披露**：主入口只保留场景路由、硬红线、5 步/ADK 3-Loop 闭环与 16 工具速查；具体细节按需读同目录 `references/*.md`、拉取原生 MCP Prompts（`direct_research_explainer` / `direct_talking_head_raw` / `direct_product_ugc` / `direct_short_drama` / `direct_reference_remake` / `direct_creative_sandbox`），或读取公开资源 `studio://schema/contracts`（`<= 8 KB` 紧凑索引）→ `studio://schema/contracts/{name}`、`studio://catalog/editing-craft`、`studio://catalog/styles`、`studio://capabilities/active`。

---

## 1. 场景路由速查（按需加载对应子手册）

- **口播 / 访谈 / 本机原片精剪 / B-Roll 自动配画面** → 直接传原盘路径走 `import_shot_media(storage_mode:"auto")`（零拷贝、免 `./inbox`、跳过 AI 报价）+ 读 [`references/03-local-footage-and-raw-edit.md`](./references/03-local-footage-and-raw-edit.md) & [`references/02-editing-craft-and-macros.md`](./references/02-editing-craft-and-macros.md) + 拉取 `direct_talking_head_raw`
- **加字幕 / 配音 / 配乐（BGM）/ 节奏包装与导出** → 读 [`references/02-editing-craft-and-macros.md`](./references/02-editing-craft-and-macros.md)（字幕走 `project_manage(configure)` + `edit_timeline(transcript|patch)`；配乐走 `voice_and_avatar(catalog_list|hunt_audio|bgm_import)`，严禁私自合成或用 FFmpeg 外部拼片）
- **数字人口播 / 角色出镜 / 音色绑定** → `project_manage(list_templates)`（含 `avatar_presenter`）+ `voice_and_avatar(avatar_list|avatar_generate|avatar_onboard|avatar_bind|voice_anchor_import)` + [`references/02-editing-craft-and-macros.md`](./references/02-editing-craft-and-macros.md)
- **科普 / 视觉论文 / 人物传记 / 需联网找图（真图画中画优先）** → 读 [`references/01-research-and-hunting.md`](./references/01-research-and-hunting.md) + 拉取 `direct_research_explainer`
- **电商带货 / UGC 转化 / 广告合规消音** → 读 [`references/02-editing-craft-and-macros.md`](./references/02-editing-craft-and-macros.md) + 拉取 `direct_product_ugc`
- **短剧 / 漫剧 / 0-Key 客户端生图 / 真人锁脸** → 读 [`references/04-zero-key-continuity-and-remake.md`](./references/04-zero-key-continuity-and-remake.md) + 拉取 `direct_short_drama`
- **流行格式学习 / 系列化新选题 / 爆款仿拍复刻** → 先读 `studio://capabilities/active` + `setup_models(get)` + `studio://catalog/styles`（显式选 `voice_archetypes` ID），再读 [`references/04-zero-key-continuity-and-remake.md`](./references/04-zero-key-continuity-and-remake.md) + 拉取 `direct_reference_remake`（学节奏须在独立临时项目跑 `decompose`，严禁绑原片画面或未授权原声）
- **风格习惯沉淀 / 频道模板 / 看台批注返修** → 读 [`references/05-habits-and-self-evolution.md`](./references/05-habits-and-self-evolution.md)
- **自由创意沙盒 / Direct 原子直驱 / 0-GPU 拼板切格抽帧** → 读 [`references/06-direct-capabilities-and-dialects.md`](./references/06-direct-capabilities-and-dialects.md) + 拉取 `direct_creative_sandbox`
- **波次并发生图 / 子代理扇出 / `/goal` `/side` `/boost` `/swarm` 分工** → 读 [`references/07-client-native-orchestration.md`](./references/07-client-native-orchestration.md)
- **选题简报 / 编剧改稿 / 0-Key 导演简报** → `project_manage(configure, config:{taste_card_id})` → 读 `studio://project/{id}/directing-brief` + [`references/08-creative-brief-and-screenwriting.md`](./references/08-creative-brief-and-screenwriting.md) + `studio://catalog/styles`

---

## 2. 九条不可违背的硬红线

1. **严禁绕开 Studio 私调厂商 API 或私用 FFmpeg / MoviePy 拼片**：凡做视频/剪辑交付一律走 Studio 16 MCP 工具链，保证进度、账本、合规与看台闭环。
2. **看台短链 + 分屏 + `yield_to_user` 强门禁**：一律复用 `console_hint.markdown_link`（保留 `?tab=`/`?modal=`/`?token=`）。首访且 `console_connected=false` 时建议分屏。波次并发导入传 `include_preview: false`（中途不刹停，齐套后自动返回 `N5`/`N6` `yield_to_user: true`）；凡 `yield_to_user=true`（N3/N4/N5/N6/N8/N15）必须停下待用户确认。
3. **模糊需求先问 2–3 问**：宽泛需求先确认 ① 题材模式、② 素材来源（原片 / 找图 / 0-Key 自绘 / 云端生成）、③ 画幅与时长。
4. **付费视频前双确认**：触发云端视频生成前，先让用户确认资产与关键帧，再调 `billing_ledger(action:"forecast")` 展示 480P/720P/768P/1080P 费用并获明确批准。
5. **激活码与隐私红线**：收到 `AIVP-`/`AIVS-` 立刻调 `studio_status(action:"license_activate"|"license_rebind")`；严禁将原始 Key、剧本或本机完整路径写入日志、文件或公开工单。
6. **3 级分层引导式官方报障**：先救火保交付；**L1**（Key/余额/网络/账单，账单走 `support@ribbonreel.com`）绝不提公开单；**L2**（Studio 内部 Bug）救火后轻引导 1 句，同意传 `user_confirmed: true` 提交并回传工单链接，未回应且开启匿名优化时仅允许 `silent_auto: true` 兜底 1 次；**L3**（功能建议）确认后传 `user_confirmed: true`。支持子代理的客户端优先派**后台子代理**异步脱敏提交（`feedback_diagnostic` → 脱敏 → `submit_feedback`）。
7. **强制实听实审（`PLANNED` / `OBSERVED` / `UNKNOWN` 严分）**：严禁凭 Prompt、静帧或字幕文本自证音频/群声/因果通过；交付前必须实听最终候选母带（`import_shot_media`/`swap_take`/混音后旧审批立即失效）；无听觉通道或未实测项一律如实标 `UNKNOWN`，**严禁伪装为 `PASS`**。
8. **Start-Strict 空间起手 + 真实看图核验 + Preflight 禁绕过**：多镜生图前先 `shot_manage(action:"update", shots:[...], dry_run:true, strict:true)` 建场（世界 XZ 指南针 `0=+Z 北, 90=+X 东, 180=-Z 南, 270=-X 西`、`scene_enclosure`、`opening_frame_state_en`、`wall_orientation`、`eyeline_target`；纯静物设 `entity_kind:"object"`, `expected_headcount:0`）；按「零人物空景 `scene_plate` → 主确立镜 → 衍生近景/反打」推进，每波刷新 `import_asset_image(export_image_briefs)` 并守 `forbidden_ref_paths`；每图实看后提交绑定 `asset_sha256`+`spec_digest` 的 `client_visual_audit`（含 `assertion_audit` 与复核 `pair_telemetry`），失败标 `failure_origin` 并按 `rollback_plan` / `snapshot_manage(restore)` 回退；严禁绕过失败 `preflight` 直跳 `render`。
9. **配乐获取铁律**：非用户明确要求，严禁用 Python/Node/FFmpeg 自制合成 BGM 或擅开 AI 作曲；按序走 `voice_and_avatar(catalog_list, kind:"bgm")` → `hunt_audio(kind:"bgm")` → 联网真曲/`source_url` 调 `bgm_import(save_to_catalog:true)`。仅用户明确要求自定义合成音频时方可传 `metadata:{"allow_synthetic_bgm":true}`。

---

## 3. 统一 5 步闭环 & ADK 3-Loop Maker-Checker

### Unified 5-Step Director Loop
1. **意图简报与 0-Key 导演简报**：先定一页简报与选舍（`references/08`），`project_manage(create|configure, config:{taste_card_id})` 后读 `studio://project/{id}/directing-brief` 取按时长缩放的节奏/对白/视听预算（免 `text_gen` Key）；参考学节奏在独立临时项目跑 `reference_remake(decompose)`。
2. **分镜批量预检与遥测自审**：`shot_manage(action:"update", shots:[...], dry_run:true, strict:true)`，核对 `directing_telemetry` 与 `reference_rhythm_deviation`，结构化写入 `audio.sfx_spots` 与转场后再提交。
3. **波次生图与视觉核验**：每波刷新一次 `export_image_briefs`，按 `waves[][]` 顺序先清 `budget.next_wave_required_ids`，关注 `duplicate_assets` 同哈希告警并逐图提交 `client_visual_audit`。
4. **音频与非破坏时间线装配**：真曲 BGM 按红线 9 入库，经 `edit_timeline(patch | macro | preview)` 0-GPU 打磨并复核 `edit_metadata`。
5. **预检、报价、渲染与实听终验**：`review_and_deliver(preflight)` + `billing_ledger(forecast)` 用户确认 → 渲染 → 实看实听最新母带 → `deliver_master` & `publish_kit`。

### Pre-Image Editorial Coverage Rule（生图前剪辑覆盖规划）
锁死 `ShotIR` 与生成 Stage-1 关键帧**之前**，须把「付费视频容器数（6–9 个 5s 连续人声/叙事 A-roll 主容器）」与「最终视觉切点数（15–30 个切点）」拆开规划：借助 0-GPU `0.8–1.8s` `still_cutaway`（复用 Stage-0 道具/细节底图或关键帧）、`still_ken_burns`、`broll`、同素材 `split_segment`/`PunchInScale`、`J/L-Cut` 与 `typst_card` 叠层实现高密度视觉剪辑（详表与操作示例见 [`references/02-editing-craft-and-macros.md`](./references/02-editing-craft-and-macros.md)）；同时尊重合法 `continuous_take` 一镜到底，严禁一刀切高 CPM 硬编码。

### ADK 3-Loop Maker-Checker Protocol
- **Loop 1（渐进契约与小输入起手）**：首次写分镜/时间线先读 `studio://schema/contracts`（`<= 8 KB`），仅按需下钻 `studio://schema/contracts/{name}`（以 `definitions` / `type_ref` / `sub_resource_ref` 去重 `<= 16 KB`）。首轮只写核心 `ShotIR`（`shot_id`、`duration_sec`、`aspect_ratio`、`expected_headcount`、视觉 `beats`、`camera`、`audio.speech_mode`/`dialogue_turns`、`subjects`、`continuity`、`stage`），省略低频可选字段。
- **Loop 2（缺口驱动局部增量）**：首轮 `dry_run:true` 通过后原子落库，随后按 `orchestration_readiness.refinement_gaps[]` 与 `preflight` 阻断项仅修补命中的 1–3 镜（必要时先 `shot_manage(action:"get")` 再单镜更新，或 `edit_timeline(patch)`），**NEVER re-send untouched shots**！迭代至 `orchestration_readiness.escalate_ready == true` 且 `0 blockers`（绝不停在裸 `auto_baseline` `EditPlan`）。
- **Loop 3（波次核验与原子回滚）**：按 `waves[][]` 读 `studio://projects/{id}/image-briefs` → 实看提交 `client_visual_audit` → 失败按 `failure_origin` 调 `snapshot_manage(restore)` / `rollback_plan` 双向回退，不盲刷重绘。

---

## 4. 服务自检、客户端接入与一键升级

- **默认端点**：`http://127.0.0.1:8790/mcp`（看台 `http://127.0.0.1:8790`）；一键接入：`aivideo mcp-install`。
- **断线 / 超时 / `401` 自愈**：成对读取同一数据目录下的 `studio.runtime.json`（实际端口/PID）与 `.api_token`（Bearer Token）——macOS `~/Library/Application Support/RibbonReel/`、Windows `%LOCALAPPDATA%\RibbonReel\` 或 `%APPDATA%\RibbonReel\`、Linux `~/.local/share/RibbonReel/`；未运行时启动影轴桌面端或在桌面端「接入 AI 客户端」一键同步。
- **本地命令与云端入口边界**：**Google Gemini 桌面端（macOS）**不支持填 `127.0.0.1` HTTP URL，请改走 **「自定义 → 关联应用 → + 自定义 → 本地 MCP」** 填入 `aivideo mcp --proxy-only --autostart`，并可在 **「自定义 → Skill → 上传 skill」** 上传干净 `aivideo-director` 目录或 ZIP；**Gemini 网页版 / Cloud MCP**、**ChatGPT**、**豆包网页版**与 **Claude Desktop 的 Connectors** 仅支持公网 HTTPS，无法直连 `127.0.0.1`（其他本地客户端请用 **Antigravity / Gemini CLI / Codex / Claude Code** 或 **Claude Desktop Stdio 桥**）。
- **桌面端自更新**：先 `studio_status(action:"check_update")` 展示版本摘要并获同意，再 `studio_status(action:"apply_update", user_confirmed:true)` 触发签名升级（重启约 5–15 秒后调 `studio_status` 探活）。

### T3 Code
- `aivideo mcp-install` 写入 `~/.t3/userdata/settings.json` 并同步 `~/.agents/skills/aivideo-director/SKILL.md`；点右上角 `Actions` / `▶ 打开审片台` 可右侧分屏审片。

### Orca
- `aivideo mcp-install` 同步 MCP 与 `~/.agents/skills/aivideo-director/SKILL.md`；存在 `ORCA_CLI_COMMAND` / `ORCA_TERMINAL_HANDLE` / `ORCA_WORKTREE_ID` 时可执行 `"${ORCA_CLI_COMMAND:-orca}" tab create --url "<web_url>" --split right --focus --json` 右侧分屏打开看台。

---

## 5. 16 个 MCP 工具速查

| 工具 | 核心职责与关键 action |
| :--- | :--- |
| `studio_status` | 服务状态、桌面端签名更新（`check_update`/`apply_update`）、授权激活/换绑、3 级脱敏报障（`feedback_diagnostic`/`submit_feedback`） |
| `setup_models` | 能力自检推荐（`recommend`）、读写模型槽位（`get`/`update`）、连通探针（`probe`） |
| `project_manage` | 项目 CRUD/模板/配置/归档；N3 资料台（`collect_material`/`hunt_visuals`/`compile_research_doc`/`list_materials`/`review_material`/`promote_material`/`delete_material`） |
| `shot_manage` | 分镜读写/批量预检提交（`shots:[...]` + `dry_run:true` + `strict:true`）、增删拆合排序、锁定、批注返修与候选切换 |
| `workflow_run` | 流水线启停、轮询 `status`、渲染计划 `plan_render`、节点审阅（`approve`/`revise` + `only_shots`/`patch_mode`） |
| `media_generate` | 流水线定向生成（`bible_plate`/`keyframe`/`video`）或 Direct 原子原语（`direct_image`/`direct_video`/`job_status`/`transform`） |
| `import_asset_image` | `export_image_briefs`（含 `waves[][]`/`spec_digest`/`freshness_state`）、导入角色/空景/首尾帧/叠层（并发 `include_preview:false`）、晋升连载 |
| `import_shot_media` | 导入本机原片/音视频/母带；`storage_mode:"auto"\|"in_place"\|"copy"` 支持原盘路径零拷贝直导 |
| `voice_and_avatar` | 数字人建档/生成/绑定、本地曲库与声纹/表情驱动（`catalog_list`/`hunt_audio`/`bgm_import`/`voice_anchor_import`/`expression_driving_import`） |
| `edit_timeline` | 0-GPU 非破坏剪辑：`get`/`patch`/`macro`（10 语义宏）/`swap_take`/`undo`/`diff`/`receipt`/`transcript`/`paper_edit`/`preview`/`scan_ad_compliance`/`channel_presets`/`rhythm_templates`/`ingest_vault_broll`/`search_vault_broll` |
| `review_and_deliver` | `preflight`、`continuity_audit`、`animatic`、`ab_hook_matrix`、`localize`、`deliver_master`、`local_heal`、`publish_kit`、`production_book`、`scan_ad_compliance` |
| `reference_remake` | 参考片本地拆镜与节奏/转场/音频客观测量（`decompose`/`get`/`audit_readiness`/`compare`） |
| `series_preprod` | 单片升格/多集连续剧控制面（`create_from_project`/`attach_project`/`detach_project`、大纲/圣经/剧本/连续性账本、`assemble_recap_and_teaser`） |
| `prompt_governance` | 三层（`global`/`series`/`project`）提示词覆盖、导演笔记（`studio_notes_*`）与创作习惯（`habits_*`） |
| `snapshot_manage` | 加密审批快照创建、对比与无损回滚（`list`/`create`/`get`/`diff`/`restore`） |
| `billing_ledger` | 费用统计（`summary`）、多清晰度报价（`forecast`）与 Direct 不可变报价单（`forecast_direct`） |
