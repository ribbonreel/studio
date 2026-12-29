# RibbonReel Changelog

User-facing release notes for the **RibbonReel** Native Desktop App. Machine-readable latest manifest: [`https://ribbonreel.com/v1/updates/manifest.json`](https://ribbonreel.com/v1/updates/manifest.json).

Upgrade safely without losing projects, assets, or encrypted keys:

- Click **Check for Updates** from the RibbonReel Desktop App system tray (or install the latest desktop release from [ribbonreel.com](https://ribbonreel.com/)).
- Run `aivideo mcp-install` whenever you want to refresh MCP configs or `SKILL.md` across local AI clients.

---

## v1.0.93 (2026-12-29)

- **Zero-Key Project Directing Brief & Dry-Run Script Critique**: Added the read-only project MCP resource `studio://project/{id}/directing-brief` so AI clients running in 0-Key `client_direct` mode can pull duration-scaled pacing budgets, core creative tension, aspect-adjusted spoken clause targets, and active creator rules for any bound taste card without configuring a separate text-model API key. Extended `shot_manage(dry_run: true)` with deterministic opening-hook duration and spoken clause-length checks aligned to the bound taste card, and updated commercial prompt-preview errors to guide clients straight to the project directing brief.
- **Noise-Floor Audio Cut Guard & Smooth Location Ambience Crossfades**: Aligned cut-boundary ambience-cliff checks with the studio's `-55 dBFS` silence floor so quiet silence-to-noise-floor cuts no longer falsely block pre-compose delivery while true audible ambience/music cliffs remain caught, and added smooth crossfades extending up to 0.15 seconds on each side of the cut across abutting multi-location room-tone ambience beds.

## v1.0.92 (2026-12-29)

- **Sub-Pixel Smooth 2.5D Motion & Micro-Push**: Replaced even-integer frame scaling in local 2.5D motion rendering and timeline micro-push with sub-pixel perspective interpolation to eliminate frame jitter and vibration during playback, while preserving intentional locked-tripod static object shots without false frozen-frame rejections.
- **Clean Retimed BGM Endings & Accurate Shot Audio**: Background music now fades out smoothly within the finished video's duration without abrupt end-of-file truncation, and ambient sound descriptions no longer trigger unwanted whoosh effects at shot transitions.
- **Crisper Editorial Captions & Unified Overlay Safe-Zone Checks**: Upgraded silent/editorial caption legibility (stronger preset-inherited font weight, size, dark outline, and per-cue measured bright-background scrims) with clause-aware CJK wrapping, and unified actual graphic layer bounds across the compositor and subtitle collision checks.
- **Clearer Review Room Completion State & Asset Audit Summaries**: Cleared stale delivery step spinners and active AI-writing indicators immediately once master delivery finishes, and preserved candidate status and failure reasons inside compacted MCP asset-import summaries.

## v1.0.91 (2026-12-29)

- **Unified Global Creator Habits & 4-Stage Optional Rules**: Consolidated global, series, and per-project creator habits (aspect ratio, subtitles, speech/accent policy, BGM mode, voice cleanup, locked brand spellings, banned terms, and one-line creative habits) with full bilingual EN/ZH UI, one-click per-project isolation, strict fail-closed config reads, and single-round cache freshness sync.
- **Cross-Genre 63 Taste Cards & Lean Screenwriting Reference**: Upgraded all 63 built-in taste cards with structured viewer-outcome and review metadata plus first-class zero-twist (`min_twists_per_60s: 0`) support across 12 formats with no mandatory twist quota (including ASMR, documentaries, tutorials, and micro-films), eliminated free-text title/genre card guessing in favor of explicit structured selection, and added the `08-creative-brief-and-screenwriting.md` director reference.
- **90% Slimmer MCP Wire Payload & Google Gemini Desktop Onboarding**: Reduced MCP `tools/list` wire footprint by ~90% (under 64 KB total), added compact paginated image-brief resources with compiler warnings, and shipped a guided 4-step Local MCP & Skill setup flow for Google Gemini Desktop alongside improved Codex Desktop detection and OS-aware tray locale sync.
- **15s Presenter Capture, Lightbox Carousel & Multicam Animatic**: Added a two-step 15-second presenter video capture flow with ephemeral LAN mobile QR capture, prev/next keyboard carousel navigation in the image lightbox, and EditPlan-aware multicam cutaway pacing in animatics.
- **Stage-0/Stage-1 Shot Isolation & Reliability Hardening**: Hardened empty scene-plate lighting/prop isolation, single-subject headcount and reverse-angle anti-OTS isolation, session-correlated generation diagnostics, and desktop sidecar log retention.

## v1.0.90 (2026-12-25)

- **Trial/Community License Refresh & Browser One-Click Desktop Update**: Fixed license status refresh for active 7-day Pro Trial and Community devices (eliminating false `invalid_license_key` errors) and exposed one-click signed desktop self-update directly inside external browser console tabs whenever the native desktop tray runtime is connected.
- **AI Client-Native Orchestration & Live MCP Resources**: Added zero-disk-write live MCP resource catalogs (`studio://capabilities/active`, `studio://catalog/styles`, `studio://catalog/editing-craft`) and wave-concurrent asset imports (`include_preview: false`) that return non-blocking milestones mid-batch while enforcing stage-completion review gates (`N5`/`N6`), plus zero-copy original-path media imports (`storage_mode: "auto"`).
- **Visual Quality, Audio & Subtitle Hardening**: Prioritized rich visual media over plain text cards for picture-in-picture overlays, enforced licensed/CC0 BGM catalog & web discovery ahead of unrequested synthetic audio, decoupled zero-headcount voice-over narration from native video speech to prevent duplicate burned-in subtitles, enforced multi-frame visual audits on direct video renders, and deduplicated character close-up/frontal plate labels.
- **Transactional Storyboard Mutations**: Hardened dynamic shot insert, split, merge, reorder, and snapshot restore workflows with transactional sequence consistency, turn-index caption remapping, and safe partial recompile boundaries.
- **Desktop Runtime Diet & Idle Memory Suspension**: Switched bundled media tools to a lean pure-GPLv2 FFmpeg 9.1 build with on-demand Whisper alignment model downloads (over 120 MB smaller installer footprint), single-compressed embedded Web Console assets, splash-first startup, zero-wakeup idle SSE/queue standby, and automatic tray WebView memory suspension.

## v1.0.72 (2026-12-23)

- **Native Desktop Architecture Cleanup**: Retired legacy container deployment kits and shell installers in favor of the standalone native desktop runtime (`127.0.0.1:8790` + `aivideo mcp-install`), simplifying setup and eliminating container daemon requirements.
- **Commercial Runtime Hardening**: Hardened commercial builds with compile-time encrypted internal craft assets and stripped unauthenticated documentation/schema exposure from production distributions.

## v1.0.65 (2026-12-22)

- **RibbonReel Global Launch & Compliance Pages**: Launched `https://ribbonreel.com` with global English landing copy, USD licensing, Terms/Privacy/Refund policy pages, and machine-readable `/llms.txt`.
- **Universal BGM Taxonomy & Audio DSP Hardening**: Generalized BGM taxonomy matching, stopword-immune ranking, online audio hunter gating, and zero-dialogue audio mixing DSP fixes.

## v1.0.64 (2026-12-22)

- **Zero-Python Pure-Go Runtime**: Removed all residual Python helper scripts from the runtime, shipping a 100% pure-Go core (`CGO_ENABLED=0`) alongside standalone `ffmpeg`/`ffprobe`, `whisper-cli`, and `typst` for faster cold starts and cleaner security audits.
- **Unified `fal.ai` Video & Image Drivers**: Added first-class `fal.ai` video and image generation support for global BYOK workflows.

## v1.0.63 (2026-12-22)

- **Unified Post-Production & Two-Stage Compositor**: Expanded multi-track timeline editing, color grading filters, partial frame preview, SFX spotting, Typst info cards (key-point cards, quote cards, progress bars, end CTA cards), Web Console multi-track inspector, and DaVinci Resolve (`.otio`) / Premiere Pro (`.xmeml`) multi-track exports.
- **5-Layer Reverse-Shot Spatial Continuity Gate**: Enforced opposite-wall and camera-angle continuity checks across structured spatial briefs, asset import validation, preflight blocking, and side-by-side frame review to eliminate dialogue cut continuity errors.

## v1.0.60 (2026-12-22)

- **Interactive MCP Model Advisor & Workflow Guardrails**: Improved scenario-based model recommendations (filtering excluded models, cross-slot deduplication, `$0`-video-render 2.5D `motion_comic` recommendations), truthful budget estimates when no video slot is configured, and zero-shot project preflight blocking.
- **Seamless Console Links**: Added one-click authenticated links from MCP responses and adjustable storyboard card widths in the Web Console.

## v1.0.59 (2026-12-22)

- **Mobile LAN Review Console (PWA)**: Added opt-in LAN mobile QR pairing, 5-minute one-time pairing codes, read-only review links, and a mobile PWA review layout.

## v1.0.58 (2026-12-22)

- **Perpetual Fallback Offline Graduation & Anti-Abuse Hardening**: Standardized the 7-day free Pro trial (no credit card), rolling 30-day online refresh lease during the active 1-year term, 14-day post-expiry grace, and automatic graduation to a permanent offline Perpetual Fallback envelope (`LeaseUntil` omitted) once a 1-year license completes.

## v1.0.57 (2026-12-22)

- **Mandatory Visual Audit Gate**: Supports direct visual inspection by multimodal AI clients or a dedicated cloud VLM (with same-vendor API key reuse).
- **Delivery & Cross-Platform Ops**: Auto-export finished masters to `outputs/`, paginated review for >6-shot projects, adaptive thumbnail compression, and cross-platform diagnostics.

## v1.0.49 – v1.0.56 (2026-12-22)

- **Per-Shot Concurrent Isolation & Voice Audition**: Isolated single-shot QC retries during parallel renders, exposed `AIVIDEO_PIPELINE__*` concurrency knobs, and added character/narration voice auditioning in the Web Console.

## v1.0.21 – v1.0.48 (2026-12-21)

- **10 Verticals & 7 Locked Animation Styles**: Completed all 7 non-photorealistic style presets (`manju_2d_cel`, `anime_2d_jp`, `guoman_3d_cg`, `webtoon_manhwa`, `ink_wash_guofeng`, `clay_stopmotion`, `pixar_3d_stylized`) and 9:16 vertical safe zones across 11 global & regional platforms.
- **Zero-Key Raw-Footage Rough-Cut & NLE Export**: Shipped local Whisper `paper_edit` (silence/stumble removal, cold-open hook, eye-line punch-ins), pure real-footage zero-AI-watermark delivery, DaVinci Resolve (`.otio`) & Premiere Pro (`.xmeml`) export, `$0`-render `ab_hook_matrix`, 12-language `localize`, and 0-key CC0/CC-BY `hunt_audio`.

## v1.0.6 – v1.0.20 (2026-12-20)

- **Bundled Whisper & Reference Remake**: Shipped bundled `whisper-cli` + `ggml-base-q5_1.bin`, offline `reference_remake` decomposition & 4-dimension fidelity compare, `$0`-video-render 2.5D motion comics, and opt-out `DO_NOT_TRACK=1`.
