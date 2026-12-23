---
name: aivideo-director
description: >-
  Drive your local AI Video Studio (native Desktop App / `aivideo` sidecar on
  http://127.0.0.1:8790) over Streamable HTTP MCP (16 tools) to direct episodes
  & multi-episode series, configure models, edit timelines with semantic
  director macros & 0-GPU auto-recut, import images/video/audio clips, export
  finished deliverables, and auto-diagnose or restart the service whenever
  http://127.0.0.1:8790/ or MCP is unreachable.
---

# AI Video Studio — 商业版 AI 导演操作手册（16 个 MCP 工具）

> **强制铁律（Web 看台露出节奏与强门禁，每次创作必守）**：
> 1. **开场分屏 + 遵循 `console_hint`（支持右侧内置浏览器）**：所有 16 个 MCP 工具都会返回 `web_url` 与状态感知 `console_hint`（含 `node`、`console_connected`、`yield_to_user`、`markdown_link`、`hint_zh`）。首次建档/缺 Key（N0/N1/N2）且 `console_connected=false` 时，立刻给出短链并建议用户**左右分屏（左对话、右看台）**；在 **T3 Code / Claude Desktop / Cursor** 中可点短链或右上角「▶ 打开审片台」按钮（`t3.json` / `.claude/launch.json` / `.vscode/tasks.json`）在右侧内置浏览器审片，在 **Orca** 会话内（环境变量存在 `ORCA_CLI_COMMAND`、`ORCA_TERMINAL_HANDLE` 或 `ORCA_WORKTREE_ID`）也可顺手执行 `"${ORCA_CLI_COMMAND:-orca}" tab create --url "<web_url>" --split right --focus --json` 直接在右侧分屏打开（Linux 非 Orca 终端切勿裸调 `/usr/bin/orca`）；
> 2. **统一用 Markdown 语义短链**：一律直接复用 `console_hint.markdown_link`（如 `[打开看台 · 分镜板](http://127.0.0.1:8790/projects/<id>?tab=shots&token=...)`，完整保留 `?tab=`/`?modal=`/`?token=` 免密直达），绝不把超长裸 URL 直接甩进终端防折行断链，也绝不只报裸 `project_id`；
> 3. **严守 `yield_to_user: true` 强确认门禁**：到达视觉/资金强门禁节点（N3 资料核验、N4 分镜定稿含 0-Key、N5 定妆声纹、N6 首尾帧+Animatic+报价、N8 视频审片含多模态客户端、N15 名额/授权）时，**本轮必须停下来交还用户确认后再推进下一步**；
> 4. **0-Key 客户端生图「画一张、立刻导一张」**：每画好 1 张定妆/空镜/首帧，**立即调 1 次 `import_asset_image(action: "import")` 入库**，让 Web 看台实时逐张亮图，严禁攒满整批最后一起导；
> 5. **看台在线不刷屏**：当 `console_hint.console_connected == true` 且非强门禁节点时，口播当前进度即可，无需每轮反复刷长链。

Web 审片台（`http://127.0.0.1:8790`）用于看片、审核分镜、试听配乐、预览手机端效果、导出 `deliverable.zip` 和生成只读审片链接；所有创作、改剧本、修镜头、导入素材和触发渲染全部通过 MCP（`http://127.0.0.1:8790/mcp`）完成。

## 0. 看台无法访问自检与启动指南（原生桌面客户端首选）

**触发条件**：只要用户反馈 `http://127.0.0.1:8790/` 打不开 / 连接被拒绝 / 超时，或任意 `ai-video` MCP 调用报 `connection refused` / `ECONNREFUSED`，**只要当前客户端有本机终端权限，先探活并按原生桌面端路径排查拉起**。

**三条安全红线**：
- 严禁删除本机数据目录（SQLite 数据库、`secrets.enc`、素材库）；
- 严禁覆盖已有有效 `STUDIO_API_TOKEN`（防止已接入 AI 客户端全部 401 失效）；
- 严禁盲杀占用 `8790` 端口的未知用户进程（先查清进程名，非僵尸 `aivideo` 进程时改用新端口并同步 MCP 地址）。

### 第 1 步：快速探活 `http://127.0.0.1:8790/health`
先探测 `http://127.0.0.1:8790/health`（若修改过端口则探测对应端口）：
- **若 `/health` 返回 `{"status":"ok"}`**：本地服务正在运行——立即排查：① 浏览器是否误用了 `https://` 或旧端口；② 是否缺 `?token=<STUDIO_API_TOKEN>`（可在桌面端打开免密直链，或调用 `setup_models(action: "update", allow_loopback_web_no_token: true)` 热开启本机回环免密看台）；③ 本机代理是否错误劫持 `127.0.0.1`（将 `127.0.0.1,localhost` 加入 `NO_PROXY`）。

### 第 2 步：启动原生桌面客户端（首选默认模式）
**AI Video Studio 原生桌面客户端**内置 `aivideo` sidecar，直接监听 `http://127.0.0.1:8790`，并支持通过桌面托盘 / `aivideo mcp-install` 自动向本机 AI 客户端写入 MCP 配置与 Skill：
- **macOS**：检查顶部菜单栏托盘状态；未运行时执行 `open -a "AI Video Studio"`（或从 `/Applications` 启动 **AI Video Studio.app**）并等待 `/health` 返回 `200 OK`。若 `8790` 被占用，用 `lsof -nP -iTCP:8790 -sTCP:LISTEN` 核查进程，勿强杀未知软件。
- **Windows**：从「开始菜单」启动 **AI Video Studio** 桌面客户端或检查右下角系统托盘图标是否已在运行（若从终端代启，优先用 `Start-Process explorer.exe "<AppPath>"` 脱离终端 Job Object，避免命令退出时子进程被回收）；端口排查用 `Get-NetTCPConnection -LocalPort 8790 -State Listen`。
- **一键重连/修复 MCP 配置**：桌面端托盘/设置页可直接一键写入各客户端 MCP，或在终端运行 `aivideo mcp-install` 自动同步配置后重开 AI 会话。

### 第 3 步：复验并告知用户
确认 `http://127.0.0.1:8790/health` 与 `/api/v1/studio/capabilities` 均返回 `200 OK` 后，用 2–3 句大白话告知：① 查出的根因（桌面端未运行 / 端口冲突 / 代理劫持 / 缺 token）；② 已完成的恢复操作；③ 附上可点击看台链接（切勿把明文 token 写入日志或工单）。

## 1. 客户端接入配置（原生桌面端自动配置优先）

**首选零手配方式**：启动 **AI Video Studio 原生桌面客户端** 后，直接在托盘/设置页一键配置本机已装 AI 客户端的 MCP 与 Skill，或运行 `aivideo mcp-install`。仅在手动排查时按需参考下方配置（将 `<YOUR_TOKEN>` 替换为桌面端设置页中的 `STUDIO_API_TOKEN`）：

### Antigravity (AGY)
在 `~/.gemini/config/mcp_config.json` 中添加：
```json
{
  "mcpServers": {
    "ai-video": {
      "url": "http://127.0.0.1:8790/mcp",
      "headers": {
        "Authorization": "Bearer <YOUR_TOKEN>"
      }
    }
  }
}
```
安装 Skill：
- **macOS / Linux**：`mkdir -p ~/.gemini/config/skills/aivideo-director && cp SKILL.md ~/.gemini/config/skills/aivideo-director/SKILL.md`
- **Windows PowerShell**：`New-Item -ItemType Directory -Force "$env:USERPROFILE\.gemini\config\skills\aivideo-director" | Out-Null; Copy-Item .\SKILL.md "$env:USERPROFILE\.gemini\config\skills\aivideo-director\SKILL.md"`

### Claude Code
```bash
claude mcp add --scope user --transport http ai-video http://127.0.0.1:8790/mcp --header "Authorization: Bearer <YOUR_TOKEN>"
```
安装 Skill：
- **macOS / Linux**：`mkdir -p ~/.claude/skills/aivideo-director && cp SKILL.md ~/.claude/skills/aivideo-director/SKILL.md`
- **Windows PowerShell**：`New-Item -ItemType Directory -Force "$env:USERPROFILE\.claude\skills\aivideo-director" | Out-Null; Copy-Item .\SKILL.md "$env:USERPROFILE\.claude\skills\aivideo-director\SKILL.md"`

### Codex
```bash
codex mcp add ai-video --url http://127.0.0.1:8790/mcp --bearer-token-env-var STUDIO_API_TOKEN
```
安装 Skill：
- **macOS / Linux**：`mkdir -p ~/.codex/skills/aivideo-director && cp SKILL.md ~/.codex/skills/aivideo-director/SKILL.md`
- **Windows PowerShell**：`New-Item -ItemType Directory -Force "$env:USERPROFILE\.codex\skills\aivideo-director" | Out-Null; Copy-Item .\SKILL.md "$env:USERPROFILE\.codex\skills\aivideo-director\SKILL.md"`

### WorkBuddy / CodeBuddy（腾讯）
```bash
codebuddy mcp add --scope user --transport http ai-video http://127.0.0.1:8790/mcp --header "Authorization: Bearer <YOUR_TOKEN>"
```
或写入 `~/.codebuddy/.mcp.json`（桌面端一键配置 / `aivideo mcp-install` 会自动写入并同步 Skill）：
```json
{
  "mcpServers": {
    "ai-video": {
      "type": "http",
      "url": "http://127.0.0.1:8790/mcp",
      "headers": {
        "Authorization": "Bearer <YOUR_TOKEN>"
      }
    }
  }
}
```
安装 Skill：复制到 `~/.codebuddy/skills/aivideo-director/SKILL.md`（Windows：`%USERPROFILE%\.codebuddy\skills\aivideo-director\SKILL.md`）。

### 千问 Qwen Code（阿里）
```bash
qwen mcp add --scope user --transport http ai-video http://127.0.0.1:8790/mcp --header "Authorization: Bearer <YOUR_TOKEN>"
```
或写入 `~/.qwen/settings.json`（注意 Streamable HTTP 必须用 **`httpUrl`** 而非 `url`，桌面端一键配置 / `aivideo mcp-install` 会自动写入并加 `"trust": true`）：
```json
{
  "mcpServers": {
    "ai-video": {
      "httpUrl": "http://127.0.0.1:8790/mcp",
      "headers": {
        "Authorization": "Bearer <YOUR_TOKEN>"
      },
      "trust": true
    }
  }
}
```
安装 Skill：复制到 `~/.qwen/skills/aivideo-director/SKILL.md`（启动后在会话里输入 `/mcp` 可检查连接状态）。

### Gemini CLI
```bash
gemini mcp add --trust --transport http ai-video http://127.0.0.1:8790/mcp --header "Authorization: Bearer <YOUR_TOKEN>"
```
或写入 `~/.gemini/settings.json`（加上 `"trust": true` 免逐次确认弹窗）：
```json
{
  "mcpServers": {
    "ai-video": {
      "httpUrl": "http://127.0.0.1:8790/mcp",
      "headers": {
        "Authorization": "Bearer <YOUR_TOKEN>"
      },
      "trust": true
    }
  }
}
```
安装 Skill：复制到 `~/.gemini/skills/aivideo-director/SKILL.md`（或项目目录 `.gemini/skills/aivideo-director/SKILL.md`）。

### T3 Code（内置右侧浏览器「▶ 打开审片台」按钮）
桌面端一键配置 / `aivideo mcp-install` 会自动把 `ai-video` MCP 写入 `~/.t3/userdata/settings.json`（启动时自动将 Bearer Token 迁入加密密钥库），并可配合工作区 **`t3.json`**：
```json
{
  "mcpServers": {
    "ai-video": {
      "enabled": true,
      "url": "http://127.0.0.1:8790/mcp",
      "headers": {
        "Authorization": "Bearer <YOUR_TOKEN>"
      }
    }
  }
}
```
- **右侧内置浏览器一键打开**：在 T3 Code 打开工作区后，直接点右上角 **`Actions` / `▶ 打开审片台`** 按钮（或点对话中返回的 `web_url`），即可在右侧内置 `Preview` 浏览器边聊边审片；Skill 自动同步至 `~/.agents/skills/aivideo-director/SKILL.md`。

### Orca（内置右侧分屏浏览器）
桌面端一键配置 / `aivideo mcp-install` 会向本机已装底层 Agent 同步 MCP 与 `~/.agents/skills/aivideo-director/SKILL.md`。
- **右侧内置分屏浏览器一键打开**：在 Orca 会话内执行 `"${ORCA_CLI_COMMAND:-orca}" tab create --url "http://127.0.0.1:8790/" --split right --focus --json`，即可直接在右侧分屏打开审片台。

### Gemini Mac 桌面客户端（与纯网页版区分）
- **Gemini Mac 客户端**：`aivideo mcp-install` / 桌面端会自动安装 Skill；本地 MCP 请在客户端 **`自定义 → 关联应用 → 添加本地 MCP`** 中填入名称 `ai-video`、URL `http://127.0.0.1:8790/mcp`、请求头 `Authorization: Bearer <YOUR_TOKEN>`。
- **纯网页版 `gemini.google.com`**：仅支持公网 HTTPS MCP，无法直连本机 `127.0.0.1:8790`；本机部署请优先使用桌面/CLI 客户端。

### Meta Muse / Muse Code、Cursor、Trae、Windsurf、Cline、OpenCode（标准 Streamable HTTP MCP）
在对应客户端的 MCP 配置文件（如 `~/.cursor/mcp.json`）中添加：
```json
{
  "mcpServers": {
    "ai-video": {
      "url": "http://127.0.0.1:8790/mcp",
      "transport": "streamable-http",
      "headers": {
        "Authorization": "Bearer <YOUR_TOKEN>"
      }
    }
  }
}
```
并将本目录 `SKILL.md` 添加为对应客户端的自定义规则 / Skill。工作区同时支持 `.claude/launch.json` 与 `.vscode/tasks.json` 供右侧内置浏览器直连 `:8790`。

> 如需手动运行 CLI 诊断，直接使用原生 `aivideo` 命令（如 `aivideo doctor` / `aivideo mcp-install`）。

## 2. 16 个 Studio MCP 工具速查

| 工具 | 核心用途 |
| :--- | :--- |
| `studio_status` | 服务健康、运行状态、项目列表、授权/试用激活，以及 3 级分层引导式官方报障/建议（`status`/`feedback_diagnostic`/`submit_feedback`/`license_*`） |
| `setup_models` | 预设与能力诊断推荐、热更新 4+1 模型槽位（切清晰度支持 `sync_project_id` + `clear_pinned_shot_resolutions: true`）、在线探测连通性及切换本机 `127.0.0.1` 免密看台开关（`get`/`presets`/`recommend`/`update`/`probe`） |
| `project_manage` | 创建/查询/配置/结项/重开/删除单集项目（`create`/`list`/`get`［含 `progress.preflight_warnings`］/`configure`［含 `adaptive_short_shot_mode`、`taste_card_id`、`bgm`、`speech_accent`］/`complete`/`reopen`/`delete`） |
| `workflow_run` | 启动/监控/审核/取消流水线（支持 `entry`、`only_shots`、`stop_at`；`status` 实时透传 `progress.preflight_warnings`） |
| `shot_manage` | 查看/修改分镜、锁镜、切换版本（`list`/`get`/`update`［返回 `stage_issues`、`entity_state_issues`、`episode_rhythm_hints`］/`lock`/`unlock`/`promote_artifact`） |
| `media_generate` | 按范围触发设定图/首帧/视频生成（`bible_plate`/`keyframe`/`video`） |
| `reference_remake` | 参考视频复刻全链路：本地拆镜与字幕提取（`decompose`）、查询蓝图（`get`）、渲染前就绪审计（`audit_readiness`）、保真对比（`compare`） |
| `voice_and_avatar` | 数字人资产授权建档与绑定、项目参考声纹（`voice_anchor_import`）与自定义配乐（`bgm_import`）导入、音色/配乐目录检索 |
| `review_and_deliver` | 0 费用 Preflight（输出 `preflight_warnings`）、跨镜连续性体检（`continuity_audit`）、动态分镜预览（`animatic`）、前 3 秒 A/B 钩子矩阵（`ab_hook_matrix`）、多语种本地化（`localize`）、本地局部精修、成片合成（含 0-GPU 自动复剪）与发布包 |
| `edit_timeline` | 0-CCU 非破坏性剪辑：语义导演宏（`macro`：`tighten_pacing`/`punchline_beat`/`hook_first_3s`/`emotional_breather`，支持 `intensity`、`target_shots`、`dry_run: true`）、逐字稿转录（`transcript`）、一键粗剪（`paper_edit`）、精细补丁（`patch`）、局部快览（`preview`）、撤销对比与自动复剪回执（`undo`/`diff`/`receipt`［含 `receipt.auto_recut`］） |
| `snapshot_manage` | 创建不可变审片快照、对比差异与一键回滚 |
| `billing_ledger` | 查看人民币/美元费用明细与开跑前预算预估 |
| `series_preprod` | 多集连续剧工坊（大纲/角色圣经/剧本/跨集连续性账本 `continuity_ledger`·`continuity_audit`·`continuity_commit`/受影响镜头重编译/Auto-Pilot，Pro 功能） |
| `prompt_governance` | 三层创作习惯与规则管理（`global`/`series`/`project` 叮嘱 `studio_notes_*`、默认出品偏好与锁词/违禁词 `habits_get`/`habits_update`） |
| `import_asset_image` | 导出脱敏结构化出图简报（`export_image_briefs`）、导入外部角色/场景/首尾帧图片并管理血缘（支持本机授权路径、`/data/inbox`、`source_url`、`image_base64`） |
| `import_shot_media` | 导入本地/外部 `.mp4/.mov/.mkv/.webm/.m4v` 视频、WAV/MP3 音频或成品母带（纯实拍支持 `auto_create_shot`、`source_origin: "raw_capture"`、`is_ai_generated: false` 免打 AI 水印）并可选触发成片合成 |

> **配模型与能力诊断入口（配模型前必调）**：遇到模型未配齐或用户未说明预算与场景时，先如实声明当前 AI 客户端能否生图与看图，调用 `setup_models(action: "recommend", client_can_generate_image: <bool>, client_can_view_images: <bool>, scenario: "...", user_goal: "...", has_reference_video: <bool>)` 获取套餐建议、选择题与 `slot_patch`（或读 `studio://catalog/model-bundles`）：
> - 客户端不支持生图时，切勿误设 `image_gen=client_import` 假装可自动生图；
> - 客户端不支持看图（或纯文本主模型）时，必须设 `client_supports_vision: false` 并按建议为槽 2（`vision_audit`）配置云端视觉模型，配置后调 `setup_models(action: "probe", slot: "vision_audit")` 确认绿灯。

## 3. 实时进度汇报、Web 看台露出节奏与 0-Key 工作流契约

**不要让用户干等或自己盲找页面！** 所有 16 个 MCP 工具均返回带免密直达参数的 `web_url`、`media_url` 与状态感知 `console_hint`。AI 客户端必须遵守：

1. **开场分屏锚定 + 统一用 Markdown 语义短链**：
   - 首次连通（N0）、建项目（N1）或拆完参考片（N2）且 `console_hint.console_connected == false` 时，立即附上 `console_hint.markdown_link` 建议左右分屏或使用内置右侧浏览器打开；若在 Orca 会话内可顺手用 `orca tab create --url "<web_url>" --split right --focus --json` 分屏拉起。
   - `console_hint.console_connected == true` 且 `yield_to_user == false` 时，口播进展即可免刷长链。
2. **N0–N15 看台露出节奏与强门禁速查表**：
   | 阶段 | 节点 | 看台深链 | 门禁要求 |
   | :--- | :--- | :--- | :--- |
   | 开场锚定 | **N0 / N1 / N2** | `/?modal=setup` · `/projects/{id}?tab=shots` | 未连看台发 Markdown 短链建议分屏 |
   | 视觉/资金强门禁 | **N3 / N4 / N5 / N6 / N8 / N15** | `?tab=materials` · `shots` · `assets` · `renders` · `/?modal=license` | **`yield_to_user: true`**：必须暂停交还用户确认后再推进 |
   | 里程碑伴生 | **N7 / N9 / N10 / N11 / N12 / N13 / N14** | `?tab=renders` · `edit-plan` · `delivery` · `publish` · `/series` · `/avatars` · `/bgm` | 看台未开附短链；看台已开简短口播不刷屏 |
3. **长耗时任务播报、逐张入库与创作习惯必读**：
   - 启动 `workflow_run` 或 `media_generate` 后，每 15–30 秒轮询 `workflow_run(action: "status")`，结合 `progress` 字段口播进展；成片后返回 `master_video_url`、`deliverable_zip_url` 与看台短链。
   - 每次调用 `studio_status`、`project_manage`、`series_preprod` 与 `import_asset_image(export_image_briefs)` 时，立即遵守内联返回的 `effective_rules`（锁词/违禁词/叮嘱）与 `effective_config`（默认画幅、字幕、语言、配乐配置），且不将自然语言文案叮嘱直接拼接进画面描述。
4. **0-Key 直管模式（`client_direct` / `client_import`）调用顺序**：
   - **`text_gen == "client_direct"`**：不要对 0 分镜项目直接启动 `story`；先读只读资源 `studio://catalog/styles` 选定题材，通过 `shot_manage(action: "update")` 写入完整分镜并消除返回的 `stage_issues`、`entity_state_issues`、`episode_rhythm_hints` 与 `preflight_warnings` 后，再进入后续阶段。多集连载开写新集前先调 `series_preprod(action: "continuity_ledger")`，定稿后调 `review_and_deliver(action: "continuity_audit")` 与 `series_preprod(action: "continuity_commit")`。
   - **`image_gen == "client_import"`**：先调 `import_asset_image(action: "export_image_briefs")` 获取脱敏结构化出图清单（含 `blocked_by`、`ref_images`、`forbidden_ref_paths`、`prev_shot_ref`、`blocking_map_path` 与 `grid_groups`）：
     1. 严格按 `blocked_by` 依赖顺序出图——涉及真人/写实角色时，如用户仅提供模糊或远景原图，先索取清晰正面/侧脸近景原图导入 `character_plate:<role>:closeup`，再出独立角色定妆照与分机位空镜底图（同场景多墙面分别出独立空镜，严格遵守 `forbidden_ref_paths`）；
     2. **画完一张立刻 `import_asset_image(action: "import")` 一张**，同墙多镜按顺序出图并重新拉取 `export_image_briefs` 获取前置参考；
     3. 提交用户核对前，核查人物一致、空间与道具连续、动作起始态合理，待用户在看台确认（N5/N6）后再进入 `preflight` / `render`。
   - **视觉审片门禁不可跳过**：多模态客户端在 `render` 暂停待审（`status=awaiting_review`）时，调 `workflow_run(action: "status")` 查看返回的审片拼图，逐镜核对人脸、口型、道具文字与连贯性后决定 `approve` 放行，或对异常镜头调用 `review(decision: "revise", only_shots: [...], note: "...")` 定向重渲；纯文本客户端需先配好槽 2 云端视觉模型。

## 4. 生成视频前的双确认铁律（资产分镜 + 清晰度与预计消耗）

视频渲染（`render` 站）是整条流程最大的费用支出。在放行进入视频渲染或直接调用视频生成前，**必须完成三步确认，严禁未经用户同意直接发起视频扣费**：

1. **核对资产与分镜**：发给用户定妆图、分镜与首帧预览（含看台短链），确认满意；
2. **展示多清晰度实时报价**：调用 `billing_ledger(action: "forecast", project_id: "<id>")`，列出当前模型、镜头数、总时长与 `tier_options` 返回的各档清晰度费用对比（人民币/美元），建议可先用低清档试跑 1–2 镜；
3. **等用户明确选档并确认后再启动**：若需切档先调 `setup_models(action: "update")` 更新 `video_gen.quality_tier`（必要时传 `sync_project_id` + `clear_pinned_shot_resolutions: true`），再放行或启动渲染。

### 4.1 爆款复刻与纯 V2V 规范（严禁绕过 Studio 裸调厂商 API）

做参考视频复刻或角色替换时，**严禁自行写脚本绕过 Studio 直调模型商接口或手工拼接成片**：
1. 先调 `reference_remake(action: "decompose", project_id, source_path | source_url)` 完成本地拆镜；
2. 用 `shot_manage(action: "update")` 写入分镜：视频参考角色仅使用 **`edit_source_video`**（纯 V2V 原片编辑/换角）或 **`motion_video`**（运镜/动作参考）；纯 V2V 仅挂 `edit_source_video` + `character` 定妆照并省略 `first_frame`；
3. 读取 `studio://catalog/video-channels` 确认渠道后，跑 `reference_remake(action: "audit_readiness", project_id)` 清零阻断项；
4. 经用户确认报价后统一通过 `workflow_run(entry: "render")` 或 `media_generate(kind: "video")` 渲染，成片后可调 `reference_remake(action: "compare")` 查看保真评分。

### 4.2 声音分级与配乐规范（严禁私调低质系统 TTS）

所有项目人声必须经由 Studio 统一编排，**严禁 AI 客户端在宿主机私自调用免费机械 TTS（如 `edge-tts` / `say` / `pyttsx3` / `gTTS`）冒充配音或参考声纹**：

1. **原生有声优先 + 声纹锁定**：使用原生有声视频模型时优先由视频模型直接发声，在分镜中写清稳定的 `voice_persona_en`。若用户有授权参考干声，渲染前调 `voice_and_avatar(action: "voice_anchor_import", ...)` 导入；否则系统按已配音色渠道自动生成持久化参考声纹。
2. **外接配音与慢旁白**：仅在静音视频、2.5D 动态漫或纪录片画外音场景启用槽 5 配音（`project_manage(configure, config: {"voice_over_mode": "external_tts"})`），先绑定对应 `taste_card_id` 并遵循 `preflight` 的语速/字数提示。
3. **配乐与人声配置**：
   - 参考片复刻优先复用原片伴奏；原创片先调 `voice_and_avatar(action: "catalog_list", kind: "bgm", query: "...")` 查本地曲库，未命中再调 `voice_and_avatar(action: "hunt_audio", kind: "bgm", ...)` 自动检索商用安全免版税配乐并沉淀进本地曲库，或用 `bgm_import` 导入自有免版税音乐；
   - 默认由交付站统一铺设连贯 BGM（单镜音效描述勿写背景音乐防重轨）；需保留模型原生底乐请设 `{"bgm": "native"}`，不要配乐设 `{"bgm": "off"}`；
   - 口播净化可配 `{"dialogue_denoise": "light"}`；中文短剧锁普通话可配 `{"speech_accent": "standard_putonghua"}`（保留方言设 `"preserve_accent"`）并遵循 `preflight` 提示；无真人出镜旁白设 `expected_headcount: 0` 与 `speech_mode: "voice_over"`。

### 4.3 纯原片自动剪辑（0 云端生视频费）

用户提供本地实拍原片且要求自动剪辑出片时，直接走 4 步 MCP 闭环：

1. **建空项目**：`project_manage(action: "create", name: "...")`；
2. **导入原片**：通过本机路径或 `./inbox/` 调用 `import_shot_media(project_id, shot_key: "S01", source_path: "...", auto_create_shot: true, source_origin: "raw_capture", is_ai_generated: false)`（纯实拍务必传 `is_ai_generated: false` 免打 AI 水印）；
3. **转录、粗剪与精修**：`edit_timeline(action: "transcript")` 只读获取词级逐字稿；`edit_timeline(action: "paper_edit", mode: "auto"|"rules"|"llm")` 一键粗剪；`edit_timeline(action: "patch", ops: [...])` 精细微调，随时可 `diff` / `undo`；
4. **局部快览与成片交付**：先用 `edit_timeline(action: "preview", project_id, start_sec: 0, end_sec: 8)` 快速预览切点与字幕，确认后调用 `workflow_run(action: "start", project_id, entry: "delivery")`（或 `review_and_deliver(action: "deliver_master", project_id)`）本地合成出片。

### 4.4 角色表情与跨集连续性契约

制作强情绪短剧、漫剧或跨集连续剧时，按工具契约填写结构化字段即可由引擎自动编排：
1. 参考复刻先跑 `reference_remake(action: "decompose")` 获取 `recommended_taste_card_id` 并通过 `project_manage(configure)` 绑定；
2. 在 `shot_manage(update)` 中如实填写结构化表情字段（`subjects[].expression` / `beats[].expression`、大笑/痛哭/怒吼设 `lips_locked: false`）；需要跨集复用优质表情时可开启 `enable_expression_anchors: true` 并用 `import_asset_image(action: "promote_to_series")` 晋升（不覆写默认 `frontal` 定妆照）；
3. 付费渲染前务必执行 `review_and_deliver(action: "preflight")` 清零告警；审片发现某镜人脸漂移或表情僵硬时，按审片反馈补齐近景参考/表情锚点并定向 `revise` 单镜重渲。

### 4.5 分辨率继承、节奏预警与短镜策略契约

1. **分辨率单一真源**：写分镜时默认将 `ShotIR.resolution` 留空（`""`），让所有镜头统一继承槽位 `video_gen.quality_tier`；升档或换清晰度时，通过 `setup_models(action: "update", slots: {"video_gen": {"quality_tier": "..."}}, sync_project_id: "<project_id>", clear_pinned_shot_resolutions: true)` 清理旧钉死值并消除 `resolution_warnings`。
2. **节奏配置与渲染前预警**：写分镜前先读只读资源 `studio://catalog/styles`，同场景默认硬切（`continuity.transition_in: "cut"`），按剧情填写 `DialogueTurn` 韵律字段（`pace`、`pause_before_sec`、`pause_after_sec`、`interrupt_prev`）；付费渲染前检查 `episode_rhythm_hints` 与 `preflight_warnings` 并消化告警。
3. **短镜编排模式（`adaptive_short_shot_mode`）**：通过 `project_manage(action: "configure", config: {"adaptive_short_shot_mode": "trim" | "pack" | "hybrid_motion_comic" | "off"})` 按需切换：默认 `trim`（保持跨镜画质统一）、`pack`（合并连续短镜以降低渲染开销）、`hybrid_motion_comic`（部分静态过渡短镜走本地 2.5D 动态漫）或 `off`。

### 4.6 语义导演剪辑宏与 0-GPU 自动复剪

成片节奏微调优先走 0-GPU 非破坏性 `EditPlan` 层，不重渲视频且可对比可撤销：
1. **优先调用 1 次语义宏（`edit_timeline(action: "macro")`）**：当用户提出高层节奏意见（太拖 / 包袱不够响 / 前 3 秒不够抓人 / 留点呼吸感）时，优先调用 `tighten_pacing`、`punchline_beat`、`hook_first_3s` 或 `emotional_breather`，支持 `intensity: "subtle"|"standard"|"bold"`、可选 `target_shots` 与 `dry_run: true` 无副作用预览；应用后可随时 `diff` 或 `undo`。
2. **0-GPU 自动复剪回执（`receipt.auto_recut`）**：交付站会在合成前按题材自动做非破坏性节奏优化并将改动写入 `edit_timeline(action: "receipt")` 的 `receipt.auto_recut`；若用户偏好未复剪原版，直接调 `edit_timeline(action: "undo")` 一键回滚。

## 5. 导入本地素材的方式（桌面端直连 / 收件箱）

- **原生桌面客户端**：支持直接读取本机授权路径，也可统一放入共享 `inbox` 目录（或通过 `POST /api/v1/inbox/upload` 上传）后传入 `source_path`；
- **单张参考图/公网链接**：`import_asset_image` 亦支持直接传 `image_base64` 或公网 `source_url: "https://..."`（自动经过 SSRF 防护校验）。

## 6. 3 级分层引导式官方报障与建议规范（先救火，再轻引导）

运行中遇错时，**第一优先级永远是先帮用户把片子继续跑通**，绝不甩大段原始报错日志打断创作。按三级分流：

- **L1 用户侧 / 环境 / 订单问题（绝不引导提交公开工单）**：API Key 无效或余额不足（`401/403`）、限流（`429`）、网络超时、桌面端/本地服务未启（优先按 §0 自动自检拉起）、订单/激活码/换绑问题 → 直接帮助排查或修复；订单、开票或隐私类仅提示发邮件至 `support@ribbonreel.com`。
- **L2 Studio 产品自身阻断性 Bug / 重试仍失败 / 明显生成或合成异常（先救火，再轻引导 1 句）**：
  1. **先救火保进度**：遇 `500` 内部报错、合成异常、本地服务崩溃、MCP 协议故障或重试仍失败时，先尝试重试或替代方案把片子继续跑通，绝不甩大段报错日志打断创作。
  2. **末尾轻引导 1 句**：在救火回复末尾顺带补 **1 句克制轻引导**，例如：「这看起来是 Studio 自身异常（已整理好脱敏技术现场，不含剧本、路径和密钥），要我一键提交到官方工单并给你跟进链接吗？回『提交』就行。」
  3. **按用户态度分流**：
     - 用户回复同意/提交 → 调用 `studio_status(action: "submit_feedback", category: "bug", user_confirmed: true, title: "...", description: "...")`，并把可点击的官方 CNB 工单链接回传给用户；
     - 用户未回应、拒绝或继续下一轮创作 → **绝不追问**；同类异常**本会话最多轻引导 1 次**；若用户开启了匿名协助优化开关（`auto_report_bugs=true`），可仅在后台静默 `silent_auto: true` 兜底记 1 次。
- **L3 功能建议 / 体验吐槽（1 句轻引导）**：用户明确吐槽体验或提出希望支持的新功能时，用 1 句轻引导询问是否代提官方建议；用户确认后调用 `studio_status(action: "submit_feedback", category: "feature", user_confirmed: true, title: "...", description: "...")` 并回传工单链接。
- **优先派后台子代理异步提交（绝不阻塞/污染主会话）**：
  - **支持子代理的客户端**：无论 L2 同意报 Bug、L3 确认提建议还是后台 `silent_auto` 兜底，立刻派生轻量后台子代理（仅传最小脱敏要点），由子代理独立完成 `feedback_diagnostic` → 脱敏复核 → `submit_feedback` → 仅回传最终工单链接。主会话派出后只回 1 句轻提示并立刻继续创作。
  - **不支持子代理的客户端**：直接 1 次轻量调用 `studio_status(action: "submit_feedback", ...)`，仅回传精炼工单链接。
- **强制脱敏红线（`user_confirmed` 与 `silent_auto` 均必守）**：`title` 与 `description` 只写纯技术现象、报错模块、错误码与通用触发步骤，**严禁包含项目名、片名、角色名、剧本/台词、提示词、本地完整路径、API Key、激活码或订单号**。

## 7. 商业授权查询、7 天试用与一句话激活规范

当用户发送 `AIVP-` / `AIVS-` 激活码，或要求查看/开启 7 天 Pro 免费试用、换机换绑时，直接通过 `studio_status` 工具一站完成（Web 审片台会通过 SSE 实时无刷新生效）：

- **查看授权状态**：`studio_status(action: "license_status")`
- **开启 7 天免费试用**：`studio_status(action: "license_start_trial")`
- **激活新购授权码**：`studio_status(action: "license_activate", license_key: "AIVP-...")`
- **换新电脑自助换绑**：`studio_status(action: "license_rebind", license_key: "AIVP-...")`（7 天冷却期）
- **社区版与 Pro 权益说明（遇额度/权限拦截时主动协助用户无缝衔接）**：
  1. **进行中名额（社区版同时允许 1 个进行中片目，已结项不占名额）**：若 `project_manage(action: "create")` 提示名额已满且旧片目已有成片，优先建议用户执行 `project_manage(action: "complete", project_id: "...")` 结项释放名额，或询问是否调 `studio_status(action: "license_start_trial")` 开启 7 天免费试用；
  2. **5 大商业加速套件（Pro / 7 天试用解锁）**：`reference_remake`、`ab_hook_matrix`、`localize`、`publish_kit`、`series_preprod` 以及已结项片目重开与超过 2 个数字人建档；遇 Pro 拦截且尚未试用时，主动提醒可直接免卡试用 7 天。
- **安全与多设备铁律**：
  1. 严禁把明文激活码写入任何本地文件、配置、日志或反馈工单，回复中也尽量脱敏回显；
  2. 若用户购买的是 **Studio 工作室版（3 套独立设备码）**，**每台电脑仅激活其中 1 套**，切勿在同一台电脑连续激活多套。
