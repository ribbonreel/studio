# 03 · 本机原片零拷贝导入、实拍剪辑与 Vault B-Roll 库

> 适用于：手机/相机实拍素材、录屏、访谈长视频、本地 B-roll 素材库剪辑（全程 0 云端视频费）。

## 1. 原生桌面端全局直读与跨盘零拷贝（无需拷贝进 `inbox`）

- **全盘直读 + 敏感路径护栏**：原生桌面端直接接受本机任意磁盘路径（如 `D:\footage\4k.mp4`、`~/Downloads/clip.mov`、外置 SSD `/Volumes/T7/...`），内置黑名单自动拦截 `secrets.enc` / `.api_token` / `studio.db` / `.ssh/` 等敏感文件。
- **`import_shot_media` 零拷贝策略（`storage_mode`）**：
  - `"auto"`（默认，强烈推荐）：同盘走 APFS `clonefile` 或硬链接（0 字节额外占用）；跨盘（如 Windows `D:\` → `C:\` 或外置 SSD）自动切换为 `external_ref` **原地外部引用**（0 字节拷进 C 盘，网页看台通过 `/media/_ext/{artifact_id}/{filename}` 原生 HTTP Range 流畅拖动预览，GC 与删项目绝不触碰用户原片）。
  - `"in_place"`：强制纯外部原地引用（不写 `MediaRoot`）。
  - `"copy"`：显式拷贝进项目目录（适合归档/打包迁移）。
- **大文件毫秒级指纹**：>64 MiB 本地视频自动走头/中/尾抽样指纹，导入 4K/ProRes 原片（最高支持 64 GiB）无需漫长全盘哈希等待。
- **仅以下情况使用 `inbox_dir` / `POST /api/v1/inbox/upload`**：局域网/受限目录模式（`allow_local_paths: false`），或 `ego-browser` 刚从网页新下载需要中转的临时文件。

## 2. 实拍原片 5 步 0-GPU 自动精剪流水线

1. **建项目**：`project_manage(action:"create", name:"...", config:{"is_ai_generated":false})`
2. **零拷贝导入主镜头**：`import_shot_media(project_id, shot_key:"S01", source_path:"D:\\raw\\take1.mp4", storage_mode:"auto", source_origin:"raw_capture", is_ai_generated:false, auto_create_shot:true)`
3. **词级转写 + 文字粗剪（Paper Edit）**：
   - `edit_timeline(action:"transcript", project_id)` → 生成/复用缓存逐字稿（不改时间线）；
   - `edit_timeline(action:"paper_edit", project_id, mode:"auto", target_breath_sec:0.18, auto_punch_in:true)`（长访谈抽竖屏高光用 `mode:"highlight_clips"`）。
4. **沉淀本地 B-roll 进 Vault 并一键润色**：
   - `edit_timeline(action:"ingest_vault_broll", source_path:"D:\\broll\\city_night.mp4", tags:["city","night","cyberpunk"])` → 零拷贝入库并建检索索引；
   - `edit_timeline(action:"search_vault_broll", query:"city night")` 随时检索；
   - `edit_timeline(action:"macro", project_id, macro:"talking_head_polish", dry_run:true)` → 自动把命中的 Vault B-roll + Typst 信息卡编排进干讲段。
5. **540p 局部快览 → 出母带**：`edit_timeline(action:"preview", project_id, start_sec:0, end_sec:12)` → 确认后 `review_and_deliver(action:"deliver_master")`（或 `workflow_run(entry:"delivery")`）。
