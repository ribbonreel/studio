# 04 · 0-Key 客户端生图、空间/人脸连续性、爆款复刻与长连载

## 1. 咨询式模型配置与能力自检（开跑前必做）

在配置模型或启动流水线前，先诚实自检本客户端是否具备原生画图（`client_can_generate_image`）与原生看图（`client_can_view_images`）能力，然后调 `setup_models(action:"recommend", ...)`：
- **不会画图**的客户端绝不强塞 `image_gen=client_import`（优先复用已配同厂商 Key 或引导配置云端生图）。
- **不会看图**的客户端绝不留 `vision_audit=client_direct`，必须调用 `setup_models(action:"update", client_supports_vision:false)` 并引导配置独立云端 VLM（如 DashScope `qwen-vl-max` / Gemini / Doubao Vision）。
- **视频预算选型参考**：低成本试跑 → MiniMax-H3 480P；角色/动作参考复刻 → MetaSo HappyWan（与 H3 同 Key 切换；注意：**参考视频按输入秒数 + 输出秒数双边计费**、**提交后不可远端取消**，且音频参考仅作软音色引导，精确声纹锁声需配合后期 Seed-VC）；旗舰高质量 → 火山方舟 Seedance 2.5/2.6（注意 2.6 起步 720p 且真人脸需 `asset://`）。默认 `ShotIR.resolution` 留空以继承 `video_gen.quality_tier`。

## 2. Start-Strict 空间起手协议与 0-Key 连续性铁律

### 2.1 场景先行空间建场与批量预检（Scene-First Batch Setup）
- **生图前必须先批量建场预检**：在生成任何一张图片之前，优先通过 `shot_manage(action:"update", strict:true, shots:[...], dry_run:true)` 对整批分镜做零落库空间 + 语速/配音可行性预检，确认零报错后再去掉 `dry_run` 原子提交（提交后自动通过 CAS 同步基线 `EditPlan` 分段）：
  - `stage` 世界 XZ 指南针坐标：`0=+Z 北`、`90=+X 东`、`180=-Z 南`、`270=-X 西`；填齐全部出镜演员 `(x, z)` + `facing_deg`、`camera` 机位与 `look_at`，室内/桌案戏至少声明 1 个核心 `fixture`（桌子、柜台、门窗等刚体/通道尺寸）。
  - 多镜人物场景的**每一镜**必须填写 ASCII `snake_case` `wall_orientation`（如 `north_window_wall` / `south_door_wall`；严禁留空、严禁中文名、严禁正反打复用同一墙面名）与 `eyeline_target`。
  - 始终在 `shot_manage` 传 `strict:true`，在画第一张图之前就清零所有 `stage_issues`。
- **非人静态/科普/产品镜头与已导入原片豁免**：纯非人静物、科普图解、产品特写镜头须显式标注 `entity_kind:"object"`、`expected_headcount:0`，豁免人物 180° 轴线与跨镜人物在场连续性门禁；已通过 `import_shot_media` 导入实拍原片的镜头（`source_origin:"raw_capture"` / `is_ai_generated:false`）不进入 AI 生图清单与云端视频计费。

### 2.2 空景底图 → 主确立镜 → 衍生近景/反打（Empty Plate → Master → Close-ups）
1. **按波次刷新指引（严禁每画 1 张就重刷）**：在每一波次（Stage-0 独立底板波次 → 主确立镜波次 → 同墙/反打衍生波次）开始前调一次 `import_asset_image(action:"export_image_briefs")`（商业版 `prompts_redacted:true` 仍返回完整空间坐标、缺失列表、`blocked_by`、`stage_issues`、`blocking_map_svg`、`forbidden_ref_paths` 与 `2x2 grid_groups`），同一波次内互相无依赖的资产直接并发生成并逐张 `include_preview:false` 入库，先清 `blocked_by` 与 `stage_issues`，并**严守 `forbidden_ref_paths`**（反打镜绝不附加对墙底图或正打首帧）。
2. **Stage-0 零人物空景底图 + 定妆照先于 Stage-1**：
   - 先生成并肉眼确认**零人物**空景 `scene_plate`（同一房间有 ≥2 个 `wall_orientation` / 反打镜头时，**每面墙必须各自独立一张空景图**；**严禁把含人物的分镜帧导入充当 `scene_plate`**，也绝不跨反打墙复用或把前墙门窗画进反打背景）。
   - 同步导入 `#D8D8D8` 棚拍 `character_plate`（严禁拿分镜图充当角色定妆照）；真人首遍锁脸若只有远景全身照，先补 1~3 张清晰近脸照导入为 `character_plate`（`target_key:"<role>:closeup"` / `":closeup_2"`），结合肉眼比对五官/眼镜/发型，绝不把 `facelock disabled` 当已验证。
3. **先锁主确立镜，再衍生近景与反打**：先生成并视觉锁定经审核通过的 **2-shot / 主确立镜（master establishing frame）**，以此确立人物左右站位、服装与布光基准，再刷新 `export_image_briefs` 衍生单人近景与反打镜。
4. **逐张立刻导入与物理因果**：每生成完一张图立刻调 `import_asset_image(action:"import")`，让看台实时逐卡点亮；同一房间连续 `grid_groups` 先 2x2 拼图切分再 1:1 构图保真高清重绘；雨雪半户外棚檐必须连续覆盖全部人物与桌面；Frame 0 严守 t=0.0s Before-State；凡画外音/对白触发动作或列队的镜头，首尾帧（FL2V）须早起声留足反应跑道，否则拆分为「纯 I2V 触发镜 → FL2V 落位镜」，防尾帧抢先收拢。

### 2.3 强制结构化视觉核验（`client_visual_audit`）与 Preflight 禁绕过
- **逐张实看 + 结构化清单回执**：每生成/导入一张图（结合同墙锚点 `sameWall`、反打对照 `reverseCounterpart` 与首帧 `keyframe_first` 并排实审），都必须查看真实图像并在 `import_asset_image` 提交结构化 `client_visual_audit`：
  - `left_to_right_observed`：实测从左到右的人物/物体排布；
  - `facing_observed`：实测各角色面朝方向与视线（含是否背身/正侧脸/错看镜头）；
  - `background_observed`：实测背景墙面与固定道具是否与目标 `wall_orientation` 吻合、有无误抄对墙元素或空景混入人物；
  - `passed`：`true` / `false`（严禁用口头「看起来不错 / looks good」代替结构化核验）。
- **Preflight 强门禁禁绕过**：进入付费视频渲染前必须跑通 `review_and_deliver(action:"preflight")`；**严禁绕过失败的 `preflight` 直接跳 `workflow_run(entry:"render")`**；改动镜头、底图或首尾帧后必须重跑 `preflight`。
- **渲染后自审**：`vision_audit=client_direct` 时，渲染完成会在 `awaiting_review` 暂停并输出 `video_audit_sheet` 拼图；逐镜检查漂脸/口型冻结/穿帮并结合实音验收后，调 `workflow_run(review, decision:"approve")` 或 `decision:"revise", only_shots:["SXX"]`。

### 2.4 分镜文本 ↔ 分镜图双向耦合、精准失效与原子回退（Text↔Image Rollback Loop）
- **先看 `freshness_state` 与 `spec_digest`，绝不盲刷重绘**：`import_asset_image(action:"export_image_briefs")` 会为每项底图/关键帧输出确定性 `spec_digest`、`freshness_state`（`missing` / `stale_spec` / `stale_upstream` / `ready`）、`stale_reasons` 与 `upstream_digests`。
  - 仅修改台词/旁白文本、字幕或时长不触碰视觉字段时，`spec_digest` 保持不变，既有关键帧维持 `ready`（零浪费重绘）；
  - 修改镜头机位、舞台坐标、墙面朝向、角色外观/表情、道具或环境布光时，未锁定关键帧自动进入待重绘队列并标为 `stale_spec`（带新 `spec_digest`）；替换上游 Stage-0 底图时，下游依赖关键帧自动标为 `stale_upstream`。
- **高风险文本+图联改前必打原子快照**：在修改已出图镜头的 `ShotIR` 视觉字段或替换 Stage-0 底图前，先调 `snapshot_manage(action:"create")` 保存原子检查点（同时锁定 `ShotIR`、活跃产物指针、Stage-0 资产表与 `shot_locks`）；若改稿导致连戏退化，直接调 `snapshot_manage(action:"restore")` 原子回退文本与活跃图绑定至 `freshness_state:"ready"`。
- **按 `failure_origin` 精确分类并执行 `rollback_plan`**：审图不通过（`passed:false`）时，在 `client_visual_audit` 显式填写 `failure_origin` 与 `coupled_shots`，严格按返回的 `rollback_plan` 收口：
  - `image_generation`：保持 `ShotIR` 与当前活跃图不变，按现行 `spec_digest` 重绘目标关键帧；
  - `shot_text_conflict`：**严禁盲目硬刷重绘**；先 `snapshot_manage(create)` → `shot_manage(update)` 修正冲突分镜文本 → `export_image_briefs(only_shots)` 取新 `spec_digest`（`stale_spec`）→ 重绘受影响镜（或 `snapshot_manage(restore)` 回退）；
  - `stage0_anchor_conflict`：先建快照 → 修正重导 Stage-0 底图 → 按 `rollback_plan.affected_shots` 重绘标为 `stale_upstream` 的下游关键帧；
  - `cross_shot_continuity`：对照 `coupled_shots` + `same_wall_anchor_shot` / `reverse_counterpart_shot` 双向对齐（要么把已验视觉事实回写进 `ShotIR`，要么保持文本重绘目标镜）。

## 3. 参考片双模式：格式学习 vs 逐镜动作复刻（严禁绕开 Studio 直调厂商 API）

### 前置：实时能力核验与显式声音选角（双模式通用）

1. **查实时能力与槽位配置**：动手前先读 `studio://capabilities/active`（若客户端未启用 MCP Resources，改调 `studio_status(include_capabilities:true)`），并调 `setup_models(action:"get"|"recommend")` 核对当前生效的图像/视频/语音（`voice_tts`）槽位与端点（若能力快照已返回 `voice` / `reference_analysis` 字段，优先以其状态为准）。
2. **显式选声线或建原创虚拟主讲人**：读取 `studio://catalog/styles` 的 `voice_archetypes`，由 AI 导演显式挑选并指定角色 `voice_archetypes[].id`（导入授权干音时通过 `voice_and_avatar(action:"voice_anchor_import", category:"<archetype_id>")` 显式标注），不依赖后端按关键词猜声线；需要系列固定原创虚拟主讲人时，调 `voice_and_avatar(action:"avatar_generate", ...)` 合成 `#D8D8D8` 棚拍定妆并用 `avatar_bind` 绑定 `role_id`。
3. **透明沟通声音能力缺口**：若未配置 `voice_tts`、语音槽走非官方中转端点导致不支持 VoiceDesign，或当前驱动不支持声纹克隆，**立刻向用户坦诚能力缺口并给出透明替代路径**：① 改用支持 VoiceDesign 的官方直连 Key；② 绑定厂商预克隆或目录 `voice_id`（`voice_anchor_id`）；③ 由用户提供经授权的干音样本通过 `voice_and_avatar(action:"voice_anchor_import", project_id, role_id, category:"<archetype_id>", source_path|source_url, save_to_catalog:true)` 导入（严禁擅自复用未经授权的参考片原声）。

### A. 参考格式学习（Analyze ≠ Bind — 纯客观结构/节奏/转场学习，不绑原片音画）

适用于学习任意流行讲解、叙事或系列形态的剪辑节奏、转场习惯与音画衔接规律，并用全新选题与原创角色/声线创作原创作品：
1. **隔离调研项目拆解 1~N 条参考样本**：先用 `project_manage(action:"create")` 建一个独立的临时调研项目（与正式创作项目隔离，防止在正式项目激活 `reference_decompose:reference` 触发自动绑定）；对每条经用户确认的同类参考片调 `reference_remake(action:"decompose", project_id:study_pid, source_path|source_url)`（每次调用按需记录返回测量）。
2. **读取 FFmpeg 纯客观切镜与边界测量**：直接从每次 `decompose` 返回的 `blueprint.result`（及 `shots[]`）汇总 1~N 条样本的客观数据——镜头时长分布（`duration_sec`）、开场节奏、画幅（`aspect_ratio`）、真实视觉转场（`transition_in`: `cut` / `fade_black` / `fade_white` / `dissolve` / `unknown`、`transition_duration_sec`、`transition_confidence`）与跨切点音频关系（`audio_relation`: `continuous_speech` / `j_cut` / `l_cut` / `silence_gap` / `unknown`）。
3. **沉淀节奏模板并切回干净正式项目原创编排**：可调 `edit_timeline(action:"rhythm_templates", template_op:"save", project_id:study_pid, template_name:"...", template_genre:"...")` 将客观节奏沉淀为全局模板（或在 `prompt_governance(action:"studio_notes_add")` 记下转场/画面交替要点），随后切回**干净无参考绑定的正式创作项目**自主编写全新选题的 `ShotIR`、`EditPlan`（按需 `rhythm_templates(template_op:"apply")`）与固定系列主讲人/声线绑定，**绝不在正式项目自动挂 `motion_video` / `edit_source_video` 或强绑参考片原声**；再经 `billing_ledger(action:"forecast")` 确认费用后进入制作。

### B. 逐镜动作/画面复刻（1:1 Instance Remake）

适用于基于已获合法授权的单条参考片做 1:1 镜头动作或画面替换复刻：
1. 在目标复刻项目内调 `reference_remake(action:"decompose", project_id, source_path|source_url)` 提取 6D 风格指纹与逐镜拆解（可用 `reference_remake(action:"get")` 复查激活中的蓝图，顺手沉淀 `rhythm_templates`）。
2. 用 `shot_manage(action:"update")` 写入每镜，正确配置 `refs[].role`：`edit_source_video`（纯 V2V，省略 `first_frame`）或 `motion_video` + `character` 锚定。
3. 依次执行 `reference_remake(action:"audit_readiness")` → `billing_ledger(action:"forecast")` 经用户确认费用与清晰度 → 通过 `workflow_run(entry:"render")` 或 `media_generate(kind:"video")` 执行 → 成片后调 `reference_remake(action:"compare")` 做四维保真对比，严禁脚本私调厂商接口或外部拼接。

## 4. 长连载与商业包装

- 多集连载使用 `series_preprod` 维护跨集连续性账本（`continuity_ledger` / `continuity_audit` / `continuity_commit`）与 `assemble_recap_and_teaser`（0-GPU 前情提要 + 正片 + 下集预告 + 投流切片）。
- 交付前可一键生成 `review_and_deliver(action:"production_book")`（0-GPU 制片手册 PDF + 分镜表 CSV）、`ab_hook_matrix`（前 3 秒多开场矩阵）或 `localize`（多语种出海字幕/配音）。

## 5. 视频工作台中的单视频与连续剧

从「视频工作台」(`/projects`) 按「全部 / 单视频 / 连续剧」筛选，点剧集卡进入合集 (`/projects/series/<series_id>`)。已取消独立的「剧集工坊」入口。给用户展示入口时沿用返回的 `console_hint.markdown_link`。

以下均为 `series_preprod` 的单次调用参数。将示例 ID 换成实际值。升格与挂载需要剧集写权限，项目必须是独立单视频。仅在用户选定底图后传 `promote_artifact_ids`，填写该项目的有效产物 ID，不能用文件路径或角色名代替。省略该字段可仅关联项目。

### 将试拍单视频升格为新剧集的 EP01

```json
{"action":"create_from_project","project_id":"proj_pilot","title":"长安夜案","target_episodes":8,"promote_artifact_ids":["art_character","art_scene"]}
```

标题默认沿用项目名。读取 `from_project.series.id`，核对 `from_project.project.EpisodeNumber` 为 1，并检查 `promoted_entities` 与 `bindings`。选中的角色、场景底图会建立锁定的圣经实体及首集绑定。保留既有 ShotIR 和媒体，不从镜头反推剧本。

### 把另一个单视频挂到已有剧集

```json
{"action":"attach_project","series_id":"ser_changan","project_id":"proj_next","promote_artifact_ids":["art_next_character"]}
```

`series_id` 取自上一步或 `list_series`。省略 `episode_number` 时按已有项目和剧本的最大集号加一分配，未关联项目的剧本也占号。指定正整数时若冲突，先用 `get_series` 核对。以 `attached.project.EpisodeNumber` 为准。同一实体键命中已有圣经时保留规格和已有变体媒体，通过 `attached.bindings` 核对绑定。与已有变体哈希不一致的本集底图会在产物元数据中标记 `lineage_mode:"overridden"`。

### 移出剧集并保留单视频

```json
{"action":"detach_project","series_id":"ser_changan","project_id":"proj_next","archive_completed":false}
```

核对 `detached.SeriesID` 已清空、`detached.EpisodeNumber` 为 0。镜头、媒体与交付物保留，默认维持原生命周期。降级或软超额时也可移出。仅在用户要求同时结项归档时传 `archive_completed:true`，运行中或未结算的云端任务会阻止归档，先处理任务再重试。移出后用 `continuity_ledger` 复核受影响的后续分集。
