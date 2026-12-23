# RibbonReel Security Policy & Local-First Threat Model

RibbonReel is built around a **local-first, zero-Python** architecture: your database, media pipeline, encrypted vendor API keys, and Web Review Console run strictly inside a single Docker container on your own computer. This document states the exact container boundary, filesystem mounts, network traffic, Perpetual Fallback offline-graduation mechanics, script audit checklist, and vulnerability disclosure process.

---

## 1. Container Runtime & Local-First Boundary

### Zero-Python Pure-Go Single Container (`v1.0.64+`)
- The commercial runtime ships a single static Go binary (`CGO_ENABLED=0`) with the embedded Web Console alongside standalone OS subprocesses: Debian `ffmpeg`/`ffprobe`, MIT `whisper-cli` (+ `ggml-base-q5_1.bin`), `typst`, and Noto fonts.
- **No Python runtime**, no `pip` packages, no InsightFace non-commercial models, no GPL Seed-VC runtime, and no privileged host agents are shipped inside the image.
- The container executes as a non-root user (`uid=1000`, `gid=1000`), without `privileged: true`, without mounting `/var/run/docker.sock`, and without `network_mode: host`.

### Default Localhost-Only Binding & Mandatory Auth
- `kit/docker-compose.yml` binds strictly to **`127.0.0.1:8790`** by default (`STUDIO_BIND_HOST=${STUDIO_BIND_HOST:-127.0.0.1}`).
- LAN / mobile QR preview is **opt-in**: only reachable on your local network if you explicitly set `STUDIO_BIND_HOST=0.0.0.0` in `.env` and restart the container.
- Streamable HTTP MCP (`/mcp`), `/metrics`, and all LAN/remote Web Console requests strictly enforce a locally generated 48-hex `STUDIO_API_TOKEN` (Bearer token header or same-origin session cookie); local loopback (`127.0.0.1` / `localhost` / `[::1]`) Web Console access is passwordless by default via `STUDIO_ALLOW_LOOPBACK_WEB_NO_TOKEN=true` (with same-origin CSRF & DNS-rebinding guards, and can be set or hot-toggled to `false` at any time).

### Minimal Host Mounts
| Mount / Endpoint | Host Side | Container Side | Permission & Purpose |
| :--- | :--- | :--- | :--- |
| Persistent state | Named Docker volume `aivideo_studio_data` | `/data` | Read/write. Stores `studio.db` (SQLite), AES-256-GCM encrypted `secrets.enc`, rendered media, and local audio catalog cache. Preserved across image upgrades. |
| Asset inbox | `./inbox` | `/data/inbox` | **Read-only (`:ro`)**. Drop raw footage, reference videos, product photos, or audio clips here. Arbitrary host path access is disabled (`allow_local_paths: false`). |
| Deliverables | `./outputs` | `/data/outputs` | Read/write. Stores exported MP4s, subtitles, DaVinci `.otio` / Premiere `.xmeml` timelines, and `deliverable.zip` bundles. |
| Listening port | `${STUDIO_BIND_HOST:-127.0.0.1}:${STUDIO_PORT:-8790}` | `8790/tcp` | Local Web Console, REST API, and `/mcp`. |
| Host alias | `host-gateway` | `host.docker.internal` | Used only when you explicitly configure `HTTP_PROXY` / `HTTPS_PROXY` in `.env`. |

### What Stays Strictly Within Your Host Security Boundary
- **Compromised host OS**: If your host user account or root privileges are compromised, local malware can read Docker volumes or `.env`. Keep OS permissions on your install directory restricted to your user.
- **Exposing port `8790` to the public Internet**: Never expose port `8790` directly on an unfirewalled public IP or through third-party tunnels (`ngrok`, `trycloudflare`, etc.). For remote machines, use SSH port forwarding (`ssh -N -L 8790:127.0.0.1:8790 user@host`) or a private VPN.
- **Upstream BYOK vendor policies**: When you call cloud model APIs, requests go directly from your container to the official vendor endpoints you configure. Review each chosen provider's data-handling terms.

---

## 2. BYOK Direct API Calls & Honest Outbound Transparency

RibbonReel makes **zero** background uploads of your scripts, prompts, raw footage, rendered frames, or API keys. Every outbound network connection falls into one of three explicit categories:

1. **Your configured official BYOK vendor APIs** (only when you run a probe or generation job):
   - Direct HTTPS calls from your container to the endpoints you configure (e.g. Google Gemini / Vertex, OpenAI, fal.ai, ElevenLabs, MiniMax, Kling, DeepSeek, Alibaba DashScope, Volcengine, OpenRouter, or your own OpenAI-compatible gateway).
   - API keys are stored encrypted with **AES-256-GCM** inside `/data/secrets.enc`—never written in plaintext to `.env`, logs, or diagnostic bundles.
   - Paid external calls are reserved in a local idempotent `remote_jobs` ledger before submission; on crash or reconnect, RibbonReel polls existing jobs instead of double-submitting paid requests.
   - **Zero-cloud-API mode**: Raw-footage rough-cut editing (`whisper-cli` + `paper_edit` + FFmpeg + `.otio` export) works with zero model API calls.
2. **`https://ribbonreel.com`** (minimal license & update surface):
   - Sends only a hashed machine fingerprint, Ed25519 license activation/lease refresh payloads, and signed update manifest checks (`/v1/updates/manifest.json`).
   - Contains **zero** project names, scripts, prompts, media files, or vendor API keys.
   - Set `DO_NOT_TRACK=1` in `.env` to disable anonymous update check telemetry.
3. **Optional royalty-free audio lookup** (only when you invoke `hunt_audio`):
   - Queries Openverse / Wikimedia Commons for CC0 / PDM / CC-BY instrumental tracks and caches downloaded files locally under `/data/catalog/`.

---

## 3. JetBrains-Style Perpetual Fallback & Offline Graduation

RibbonReel's licensing model is designed so you **never lose access to your work or the software version you paid to own**:

- **Active 1-year license term (Pro License / Studio Pack)**:
  - The signed Ed25519 license envelope carries a rolling **30-day online refresh lease (`LeaseUntil`)** to prevent multi-machine key sharing during the active update year, plus a **14-day post-expiry grace window**.
  - Normal online use refreshes the signed envelope automatically in the background without sending any project data.
- **Permanent offline graduation after 1 year**:
  - Once your 1-year paid term legitimately completes on server time (`now >= ExpiresAt`), **one final online refresh graduates your license to a permanent offline Perpetual Fallback envelope with `LeaseUntil` omitted (`nil`)**.
  - Because `LeaseUntil` is permanently cleared on that graduated offline key, **no further license server check is ever required**—the licensed RibbonReel version continues running offline forever on that machine, even if `ribbonreel.com` were ever unreachable.
- **Zero project lock-in across all tiers**:
  - **Community ($0 forever)**: Includes unlimited completed standalone projects (1 active at a time + **24-hour** reopen undo window), full 5-station pipeline, 0-Key Whisper rough-cut, **basic single-track `.otio` export**, 6 starter templates, 2.5D motion comics, 1080p watermark-free export, all 16 MCP tools, and a 7-day no-card Pro trial.
  - **30-Day Pass ($19 one-time, no auto-renewal)**: Unlocks full Pro features (including multi-track `.otio` & Premiere `.xmeml`) for 30 days; upgrading stacks remaining days, and when the pass ends RibbonReel downgrades cleanly to Community while keeping all completed projects and watermark-free `deliverable.zip` exports readable forever.
  - **Pro License ($79 Founding / First 200 · regular $99)** & **Studio Pack 3 Seats ($199 Founding / First 200 · regular $249 · $66.3/seat, saves 16.0%)**: Own current version forever via Perpetual Fallback offline graduation + 1 year of updates + 14-day offline grace, with optional 50% renewal (**$49/yr** Pro · **$119/yr** Studio) and zero lock-in if unrenewed.

---

## 4. Line-by-Line Audit Checklist for `kit/`

Every deployment and helper script is distributed as readable plain text inside [`kit/`](./kit/). We recommend running manual `docker compose` first or auditing the scripts before running any one-line installer:

### 4.1 Audit `kit/docker-compose.yml`
Verify four invariants:
1. `image` defaults to `ghcr.io/ribbonreel/studio:latest` with no `privileged: true`, no `docker.sock` mount, and no `network_mode: host`.
2. `ports` binds `${STUDIO_BIND_HOST:-127.0.0.1}:${STUDIO_PORT:-8790}:8790` (localhost-only by default).
3. `volumes` mounts only `aivideo_data:/data`, `./inbox:/data/inbox:ro`, and `./outputs:/data/outputs`.
4. `environment` passes only `TZ`, `AIVIDEO_SECURITY__API_TOKEN`, `AIVIDEO_SECURITY__ALLOW_LOOPBACK_WEB_NO_TOKEN`, `AIVIDEO_SECURITY__DEFAULT_CURRENCY`, optional LAN/concurrency/proxy variables, and `DO_NOT_TRACK`.

### 4.2 Audit `kit/install.sh` & `kit/install.ps1`
1. **Verify ZIP checksum**: Download the kit archive and compare its SHA-256 against the digest published in [`https://ribbonreel.com/llms.txt`](https://ribbonreel.com/llms.txt):
   ```bash
   curl -fsSL https://ribbonreel.com/download/aivideo-studio-kit.zip -o aivideo-studio-kit.zip
   shasum -a 256 aivideo-studio-kit.zip
   ```
2. **Verify local write scope**: The installer creates only `inbox/`, `outputs/`, `.env`, and a workspace `.mcp.json` (`0600` user-only permissions, plus port-synced `t3.json` / `.claude/launch.json` / `.vscode/tasks.json` right-side browser launch configs) in the install folder, and registers `ai-video` MCP + `SKILL.md` strictly for AI clients already installed on your machine (T3 Code, Orca, Claude Code, Codex, Cursor, Windsurf, Antigravity, Gemini CLI, Cline, Trae). It never scans or exfiltrates existing credentials.
3. **Inspect before executing**:
   ```bash
   curl -fsSL https://ribbonreel.com/install.sh -o install.sh
   less install.sh
   bash install.sh --lang en
   ```

### 4.3 Credential & Sharing Hygiene
- Never commit `.env` to Git and never paste `STUDIO_API_TOKEN`, vendor API keys, or license keys into public issues, chats, or screenshots.
- Enter vendor API keys through the local Web Console (`http://127.0.0.1:8790`) or `setup_models` so they are encrypted directly into `/data/secrets.enc`.
- Share only read-only review links generated by the Web Console—never share URLs containing `STUDIO_API_TOKEN`.

---

## 5. Reporting Security Vulnerabilities

If you discover a security vulnerability, auth bypass, credential exposure, or supply-chain concern, **do not open a public GitHub issue**. Report it privately to:

- **Security Contact**: `support@ribbonreel.com`
- **Suggested Subject**: `[Security] <short summary>`

Please include:
1. Affected RibbonReel version (check `http://127.0.0.1:8790/api/v1/studio/capabilities`) and OS/architecture.
2. Minimal reproduction steps and impact assessment.
3. **Do not include** real API keys, active license keys, or private unredacted footage.

We acknowledge security reports within **3 business days** and publish transparent fix summaries in [`CHANGELOG.md`](./CHANGELOG.md) once a patched image is released.
