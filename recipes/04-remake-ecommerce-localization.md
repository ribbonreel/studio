# 04 · 爆款复刻、商品 UGC 带货与 12 语种出海

[← 返回菜谱目录](./README.md)

> 提示：本页涉及的 `reference_remake`、`ab_hook_matrix` 与 `localize` 属于 Pro 商业加速套件，装好即赠 **7 天免费 Pro 试用（免绑卡）**，可通过 `studio_status(action: "license_start_trial")` 一键体验。

---

## 6. 爆款视频 1:1 复刻与角色替换

- **输入方式**：一句话 + 参考原片 + 主角定妆照
- **先准备**：提供参考原片本机路径（如 `D:\refs\ref.mp4` 或放入 `inbox/`），并把要替换的新主角清晰定妆照发给 AI
- **参考成本**：本地离线拆镜、音频提取与蓝图构建均为 **¥0**；渲染视频按你选定的官方模型秒价计费
- **核心能力**：
  - `reference_remake(decompose)` 离线提取镜头切点、运镜节奏、伴奏与字幕蓝图；
  - `audit_readiness` 渲染前补齐全部阻断项；
  - 支持纯 V2V（`edit_source_video`）或运镜参考（`motion_video`）换角复刻与动态表情同步，成片后运行 `compare` 输出四维保真对比得分。

### 一句话指令（中文）

```text
先 0 费用离线拆镜 [填入参考原片本地路径] 建复刻蓝图，把主角换成我发的这张形象，保留原片运镜、动作节奏与画面氛围，开启表情同步并给我看四维保真对比分。
```

### One-Sentence Prompt (English)

```text
Run zero-cost offline decomposition on [local path to ref.mp4] with `reference_remake`, swap the lead character to the portrait I attached while keeping original camera pacing and atmosphere, run `audit_readiness` before rendering, and show the 4-dimension fidelity comparison after delivery.
```

- **公开工具与选项**：`reference_remake(decompose / get / audit_readiness / compare)` · `import_asset_image` · `shot_manage` · `workflow_run`

---

## 7. 电商商品 UGC 实证带货与 A/B 钩子

- **输入方式**：一句话 + 真实商品实拍图（可选附加 1 段手机实拍特写放 `./inbox/`）
- **先准备**：把真实商品图发进 AI 对话框或放进 `./inbox/`
- **参考成本**：成片视频按官方模型秒价计费；成片后的前 3 秒 A/B 钩子矩阵（`ab_hook_matrix`，最多 5 版）为 **¥0 视频渲染费**
- **核心能力**：
  - 将商品实拍图绑定为 `prop_plate` 外观锚点，或与手机实拍特写混编，防止 Logo 与包装文字畸变；
  - 成片后零渲染费批量裂变多版前 3 秒投流钩子，并过 11 个国内外平台（含抖音、小红书、TikTok 等）安全区与合规预检。

### 一句话指令（中文）

```text
围绕这张商品图做一条 30 秒 UGC 实证带货片（product_proof_ugc_ad），主打「[三秒去咖啡渍、不留水痕]」，用 prop_plate 锁死外观不畸变；出片后用 ab_hook_matrix 0 渲染费生成 3 版前 3 秒钩子，按抖音/小红书打包。
```

### One-Sentence Prompt (English)

```text
Create a 30-second product-proof UGC ad (`product_proof_ugc_ad`) around this product photo highlighting "[removes coffee stains in 3 seconds with zero residue]". Lock packaging via `prop_plate`, then generate 3 opening 3-second hook variants at zero video-render cost with `ab_hook_matrix` and package for TikTok/Reels.
```

- **公开工具与选项**：`project_manage` · `import_asset_image(prop_plate)` · `review_and_deliver(ab_hook_matrix / publish_kit)`

---

## 8. 跨境一键出海：1 条中文片变 12 语种多国版本

- **输入方式**：一句话 + 已有 Studio 项目或外部 `./inbox/` 成品视频
- **先准备**：已有项目可直接执行；外部成品直接提供本机 `.mp4` 路径（或放进 `inbox/`），AI 会先零拷贝导入并本地提取字幕
- **参考成本**：**¥0 视频重渲费**（不重渲画面、保留原伴奏与环境声；仅在开启外语配音时按槽 5 TTS 官方价计费）
- **核心能力**：支持 12 种语言（单次最多输出 6 种语言），自动适配 TikTok、Instagram Reels、YouTube Shorts、ReelShort 竖屏安全区与双语防堆墙字幕。

### 一句话指令（中文）

```text
把这个视频（或先导入 [本地 master.mp4 路径] 提取字幕后）用 localize 一键出海做成 [英文 TikTok + 日文 Reels] 两个版本，烧录双语字幕（如需外语配音开启槽 5 TTS），原画面 0 重渲费。
```

### One-Sentence Prompt (English)

```text
Localize this project (or import [local path to master.mp4] first) into [English for TikTok + Japanese for Instagram Reels] using `review_and_deliver(localize)` with zero video rerendering and burned-in bilingual subtitles (enable slot-5 TTS if dubbed voiceover is needed).
```

- **公开工具与选项**：`import_shot_media` · `review_and_deliver(localize)`
