# 10 Video Verticals · One-Sentence Director Recipes

Copy-paste production prompts for **RibbonReel** across 10 core video workflows. Paste any prompt directly into your MCP-connected AI client (**Claude Code, Codex, Cursor, Windsurf, Antigravity, Gemini CLI, Cline, OpenCode**, etc.).

Each linked recipe file includes ready-to-use **English** and **Chinese** prompts.

---

## How to Use These Recipes

1. **Check the input type**:
   - **Text-only**: Replace the `[bracketed placeholders]` with your topic or script and send directly to your AI client.
   - **Text + local footage**: Drop raw footage (`.mp4/.mov/.mkv/.webm/.m4v`), reference clips, product photos, or custom audio into `./inbox/` in your RibbonReel install folder (mounted read-only at `/data/inbox/<filename>` inside the container), then send the prompt.
2. **Preview anchors & cost forecast before rendering video**: RibbonReel generates character/product plates and keyframes first and presents an upfront cost estimate (`billing_ledger`) before any paid video generation starts. Raw-footage rough cuts, 2.5D motion comics, A/B opening hooks, and 12-language localization incur **$0 video-rendering API cost**.
3. **Surgical single-shot fixes**: Every shot card in the local Web Console (`http://127.0.0.1:8790`) has a one-click copy reference so revising one line or framing rerenders only that single shot.

---

## Recipe Directory (By Vertical)

| Recipe File | Verticals Covered | Typical Input & Cost Profile |
| :--- | :--- | :--- |
| [01 — Comics & Multi-Style Animation](./01-manju-and-animation.md) | 1. AI Comics & Motion Comics<br>2. Multi-Style Animation (7 non-photorealistic presets) | Text-only; 2.5D `motion_comic` incurs **$0** video-render API cost |
| [02 — Live-Action Short Dramas & Series](./02-drama-and-series.md) | 3. AI Live-Action Short Dramas & Multi-Episode Series Workshop | Text-only; character/prop anchors, surgical single-shot rerender, shared series bible |
| [03 — Raw-Footage Rough-Cut & NLE Export](./03-raw-editing-and-nle.md) | 4. Talking-Head / Vlog Auto Rough-Cut<br>5. Beat-Snapped Montage & NLE Export | `./inbox/` local footage; **$0 cloud cost, 0 API key**, zero AI watermark on real footage, DaVinci `.otio` / Premiere `.xmeml` |
| [04 — Reference Remake, UGC & Localization](./04-remake-ecommerce-localization.md) | 6. 1:1 Reference Video Remake & Character Swap<br>7. E-Commerce Product UGC + A/B Hooks<br>8. 12-Language Localization | Reference clip / product photo / existing master; **$0** offline decompose, `$0` A/B hooks, `$0` video-rerender localization |
| [05 — Documentaries & Visual Essays](./05-documentary-and-explainer.md) | 9. Humanistic / Food / Field Documentaries<br>10. Explainers, Visual Essays & Commentary | Text or article draft; paced narration guard, 0-key CC0 instrumental BGM, Typst `corner_tag` & `lower_third` overlays |

> Want to contribute a recipe for another niche? See [`CONTRIBUTING.md`](../CONTRIBUTING.md).
