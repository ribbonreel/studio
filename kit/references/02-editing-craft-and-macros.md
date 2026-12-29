# 02 · 大师剪辑工艺、双模式决策与 10 个语义导演宏

> 在商业版无原始 playbook 导出时，可随时读取公开资源 `studio://catalog/editing-craft` 获取完整脱敏参数表。

## 1. 双模式分流（先定骨架，再做包装）

| 模式 | 适用题材 | 剪辑铁律 |
| :--- | :--- | :--- |
| **叙事 / 口播模式**（情绪与语义优先） | 口播、科普、访谈、剧情短剧、漫剧 | ① 先 `transcript` + `paper_edit` 搭文字骨架，留 ~0.18s 自然气口（严禁机械切干）；② 对白切点默认硬切（`transition_in:"cut"`），同机位跳切用 **J/L-Cut（0.25–0.45s）+ 115–125% 眼线 Punch-in（`punch_in_anchor_y:0.30`）+ 富媒体真图画中画/B-roll 覆盖** 遮丑；③ 喜剧/短剧用 1.5–3s 反应镜对照 4–6s 对白镜，禁止连续 ≥3 镜等长对白。 |
| **音乐卡点 / 混剪模式**（Audio-First 强拍对齐） | 踩点混剪、旅拍、TVC、电商快节奏开场 | ① 先选定真实 BGM（`catalog_list` → `hunt_audio` → `bgm_import`）；② 重拍落点对齐动作峰值或转场；③ 非对白转场允许 `0.15–1.20s` 风格化 xfade，对白段严格 `<=0.45s` 或硬切。 |

## 2. 三步非破坏性精剪闭环（0-GPU，随时 `diff` / `undo`）

1. **粗剪定骨架**：`edit_timeline(action:"transcript")` → `paper_edit(mode:"auto"|"rules"|"highlight_clips")` 或 `shot_manage`。
2. **语义宏一键提效（先 `dry_run:true` 试算）**：`edit_timeline(action:"macro", macro:"...", intensity:"subtle"|"standard"|"bold", dry_run:true)`。
3. **精修叠层 + 合规扫描 + 540p 快览**：`edit_timeline(action:"patch", ops:[...])` → `scan_ad_compliance` → `preview(start_sec, end_sec)` → 满意后 `review_and_deliver(action:"deliver_master")`。

> **画中画视觉铁律**：科普、口播与带货解说优先使用 **`pip_image` / `still_cutaway`（基于 `overlay_media` 真图或客户端原生 `imgen` 高质感示意图，配 `corner_radius_px` 圆角、`shadow:true` 阴影、`ken_burns:"push_in"` 微推镜）** 印证观点；`typst_card` 退居极简大字角标（`overlay_kind:"display_headline"`）或精确公式/数据表，**严禁拿大面积不透明黑灰文字框糊住主画面**。

## 3. 10 个语义导演宏速查

| 宏名称 | 适用场景 | 底层增强能力 |
| :--- | :--- | :--- |
| `talking_head_polish` | 口播 / 知识干货防枯燥 | 有逐字稿或 Vault B-roll 时自动调度 `multicam` 引擎交替注入 Vault B-roll + 眼线推拉 + 极简大字角标（建议配 `pip_image` 真图叠层） |
| `explainer_visual_beat` | 科普 / 论文视觉解说 | 优先调度 `overlay_media` 富媒体真图画中画（`pip_image` / `still_cutaway` + 圆角阴影微推）与文献高亮，在 >6s 静止段注入视觉节拍且不抢旁白；`typst_card` 仅用于极简 `display_headline` 或精确公式/数据表 |
| `interview_multicam_cut` | 访谈 / 双人对话 | 多机位防乒乓切换 + 反应切镜 |
| `ecom_conversion_boost` | 电商带货 / UGC 转化 | 前 3 秒痛点钩子 + 商品真图画中画/极简卖点角标 + CTA 尾卡（建议配合 `scan_ad_compliance` 与 `ab_hook_matrix`） |
| `hook_first_3s` | 完播率前 3 秒钩子强化 | 提炼高潮前置 + 开场冲击 |
| `tighten_pacing` | 整体去拖沓、提节奏 | 压缩气口与无效静默（尊重 `KeepFullDuration` 戏剧停顿） |
| `punchline_beat` | 喜剧 / 反转包袱节奏 | 包袱前留气口 + 反应切点强化 |
| `emotional_breather` | 情感高潮 / 治愈留白 | 放宽转场与呼吸感 |
| `comic_panel_punch` | 漫剧 / 2.5D 分格冲击 | 速度线、拟声词气泡、震屏微推 |
| `matrix_differentiate` | MCN 批量矩阵去重 | 差异化节奏、调色与开头包装 |

## 4. `edit_timeline(action:"patch")` 常用 Op 示例

```json
{"op":"set_layer","layer":{"id":"pip_1","kind":"pip_image","layer_group":"above_subtitle","start_sec":2.0,"end_sec":6.0,"slot":"top_right_card","artifact_id":"<overlay_media_artifact_id>","corner_radius_px":24,"shadow":true,"ken_burns":"push_in","show_attribution":true,"attribution_text":"NASA / Public Domain"}}
{"op":"set_layer","layer":{"id":"cutaway_1","kind":"still_cutaway","layer_group":"below_subtitle","start_sec":6.0,"end_sec":9.5,"slot":"fullscreen","artifact_id":"<overlay_media_artifact_id>","ken_burns":"push_in","blur_backdrop":true}}
{"op":"set_layer","layer":{"id":"headline_1","kind":"typst_card","layer_group":"above_subtitle","start_sec":0.5,"end_sec":3.0,"slot":"top_bar","overlay_kind":"display_headline","title":"核心突破 +38%"}}
{"op":"set_layer","layer":{"id":"broll_1","kind":"broll","layer_group":"below_subtitle","start_sec":10.0,"end_sec":13.5,"slot":"fullscreen","artifact_id":"<video_clip_or_overlay_media_artifact_id>"}}
{"op":"set_transition","shot_id":"S02","transition":"fade","transition_sec":0.35}
{"op":"j_cut","shot_id":"S03","delta_sec":0.25}
{"op":"set_grade","grade":{"preset":"cinema_35mm"}}
{"op":"set_sfx_spot","sfx_spot":{"id":"whoosh_1","at_sec":2.0,"sfx_tag":"whoosh","gain_db":-8}}
```

## 5. Pre-Image Editorial Coverage（A-roll 主容器 × 0-GPU Cutaway 覆盖表）

在锁死 `ShotIR` 和生成 Stage-1 关键帧**之前**，将「付费视频容器（6–9 个 5s 连续人声/叙事 A-roll）」与「最终视觉切点（15–30 个切点）」解耦规划，避免一比一死锁成 5s 等长幻灯片（合法 `continuous_take` 一镜到底除外，严禁一刀切高 CPM 硬编码）：

| 时间轴窗口 | 底层音画容器（付费 A-roll） | 0-GPU 视觉切点覆盖（不新增视频费） | 实现原语 |
| :--- | :--- | :--- | :--- |
| `0.0–5.0s` | `S01`（5s 连续开场对白/动作） | `0.5–2.2s` 极简大字角标 + `2.6–4.0s` 关键道具特写切出（`1.4s`） | `typst_card`（`display_headline`）+ `still_cutaway`（复用 Stage-0 `prop_plate`） |
| `5.0–10.0s` | `S02`（5s 连续口播/叙事） | `7.2s` 原片原地切分 + 后半段 118% 眼线推进 + `0.30s` L-Cut 声音垫入 | `split_segment` + `set_punch_in`（`punch_in_scale:1.18`）+ `l_cut` |
| `10.0–15.0s` | `S03`（5s 连续解释/反应） | `11.0–12.6s` 动态推镜细节切出（`1.6s`）+ `13.2–14.5s` B-roll 实拍覆盖（`1.3s`） | `still_cutaway`（`ken_burns:"push_in"`）/ `media_generate(kind:"transform", transform:{"operation":"extract_frame",...})` + `broll` + `j_cut` |

对应 `edit_timeline(action:"patch")` 最小增量操作示例（单条 5s 容器产出 3–4 个视觉切点，且保持底层人声与字幕连续）：

```json
{"op":"set_layer","layer":{"id":"cutaway_prop_01","kind":"still_cutaway","layer_group":"below_subtitle","start_sec":2.6,"end_sec":4.0,"slot":"fullscreen","artifact_id":"<stage0_prop_or_keyframe_artifact_id>","ken_burns":"push_in","blur_backdrop":true}}
{"op":"split_segment","shot_id":"S02","split_at_sec":2.2}
{"op":"set_punch_in","segment_id":"S02_1","punch_in_scale":1.18,"punch_in_anchor_y":0.30}
{"op":"l_cut","segment_id":"S02_1","delta_sec":0.30}
{"op":"set_layer","layer":{"id":"broll_kb_03","kind":"broll","layer_group":"below_subtitle","start_sec":11.0,"end_sec":12.6,"slot":"fullscreen","artifact_id":"<still_ken_burns_or_broll_artifact_id>"}}
```
