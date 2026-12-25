# 01 · 外部调查、搜图猎手、N3 核验与富媒体真图画中画手册

> 适用于：科普视觉论文、人物传记、历史考据、新闻解说、电商卖点拆解等需要外部真实资料与高质感视觉配图的项目。

## 1. 跨工具分工原则（外部广度前采 → Studio 合规落盘）

| 环节 | 客户端外部工具做什么 | Studio MCP 接棒做什么 |
| :--- | :--- | :--- |
| **文字调研与事实核查** | `search_web` / WebFetch 查权威来源；`ego-browser` 读带登录态的商品详情页、动态网页或论文页 | `project_manage(action:"compile_research_doc", ...)`（纯 Go 抓网页/解 PDF + N3 数字论据核验）或 `project_manage(action:"collect_material", material:{material_type:"document", ...})` |
| **富媒体真图 / 示意图前采（画中画首选）** | 联网检索真实高清照片 + 客户端多模态看图剔除水印/低清/错图；或用客户端 $0 原生 `imgen` 生成无版权风险的高质感结构示意图/剖面图（并发波次传 `include_preview:false`） | `project_manage(action:"hunt_visuals", ...)`（零 Key 查 Wikimedia Commons / NASA，或 BYOK Pexels/Pixabay，自动写 `attribution_ledger.json`）或 `project_manage(action:"collect_material", material:{material_type:"image", ...})` → `promote_material(target_type:"overlay_media")` |
| **免版权配乐（BGM）** | 仅在曲库与自动采掘均未命中时，联网/用浏览器下载免版权真曲或取直链 `source_url`（非用户明确要求严禁用 Python/Node/FFmpeg 合成 BGM） | `voice_and_avatar(action:"catalog_list", kind:"bgm")` → `voice_and_avatar(action:"hunt_audio", kind:"bgm", query:"...")` → `voice_and_avatar(action:"bgm_import", save_to_catalog:true)` |
| **人工核验（N3 强门禁）** | 汇总 5 行要点 + 给出 N3 看台短链（`yield_to_user: true`），严禁把整篇网页原文糊进主对话 | 用户在「参考素材」看台采纳/驳回并写备注，或通过 `project_manage(action:"review_material")` 确认 |
| **晋升进入资产墙或时间线** | 根据用途选择目标槽位（科普画中画/切镜真图优先走 `overlay_media`） | `project_manage(action:"promote_material", material:{key:"...", target_type:"overlay_media"\|"scene_plate"\|"prop_plate"\|"character_plate"\|"keyframe_first"})` |

## 2. 子代理并行前采模式（保护主会话上下文）

当客户端支持派生后台子代理（`invoke_subagent` / `run_workflow` / Codex `spawn_agent`）时，遇到需要调研的题材**优先并发派 1~2 个轻量调研子代理**：
- **子代理 A（文献考据）**：联网核实核心事实/数据，调用 `compile_research_doc` 或 `collect_material(material_type:"document")`，仅向主导演返回 5 行摘要 + `material_key` 清单 + N3 数字核验状态。
- **子代理 B（富媒体真图与示意图猎手）**：先调 `project_manage(action:"hunt_visuals")` 拿零 Key 商用安全真图，不足再辅以客户端搜图/看图去水印或原生 `imgen` 绘制高质感示意图，调 `collect_material(material_type:"image")`（或直接 `import_asset_image(target_type:"overlay_media", include_preview:false)`）写清 `purpose`、`shot_keys`、`license`、`attribution`，仅向主导演返回 `material_key` 清单与 N3 看台短链。
- 不支持子代理的客户端则在主会话依次精炼调用，同样严禁在聊天中粘贴大段网页全文。

## 3. 视觉印证原则与富媒体真图画中画优先金字塔（废除「大黑灰文字框优先」）

每张收集的参考图、示意图或 B-roll 必须精准印证**当下正在说的那半句话**，严禁贴无关空镜水时长。**科普与知识讲解严格执行「富媒体真图画中画优先」视觉层级**：

1. **首选 · 富媒体真图画中画 / 切镜（`pip_image` / `still_cutaway`，经 `overlay_media` 挂载，搭配圆角 `corner_radius_px` + 阴影 `shadow:true` + 微推镜 `ken_burns:"push_in"`）**：
   - **① 联网授权真图**：`project_manage(action:"hunt_visuals")`（Wikimedia / NASA / Pexels / Pixabay）或客户端搜图去水印 → `collect_material` → `promote_material(target_type:"overlay_media")`；
   - **② 客户端 $0 原生 `imgen` 高质感示意图**：遇到真实照片拍不到的原理剖面、对比图或微观结构，优先用客户端原生生图工具并发生成干净视觉图 → `import_asset_image(target_type:"overlay_media", include_preview:false)`；
   - **③ 图片 API 兜底**：`media_generate(kind:"direct_image")` 生成定向视觉插图后入库 `overlay_media`。
2. **次选 · $0 本地原片 / Vault B-roll / 文献证据高亮**：原盘路径零拷贝 `import_shot_media(storage_mode:"auto")`（Codex / 原生桌面端无须复制到 `./inbox`）+ `compile_research_doc` 原文精准高亮与来源角标。
3. **受限退居 · `typst_card` 仅作极简大字角标（`overlay_kind:"display_headline"`）或精确公式/数据表**：
   - **严禁**拿大面积不透明黑灰文字框（如大块 `quote_card` / `bullet_card`）糊住主画面或替代真实视觉图！
   - 仅在需要精确 LaTeX 公式、结构化对比数据表，或 2–6 字极简高对比大字标题角标（`display_headline`）时才使用 `typst_card`。
4. **控比例 · 付费 AI 隐喻/情景动态镜头（≤35%）**：仅对静态真图和微推镜无法表达的动态物理演变使用付费视频生成。

## 4. 配乐获取铁律（先曲库 → 再自动采掘 → 后联网下真曲，严禁擅自合成）

- **标准三步级联**：
  1. 先查本地真实曲库：`voice_and_avatar(action:"catalog_list", kind:"bgm", query:"...")`。
  2. 未命中则自动联网采掘 CC0/CC-BY 真曲：`voice_and_avatar(action:"hunt_audio", kind:"bgm", query:"...")`（自动沉淀入曲库）。
  3. 仍未命中时，从合规免版权曲库联网下载真曲（或直接传入真曲直链 `source_url`），调用 `voice_and_avatar(action:"bgm_import", project_id:"...", source_path|source_url:"...", save_to_catalog:true)` 入库复用。
- **硬红线**：非用户明确要求，**严禁**用 Python/Node/FFmpeg（`lavfi`/`sine`/`aevalsrc`/PCM 脚本）在本地自制合成 BGM，也**严禁**擅自开启 AI 作曲。`bgm_import` 内置纯 Go 声学守门，会自动拦截 `<8s` 短循环蜂鸣与正弦/单音/双音程序合成垫；仅当用户明确要求自定义合成音频时，才可显式传 `metadata:{"allow_synthetic_bgm":true}` 放行。
