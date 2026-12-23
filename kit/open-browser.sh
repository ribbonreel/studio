#!/usr/bin/env bash
# RibbonReel / AI Video Studio — Built-in Right-Side Browser & Web Console Launcher
# Opens the Web Console in Orca's right-split built-in browser when inside Orca;
# T3 Code / Claude Desktop / Cursor can also click the top-right preview button
# (t3.json / .claude/launch.json / .vscode/tasks.json).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="${SCRIPT_DIR}/.env"

REQ_LANG="${STUDIO_LANG:-${AIVIDEO_LANG:-}}"
ORCA_ONLY=0
PRINT_ONLY=0
SUBPATH="/"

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

# Pre-scan --lang so --help / error messages respect explicit language flag.
ARGS=("$@")
i=0
while [ "${i}" -lt "${#ARGS[@]}" ]; do
  case "${ARGS[$i]}" in
    --lang)
      if [ $((i + 1)) -lt "${#ARGS[@]}" ]; then REQ_LANG="${ARGS[$((i + 1))]}"; fi
      i=$((i + 2))
      ;;
    --lang=*)
      REQ_LANG="${ARGS[$i]#--lang=}"
      i=$((i + 1))
      ;;
    *)
      i=$((i + 1))
      ;;
  esac
done

LANG_MODE="$(detect_lang)"
msg() { if [ "${LANG_MODE}" = "zh" ]; then printf '%s' "$2"; else printf '%s' "$1"; fi; }

while [ "$#" -gt 0 ]; do
  case "$1" in
    --lang)
      [ "$#" -ge 2 ] || { echo "[FAIL] $(msg "Missing value for --lang" "--lang 缺少参数值")" >&2; exit 2; }
      shift 2
      ;;
    --lang=*)
      shift
      ;;
    --orca-only)
      ORCA_ONLY=1
      shift
      ;;
    --print-only)
      PRINT_ONLY=1
      shift
      ;;
    -h|--help)
      echo "$(msg \
        "Usage: bash open-browser.sh [--lang en|zh] [--orca-only] [--print-only] [/projects/<id>]" \
        "用法: bash open-browser.sh [--lang en|zh] [--orca-only] [--print-only] [/projects/<id>]")"
      exit 0
      ;;
    /*)
      case "$1" in
        //*|/*[[:space:]]*)
          echo "[FAIL] $(msg "Invalid path argument: $1" "非法路径参数: $1")" >&2
          exit 2
          ;;
      esac
      SUBPATH="$1"
      shift
      ;;
    *)
      echo "[FAIL] $(msg "Unknown argument: $1" "未知参数: $1")" >&2
      exit 2
      ;;
  esac
done

read_env_val() {
  local key="$1"
  [ -f "${ENV_FILE}" ] || return 0
  grep -E "^${key}=" "${ENV_FILE}" 2>/dev/null | head -n1 | cut -d= -f2- \
    | tr -d '\r' | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' -e 's/^"//' -e 's/"$//' -e "s/^'//" -e "s/'$//" || true
}

PORT="$(read_env_val STUDIO_PORT)"
PORT="${PORT:-8790}"
if ! [[ "${PORT}" =~ ^[0-9]+$ ]] || [ "${PORT}" -lt 1 ] || [ "${PORT}" -gt 65535 ]; then
  PORT="8790"
fi
TOKEN="$(read_env_val STUDIO_API_TOKEN)"
if [ "${TOKEN}" = "replace-with-random-48-hex-token" ]; then
  TOKEN=""
fi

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

PUBLIC_URL="http://127.0.0.1:${PORT}${SUBPATH}"
TARGET_URL="${PUBLIC_URL}"
if [ -n "${TOKEN}" ]; then
  ENC_TOKEN="$(urlencode_val "${TOKEN}")"
  BASE_PATH="${SUBPATH}"
  FRAG_PART=""
  case "${SUBPATH}" in
    *#*)
      BASE_PATH="${SUBPATH%%#*}"
      FRAG_PART="#${SUBPATH#*#}"
      ;;
  esac
  BASE_URL="http://127.0.0.1:${PORT}${BASE_PATH}"
  case "${BASE_PATH}" in
    *\?*) TARGET_URL="${BASE_URL}&token=${ENC_TOKEN}${FRAG_PART}" ;;
    *)    TARGET_URL="${BASE_URL}?token=${ENC_TOKEN}${FRAG_PART}" ;;
  esac
fi

if [ "${PRINT_ONLY}" -eq 1 ]; then
  echo "${PUBLIC_URL}"
  exit 0
fi

ORCA_SESSION_VARS="${ORCA_CLI_COMMAND:-}${ORCA_TERMINAL_HANDLE:-}${ORCA_WORKTREE_ID:-}${ORCA_WORKSPACE_ID:-}${ORCA_TAB_ID:-}${ORCA_CLI_BIN_DIR:-}${ORCA_SESSION_ID:-}"

resolve_orca_cli() {
  local os_name="${AIVIDEO_TEST_UNAME:-$(uname -s 2>/dev/null || echo unknown)}"
  if [ -n "${ORCA_CLI_COMMAND:-}" ]; then
    echo "${ORCA_CLI_COMMAND}"
    return 0
  fi
  if [ -n "${ORCA_DEV_REPO_ROOT:-}" ] && command -v orca-dev >/dev/null 2>&1; then
    echo "orca-dev"
    return 0
  fi
  if [ "${os_name}" = "Linux" ] && [ -z "${ORCA_SESSION_VARS}" ]; then
    # On Linux, bare `orca` is typically GNOME screen reader (/usr/bin/orca); outside Orca terminals probe `orca-ide` only.
    if command -v orca-ide >/dev/null 2>&1; then
      echo "orca-ide"
    fi
    return 0
  fi
  if command -v orca >/dev/null 2>&1; then
    echo "orca"
  fi
}

ORCA_BIN="$(resolve_orca_cli)"
if [ -n "${ORCA_BIN}" ]; then
  ORCA_READY=0
  if [ -n "${ORCA_SESSION_VARS}" ]; then
    ORCA_READY=1
  elif "${ORCA_BIN}" status --json 2>/dev/null | grep -Eq '"running"[[:space:]]*:[[:space:]]*true'; then
    ORCA_READY=1
  fi
  if [ "${ORCA_READY}" -eq 1 ]; then
    if "${ORCA_BIN}" tab create --url "${TARGET_URL}" --split right --focus --json >/dev/null 2>&1; then
      echo "[OK] $(msg "Opened Web Console in Orca right-side built-in browser: ${PUBLIC_URL}" "已在 Orca 右侧内置浏览器打开审片台: ${PUBLIC_URL}")"
      exit 0
    fi
  fi
fi

if [ "${ORCA_ONLY}" -eq 1 ]; then
  exit 0
fi

OS_NAME="${AIVIDEO_TEST_UNAME:-$(uname -s 2>/dev/null || echo unknown)}"
if [ "${OS_NAME}" = "Darwin" ] && command -v open >/dev/null 2>&1; then
  open "${TARGET_URL}" >/dev/null 2>&1 || true
  echo "[OK] $(msg "Opened Web Console: ${PUBLIC_URL}" "已打开审片台: ${PUBLIC_URL}")"
elif [ "${OS_NAME}" = "Linux" ] && [ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ] && command -v xdg-open >/dev/null 2>&1; then
  xdg-open "${TARGET_URL}" >/dev/null 2>&1 || true
  echo "[OK] $(msg "Opened Web Console: ${PUBLIC_URL}" "已打开审片台: ${PUBLIC_URL}")"
else
  echo "[OK] $(msg "Web Console URL: ${PUBLIC_URL}" "审片台地址: ${PUBLIC_URL}")"
fi
