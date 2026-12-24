# Direct 原子能力直驱、0-GPU 复合编排与模型方言速查

> 当用户希望跳过完整短剧流水线、在沙盒快速试妆/测镜/造图/生成单段视频，或希望由 AI 客户端全权掌控高级提示词与多步创意编排时使用本手册。可搭配拉取原生 MCP Prompt `direct_creative_sandbox`。

---

## 1. Direct 协议 4 步硬闭环（零静默改写 · 零隐藏扣费）

1. **先查活能力交集**：读取资源 `studio://capabilities/active`（若客户端不自动读 MCP Resources，改调 `studio_status(include_capabilities:true)`）。
   - 核对当前生效的 `image` / `video` 驱动、`model`、`dialect`、`ref_token_syntax`、支持的分辨率/时长/参考图上限、是否支持异步恢复（`supports_async_recovery`）以及 `_sandbox_direct` 24 小时滚动预算余额。
2. **先拿不可变报价单（$0 外部调用）**：调 `billing_ledger(action:"forecast_direct", project_id:"...", direct_forecast:{kind:"direct_image"|"direct_video", image|video:{...}})`。
   - 省略 `project_id` 时自动落入系统沙盒 `_sandbox_direct`（不会污染用户正式片目列表）；
   - 返回不可变 `quote_id`（默认 15 分钟有效，单次消费防并发双扣）、精确 USD/CNY/CCU 预估与**非侵入式 `lint_warnings`**（绝不静默改写你的提示词）；
   - 若 `requires_confirm=true`，必须先给用户看报价并拿到确认，执行时再传 `budget_confirmed:true`。
3. **严格透传执行**：
   - 生图：`media_generate(kind:"direct_image", quote_id:"...", image:{prompt, ...})`（若后端支持异步队列且 `wait:false`，返回 `job_id` 供轮询）；
   - 视频：`media_generate(kind:"direct_video", quote_id:"...", video:{prompt, mode, resolution, duration_sec, refs, sub_shots, ...})` → 返回服务端 `job_id` 与真实线缆映射 `wire_ref_index_map`；
   - 轮询 / 取消：`media_generate(kind:"job_status"|"job_cancel", job:{job_id:"..."})`（只认服务端 `job_id`，绝不传原始厂商 `external_id`）。
4. **0-GPU 本地变换与择优晋升**：
   - 调 `media_generate(kind:"transform", transform:{operation:...})` 完成拼图/切格/裁切/抽帧/容器拆条（零云端费用、零 `quote_id`）；
   - 试出满意素材后，按需调 `import_asset_image` 或 `import_shot_media` 晋升到正式片目，进入 `edit_timeline` 与 `review_and_deliver`。

---

## 2. 跨模型 7 条视听通法与去 AI 味（De-Slop）守则

1. **镜头语法先于形容词**：开头先定景别、机位高度、焦段与单一主运镜轴（如 `Medium close-up, 50mm anamorphic, slow push-in along table edge`），不要堆砌 `cinematic, 8k, masterpiece, ultra realistic`。
2. **物理因果与惯性**：写清楚施力源与延迟响应（布料扬起滞后、发丝惯性、落脚微尘与接触阴影），画面立刻摆脱漂浮塑料感。
3. **光影几何具体化**：明确主光方位与色温（如 `45-degree warm tungsten key from camera left, cool cyan window spill on hair rim, light haze`），用具体光学现象替代抽象风格词。
4. **真实微瑕疵（Anti-Plastic）**：加入皮肤纹理、织物经纬、金属细划痕、轻微手持呼吸或微景深，避免光滑蜡像脸。
5. **时间切片节拍**：4–10 秒视频按时间段写动作演进（`0-2s establish -> 2-4s physical beat/turn -> 4-6s settle & hold`），每个单镜只塞一个核心动作转折。
6. **反「粉红大象」原则**：对 MiniMax H3 / HappyWan / Veo 等对否定词敏感的模型，用正向物理画面替代 `no / don't / without / 不要 / 禁止`（如写 `clean unobstructed background` 而非 `no clutter`）。
7. **局部修改锁定不变量**：做图生图/局部修图时，用结构化 `KEEP`（构图、机位、光比、面部五官、背景几何）+ `CHANGE`（唯一改动项）或清晰 JSON 字段约束，防止全局漂移。

---

## 3. 五套 0-GPU 复合工作流配方（AI 客户端自由组合）

| 配方 | 适用场景 | 推荐编排链路 |
| :--- | :--- | :--- |
| **1. Contact Sheet 多机位探索** | 低成本一次产出 4/9 个构图候选再挑优精绘 | `direct_image` 生成 2×2/3×3 构图格 → `transform(operation:"slice_grid", cols:2, rows:2, trim_gutters:true)` → 挑中面板 `direct_image(refs:[{artifact_id}])` 1:1 高清重绘 → `direct_video(mode:"i2v")` |
| **2. 角色/场景参考拼板锁一致性** | 多视角角色定妆、服装道具板、双帧锚定 | `transform(operation:"compose_ref_board", artifact_ids:[...], cols:2, background:"#D8D8D8")` → 作为参考板喂给 `direct_image` 或 `direct_video(mode:"first_last"\|"ref_images")` |
| **3. 尾帧接力长镜头（Frame Relay）** | 突破单镜时长上限的连续长运镜 | 第 1 镜成片 → `transform(operation:"extract_frame", artifact_id, frame_mode:"last")` → 抽出的尾帧作为第 2 镜 `refs:[{artifact_id, role:"first_frame"}]` |
| **4. 多候选横评接触表** | 一次展示多个生成版本给用户盲选 | `transform(operation:"contact_sheet", artifact_ids:[...], labels:["A","B","C","D"], cols:2)`（复用底层 0-GPU 接触表引擎，标牌画在画面上方黑条绝不压图） |
| **5. 多镜打包容器安全拆条** | Kling 等原生 `multi_prompt` 多镜一镜出再拆分 | `direct_video(sub_shots:[...])`（服务端自动登记 `multi_shot_container` 来源证明）→ `transform(operation:"split_container", artifact_id)`（仅认服务端生成且 SHA-256 未篡改容器，外部导入素材自动拒绝） |

> **安全上限提醒**：`slice_grid` / `compose_ref_board` 强制上限 `cols/rows <= 12`、`panels <= 64`、单图 `<= 64M` 像素 / `50 MiB`；本地路径严格受 `AllowLocalPaths` 与白名单根目录约束；远程 URL 强制走 SSRF 防护客户端。

---

## 4. 主流模型方言速查表（优先以 `studio://capabilities/active` 实测为准）

### 视频模型方言
| 模型家族 | 典型参考标签与协议特点 | 提示词关键禁忌与强项 |
| :--- | :--- | :--- |
| **Seedance 2.5 / 2.6** | `@Image 1` / `@Video 1` / `@Audio 1`；原生四括号 `{对白}` `<音效>` `(BGM)` `【屏显】` | 首尾帧（`first_last`）与全能参考（`ref_images`）互斥；写实人脸须走素材库 URI 或同账号闭环 |
| **MiniMax H3 / Hailuo** | `first_frame` / `last_frame` / 主体参考；768P/1080P/2K | **严禁否定词**（粉红大象效应）；单镜聚焦 1 个清晰物理动作，微表情表现强 |
| **HappyWan** | `<Picture 1>` / `<Video 1>` / `<Audio 1>` | 勿混用 `@Image 1`；同样偏好正向动作描述与明确运镜节奏 |
| **Google Veo 3 / 3.1** | 离散时长 `4 / 6 / 8s`；原生声画同步（`generate_audio`） | 同步写清对白语气、环境底噪与脚步/风声细节；明确首尾帧防镜头漂移 |
| **Kling 2.1 / 3.0** | `first_frame` + `tail_image_url` / `<<<image_1>>>`；3.0 支持 `sub_shots` 多镜容器 | 时长 `5 / 10s`；打斗与大幅度肢体运动物理稳定性强 |
| **Wan 2.2 / 2.5 / 2.6** | `480P / 720P / 1080P`；支持 `negative_prompt` 与 `seed` | 明确镜头焦段与主体运动方向；2.5/2.6 支持原生有声 |

### 图片模型方言
| 模型家族 | 核心能力与强项 | 写作要点 |
| :--- | :--- | :--- |
| **FLUX.2 Pro / Max & Kontext** | 写实摄影质感强；Kontext 专注局部编辑与多图融合；`fal` 走异步队列可断点恢复 | 用自然完整英语摄影句子，色值可直接写精确 HEX；编辑时用 `KEEP / CHANGE` 锁构图 |
| **Nano Banana 2/3 & Gemini 3 Pro** | 最多 14 张参考图；极强中文/英文排版与 2×2/3×3 分镜表遵循度 | 适合角色三视图、海报字效、多格分镜接触表与多参考融合 |
| **Seedream 5.0 / 5.5** | 最多 10 张参考图；原生支持 `transparent_bg:true` 透明底 | 适合抠图道具、贴纸叠层、中文图文海报与国风/漫剧角色板 |
| **DashScope Wan 2.7 Image** | 最多 9 张参考图多图编辑；Pro 支持 4K | 中文语义理解自然，适合中文短剧空景与多角色同框 |
| **GPT Image** | 极强结构化指令与透明底 UI/图标/贴纸生成 | 适合信息图元素、精确文字标签与扁平矢量/产品合成图 |
