#!/usr/bin/env bash
# RibbonReel / AI Video Studio — Idempotent Installer (macOS / Linux)
#
#   Local folder:  bash install.sh [--lang en|zh] [--lan]
#   Global (EN):   curl -fsSL https://ribbonreel.com/install.sh | bash -s -- --lang en
#   China  (ZH):   curl -fsSL https://aivideo.dorapush.com/install.sh | bash -s -- --lang zh
#
# Steps: locate/download kit -> verify/start Docker -> generate or reuse STUDIO_API_TOKEN ->
#        docker compose up -> wire MCP + SKILL.md for installed AI clients -> print Web URL.
set -euo pipefail

export PATH="${PATH}:/opt/homebrew/bin:/usr/local/bin:/Applications/Docker.app/Contents/Resources/bin:/Applications/OrbStack.app/Contents/MacOS/xbin:${HOME}/.docker/bin:${HOME}/.orbstack/bin"

REQ_LANG="${STUDIO_LANG:-${AIVIDEO_LANG:-}}"
ENABLE_LAN=0

while [ $# -gt 0 ]; do
  case "$1" in
    --lang) REQ_LANG="${2:-}"; shift 2 ;;
    --lang=*) REQ_LANG="${1#--lang=}"; shift ;;
    --lan) ENABLE_LAN=1; shift ;;
    -h|--help)
      echo "Usage: bash install.sh [--lang en|zh] [--lan]"
      echo "  --lang en|zh   Force English (GHCR + USD) or Chinese (CNB mirror + Asia/Shanghai)"
      echo "  --lan          Set STUDIO_BIND_HOST=0.0.0.0 for LAN / mobile QR preview (default: 127.0.0.1)"
      exit 0
      ;;
    *) echo "[FAIL] Unknown option: $1 (supported: --lang en|zh, --lan, --help)" >&2; exit 2 ;;
  esac
done

detect_lang() {
  local raw="${REQ_LANG}"
  if [ -z "${raw}" ]; then
    raw="${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}"
    if { [ -z "${raw}" ] || [ "${raw}" = "C" ] || [ "${raw}" = "POSIX" ] || [ "${raw}" = "C.UTF-8" ]; } \
      && [ "$(uname -s)" = "Darwin" ] && command -v defaults >/dev/null 2>&1; then
      raw="$(defaults read -g AppleLocale 2>/dev/null || true)"
    fi
  fi
  case "$(printf '%s' "${raw}" | tr '[:upper:]' '[:lower:]')" in
    zh*) echo "zh" ;;
    *) echo "en" ;;
  esac
}

LANG_MODE="$(detect_lang)"
EXPLICIT_LANG=0
[ -n "${REQ_LANG}" ] && EXPLICIT_LANG=1

if [ "${LANG_MODE}" = "zh" ]; then
  KIT_URL="${AIVIDEO_KIT_URL:-https://aivideo.dorapush.com/download/aivideo-studio-kit.zip}"
  DEFAULT_IMAGE="docker.cnb.cool/aivideo-studio-cn/studio/aivideo-studio:latest"
  DEFAULT_TZ="Asia/Shanghai"
else
  KIT_URL="${AIVIDEO_KIT_URL:-https://ribbonreel.com/download/aivideo-studio-kit.zip}"
  DEFAULT_IMAGE="ghcr.io/ribbonreel/studio:latest"
  DEFAULT_TZ="UTC"
fi

TARGET_DIR="${AIVIDEO_HOME:-$HOME/aivideo-studio}"
PLACEHOLDER="replace-with-random-48-hex-token"
NO_OPEN="${STUDIO_NO_OPEN:-0}"
for arg in "$@"; do
  case "${arg}" in
    --no-open) NO_OPEN=1 ;;
  esac
done

msg() { if [ "${LANG_MODE}" = "zh" ]; then printf '%s' "$2"; else printf '%s' "$1"; fi; }
log() { printf '== %s\n' "$*"; }
die() { printf '[FAIL] %s\n' "$*" >&2; exit 1; }

set_env_var() {
  local key="$1" val="$2"
  if grep -qE "^${key}=" .env; then
    sed -i.bak "s|^${key}=.*|${key}=${val}|" .env && rm -f .env.bak
  else
    printf '\n%s=%s\n' "${key}" "${val}" >> .env
  fi
}

get_env_var() {
  grep -E "^${1}=" .env | head -n1 | cut -d= -f2- | tr -d '\r' || true
}

# ---------- 0. Locate or download kit ----------
SRC_DIR=""
if [ -n "${BASH_SOURCE[0]:-}" ] && [ -f "${BASH_SOURCE[0]}" ]; then
  SRC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
fi
if [ -n "${SRC_DIR}" ] && [ -f "${SRC_DIR}/docker-compose.yml" ]; then
  TARGET_DIR="${SRC_DIR}"
  log "$(msg "[0] Using local install directory ${TARGET_DIR}" "[0] 使用当前安装目录 ${TARGET_DIR}")"
else
  log "$(msg "[0] Downloading install kit to ${TARGET_DIR}" "[0] 下载安装包到 ${TARGET_DIR}")"
  command -v curl >/dev/null 2>&1 || die "$(msg "Missing curl" "缺少 curl")"
  command -v unzip >/dev/null 2>&1 || die "$(msg "Missing unzip" "缺少 unzip")"
  TMP_ZIP="$(mktemp -t aivideo-kit.XXXXXX)"
  trap 'rm -f "${TMP_ZIP}"' EXIT
  curl -fsSL "${KIT_URL}" -o "${TMP_ZIP}" || die "$(msg "Download failed: ${KIT_URL}" "下载失败: ${KIT_URL}")"
  mkdir -p "${TARGET_DIR}"
  # Kit archive excludes .env so re-running never overwrites existing .env / inbox / outputs.
  unzip -qo "${TMP_ZIP}" -d "${TARGET_DIR}"
fi
cd "${TARGET_DIR}"
mkdir -p inbox outputs
FRESH_ENV=0
if [ ! -f .env ]; then
  cp .env.example .env
  FRESH_ENV=1
fi

# Apply locale-appropriate defaults on fresh .env or explicit --lang.
if [ "${FRESH_ENV}" -eq 1 ] || [ "${EXPLICIT_LANG}" -eq 1 ]; then
  set_env_var "STUDIO_IMAGE" "${DEFAULT_IMAGE}"
  set_env_var "TZ" "${DEFAULT_TZ}"
  if [ "${LANG_MODE}" = "en" ]; then
    set_env_var "AIVIDEO_SECURITY__DEFAULT_CURRENCY" "USD"
  elif [ "${EXPLICIT_LANG}" -eq 1 ]; then
    set_env_var "AIVIDEO_SECURITY__DEFAULT_CURRENCY" "CNY"
  fi
elif [ "${LANG_MODE}" = "en" ]; then
  CUR_CURRENCY="$(get_env_var AIVIDEO_SECURITY__DEFAULT_CURRENCY)"
  [ -z "${CUR_CURRENCY}" ] && set_env_var "AIVIDEO_SECURITY__DEFAULT_CURRENCY" "USD"
fi
if [ "${ENABLE_LAN}" -eq 1 ]; then
  set_env_var "STUDIO_BIND_HOST" "0.0.0.0"
fi

# ---------- 1. Docker ----------
log "$(msg "[1] Checking and starting Docker" "[1] 探测并拉起 Docker")"
if ! command -v docker >/dev/null 2>&1; then
  if [ "$(uname -s)" = "Darwin" ] && command -v brew >/dev/null 2>&1; then
    brew install --cask docker
  else
    die "$(msg \
      "Docker not found. Install Docker Desktop (https://www.docker.com/products/docker-desktop/) and re-run this script." \
      "未检测到 Docker，请先安装 Docker Desktop: https://www.docker.com/products/docker-desktop/ 后重跑本脚本")"
  fi
fi
if ! docker info >/dev/null 2>&1; then
  if [ "$(uname -s)" = "Darwin" ]; then
    open -a Docker 2>/dev/null || open -a OrbStack 2>/dev/null || true
  fi
  for i in $(seq 1 30); do
    docker info >/dev/null 2>&1 && break
    echo "  $(msg "Waiting for Docker (${i}/30)..." "等待 Docker 就绪 (${i}/30)...")"
    sleep 3
  done
  docker info >/dev/null 2>&1 || die "$(msg \
    "Docker did not become ready within 90s. Open Docker Desktop to complete first-time setup and re-run." \
    "Docker 90 秒内未就绪：请手动打开 Docker Desktop 完成首次初始化后重跑本脚本")"
fi
echo "[OK] DOCKER_READY"

# ---------- 2. Token (reuse existing token so connected MCP clients never break) ----------
log "$(msg "[2] Initializing STUDIO_API_TOKEN" "[2] 初始化 STUDIO_API_TOKEN")"
TOKEN="$(get_env_var STUDIO_API_TOKEN)"
if [ -z "${TOKEN}" ] || [ "${TOKEN}" = "${PLACEHOLDER}" ]; then
  TOKEN="$(openssl rand -hex 24)"
  set_env_var "STUDIO_API_TOKEN" "${TOKEN}"
  echo "[OK] $(msg "Generated new 48-hex random token" "已生成新的 48 位随机 Token")"
else
  echo "[OK] $(msg "Reusing existing token from .env" "复用 .env 中已有 Token")"
fi
PORT="$(get_env_var STUDIO_PORT)"
PORT="${PORT:-8790}"
BIND_HOST="$(get_env_var STUDIO_BIND_HOST)"
BIND_HOST="${BIND_HOST:-127.0.0.1}"

LAN_IP="$(ipconfig getifaddr en0 2>/dev/null || ipconfig getifaddr en1 2>/dev/null || hostname -I 2>/dev/null | awk '{print $1}' || true)"
CUR_LAN="$(get_env_var STUDIO_LAN_HOST)"
if [ -z "${CUR_LAN}" ] && [ -n "${LAN_IP}" ]; then
  set_env_var "STUDIO_LAN_HOST" "${LAN_IP}"
  echo "[OK] $(msg "Detected host LAN IP (for opt-in mobile QR review): ${LAN_IP}" "已探测本机局域网 IP（手机扫码用）: ${LAN_IP}")"
fi

# ---------- 3. Pull image & wait for health ----------
ACTIVE_IMAGE="$(get_env_var STUDIO_IMAGE)"
ACTIVE_IMAGE="${ACTIVE_IMAGE:-${DEFAULT_IMAGE}}"
log "$(msg "[3] Pulling ${ACTIVE_IMAGE} and starting studio" "[3] 拉取镜像 ${ACTIVE_IMAGE} 并启动 Web 审片台")"
docker compose pull
docker compose up -d
READY=0
for _ in $(seq 1 30); do
  if curl -fsS "http://127.0.0.1:${PORT}/health" >/dev/null 2>&1; then READY=1; break; fi
  sleep 2
done
[ "${READY}" -eq 1 ] || die "$(msg \
  "Container was not ready within 60s. Check: docker compose logs --tail=50" \
  "容器 60 秒内未就绪，请运行 docker compose logs --tail=50 查看")"
bash doctor.sh --lang "${LANG_MODE}" || true

# ---------- 4. Register MCP + install SKILL.md (only for clients already present) ----------
log "$(msg "[4] Wiring local AI clients (MCP + SKILL.md)" "[4] 接入本机 AI 客户端")"
MCP_URL="http://127.0.0.1:${PORT}/mcp"
if command -v python3 >/dev/null 2>&1; then
STUDIO_TOKEN="${TOKEN}" MCP_URL="${MCP_URL}" KIT_DIR="${TARGET_DIR}" python3 - <<'PY'
import json, os, shutil

token, url, kit = os.environ["STUDIO_TOKEN"], os.environ["MCP_URL"], os.environ["KIT_DIR"]
home = os.path.expanduser("~")

def upsert(path, url_key, extra=None):
    data = {}
    if os.path.isfile(path):
        try:
            with open(path, encoding="utf-8") as f:
                data = json.load(f)
        except Exception:
            shutil.copy2(path, path + ".bak")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    entry = {url_key: url, "headers": {"Authorization": "Bearer " + token}}
    if extra:
        entry.update(extra)
    data.setdefault("mcpServers", {})["ai-video"] = entry
    with open(path, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=2, ensure_ascii=False)
        f.write("\n")
    print("[OK] MCP ->", path)

if os.path.isdir(os.path.join(home, ".gemini")):
    upsert(os.path.join(home, ".gemini", "config", "mcp_config.json"), "url")             # Antigravity
    upsert(os.path.join(home, ".gemini", "settings.json"), "httpUrl", {"trust": True})    # Gemini CLI
if os.path.isdir(os.path.join(home, ".qwen")):
    upsert(os.path.join(home, ".qwen", "settings.json"), "httpUrl", {"trust": True})      # Qwen Code
if os.path.isdir(os.path.join(home, ".codebuddy")):
    upsert(os.path.join(home, ".codebuddy", ".mcp.json"), "url", {"type": "http"})        # WorkBuddy / CodeBuddy
if os.path.isdir(os.path.join(home, ".workbuddy")):
    upsert(os.path.join(home, ".workbuddy", ".mcp.json"), "url", {"type": "http"})        # WorkBuddy
if os.path.isdir(os.path.join(home, ".cursor")):
    upsert(os.path.join(home, ".cursor", "mcp.json"), "url")                              # Cursor
if os.path.isdir(os.path.join(home, ".codeium", "windsurf")):
    upsert(os.path.join(home, ".codeium", "windsurf", "mcp_config.json"), "serverUrl")    # Windsurf
if os.path.isdir(os.path.join(home, ".trae")):
    upsert(os.path.join(home, ".trae", "mcp.json"), "url")                                # Trae

skills = {"aivideo-director": "SKILL.md",
          "aivideo-browser-bridge": os.path.join("skills", "aivideo-browser-bridge", "SKILL.md")}
roots = [os.path.join(home, d, "skills") for d in
         (".gemini", os.path.join(".gemini", "config"), ".qwen", ".codebuddy", ".workbuddy",
          ".claude", ".codex", ".cursor", ".trae", ".agents")
         if os.path.isdir(os.path.join(home, d.split(os.sep)[0]))]
if os.path.isdir(os.path.join(home, ".codeium", "windsurf")):
    roots.append(os.path.join(home, ".codeium", "windsurf", "skills"))
for root in roots:
    for name, rel in skills.items():
        src = os.path.join(kit, rel)
        if os.path.isfile(src):
            os.makedirs(os.path.join(root, name), exist_ok=True)
            shutil.copy2(src, os.path.join(root, name, "SKILL.md"))
    print("[OK] Skill ->", root)
PY
else
  echo "[WARN] $(msg \
    "python3 not found; skipping JSON MCP config writes. Add manually: ${MCP_URL} (Header: Authorization: Bearer ${TOKEN})" \
    "未检测到 python3，跳过 JSON 类客户端自动写入；请手动添加 MCP URL: ${MCP_URL} (Header: Authorization: Bearer ${TOKEN})")"
fi

# Official CLI registration for Claude Code / Codex / CodeBuddy / Qwen (idempotent remove+add).
if command -v claude >/dev/null 2>&1; then
  claude mcp remove --scope user ai-video >/dev/null 2>&1 || true
  claude mcp add --scope user --transport http ai-video "${MCP_URL}" \
    --header "Authorization: Bearer ${TOKEN}" >/dev/null 2>&1 && echo "[OK] MCP -> Claude Code" || true
fi
if command -v codex >/dev/null 2>&1; then
  codex mcp remove ai-video >/dev/null 2>&1 || true
  codex mcp add ai-video --url "${MCP_URL}" --bearer-token-env-var STUDIO_API_TOKEN >/dev/null 2>&1 \
    && echo "[OK] MCP -> Codex ($(msg "set in shell: export STUDIO_API_TOKEN=${TOKEN}" "需在 shell 配置里 export STUDIO_API_TOKEN=${TOKEN}"))" || true
fi
if command -v codebuddy >/dev/null 2>&1; then
  codebuddy mcp remove --scope user ai-video >/dev/null 2>&1 || true
  codebuddy mcp add --scope user --transport http ai-video "${MCP_URL}" \
    --header "Authorization: Bearer ${TOKEN}" >/dev/null 2>&1 && echo "[OK] MCP -> WorkBuddy / CodeBuddy" || true
fi
if command -v qwen >/dev/null 2>&1; then
  qwen mcp remove --scope user ai-video >/dev/null 2>&1 || true
  qwen mcp add --scope user --transport http ai-video "${MCP_URL}" \
    --header "Authorization: Bearer ${TOKEN}" >/dev/null 2>&1 && echo "[OK] MCP -> Qwen Code" || true
fi

# ---------- 5. Done ----------
if [ -d "${HOME}/Library/Application Support/com.google.GeminiMacOS" ]; then
  echo
  echo "[$(msg "Tip" "提示")] $(msg \
    "Detected Gemini Mac app (Skill installed; paste local MCP once inside the app):" \
    "检测到 Gemini Mac 桌面客户端（Skill 已自动安装，本地 MCP 需在应用内粘贴添加一次）：")"
  echo "  Name  : ai-video"
  echo "  URL   : ${MCP_URL}"
  echo "  Header: Authorization: Bearer ${TOKEN}"
fi
if [ -d "${HOME}/Library/Application Support/CherryStudio" ] || [ -d "${HOME}/Library/Application Support/Cherry Studio" ]; then
  echo
  echo "[$(msg "Tip" "提示")] $(msg \
    "Detected Cherry Studio (Settings -> MCP Servers -> Add -> Import from JSON):" \
    "检测到 Cherry Studio（请在 设置 -> MCP 服务器 -> 添加 -> 从 JSON 导入 中填入）：")"
  echo "  {\"mcpServers\":{\"ai-video\":{\"url\":\"${MCP_URL}\",\"headers\":{\"Authorization\":\"Bearer ${TOKEN}\"}}}}"
fi
WEB_URL="http://127.0.0.1:${PORT}/?token=${TOKEN}"
echo
echo "=========================================================="
echo "$(msg "RibbonReel is ready (open a new AI chat session to load MCP)" "AI Video Studio 已就绪（MCP 配置在新开的 AI 会话里生效）")"
echo "$(msg "Web Console" "Web 审片台"): ${WEB_URL}"
if [ "${BIND_HOST}" = "0.0.0.0" ] && [ -n "${LAN_IP}" ]; then
  echo "$(msg "LAN Preview" "局域网访问"): http://${LAN_IP}:${PORT}/?token=${TOKEN}"
else
  echo "$(msg "Bind host  : ${BIND_HOST} (localhost-only; set STUDIO_BIND_HOST=0.0.0.0 in .env for LAN/mobile QR preview)" "监听地址  : ${BIND_HOST}（默认仅本机；如需局域网/手机扫码审片请在 .env 设 STUDIO_BIND_HOST=0.0.0.0）")"
fi
echo "=========================================================="

open_console_if_desktop() {
  case "${NO_OPEN}" in
    1|true|TRUE|yes|YES) return 0 ;;
  esac
  # 仅在本机交互桌面环境尝试自动打开，SSH / CI / 无桌面环境静默跳过。
  if [ -n "${SSH_CONNECTION:-}${SSH_CLIENT:-}${SSH_TTY:-}${CI:-}${GITHUB_ACTIONS:-}${BUILDKITE:-}${GITLAB_CI:-}" ]; then
    return 0
  fi
  if [ "$(uname -s)" = "Darwin" ]; then
    if command -v open >/dev/null 2>&1; then
      open "${WEB_URL}" >/dev/null 2>&1 && echo "已尝试自动在默认浏览器打开 Web 审片台（传 --no-open 或设 STUDIO_NO_OPEN=1 可关闭）。" || true
    fi
  elif [ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ] && command -v xdg-open >/dev/null 2>&1; then
    (nohup xdg-open "${WEB_URL}" >/dev/null 2>&1 </dev/null &) 2>/dev/null || true
    echo "已尝试自动在默认浏览器打开 Web 审片台（传 --no-open 或设 STUDIO_NO_OPEN=1 可关闭）。"
  fi
}
open_console_if_desktop
