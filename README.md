# RibbonReel

[![Version](https://img.shields.io/badge/version-v1.0.70-blue)](./CHANGELOG.md)
[![Docker](https://img.shields.io/badge/Docker-amd64%20%7C%20arm64-2496ED)](https://github.com/ribbonreel/studio/pkgs/container/studio)
[![MCP](https://img.shields.io/badge/MCP-16%20Tools-10B981)](./kit/SKILL.md)
[![Local-First](https://img.shields.io/badge/Privacy-Local--First%20BYOK-111827)](./SECURITY.md)

[中文文档](./README_ZH.md) · [Website](https://ribbonreel.com/) · [10 Vertical Recipes](./recipes/README.md) · [Security](./SECURITY.md) · [Roadmap](./ROADMAP.md) · [Changelog](./CHANGELOG.md) · [Issues](https://github.com/ribbonreel/studio/issues)

**A local-first, zero-Python Docker video production and automated editing studio controlled via 16 native MCP tools.**

RibbonReel runs strictly on your own machine (`http://127.0.0.1:8790` by default) and connects to **T3 Code, Orca, Claude Code, Codex, Cursor, Windsurf, Antigravity (AGY), Gemini CLI, Cline, and OpenCode** over Streamable HTTP MCP (with built-in right-side browser launch buttons via `t3.json`, `open-browser.sh` / `open-browser.ps1`, `.claude/launch.json`, and `.vscode/tasks.json`). Direct full-spectrum videos—from zero-key raw-footage rough cuts and DaVinci/Premiere NLE exports to 2.5D motion comics, 7 locked animation styles, short dramas, product UGC ads, reference remakes, and 12-language localization—with zero API credit markups and no local GPU.

- **Zero-Python pure-Go single container (`v1.0.64+`)**: One static `CGO_ENABLED=0` Go binary + embedded Web Console + bundled `whisper-cli` (`ggml-base-q5_1.bin`), standalone `ffmpeg`/`ffprobe`, Typst, and Noto fonts (`linux/amd64`, `linux/arm64`). Runs smoothly on an 8 GB laptop.
- **Zero API markup (BYOK)**: Calls your own official vendor APIs directly (Google Gemini/Vertex, OpenAI, fal.ai, ElevenLabs, MiniMax, Kling, DeepSeek, Alibaba DashScope, Volcengine, or any OpenAI-compatible gateway). Raw-footage rough cuts, 2.5D motion comics, A/B opening hooks, and 12-language localization incur **$0 video-rendering API cost**.
- **100% local data & localhost-first**: Binds `127.0.0.1:8790` by default with a mandatory 48-hex `STUDIO_API_TOKEN`, read-only `./inbox:ro`, and AES-256-GCM encrypted `/data/secrets.enc`. Completed projects and watermark-free `deliverable.zip` exports are never locked behind a recurring fee.

> **About this repository**: [`ribbonreel/studio`](https://github.com/ribbonreel/studio) is the official public companion repository for RibbonReel, hosting the line-by-line auditable install & operations kit ([`kit/`](./kit/)), MCP director skills, 10-vertical prompt recipes, security & offline-fallback architecture docs, third-party & FFmpeg GPLv2 compliance notices, and public issue tracking. The multi-arch container image is published at `ghcr.io/ribbonreel/studio:latest` (Current release: `v1.0.70`).

---

## Quick Start (Audit-First)

### Option 1: Inspect First, Run Manually with Docker Compose (Recommended)

Clone this repository and read [`kit/docker-compose.yml`](./kit/docker-compose.yml) and [`kit/.env.example`](./kit/.env.example) before running anything:

```bash
git clone https://github.com/ribbonreel/studio.git ribbonreel-studio
cd ribbonreel-studio/kit
mkdir -p inbox outputs
cp .env.example .env

# Generate a random 48-hex local access token (binds 127.0.0.1:8790 & TZ=UTC by default)
TOKEN=$(openssl rand -hex 24)
sed -i.bak "s|replace-with-random-48-hex-token|${TOKEN}|" .env && rm -f .env.bak
# Optional: set AIVIDEO_SECURITY__DEFAULT_CURRENCY=USD in .env
# Optional: set STUDIO_BIND_HOST=0.0.0.0 in .env only if you want LAN / mobile QR preview

docker compose pull && docker compose up -d
bash doctor.sh --lang en
echo "Open Web Console: http://127.0.0.1:8790/?token=${TOKEN}"
```

Container image:

```text
ghcr.io/ribbonreel/studio:latest
```

### Option 2: Let Your AI Assistant Set It Up

Paste this into **Claude Code, Codex, Cursor, Windsurf, Antigravity, or Gemini CLI**:

```text
Download https://ribbonreel.com/download/aivideo-studio-kit.zip and unzip it to ~/aivideo-studio, then run `bash install.sh --lang en` (or `powershell -ExecutionPolicy Bypass -File .\install.ps1 -Lang en` on Windows) inside that folder to verify Docker, generate STUDIO_API_TOKEN, start RibbonReel at http://127.0.0.1:8790 using ghcr.io/ribbonreel/studio:latest, and register MCP + SKILL.md. Then guide me through Step 5 of INSTALL_FOR_AI.md to start with $0 local Whisper rough-cut or connect my own BYOK model API keys.
```

Machine-readable install & capability guide: [`https://ribbonreel.com/llms.txt`](https://ribbonreel.com/llms.txt).

### Option 3: One-Line Terminal Installer

Prefer to inspect the script first? Download with `curl -fsSL https://ribbonreel.com/install.sh -o install.sh && less install.sh` before running.

```bash
# macOS / Linux (auto-detects non-zh locale -> English + ghcr.io/ribbonreel/studio:latest + USD)
curl -fsSL https://ribbonreel.com/install.sh | bash -s -- --lang en
```

```powershell
# Windows PowerShell (auto-detects non-zh UI locale -> English + ghcr.io/ribbonreel/studio:latest + USD)
irm https://ribbonreel.com/install.ps1 | iex
```

The installer is idempotent: it checks/starts Docker Desktop, generates or reuses a 48-hex `STUDIO_API_TOKEN`, sets `STUDIO_IMAGE=ghcr.io/ribbonreel/studio:latest` and `AIVIDEO_SECURITY__DEFAULT_CURRENCY=USD`, waits for `/health`, registers MCP + `SKILL.md` + right-side browser launch buttons (`t3.json`, `open-browser.sh` / `open-browser.ps1`, `.claude/launch.json`, `.vscode/tasks.json`) for detected clients (**T3 Code**, **Orca**, Claude Code, Codex, Cursor, **Windsurf**, Antigravity, Gemini CLI, Cline, Trae), and prints your authenticated Web Console URL (`http://127.0.0.1:8790/?token=<TOKEN>`).

---

## Connecting MCP Clients Manually

Streamable HTTP endpoint: `http://127.0.0.1:8790/mcp` · Header: `Authorization: Bearer <STUDIO_API_TOKEN>`

- **Claude Code**:
  ```bash
  claude mcp add --scope user --transport http ai-video http://127.0.0.1:8790/mcp \
    --header "Authorization: Bearer <STUDIO_API_TOKEN>"
  ```
- **Codex**:
  ```bash
  codex mcp add ai-video --url http://127.0.0.1:8790/mcp --bearer-token-env-var STUDIO_API_TOKEN
  ```
- **Windsurf** (`~/.codeium/windsurf/mcp_config.json`, auto-registered by `install.sh` / `install.ps1`):
  ```json
  {
    "mcpServers": {
      "ai-video": {
        "serverUrl": "http://127.0.0.1:8790/mcp",
        "headers": {
          "Authorization": "Bearer <STUDIO_API_TOKEN>"
        }
      }
    }
  }
  ```
- **Cursor / Antigravity (AGY) / Trae** (`~/.cursor/mcp.json`, `~/.gemini/config/mcp_config.json`):
  ```json
  {
    "mcpServers": {
      "ai-video": {
        "url": "http://127.0.0.1:8790/mcp",
        "headers": {
          "Authorization": "Bearer <STUDIO_API_TOKEN>"
        }
      }
    }
  }
  ```

See [`kit/SKILL.md`](./kit/SKILL.md) for T3 Code (`t3.json` top-right Preview button), Orca (`open-browser.sh` right-split browser), Gemini CLI, Cline, OpenCode, and Cherry Studio setups.

---

## Security & Local-First Architecture

| Boundary | Default Behavior & User Controls |
| :--- | :--- |
| Zero-Python runtime (`v1.0.64+`) | Pure-Go static binary (`CGO_ENABLED=0`) + standalone `ffmpeg`/`ffprobe`, `whisper-cli`, `typst`, and Noto fonts. Non-root user (UID 1000); no `privileged`, no `docker.sock`, no `network_mode: host`. |
| Localhost-only default | Binds `127.0.0.1:8790` (`STUDIO_BIND_HOST=${STUDIO_BIND_HOST:-127.0.0.1}`) with mandatory 48-hex `STUDIO_API_TOKEN`. Opt in to LAN/mobile QR review explicitly with `STUDIO_BIND_HOST=0.0.0.0`. |
| Minimal mounts | Only named volume `aivideo_studio_data:/data`, read-only `./inbox:/data/inbox:ro`, and `./outputs:/data/outputs`. Arbitrary host path reads are disabled (`allow_local_paths: false`). |
| Direct BYOK outbound calls | Vendor API keys are encrypted at rest with AES-256-GCM (`/data/secrets.enc`) and sent only to official vendor endpoints you configure. Idempotent `remote_jobs` ledger polls on reconnect—never double-submits paid vendor calls. |
| Honest outbound & Perpetual Fallback | `https://ribbonreel.com` receives only a hashed device fingerprint and Ed25519 license/manifest traffic (`DO_NOT_TRACK=1` disables anonymous update telemetry). 1-year Pro/Studio licenses graduate to a **permanent offline key** (`LeaseUntil` omitted) after the 1-year term completes. |
| Line-by-line auditable `kit/` | Every compose, install, doctor, and upgrade script is plain text in [`kit/`](./kit/). |

Read [`SECURITY.md`](./SECURITY.md) for the complete threat model, outbound traffic matrix, Perpetual Fallback offline graduation mechanics, and vulnerability reporting (`support@ribbonreel.com`).

---

## 10 Production Verticals

Copy-paste English & Chinese director prompts live in [`recipes/README.md`](./recipes/README.md):

| # | Vertical | Input | Highlight Capabilities | Recipe |
| :-: | :--- | :--- | :--- | :--- |
| 1 | **AI Comics / Motion Comics** | Text only | 2D cel-shaded style lock + **$0** video-render 2.5D `motion_comic` + comic bubbles/stickers | [Open](./recipes/01-manju-and-animation.md) |
| 2 | **Multi-Style Animation** | Text only | 7 locked non-photorealistic presets (2D/3D Guoman, Anime, Webtoon, Ink Wash, Clay Stop-Motion, Pixar 3D) | [Open](./recipes/01-manju-and-animation.md) |
| 3 | **AI Live-Action Short Dramas & Series** | Text only | Character/prop anchors, $0 spatial preflight, surgical single-shot rerender, multi-episode workshop | [Open](./recipes/02-drama-and-series.md) |
| 4 | **Raw-Capture Auto Rough-Cut** | Footage in `./inbox/` | **$0 cloud cost, 0 API key**: built-in Whisper, `paper_edit` filler/silence removal, eye-line punch-in, zero AI watermark on real footage | [Open](./recipes/03-raw-editing-and-nle.md) |
| 5 | **Beat-Synced Montage + NLE Export** | Clips in `./inbox/` | **$0 cloud cost**: 0-key CC0/CC-BY `hunt_audio`, `beat_snap`, export DaVinci Resolve (`.otio`) & Premiere Pro (`.xmeml`) | [Open](./recipes/03-raw-editing-and-nle.md) |
| 6 | **1:1 Reference Video Remake** | Ref clip + hero photo | **$0** offline `reference_remake(decompose)`, V2V character swap, expression sync, 4-dimension fidelity score | [Open](./recipes/04-remake-ecommerce-localization.md) |
| 7 | **E-Commerce UGC Ads + A/B Hooks** | Product photo | `prop_plate` packaging lock, **$0**-render 3s `ab_hook_matrix` (up to 5 hooks), 11-platform compliance scan | [Open](./recipes/04-remake-ecommerce-localization.md) |
| 8 | **12-Language Localization** | Existing video | **$0** video-rerender `localize` (12 languages, up to 6 per run), bilingual subtitles + optional TTS, TikTok/Reels/Shorts safe zones | [Open](./recipes/04-remake-ecommerce-localization.md) |
| 9 | **Humanistic / Food / Field Documentaries** | Text only | Paced narration guard, cinema loudness mix (`-18 LUFS`), 0-key CC0 instrumental matching | [Open](./recipes/05-documentary-and-explainer.md) |
| 10 | **Explainers / Visual Essays / Commentary** | Text / draft | Misconception-reversal pacing, Typst `corner_tag` & `lower_third` overlays, compliant AI labeling | [Open](./recipes/05-documentary-and-explainer.md) |

---

## 16 Native MCP Tools

- **System & Models**: `studio_status`, `setup_models`, `billing_ledger`, `prompt_governance`
- **Production & Shots**: `project_manage`, `workflow_run`, `shot_manage`, `media_generate`, `series_preprod`
- **Editing & Delivery**: `edit_timeline`, `review_and_deliver`, `snapshot_manage`
- **Assets & Remakes**: `reference_remake`, `voice_and_avatar`, `import_asset_image`, `import_shot_media`

---

## Pricing & Perpetual Fallback Licensing

All tiers use your own official vendor APIs (**0% markup**) and include a built-in **7-day free Pro trial** (no credit card). Completed projects, assets, and watermark-free `deliverable.zip` exports are **never locked** when a pass or update window ends.

| Tier | Price | What's Included |
| :--- | :--- | :--- |
| **Community** | **$0 forever** | 1 active in-progress project at a time (unlimited completed archive + **24-hour** reopen undo window), 0-Key Whisper rough-cut, **basic single-track `.otio` export**, 6 starter templates, 2.5D motion comics, 7 animation presets, surgical single-shot rerender, 1080p watermark-free export, all 16 MCP tools, 7-day no-card Pro trial. |
| **30-Day Pass** | **$19 one-time** *(no auto-renewal)* | 30 days of full Pro access (upgrading stacks remaining days): unlimited parallel active projects, unlimited cast profiles, and all 6 commercial accelerators (`reference_remake`, `$0` `ab_hook_matrix`, 12-language `localize`, `publish_kit`, **multi-track DaVinci `.otio` & Premiere `.xmeml` export**, multi-episode `series_preprod`). |
| **Pro License** | **$79 Founding** *(First 200 · regular $99)* | **Own current version forever** (JetBrains-style Perpetual Fallback offline graduation) + **1 year of updates** + **optional 50% renewal `$49/yr`** (never locks existing version if unrenewed) + 14-day offline grace on 1 machine (self-service rebind every 7 days). |
| **Studio Pack (3 Seats)** | **$199 Founding** *(First 200 · regular $249 · $66.3/seat, saves 16.0%)* | **3 independent machine seats**, each with Perpetual Fallback (own forever) + **1 year of updates** + **optional 50% renewal `$119/yr`** + 14-day offline grace + team BYOK onboarding & commercial invoicing. |

Get started or purchase at [ribbonreel.com](https://ribbonreel.com/#buy) · Sales, USD invoicing & support: `support@ribbonreel.com`

---

## Compliance & Support

- **Website & Machine Guide**: [https://ribbonreel.com](https://ribbonreel.com/) · [`/llms.txt`](https://ribbonreel.com/llms.txt)
- **Container Registry**: `ghcr.io/ribbonreel/studio:latest`
- **Third-Party Open-Source Notices**: [`THIRD_PARTY_NOTICES.md`](./THIRD_PARTY_NOTICES.md)
- **FFmpeg GPLv2 / GPLv3 Notice & Written Source Offer**: [`FFMPEG_GPL_NOTICE.md`](./FFMPEG_GPL_NOTICE.md)
- **Public Issues & Feature Voting**: [GitHub Issues](https://github.com/ribbonreel/studio/issues) (never paste API keys, tokens, license keys, or private scripts)
- **Security Disclosures, Orders, Invoicing & GPL Source Requests**: `support@ribbonreel.com`
