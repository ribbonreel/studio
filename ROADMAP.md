# RibbonReel Public Roadmap

This roadmap tracks shipped milestones, near-term engineering priorities, and firm product boundaries for **RibbonReel** (`https://ribbonreel.com`). We prioritize real production bottlenecks over flashy demos.

---

## Shipped Milestones (`v1.0.x`)

- **Zero-Python Pure-Go Single Container (`v1.0.64+`)**: Static `CGO_ENABLED=0` Go binary + embedded Web Console + bundled `whisper-cli` (`ggml-base-q5_1.bin`), standalone `ffmpeg`/`ffprobe`, Typst, and Noto fonts (`linux/amd64`, `linux/arm64`). Runs smoothly on an 8 GB laptop with zero local GPU.
- **Local-First Security & 16 Native MCP Tools**: Default `127.0.0.1:8790` localhost binding, mandatory 48-hex `STUDIO_API_TOKEN`, read-only `./inbox:ro`, AES-256-GCM encrypted `/data/secrets.enc`, idempotent `remote_jobs` billing ledger, and 16 Streamable HTTP MCP tools.
- **10 Production Verticals & 7 Locked Animation Styles**: Covers `$0`-video-render 2.5D motion comics, 7 non-photorealistic animation presets, live-action short dramas & multi-episode series workshop, zero-key raw-footage rough cuts, beat-snapped montages, 1:1 reference remakes, e-commerce UGC ads with `$0` A/B opening hooks, 12-language localization, documentaries, and visual essays.
- **Zero-Key Raw-Footage Rough-Cut & NLE Handoff**: Local Whisper word-level transcript, `paper_edit` silence/stumble removal, eye-line punch-ins, CC0/CC-BY `hunt_audio`, zero AI watermark on pure real footage, and DaVinci Resolve (`.otio`) / Premiere Pro (`.xmeml`) project exports.
- **Visual & Spatial Continuity Gates**: Multimodal AI client vision review or dedicated cloud VLM audit, cross-shot character/prop continuity tracking, reverse-shot spatial wall guards, and 11-platform subtitle safe zones.
- **Cross-Platform Kit & Perpetual Fallback Licensing**: Auditable `docker compose` kit, macOS/Linux/Windows installers with auto-registration for Claude Code, Codex, Cursor, **Windsurf**, Antigravity, Gemini CLI, and Trae, `doctor.sh --fix`, and JetBrains-style Perpetual Fallback offline graduation.

---

## Up Next (In Progress & Planned)

Priorities adapt continuously based on GitHub Issue votes (`👍`) and real creator workflows (see [`CHANGELOG.md`](./CHANGELOG.md) for shipped releases):

### 1. Global BYOK Model Ecosystem
- First-class global provider integrations (`fal.ai` unified video & image, OpenAI TTS, ElevenLabs TTS, OpenRouter, Google Gemini / Vertex Veo) with ready-to-use 1-to-2-key USD presets and transparent per-shot cost forecasting.

### 2. English-First Web Console, Subtitles & Multi-Language Polish
- Word-boundary Latin subtitle wrapping, cross-platform system font fallback, automatic USD/CNY currency detection, and bilingual starter templates + zero-key interactive demo projects out of the box.

### 3. Deeper NLE Interoperability
- Higher fidelity multi-track audio, transitions, markers, and styled subtitle round-tripping for DaVinci Resolve (`.otio`) and Adobe Premiere Pro (`.xmeml`) across mixed frame rates and multi-cam footage.

### 4. MCP Ecosystem & Community Recipes
- Official MCP Registry (`com.ribbonreel/studio`), `mcp.film`, Smithery, Glama, and `mcp.so` directory listings, plus expanding [`recipes/`](./recipes/README.md) with community-contributed workflows.

### 5. Reproducible Public Benchmarks & Showcase Reels
- Publish verifiable end-to-end sample packs across all 10 verticals showing character/prop anchors, preflight cost estimates, and delivered masters side by side.

---

## Firm Product Boundaries (What We Will Not Do)

- **No cloud credit markups**: Always BYOK direct to official vendor APIs—zero token/video credit reselling.
- **No mandatory local GPU**: Keep full usability on standard 8 GB laptops.
- **No subscription project lock-in**: Completed projects, assets, and watermark-free `deliverable.zip` exports stay permanently yours; 1-year licenses graduate to permanent offline Perpetual Fallback keys.
- **No CAPTCHA bypass or platform-abuse automation**: Browser assistance stops strictly at saving drafts and hands off any human verification directly to the user.

---

## Vote or Request a Feature

1. Search existing [GitHub Issues](https://github.com/ribbonreel/studio/issues) first.
2. Add a **👍 (Thumbs Up)** and comment with your use case (target platform, video length, AI client, and model providers).
3. Open **New Issue → Feature Request** if it is not tracked yet. For licensing, commercial invoicing, or partnerships, email `support@ribbonreel.com`.
