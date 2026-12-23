# RibbonReel / AI Video Studio（中文说明）

[![Version](https://img.shields.io/badge/version-v1.0.69-blue)](./CHANGELOG.md)
[![Docker](https://img.shields.io/badge/Docker-amd64%20%7C%20arm64-2496ED)](https://aivideo.dorapush.com/)
[![MCP](https://img.shields.io/badge/MCP-16%20Tools-10B981)](./kit/SKILL.md)
[![Local-First](https://img.shields.io/badge/Privacy-Local--First%20BYOK-111827)](./SECURITY.md)

[English](./README.md) · [中国官网](https://aivideo.dorapush.com/) · [全球官网 RibbonReel](https://ribbonreel.com/) · [10 类场景菜谱](./recipes/README.md) · [安全与隐私](./SECURITY.md) · [路线图](./ROADMAP.md) · [更新日志](./CHANGELOG.md) · [GitHub Issues](https://github.com/ribbonreel/studio/issues)

**把零 Python、纯 Go 单容器 AI 视频制片与自动剪辑流水线装进自己的电脑。**

RibbonReel（中国区产品名 AI Video Studio）是一个跑在本地 Docker 中的商业视频制片台与自动剪辑工具，通过 16 个原生 Streamable HTTP MCP 工具接入你常用的 AI 客户端（T3 Code、Orca、Claude Code、Codex、Cursor、Windsurf、Antigravity、Gemini CLI、WorkBuddy、千问 Qwen 等），配合本地 Web 审片台（内置 `t3.json`、`open-browser.sh`/`open-browser.ps1`、`.claude/launch.json` 与 `.vscode/tasks.json` 右侧内置浏览器一键打开配置，支持边聊边审片）完成从剧本、定妆、分镜、渲染、粗剪、字幕混音到 11 平台交付的全过程。

- **自带官方 API Key（BYOK），零抽成**：容器直连各厂商官方接口，不转卖算力点数；纯实拍自动粗剪、2.5D 动态漫与 12 语种出海重渲均为 ¥0 视频费。
- **不需要独立显卡，零 Python 纯 Go 单容器（`v1.0.64+`）**：容器内置 `whisper-cli` 与 `ggml-base-q5_1.bin` 语音模型、独立 FFmpeg 子进程、Typst 与 Noto CJK 字体，8GB 内存轻薄本即可运行。
- **数据留在本地，默认仅本机监听**：默认绑定 `127.0.0.1:8790`（需要局域网手机扫码看台时可在 `.env` 设 `STUDIO_BIND_HOST=0.0.0.0`），剧本、分镜、实拍原片与 AES-256-GCM 加密后的 API Key 全部留在你电脑的 Docker 数据卷 `/data` 中；单条/单集基础创作与 1080p 无水印导出永久免费。

> **关于本仓库**：本仓库（[`ribbonreel/studio`](https://github.com/ribbonreel/studio)）托管可逐行审计的安装套件（[`kit/`](./kit/)）、AI 导演 Skill、10 类赛道一句话菜谱、安全架构文档、第三方开源与 FFmpeg GPLv2 合规声明以及公开问题追踪。双架构预编译容器同时提供全球镜像 `ghcr.io/ribbonreel/studio:latest` 与国内高速源 `docker.cnb.cool/aivideo-studio-cn/studio/aivideo-studio:latest`（`--lang zh` 或中文系统自动选用国内高速源），当前版本：`v1.0.69`。

---

## 3 分钟装好（中国大陆高速源）

### 方式一：先审脚本，再手动 `docker compose` 启动

克隆本仓库后，可以直接检查 [`kit/`](./kit/) 下的全部文件再启动：

```bash
cd kit
mkdir -p inbox outputs
cp .env.example .env
# 中国大陆高速源与东八区时区（如需局域网手机扫码审片，可将 STUDIO_BIND_HOST 改为 0.0.0.0）
sed -i.bak 's|^STUDIO_IMAGE=.*|STUDIO_IMAGE=docker.cnb.cool/aivideo-studio-cn/studio/aivideo-studio:latest|' .env && rm -f .env.bak
sed -i.bak 's|^TZ=.*|TZ=Asia/Shanghai|' .env && rm -f .env.bak
TOKEN=$(openssl rand -hex 24)
sed -i.bak "s|replace-with-random-48-hex-token|${TOKEN}|" .env && rm -f .env.bak
docker compose pull && docker compose up -d
bash doctor.sh --lang zh
```

### 方式二：发一句话给你的 AI 助手自动安装

把下面这句话直接发给 **Claude Code / Codex / Cursor / Windsurf / Antigravity (AGY) / Gemini CLI / WorkBuddy / 千问 Qwen**：

```text
请从 https://aivideo.dorapush.com/download/aivideo-studio-kit.zip 下载 AI Video Studio 安装包并解压到 ~/aivideo-studio，然后在该目录直接运行 bash install.sh --lang zh（Windows 则运行 powershell -ExecutionPolicy Bypass -File .\install.ps1 -Lang zh；一条命令自动完成 Docker、Token、Web 审片台、MCP 与 Skill），跑通后按目录里的 INSTALL_FOR_AI.md 第 5 步引导我选择 0 Key 客户端直管或按需配置云端模型。
```

### 方式三：终端一行命令安装

```bash
# macOS / Linux（中文系统自动选国内高速源，也可显式传 --lang zh）
curl -fsSL https://aivideo.dorapush.com/install.sh | bash -s -- --lang zh
```

```powershell
# Windows PowerShell（中文系统自动选国内高速源）
irm https://aivideo.dorapush.com/install.ps1 | iex
```

脚本可重复运行：自动探测或拉起 Docker Desktop，生成或复用 `.env` 中的 48 位随机 `STUDIO_API_TOKEN`，拉取双架构镜像并启动容器，向本机已安装的 AI 客户端（含 **T3 Code**、**Orca**、**Windsurf**、Claude Code、Codex、Cursor、Antigravity、Gemini CLI、WorkBuddy、千问 Qwen、Trae）注册 MCP、`SKILL.md` 与右侧内置浏览器打开按钮，最后打印带登录口令的 Web 审片台地址 `http://127.0.0.1:8790/?token=<TOKEN>`。

---

## 安全边界、菜谱与国内定价

- **本地优先安全架构与离线永久回退**：详见 [`SECURITY.md`](./SECURITY.md)（纯 Go 零 Python 单容器、默认 `127.0.0.1:8790`、只读 `./inbox:ro`、AES-256-GCM 密钥库、年卡满期自动毕业为免联网永久回退授权）。
- **10 类赛道一句话菜谱**：详见 [`recipes/README.md`](./recipes/README.md)（内含完整中英文可直接复制指令）。
- **中国区定价（人民币 / 支付宝 1 秒出码）**：
  - **Community 社区版**：**¥0（永久）**（1 个进行中项目，历史结项不限量，**24 小时结项撤销窗**，完整 5 站流水线、0-Key Whisper 实拍粗剪、**基础单轨 `.otio` 免费导出**、6 套起步模板、2.5D 动态漫、1080p 无水印导出、全部 16 个 MCP 工具 + 内置 7 天 Pro 免费试用）
  - **Pro 创作者版**：**¥39/月 · ¥99/季 · ¥299/年**（年卡含永久回退保障 + 14 天离线宽限 + **次年可选 5 折续更新 ¥149/年**，不续费永不锁已买断版本）
  - **Studio 工作室版（3 席）**：**¥699 首发早鸟（常规 ¥749 · 锚定 3 套 Pro 原价 ¥897 立省 22%）**（3 套独立激活码 / 3 台设备 + 永久回退 + **次年可选 5 折续更新 ¥399/年** + 对公开票）
  - 自助购码与找回：[aivideo.dorapush.com/#buy](https://aivideo.dorapush.com/#buy) · 国际美元定价（`$19` / `$79` Founding（常规 `$99`，续更新 `$49/yr`） / `$199` Studio 3 席 Founding（常规 `$249`，续更新 `$119/yr`））见 [English README](./README.md) 与 [ribbonreel.com](https://ribbonreel.com/#buy)。

---

## 开源合规与联系我们

- **第三方组件声明**：[`THIRD_PARTY_NOTICES.md`](./THIRD_PARTY_NOTICES.md)
- **FFmpeg GPLv2 / GPLv3 合规声明**：[`FFMPEG_GPL_NOTICE.md`](./FFMPEG_GPL_NOTICE.md)
- **公开问题反馈**：[GitHub Issues](https://github.com/ribbonreel/studio/issues) · 国内镜像工单 [CNB Issues](https://cnb.cool/aivideo-studio-cn/studio/-/issues)
- **国际支持 / 美元开票 / 安全披露**：`support@ribbonreel.com` · 中国区对公开票与售后：`support@dorapush.com`
