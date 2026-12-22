# FFmpeg GPLv2 / GPLv3 Compliance Notice (GPLv2 §3)

This container image includes a **standalone, unmodified Debian `ffmpeg` / `ffprobe` binary** invoked strictly as an external operating-system subprocess by `aivideo`. The `aivideo` Go binary is **not** linked (statically or dynamically) against `libavcodec`, `libavformat`, `libavfilter`, or any other FFmpeg library.

## 1. Installed Binary Version & Build Configuration

Exact version output and `./configure` build flags of the FFmpeg binary shipped in this image are recorded at build time in:

- `/licenses/ffmpeg/VERSION.txt`
- `/licenses/ffmpeg/BUILD_FLAGS.txt`

## 2. License Terms

FFmpeg is free software distributed under the GNU General Public License (GPL) version 2 or later (or LGPLv2.1+ depending on enabled external libraries). A copy of the Debian copyright and GPL license texts is installed inside the container at `/usr/share/doc/ffmpeg/copyright` and `/usr/share/common-licenses/GPL-2` / `/usr/share/common-licenses/GPL-3`.

## 3. Written Offer for Corresponding Source Code (GPLv2 §3(b))

In compliance with Section 3(b) of the GNU General Public License version 2 (and Section 6(b) of GPLv3), we hereby offer to provide any third party, for a charge no more than our cost of physically performing source distribution, a complete machine-readable copy of the corresponding source code of the Debian `ffmpeg` package shipped in this container image.

- **Validity**: This written offer is valid for at least **three (3) years** from the date of distribution of this container image.
- **How to request**: Open an issue at `https://github.com/ribbonreel/studio/issues` or email `support@ribbonreel.com` (see `https://ribbonreel.com`) referencing the image tag and the contents of `/licenses/ffmpeg/VERSION.txt`.
- **Upstream Debian Source Mirror**: Exact Debian Bookworm source packages for `ffmpeg` are also publicly archived at `https://snapshot.debian.org/package/ffmpeg/` and `https://sources.debian.org/src/ffmpeg/`.

## 4. Explicitly Excluded Non-Commercial / Copyleft Components

To maintain a clean commercial distribution boundary, this commercial image **strictly excludes**:

- **InsightFace SCRFD / Buffalo_L models** (non-commercial research license) — omitted; no `facelock_cli.py` or ONNX face models are shipped.
- **Seed-VC (`Plachtaa/seed-vc`)** (GPLv3 Python runtime) — omitted; no `seedvc_cli.py` is shipped.
- **macOS Apple Silicon MLX Foley** — omitted; Linux commercial runtime uses standard FFmpeg audio mixing and local CC0 catalogs.
