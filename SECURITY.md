# RibbonReel Security Policy & Local-First Threat Model

RibbonReel is built around a **local-first, zero-Python** native desktop architecture: your database, media pipeline, encrypted vendor API keys, and Web Review Console run strictly on your own computer. This document states the exact local runtime boundary, storage layout, network traffic, Perpetual Fallback offline-graduation mechanics, audit checklist, and vulnerability disclosure process.

---

## 1. Native Desktop Runtime & Local-First Boundary

### Zero-Python Pure-Go Native Sidecar
- The commercial desktop app bundles a single static Go sidecar (`CGO_ENABLED=0`) with the embedded Web Console alongside standalone OS subprocesses: `ffmpeg`/`ffprobe`, MIT `whisper-cli` (+ `ggml-base-q5_1.bin`), `typst`, and Noto fonts.
- **No Python runtime**, no `pip` packages, no InsightFace non-commercial models, no GPL Seed-VC runtime, no background container daemon, and no elevated root/administrator daemon are required.
- The desktop app and sidecar run strictly under your standard OS user account with user-scoped file permissions.

### Default Localhost-Only Binding & Mandatory Auth
- RibbonReel binds strictly to **`127.0.0.1:8790`** by default.
- LAN / mobile QR preview is **opt-in**: only reachable on your local Wi-Fi network when you explicitly enable LAN review inside the Studio console.
- Streamable HTTP MCP (`/mcp`), `/metrics`, and all LAN/remote Web Console requests strictly enforce a locally generated 48-hex `STUDIO_API_TOKEN` (Bearer token header or same-origin session cookie); local loopback (`127.0.0.1` / `localhost` / `[::1]`) Web Console access is passwordless by default via `STUDIO_ALLOW_LOOPBACK_WEB_NO_TOKEN=true` (with same-origin CSRF & DNS-rebinding guards, and can be set or hot-toggled to `false` at any time).

### Scoped Local Storage
| Resource / Endpoint | Location & Scope | Permission & Purpose |
| :--- | :--- | :--- |
| Persistent state | Local Studio app data dir | User-only read/write. Stores `studio.db` (SQLite), AES-256-GCM encrypted `secrets.enc`, rendered media, and local audio catalog cache. Preserved across desktop updates. |
| Local media & inbox | Direct local paths + optional `inbox/` | Native desktop supports zero-copy local media reads with a built-in sensitive-path guard (blocking `secrets.enc`, `.api_token`, `studio.db`, `.ssh/`, etc.), plus an optional `inbox/` staging directory for browser downloads or restricted (`allow_local_paths: false`) setups. |
| Deliverables | Workspace `outputs/` | Stores exported MP4s, subtitles, and `deliverable.zip` bundles. |
| Listening port | `127.0.0.1:8790` (default) | Local Web Console, REST API, and `/mcp`. |

### What Stays Strictly Within Your Host Security Boundary
- **Compromised host OS**: If your host user account or root privileges are compromised, local malware can read local app data files. Keep OS permissions on your Studio data directory restricted to your user.
- **Exposing port `8790` to the public Internet**: Never expose port `8790` directly on an unfirewalled public IP or through third-party tunnels (`ngrok`, `trycloudflare`, etc.). For remote machines, use SSH port forwarding (`ssh -N -L 8790:127.0.0.1:8790 user@host`) or a private VPN.
- **Upstream BYOK vendor policies**: When you call cloud model APIs, requests go directly from your machine to the official vendor endpoints you configure. Review each chosen provider's data-handling terms.

---

## 2. BYOK Direct API Calls & Honest Outbound Transparency

RibbonReel makes **zero** background uploads of your scripts, prompts, raw footage, rendered frames, or API keys. Every outbound network connection falls into one of three explicit categories:

1. **Your configured official BYOK vendor APIs** (only when you run a probe or generation job):
   - Direct HTTPS calls from your machine to the endpoints you configure (e.g. Google Gemini / Vertex, OpenAI, fal.ai, ElevenLabs, MiniMax, Kling, DeepSeek, Alibaba DashScope, Volcengine, OpenRouter, or your own OpenAI-compatible gateway).
   - API keys are stored encrypted with **AES-256-GCM** inside `secrets.enc`—never written in plaintext to logs or diagnostic bundles.
   - Paid external calls are reserved in a local idempotent `remote_jobs` ledger before submission; on crash or reconnect, RibbonReel polls existing jobs instead of double-submitting paid requests.
   - **Zero-cloud-API mode**: Raw-footage rough-cut editing (`whisper-cli` + `paper_edit` + multi-track `EditPlan` + FFmpeg) works with zero model API calls.
2. **`https://ribbonreel.com`** (minimal license & update surface):
   - Sends only a hashed machine fingerprint, Ed25519 license activation/lease refresh payloads, and signed update manifest checks (`/v1/updates/manifest.json`).
   - Contains **zero** project names, scripts, prompts, media files, or vendor API keys.
   - Set `DO_NOT_TRACK=1` to disable anonymous update check telemetry.
3. **Optional royalty-free audio lookup** (only when you invoke `hunt_audio`):
   - Queries Openverse / Wikimedia Commons for CC0 / PDM / CC-BY instrumental tracks and caches downloaded files locally under your Studio `catalog/` directory.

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
  - **Community ($0 forever)**: Includes unlimited completed standalone projects (1 active at a time + **24-hour** reopen undo window), full 5-station pipeline, 0-Key Whisper rough-cut, multi-track timeline & 540p fast preview, 6 starter templates, 2.5D motion comics, 1080p watermark-free export, all 16 MCP tools, and a 7-day no-card Pro trial.
  - **30-Day Pass ($19 one-time, no auto-renewal)**: Unlocks full Pro features (unlimited parallel projects, reopen anytime, and all 5 commercial accelerators) for 30 days; upgrading stacks remaining days, and when the pass ends RibbonReel downgrades cleanly to Community while keeping all completed projects and watermark-free `deliverable.zip` exports readable forever.
  - **Pro License ($79 Founding / First 200 · regular $99)** & **Studio Pack 3 Seats ($199 Founding / First 200 · regular $249 · $66.3/seat, saves 16.0%)**: Own current version forever via Perpetual Fallback offline graduation + 1 year of updates + 14-day offline grace, with optional 50% renewal (**$49/yr** Pro · **$119/yr** Studio) and zero lock-in if unrenewed.

---

## 4. Audit & Credential Hygiene Checklist

### 4.1 Audit MCP Skills & Client Wiring
1. Read [`kit/SKILL.md`](./kit/SKILL.md) and [`kit/skills/aivideo-browser-bridge/SKILL.md`](./kit/skills/aivideo-browser-bridge/SKILL.md) directly in this repository—both are plain Markdown files describing the 16 MCP tool contracts.
2. Verify `aivideo mcp-install` scope: it writes only the `ai-video` MCP endpoint (`http://127.0.0.1:8790/mcp`) and `SKILL.md` for AI clients already installed on your machine (T3 Code, Orca, Claude Code, Codex, Cursor, Windsurf, Antigravity, Gemini CLI, Cline, Trae). It never scans or exfiltrates existing credentials.

### 4.2 Credential & Sharing Hygiene
- Never commit local config files or paste `STUDIO_API_TOKEN`, vendor API keys, or license keys into public issues, chats, or screenshots.
- Enter vendor API keys through the local Web Console (`http://127.0.0.1:8790`) or `setup_models` so they are encrypted directly into `secrets.enc`.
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

We acknowledge security reports within **3 business days** and publish transparent fix summaries in [`CHANGELOG.md`](./CHANGELOG.md) once a patched release is shipped.
