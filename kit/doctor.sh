#!/usr/bin/env bash
# RibbonReel / AI Video Studio — Environment, Autostart & Container Health Doctor
# Usage:
#   bash doctor.sh [--lang en|zh]          # Read-only diagnostics (exit non-zero on failure)
#   bash doctor.sh --fix [--lang en|zh]    # Auto-repair Docker/autostart/.env/restart-policy & start studio
set -euo pipefail

export PATH="${PATH}:/opt/homebrew/bin:/usr/local/bin:/Applications/Docker.app/Contents/Resources/bin:/Applications/OrbStack.app/Contents/MacOS/xbin:${HOME}/.docker/bin:${HOME}/.orbstack/bin"

FIX_MODE=0
REQ_LANG="${STUDIO_LANG:-${AIVIDEO_LANG:-}}"

while [ $# -gt 0 ]; do
  case "$1" in
    --fix|--repair) FIX_MODE=1; shift ;;
    --lang) REQ_LANG="${2:-}"; shift 2 ;;
    --lang=*) REQ_LANG="${1#--lang=}"; shift ;;
    -h|--help)
      echo "Usage: bash doctor.sh [--fix] [--lang en|zh]"
      echo "  (default)      Check Docker, autostart, container state, restart policy, port & /health"
      echo "  --fix          Auto-repair Docker/autostart/container policy and start studio (preserves /data & token)"
      echo "  --lang en|zh   Force English or Chinese output (auto-detects system locale)"
      exit 0
      ;;
    *) echo "[FAIL] Unknown option: $1 (supported: --fix, --lang en|zh, --help)" >&2; exit 2 ;;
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

# Auto-locate install directory if invoked outside it.
if [ ! -f docker-compose.yml ]; then
  for cand in "${AIVIDEO_HOME:-}" "${HOME}/aivideo-studio"; do
    if [ -n "${cand}" ] && [ -f "${cand}/docker-compose.yml" ]; then
      cd "${cand}"
      break
    fi
  done
fi

PLACEHOLDER="replace-with-random-48-hex-token"
CONTAINER_NAME="aivideo-studio"
PORT="${STUDIO_PORT:-8790}"

read_env_val() {
  [ -f .env ] || return 0
  grep -E "^${1}=" .env 2>/dev/null | head -n1 | cut -d= -f2- \
    | tr -d '\r' | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' -e 's/^"//' -e 's/"$//' -e "s/^'//" -e "s/'$//" || true
}

ensure_env_file() {
  if [ ! -f .env ]; then
    if [ "${FIX_MODE}" -eq 1 ] && [ -f .env.example ]; then
      cp .env.example .env
      echo "[FIX]  $(msg "Initialized .env from .env.example" "已从 .env.example 初始化 .env")"
    elif [ -f docker-compose.yml ]; then
      echo "[WARN] $(msg ".env not found (run: bash doctor.sh --fix)" "未找到 .env（可运行 bash doctor.sh --fix 自动初始化）。")"
      return 0
    else
      return 0
    fi
  fi
  if grep -q $'\r' .env 2>/dev/null; then
    tr -d '\r' < .env > .env.tmp && mv .env.tmp .env
  fi
  local env_port tok
  env_port="$(read_env_val STUDIO_PORT)"
  PORT="${env_port:-${STUDIO_PORT:-8790}}"
  if ! [[ "${PORT}" =~ ^[0-9]+$ ]] || [ "${PORT}" -lt 1 ] || [ "${PORT}" -gt 65535 ]; then
    PORT="8790"
  fi
  tok="$(read_env_val STUDIO_API_TOKEN)"
  if [ -z "${tok}" ] || [ "${tok}" = "${PLACEHOLDER}" ]; then
    if [ "${FIX_MODE}" -eq 1 ] && command -v openssl >/dev/null 2>&1; then
      tok="$(openssl rand -hex 24)"
      if grep -qE '^STUDIO_API_TOKEN=' .env; then
        sed -i.bak "s|^STUDIO_API_TOKEN=.*|STUDIO_API_TOKEN=${tok}|" .env && rm -f .env.bak
      else
        printf '\nSTUDIO_API_TOKEN=%s\n' "${tok}" >> .env
      fi
      echo "[FIX]  $(msg \
        "Generated a new 48-hex STUDIO_API_TOKEN in .env (refresh your AI client MCP config)" \
        "已为 .env 生成新的 48 位随机 STUDIO_API_TOKEN（请同步刷新 AI 客户端 MCP 配置）")"
    else
      echo "[WARN] $(msg \
        "STUDIO_API_TOKEN in .env is empty or still placeholder; container startup may fail." \
        ".env 中的 STUDIO_API_TOKEN 为空或仍是占位符，容器启动可能失败。")"
    fi
  else
    echo "[OK]   $(msg ".env and STUDIO_API_TOKEN are valid" ".env 与 STUDIO_API_TOKEN 配置有效")"
  fi
}

check_and_fix_autostart() {
  local os_name
  os_name="$(uname -s)"
  if [ "${os_name}" = "Darwin" ]; then
    if command -v orb >/dev/null 2>&1 && pgrep -qi orbstack 2>/dev/null; then
      local orb_auto
      orb_auto="$(orb config get start_at_login 2>/dev/null | tr -d '[:space:]' || true)"
      if [ "${orb_auto}" = "true" ]; then
        echo "[OK]   $(msg "OrbStack login autostart enabled (start_at_login=true)" "OrbStack 开机自启已开启 (start_at_login=true)")"
      elif [ "${FIX_MODE}" -eq 1 ]; then
        if orb config set start_at_login true >/dev/null 2>&1; then
          echo "[FIX]  $(msg "Enabled OrbStack login autostart (start_at_login=true)" "已自动开启 OrbStack 开机自启 (start_at_login=true)")"
        else
          echo "[WARN] $(msg "Could not enable OrbStack autostart automatically; enable 'Start at login' in OrbStack." "无法自动开启 OrbStack 开机自启，请在 OrbStack 设置中勾选 Start at login。")"
        fi
      else
        echo "[WARN] $(msg "OrbStack autostart is off (start_at_login=${orb_auto:-false}); run bash doctor.sh --fix." "OrbStack 开机自启未开启 (start_at_login=${orb_auto:-false})，可运行 bash doctor.sh --fix 修复。")"
      fi
      return 0
    fi

    local cfg=""
    for p in \
      "${HOME}/Library/Group Containers/group.com.docker/settings-store.json" \
      "${HOME}/Library/Group Containers/group.com.docker/settings.json"; do
      if [ -f "${p}" ]; then cfg="${p}"; break; fi
    done
    if [ -n "${cfg}" ] && command -v python3 >/dev/null 2>&1; then
      local state
      state="$(CFG="${cfg}" FIX="${FIX_MODE}" python3 - <<'PY'
import json, os, shutil
path, fix = os.environ["CFG"], os.environ["FIX"] == "1"
try:
    with open(path, "r", encoding="utf-8") as f:
        data = json.load(f)
except Exception as e:
    print("ERR:" + str(e))
    raise SystemExit(0)
key = "AutoStart" if "AutoStart" in data else ("autoStart" if "autoStart" in data else "AutoStart")
val = data.get(key)
if val is True:
    print("OK:" + key)
elif fix:
    shutil.copy2(path, path + ".bak")
    data[key] = True
    with open(path, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=2, ensure_ascii=False)
        f.write("\n")
    print("FIXED:" + key)
else:
    print("OFF:" + key)
PY
)"
      case "${state}" in
        OK:*)    echo "[OK]   $(msg "Docker Desktop autostart enabled (${state#OK:}=true)" "Docker Desktop 开机自启已开启 (${state#OK:}=true)")" ;;
        FIXED:*) echo "[FIX]  $(msg "Enabled Docker Desktop autostart (${state#FIXED:}=true, backed up .bak)" "已自动修复 Docker Desktop 开机自启 (${state#FIXED:}=true，原配置已备份 .bak)")" ;;
        OFF:*)   echo "[WARN] $(msg "Docker Desktop autostart is off (${state#OFF:}=false); run bash doctor.sh --fix." "Docker Desktop 开机自启未开启 (${state#OFF:}=false)，可运行 bash doctor.sh --fix 自动开启。")" ;;
        *)       echo "[WARN] $(msg "Docker Desktop autostart check error (${state})" "检测 Docker Desktop 自启配置异常 (${state})")" ;;
      esac
    else
      echo "[INFO] $(msg "Docker Desktop settings-store.json not found; skipping macOS autostart file check." "未检测到 Docker Desktop settings-store.json，跳过 macOS 自启文件检查。")"
    fi
  elif [ "${os_name}" = "Linux" ] && command -v systemctl >/dev/null 2>&1; then
    local enabled
    enabled="$(systemctl is-enabled docker 2>/dev/null || echo disabled)"
    if [ "${enabled}" = "enabled" ]; then
      echo "[OK]   $(msg "Linux docker.service autostart is enabled" "Linux docker.service 开机自启已启用")"
    elif [ "${FIX_MODE}" -eq 1 ]; then
      if systemctl enable docker >/dev/null 2>&1 || sudo -n systemctl enable docker >/dev/null 2>&1; then
        echo "[FIX]  $(msg "Enabled Linux docker.service autostart" "已自动启用 Linux docker.service 开机自启")"
      else
        echo "[WARN] $(msg "Could not enable docker.service without sudo; run: sudo systemctl enable --now docker" "Linux docker.service 未开启自启且无免密提权，请执行: sudo systemctl enable --now docker")"
      fi
    else
      echo "[WARN] $(msg "Linux docker.service autostart is ${enabled}; run bash doctor.sh --fix or sudo systemctl enable docker." "Linux docker.service 开机自启未启用 (${enabled})，可运行 bash doctor.sh --fix 或 sudo systemctl enable docker。")"
    fi
  fi
}

ensure_docker_running() {
  if ! command -v docker >/dev/null 2>&1; then
    echo "[FAIL] $(msg "docker command not found; please install Docker Desktop." "未检测到 docker 命令，请先安装 Docker Desktop。")" >&2
    exit 1
  fi
  if docker info >/dev/null 2>&1; then
    echo "[OK]   $(msg "Docker daemon is running" "Docker 守护进程运行中")"
    return 0
  fi
  if [ "${FIX_MODE}" -ne 1 ]; then
    echo "[FAIL] $(msg "Docker daemon is not running; start Docker Desktop or run bash doctor.sh --fix." "Docker 守护进程未运行，请启动 Docker Desktop 或运行 bash doctor.sh --fix。")" >&2
    exit 1
  fi
  echo "[FIX]  $(msg "Docker daemon is stopped; attempting to start..." "Docker 守护进程未运行，正在尝试自动拉起...")"
  case "$(uname -s)" in
    Darwin) open -a Docker 2>/dev/null || open -a OrbStack 2>/dev/null || true ;;
    Linux)  systemctl start docker >/dev/null 2>&1 || sudo -n systemctl start docker >/dev/null 2>&1 || true ;;
  esac
  for i in $(seq 1 30); do
    if docker info >/dev/null 2>&1; then
      echo "[FIX]  $(msg "Docker daemon started" "Docker 守护进程已成功拉起")"
      return 0
    fi
    echo "  $(msg "Waiting for Docker (${i}/30)..." "等待 Docker 就绪 (${i}/30)...")"
    sleep 3
  done
  echo "[FAIL] $(msg "Docker did not become ready within 90s; start Docker Desktop manually." "Docker 90 秒内未就绪，请手动打开 Docker Desktop 或执行 sudo systemctl start docker。")" >&2
  exit 1
}

check_port_conflict() {
  if command -v lsof >/dev/null 2>&1; then
    local holders
    holders="$(lsof -nP -iTCP:"${PORT}" -sTCP:LISTEN 2>/dev/null | tail -n +2 || true)"
    if [ -n "${holders}" ]; then
      echo "[INFO] $(msg "Process listening on port ${PORT}:" "端口 ${PORT} 当前监听进程:")"
      echo "${holders}" | sed 's/^/       /'
    fi
  elif command -v ss >/dev/null 2>&1; then
    local holders
    holders="$(ss -ltnp "sport = :${PORT}" 2>/dev/null | tail -n +2 || true)"
    if [ -n "${holders}" ]; then
      echo "[INFO] $(msg "Process listening on port ${PORT}:" "端口 ${PORT} 当前监听进程:")"
      echo "${holders}" | sed 's/^/       /'
    fi
  fi
}

check_and_fix_container() {
  local status="" restart_pol="" oom="" exit_code=""
  if docker inspect "${CONTAINER_NAME}" >/dev/null 2>&1; then
    read -r status restart_pol oom exit_code < <(
      docker inspect -f '{{.State.Status}} {{.HostConfig.RestartPolicy.Name}} {{.State.OOMKilled}} {{.State.ExitCode}}' "${CONTAINER_NAME}"
    )
    echo "[INFO] $(msg "Container" "容器") ${CONTAINER_NAME}: status=${status} restart=${restart_pol} oom=${oom} exit=${exit_code}"
    if [ "${oom}" = "true" ]; then
      echo "[WARN] $(msg "Last exit hit OOMKilled; increase Docker memory limit to >= 4GB." "上次退出触发了 OOMKilled，建议在 Docker Desktop 将内存上限调至 >= 4GB。")"
    fi
    if [ "${restart_pol}" != "unless-stopped" ] && [ "${restart_pol}" != "always" ]; then
      if [ "${FIX_MODE}" -eq 1 ]; then
        docker update --restart=unless-stopped "${CONTAINER_NAME}" >/dev/null 2>&1 || true
        echo "[FIX]  $(msg "Set restart policy on ${CONTAINER_NAME} to unless-stopped" "已将容器 ${CONTAINER_NAME} 重启策略修复为 unless-stopped")"
      else
        echo "[WARN] $(msg "Container restart policy is '${restart_pol}' (expected unless-stopped); run bash doctor.sh --fix." "容器重启策略为 '${restart_pol}'（应为 unless-stopped），可运行 bash doctor.sh --fix 修复。")"
      fi
    else
      echo "[OK]   $(msg "Container restart policy OK (${restart_pol})" "容器自重启策略完好 (${restart_pol})")"
    fi
  else
    echo "[WARN] $(msg "Container ${CONTAINER_NAME} not found." "未检测到容器 ${CONTAINER_NAME}。")"
  fi

  if [ "${status}" != "running" ] || ! curl -fsS --max-time 3 "http://127.0.0.1:${PORT}/health" >/dev/null 2>&1; then
    if [ "${FIX_MODE}" -eq 1 ] && [ -f docker-compose.yml ]; then
      if [ -n "${status}" ] && [ "${status}" != "running" ]; then
        echo "[INFO] $(msg "Recent container logs (redacted):" "最近容器日志（脱敏）:")"
        docker logs --tail=25 "${CONTAINER_NAME}" 2>&1 | sed -E 's/(token=|Bearer )[A-Za-z0-9._-]+/\1***REDACTED***/gi; s/^/       /' || true
      fi
      check_port_conflict
      echo "[FIX]  $(msg "Starting container via docker compose up -d --remove-orphans (preserving /data volume)..." "正在通过 docker compose up -d --remove-orphans 拉起服务（保留数据卷）...")"
      docker compose up -d --remove-orphans
      for _ in $(seq 1 30); do
        if curl -fsS --max-time 2 "http://127.0.0.1:${PORT}/health" >/dev/null 2>&1; then
          return 0
        fi
        sleep 1
      done
    fi
  fi
}

echo "== $(msg "RibbonReel Doctor" "AI Video Studio Doctor") $([ "${FIX_MODE}" -eq 1 ] && echo '[AUTO-FIX]' || echo '[CHECK]') =="

ensure_env_file
ensure_docker_running
check_and_fix_autostart

# Check Docker allocated memory (>= 4 GB recommended)
MEM_BYTES=$(docker info --format '{{.MemTotal}}' 2>/dev/null || echo 0)
MEM_GB=$(( MEM_BYTES / 1024 / 1024 / 1024 ))
if [ "${MEM_GB}" -lt 4 ]; then
  echo "[WARN] $(msg "Docker memory is ~${MEM_GB}GB (recommended >= 4GB for large FFmpeg renders)." "Docker 可用内存约 ${MEM_GB}GB（建议 >= 4GB，以避免 FFmpeg 合成大视频时 OOM）。")"
else
  echo "[OK]   $(msg "Docker memory: ${MEM_GB}GB" "Docker 内存: ${MEM_GB}GB")"
fi

# Check free disk space (>= 2 GB)
AVAIL_KB=$(df -Pk . | awk 'NR==2 {print $4}')
AVAIL_GB=$(( AVAIL_KB / 1024 / 1024 ))
if [ "${AVAIL_GB}" -lt 2 ]; then
  echo "[FAIL] $(msg "Free disk space is only ${AVAIL_GB}GB (need >= 2GB)." "当前磁盘剩余空间仅 ${AVAIL_GB}GB（至少需要 >= 2GB）。")" >&2
  exit 1
else
  echo "[OK]   $(msg "Free disk space: ${AVAIL_GB}GB" "当前磁盘可用空间: ${AVAIL_GB}GB")"
fi

check_and_fix_container

# Probe /health
if curl -fsS --max-time 4 "http://127.0.0.1:${PORT}/health" >/dev/null 2>&1; then
  echo "[OK]   $(msg "Container health check passed: http://127.0.0.1:${PORT}/health" "容器健康检查通过: http://127.0.0.1:${PORT}/health")"
else
  check_port_conflict
  echo "[FAIL] $(msg "Container did not respond at http://127.0.0.1:${PORT}/health; check docker compose logs --tail=50." "容器未响应 http://127.0.0.1:${PORT}/health，请检查 docker compose logs --tail=50。")" >&2
  exit 1
fi

# Probe /api/v1/studio/capabilities (pre-login exempt)
CAPS=$(curl -fsS --max-time 4 "http://127.0.0.1:${PORT}/api/v1/studio/capabilities" 2>/dev/null || true)
if [ -n "${CAPS}" ]; then
  echo "[OK]   Studio Capabilities: ${CAPS}"
else
  echo "[WARN] $(msg "Could not read /api/v1/studio/capabilities." "未能读取 /api/v1/studio/capabilities。")"
fi
