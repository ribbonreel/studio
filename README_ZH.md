# RibbonReel / AI Video Studio（中文说明）

[![Version](https://img.shields.io/badge/version-v1.0.73-blue)](./CHANGELOG.md)
[![Desktop](https://img.shields.io/badge/Desktop-macOS%20%7C%20Windows%20%7C%20Linux-2496ED)](https://aivideo.dorapush.com/)
[![MCP](https://img.shields.io/badge/MCP-16%20Tools-10B981)](./kit/SKILL.md)
[![Local-First](https://img.shields.io/badge/Privacy-Local--First%20BYOK-111827)](./SECURITY.md)

[English](./README.md) · [中国官网](https://aivideo.dorapush.com/) · [全球官网 RibbonReel](https://ribbonreel.com/) · [10 类场景菜谱](./recipes/README.md) · [安全与隐私](./SECURITY.md) · [路线图](./ROADMAP.md) · [更新日志](./CHANGELOG.md) · [GitHub Issues](https://github.com/ribbonreel/studio/issues)

**把零 Python、免 Docker、纯 Go 原生桌面 AI 视频制片与自动剪辑流水线装进自己的电脑。**

RibbonReel（中国区产品名 AI Video Studio）是一款原生运行在本机上的商业视频制片台与自动剪辑客户端，通过 16 个原生 Streamable HTTP MCP 工具接入你常用的 AI 客户端（T3 Code、Orca、Claude Code、Codex、Cursor、Windsurf、Antigravity、Gemini CLI、WorkBuddy、千问 Qwen 等），配合桌面审片工作台完成从剧本、定妆、分镜、渲染、粗剪、字幕混音到 11 平台交付的全过程。

- **自带官方 API Key（BYOK），零抽成**：本机客户端直连各厂商官方接口，不转卖算力点数；纯实拍自动粗剪、2.5D 动态漫与 12 语种出海重渲均为 ¥0 视频费。
- **免 Docker、免独立显卡、零 Python 纯 Go 原生内核**：内置 `whisper-cli` 与 `ggml-base-q5_1.bin` 语音模型、独立 FFmpeg 子进程、Typst 与 Noto CJK 字体，8GB 内存轻薄本即可流畅运行。
- **数据留在本地，默认仅本机监听**：默认绑定 `127.0.0.1:8790`（需要局域网手机扫码看台时可在桌面审片台内手动开启），剧本、分镜、实拍原片与 AES-256-GCM 加密后的 API Key 全部留在你电脑本地数据目录；单条/单集基础创作与 1080p 无水印导出永久免费。

> **关于本仓库**：本仓库（[`ribbonreel/studio`](https://github.com/ribbonreel/studio)）托管公开 AI 导演 Skill（[`kit/SKILL.md`](./kit/SKILL.md)）、10 类赛道一句话菜谱、安全架构文档、第三方开源与 FFmpeg GPLv2 合规声明以及公开问题追踪。当前版本：`v1.0.73`。

---

## 3 分钟装好（原生桌面客户端）

### 第一步：安装并启动桌面客户端
从 [aivideo.dorapush.com](https://aivideo.dorapush.com/) 下载并打开 **AI Video Studio 原生桌面客户端**（支持 macOS / Windows / Linux），无需安装 Docker 或配置 Python 环境。启动后自动拉起本地 `http://127.0.0.1:8790` 服务并打开审片工作台。

### 第二步：一键接入本机 AI 客户端（MCP + Director Skill）
在桌面客户端内点击「接入 AI 客户端」，或在终端运行一条命令自动为本机已安装的 **T3 Code、Orca、Windsurf、Claude Code、Codex、Cursor、Antigravity、Gemini CLI、WorkBuddy、千问 Qwen、Trae** 写入 Streamable HTTP MCP 配置与 `SKILL.md`：

```bash
aivideo mcp-install
```

如需手写配置，可直接使用本地 Streamable HTTP 端点 `http://127.0.0.1:8790/mcp`（附带本地生成的 `Authorization: Bearer <STUDIO_API_TOKEN>`），详情见 [`kit/SKILL.md`](./kit/SKILL.md) 与 [`https://aivideo.dorapush.com/llms.txt`](https://aivideo.dorapush.com/llms.txt)。

---

## 安全边界、菜谱与国内定价

- **本地优先安全架构与离线永久回退**：详见 [`SECURITY.md`](./SECURITY.md)（纯 Go 零 Python 原生客户端、默认 `127.0.0.1:8790`、受限素材目录、AES-256-GCM 密钥库、年卡满期自动毕业为免联网永久回退授权）。
- **10 类赛道一句话菜谱**：详见 [`recipes/README.md`](./recipes/README.md)（内含完整中英文可直接复制指令）。
- **中国区定价（人民币 / 支付宝 1 秒出码）**：
  - **Community 社区版**：**¥0（永久）**（1 个进行中项目，历史结项不限量，**24 小时结项撤销窗**，完整 5 站流水线、0-Key Whisper 实拍粗剪、多轨微调台与 540p 局部快览、6 套起步模板、2.5D 动态漫、1080p 无水印导出、全部 16 个 MCP 工具 + 内置 7 天 Pro 免费试用）
  - **Pro 创作者版**：**¥39/月 · ¥99/季 · ¥299/年**（年卡含永久回退保障 + 14 天离线宽限 + **次年可选 5 折续更新 ¥149/年**，不续费永不锁已买断版本）
  - **Studio 工作室版（3 席）**：**¥699 首发早鸟（常规 ¥749 · 锚定 3 套 Pro 原价 ¥897 立省 22%）**（3 套独立激活码 / 3 台设备 + 永久回退 + **次年可选 5 折续更新 ¥399/年** + 对公开票）
  - 自助购码与找回：[aivideo.dorapush.com/#buy](https://aivideo.dorapush.com/#buy) · 国际美元定价（`$19` / `$79` Founding（常规 `$99`，续更新 `$49/yr`） / `$199` Studio 3 席 Founding（常规 `$249`，续更新 `$119/yr`））见 [English README](./README.md) 与 [ribbonreel.com](https://ribbonreel.com/#buy)。

---

## 开源合规与联系我们

- **第三方组件声明**：[`THIRD_PARTY_NOTICES.md`](./THIRD_PARTY_NOTICES.md)
- **FFmpeg GPLv2 / GPLv3 合规声明**：[`FFMPEG_GPL_NOTICE.md`](./FFMPEG_GPL_NOTICE.md)
- **公开问题反馈**：[GitHub Issues](https://github.com/ribbonreel/studio/issues) · 国内工单 [CNB Issues](https://cnb.cool/aivideo-studio-cn/studio/-/issues)
- **国际支持 / 美元开票 / 安全披露**：`support@ribbonreel.com` · 中国区对公开票与售后：`support@dorapush.com`
