# Contributing to RibbonReel

Welcome to the public **RibbonReel** companion repository (`https://github.com/ribbonreel/studio`)! This repository maintains the public MCP director skills ([`kit/SKILL.md`](./kit/SKILL.md)), 10-vertical director prompt recipes ([`recipes/`](./recipes/README.md)), MCP client integration guides, and public documentation.

---

## Ways to Contribute

1. **Director Prompt Recipes (`recipes/`)**
   - Add battle-tested one-sentence templates for new niches (SaaS product demos, podcast clips, talking-head explainers, e-commerce UGC, documentaries, stylized animation, etc.).
   - Keep formatting consistent: list input type (`inbox/` files or text-only), cost boundary (`$0` local vs. official BYOK API calls), copy-paste prompts with `[bracketed]` placeholders, and the public MCP tools involved.
   - **Do not submit** copyrighted third-party scripts, private personal footage, or unofficial third-party proxy endpoints.

2. **MCP Client & Skill Integrations**
   - Tested RibbonReel with a new MCP client or updated config schema (T3 Code, Orca, Claude Code, Codex, Cursor, Windsurf, Antigravity, Gemini CLI, Cline, OpenCode, Cherry Studio, etc.)? PRs updating documentation or [`kit/SKILL.md`](./kit/SKILL.md) are welcome.

3. **Actionable Bug Reports & Feature Requests**
   - Before filing a bug, confirm the RibbonReel Desktop App is running and `http://127.0.0.1:8790/health` responds `200 OK` (or run `aivideo doctor`).
   - Use our [Bug Report template](./.github/ISSUE_TEMPLATE/bug_report.yml) and include OS/architecture, RibbonReel version, AI client, and minimal reproduction steps.

4. **Documentation & Localization Improvements**
   - Clarifications, typo fixes, global BYOK model guides, and translations across [`README.md`](./README.md), [`README_ZH.md`](./README_ZH.md), and [`recipes/`](./recipes/README.md) are always welcome.

---

## Mandatory Privacy & Security Check Before Submitting

Before opening an issue, comment, or pull request, verify:

- **Zero real credentials**: Never include local `.env` files, `STUDIO_API_TOKEN`, vendor API keys (`sk-...`, `AIza...`, etc.), license keys (`AIVP-`/`AIVS-`), order receipts, or private keys.
- **Zero unredacted personal data**: Redact full local home directory paths (e.g. `/Users/<username>/...`), private footage, or confidential scripts.
- **Verify relative links**: Confirm every added or edited relative Markdown link resolves cleanly inside this repository.

---

## Channels

- **Public Companion Repository**: Recipes, docs, MCP client setup, public bug reports, and feature voting at [GitHub Issues](https://github.com/ribbonreel/studio/issues).
- **Security Disclosures, Orders, Licensing & Invoicing**: Do not post publicly—email `support@ribbonreel.com`.
