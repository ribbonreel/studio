# FFmpeg GPLv2 / GPLv3 Compliance Notice (GPLv2 §3)

RibbonReel (影轴) native Desktop installers for **macOS / Windows** include a **standalone, unmodified `ffmpeg` / `ffprobe` binary** invoked strictly as an external operating-system subprocess by `aivideo`. Neither the `aivideo` Go binary nor the Tauri desktop shell is linked (statically or dynamically) against `libavcodec`, `libavformat`, `libavfilter`, or any other FFmpeg library.

## 1. Installed Binary Version & Build Configuration

Exact version output and `./configure` build flags of the FFmpeg binary shipped in each desktop installer are recorded at build time in:

- **Desktop installers (macOS `.dmg`/`.app` & Windows `.exe`/`.msi`)**:
  - macOS: `RibbonReel.app/Contents/Resources/licenses/ffmpeg/VERSION.txt` & `BUILD_FLAGS.txt`
  - Windows: `<InstallDir>\licenses\ffmpeg\VERSION.txt` & `BUILD_FLAGS.txt` (or `<InstallDir>\resources\licenses\ffmpeg\`)

## 2. License Terms

FFmpeg is free software distributed under the GNU General Public License (GPL) version 2 or later (or LGPLv2.1+ depending on enabled external libraries).

- In Desktop builds, this notice and `THIRD_PARTY_NOTICES.md` are bundled inside `resources/licenses/`, and the corresponding upstream license text accompanies the archived FFmpeg source tarball.

## 3. Corresponding Source Code Archival & Written Offer (GPLv2 §3(a)/(b))

In compliance with Section 3 of the GNU General Public License version 2 (and Section 6 of GPLv3):

- **Desktop Release Source Archive (GPLv2 §3(a))**: Every macOS (`arm64` / `x86_64`) and Windows (`x86_64`) desktop release built via `.github/workflows/desktop-release.yml` archives the exact matching upstream FFmpeg source tarball (`ffmpeg-<version>.tar.xz`, signature `.asc`, `SHA256SUMS.txt`, `VERSION.txt`, and `BUILD_FLAGS.txt`) alongside the release installers so complete corresponding source code is distributed from the same release channel.
- **Written Offer (GPLv2 §3(b))**: We additionally offer to provide any third party, for a charge no more than our cost of physically performing source distribution, a complete machine-readable copy of the corresponding source code of the `ffmpeg` binary shipped in any Desktop installer.
  - **Validity**: Valid for at least **three (3) years** from the date of distribution of the corresponding release.
  - **How to request**: Open an issue at `https://github.com/ribbonreel/studio/issues` or email `support@ribbonreel.com` (see `https://ribbonreel.com`) referencing the release tag/version and the contents of `VERSION.txt`.
  - **Upstream Source Mirrors**:
    - Upstream FFmpeg release tarballs: `https://ffmpeg.org/releases/`

## 4. Explicitly Excluded Non-Commercial / Copyleft Components

To maintain a clean commercial distribution boundary, all commercial Desktop distributions **strictly exclude**:

- **InsightFace SCRFD / Buffalo_L models** (non-commercial research license) — omitted; no `facelock_cli.py` or ONNX face models are shipped.
- **Seed-VC (`Plachtaa/seed-vc`)** (GPLv3 Python runtime) — omitted; no `seedvc_cli.py` is shipped.
- **macOS Apple Silicon MLX Foley** — omitted; commercial runtimes use standard FFmpeg audio mixing and local CC0 catalogs.
