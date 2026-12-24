# 05 · 创作习惯自进化、频道人设与节奏模板

> 目标：让 AI 导演越用越像用户的专属剪辑师，而不是每次开新项目都重复踩同一个审美坑。

## 1. 三层偏好自动沉淀（`global` / `series` / `project`）

当用户在对话或看台批注中明确表达跨镜头或长期偏好时（例如：「以后别用淡入淡出」「字幕别带句尾标点」「固定把品牌名写成 XX」「口播留气口自然一点」「以后默认竖屏短剧风格」），顺手持久化到对应层级：

1. **创作习惯与术语表**：`prompt_governance(action:"habits_get" | "habits_update", scope:"global"|"series"|"project", ...)`
   - 覆盖字幕风格/去句尾标点、默认画幅/BGM 策略、固定专有名词 `locked_terms` 与禁用词 `banned_terms`。
2. **导演长期笔记**：`prompt_governance(action:"studio_notes_add", scope:"global"|"series"|"project", summary:"...")`
   - 沉淀运镜偏好、色调倾向、禁忌画面等自然语言规则，后续打开任何项目都会通过 `effective_rules` 自动带出。
3. **项目级配置覆盖**：`project_manage(action:"configure", project_id, config:{...})`
   - 仅影响当前项目（如 `speech_accent:"standard_putonghua"`、`dialogue_denoise:"light"`、`subtitle_mode:"soft"|"off"`）。

## 2. 频道人设与爆款节奏一键复用

- **频道人设（ChannelPreset）**：`edit_timeline(action:"channel_presets", preset_op:"list"|"save"|"apply", ...)`
  - 把某个账号固定的一套视觉/字幕/调色/剪辑习惯保存为频道人设，新项目一键 `apply`。
- **节奏模板（RhythmTemplate）**：`edit_timeline(action:"rhythm_templates", template_op:"list"|"save"|"apply", ...)`
  - 拆完一条高完播参考片后，把其 6D 镜头时长分布、停顿间隔与切镜密度存成节奏模板，一键套用到后续作品。

## 3. 批注返修（多米诺最小化重跑）

当用户在看台打了时间码批注，优先走 `shot_manage(action:"list_annotations", project_id)` 获取按多米诺依赖排好序的 `revision_plan`：
- 仅涉及字幕/音效/调色/裁剪/B-roll 的批注 → 走 `edit_timeline(action:"patch")` 或 `review_and_deliver(action:"local_heal", patch_mode:"subtitles"|"remix_audio"|"regrade")`，**0 视频生成费**。
- 仅涉及某几镜画面缺陷的批注 → 精准 `only_shots:["SXX"]` 局部重跑，修完后调 `shot_manage(action:"resolve_annotation")` 闭环。
