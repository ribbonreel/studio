# 04 · 0-Key 客户端生图、空间/人脸连续性、爆款复刻与长连载

## 1. 咨询式模型配置与能力自检（开跑前必做）

在配置模型或启动流水线前，先诚实自检本客户端是否具备原生画图（`client_can_generate_image`）与原生看图（`client_can_view_images`）能力，然后调 `setup_models(action:"recommend", ...)`：
- **不会画图**的客户端绝不强塞 `image_gen=client_import`（优先复用已配同厂商 Key 或引导配置云端生图）。
- **不会看图**的客户端绝不留 `vision_audit=client_direct`，必须调用 `setup_models(action:"update", client_supports_vision:false)` 并引导配置独立云端 VLM（如 DashScope `qwen-vl-max` / Gemini / Doubao Vision）。
- **视频预算选型参考**：低成本试跑 → MiniMax-H3 480P；角色/动作参考复刻 → MetaSo HappyWan（与 H3 同 Key 切换；注意：**参考视频按输入秒数 + 输出秒数双边计费**、**提交后不可远端取消**，且音频参考仅作软音色引导，精确声纹锁声需配合后期 Seed-VC）；旗舰高质量 → 火山方舟 Seedance 2.5/2.6（注意 2.6 起步 720p 且真人脸需 `asset://`）。默认 `ShotIR.resolution` 留空以继承 `video_gen.quality_tier`。

## 2. 0-Key 生图与空间/多墙面/人脸连续性铁律

1. **先导出结构化指引**：调 `import_asset_image(action:"export_image_briefs")`（商业版 `prompts_redacted:true` 仍返回完整空间坐标、缺失列表、`blocked_by`、`stage_issues`、`blocking_map_svg`、`forbidden_ref_paths` 与 `2x2 grid_groups`）。
2. **Stage-0 先于 Stage-1**：先画并导入无人物空景 `scene_plate`（同一房间有 ≥2 个 `wall_orientation` / 反打镜头时，**每面墙必须各自独立一张空景图**，严禁跨反打墙复用或把前墙门窗画到反打背景里）与 `#D8D8D8` 棚拍 `character_plate`（严禁拿分镜图充当角色定妆照）。
3. **真人首遍锁脸**：若用户仅提供远景全身照，生图前先要 1~3 张清晰近脸照导入为 `character_plate`（`target_key:"<role>:closeup"` / `":closeup_2"`），并结合肉眼对比五官/眼镜/发型，绝不把 `facelock disabled` 当已验证。
4. **逐张立刻导入**：每生成完一张图立刻调 `import_asset_image(action:"import")`，让看台实时逐卡点亮；同一房间连续 `grid_groups` 先 2x2 拼图切分再 1:1 构图保真高清重绘；雨雪半户外棚檐必须连续覆盖全部人物与桌面；Frame 0 严守 t=0.0s Before-State；凡画外音/对白触发动作或列队的镜头，首尾帧（FL2V）须早起声留足反应跑道，否则拆分为「纯 I2V 触发镜 → FL2V 落位镜」，防尾帧抢先收拢。
5. **渲染后自审**：`vision_audit=client_direct` 时，渲染完成会在 `awaiting_review` 暂停并输出 `video_audit_sheet` 拼图；逐镜检查漂脸/口型冻结/穿帮后，调 `workflow_run(review, decision:"approve")` 或 `decision:"revise", only_shots:["SXX"]`。

## 3. 爆款复刻（严禁绕开 Studio 直调厂商 API）

1. `reference_remake(action:"decompose")` 提取 6D 风格指纹与分镜拆解（可顺手 `edit_timeline(action:"rhythm_templates", template_op:"save")` 沉淀节奏模板）。
2. 用 `shot_manage(action:"update")` 写入每镜，正确使用 `refs[].role`：`edit_source_video`（纯 V2V，省略 `first_frame`）或 `motion_video` + `character` 锚定。
3. `reference_remake(action:"audit_readiness")` → `billing_ledger(action:"forecast")` 经用户确认费用与清晰度 → 通过 `workflow_run(entry:"render")` 或 `media_generate(kind:"video")` 执行，严禁脚本私调厂商接口或外部拼接。

## 4. 长连载与商业包装

- 多集连载使用 `series_preprod` 维护跨集连续性账本（`continuity_ledger` / `continuity_audit` / `continuity_commit`）与 `assemble_recap_and_teaser`（0-GPU 前情提要 + 正片 + 下集预告 + 投流切片）。
- 交付前可一键生成 `review_and_deliver(action:"production_book")`（0-GPU 制片手册 PDF + 分镜表 CSV）、`ab_hook_matrix`（前 3 秒多开场矩阵）或 `localize`（多语种出海字幕/配音）。
