# AI Video Studio — 3 分钟 AI 助手自动安装指南（macOS / Windows）

把这份文件夹解压后（或通过官网一句话指令自动下载解压到 `~/aivideo-studio`），由你的 AI 助手（**T3 Code / Orca / Antigravity / Claude Code / Codex / Gemini CLI / Meta Muse / WorkBuddy / Cursor / Trae / Windsurf / OpenCode**）全程执行第 1～5 步。

> **给 AI 助手的执行指令**：
> 1. 请先快速完成第 1～4 步把 Docker 与 Web 审片台拉起来，**不要强迫用户在启动 Web 之前必须先填 API Key**（安装脚本在本机桌面环境会自动打开一次 Web 看台帮助建立分屏直觉；也可传 `--no-open` / `STUDIO_NO_OPEN=1` 关闭）。
> 2. 所有看台链接统一用 **Markdown 语义短链**（如 `[打开看台 · 模型向导](http://127.0.0.1:8790/?modal=setup&token=...)`，保留 `?modal=`/`?tab=`/`?token=`，不贴超长裸 URL），并遵循工具返回的 `console_hint`（看台已在线时非门禁节点口播即可；遇 `yield_to_user: true` 必须交还用户确认后再推进；0-Key 生图须每画好 1 张立即调 `import_asset_image` 入库）。
> 3. 进入第 5 步后，先诚实自检当前 AI 客户端是否具备**原生生图**与**视觉看图**能力，再调用 `setup_models(action: "recommend", client_can_generate_image: ..., client_can_view_images: ...)` 按能力缺口与目标场景向用户做简短询问式引导：**仅当客户端同时支持生图和看图时才建议全套 0 Key「当前 AI 客户端直管」**；不支持生图的客户端（如 Claude Code / Cursor / Trae）仅文本槽可用 `client_direct`，生图须引导配置云端 API 或手动放图 `./inbox/`；不支持看图的客户端须引导配置低成本云端 VLM 审片。不要把整篇文档原样贴给用户自己跑。


## ⚡ 最快路径：一条命令完成第 1～4 步

在本目录执行（可重复运行，已有 `.env` Token 会复用，不会让已接入的 MCP 失效）：

```bash
bash install.sh                                                  # macOS / Linux
```
```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1           # Windows
```

它会自动：探测/拉起 Docker → 生成或复用 `STUDIO_API_TOKEN` → `docker compose up -d` 并等健康 → 向本机已有的 AI 客户端注册 MCP、复制 SKILL.md → 打印带口令的 Web 审片台链接（本机交互桌面环境会顺带自动打开浏览器一次，传 `--no-open` / `-NoOpen` 或设 `STUDIO_NO_OPEN=1` 可关闭）。跑完直接进入第 5 步。

- **你有终端 / shell 工具**：直接自己运行 `bash install.sh`，不要让用户动手，也不要另写 `/tmp` 临时脚本，更不要去翻其它应用的配置文件找 token。
- **你没有任何 shell 能力**（如网页版聊天）：只给用户**这一行**让他粘进终端，并提示「在对话里启用本机终端/shell 连接器，我就能全自动代跑」：
  ```bash
  curl -fsSL https://aivideo.dorapush.com/install.sh | bash       # macOS / Linux
  ```
  ```powershell
  irm https://aivideo.dorapush.com/install.ps1 | iex              # Windows PowerShell
  ```
  用户把终端最后打印的 Web 链接贴回来（或开新会话让 MCP 生效）后，你继续第 5 步。
- **Windows 上的 AI 客户端本身跑在 WSL 里**：直接在 WSL 终端用 `bash install.sh`（Docker Desktop 需开启 WSL 集成）。MCP/Skill 会写进 WSL 家目录；客户端是 Windows 原生安装的，仍用 `install.ps1`。
- Windows 首次若未装 Docker Desktop，脚本会用 winget 安装后提示完成向导（可能需 `wsl --install` 并重启一次），之后重跑同一条命令即可。
- 下方第 1～4 步是安装脚本的分步等价写法，仅在脚本失败需要排障时使用。

---

## 第 1 步：自动探测、安装并拉起 Docker Desktop

AI 助手先运行探测命令判断 Docker 状态：

```bash
docker info >/dev/null 2>&1 && echo "DOCKER_READY" || echo "DOCKER_NEED_SETUP"
```

- **若已安装但未启动**（命令存在但 `docker info` 报 daemon 未运行）：
  - **macOS**：运行 `open -a Docker`，每隔 3 秒检测 `docker info` 直到返回 `DOCKER_READY`（最长等 60 秒）。
  - **Windows PowerShell**：优先运行 `install.ps1` 自动从 `docker.exe` 上级目录、`HKCU/HKLM\...\Run`、`App Paths`、`HKLM:\SOFTWARE\Docker Inc.\Docker\1.0` 及默认路径探测 `Docker Desktop.exe` 并拉起（也支持 `$env:DOCKER_DESKTOP_EXE` 指定自定义路径）；手动拉起时切勿只假设 `%ProgramFiles%\Docker\Docker\Docker Desktop.exe`，并建议开启 Docker Desktop 开机自启（`%APPDATA%\Docker\settings-store.json` 中 `"AutoStart": true`）。
- **若尚未安装 Docker Desktop**：
  - **macOS**：先检测 `which brew`，有 Homebrew 则执行 `brew install --cask docker && open -a Docker`；无 Homebrew 则提示用户前往 `https://www.docker.com/products/docker-desktop/` 下载对应芯片版本（Apple Silicon 选 Apple Chip，Intel 选 Intel Chip）安装并打开。
  - **Windows PowerShell**：先跑 `wsl --status` 检查 WSL2；若未装则执行 `wsl --install`（需管理员权限与重启一次），然后执行 `winget install -e --id Docker.DockerDesktop`，提示用户完成向导并重启后启动 Docker Desktop（建议内存 ≥ 4GB、剩余磁盘 ≥ 2GB）。

Docker 返回 `DOCKER_READY` 后，在当前解压目录创建素材收发文件夹并初始化 `.env`：

### macOS / Linux
```bash
mkdir -p inbox outputs
cp -n .env.example .env
```

### Windows PowerShell
```powershell
New-Item -ItemType Directory -Force -Path inbox, outputs | Out-Null
if (!(Test-Path .env)) { Copy-Item .env.example .env }
```

---

## 第 2 步：生成随机访问口令（`STUDIO_API_TOKEN`）

将 `.env` 中的 `STUDIO_API_TOKEN` 替换为随机 48 位十六进制口令（切勿使用默认值）：

### macOS / Linux
```bash
TOKEN=$(openssl rand -hex 24)
sed -i.bak "s|replace-with-random-48-hex-token|${TOKEN}|" .env && rm -f .env.bak
echo "你的 Studio Token: ${TOKEN}"
```

### Windows PowerShell（兼容 PowerShell 5.1 与 7，UTF-8 无 BOM）
```powershell
$bytes = New-Object byte[] 24
$rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
$rng.GetBytes($bytes); $rng.Dispose()
$token = ([BitConverter]::ToString($bytes) -replace '-','').ToLower()
$envText = (Get-Content .env -Raw -Encoding UTF8) -replace 'replace-with-random-48-hex-token', $token
[System.IO.File]::WriteAllText((Resolve-Path .env).Path, $envText, (New-Object System.Text.UTF8Encoding $false))
Write-Host "你的 Studio Token: $token"
```

> 镜像托管在**腾讯云 CNB 国内高速源**，纯国内直连模型（DeepSeek / 阿里百炼 / 可灵 / MiniMax）保持 `HTTP_PROXY` 留空即可；仅当使用海外模型（Gemini / OpenAI）时，才在 `.env` 填入本机代理如 `http://host.docker.internal:7890`。

---

## 第 3 步：拉取镜像并启动容器

```bash
docker compose pull
docker compose up -d
```

等待约 5 秒后执行自检：

- **macOS / Linux**：`bash doctor.sh`
- **Windows PowerShell**：
  ```powershell
  Invoke-RestMethod http://127.0.0.1:8790/health
  Invoke-RestMethod http://127.0.0.1:8790/api/v1/studio/capabilities
  ```

### 宿主机直连与远程虚拟机访问（严禁使用第三方公网隧道）

`docker-compose.yml` 默认将容器 `8790` 端口仅映射到**本机回环 `127.0.0.1:8790`**（安全默认），并强制校验 48 位随机 `STUDIO_API_TOKEN`（同源 Cookie 原生兼容内网 HTTP IP）；如需局域网或手机扫码审片，在 `.env` 设 `STUDIO_BIND_HOST=0.0.0.0`（或安装时传 `--lan` / `-Lan`）后 `docker compose up -d` 即可。海外用户运行 `bash install.sh --lang en`（或非中文系统自动识别）默认使用 `ghcr.io/ribbonreel/studio:latest` 与 `USD`；中国大陆用户运行 `--lang zh`（或中文系统自动识别）默认使用 `docker.cnb.cool` 国内高速源与 `Asia/Shanghai`。

- **本机电脑安装（macOS / Windows）**：直接打开 `http://127.0.0.1:8790/?token=<STUDIO_API_TOKEN>`。
- **虚拟机 / 局域网主机 / Tailscale / 云服务器**：AI 助手先探测宿主机网卡 IP（Linux：`hostname -I`；macOS：`ipconfig getifaddr en0`；Windows：`ipconfig`），并直接把宿主机直连地址发给用户：
  - **内网 / 虚拟机直连**：`http://<宿主机IP>:8790/?token=<STUDIO_API_TOKEN>`（如被系统防火墙拦截，放行入站 TCP `8790` 即可，如 Ubuntu `sudo ufw allow 8790/tcp`）。
  - **不想放行公网端口的远程 Linux**：在用户自己电脑终端跑一行 SSH 端口转发 `ssh -N -L 8790:127.0.0.1:8790 <用户名>@<宿主机IP>`，本机照常访问 `http://127.0.0.1:8790/?token=<STUDIO_API_TOKEN>`。
  - **纯隔离云沙盒（宿主机本身无内网/公网可达路由）**：仅当平台自带 `8790` 端口映射时使用平台预览地址；若沙盒无任何入站路由，则通过 MCP 完成模型配置与任务调度，并提示用户在自己电脑或可达内网主机上安装以使用完整 Web 审片台。**禁止推荐或安装 `trycloudflare` / `ngrok` 等第三方公网临时隧道。**

---

## 第 4 步：接入你的 AI 客户端 MCP 与 Skill

先按 `SKILL.md` 中对应客户端（**T3 Code / Orca / Antigravity / Claude Code / Codex / Gemini CLI / Meta Muse / WorkBuddy / Cursor / Trae / Windsurf / Cline / OpenCode**）的命令接入 `http://127.0.0.1:8790/mcp`（携带 `Authorization: Bearer <TOKEN>`），并复制 `SKILL.md`（以及可选的 `skills/aivideo-browser-bridge/SKILL.md`）到对应 skills 目录。

- **自动写入 MCP + Skill + 右侧内置浏览器按钮的本机客户端**（`install.sh` / `install.ps1` 会检测本机已有目录自动完成）：**T3 Code（`~/.t3/userdata/settings.json` + 安装目录 `t3.json` 右上角「▶ 打开审片台」按钮）、Orca（安装目录 `.mcp.json` + `open-browser.sh`/`open-browser.ps1` 右侧分屏内置浏览器）、Antigravity、Gemini CLI、千问 Qwen Code（`~/.qwen/settings.json` 用 `httpUrl` + `trust: true`）、腾讯 WorkBuddy / CodeBuddy（`~/.codebuddy/.mcp.json`）、Claude Code（含 `.claude/launch.json` 右侧 Preview 按钮）、Codex、Cursor / VS Code / Trae（含 `.vscode/tasks.json` 右侧 Simple Browser 任务）、Windsurf（`~/.codeium/windsurf/mcp_config.json` 用 `serverUrl`）**。
- **需应用内粘贴一次的桌面客户端**：
  - **Gemini Mac 桌面客户端 (`Gemini.app`)**：Skill 已自动装进 `~/.gemini/skills/`，但本地 MCP 存在私有库中（切勿直接改写其内部 `.store` 文件）。请把以下 3 项直接发给用户，引导在 **`自定义 → 关联应用 → 添加本地 MCP`** 粘贴保存（首次弹窗点「始终允许」，升级镜像后 `Cmd+Q` 重开刷新工具清单）：名称 `ai-video`、URL `http://127.0.0.1:8790/mcp`、请求头 `Authorization: Bearer <STUDIO_API_TOKEN>`。
  - **Cherry Studio**：引导用户在 **`设置 → MCP 服务器 → 添加 → 从 JSON 导入`** 粘贴标准 `mcpServers` JSON 块即可。
- **纯网页版（`gemini.google.com`、千问/豆包消费级网页端）**：不支持直连本机 `127.0.0.1:8790`；提醒用户改用上述桌面端或 CLI 客户端。

> **可选推荐浏览器（`ego-lite` / `ego-browser`）**：本工作室核心功能不依赖任何特定浏览器。若用户希望 AI 助手在复用本机登录态的前提下辅助采素材、开 API Key 控制台、回流网页端视频片段或预填抖音/小红书草稿，可推荐安装开源浏览器 **`ego-lite`**（官网 <https://lite.ego.app/> · 仓库 <https://github.com/citrolabs/ego-lite>；Windows 支持 `winget install -e --id CitroLabs.EgoLite`），安装后配合 `skills/aivideo-browser-bridge/SKILL.md` 与 `ego-browser skill` 使用；遇验证码/滑块须人工完成。

> **此时 Web 审片台已经可用**：先用语义短链把看台发给用户并建议左右分屏（如 `[打开看台 · 模型向导](http://127.0.0.1:8790/?modal=setup&token=<STUDIO_API_TOKEN>)`）。如果用户想先看界面或只做本地剪辑、外部素材回流，可直接**跳过第 5 步云端 Key 配置**，或在 Web 向导点击「先跳过，直接进 Web」/「当前 AI 客户端直管（0 Key 先用）」。

---

## 第 5 步：可选——启用「当前 AI 客户端直管（0 Key）」或逐槽配置云端模型

**给 AI 助手的硬规则（非常重要）**：
1. **先自检能力 + 调 `setup_models(action: "recommend")` 做询问式引导，严禁对不支持看图/生图的客户端假绿灯或跳过审查门禁**：
   - 先诚实判断当前 AI 客户端是否具备**原生生图工具**（`client_can_generate_image`：AGY/Codex 等为 `true`，Claude Code/Cursor/Trae/纯文本 CLI 为 `false`）和**视觉看图能力**（`client_can_view_images` / `client_supports_vision`：支持看图的多模态客户端为 `true`，纯文本客户端或底层挂 DeepSeek / MiniMax / Qwen-Coder 等纯文本模型为 `false`）；
   - 调用 `setup_models(action: "recommend", client_can_generate_image: ..., client_can_view_images: ...)`，拿到结构化缺口诊断、同厂商 Key 复用提示与简短选择题（`questions_for_user`）后再问用户：
     - **文本槽（`text_gen`）**：只要通过 MCP 对话即可先用 `provider: "client_direct"`（0 Key）；
     - **视觉槽（`vision_audit`，视觉审查门禁不可跳过）**：仅当客户端支持看图时才传 `client_supports_vision: true` 并选 `client_direct`（0 Key）；**不支持看图的纯文本客户端严禁把 `vision_audit` 设为 `client_direct` 假绿灯或跳过审查**，必须传 `client_supports_vision: false`（自动关闭 MCP 内联图片避免报 400）并引导配置独立云端视觉识别模型（如百炼 `qwen-vl-max` / `qwen-vl-plus`、方舟 `doubao-1-5-vision-pro-32k-250115` 或 `gemini-2.5-flash`，优先通过 `reuse_key_from_slot` 复用已有同厂商 Key，0 新增账号）；
     - **生图槽（`image_gen`）**：仅当客户端能原生生图或用户自己准备素材放到 `./inbox/` 时才用 `client_import`；不支持生图的客户端引导配置云端生图（优先与视频同厂商复用 Key）；
     - **视频槽（`video_gen`）**：先问用户场景再推荐——① **只是测试跑通/省钱** → **MiniMax-H3 `480P`**（MetaSo 约 ¥0.04/秒、海螺官方约 ¥0.22/秒）；② **爆款/换角原声复刻** → **MetaSo `happywan`**（同 Key 切换 H3/HappyWan，480P 试跑 / 720P 主力）；③ **高质量/高预算旗舰** → **火山 `Seedance 2.5 / 2.6`**（2.6 旗舰 720P/1080P/4K；2.5 支持 480P 试拍；均衡选 2.6 Flash）；④ **¥0 视频费** → `motion_comic` 动态漫或网页会员 `import_shot_media` 回流。
2. 如需后端全自动跑批量流水线或逐槽配置云端 Key，再按下方 5.1 → 5.5 逐槽询问用户（每次只问当前 1 个槽位），每填完 1 槽立刻 `setup_models(action:"update")` → `probe` 加密写入 `/data/secrets.enc` 并验证绿灯；若 `setup_models(action:"get")` 返回 `vision_audit_gate.ready == false`，必须先把 `missing_reason_zh` 和 `guidance_zh` 转告用户补齐槽 2，绝不硬跳审查门禁；**绝不要求用户把明文 Key 贴在公开聊天里**。

### 5.1 文本大模型（写剧本 / 拆镜 / 导演推理，`text_gen`）
先问用户选择哪种方式：
- **当前 AI 客户端直管（¥0 云端 Key，推荐先用）**：`provider: "client_direct"`, `model: "ai-client"`（无需 `base_url` 与 API Key；由当前 AI 客户端经 MCP 直接写剧本/分镜并进入 Web 审片台）
- **DeepSeek（国内高性价比首选）**：`provider: "openaicompat"`, `base_url: "https://api.deepseek.com/v1"`, `model: "deepseek-chat"`（或 `deepseek-reasoner`）
- **Google Gemini**：`provider: "openaicompat"`, `base_url: "https://generativelanguage.googleapis.com/v1beta/openai"`, `model: "gemini-2.5-pro"`（或 `gemini-2.5-flash`）
- **Meta Muse**：`provider: "openaicompat"`, `base_url: "https://openrouter.ai/api/v1"`（或 Vertex Model Garden / 兼容网关地址）, `model: "meta/muse-spark"`（或 `meta/muse-wonder`）
- **阿里百炼通义千问**：`provider: "openaicompat"`, `base_url: "https://dashscope.aliyuncs.com/compatible-mode/v1"`, `model: "qwen-max"`（华北2北京节点）
- **火山引擎豆包**：`provider: "openaicompat"`, `base_url: "https://ark.cn-beijing.volces.com/api/v3"`, `model: "doubao-1-5-pro-32k-250115"`
- **智谱 GLM**：`provider: "openaicompat"`, `base_url: "https://open.bigmodel.cn/api/paas/v4"`, `model: "glm-4-plus"`
- **Kimi (Moonshot)**：`provider: "openaicompat"`, `base_url: "https://api.moonshot.cn/v1"`, `model: "moonshot-v1-32k"`
- **MiniMax**：`provider: "openaicompat"`, `base_url: "https://api.minimaxi.com/v1"`, `model: "MiniMax-M1"`
- **硅基流动 / OpenAI / Claude (OpenRouter) / 任意 OpenAI 兼容网关**：`provider: "openaicompat"` + 对应 `base_url` + `model` + Key。

### 5.2 视觉审查门禁模型 VLM（全链路不可跳过，`vision_audit`）
先确认当前 AI 客户端能否直接读图，再在 3 种方式里选（**严禁禁用、用纯文本模型顶替，或对不支持看图的客户端选第 1 项**）：
1. **当前 AI 客户端直接看图识别（¥0 云端 Key，仅限支持看图的多模态客户端推荐）**：`client_supports_vision: true` + `provider: "client_direct"`, `reuse_text_gen: false`, `model: "ai-client"`（由当前 AI 客户端直接看图复核定妆/首帧与渲染后 `video_audit_sheet` 拼图）
2. **复用第 1 步多模态文本模型**（仅当 5.1 选的是多模态模型如 Gemini / Meta Muse / GPT-4o / Qwen-VL 时设 `reuse_text_gen: true`；若 5.1 选了 DeepSeek / Qwen-Max / Kimi / MiniMax-M1 / 豆包纯文本等模型则不可复用，系统会拦截并提示补配独立视觉模型）
3. **单独配一个云端视觉识别模型 API（纯文本客户端或无人值守全自动审片必选）**：支持阿里百炼 `qwen-vl-max` / `qwen-vl-plus`（已配百炼生图/万相视频 Key 可直接复用）、火山豆包视觉 `doubao-1-5-vision-pro-32k-250115`（已配方舟 Key 可直接复用）、硅基流动 `Qwen/Qwen2.5-VL-72B-Instruct`、Google `gemini-2.5-flash`、Meta Muse、智谱 `glm-4v-plus` 或 `gpt-4o`；纯文本客户端同时传 `client_supports_vision: false`，也可调 `setup_models(action: "recommend", client_can_view_images: false)` 直接获取免重贴密钥的 `reuse_key_from_slot` 补丁，导图与渲染阶段均由该云端视觉模型自动把关。

### 5.3 生图模型（角色定妆 / 场景底图 / 道具参考，`image_gen`）
先确认当前 AI 客户端是否支持生图，再在 2 条路线里选：
1. **当前 AI 客户端直接生图 / 外部传图（¥0 独立生图 API 费！仅适合具备生图能力的客户端如 AGY / Codex / Gemini 生图，或用户自行出图放 `./inbox/`）**
   - 直接用当前 AI 客户端内置生图能力（或自己用即梦/Midjourney 出图放 `./inbox/`），跑片前先调 MCP **`import_asset_image(action: "export_image_briefs")`** 获取**商业版脱敏结构化空间简报**（`prompts_redacted: true`，核心编译提示词脱敏置空，但完整提供 Stage-0/Stage-1 缺失清单、`status`、`blocked_by`、`stage_issues`、场景朝向与光影、俯视机位 `blocking_map`、`prev_shot_ref`、参考图槽位与 2×2 四宫格分组 `grid_groups`）。
   - 严格按 **「Stage-0 纯空镜 `scene_plate` + `#D8D8D8` 灰底角色定妆 `character_plate` → 同场景 2×2 四宫格 → 切图后 1:1 保构图高清重绘」** 流程由客户端自主撰词出图，再经 **`import_asset_image(action: "import")`** 依次回传定妆、空镜与首帧（切勿将分镜首帧直接复用为角色定妆图）。
   - 配置 `provider: "client_import"`, `model: "ai-client"`（免 Key，探针直接绿灯）。
2. **云端生图 API（不支持生图的客户端如 Claude Code / Cursor / Trae 必选，或用于全自动批量出定妆）**
   - **阿里百炼万相（同 Key 可复用千问 VL + 万相视频 + TTS）**：`provider: "dashscope"`, `base_url: "https://dashscope.aliyuncs.com/api/v1"`, `model: "wan2.7-image"`（华北2北京 Key，支持 9 图参考）
   - **火山引擎即梦（同方舟 Key 可复用豆包视觉 + Seedance 视频）**：`provider: "seedream"`, `base_url: "https://ark.cn-beijing.volces.com"`, `model: "doubao-seedream-5-0-flash-260915"`（精绘可选 `doubao-seedream-5-5-261028`）
   - **Google Gemini**：`provider: "gemini"`, `model: "gemini-nano-banana-3"`（或 `gemini-3-pro-image-preview`）
   - **硅基流动 / OpenAI 兼容中转**：`provider: "siliconflow"`（`Qwen/Qwen-Image`）或 `provider: "openairelay"`（`gpt-image-1`）。

### 5.4 视频大模型（镜头动态生成，`video_gen`）
按用户目标场景询问后在 2 条路线里选（可先调用 `setup_models(action: "recommend", scenario: ...)` 看实时单价）：
1. **云端视频 API（按场景选型）**
   - **测试省钱 / 漫剧试水首选 — MetaSo（秘塔）MiniMax-H3 `480P`**：`provider: "minimax"`, `base_url: "https://metaso.cn/api/minimax"`, `model: "MiniMax-H3"`, `quality_tier: "480P"`（约 ¥0.04/秒，原生有声；同把 MetaSo Key 可直接切 `768P` 或 `happywan`）
   - **爆款复刻 / 换角原声首选 — MetaSo HappyWan**：`provider: "minimax"`, `base_url: "https://metaso.cn/api/minimax"`, `model: "happywan"`, `quality_tier: "720P"`（试跑可先 `480P`，支持多图多视频参考与最长 45 秒原生有声）
   - **高质量 / 高预算旗舰 — 火山方舟 Seedance 2.5 / 2.6**：`provider: "seedance"`, `base_url: "https://ark.cn-beijing.volces.com/api/v3"`, `model: "doubao-seedance-2-6-261215"`（旗舰 720p/1080p/4k；保留 480p 试拍选 `doubao-seedance-2-5-260628`；均衡主力选 `doubao-seedance-2-6-flash-261215`；真人脸须先入方舟 `asset://` 素材库）
   - **海螺 MiniMax 官方直连**：`provider: "minimax"`, `base_url: "https://api.minimaxi.com"`（海外 `api.minimax.io`）, `model: "MiniMax-H3"`, `quality_tier: "480P"`（正式出片可升 `768P`/`1080P`）
   - **阿里百炼万相（国内直连，可复用百炼 Key）**：`provider: "wan"`, `base_url: "https://dashscope.aliyuncs.com/api/v1"`, `model: "wan2.6-i2v"`（预算换角可选 `wan2.2-animate-mix`）
   - **可灵 Kling**：`provider: "kling"`, `base_url: "https://api.klingai.com"`, `model: "kling-v2-1-master"`（原生有声选 `kling-v2-6-pro`）
2. **先不配视频 API（¥0 云端视频费）**
   - **2.5D 动态漫（`motion_comic`）**：给镜头设置 `preferred_backend: "motion_comic"`，由本机 FFmpeg 对已生成首帧做 Ken Burns 推拉摇移并自动配字幕/配乐；
   - **网页会员 / 实拍原片回流**：将已有可灵 / 即梦 / Sora / Runway 网页会员或相机素材放进 `./inbox/`，由 AI 调 MCP **`import_shot_media`** 回流到指定镜头，本地自动完成合片、烧字幕、三层混音与打包。

### 5.5 音色设计与商用配音（可选，`voice_tts`）
- 若视频模型自带原生语音/音效且已配阿里百炼或 MiniMax 官方 Key，**可跳过此槽**（Stage-0 会自动复用官方 Key 调用云端音色设计捏定制声纹锚点，原片对白仍保持视频模型原生人声）；
- 若选用静音视频模型（如可灵 2.1 / 动态漫）或需要专业旁白/角色配音，推荐二选一：
  - **阿里百炼 Qwen3-TTS 音色设计（推荐，可复用百炼 Key）**：`provider: "dashscope_tts"`, `base_url: "https://dashscope.aliyuncs.com/api/v1"`, `model: "qwen3-tts-vd-2026-01-26"`（按角色人设文字自动捏定制音色 + 合成）；
  - **MiniMax 音色设计 & Speech 2.8**：`provider: "minimax_tts"`, `base_url: "https://api.minimaxi.com"`, `model: "speech-2.8-hd"`（支持 `/v1/voice_design` 自动捏音色，旧账号按需填 Group ID，`https://platform.minimaxi.com/`）。
- **严禁使用 `edge-tts` / 系统 `say` 等免费机械 TTS** 替代配音或冒充参考声纹。

> **快捷预设（仅当用户明确说「直接给我套默认方案」时才用）**：先调 `setup_models(action: "presets")` 查看内置 `domestic_80_20` / `relay_1key` / `overseas_official`，或按「DeepSeek + 阿里百炼北京（视觉+生图+万相视频）」2-Key 方案展开；用户也可随时打开 Web 审片台的「模型配置向导」可视化调整。

---

## 免费试用、授权与日常维护

- **免费试用**：在 Web 右上角点击「授权与版本管理」→「一键开启 7 天 Pro 全功能免费试用」；试用结束后单集基础创作与历史成片/ZIP 导出永久保留。
- **获取正式 Pro / Studio 激活码**：访问官网 `https://aivideo.dorapush.com/#buy` 通过支付宝自助获取（1 秒出码），将激活码粘贴进客户端即可解锁（年卡含 14 天离线宽限与永久回退保障）。
- **数据安全**：数据库与加密密钥持久化在 Docker Named Volume **`aivideo_studio_data` (`/data`)** 中，升级镜像运行 `bash upgrade.sh`（或 `docker compose pull && docker compose up -d`）不丢任何数据。
- **外部素材导入**：将本地图片/音频/参考视频放进当前目录 `./inbox/`，容器中自动映射为只读 `/data/inbox/<文件名>`。

---

## 装机阶段故障自修与官方反馈兜底（MCP 未就绪时）

1. **先按自修流程排障**：遇 Docker 未启、8790 端口冲突或镜像拉取失败时，优先执行 `bash doctor.sh --fix`（Windows 幂等重跑 `install.ps1` 或按 `SKILL.md` §0 检查 Docker Desktop / WSL2 / 自启动与 `docker logs --tail=50 aivideo-studio`）；严禁删 `aivideo_studio_data` 数据卷、覆盖已有 `STUDIO_API_TOKEN` 或盲杀未知进程。
2. **仍卡住时输出 5 行脱敏环境摘要并轻引导**：若自修后仍无法拉起服务（MCP 尚未连通），自动汇总以下 5 行脱敏摘要（**严禁包含 `STUDIO_API_TOKEN`、API Key、激活码或本地完整用户名路径**；若客户端支持后台子代理，可派轻量后台子代理在后台整理该 5 行脱敏摘要，不打断主线排障），再询问用户是否前往官方 CNB 公开工单（`https://cnb.cool/aivideo-studio-cn/studio/-/issues`）提交，或发邮件至 `support@dorapush.com`（订单/授权/隐私类仅走邮件）：
   - `OS / 架构`（如 macOS arm64 / Windows 11 x64 + WSL2）
   - `Docker 版本`（`docker --version` 与 daemon 状态）
   - `安装步数`（第 1～4 步中卡住的环节）
   - `容器 / 端口概况`（`aivideo-studio` 状态或端口冲突概况）
   - `脱敏报错尾行`（核心报错最后 3–5 行，已剔除 Token、密钥、邮箱与用户目录名）
