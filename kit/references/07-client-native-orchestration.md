# 07 · 客户端原生编排提效手册（波次并发 / 子代理扇出 / 斜杠分工 / 原盘直导）

> 适用于：Antigravity、Codex、Claude Code、T3 Code、Orca、Cursor 等本地 AI 客户端通过原生编排原语最大化提速，消除无谓串行等待、上下文膨胀与中途误刹停。

---

## 1. 波次并发 `imgen` + 零膨胀导入（`include_preview: false`）

- **单波次并发原则**：调用 `import_asset_image(action:"export_image_briefs")` 后，把同一波次内**互相无 `blocked_by` 依赖**的资产并发生成（例如所有独立的 Stage-0 角色底板 + 不同墙面空镜底板；或 Stage-1 中互相不共享 `same_wall_anchor_shot` 的镜头首帧）。
- **每画完 1 张立刻入库 + 传 `include_preview: false`**：
  - 并发批次中一律传 `include_preview: false`，避免多张 base64 内联预览图撑爆上下文；视觉核验改由客户端原生读图工具直接读取本地输出文件（并对照 `same_wall_anchor_path` / `reverse_counterpart_path`）后填入 `client_visual_audit`。
  - **并发写安全**：Studio 后端 `syncImportedKeyframeIntoShot` 与 `repairBrokenPlateRefsInShots` 均在 SQLite `st.Tx` 事务内重读最新 `ShotRecord` 原子合并 `ShotIR.Refs`，同一镜并发导 `keyframe_first` + `keyframe_last` 或多底板回修绝不互相覆盖丢写。
- **中途不刹停，100% 齐套必停门禁**：
  - Stage-0 / Stage-1 批次未完成前，`import_asset_image` 返回 `priority: "milestone"`、`yield_to_user: false`，**绝不在第 1 张图打断 `/goal` 或并发波次**；
  - 仅当当前阶段（Stage-0 全部底图 / Stage-1 全部关键帧）**最后一项 100% 齐套**时，即便传了 `include_preview: false`，服务端也会自动返回 **`N5` / `N6` `yield_to_user: true`** 强确认门禁，此时停下来交还用户确认（N6 同时展示 `billing_ledger(action:"forecast")` 多档报价）。
  - 叠层画中画（`target_type:"overlay_media"`）始终返回 `milestone`（`yield_to_user: false`），永不阻塞批导。

---

## 2. 多代理并行扇出（`invoke_subagent` / `run_workflow` / Codex `spawn_agent`）

| 阶段 | 适合扇出的独立切片 | 禁止并发的串行边界 |
| :--- | :--- | :--- |
| **前期调研 & 搜图** | 子代理 A（文献考据 `compile_research_doc`）∥ 子代理 B（`hunt_visuals` + 去水印真图 + 原生 `imgen` 示意图） | N3 人工审批门禁（汇总 5 行要点后统一交用户） |
| **Stage-0 底板** | 多个独立角色 `:frontal` / `:closeup` ∥ 不同房间/墙面空景 `scene_plate` ∥ 独立 `prop_plate` | 同一面墙的衍生反打底板须等主墙 `scene_plate` 过审 |
| **Stage-1 首尾帧** | 不同场景或不同墙面的无依赖分镜首帧；同镜的 `keyframe_first` + 无依赖道具叠层 `overlay_media` | 同墙后续镜（`blocked_by` 含 `keyframe_first:<SXX>`）必须等前置同墙首帧入库并刷新 `export_image_briefs` 后再画 |
| **多参考格式学习** | 对 2–4 条用户确认的参考样本并发调用 `reference_remake(action:"decompose")` 提取客观节奏/转场测量 | 必须统一隔离在临时研究项目，严禁把参考样本混入正式创作项目 |
| **审片后处理** | 后台轻量任务跑 `publish_kit` 文案整理 / 脱敏报障提交 | 付费渲染提交前必须经单点 `billing_ledger(action:"forecast")` + 用户明示批准 |

> **汇报纪律**：每个子代理只向主导演返回结构化结果（5 行摘要 + `artifact_id` / `material_key` / 核验结论），严禁把整篇网页 HTML 或大段原始日志回贴主上下文。

---

## 3. 原生斜杠命令分工（`/goal` · `/side` / `/btw` · `/boost` · `/swarm`）

- **`/goal`（默认主力·端到端闭环）**：用于把一支视频或一个完整制作阶段（调研 → 分镜 → 波次生图 → 540p 预览 → 交付）一口气推进到下一个真实的 `yield_to_user: true` 门禁（N3 / N4 / N5 齐套 / N6 齐套报价 / N8 成片审片），避免每做一步就停下来反复请示。
- **`/side`（或 `/btw`，轻量旁路提问）**：流水线或生图波次进行中，用户临时插问（如查某镜台词、看预算余额、确认某条规则）走轻量旁路，不污染主会话上下文也不打断当前波次。
- **`/boost`（深度思考·硬骨头专用）**：仅在复杂多墙面 3D 调度、跨集连续性推演、高难叙事分镜改写或疑难穿模/音画因果定位时启用，避免简单 CRUD 或批量导图浪费推理预算。
- **`/swarm`（多 Agent 团队协作）**：仅用于多集连续剧并行制作、多 SKU 广告矩阵批量变体或大规模独立场景并行前采；单支短片优先用主会话 + 1–2 个轻量并发工具/子代理，不滥开重型团队。

---

## 4. Codex 与原生桌面端原盘直导（无须 `./inbox` 拷贝）

- **零拷贝原地引用**：在 **Codex** 与任意本机原生客户端（Antigravity、Claude Code、T3 Code、Orca、Cursor 等）调用本地 Studio MCP 时，**直接传入素材原始磁盘路径**（如 `/Users/.../Movies/clip.mov`、`D:\Footage\A001.mp4`、外接 SSD 路径）：
  - 视频/音频：`import_shot_media(project_id, shot_key, source_path:"<原始绝对路径>", storage_mode:"auto")`（跨盘零拷贝原地引用，毫秒级指纹）；
  - 图片/画中画：`import_asset_image(project_id, target_type:"overlay_media"|..., source_path:"<原始绝对路径>", include_preview:false)`；
  - 参考片拆解：`reference_remake(action:"decompose", project_id, source_path:"<原始绝对路径>")`。
- **仅容器/远端隔离模式才需 `./inbox` 或 HTTP 上传**：本机直连时切勿让用户手动把大文件复制或拖拽进 `./inbox` 浪费磁盘空间。

---

## 5. 桌面端一键唤起协议区分（Antigravity URL Scheme）

- 桌面端唤起 Antigravity 时自动按已安装包体区分协议：`Antigravity IDE.app` 走 `antigravity-ide://open?prompt=...`，标准 `Antigravity.app` 走 `antigravity://open?prompt=...`。
- URL Scheme 查询参数 `prompt=` 保持**纯自然语言**（不硬塞未实测的 `%2Fgoal`）；复制到剪贴板的兜底提示词自动附加 `/goal ` 前缀，粘贴进会话即可自动闭环推进。
