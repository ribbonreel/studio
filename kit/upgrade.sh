#!/usr/bin/env bash
# RibbonReel / AI Video Studio — Safe Upgrade Script
# Preserves Named Volume (aivideo_studio_data), .env, inbox/outputs, and syncs
# matching SKILL.md prompts from the newly pulled image into installed AI clients.
set -euo pipefail

REQ_LANG="${STUDIO_LANG:-${AIVIDEO_LANG:-}}"
while [ $# -gt 0 ]; do
  case "$1" in
    --lang) REQ_LANG="${2:-}"; shift 2 ;;
    --lang=*) REQ_LANG="${1#--lang=}"; shift ;;
    -h|--help)
      echo "Usage: bash upgrade.sh [--lang en|zh]"
      exit 0
      ;;
    *) echo "[FAIL] Unknown option: $1 (supported: --lang en|zh, --help)" >&2; exit 2 ;;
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
msg() { if [ "${LANG_MODE}" = "zh" ]; then printf '%s' "$2"; else printf '%s' "$1"; fi; }

echo "== $(msg "RibbonReel Safe Upgrade" "AI Video Studio Safe Upgrade") =="
if [ ! -f docker-compose.yml ]; then
  echo "[FAIL] $(msg "Run this script inside your install directory containing docker-compose.yml." "请在包含 docker-compose.yml 的安装目录下运行本脚本。")" >&2
  exit 1
fi
if [ ! -f .env ]; then
  echo "[FAIL] $(msg ".env not found; copy .env.example to .env and set STUDIO_API_TOKEN first." "未找到 .env，请先复制 .env.example 为 .env 并填入访问口令。")" >&2
  exit 1
fi

echo "1/4 $(msg "Pulling latest image..." "拉取最新商业版镜像...")"
docker compose pull

echo "2/4 $(msg "Recreating container smoothly (preserving /data volume projects, assets & encrypted keys)..." "平滑重建容器（保留 Named Volume /data 内所有项目、素材与加密密钥）...")"
docker compose up -d --remove-orphans

echo "3/4 $(msg "Waiting for /health..." "等待健康检查...")"
PORT=$(grep -E '^STUDIO_PORT=' .env | head -n1 | cut -d= -f2- | tr -d '\r' || true)
PORT="${PORT:-8790}"
READY=0
for _ in $(seq 1 30); do
  if curl -fsS "http://127.0.0.1:${PORT}/health" >/dev/null 2>&1; then
    READY=1
    break
  fi
  sleep 2
done

if [ "${READY}" -ne 1 ]; then
  echo "[WARN] $(msg "Service did not respond within 60s; check docker compose logs --tail=50." "服务尚未在 60 秒内就绪，请运行 docker compose logs --tail=50 查看日志。")" >&2
  exit 1
fi

sync_skill_file() {
  local container_path="$1"
  local local_dest="$2"
  local skill_name="$3"
  local tmp_file
  tmp_file="$(mktemp)"
  if ! docker compose exec -T aivideo-studio cat "${container_path}" > "${tmp_file}" 2>/dev/null || [ ! -s "${tmp_file}" ]; then
    rm -f "${tmp_file}"
    return 0
  fi
  mkdir -p "$(dirname "${local_dest}")"
  cp "${tmp_file}" "${local_dest}"
  echo "  [OK] $(msg "Updated ${local_dest}" "已更新安装目录 ${local_dest}")"

  if [ -n "${skill_name}" ]; then
    local target_dir
    for target_dir in \
      "${HOME}/.gemini/config/skills/${skill_name}" \
      "${HOME}/.gemini/skills/${skill_name}" \
      "${HOME}/.qwen/skills/${skill_name}" \
      "${HOME}/.claude/skills/${skill_name}" \
      "${HOME}/.codex/skills/${skill_name}" \
      "${HOME}/.codebuddy/skills/${skill_name}" \
      "${HOME}/.workbuddy/skills/${skill_name}" \
      ".codebuddy/skills/${skill_name}" \
      "${HOME}/.cursor/skills/${skill_name}" \
      "${HOME}/.codeium/windsurf/skills/${skill_name}" \
      "${HOME}/.trae/skills/${skill_name}" \
      "${HOME}/.agents/skills/${skill_name}"; do
      if [ -d "${target_dir}" ] && [ ! -L "${target_dir}" ]; then
        cp "${tmp_file}" "${target_dir}/SKILL.md"
        echo "  [OK] $(msg "Synced AI client skill -> ${target_dir}/SKILL.md" "已同步 AI 客户端提示词 -> ${target_dir}/SKILL.md")"
      fi
    done
  fi
  rm -f "${tmp_file}"
}

echo "4/4 $(msg "Syncing matching SKILL.md and doctor scripts from the updated image..." "同步与新镜像同版的 AI 客户端提示词 (SKILL.md) 与自检修复脚本...")"
sync_skill_file "/app/kit/SKILL.md" "./SKILL.md" "aivideo-director"
sync_skill_file "/app/kit/skills/aivideo-browser-bridge/SKILL.md" "./skills/aivideo-browser-bridge/SKILL.md" "aivideo-browser-bridge"
sync_skill_file "/app/kit/INSTALL_FOR_AI.md" "./INSTALL_FOR_AI.md" ""
sync_skill_file "/app/kit/doctor.sh" "./doctor.sh" ""
chmod +x ./doctor.sh 2>/dev/null || true

echo "[OK] $(msg "Upgrade complete; studio is ready at http://127.0.0.1:${PORT}" "升级完成，服务已就绪: http://127.0.0.1:${PORT}")"
echo "$(msg "Tip: MCP handshake automatically updates core rules without re-entering API keys." "提示：MCP 握手也会自动向 AI 客户端下发最新核心规则，无需重配 API Key。")"
