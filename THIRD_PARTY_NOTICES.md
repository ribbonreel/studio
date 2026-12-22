# Third-Party Software Notices

RibbonReel (AI Video Studio Commercial Edition) bundles or invokes the following open-source components. All copyrights belong to their respective owners.

| Component | License | Usage in Container |
| :--- | :--- | :--- |
| Go Standard Library & Runtime | BSD-3-Clause | Core studio server (`aivideo`) |
| `modernc.org/sqlite` | BSD-3-Clause | Pure-Go embedded SQLite storage (`CGO_ENABLED=0`) |
| `github.com/riverqueue/river` | MPL-2.0 | Durable job queue |
| `github.com/go-chi/chi/v5` | MIT | HTTP router |
| `github.com/danielgtaylor/huma/v2` | MIT | OpenAPI 3.1 REST layer |
| `github.com/modelcontextprotocol/go-sdk` | MIT | Streamable HTTP & stdio MCP server |
| `github.com/knadh/koanf/v2` | MIT | Strict configuration loader |
| `github.com/pressly/goose/v3` | MIT | SQLite schema migrations |
| `github.com/asticode/go-astisub` | MIT | Subtitle parsing/conversion (ASS/SRT) |
| `github.com/prometheus/client_golang` | Apache-2.0 | Metrics instrumentation |
| React, Vite, Tailwind CSS | MIT | Embedded Web Review Console (`web/dist`) |
| `typst` | Apache-2.0 | Cover & poster PDF/PNG rendering subprocess |
| `whisper.cpp` (`whisper-cli`) | MIT | Local speech alignment subprocess |
| OpenAI Whisper (`ggml-base-q5_1.bin`) | MIT | Bundled multilingual speech-alignment model (`/app/models/whisper`) |
| Google Noto CJK Fonts (`fonts-noto-cjk`) | SIL OFL 1.1 | CJK serif & sans-serif subtitle/cover typography |
| Debian `ffmpeg` / `ffprobe` | GPLv2+ / GPLv3+ | Standalone media subprocess (see `FFMPEG_GPL_NOTICE.md`) |
| Starter Audio Catalog (`/app/catalog`) | CC0 1.0 Public Domain | Procedurally synthesized starter BGM & SFX WAVs |

Full Go module dependency versions are recorded in `go.mod` and `go.sum`.
