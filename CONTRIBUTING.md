# Contributing to RibbonReel

Welcome to the public **RibbonReel** companion repository (`https://github.com/ribbonreel/studio`)! This repository maintains the auditable install & operations kit ([`kit/`](./kit/)), 10-vertical director prompt recipes ([`recipes/`](./recipes/README.md)), MCP client integration guides, and public documentation.

---

## Ways to Contribute

1. **Director Prompt Recipes (`recipes/`)**
   - Add battle-tested one-sentence templates for new niches (SaaS product demos, podcast clips, talking-head explainers, e-commerce UGC, documentaries, stylized animation, etc.).
   - Keep formatting consistent: list input type (`./inbox/` files or text-only), cost boundary (`$0` local vs. official BYOK API calls), copy-paste prompts with `[bracketed]` placeholders, and the public MCP tools involved.
   - **Do not submit** copyrighted third-party scripts, private personal footage, or unofficial third-party proxy endpoints.

2. **MCP Client & Skill Integrations**
   - Tested RibbonReel with a new MCP client or updated config schema (Claude Code, Codex, Cursor, Windsurf, Antigravity, Gemini CLI, Cline, OpenCode, Cherry Studio, etc.)? PRs updating documentation or minimal `kit/` wiring are welcome.
   - For behavior changes to `kit/` install or doctor scripts, open an issue first or include a concise test summary in your PR.

3. **Actionable Bug Reports & Feature Requests**
   - Before filing a bug, run `bash doctor.sh --lang en` (Windows: `.\doctor.ps1 -Lang en`) in your install directory to verify Docker and container health.
   - Use our [Bug Report template](./.github/ISSUE_TEMPLATE/bug_report.yml) and include OS/architecture, RibbonReel version, AI client, and minimal reproduction steps.

4. **Documentation & Localization Improvements**
   - Clarifications, typo fixes, global BYOK model guides, and translations across [`README.md`](./README.md), [`README_ZH.md`](./README_ZH.md), and [`recipes/`](./recipes/README.md) are always welcome.

---

## Mandatory Privacy & Security Check Before Submitting

Before opening an issue, comment, or pull request, verify:

- **Zero real credentials**: Never include `.env`, `STUDIO_API_TOKEN`, vendor API keys (`sk-...`, `AIza...`, etc.), license keys (`AIVP-`/`AIVS-`), order receipts, or private keys.
- **Zero unredacted personal data**: Redact full local home directory paths (e.g. `/Users/<username>/...`), private footage, or confidential scripts.
- **Syntax-check shell scripts**: Run `bash -n <script>.sh` after editing any shell script.
- **Verify relative links**: Confirm every added or edited relative Markdown link resolves cleanly inside this repository.

---

## Channels

- **Public Companion Repository**: Recipes, docs, MCP client setup, public bug reports, and feature voting at [GitHub Issues](https://github.com/ribbonreel/studio/issues).
- **Security Disclosures, Orders, Licensing & Invoicing**: Do not post publicly—email `support@ribbonreel.com`.
