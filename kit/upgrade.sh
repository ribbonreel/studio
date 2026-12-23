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
read_env_val() {
  local key="$1"
  [ -f .env ] || return 0
  grep -E "^${key}=" .env 2>/dev/null | head -n1 | cut -d= -f2- \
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

extract_container_file() {
  local container_path="$1"
  local out_file="$2"
  if ! docker compose exec -T aivideo-studio cat "${container_path}" > "${out_file}" 2>/dev/null || [ ! -s "${out_file}" ]; then
    rm -f "${out_file}"
    return 1
  fi
  return 0
}

sync_skill_file() {
  local container_path="$1"
  local local_dest="$2"
  local skill_name="$3"
  local tmp_file
  tmp_file="$(mktemp)"
  if ! extract_container_file "${container_path}" "${tmp_file}"; then
    return 0
  fi
  mkdir -p "$(dirname "${local_dest}")"
  cp "${tmp_file}" "${local_dest}"
  echo "  [OK] $(msg "Updated ${local_dest}" "已更新安装目录 ${local_dest}")"

  if [ -n "${skill_name}" ]; then
    local client_root target_dir
    for client_root in \
      "${HOME}/.gemini" \
      "${HOME}/.qwen" \
      "${HOME}/.claude" \
      "${HOME}/.codex" \
      "${HOME}/.codebuddy" \
      "${HOME}/.workbuddy" \
      "${HOME}/.cursor" \
      "${HOME}/.codeium/windsurf" \
      "${HOME}/.trae" \
      "${HOME}/.trae-cn" \
      "${HOME}/.grok" \
      "${HOME}/.kiro" \
      "${HOME}/.factory" \
      "${HOME}/.agents"; do
      if [ -d "${client_root}" ]; then
        target_dir="${client_root}/skills/${skill_name}"
        if [ ! -L "${target_dir}" ]; then
          mkdir -p "${target_dir}"
          cp "${tmp_file}" "${target_dir}/SKILL.md"
          echo "  [OK] $(msg "Synced AI client skill -> ${target_dir}/SKILL.md" "已同步 AI 客户端提示词 -> ${target_dir}/SKILL.md")"
        fi
        if [ "${client_root}" = "${HOME}/.gemini" ] && [ ! -L "${HOME}/.gemini/config/skills/${skill_name}" ]; then
          mkdir -p "${HOME}/.gemini/config/skills/${skill_name}"
          cp "${tmp_file}" "${HOME}/.gemini/config/skills/${skill_name}/SKILL.md"
          echo "  [OK] $(msg "Synced AI client skill -> ${HOME}/.gemini/config/skills/${skill_name}/SKILL.md" "已同步 AI 客户端提示词 -> ${HOME}/.gemini/config/skills/${skill_name}/SKILL.md")"
        fi
      fi
    done
    if [ -d ".codebuddy/skills/${skill_name}" ] && [ ! -L ".codebuddy/skills/${skill_name}" ]; then
      cp "${tmp_file}" ".codebuddy/skills/${skill_name}/SKILL.md"
      echo "  [OK] $(msg "Synced AI client skill -> .codebuddy/skills/${skill_name}/SKILL.md" "已同步 AI 客户端提示词 -> .codebuddy/skills/${skill_name}/SKILL.md")"
    fi
    if [ ! -d "${HOME}/.agents" ]; then
      if [ -d "${T3CODE_HOME:-${HOME}/.t3}" ] || [ -d "/Applications/T3 Code.app" ] || [ -d "/Applications/T3 Code (Beta).app" ] || [ -d "${HOME}/Library/Application Support/t3code-v2" ] || [ -d "${HOME}/.orca" ] || [ -d "${HOME}/Library/Application Support/orca" ] || [ -d "/Applications/Orca.app" ]; then
        mkdir -p "${HOME}/.agents/skills/${skill_name}"
        cp "${tmp_file}" "${HOME}/.agents/skills/${skill_name}/SKILL.md"
        echo "  [OK] $(msg "Synced AI client skill -> ${HOME}/.agents/skills/${skill_name}/SKILL.md" "已同步 AI 客户端提示词 -> ${HOME}/.agents/skills/${skill_name}/SKILL.md")"
      fi
    fi
  fi
  rm -f "${tmp_file}"
}

echo "4/4 $(msg "Syncing matching SKILL.md, right-side browser configs, and doctor scripts..." "同步与新镜像同版的 AI 客户端提示词 (SKILL.md)、右侧浏览器按钮配置与自检修复脚本...")"
sync_skill_file "/app/kit/SKILL.md" "./SKILL.md" "aivideo-director"
sync_skill_file "/app/kit/skills/aivideo-browser-bridge/SKILL.md" "./skills/aivideo-browser-bridge/SKILL.md" "aivideo-browser-bridge"
sync_skill_file "/app/kit/INSTALL_FOR_AI.md" "./INSTALL_FOR_AI.md" ""
sync_skill_file "/app/kit/doctor.sh" "./doctor.sh" ""
sync_skill_file "/app/kit/open-browser.sh" "./open-browser.sh" ""

TMP_CFG_DIR="$(mktemp -d)"
trap 'rm -rf "${TMP_CFG_DIR}"' EXIT
extract_container_file "/app/kit/t3.json" "${TMP_CFG_DIR}/t3.json" || true
extract_container_file "/app/kit/.claude/launch.json" "${TMP_CFG_DIR}/launch.json" || true
extract_container_file "/app/kit/.vscode/tasks.json" "${TMP_CFG_DIR}/tasks.json" || true

if command -v python3 >/dev/null 2>&1; then
  STUDIO_PORT="${PORT}" STUDIO_TOKEN="${TOKEN}" TMP_CFG_DIR="${TMP_CFG_DIR}" LANG_MODE="${LANG_MODE}" python3 - <<'PY' || true
import json, os, shutil, tempfile

port = int(os.environ["STUDIO_PORT"])
token = os.environ.get("STUDIO_TOKEN", "")
tmp_dir = os.environ["TMP_CFG_DIR"]
lang_mode = (os.environ.get("LANG_MODE") or "zh").strip().lower()
url = f"http://127.0.0.1:{port}"
mcp_url = f"http://127.0.0.1:{port}/mcp"
home = os.path.expanduser("~")
xdg_cfg = os.environ.get("XDG_CONFIG_HOME") or os.path.join(home, ".config")

def write_atomic(path, payload, mode=None, dir_mode=None):
    parent = os.path.dirname(os.path.abspath(path))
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
        try:
            os.chmod(tmp_path, mode if mode is not None else (prev_mode if prev_mode is not None else 0o644))
        except OSError:
            pass
        os.replace(tmp_path, path)
    except Exception:
        try:
            os.unlink(tmp_path)
        except OSError:
            pass
        raise

def load_dict(path):
    if not os.path.isfile(path):
        return None
    try:
        with open(path, encoding="utf-8") as f:
            d = json.load(f)
        return d if isinstance(d, dict) else None
    except Exception:
        return None

def merge_by_key(existing_list, template_list, key, aliases=None):
    if not isinstance(existing_list, list):
        return list(template_list)
    alias_map = aliases or {}
    out = [item for item in existing_list if isinstance(item, dict)]
    idx_by_canon = {}
    for i, item in enumerate(out):
        raw_k = item.get(key)
        if raw_k:
            idx_by_canon[alias_map.get(raw_k, raw_k)] = i
    for t_item in template_list:
        if not isinstance(t_item, dict):
            continue
        raw_k = t_item.get(key)
        canon_k = alias_map.get(raw_k, raw_k) if raw_k else None
        if canon_k and canon_k in idx_by_canon:
            out[idx_by_canon[canon_k]] = t_item
        else:
            out.append(t_item)
    return out

t3_aliases = {
    "打开审片台": "open_console",
    "Open Web Console": "open_console",
    "查看容器状态与审片台": "status_console",
    "Container Status & Web Console": "status_console",
}
t3_names = (
    {"打开审片台": "Open Web Console", "查看容器状态与审片台": "Container Status & Web Console"}
    if lang_mode == "en"
    else {"Open Web Console": "打开审片台", "Container Status & Web Console": "查看容器状态与审片台"}
)
t3_tpl = load_dict(os.path.join(tmp_dir, "t3.json"))
if t3_tpl:
    for s in t3_tpl.get("scripts", []):
        if isinstance(s, dict):
            if "previewUrl" in s:
                s["previewUrl"] = url
            if s.get("name") in t3_names:
                s["name"] = t3_names[s["name"]]
    cur = load_dict("t3.json")
    if cur:
        for k, v in t3_tpl.items():
            if k != "scripts" and k not in cur:
                cur[k] = v
        cur["scripts"] = merge_by_key(cur.get("scripts"), t3_tpl.get("scripts", []), "name", t3_aliases)
        write_atomic("t3.json", cur)
    else:
        write_atomic("t3.json", t3_tpl)
    print("  [OK] Merged ./t3.json")

launch_aliases = {
    "AI Video Studio 审片台": "studio_console",
    "RibbonReel Web Console": "studio_console",
}
launch_names = (
    {"AI Video Studio 审片台": "RibbonReel Web Console"}
    if lang_mode == "en"
    else {"RibbonReel Web Console": "AI Video Studio 审片台"}
)
launch_tpl = load_dict(os.path.join(tmp_dir, "launch.json"))
if launch_tpl:
    for item in launch_tpl.get("configurations", []):
        if isinstance(item, dict):
            if "url" in item:
                item["url"] = url
            if "port" in item:
                item["port"] = port
            if item.get("name") in launch_names:
                item["name"] = launch_names[item["name"]]
    cur = load_dict(os.path.join(".claude", "launch.json"))
    if cur:
        cur.setdefault("version", launch_tpl.get("version", "0.0.1"))
        cur["configurations"] = merge_by_key(cur.get("configurations"), launch_tpl.get("configurations", []), "name", launch_aliases)
        write_atomic(os.path.join(".claude", "launch.json"), cur)
    else:
        write_atomic(os.path.join(".claude", "launch.json"), launch_tpl)
    print("  [OK] Merged ./.claude/launch.json")

task_aliases = {
    "打开右侧内置审片台 (Simple Browser)": "studio_simple_browser",
    "Open Right-Side Web Console (Simple Browser)": "studio_simple_browser",
}
task_names = (
    {"打开右侧内置审片台 (Simple Browser)": "Open Right-Side Web Console (Simple Browser)"}
    if lang_mode == "en"
    else {"Open Right-Side Web Console (Simple Browser)": "打开右侧内置审片台 (Simple Browser)"}
)
tasks_tpl = load_dict(os.path.join(tmp_dir, "tasks.json"))
if tasks_tpl:
    for t in tasks_tpl.get("tasks", []):
        if isinstance(t, dict) and t.get("label") in task_names:
            t["label"] = task_names[t["label"]]
    for inp in tasks_tpl.get("inputs", []):
        if isinstance(inp, dict) and inp.get("command") == "simpleBrowser.show":
            inp["args"] = url
    cur = load_dict(os.path.join(".vscode", "tasks.json"))
    if cur:
        cur.setdefault("version", tasks_tpl.get("version", "2.0.0"))
        cur["tasks"] = merge_by_key(cur.get("tasks"), tasks_tpl.get("tasks", []), "label", task_aliases)
        cur["inputs"] = merge_by_key(cur.get("inputs"), tasks_tpl.get("inputs", []), "id")
        write_atomic(os.path.join(".vscode", "tasks.json"), cur)
    else:
        write_atomic(os.path.join(".vscode", "tasks.json"), tasks_tpl)
    print("  [OK] Merged ./.vscode/tasks.json")

if token:
    def upsert_mcp(path, extra, url_key="url", mode=0o600, dir_mode=None):
        data = load_dict(path)
        if data is None:
            if os.path.isfile(path):
                shutil.copy2(path, path + ".bak")
            data = {}
        if not isinstance(data.get("mcpServers"), dict):
            data["mcpServers"] = {}
        entry = {url_key: mcp_url, "headers": {"Authorization": "Bearer " + token}}
        entry.update(extra)
        data["mcpServers"]["ai-video"] = entry
        write_atomic(path, data, mode=mode, dir_mode=dir_mode)

    upsert_mcp(".mcp.json", {"type": "http"}, mode=0o600)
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
        upsert_mcp(os.path.join(t3_home, "userdata", "settings.json"), {"enabled": True}, mode=0o600, dir_mode=0o700)
    if os.path.isdir(os.path.join(home, ".codeium", "windsurf")):
        upsert_mcp(os.path.join(home, ".codeium", "windsurf", "mcp_config.json"), {}, url_key="serverUrl", mode=0o600)
PY
else
  for pair in "t3.json:./t3.json" "launch.json:./.claude/launch.json" "tasks.json:./.vscode/tasks.json"; do
    src="${TMP_CFG_DIR}/${pair%%:*}"
    dst="${pair#*:}"
    if [ -s "${src}" ] && [ ! -f "${dst}" ]; then
      mkdir -p "$(dirname "${dst}")"
      cp "${src}" "${dst}"
      echo "  [OK] $(msg "Wrote ${dst}" "已写入安装目录 ${dst}")"
    fi
  done
fi
chmod +x ./doctor.sh ./open-browser.sh 2>/dev/null || true

echo "[OK] $(msg "Upgrade complete; studio is ready at http://127.0.0.1:${PORT}" "升级完成，服务已就绪: http://127.0.0.1:${PORT}")"
echo "$(msg "Tip: MCP handshake automatically updates core rules without re-entering API keys." "提示：MCP 握手也会自动向 AI 客户端下发最新核心规则，无需重配 API Key。")"
