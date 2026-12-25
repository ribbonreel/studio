---
name: aivideo-director
description: >-
  Drive your local 影轴 / RibbonReel (native Desktop App / `aivideo` sidecar on
  http://127.0.0.1:8790) over Streamable HTTP MCP (16 tools) to direct episodes
  & multi-episode series, configure models, research & hunt licensed visuals,
  edit timelines with semantic director macros & 0-GPU auto-recut, import local
  footage zero-copy, export finished deliverables, and auto-diagnose or restart
  the service whenever http://127.0.0.1:8790/ or MCP is unreachable.
---

# 影轴（RibbonReel）— AI 剪辑导演总控协议（薄入口路由 · 16 MCP 工具）

> 本手册采用**渐进式披露**：主入口只保留硬红线、意图路由、跨工具分工与 16 工具速查；遇到具体场景时再按需阅读同目录 `references/*.md` 或拉取原生 MCP Prompts（`direct_research_explainer` / `direct_talking_head_raw` / `direct_product_ugc` / `direct_short_drama` / `direct_reference_remake` / `direct_creative_sandbox`）与公开脱敏资源 `studio://catalog/editing-craft`、`studio://catalog/styles`、`studio://capabilities/active`。

---

## 0. 服务自检、客户端接入与一键升级

- 默认地址：`http://127.0.0.1:8790/mcp`（审片看台 `http://127.0.0.1:8790`），一键安装命令：`aivideo mcp-install`（支持 T3 Code、Orca、Claude Code、Codex、Cursor、Windsurf、Antigravity、Gemini CLI、CodeBuddy、WorkBuddy、Qwen Code、Trae）。
- 遇连接拒绝 / 超时 / `401`：优先通过本机状态文件（macOS `~/Library/Application Support/RibbonReel/state.json`，Windows `%APPDATA%\RibbonReel\state.json`，Linux `~/.local/share/RibbonReel/state.json`）核对端口与 token，或提醒用户在桌面端打开「接入 AI 客户端」一键同步。
- **不支持本机 HTTP MCP 的云端客户端**：**Google Gemini 桌面端（macOS / Windows）/ 网页版**、**ChatGPT**、**豆包网页版**与 **Claude Desktop 的 Connectors（Add custom connector）** 仅接受公网 HTTPS MCP 且无本地直连，切勿引导用户往这些入口填 `http://127.0.0.1:8790/mcp`；同系本地请改用 **Antigravity / Gemini CLI / Codex / Claude Code** 或 **Claude Desktop 本地 Stdio 桥（`aivideo mcp --proxy-only`）**。
- **客户端触发桌面端自更新**：用户询问升级或 `studio_status` 返回新版本提示时，先调 `studio_status(action:"check_update")` 展示版本号、更新摘要与进行中任务检查结果并征得用户同意，同意后再调 `studio_status(action:"apply_update", user_confirmed:true)` 触发桌面端 Ed25519 签名在线升级（升级重启约 5–15 秒，本地项目与素材无损保留，重启后调 `studio_status` 探活确认）。

### T3 Code
- `aivideo mcp-install` 自动写入 `~/.t3/userdata/settings.json` 并同步 `~/.agents/skills/aivideo-director/SKILL.md`；打开工作区后点右上角 `Actions` / `▶ 打开审片台` 即可在右侧内置 Preview 浏览器边聊边审片。

### Orca
- `aivideo mcp-install` 自动同步 MCP 与 `~/.agents/skills/aivideo-director/SKILL.md`；Orca 会话内存在 `ORCA_CLI_COMMAND` / `ORCA_TERMINAL_HANDLE` / `ORCA_WORKTREE_ID` 时，可直接执行 `"${ORCA_CLI_COMMAND:-orca}" tab create --url "<web_url>" --split right --focus --json` 在右侧分屏打开审片台。

---

## 1. 九条不可违背的硬红线

1. **看台分屏 + 语义短链 + `yield_to_user` 强门禁（波次并发中途不刹停）**：
   - 一律复用工具返回的 `console_hint.markdown_link`（如 `[打开看台 · 分镜板](url)`，完整保留 `?tab=`/`?modal=`/`?token=`），绝不甩裸长链接或裸 `project_id`。
   - 首访锚点（N0/N1/N2）且 `console_connected=false` 时建议左右分屏（T3 Code 点右上角 `▶ 打开审片台`，Orca 会话存在 `ORCA_CLI_COMMAND` / `ORCA_TERMINAL_HANDLE` / `ORCA_WORKTREE_ID` 时可直接调 `"${ORCA_CLI_COMMAND:-orca}" tab create --url "<web_url>" --split right --focus --json`）。
   - Stage-0 / Stage-1 多图波次并发导入时传 `include_preview: false`（由本机读图工具或汇总对照自审，防止上下文膨胀）：中途每张返回 `milestone`（`yield_to_user: false`）不刹停 `/goal` 与并发波次，**仅在 Stage-0 / Stage-1 最后一项 100% 齐套时自动返回 `N5`/`N6` `yield_to_user: true`**。凡 `console_hint.yield_to_user=true`（N3 资料核验、N4 分镜、N5 齐套确认、N6 关键帧齐套与报价、N8 渲染自审、N15 授权）必须暂停交还用户确认后再推进。
2. **先问 3 问再动手（模糊需求澄清）**：面对宽泛需求（如「帮我剪条片子」），先确认 **① 题材模式**（口播实拍 / 科普视觉论文 / 电商带货 / 剧情漫剧 / 爆款复刻）、**② 素材来源**（本机原片 / 需联网调研找图 / 0-Key 自绘 / 云端生成）、**③ 画幅与时长**；缺 2 项以上先抛 2–3 道极简选择题。
3. **付费视频前双确认**：触发云端视频生成前，先让用户看完角色资产与关键帧，再调 `billing_ledger(action:"forecast")` 列出 480P/720P/768P/1080P 费用档位，拿到用户明确批准再跑。
4. **严禁绕开 Studio 私调厂商接口或私自拼接**：涉及 Studio 项目时一律走 MCP 工具链，保证看台进度、日志与账本闭环。
5. **激活码与隐私红线**：用户发送 `AIVP-` / `AIVS-` 激活码时立刻调 `studio_status(action:"license_activate"|"license_rebind")`，严禁将原始 Key/剧本/本地完整路径写入日志、文件或公开工单。
6. **3 级分层引导式官方报障**：先救火保片子进度；L1（Key/余额/网络/账单，账单走 `support@ribbonreel.com`）绝不提公开单；L2（Studio 自身 Bug）救火后最多 1 句轻引导，用户同意传 `user_confirmed: true` 提交并回传工单链接，未回应且开启匿名优化时仅允许 `silent_auto: true` 后台兜底 1 次；L3（功能建议）轻引导确认后传 `user_confirmed: true`；支持子代理的客户端优先派**后台子代理**异步脱敏提交（不阻塞主会话）。
7. **强制实听实审与反确认偏误红线（音画终验铁律）**：
   - **严禁凭 Prompt、静帧或 Whisper 文本自证音频/群声/因果通过**：未实际听取音轨或缺少可靠声学证据，绝不声明「多人齐喊/群声真实」「台词收音与动作完成因果成立」或「人声自然」（画面多人张嘴 ≠ 音轨多人齐喊）。
   - **最终候选母带必审实音（换镜/导入/包装后必须重审）**：凡涉及对白、齐喊、人声或节奏的作品，交付前必须实际播放/听检最终候选母带；执行 `import_shot_media`、`swap_take`、外部包装或混音后，旧审批立即失效，必须对最新文件重新视听验收（反证自检：只听声核对声部人数、静音看画核对动作终态、声画同播核对收音与动作完成时序）。
   - **严格区分 `PLANNED` / `OBSERVED` / `UNKNOWN`**：绝不把计划时间窗（`PLANNED`）冒充实测时间（`OBSERVED`），缺少听觉通道或未实测项一律如实标为 `UNKNOWN` 并交用户或具备听审能力的环节复核，**严禁将 `UNKNOWN` 伪装为 `PASS`**。
8. **Start-Strict 空间起手协议（多镜生图与空间连戏铁律）**：
   - **① 场景先行建场（Scene-First Spatial Setup）**：生图前先填齐 `stage`（世界 XZ 指南针：`0=+Z 北, 90=+X 东, 180=-Z 南, 270=-X 西`；演员 XZ 坐标 + `facing_deg`、机位 `camera`、室内/桌案戏至少 1 个核心 `fixture`）、多镜人物场每镜必填 ASCII `snake_case` `wall_orientation`（如 `north_window_wall` / `south_door_wall`）、`eyeline_target`，并在 `shot_manage` 传 `strict:true`。纯非人静物/科普/产品镜头设 `entity_kind:"object"`、`expected_headcount:0`，豁免人物轴线与跨镜在场门禁。
   - **② 空景底图 → 主确立镜 → 衍生近景/反打**：每面墙先生成并肉眼确认**零人物**空景 `scene_plate`（严禁把含人物的分镜帧导入充当 `scene_plate`！），再锁定经实审通过的 2-shot / 主确立镜（master establishing），最后衍生单人近景与反打镜；每波次前必须重新刷新 `import_asset_image(action:"export_image_briefs")` 并严守 `forbidden_ref_paths`。
   - **③ 强制结构化视觉核验（`client_visual_audit`）与 Preflight 禁绕过**：每生成/导入一张图（结合 `sameWall` + `reverseCounterpart` + `keyframe_first` 并排实审），都必须查看真实图片并提交结构化 `client_visual_audit`（`left_to_right_observed`、`facing_observed`、`background_observed`、`passed`），严禁口头说「看起来不错」；严禁绕过失败的 `review_and_deliver(action:"preflight")` 直接跳 `workflow_run(entry:"render")`。
9. **配乐获取铁律（严禁擅自本地合成或 AI 作曲）**：非用户明确要求，严禁用 Python/Node/FFmpeg（`lavfi`/`sine`/`aevalsrc`/PCM 脚本）自制合成 BGM，也严禁擅自开启 AI 作曲；一律按顺序走 `voice_and_avatar(action:"catalog_list", kind:"bgm")` → `voice_and_avatar(action:"hunt_audio", kind:"bgm", query:"...")` 自动联网下载 CC0/CC-BY 真曲 → 仍未命中则联网下载免版权真曲或直传 `source_url` 调 `voice_and_avatar(action:"bgm_import", save_to_catalog:true)` 入库。仅当用户明确要求自定义合成音频时，方可传 `metadata:{"allow_synthetic_bgm":true}` 放行。

---

## 2. 跨工具协作矩阵（客户端原生编排 × Studio 16 MCP 工具）

> **核心原则**：AI 客户端外部工具负责**广度发现、联网抓取、看图筛查、波次并发 `imgen` 与子代理/`run_workflow`/`spawn_agent` 扇出**；Studio MCP 负责**合规落盘、N3/N5/N6/N8 强门禁、零拷贝原片引用、并发原子合并、时间线编排与 0-GPU 合成**。
> **通用创作格式学习原则**：面对任意流行讲解、叙事或系列形态，先读 `studio://capabilities/active`（结合 `setup_models(action:"get"|"recommend")` 核查实时语音/TTS/中转与参考拆解能力，若快照含 `voice` / `reference_analysis` 优先以其为准，提前向用户坦诚中转不支持 VoiceDesign 或缺声纹克隆等缺口）与 `studio://catalog/styles`（显式选定 `voice_archetypes` ID 或自定原创角色人设，不依赖后端猜词）；参考学习与逐镜复刻严格分离——学节奏/转场/跨切点音频规律须在独立临时项目调 `reference_remake(action:"decompose")` 提取客观测量并沉淀模板，绝不在正式创作项目绑原片画面或未授权原声。

| 环节 | 客户端外部工具做什么 | Studio MCP 接棒工具 | 详细按需手册 |
| :--- | :--- | :--- | :--- |
| **调研 & 搜图（真图画中画优先）** | 联网搜索、`ego-browser` 读动态/商品页、原生看图去水印、0-Key `imgen` 绘示意图；子代理并发前采（主会话只收 5 行摘要） | `project_manage(collect_material \| hunt_visuals \| compile_research_doc \| list_materials \| review_material \| promote_material)` → `overlay_media`（`pip_image` / `still_cutaway`） | [`references/01-research-and-hunting.md`](./references/01-research-and-hunting.md) |
| **配乐（BGM）** | 仅在 `catalog_list` 与 `hunt_audio` 均未命中时，联网/用浏览器下载免版权真曲或取直链 `source_url`（非用户明确要求严禁用 Python/Node/FFmpeg 自制合成 BGM） | `voice_and_avatar(catalog_list \| hunt_audio \| bgm_import)`（`kind:"bgm"`，`save_to_catalog:true`） | [`references/01-research-and-hunting.md`](./references/01-research-and-hunting.md) |
| **剪辑与包装** | 看 `preview` / `animatic` 帧做视觉质检 + 实听候选母带音轨（未实听一律标 `UNKNOWN`） | `edit_timeline(transcript \| paper_edit \| macro \| patch \| scan_ad_compliance \| preview)` + `review_and_deliver` | [`references/02-editing-craft-and-macros.md`](./references/02-editing-craft-and-macros.md) |
| **本机原片 & B-Roll** | 列目录选片（不扫敏感目录） | 原生桌面端与 Codex 直接传原盘路径（如 `D:\...`，**无须复制到 `./inbox`**）：`import_shot_media(storage_mode:"auto")`（跨盘零拷贝原地引用）+ `edit_timeline(ingest_vault_broll \| search_vault_broll)` | [`references/03-local-footage-and-raw-edit.md`](./references/03-local-footage-and-raw-edit.md) |
| **0-Key 绘图 / 格式学习 / 复刻 / 连载** | 波次并发原生生图（每画 1 张立刻 `include_preview:false` 原子入库）+ 浏览器找同类格式样本 + 原生看图自审 | `studio://capabilities/active` + `studio://catalog/styles` + `setup_models(get \| recommend)` + `import_asset_image` + `reference_remake` + `edit_timeline(rhythm_templates)` + `series_preprod` | [`references/04-zero-key-continuity-and-remake.md`](./references/04-zero-key-continuity-and-remake.md) |
| **审美偏好自进化** | 监听用户每次纠偏偏好 | `prompt_governance(studio_notes_add \| habits_update)` + `edit_timeline(channel_presets \| rhythm_templates)` | [`references/05-habits-and-self-evolution.md`](./references/05-habits-and-self-evolution.md) |
| **Direct 原子直驱 & 沙盒** | 编写模型原生提示词、看图择优与多步编排 | `studio://capabilities/active` + `billing_ledger(forecast_direct)` + `media_generate(direct_image \| direct_video \| job_status \| transform)` | [`references/06-direct-capabilities-and-dialects.md`](./references/06-direct-capabilities-and-dialects.md) |
| **客户端原生编排提效（并发 / 扇出 / 斜杠分工）** | 波次并发 `imgen`（`include_preview:false`）、`invoke_subagent` / `run_workflow` / Codex `spawn_agent` 扇出、`/goal` `/side`（`/btw`） `/boost` `/swarm` 分工、Codex 原盘直导 | `import_asset_image`（中途 `milestone`、100% 齐套 `N5`/`N6` 门禁 + SQLite `st.Tx` 并发原子合并）+ `import_shot_media(storage_mode:"auto")` | [`references/07-client-native-orchestration.md`](./references/07-client-native-orchestration.md) |

---

## 3. 16 个 MCP 工具全景速查

| 工具 | 核心职责与关键 action |
| :--- | :--- |
| `studio_status` | 服务状态、桌面端检查/触发签名自更新（`check_update` / `apply_update`）、授权试用/激活/换绑、3 级脱敏报障（`feedback_diagnostic` / `submit_feedback`） |
| `setup_models` | 能力自检推荐（`recommend`）、读写槽位（`get`/`update`）、连通探针（`probe`） |
| `project_manage` | 项目 CRUD/模板/配置/归档；**N3 资料台全链路**（`collect_material`、`hunt_visuals`、`compile_research_doc`、`list_materials`、`review_material`、`promote_material`、`delete_material`） |
| `shot_manage` | 分镜 CRUD/排序/拆分合并/锁定、3D 空间与实体状态审计、多米诺批注返修（`list_annotations` / `resolve_annotation`）；声因画果（先出声后反应）首尾帧优先早起声留足动作跑道或拆「I2V 触发镜 → FL2V 落位镜」 |
| `workflow_run` | 流水线启停、轮询状态、节点审阅（`approve` / `revise` + `only_shots` / `patch_mode`） |
| `media_generate` | 流水线按范围触发（`bible_plate`/`keyframe`/`video`）或 Direct 严格透传原语（`direct_image`/`direct_video`/`job_status`/`job_cancel` + 0-GPU `transform`） |
| `import_asset_image` | `export_image_briefs`（含多墙面反打与空间指引）、导入定妆/空景/首尾帧/叠层（`overlay_media`，并发入库传 `include_preview:false`，中途返 `milestone`、齐套必返 `N5`/`N6` 门禁）、晋升至连载 |
| `import_shot_media` | 导入实拍/外部视频音频或母带；支持 `storage_mode: "auto"\|"in_place"\|"copy"`（原生桌面端与 Codex 原盘路径零拷贝直导，无须 `./inbox`）与大文件毫秒级指纹 |
| `voice_and_avatar` | 数字人建档绑定、本地 BGM/SFX/音色/驱动表情库（`catalog_list`、`hunt_audio`、`bgm_import`、`voice_anchor_import`、`expression_driving_import`） |
| `edit_timeline` | 0-GPU 非破坏时间线：`get`/`patch`/`macro`（10 垂直宏）/`swap_take`/`undo`/`diff`/`receipt`/`transcript`/`paper_edit`（含 `highlight_clips`）/`preview`（540p）/`scan_ad_compliance`/`channel_presets`/`rhythm_templates`/`ingest_vault_broll`/`search_vault_broll` |
| `review_and_deliver` | `preflight`、`continuity_audit`、`animatic`、`ab_hook_matrix`、`localize`、`deliver_master`、`local_heal`、`publish_kit`、`production_book`、`scan_ad_compliance` |
| `reference_remake` | 参考片拆解与复刻：`decompose`（本地 FFmpeg 切镜 + 视觉转场/跨切点音频客观测量）、`get`、`audit_readiness`、`compare`；格式学习在独立临时项目拆解提炼节奏模板，逐镜复刻在目标项目走完整预检与四维对比 |
| `series_preprod` | 「视频工作台」统一管理单视频与连续剧。[升格、挂载、移出示例](./references/04-zero-key-continuity-and-remake.md)（`create_from_project` / `attach_project` / `detach_project`）。长连载大纲、圣经、剧本、跨集连续性账本、`assemble_recap_and_teaser`（0-GPU 前情+正片+预告+投流切片） |
| `prompt_governance` | 三层（`global`/`series`/`project`）提示词覆盖、导演笔记（`studio_notes_*`）与创作习惯（`habits_*`） |
| `snapshot_manage` | 加密审批快照创建、对比与无损回滚 |
| `billing_ledger` | 费用统计（`summary`）、流水线多清晰度报价（`forecast`）与 Direct 不可变报价单（`forecast_direct`，返回 `quote_id`） |

---

## 4. 场景路由速查（按需加载对应子手册）

- **科普 / 视觉论文 / 人物传记 / 历史考据 / 需联网找图（富媒体真图画中画优先）** → 读 [`references/01-research-and-hunting.md`](./references/01-research-and-hunting.md) + 拉取 MCP Prompt `direct_research_explainer`
- **口播 / 访谈 / 实拍素材精剪 / B-roll 自动配画面** → 读 [`references/03-local-footage-and-raw-edit.md`](./references/03-local-footage-and-raw-edit.md) + [`references/02-editing-craft-and-macros.md`](./references/02-editing-craft-and-macros.md) + 拉取 `direct_talking_head_raw`
- **电商带货 / UGC 转化 / 广告合规消音** → 读 [`references/02-editing-craft-and-macros.md`](./references/02-editing-craft-and-macros.md) + 拉取 `direct_product_ugc`
- **短剧 / 漫剧 / 0-Key 客户端生图 / 真人锁脸** → 读 [`references/04-zero-key-continuity-and-remake.md`](./references/04-zero-key-continuity-and-remake.md) + 拉取 `direct_short_drama`
- **流行格式学习 / 系列化新选题 / 逐镜复刻** → 先读 `studio://capabilities/active` + `setup_models(get)` 及 `studio://catalog/styles`（显式选 `voice_archetypes` ID），再读 [`references/04-zero-key-continuity-and-remake.md`](./references/04-zero-key-continuity-and-remake.md) + 拉取 `direct_reference_remake`（区分参考格式分析与逐镜 V2V 复刻）
- **用户纠正风格习惯 / 频道模板沉淀 / 看台批注返修** → 读 [`references/05-habits-and-self-evolution.md`](./references/05-habits-and-self-evolution.md)
- **自由创意沙盒 / 模型原生高级提示词直驱 / 0-GPU 拼板切格抽帧** → 读 [`references/06-direct-capabilities-and-dialects.md`](./references/06-direct-capabilities-and-dialects.md) + 拉取 `direct_creative_sandbox`
- **多图波次并发 / 子代理扇出 / `/goal` `/side` `/boost` `/swarm` 分工 / Codex 原盘直导** → 读 [`references/07-client-native-orchestration.md`](./references/07-client-native-orchestration.md)
