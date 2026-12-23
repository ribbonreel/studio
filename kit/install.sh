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
NO_OPEN="${STUDIO_NO_OPEN:-0}"

while [ $# -gt 0 ]; do
  case "$1" in
    --lang) REQ_LANG="${2:-}"; shift 2 ;;
    --lang=*) REQ_LANG="${1#--lang=}"; shift ;;
    --lan) ENABLE_LAN=1; shift ;;
    --no-open) NO_OPEN=1; shift ;;
    -h|--help)
      echo "Usage: bash install.sh [--lang en|zh] [--lan] [--no-open]"
      echo "  --lang en|zh   Force English (GHCR + USD) or Chinese (CNB mirror + Asia/Shanghai)"
      echo "  --lan          Set STUDIO_BIND_HOST=0.0.0.0 for LAN / mobile QR preview (default: 127.0.0.1)"
      echo "  --no-open      Do not auto-open browser after startup"
      exit 0
      ;;
    *) echo "[FAIL] Unknown option: $1 (supported: --lang en|zh, --lan, --no-open, --help)" >&2; exit 2 ;;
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

msg() { if [ "${LANG_MODE}" = "zh" ]; then printf '%s' "$2"; else printf '%s' "$1"; fi; }
log() { printf '== %s\n' "$*"; }
die() { printf '[FAIL] %s\n' "$*" >&2; exit 1; }

set_env_var() {
  local key="$1" val="$2"
  if grep -qE "^${key}=" .env; then
    KEY="${key}" VAL="${val}" awk '
      BEGIN { k = ENVIRON["KEY"]; v = ENVIRON["VAL"]; p = k "=" }
      index($0, p) == 1 { print p v; next }
      { print }
    ' .env > .env.tmp && mv .env.tmp .env
  else
    printf '\n%s=%s\n' "${key}" "${val}" >> .env
  fi
}

urlencode_val() (
  LC_ALL=C
  s="$1"
  out=""
  idx=0
  while [ "${idx}" -lt "${#s}" ]; do
    c="${s:idx:1}"
    case "${c}" in
      [A-Za-z0-9._~-]) out="${out}${c}" ;;
      *) printf -v hex '%%%02X' "'${c}"; out="${out}${hex}" ;;
    esac
    idx=$((idx + 1))
  done
  printf '%s' "${out}"
)

get_env_var() {
  [ -f .env ] || return 0
  grep -E "^${1}=" .env 2>/dev/null | head -n1 | cut -d= -f2- \
    | tr -d '\r' | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' -e 's/^"//' -e 's/"$//' -e "s/^'//" -e "s/'$//" || true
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
if ! [[ "${PORT}" =~ ^[0-9]+$ ]] || [ "${PORT}" -lt 1 ] || [ "${PORT}" -gt 65535 ]; then
  PORT="8790"
fi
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

# ---------- 4. Register MCP + install SKILL.md + right-side built-in browser configs (only for clients already present) ----------
log "$(msg "[4] Wiring local AI clients & built-in right-side browser buttons" "[4] 接入本机 AI 客户端与右侧内置浏览器按钮")"
MCP_URL="http://127.0.0.1:${PORT}/mcp"
chmod +x ./open-browser.sh 2>/dev/null || true
if command -v python3 >/dev/null 2>&1; then
STUDIO_TOKEN="${TOKEN}" STUDIO_PORT="${PORT}" MCP_URL="${MCP_URL}" KIT_DIR="${TARGET_DIR}" LANG_MODE="${LANG_MODE}" python3 - <<'PY'
import json, os, shutil, sys, tempfile

token = os.environ["STUDIO_TOKEN"]
raw_port = (os.environ.get("STUDIO_PORT") or "8790").strip().strip("\"'")
port = int(raw_port) if raw_port.isdigit() and 1 <= int(raw_port) <= 65535 else 8790
url = os.environ["MCP_URL"]
kit = os.environ["KIT_DIR"]
lang_mode = (os.environ.get("LANG_MODE") or "zh").strip().lower()
home = os.path.expanduser("~")
xdg_cfg = os.environ.get("XDG_CONFIG_HOME") or os.path.join(home, ".config")
studio_http = f"http://127.0.0.1:{port}"

def write_json_atomic(path, payload, mode=None, dir_mode=None):
    parent = os.path.dirname(path)
    os.makedirs(parent, exist_ok=True)
    if dir_mode is not None:
        try:
            os.chmod(parent, dir_mode)
        except OSError:
            pass
    prev_mode = None
    if mode is None and os.path.isfile(path):
        try:
            prev_mode = os.stat(path).st_mode & 0o777
        except OSError:
            prev_mode = None
    fd, tmp_path = tempfile.mkstemp(prefix=".tmp-", suffix=".json", dir=parent)
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as f:
            json.dump(payload, f, indent=2, ensure_ascii=False)
            f.write("\n")
            f.flush()
            os.fsync(f.fileno())
        target_mode = mode if mode is not None else (prev_mode if prev_mode is not None else 0o644)
        try:
            os.chmod(tmp_path, target_mode)
        except OSError:
            pass
        os.replace(tmp_path, path)
    except Exception:
        try:
            os.unlink(tmp_path)
        except OSError:
            pass
        raise

def upsert(path, url_key, extra=None, mode=None, dir_mode=None):
    data = {}
    if os.path.isfile(path):
        try:
            with open(path, encoding="utf-8") as f:
                loaded = json.load(f)
            if isinstance(loaded, dict):
                data = loaded
            else:
                shutil.copy2(path, path + ".bak")
        except Exception:
            shutil.copy2(path, path + ".bak")
    entry = {url_key: url, "headers": {"Authorization": "Bearer " + token}}
    if extra:
        entry.update(extra)
    if not isinstance(data.get("mcpServers"), dict):
        data["mcpServers"] = {}
    data["mcpServers"]["ai-video"] = entry
    write_json_atomic(path, data, mode=mode, dir_mode=dir_mode)
    print("[OK] MCP ->", path)

def sync_preview_configs():
    t3_names = (
        {"打开审片台": "Open Web Console", "查看容器状态与审片台": "Container Status & Web Console"}
        if lang_mode == "en"
        else {"Open Web Console": "打开审片台", "Container Status & Web Console": "查看容器状态与审片台"}
    )
    t3_cfg = os.path.join(kit, "t3.json")
    if os.path.isfile(t3_cfg):
        try:
            with open(t3_cfg, encoding="utf-8") as f:
                cfg = json.load(f)
            for s in cfg.get("scripts", []):
                if isinstance(s, dict):
                    if "previewUrl" in s:
                        s["previewUrl"] = studio_http
                    if s.get("name") in t3_names:
                        s["name"] = t3_names[s["name"]]
            write_json_atomic(t3_cfg, cfg)
        except Exception:
            pass

    claude_names = (
        {"AI Video Studio 审片台": "RibbonReel Web Console"}
        if lang_mode == "en"
        else {"RibbonReel Web Console": "AI Video Studio 审片台"}
    )
    claude_launch = os.path.join(kit, ".claude", "launch.json")
    if os.path.isfile(claude_launch):
        try:
            with open(claude_launch, encoding="utf-8") as f:
                cfg = json.load(f)
            for c in cfg.get("configurations", []):
                if isinstance(c, dict):
                    if "url" in c:
                        c["url"] = studio_http
                    if "port" in c:
                        c["port"] = port
                    if c.get("name") in claude_names:
                        c["name"] = claude_names[c["name"]]
            write_json_atomic(claude_launch, cfg)
        except Exception:
            pass

    task_labels = (
        {"打开右侧内置审片台 (Simple Browser)": "Open Right-Side Web Console (Simple Browser)"}
        if lang_mode == "en"
        else {"Open Right-Side Web Console (Simple Browser)": "打开右侧内置审片台 (Simple Browser)"}
    )
    vscode_tasks = os.path.join(kit, ".vscode", "tasks.json")
    if os.path.isfile(vscode_tasks):
        try:
            with open(vscode_tasks, encoding="utf-8") as f:
                cfg = json.load(f)
            for t in cfg.get("tasks", []):
                if isinstance(t, dict) and t.get("label") in task_labels:
                    t["label"] = task_labels[t["label"]]
            for inp in cfg.get("inputs", []):
                if isinstance(inp, dict) and inp.get("command") == "simpleBrowser.show":
                    inp["args"] = studio_http
            write_json_atomic(vscode_tasks, cfg)
        except Exception:
            pass

sync_preview_configs()

# Workspace-level .mcp.json (auto-detected by Orca / Claude Code / Cursor / OpenCode; 0600 user-only)
upsert(os.path.join(kit, ".mcp.json"), "url", {"type": "http"}, mode=0o600)

t3_home = os.environ.get("T3CODE_HOME") or os.path.join(home, ".t3")
t3_detected = (
    os.path.isdir(t3_home)
    or bool(os.environ.get("T3CODE_HOME"))
    or os.path.isdir("/Applications/T3 Code.app")
    or os.path.isdir("/Applications/T3 Code (Beta).app")
    or os.path.isdir(os.path.join(home, "Library", "Application Support", "t3code-v2"))
    or os.path.isdir(os.path.join(xdg_cfg, "t3code-v2"))
    or bool(shutil.which("t3"))
)
if t3_detected:
    upsert(os.path.join(t3_home, "userdata", "settings.json"), "url", {"enabled": True}, mode=0o600, dir_mode=0o700)  # T3 Code

orca_env = any(
    os.environ.get(k)
    for k in ("ORCA_CLI_COMMAND", "ORCA_TERMINAL_HANDLE", "ORCA_WORKTREE_ID", "ORCA_WORKSPACE_ID", "ORCA_TAB_ID", "ORCA_CLI_BIN_DIR", "ORCA_SESSION_ID")
)
orca_detected = (
    os.path.isdir(os.path.join(home, ".orca"))
    or os.path.isdir(os.path.join(home, "Library", "Application Support", "orca"))
    or os.path.isdir(os.path.join(home, "Library", "Application Support", "Orca"))
    or os.path.isdir(os.path.join(xdg_cfg, "orca"))
    or os.path.isdir("/Applications/Orca.app")
    or bool(shutil.which("orca-ide"))
    or (sys.platform == "darwin" and bool(shutil.which("orca")))
    or orca_env
)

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
          ".claude", ".codex", ".cursor", ".trae", ".trae-cn", ".grok", ".kiro", ".factory", ".agents")
         if os.path.isdir(os.path.join(home, d.split(os.sep)[0]))]
if os.path.isdir(os.path.join(home, ".codeium", "windsurf")):
    roots.append(os.path.join(home, ".codeium", "windsurf", "skills"))
agents_skills = os.path.join(home, ".agents", "skills")
if (t3_detected or orca_detected) and agents_skills not in roots:
    roots.append(agents_skills)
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
ORCA_SESSION_ACTIVE="${ORCA_CLI_COMMAND:-}${ORCA_TERMINAL_HANDLE:-}${ORCA_WORKTREE_ID:-}${ORCA_WORKSPACE_ID:-}${ORCA_TAB_ID:-}${ORCA_CLI_BIN_DIR:-}${ORCA_SESSION_ID:-}"
OPENED_IN_ORCA=0
case "${NO_OPEN}" in
  1|true|TRUE|yes|YES) ;;
  *)
    if [ -f ./open-browser.sh ] && [ -n "${ORCA_SESSION_ACTIVE}" ]; then
      if OUT_ORCA="$(bash ./open-browser.sh --orca-only --lang "${LANG_MODE}" 2>/dev/null)" && [ -n "${OUT_ORCA}" ]; then
        echo "${OUT_ORCA}"
        OPENED_IN_ORCA=1
      fi
    fi
    ;;
esac
if [ -d "${T3CODE_HOME:-${HOME}/.t3}" ] || [ -d "/Applications/T3 Code.app" ] || [ -d "/Applications/T3 Code (Beta).app" ] || [ -d "${HOME}/Library/Application Support/t3code-v2" ] || [ -d "${XDG_CONFIG_HOME:-${HOME}/.config}/t3code-v2" ] || command -v t3 >/dev/null 2>&1; then
  echo "[$(msg "Tip" "提示")] $(msg \
    "Detected T3 Code: open this folder (${TARGET_DIR}) and click the top-right '▶ Open Web Console' button (t3.json) to open the built-in right-side Preview browser." \
    "检测到 T3 Code：打开本目录 (${TARGET_DIR}) 后点击右上角「▶ 打开审片台」按钮（t3.json），即可在右侧内置浏览器边聊边审片。")"
fi
if [ -d "${HOME}/.orca" ] || [ -d "${HOME}/Library/Application Support/orca" ] || [ -d "${HOME}/Library/Application Support/Orca" ] || [ -d "${XDG_CONFIG_HOME:-${HOME}/.config}/orca" ] || [ -d "/Applications/Orca.app" ] || [ -n "${ORCA_SESSION_ACTIVE}" ] || command -v orca-ide >/dev/null 2>&1; then
  echo "[$(msg "Tip" "提示")] $(msg \
    "Detected Orca: run 'bash ./open-browser.sh' (or click the Web Console link in chat/terminal) to open the built-in right-side split browser." \
    "检测到 Orca：运行 bash ./open-browser.sh（或点聊天/终端中的审片台链接），即可在右侧内置分屏浏览器实时审片。")"
fi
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
ENC_TOKEN="$(urlencode_val "${TOKEN}")"
WEB_URL="http://127.0.0.1:${PORT}/?token=${ENC_TOKEN}"
echo
echo "=========================================================="
echo "$(msg "RibbonReel is ready (open a new AI chat session to load MCP)" "AI Video Studio 已就绪（MCP 配置在新开的 AI 会话里生效）")"
echo "$(msg "Web Console" "Web 审片台"): ${WEB_URL}"
if [ "${BIND_HOST}" = "0.0.0.0" ] && [ -n "${LAN_IP}" ]; then
  echo "$(msg "LAN Preview" "局域网访问"): http://${LAN_IP}:${PORT}/?token=${ENC_TOKEN}"
else
  echo "$(msg "Bind host  : ${BIND_HOST} (localhost-only; set STUDIO_BIND_HOST=0.0.0.0 in .env for LAN/mobile QR preview)" "监听地址  : ${BIND_HOST}（默认仅本机；如需局域网/手机扫码审片请在 .env 设 STUDIO_BIND_HOST=0.0.0.0）")"
fi
echo "=========================================================="

open_console_if_desktop() {
  [ "${OPENED_IN_ORCA}" -eq 1 ] && return 0
  case "${NO_OPEN}" in
    1|true|TRUE|yes|YES) return 0 ;;
  esac
  # Only attempt auto-open in an interactive local desktop session; skip silently over SSH / CI / headless.
  if [ -n "${SSH_CONNECTION:-}${SSH_CLIENT:-}${SSH_TTY:-}${CI:-}${GITHUB_ACTIONS:-}${BUILDKITE:-}${GITLAB_CI:-}" ]; then
    return 0
  fi
  local open_note
  open_note="$(msg \
    "Attempted to open Web Console in your default browser (pass --no-open or set STUDIO_NO_OPEN=1 to disable)." \
    "已尝试自动在默认浏览器打开 Web 审片台（传 --no-open 或设 STUDIO_NO_OPEN=1 可关闭）。")"
  if [ "$(uname -s)" = "Darwin" ]; then
    if command -v open >/dev/null 2>&1; then
      open "${WEB_URL}" >/dev/null 2>&1 && echo "${open_note}" || true
    fi
  elif [ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ] && command -v xdg-open >/dev/null 2>&1; then
    (nohup xdg-open "${WEB_URL}" >/dev/null 2>&1 </dev/null &) 2>/dev/null || true
    echo "${open_note}"
  fi
}
open_console_if_desktop
