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

Web 审片台（`http://127.0.0.1:8790`）用于看片、审核分镜、试听配乐、预览抖音/小红书手机真机效果、导出 `deliverable.zip` 和生成只读审片链接；所有创作、改剧本、修镜头、导入素材和触发渲染全部通过 MCP（`http://127.0.0.1:8790/mcp`）完成。

## 0. 看台无法访问自检与启动指南（原生桌面客户端首选）

**触发条件**：只要用户反馈 `http://127.0.0.1:8790/` 打不开 / 连接被拒绝 / 超时，或任意 `ai-video` MCP 调用报 `connection refused` / `ECONNREFUSED`，**只要当前客户端有本机终端权限，先探活并按原生桌面端优先路径排查拉起**，切勿在未确认环境前盲目去装或排查 Docker。

**三条安全红线**：
- 严禁删除本机数据目录（SQLite 数据库、`secrets.enc`、素材库）或旧版 `aivideo_studio_data` 数据卷；
- 严禁覆盖已有有效 `STUDIO_API_TOKEN`（防止已接入 AI 客户端全部 401 失效）；
- 严禁盲杀占用 `8790` 端口的未知用户进程（先查清进程名，非僵尸 `aivideo` 进程时改用新端口并同步 MCP 地址）。

### 第 1 步：快速探活 `http://127.0.0.1:8790/health`
先探测 `http://127.0.0.1:8790/health`（若修改过端口则探测对应端口）：
- **若 `/health` 返回 `{"status":"ok"}`**：本地服务正在运行——立即排查：① 浏览器是否误用了 `https://` 或旧端口；② 是否缺 `?token=<STUDIO_API_TOKEN>`（可在桌面端打开免密直链，或调用 `setup_models(action: "update", allow_loopback_web_no_token: true)` 热开启本机回环免密看台）；③ 本机代理是否错误劫持 `127.0.0.1`（将 `127.0.0.1,localhost` 加入 `NO_PROXY`）。

### 第 2 步：启动原生桌面客户端（首选默认模式，无需 Docker）
**AI Video Studio 原生桌面客户端**内置 `aivideo` sidecar，直接监听 `http://127.0.0.1:8790`，并支持通过桌面托盘 / `aivideo mcp-install` 自动向本机 AI 客户端写入 MCP 配置与 Skill：
- **macOS**：检查顶部菜单栏托盘状态；未运行时执行 `open -a "AI Video Studio"`（或从 `/Applications` 启动 **AI Video Studio.app**）并等待 `/health` 返回 `200 OK`。若 `8790` 被占用，用 `lsof -nP -iTCP:8790 -sTCP:LISTEN` 核查进程，勿强杀未知软件。
- **Windows**：从「开始菜单」启动 **AI Video Studio** 桌面客户端或检查右下角系统托盘图标是否已在运行（若从终端代启，优先用 `Start-Process explorer.exe "<AppPath>"` 脱离终端 Job Object，避免命令退出时子进程被回收）；端口排查用 `Get-NetTCPConnection -LocalPort 8790 -State Listen`。
- **一键重连/修复 MCP 配置**：桌面端托盘/设置页可直接一键写入各客户端 MCP，或在终端运行 `aivideo mcp-install` 自动同步配置后重开 AI 会话。

### 第 3 步：复验并告知用户
确认 `http://127.0.0.1:8790/health` 与 `/api/v1/studio/capabilities` 均返回 `200 OK` 后，用 2–3 句大白话告知：① 查出的根因（桌面端未运行 / 端口冲突 / 代理劫持 / 缺 token）；② 已完成的恢复操作；③ 附上可点击看台链接（切勿把明文 token 写入日志或工单）。

> **旧版 Docker 兜底（Legacy Docker Fallback · Deprecated）**：仅适用于仍沿用旧版 `docker-compose.yml` 的存量用户（新安装一律推荐使用原生桌面客户端，无需 Docker）。定位旧安装目录（`$PWD` / `$AIVIDEO_HOME` / `~/aivideo-studio`），确认 Docker 已运行后执行 `docker compose up -d --remove-orphans`（macOS/Linux 可跑 `bash doctor.sh --fix`），严禁 `docker compose down -v`；异常看 `docker logs --tail=50 aivideo-studio`，恢复后复验 `/health`。

## 1. 客户端接入配置（原生桌面端自动配置优先）

**首选零手配方式**：启动 **AI Video Studio 原生桌面客户端** 后，直接在托盘/设置页一键配置本机已装 AI 客户端的 MCP 与 Skill，或运行 `aivideo mcp-install`。仅在手动排查或旧版独立部署时按需参考下方配置（将 `<YOUR_TOKEN>` 替换为桌面端设置页或旧版 `.env` 中的 `STUDIO_API_TOKEN`）：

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
或直接写入 `~/.codebuddy/.mcp.json`（桌面端一键配置 / `aivideo mcp-install` 会自动写入并同步 Skill）：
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
安装 Skill：
- **macOS / Linux**：`mkdir -p ~/.codebuddy/skills/aivideo-director && cp SKILL.md ~/.codebuddy/skills/aivideo-director/SKILL.md`
- **Windows PowerShell**：`New-Item -ItemType Directory -Force "$env:USERPROFILE\.codebuddy\skills\aivideo-director" | Out-Null; Copy-Item .\SKILL.md "$env:USERPROFILE\.codebuddy\skills\aivideo-director\SKILL.md"`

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
桌面端一键配置 / `aivideo mcp-install` 会自动把 `ai-video` MCP 写入 `~/.t3/userdata/settings.json`（T3 Code 启动时自动将 Bearer Token 迁入加密密钥库），并可配合工作区 **`t3.json`**：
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
- **右侧内置浏览器一键打开**：在 T3 Code 打开安装目录（如 `~/aivideo-studio`）后，直接点右上角 **`Actions` / `▶ 打开审片台`** 按钮（或点对话中返回的 `web_url`），即可在右侧内置 `Preview` 浏览器边聊边实时审片；Skill 自动同步至 `~/.agents/skills/aivideo-director/SKILL.md`。

### Orca（内置右侧分屏浏览器）
桌面端一键配置 / `aivideo mcp-install` 会向本机已装底层 Agent（Claude Code / Codex / Cursor / Antigravity 等）同步 MCP 与 `~/.agents/skills/aivideo-director/SKILL.md`（旧版安装目录亦含工作区级 `.mcp.json`）。
- **右侧内置分屏浏览器一键打开**：在安装目录运行 `bash ./open-browser.sh`（Windows PowerShell 运行 `.\open-browser.ps1`），或在 Orca 会话内执行 `"${ORCA_CLI_COMMAND:-orca}" tab create --url "http://127.0.0.1:8790/" --split right --focus --json`，即可直接在右侧分屏打开审片台；也可直接点击对话/终端里的审片台链接或底部状态栏 `:8790` 端口按钮在内置浏览器打开。

### Gemini Mac 桌面客户端（与纯网页版区分）
- **Gemini Mac 客户端**：`aivideo mcp-install` / 桌面端会自动安装 Skill；本地 MCP 请在客户端 **`自定义 → 关联应用 → 添加本地 MCP`** 中手动填入名称 `ai-video`、URL `http://127.0.0.1:8790/mcp`、请求头 `Authorization: Bearer <YOUR_TOKEN>`（首次弹窗点「始终允许」，升级客户端后 `Cmd+Q` 重开刷新工具清单）。
- **纯网页版 `gemini.google.com`**：仅支持公网 HTTPS MCP，无法直连本机 `127.0.0.1:8790`；本机部署请优先用 Gemini Mac 客户端、Gemini CLI、Antigravity、Claude Code、Codex 或 Cursor。

### Meta Muse / Muse Code、Cursor、Trae、Windsurf、Cline、OpenCode（标准 Streamable HTTP MCP）
在对应客户端的 MCP 配置文件（如 `~/.cursor/mcp.json`、Muse/Trae/OpenCode 的 MCP 设置）中添加：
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
并将本目录 `SKILL.md` 添加为对应客户端的自定义规则 / Skill。
- **Claude Desktop / Cursor / VS Code / Trae / Windsurf 右侧内置浏览器按钮**：安装目录已同时内置 `.claude/launch.json`（Claude Desktop 右上角 `Preview` 按钮直连 `:8790`）与 `.vscode/tasks.json`（`打开右侧内置审片台 (Simple Browser)` 任务一键唤起右侧 Simple Browser）。

> 如需手动运行 CLI 诊断，原生端直接使用 `aivideo` 命令；旧版 Docker 容器内请使用长参数 `--config /app/configs/aivideo.quickstart.yaml`（不要使用 `-c`）。

## 2. 16 个 Studio MCP 工具速查

| 工具 | 核心用途 |
| :--- | :--- |
| `studio_status` | 查看服务健康、运行状态、项目列表、授权/试用激活，以及 3 级分层引导式官方报障/建议（`status`/`feedback_diagnostic`/`submit_feedback`/`license_*`） |
| `setup_models` | 读取预设、能力诊断与场景询问式推荐、热更新 4+1 模型槽位（升/降清晰度支持 `sync_project_id` + `clear_pinned_shot_resolutions: true` 一键清空旧钉死分辨率）、在线探测连通性及热切换本机 `127.0.0.1` 免密直连看台开关（`get`/`presets`/`recommend`/`update`［含 `allow_loopback_web_no_token`］/`probe`） |
| `project_manage` | 创建/查询/配置/结项/重开/删除单集项目（`create`/`list`/`get`/`configure`［含 `adaptive_short_shot_mode`、`taste_card_id`、`bgm`、`speech_accent`］/`complete`/`reopen`/`delete`；`get` 附带 `progress.preflight_warnings`） |
| `workflow_run` | 启动/监控/审核/取消流水线（支持 `entry`、`only_shots`、`stop_at`；`status` 实时透传 `progress.preflight_warnings` 与渲染进度） |
| `shot_manage` | 查看/修改 ShotIR、锁镜、切换版本（`list`/`get`/`update`［自动返回 `stage_issues`、`entity_state_issues` 与 `episode_rhythm_hints` 节奏诊断］/`lock`/`unlock`/`promote_artifact`） |
| `media_generate` | 按范围触发设定图/首帧/视频生成（`bible_plate`/`keyframe`/`video`） |
| `reference_remake` | 0 云端费用复刻全链路：离线拆镜切片+本地字幕转录（`decompose`）、查询蓝图（`get`）、渲染前就绪审计（`audit_readiness`）、四维保真对比（`compare`） |
| `voice_and_avatar` | 数字人资产授权建档、绑定，项目参考声纹（`voice_anchor_import`）与自定义配乐（`bgm_import`）导入，以及音色/配乐目录浏览 |
| `review_and_deliver` | 0 费用 Preflight（输出 `preflight_warnings` / `preflight_warning_count`）、0-token 跨镜实体状态审计（`continuity_audit`）、动态分镜预览（`animatic`）、0 渲染费前 3 秒 A/B 钩子矩阵（`ab_hook_matrix`）、一键出海多语种本地化（`localize`，支持双语字幕+可选外语配音）、本地局部精修（字幕/混音/调色）、成片合成（含 0-GPU 自动复剪）与发布包 |
| `edit_timeline` | 0-CCU 非破坏性剪辑与粗剪：**4 大语义导演宏（`macro`：`tighten_pacing`/`punchline_beat`/`hook_first_3s`/`emotional_breather`，支持 `intensity`、`target_shots`、`dry_run: true`）**、词级逐字稿（`transcript`）、一键 Paper Edit（`paper_edit`）、精细补丁（`patch`）、540p 局部快览（`preview`）、撤销对比与 0-GPU 自动复剪回执（`undo`/`diff`/`receipt`［含 `receipt.auto_recut`］） |
| `snapshot_manage` | 创建不可变审片快照、对比差异与一键回滚 |
| `billing_ledger` | 查看人民币/美元费用明细与开跑前预算预估 |
| `series_preprod` | 多集连续剧工坊（大纲/角色圣经/剧本/跨集实体状态与连续性账本 `continuity_ledger`·`continuity_audit`·`continuity_commit`/受影响镜头重编译/Auto-Pilot，Pro 功能） |
| `prompt_governance` | 三层创作习惯与提示词治理（`global`/`series`/`project` 叮嘱增删改启停 `studio_notes_list`/`studio_notes_add`/`studio_notes_update`/`studio_notes_delete`、默认出品偏好与锁词/违禁词 `habits_get`/`habits_update`、提示词覆盖） |
| `import_asset_image` | 导出客户端生图简报（商业版自动返回脱敏结构化空间简报 `export_image_briefs`）、导入外部角色/场景/首尾帧图片并管理血缘（支持 `/data/inbox`、`source_url`、`image_base64`） |
| `import_shot_media` | 导入本地/外部 `.mp4/.mov/.mkv/.webm/.m4v` 视频、WAV/MP3 音频或成品母带（纯原片剪辑支持 `auto_create_shot`、`source_origin: "raw_capture"`、`is_ai_generated: false` 免打 AI 水印）并可选触发 0-CCU 成片合成 |

> **推荐模型与能力诊断入口（配模型前必调）**：配模型、遇到「只配了生图没视频 / 只配了视频没生图 / 没配齐」或用户未说明预算与场景前，**先诚实自检当前 AI 客户端能否生图与看图**，再调用 `setup_models(action: "recommend", client_can_generate_image: <bool>, client_can_view_images: <bool>, scenario: "...", user_goal: "...", has_reference_video: <bool>)` 获取实时单价对比、同厂商 Key 复用提示、询问式选择题（`questions_for_user`）与可直接写入的 `slot_patch`；也可读取 `studio://catalog/model-bundles` 查看 3 场景 × 3 档完整套餐。
> - **没配渠道 + 客户端不支持生图**：切勿盲配 `image_gen=client_import` 假装可自动出图；文本可走 `client_direct`（0 Key），生图与视频优先引导 1 把 Key 通用方案（如阿里百炼万相+千问VL+万相视频，或火山方舟即梦+豆包视觉+Seedance）或由用户手动 `./inbox/` 供图。
> - **支持生图、没有视频**：先查同厂商 Key 复用（百炼→万相、方舟→Seedance、海螺官方文本/TTS→MiniMax-H3 且严格锁定 CN/Intl 端点、Vertex→Veo），再用选择题引导场景选型（省钱试跑 **480P MiniMax-H3** / 复刻 **HappyWan** / 高质量 **Seedance 2.5·2.6**），并告知可先跑定妆/首帧/Animatic 免费预览或走 **0 视频费 2.5D 动态漫 (`motion_comic`) / 网页会员 `import_shot_media` 回流**。
> - **支持视频、没有生图**：客户端能生图 → `image_gen=client_import`（¥0）；客户端不能生图 → 优先同厂商 Key 复用（Seedance→即梦 Seedream、万相视频→万相生图、硅基流动→`Qwen/Qwen-Image`）或补配云端生图，并坦诚提示纯文生视频（T2V）跨镜易漂移、纯 V2V 复刻仍需角色图。
> - **客户端不支持看图（或 DeepSeek/通义/豆包/硅基/MiniMax 纯文本模型误勾选复用）**：严禁依赖 `vision_audit=client_direct` 假装能审片或静默跳过；立刻引导关闭 `reuse_text_gen` 并配置低成本云端视觉模型（优先复用已有 Key：`qwen-vl-plus` / `doubao-1-5-vision-pro-32k-250115` / 硅基流动 `Qwen/Qwen2.5-VL-72B-Instruct` / `gemini-2.5-flash`），写完调 `setup_models(action: "probe", slot: "vision_audit")` 验绿灯。

## 3. 实时进度汇报、Web 看台露出节奏与出图预览铁律（每次创作必守）

**不要让用户干等或自己盲找页面！** 所有 16 个 MCP 工具均返回带免密直达参数的 `web_url`、绝对路径 `media_url` 与状态感知 `console_hint`（自动感知浏览器 SSE 是否在线）。AI 客户端必须遵守：

1. **开场分屏锚定 + 统一用 Markdown 语义短链**：
   - 首次连通（N0 缺 Key 指 `/?modal=setup`）、建项目（N1）或拆完参考片（N2）时，若 `console_hint.console_connected == false`，立即附上 `console_hint.markdown_link`（如 `[打开看台 · 项目看台](http://127.0.0.1:8790/projects/<id>?tab=shots&token=...)`，绝不截断 `?tab=`/`?modal=`/`?token=`，局域网替换宿主机 IP），建议用户点链接或右上角「打开审片台」按钮在右侧内置浏览器/左右分屏看实时动态刷新；若当前运行在 **Orca** 内（环境变量存在 `ORCA_CLI_COMMAND`、`ORCA_TERMINAL_HANDLE` 或 `ORCA_WORKTREE_ID`），可顺手执行 `"${ORCA_CLI_COMMAND:-orca}" tab create --url "<web_url>" --split right --focus --json` 直接在右侧分屏拉起审片台（Linux 非 Orca 终端切勿裸调 `/usr/bin/orca`）。
   - 若 `console_hint.console_connected == true` 且 `yield_to_user == false`，看台已在线自动逐项刷新，口播进展即可免刷长链。
2. **N0–N15 看台露出节奏与强门禁速查表**：
   | 阶段 | 节点 | 看台深链 | 门禁要求 |
   | :--- | :--- | :--- | :--- |
   | 开场锚定 | **N0 / N1 / N2** | `/?modal=setup` · `/projects/{id}?tab=shots` | 未连看台发 Markdown 短链建议分屏 |
   | 视觉/资金强门禁 | **N3 / N4 / N5 / N6 / N8 / N15** | `?tab=materials` · `shots` · `assets` · `renders` · `/?modal=license` | **`yield_to_user: true`**：必须暂停交还用户确认后再推进（含 0-Key 写完分镜/导完首帧、报价选档、多模态 MP4 审片） |
   | 里程碑伴生 | **N7 / N9 / N10 / N11 / N12 / N13 / N14** | `?tab=renders` · `edit-plan` · `delivery` · `publish` · `/series` · `/avatars` · `/bgm` · `/prompts` | 看台未开附短链；看台已开简短口播不刷屏 |
3. **长耗时任务实时播报、每出图立刻亮起 & 三层创作习惯必读**：
   - 启动 `workflow_run` 或 `media_generate` 后，每 15–30 秒轮询一次 `workflow_run(action: "status")`，结合 `progress.rendered_shots / progress.total_shots`、`progress.active_plates` 与 `progress.latest_message` 口播进展；成片交付完成后直接给出 `progress.master_video_url`、`progress.deliverable_zip_url` 与看台短链。
   - **0-Key 客户端生图硬节奏**：执行 `client_import` 时，**每画好 1 张图必须立刻调用 1 次 `import_asset_image(action: "import")` 入库**，让 Web 看台实时亮起一张（切勿画完一整批最后统一导）；每完成 Stage-0 定妆（N5）与 Stage-1 首帧（N6），均须停下来让用户在看台核对后再进入下一步。
   - **三层创作习惯必读（`Global -> Series -> Project`）**：每次调用 `studio_status`、`project_manage(create|get|configure)`、`series_preprod(create_series|get_series|promote_episode)` 与 `import_asset_image(export_image_briefs)` 时，必须立即读取内联返回的 `effective_rules`（`locked_terms`、`banned_terms`、按 `target` 标记的 `notes`、`inherit_global_rules`）与 `effective_config`（默认画幅、字幕模式/预设/去末尾标点、普通话锁腔、旁白模式、BGM、口播降噪）：按 `target=all|story` 指导剧本分镜与粗剪、`target=all|publish` + 锁词/违禁词指导发布文案与多语种翻译、`target=exemption` 仅豁免软性审美（绝不绕过空间几何/人脸/肢体/口型硬门禁），**严禁把自然语言剧情/文案叮嘱裸拼进生图/生视频扩散模型正向 Prompt**。
4. **`client_direct` / `client_import`（0 云端 Key 直管模式）正确起跑与生图顺序**：
   - 当 `setup_models(action: "get")` 显示 `text_gen.provider == "client_direct"` 时，**不要对 0 分镜项目直接调 `workflow_run(start, entry: "story")`**；应先由当前 AI 客户端通过 `shot_manage(action: "update")` 写入分镜（带 `continuity.location_id` / `wall_orientation` / `lighting_state` 及多人俯视机位 `stage` 坐标，修完返回的 `stage_issues` 与 `entity_state_issues` 后再启动 `assets` / `preflight` / `render`，或启动 `story` 自动做 0-token 合规体检并复用现成分镜；凡由突发声响触发的人物起身/位移/转头必须拆成「前静后动」2 个 `beats`——Beat 1 静止听声、Beat 2 起身迈步，首帧 `posture` 锁在 `seated`/`standing` 严禁提前写 `walking` 防因果倒置）。多集连载开写 EP N 前先调 `series_preprod(action: "continuity_ledger")` 读取上集伤势/服化道/道具归属/伏笔状态，写完分镜调 `review_and_deliver(action: "continuity_audit")` 做 0 费用跨镜与跨集连贯体检，定稿后调 `series_preprod(action: "continuity_commit")` 将本集终态写回连续性账本并自动级联重算后续集。
   - 当 `image_gen.provider == "client_import"` 时，**先调 `import_asset_image(action: "export_image_briefs")`**：商业版（`commercial_hide_prompts: true`）不会拒绝对话，而是返回**脱敏结构化空间简报**（`prompts_redacted: true`，核心编译提示词置空防泄密，完整返回 Stage-0/Stage-1 缺失清单、`status`、`blocked_by`、`stage_issues`、`location_id`/`wall_orientation`/`lighting_state`、`spatial_summary`、`blocking_map_path`/`blocking_map_svg`、`prev_shot_ref`、参考图 `ref_images` 路径与角色、以及 `grid_groups` 2×2 四宫格分组）。
   - **客户端防串场与去 AI 蜡感标准出图流**：
     1. **先做真人脸部特写收口再出 Stage-0 底图（解开 `blocked_by`）**：涉及真人或写实角色出镜时，**出第一张图前先检查用户原图人脸清晰度**——若用户只发了单张远景全身照（脸部像素偏小、戴眼镜反光或轮廓模糊），**务必先向用户要 1–3 张清晰正面 + 3/4 侧脸近景特写原图**再出第一遍，切勿硬猜人脸！将真实特写原图先通过 `import_asset_image(target_type: "character_plate", target_key: "<role>:closeup")`（多张可用 `:closeup_2`、`:closeup_3`）导入后，再生成并导入纯空镜无人的 `scene_plate` 以及参考特写图生成的独立 **`#D8D8D8` 均匀中灰底棚拍** `character_plate:<role>:frontal`（切勿拿分镜首帧直接当角色定妆图复用；系统会自动将 `:closeup*` 以 `transfer_scope: "face_identity_only"` 串联到 `export_image_briefs`、Stage-0/Stage-1 生图与多模态/舞蹈/V2V 视频渲染中）。
        - **多墙 / 正反打独立空镜底图铁律**：同一场景含 ≥2 个 `wall_orientation` 或正反打机位时，**必须为每个 `wall_orientation` 分别生成并导入互不相同的空镜 `scene_plate`**（严禁跨墙复用或重复上传同一张底图）；严格遵守 `export_image_briefs` 返回的 `forbidden_ref_paths` 与 `scene_palette_lighting_only_opposite_wall`（反打墙空镜仅参考原墙色温材质、严禁复制原墙门窗走廊；反打首帧严禁挂载对侧墙空镜或正打首帧）；`import_asset_image` 与 `preflight` 均会硬拦截缺失或重复的反打墙 `scene_plate`。
     2. **同场景 2×2 四宫格连贯分镜**：对 `grid_groups` 中的同场景连续镜头，参考已导入的空镜 `scene_plate`、灰底 `character_plate`（含 `:closeup*` 特写锚点）、俯视机位 `blocking_map`（仅作构图站位参考，绝不画进画面）与 `prev_shot_ref`，一次生成 2×2 四宫格锁定空间、墙面、服装与光影连续性。
     3. **按同墙依赖串行出图 + 1:1 保构图高清重绘 + 肉眼五官、家具锚点与物理因果自检**：遇到同墙多镜（`same_wall_anchor_shot` 非空或 `blocked_by` 含 `keyframe_first:<SXX>`）**严禁并行乱出**，必须先出完并导入前置同墙首帧（如 `S01`），再重新拉取 `export_image_briefs` 携带 `prev_shot_ref` 生成后续镜；将四宫格逐格裁切后，按单镜做 **1:1 保构图高清重绘**（锁定原始构图/机位/站位，去 AI 蜡感与伪影，强化自然肤质与织物微纹理；480P 低清全身/舞蹈镜头确保人物高度占画高 **65–75%** 保留足够五官像素，阴天/纪实/街拍镜头保持自然平光不过度加人工丁达尔光束），再经 `import_asset_image(action: "import")` 导入 `keyframe_first`（导入同墙后续镜时系统会自动返回 `same_wall_anchor_path` 并并排附带同墙锚点缩略图）。**商业版默认未打包非商用 ONNX FaceLock，且 `vision_audit=client_direct` 时云端审图会跳过，绝不可把 `"facelock": {"passed": true, "summary": "facelock disabled"}` 当作已验过**——展示给用户前必须逐项肉眼复核：① 脸型、眉眼、鼻梁、嘴型、镜框、发型与衣服 Logo 与特写原图一致；② **物理常识与遮蔽边界自洽**（半露天雨棚/屋檐/帐篷在雨雪风天气下必须完整盖住所有互动人物、工作台面与防湿道具，雨幕/滴水线严格落在棚外，工具握持与台词目的不矛盾）；③ **跨镜同墙与固定家具锚点不瞬移/不复制双桌**（把同场景所有首帧并排对照空镜底图与 `same_wall_anchor_path`，确保柜台/木桌/炉灶坐标与数量完全一致，绝不允许保留背景原桌的同时前景又凭空变出第二张桌）；④ **严守 `t=0.0s` Before-State**（开镜不提前剧透动作结果态），有偏移立刻重绘后再进入 `preflight` / `render`。
     4. **全链路视觉审查门禁不可跳过（客户端能看图走直审，不能看图配云端视觉识别模型）**：
        - **多模态 AI 客户端（`client_supports_vision=true` + `vision_audit=client_direct`）**：`render` 站每渲染完一镜会自动合成一张 `video_audit_sheet` 对比拼图（顶部参考定妆脸/道具 + 中部 2×4 成片关键帧 + 底部面部/嘴部特写条），并在 `render` 站完成后自动暂停（`status=awaiting_review, station=render`）暂不进混音交付。此时调 `workflow_run(action: "status")` 会优先附带这些审片拼图——请逐镜核对人脸一致性、口型开合、道具文字与空间连贯性：全部通过则 `workflow_run(action: "review", decision: "approve")` 放行交付；若发现某镜崩坏（如 `S03`），调 `workflow_run(action: "review", decision: "revise", only_shots: ["S03"], note: "具体视觉问题")` 仅外科重渲该镜。
        - **纯文本 AI 客户端或纯文本主模型（如 DeepSeek）**：必须先调 `setup_models(action: "update", client_supports_vision: false)` 并明确告知用户缺失视觉识别能力，引导用户在槽 2（`vision_audit`）单独配置云端视觉识别模型（已配百炼 Key 可直接复用 `qwen-vl-max` / `qwen-vl-plus`，或配 `gemini-2.5-flash` / 豆包视觉 / `glm-4v-plus`）。配妥后，`import_asset_image` 导入空镜/首尾帧会自动触发云端 VLM 审图（未通过将由 `preflight` 阻断渲染），`render` 阶段自动跑云端 Eye #2 抽帧审片与跨镜接缝审片；若 `setup_models(action: "get")` 显示 `vision_audit_gate.ready == false`，系统会阻断启动 `assets`/`preflight`/`render`，必须先引导用户补齐槽 2，严禁跳过门禁。

## 4. 生成视频前的双确认铁律（资产分镜 + 清晰度与预计消耗）

视频渲染（`render` 站）是整条流程最大的费用支出。AI 客户端在**放行进入视频渲染**（`workflow_run(action: "review", decision: "approve")` 跨过 `assets`）或**直接调用视频生成**（`workflow_run(start, entry: "render")`、`workflow_run(start, review_gates: [])`、`media_generate(kind: "video")`）之前，**必须严格完成以下三步确认，严禁未经用户同意直接烧视频费**：

1. **先发资产与分镜让用户核对**：把已生成的角色定妆图、场景设定图、分镜列表与首帧预览（含 Web 链接和图片预览）发给用户，确认人物不换脸、分镜节奏与构图满意。
2. **先查多清晰度实时报价**：调用 `billing_ledger(action: "forecast", project_id: "<id>")`，向用户清晰列出：
   - 当前视频厂商与模型（如 MiniMax-H3 / 万相 2.6 / 可灵 / Seedance / 外部导入零费用）；
   - 本批镜头数、总时长与已就绪资产/首帧数；
   - `tier_options` 返回的**各清晰度预计消耗对比**（例如 `480P 草稿 ≈ ¥X.XX` vs `720P/768P 标准 ≈ ¥Y.YY` vs `1080P 高清 ≈ ¥Z.ZZ`，含人民币与美元，或 Colab CCU），并主动建议「可先选 480P 试跑 1–2 个镜头验证动态，满意再高清整条渲染」。
3. **等用户明确选档并确认后再启动**：仅在用户明确回复确认资产分镜、并选定清晰度档位后，若与当前档位不同先调 `setup_models(action: "update")` 切换 `video_gen.quality_tier`（如 `480P` / `768P` / `1080P` / `std` / `pro`；若已有草稿分镜曾钉死旧分辨率，一并传 `sync_project_id: "<id>", clear_pinned_shot_resolutions: true` 清空旧覆盖），再放行或启动视频渲染。

### 4.1 爆款复刻与纯 V2V 铁律（严禁绕过 Studio 裸调厂商 API）

做参考视频复刻或角色替换（含秘塔 `happywan` 纯 V2V、万相 `wan_animate`、可灵/H3 运镜复刻）时，**严禁自己写 curl / Python 脚本绕过 Studio 直接调模型商接口或手工拼接成片**（否则 Web 看台会一直是 0 分镜、停滞日志且丢失防重复扣费账本）：

1. **先拆镜建蓝图（0 费用）**：调 `reference_remake(action: "decompose", project_id, source_path | source_url)` 离线拆镜并把切片写入项目。
2. **必须把每个镜头写入 `shot_manage(action: "update")`**：
   - 视频参考角色仅使用 **`edit_source_video`**（纯 V2V 原片编辑/换角风格迁移）或 **`motion_video`**（运镜/动作参考），不要自造 `video_ref`/`motion_ref`。
   - **纯 V2V 模式**：每镜只挂 `edit_source_video` + `character` 定妆照并省略 `first_frame`，Assets 站会自动跳过 `keyframe_first` 首帧生成。
   - **舞蹈 / `choreography_pose_lock` 动态五官表情同步**：纯 BGM 无对白舞蹈复刻（`speech_mode: "none"`、`dialogue_turns: []`）如需五官随舞步自然变化而非整段闭唇单一微笑，可将主体设 `lips_locked: false` 并在 `beats[].expression_beat` 按时段写清神态起伏（如起势微笑 → 转身露齿欢笑 → 定格飞吻），可选挂 `audio_guide`/`bgm` 节拍音频或 `expression_only` 表情图/视频（`character_plate:<role>:expr_joy`）；交付站仍会自动剥离模型杂音并无损还原原曲 BGM。
3. **渠道发现与渲染前预检**：读取 `studio://catalog/video-channels`（或 `setup_models(action: "get")` 返回的 `video_channels`）确认多模型共用渠道（如秘塔 `metaso.cn` 在 `minimax` 驱动下同时支持 `MiniMax-H3` 与 `happywan`），调用 `reference_remake(action: "audit_readiness", project_id)` 补齐全部阻断项。
4. **通过 Studio 发起渲染并实时看进度**：确认清晰度与费用后，统一通过 `workflow_run(action: "start", entry: "render")` 或 `media_generate(kind: "video")` 执行渲染，看台会自动实时流式展示每镜提交任务号、云端排队/渲染心跳进度与成片预览；成片后可调用 `reference_remake(action: "compare")` 输出四维保真评分。

### 4.2 声音分级铁律（原生优先 + 音色设计 + 严禁低质 TTS）、慢旁白与配乐规范

所有项目的人声必须严格遵守三级优先级，**严禁 AI 客户端私自在宿主机调用 `edge-tts`、macOS `say`、`pyttsx3`、`gTTS` 或系统免费机械 TTS 合成配音再塞进项目或冒充参考声纹**（既破坏听感，又绕过 Studio 账本与音画对齐）：

1. **优先用原生有声视频 + Stage-0 音色设计锁声（默认主力）**：
   - 使用 MiniMax-H3 / HappyWan / Veo 等原生有声视频模型时，对白优先走视频模型原生发声，不要强行切外接 TTS。
   - 写分镜时为每个角色写清稳定一致的英文声线描述 `voice_persona_en`（性别、年龄段、音色质感、语速气质）。若用户已有自有授权干声（3–8 秒 WAV/MP3），渲染前调 `voice_and_avatar(action: "voice_anchor_import", project_id, role_id: "<role>", source_path: "/data/inbox/voice.wav")`；否则当已配置阿里百炼或 MiniMax 官方 Key 时，Stage-0 会自动按 `voice_persona_en` 调用云端 **VoiceDesign 音色设计** 生成定制参考干声与持久化 `voice_id` 并缓存复用（既供原生视频 `<Audio N>` 第 1 镜锁声，也供外接配音复用）。
2. **仅在静音视频 / 2.5D 动态漫 / 纪录片慢旁白时启用槽 5 配音**：
   - 制作人文美食纪录片（如《舌尖》风格）或慢节奏画外音短片时，先绑定题材卡 `project_manage(action: "configure", config: {"taste_card_id": "food_humanistic_documentary"})`，并将旁白严格控制在 **2.0–3.6 字/秒**（5 秒镜头约 **12–16 字**，6 秒镜头约 **15–19 字**），切忌往 5 秒里塞 26–30 字。
   - 若已配置槽 5 商用音色设计/配音（推荐阿里百炼 `dashscope_tts` `qwen3-tts-vd-2026-01-26` 或 MiniMax `minimax_tts` `speech-2.8-hd`）并追求全程统一慢速播音，可设 `project_manage(configure, config: {"voice_over_mode": "external_tts"})`，由视频模型出纯净环境同期声、交付站使用 Stage-0 定制 `voice_id` 以可控语速合成连贯旁白。
3. **配乐选曲三步法（优先提前找匹配，自动作曲仅作兜底）**：
   - **第一步 · 复刻参考原片**：优先走 `reference_remake(action: "decompose")` 提取并复用参考片原声伴奏，还原度最高、零额外找歌成本。
   - **第二步 · 原创 / 指定风格（如《舌尖》大提琴+民乐、图文解说轻音乐）**：
     1. 先调 `voice_and_avatar(action: "catalog_list", kind: "bgm", query: "documentary cello 舌尖")` 查持久化真实曲库（默认已隐藏内置合成 `starter_*` 占位音）；命中后直接用 `project_manage(configure, config: {"bgm": {"mode": "catalog", "track_id": "<id>"}})` 绑定。
     2. 曲库未命中时，直接调 `voice_and_avatar(action: "hunt_audio", kind: "bgm", query: "warm documentary cello", category: "07_neo_chinese_narrative", mood: "warm documentary")`（或交付站自动触发），系统会自动从 Openverse / Wikimedia Commons 检索严格商用安全（CC0 / PDM / CC-BY，自动过滤人声与非商用授权）的真实纯器乐配乐/环境拟音，并**永久沉淀进 `/data/catalog/{bgm,sfx}/` 供后续项目 0 秒复用**；也可将自有免版税配乐放入 `./inbox/` 调 `bgm_import(save_to_catalog: true)` 导入沉淀。
   - **第三步 · 原生音轨保留 / 关闭外挂 BGM / 口播净化与 0 人防幻觉**：
     - **保留模型原生配乐不叠第二轨**：多镜头项目默认（`bgm: "auto"`）在渲染时压制单镜配乐并由交付站铺设连贯卡点 BGM（若检测到原生音轨已漏入连续底乐会自动跳过外挂 `stem_music` 防双配乐打架）；若你**明确想保留视频模型原生底乐与房间氛围声**，请显式配 `project_manage(configure, config: {"bgm": "native"})`（或仅留纯人声配 `{"bgm": "off"}` / `{"bgm": "skip_bgm"}`）。
     - **口播/知识讲解人声净化**：需消除低频嗡鸣与轻度底噪时，可配 `project_manage(configure, config: {"dialogue_denoise": "light"})`（或仅去低频 `"highpass"`；系统会自动豁免外景镜头与原生带乐音轨防金属电音）。
     - **中文喜剧/都市家庭剧防漂移方言腔（普通话强锁）**：原生有声中文喜剧短剧容易在后半段受口语词（如「咱/咋/啥/干哈/咋整」）诱导漂移成东北腔或地方方言；建议项目级配置 `project_manage(configure, config: {"speech_accent": "standard_putonghua"})`（单镜可用 `audio.accent` 覆盖，刻意保留方言/粤语则设为 `"preserve_accent"`），并按 Preflight 提醒将高危北方口语词改为中性普通话表达，再配合 `voice_anchor` 声纹锁定跨镜一致性。
     - **0 人图文/科普旁白防幻觉人脸**：`expected_headcount: 0` 时务必用 `speech_mode: "voice_over"` 与中性 `speaker_role_id: "narrator"`，避免在旁白/画面描述里写「UP主/主播/主持人出镜」，若要固定真人出镜讲解请设 `expected_headcount: 1` 并绑定 `character_plate` 锁脸。
     - 仅在需要 100% 原创无版权风险或冷门曲风时，再开启可选槽 `bgm_gen`（`minimax_music`）自动作曲。**注意**：非对白短片或多镜头叙事片若要走连贯外挂配乐，单镜 `soundscape` 切勿写背景音乐/底乐词，统一交由 `05 delivery` 铺设以防切镜 BGM 断崖跳曲。

### 4.3 纯原片自动剪辑（0 云端生视频费 · AI 客户端全自动 4 步流）

用户只提供本地实拍原片（口播、Vlog、访谈、产品开箱）且要求自动剪辑出片时，**无需 Web 上传、无需配置云端生图/生视频 Key**，直接按 4 步走完 MCP 全自动剪辑：

1. **建空项目**：调用 `project_manage(action: "create", name: "...")`（立刻回传 `web_url` 供实时审片）。
2. **导入本地原片（跳过 `01 story`）**：让用户将 `.mp4/.mov/.mkv/.webm/.m4v` 放入宿主机 `./inbox/`，按镜调用 `import_shot_media(project_id, shot_key: "S01", source_path: "/data/inbox/<file>.mp4", auto_create_shot: true, source_origin: "raw_capture", is_ai_generated: false)`——纯实拍项目务必传 `is_ai_generated: false` 免打 `"AI生成"` 水印。
3. **读逐字稿 / 一键粗剪 + 精细 Patch（0 云端 Key 可用）**：
   - **AI 自主精剪**：先调 `edit_timeline(action: "transcript", project_id)` 只读获取词级逐字稿（首次自动本地 Whisper 转录并缓存 `raw_transcript`，**绝不修改 `EditPlan`**；重转可传 `force_retranscribe: true`），由 AI 决定删口误/去气口/重排后再调 `edit_timeline(action: "patch")`；
   - **一键 Paper Edit**：直接调 `edit_timeline(action: "paper_edit", project_id, mode: "auto"|"rules"|"llm", enable_cold_open, auto_punch_in)` 单次去口误、压气口、叙事重排、生成冷开场 Hook 与自动眼线 Punch-in；
   - **精修原语**：随时用 `edit_timeline(action: "patch", ops: [...])` 执行 `split_segment` / `drop_segment` / `reorder_segments` / `set_broll` / `set_punch_in`（静态放大 `punch_in_scale: 1.15–1.25`，默认 `punch_in_anchor_y: 0.30` 眼线对齐防削头顶），支持 `undo` / `diff` 随时回滚。
4. **0-CCU 局部快览与成片交付**：
   - 先用 540p 局部快览验证切点与字幕：`edit_timeline(action: "preview", project_id, start_sec: 0, end_sec: 8)`；
   - 确认满意后直接本地合成并烧录同步字幕：`workflow_run(action: "start", project_id, entry: "delivery")`（或 `review_and_deliver(action: "deliver_master", project_id)`）。

### 4.4 五角色全谱系表情管理与 6 维实片蒸馏编排闭环（零新增工具 · 复用 16 个 MCP 工具）

制作强情绪短剧、爆款漫剧复刻或跨季连续剧时，按以下 5 角色闭环编排，彻底避免面瘫、闭唇锁死与跨集表情流失：

1. **角色 1 · 6 维蒸馏与情绪导演（`reference_remake` / `project_manage` / `shot_manage`）**：
   - 丢入爆款参考片调用 `reference_remake(action: "decompose")`，0 云端费用提取 `distilled` **6 维风格指纹**（`cuts_per_minute`、中位/首镜时长、静默留白、`integrated_lufs`/`loudness_range_lu` 与 `recommended_taste_card_id`），再通过 `project_manage(configure, config: {"taste_card_id": "<id>"})` 套用题材 6 维工艺；
   - 在 `shot_manage(update)` 中写清结构化 `subjects[].expression` / `beats[].expression`（12 类 FACS 情绪桶 × `micro`/`clear`/`extreme`、`opening_emotion`/`peak_emotion`/`ending_emotion` 大转折、大笑/痛哭/怒吼/惊呼务必 `lips_locked: false`，可选绑定 `driving_clip_id`）。
2. **角色 2 · 选角与跨季表情库主管（`import_asset_image` / `voice_and_avatar` / `assets`）**：
   - 先导入真人 `:closeup*` 锁骨相，再配置 `enable_expression_anchors: true`（可选 `enable_expression_grid: true` 单次生成 2×2 / 3×2 / 3×3 表情表并自动去缝切图）沉淀 `character_plate:<role>:expr_<emo>`；
   - 连续剧优质表情直接调 `import_asset_image(action: "promote_to_series")` 晋升为剧集级 `character_expression` 变体（**绝不覆写默认 `frontal` 定妆照**），后续分集自动继承；通用真人表演驱动视频可通过 `voice_and_avatar(action: "expression_driving_import" | "catalog_list", kind: "expression_driving")` 入库复用。
3. **角色 3 · 0-Token Preflight 排雷官（`review_and_deliver(action: "preflight")`）**：
   - 烧渲染费前先拦截闭唇冲突、抽象/亚像素不可拍词（如「瞳孔地震」）、情绪大转折缺 `keyframe_last`、9 种视频后端 FL2V vs Omni 互斥以及 Seedance 真人缺 `asset://` URI。
4. **角色 4 · 9 后端 Wire 感知编译与英雄档渲染（`workflow_run(entry: "render")` / `media_generate(kind: "video")`）**：
   - 编译器自动把结构化 `ExpressionSpec` 展开为宏可读中/英 FACS 肌肉词（已有等效描述不重复堆砌），按 9 种后端真实 Wire 能力（`colabh3` / `metaso_h3` / `official_minimax` / `happywan` / `seedance` / `kling` / `wan` / `veo31` / `wan_animate`）分流硬 FL2V / Omni / 表演视频驱动，并将 `CU`/`ECU` 情绪大转折及极端哭怒（`grief`/`rage`）自动路由至英雄档。
5. **角色 5 · 双眼质检与定向自愈（`review_and_deliver` / `shot_manage`）**：
   - 结合 Eye #1 运动幅度（`mouth_motion_std` / `upper_face_motion_std`）与 Eye #2 VLM `defect_category` 分流修复：`identity_drift` 补 `:closeup*`、`expression_flat` 挂 `:expr_<emo>` / 补 `keyframe_last` / 升档重拍、`expression_uncanny` 降档 `extreme→clear`；交付站按 `taste_card_id` 6 维配方自动采用安全限幅 `[-21, -11]` LUFS 混音。

### 4.5 分辨率单一真源、韵律节奏工艺与短镜省费编排（CNB #17/#18/#19）

写分镜与配置渲染前，默认遵守以下三条硬工艺，彻底消除「升档不生效、等长木头人节奏、短镜白烧整段视频费」：

1. **分辨率单一真源（CNB #18）**：
   - 写 `ShotIR` 时默认将 **`ShotIR.resolution` 留空（`""`）**，让所有镜头统一继承全局槽位 `video_gen.quality_tier`（仅在刻意指定单镜英雄高分例外时才填写单镜 `resolution`）。
   - 给已有草稿升级或切换 `video_gen.quality_tier`（例如从 `480P` 升至 `720P`/`1080P`）时，若旧镜头曾写死分辨率，调用 `setup_models(action: "update", slots: {"video_gen": {"quality_tier": "1080P"}}, sync_project_id: "<project_id>", clear_pinned_shot_resolutions: true)` 一键清空未渲染/未锁镜头的钉死值并消除 `resolution_warnings`。
2. **韵律、节奏工艺与 `preflight_warnings` 必查（CNB #17/#19）**：
   - 写分镜前先读只读 MCP 资源 **`studio://catalog/styles`** 获取各题材数字节奏预算（`first_shot_sec`、`median_shot_sec`、`target_cuts_per_min`、`target_cps_min..max`、`beats_min..max`），商业版同样可用且零提示词泄密。
   - **拒绝均长平铺与播音腔**：喜剧/短剧主动交替 `1.5–3s` 短促反应/插镜与 `4–6s` 对白镜（禁止连续 ≥3 镜同为 ≥6s 等长对白块）；同场景切镜**默认硬切**（`continuity.transition_in: "cut"`），切勿每切都套 `dissolve`/`fade`；按剧情起伏填写 `DialogueTurn` 韵律字段（`pace`: `"rapid_fire" | "brisk" | "measured" | "deadpan_slow"`、`pause_before_sec`、`pause_after_sec`、`interrupt_prev: true`）。
   - **付费渲染前必查预警**：写完分镜立即检查 `shot_manage(action: "update")` 返回的 `episode_rhythm_hints`，并在开跑视频渲染前查看 `review_and_deliver(action: "preflight")` / `workflow_run(action: "status")` / `project_manage(action: "get")` 透传的 **`preflight_warnings`**（与 `preflight_warning_count`），消化节奏、分辨率或声纹锁告警后再烧费。
3. **自适应短镜编排与多镜打包（`adaptive_short_shot_mode`）**：
   - 通过 `project_manage(action: "configure", config: {"adaptive_short_shot_mode": "..."})` 控制短镜头渲染策略：
     - **`trim`**（默认）：主视频模型超长渲染（Overshoot），交付站自动截取峰值运动窗口（Peak-Motion Trim）精确裁至 `duration_sec`，保持 100% 跨镜画质一致；
     - **`pack`**：将连续多个 `<=3.5s` 符合条件的短镜自动打包进单次多镜容器渲染（Kling 3.0 `multi_prompt` / Seedance / HappyWan 镜内多切），交付前通过 FFmpeg `scdet` 场景检测自动切分为独立分镜，**短镜成本直降 60–75%**（落单或不支持镜内多切的镜头自动安全回退 `trim`）；
     - **`hybrid_motion_comic`**：可选将 `<=2.2s` 无对白静态/插镜/过渡短镜路由至本地 0 费用 2.5D 动态漫（对白、高能动作与大表情转折仍走主模型）；
     - **`off`**：关闭自适应短镜编排，沿用旧版固定时长行为。

### 4.6 语义导演剪辑宏与 0-GPU 自动复剪（Agent-Editing Moat）

所有成片节奏微调优先走 0-GPU 非破坏性 `EditPlan` 层，不重渲任何视频、全链路可对比可撤销：

1. **4 大语义导演宏（`edit_timeline(action: "macro")`）——优先 1 次宏替代 15 条手工 `patch`**：
   - 当用户提出高层节奏意见（如「整体太拖了」「包袱不够响」「前 3 秒不够抓人」「这段情绪留点呼吸感」）时，**优先调用 1 次语义宏，不要手工拼凑十几条底层 `patch` 操作**：
     - **`tighten_pacing`**：全片紧凑 15–20%（同场景对白软转场改硬切、压气口、静态对话镜加微幅眼线 Punch-in、补声画 J/L-Cut）；
     - **`punchline_beat`**：包袱重音 + 反应镜 L-Cut（硬切切入反转/高潮/包袱镜 + 眼线 Punch-in + 尾音 L-Cut 延展到反应镜）；
     - **`hook_first_3s`**：前 3 秒钩子提速（收紧 S01 开头死气、S02 抢声 J-Cut 切入、静态开场微推）；
     - **`emotional_breather`**：情绪留白保护（锁定全长 `keep_full_duration`，保护停顿与呼吸感不被误剪）。
   - **参数与安全回滚**：支持 `intensity: "subtle" | "standard"`（默认）`| "bold"`、可选 `target_shots: ["S02", "S03"]`（留空自动选镜）、**`dry_run: true` 无副作用试算预览**（返回 `summary_zh`、编译出的 `ops` 与受保护跳过原因 `skipped_reasons`）；正式应用后随时可用 `edit_timeline(action: "diff")` 查看差异或 `edit_timeline(action: "undo")` 一键撤销。
2. **0-GPU 自动复剪闭环（`EditReceipt.auto_recut`）**：
   - `05 delivery` 全量交付（≥3 镜）在混音与母带编码前，会自动对节奏偏平的喜剧/短剧/快节奏粗剪执行一次确定性 **0-GPU 预检复剪**：自动将无动机同场景对白软转场转为硬切、提速前 3 秒开场钩子、补齐声画 J/L-Cut 与眼线 Punch-in。
   - **严格保护边界**：自动豁免标有 `dramatic_silence`、`keep_full_duration`、`pause_after_sec > 0`、`deadpan_slow`、舞蹈锁姿、粗剪切片以及纪录片/文艺/慢节奏题材（`skipped_reason` 会写明跳过原因，绝不误剪情绪留白）。
   - **全透明可撤销**：前后 6 维节奏分变化、耗时变化、命中原因与改动镜头完整记录在 `edit_timeline(action: "receipt")` 返回的 **`receipt.auto_recut`** 中；若用户偏好未复剪原版，直接调 `edit_timeline(action: "undo")` 一键回滚。

## 5. 导入本地素材的方式（桌面端直连 / 收件箱）

- **原生桌面客户端**：默认支持直接读取本机授权路径，也可统一放入共享 `inbox` 目录便于整理；
- **旧版 Docker 容器模式（`allow_local_paths: false`）**：通过以下三种方式向 `import_asset_image` 或 `import_shot_media` 传入素材：
  1. **`/data/inbox` 共享收件箱（推荐大视频）**：将文件放入宿主机安装目录的 `./inbox/clip.mp4`，调用工具时传 `source_path: "/data/inbox/clip.mp4"`。
  2. **Base64 传图（推荐单张参考图/设定图）**：调用 `import_asset_image` 时直接传 `image_base64`。
  3. **公网 HTTP(S) URL**：直接传 `source_url: "https://..."`（自动经过 SSRF 防护校验）。

## 6. 3 级分层引导式官方报障与建议规范（先救火，再轻引导）

运行中遇错时，**第一优先级永远是先帮用户把片子继续跑通**，绝不甩大段原始报错日志打断创作。按三级分流：

- **L1 用户侧 / 环境 / 订单问题（绝不引导提交公开工单）**：API Key 无效或余额不足（`401/403`）、限流（`429`）、网络超时、桌面端/本地服务未启（优先按 §0 自动自检拉起）、订单/激活码/换绑问题 → 直接帮助排查或修复；订单、开票或隐私类仅提示发邮件至 `support@dorapush.com`。
- **L2 Studio 产品自身阻断性 Bug / 重试仍失败 / 明显生成或合成异常（先救火，再轻引导 1 句）**：
  1. **先救火保进度**：遇 `500` 内部报错、FFmpeg/Typst 合成异常、本地服务崩溃、MCP 协议故障或重试仍失败时，先尝试重试或替代方案把片子继续跑通，绝不甩大段报错日志打断创作。
  2. **末尾轻引导 1 句**：在救火回复末尾顺带补 **1 句克制轻引导**，例如：「这看起来是 Studio 自身异常（已整理好脱敏技术现场，不含剧本、路径和密钥），要我一键提交到官方工单并给你跟进链接吗？回『提交』就行。」
  3. **按用户态度分流**：
     - 用户回复同意/提交 → 调用 `studio_status(action: "submit_feedback", category: "bug", user_confirmed: true, title: "...", description: "...")`，并把可点击的官方 CNB 工单链接回传给用户（方便追踪进度/追评）；
     - 用户未回应、拒绝或继续下一轮创作 → **绝不追问**；同类异常**本会话最多轻引导 1 次**；若用户开启了匿名协助优化开关（`auto_report_bugs=true`），可仅在后台静默 `silent_auto: true` 兜底记 1 次（已关闭或服务端返回跳过则直接忽略）。
- **L3 功能建议 / 体验吐槽（1 句轻引导）**：用户明确吐槽体验或提出希望支持的新功能时，用 1 句轻引导询问是否代提官方建议；用户确认后调用 `studio_status(action: "submit_feedback", category: "feature", user_confirmed: true, title: "...", description: "...")` 并回传工单链接。
- **优先派后台子代理异步提交（绝不阻塞/污染主会话）**：
  - **支持子代理的客户端**（Antigravity / Claude Code / Codex / Cursor / WorkBuddy 等）：无论 L2 同意报 Bug、L3 确认提建议还是后台 `silent_auto` 兜底，**严禁在主会话逐条拉诊断日志、拼长报文或阻塞干等**；应立刻派生轻量后台子代理（仅传最小脱敏要点：模块、错误码、触发动作、是否 `user_confirmed`），由子代理独立完成 ① `studio_status(action: "feedback_diagnostic")` 收集环境 → ② 隐私脱敏复核 → ③ `studio_status(action: "submit_feedback", ...)` 提交 → ④ 仅回传最终可点击工单链接（或静默完成态）。主会话派出后只回 1 句轻提示（如「已派后台小助手脱敏整理并提交官方工单，好了给你发进度链接，我们继续手头拍片！」），立刻继续创作。
  - **不支持子代理的客户端（降级兜底）**：由当前会话直接 1 次轻量调用 `studio_status(action: "submit_feedback", ...)`，同样不把大段诊断文本打印给用户，仅回传精炼的 CNB 工单链接。
- **强制脱敏红线（`user_confirmed` 与 `silent_auto` 均必守）**：`title` 与 `description` 只写纯技术现象、报错模块、错误码与通用触发步骤，**严禁包含项目名、片名、角色名、剧本/台词、提示词、本地完整路径、API Key、激活码或订单号**。

## 7. 商业授权查询、7 天试用与一句话激活规范

当用户发送 `AIVP-` / `AIVS-` 激活码，或要求查看/开启 7 天 Pro 免费试用、换机换绑时，直接通过 `studio_status` 工具一站完成（Web 审片台会通过 SSE 实时无刷新生效）：

- **查看授权状态**：`studio_status(action: "license_status")`
- **开启 7 天免费试用**：`studio_status(action: "license_start_trial")`
- **激活新购授权码**：`studio_status(action: "license_activate", license_key: "AIVP-...")`
- **换新电脑自助换绑**：`studio_status(action: "license_rebind", license_key: "AIVP-...")`（7 天冷却期）
- **社区版与 Pro 权益说明（遇额度/权限拦截时主动协助用户无缝衔接）**：
  1. **进行中名额（社区版同时允许 1 个进行中片目，已结项不占名额）**：若 `project_manage(action: "create")` 提示名额已满，若旧片目已有成片，优先建议用户执行 `project_manage(action: "complete", project_id: "...")` 一键结项释放名额（所有成片与 `deliverable.zip` 永久可播可无水印下载），或询问是否调用 `studio_status(action: "license_start_trial")` 开启 7 天免费试用解锁无限并行；
  2. **5 大高 ROI 商业加速套件（Pro / 7 天试用解锁）**：`reference_remake`（爆款 1:1 复刻）、`review_and_deliver(action: "ab_hook_matrix")`（前 3 秒 A/B 钩子）、`review_and_deliver(action: "localize")`（12 语种出海）、`review_and_deliver(action: "publish_kit")`（双轨爆款封面与合规发布包）、`series_preprod`（多集连续剧工坊）以及已结项片目重开返工与超过 2 个数字人建档；遇 Pro 拦截且尚未试用时，主动提醒可直接调 `studio_status(action: "license_start_trial")` 免卡试用 7 天。
- **安全与多设备铁律**：
  1. 严禁把明文激活码写入任何本地文件、配置、日志或反馈工单，回复中也尽量用脱敏形式回显；
  2. 若用户购买的是 **Studio 工作室版（3 套独立设备码）**，**每台电脑仅激活其中 1 套**，切勿在同一台电脑连续激活多套（后端会拦截并提示将另两套发给其他设备）。
