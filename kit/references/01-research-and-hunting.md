# 01 · 外部调查、搜图猎手、N3 核验与晋升叠层手册

> 适用于：科普视觉论文、人物传记、历史考据、新闻解说、电商卖点拆解等需要外部真实资料与配图的项目。

## 1. 跨工具分工原则（外部广度前采 → Studio 合规落盘）

| 环节 | 客户端外部工具做什么 | Studio MCP 接棒做什么 |
| :--- | :--- | :--- |
| **文字调研与事实核查** | `search_web` / WebFetch 查权威来源；`ego-browser` 读带登录态的商品详情页、动态网页或论文页 | `project_manage(action:"compile_research_doc", ...)`（纯 Go 抓网页/解 PDF + N3 数字论据核验 + 四源成本预算）或 `project_manage(action:"collect_material", material:{material_type:"document", ...})` |
| **商用安全搜图 / B-roll** | 外部搜索线索 + 客户端多模态看图剔除水印/低清/错图；0-Key 无版权风险自绘原图 | `project_manage(action:"hunt_visuals", ...)`（零 Key 查 Wikimedia Commons / NASA，或 BYOK Pexels/Pixabay，自动写 `attribution_ledger.json` 并落入 N3 资料台）或 `project_manage(action:"collect_material", material:{material_type:"image", ...})` |
| **人工核验（N3 强门禁）** | 汇总 5 行要点 + 给出 N3 看台短链（`yield_to_user: true`），严禁把整篇网页原文糊进主对话 | 用户在「参考素材」看台采纳/驳回并写备注，或通过 `project_manage(action:"review_material")` 确认 |
| **晋升进入资产墙或时间线** | 根据用途选择目标槽位 | `project_manage(action:"promote_material", material:{key:"...", target_type:"overlay_media"\|"scene_plate"\|"prop_plate"\|"character_plate"\|"keyframe_first"})` |

## 2. 子代理并行前采模式（保护主会话上下文）

当客户端支持派生后台子代理时，遇到需要调研的题材**优先并发派 1~2 个轻量调研子代理**：
- **子代理 A（文献考据）**：联网核实核心事实/数据，调用 `compile_research_doc` 或 `collect_material(material_type:"document")`，仅向主导演返回 5 行摘要 + `material_key` 清单 + N3 数字核验状态。
- **子代理 B（视觉前采）**：先调 `project_manage(action:"hunt_visuals")` 拿零 Key 商用安全图，不足再辅以客户端搜图/看图去水印后调 `collect_material(material_type:"image")`（写清 `purpose`、`shot_keys`、`license`、`attribution`），仅向主导演返回 `material_key` 清单与 N3 看台短链。
- 不支持子代理的客户端则在主会话依次精炼调用，同样严禁在聊天中粘贴大段网页全文。

## 3. 视觉印证原则与四源成本金字塔

每张收集的参考图、信息图或 B-roll 必须精准印证**当下正在说的那半句话**，严禁贴无关空镜水时长。画面来源严格按成本从低到高排序：
1. **$0 文献/网页证据高亮**（`compile_research_doc` 产出的原文高亮与来源角标）
2. **$0 矢量信息图卡**（Typst `quote_card` / `bullet_card` / `title_card` / `progress_bar`）
3. **$0 本地原片 / Vault B-roll / 公共版权素材**（`hunt_visuals`：Wikimedia / NASA / CC0）
4. **严格控比例（≤35%）的付费 AI 隐喻/情景镜头**
