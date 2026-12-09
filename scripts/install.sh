#!/usr/bin/env bash
set -euo pipefail

# Idempotent installer for coding-harness -> ~/.cursor/ and project workspaces.
#
# Usage:
#   ./scripts/install.sh                        # install global hooks + skills into ~/.cursor/
#   ./scripts/install.sh --hooks-only           # install only global hooks
#   ./scripts/install.sh --skills-only          # install only global skills
#   ./scripts/install.sh --init-project <dir>   # symlink rules/*.mdc into <dir>/.cursor/rules/
#                                               # and register them in <dir>/.git/info/exclude (zero git status pollution)

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
CURSOR_DIR="${HOME}/.cursor"

INSTALL_HOOKS=1
INSTALL_SKILLS=1
INIT_PROJECT_DIR=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --hooks-only)
      INSTALL_SKILLS=0
      shift
      ;;
    --skills-only)
      INSTALL_HOOKS=0
      shift
      ;;
    --init-project)
      if [[ $# -lt 2 ]]; then
        echo "Error: --init-project requires a target project directory." >&2
        exit 1
      fi
      INIT_PROJECT_DIR="$2"
      shift 2
      ;;
    -h|--help)
      cat <<'EOF'
Usage:
  ./scripts/install.sh                        Install global hooks + skills into ~/.cursor/
  ./scripts/install.sh --hooks-only           Install only global hooks into ~/.cursor/
  ./scripts/install.sh --skills-only          Install only global skills into ~/.cursor/
  ./scripts/install.sh --init-project <dir>   Also symlink rules/*.mdc into <dir>/.cursor/rules/
                                              and add to <dir>/.git/info/exclude (zero git pollution)
EOF
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 1
      ;;
  esac
done

mkdir -p "${CURSOR_DIR}/hooks" "${CURSOR_DIR}/skills"

if [[ "${INSTALL_HOOKS}" -eq 1 ]]; then
  for hook_sh in "${REPO_ROOT}"/hooks/*.sh; do
    hook_name="$(basename "${hook_sh}")"
    cp "${hook_sh}" "${CURSOR_DIR}/hooks/${hook_name}"
    chmod +x "${CURSOR_DIR}/hooks/${hook_name}"
  done

  python3 - "${CURSOR_DIR}/hooks.json" "${REPO_ROOT}/hooks/hooks.json" <<'PY'
import json
import os
import shutil
import sys

dst_path, src_path = sys.argv[1], sys.argv[2]

with open(src_path, "r", encoding="utf-8") as f:
    src_cfg = json.load(f)

if os.path.exists(dst_path):
    shutil.copy2(dst_path, dst_path + ".bak")
    with open(dst_path, "r", encoding="utf-8") as f:
        dst_cfg = json.load(f)
else:
    dst_cfg = {"version": 1, "hooks": {}}

dst_cfg.setdefault("version", 1)
dst_hooks = dst_cfg.setdefault("hooks", {})

for event, entries in src_cfg.get("hooks", {}).items():
    existing = dst_hooks.setdefault(event, [])
    existing_keys = {
        (item.get("command"), item.get("matcher", ""))
        for item in existing
        if isinstance(item, dict)
    }
    # Also update existing entry if command matches
    cmd_to_idx = {
        item.get("command"): idx
        for idx, item in enumerate(existing)
        if isinstance(item, dict)
    }
    for entry in entries:
        key = (entry.get("command"), entry.get("matcher", ""))
        cmd = entry.get("command")
        if key in existing_keys:
            continue
        elif cmd in cmd_to_idx:
            existing[cmd_to_idx[cmd]] = entry
        else:
            existing.append(entry)

with open(dst_path, "w", encoding="utf-8") as f:
    json.dump(dst_cfg, f, indent=2, ensure_ascii=False)
    f.write("\n")

print(f"[install] Merged {len(src_cfg.get('hooks', {}))} hook event group(s) into {dst_path}")
PY
fi

if [[ "${INSTALL_SKILLS}" -eq 1 ]]; then
  for sk_dir in "${REPO_ROOT}"/skills/*/; do
    sk_name="$(basename "${sk_dir}")"
    mkdir -p "${CURSOR_DIR}/skills/${sk_name}"
    rsync -a --delete --exclude '.DS_Store' "${sk_dir}" "${CURSOR_DIR}/skills/${sk_name}/"
    echo "[install] Installed skill: ${sk_name} -> ${CURSOR_DIR}/skills/${sk_name}"
  done
fi

if [[ -n "${INIT_PROJECT_DIR}" ]]; then
  PROJ_DIR="$(cd "${INIT_PROJECT_DIR}" && pwd)"
  mkdir -p "${PROJ_DIR}/.cursor/rules"

  GIT_COMMON_DIR="$(git -C "${PROJ_DIR}" rev-parse --git-common-dir 2>/dev/null || true)"
  EXCLUDE_FILE=""
  if [[ -n "${GIT_COMMON_DIR}" ]]; then
    if [[ "${GIT_COMMON_DIR}" != /* ]]; then
      GIT_COMMON_DIR="${PROJ_DIR}/${GIT_COMMON_DIR}"
    fi
    mkdir -p "${GIT_COMMON_DIR}/info"
    EXCLUDE_FILE="${GIT_COMMON_DIR}/info/exclude"
    touch "${EXCLUDE_FILE}"
  fi

  for mdc in "${REPO_ROOT}"/rules/*.mdc; do
    mdc_name="$(basename "${mdc}")"
    target_mdc="${PROJ_DIR}/.cursor/rules/${mdc_name}"
    rel_rule=".cursor/rules/${mdc_name}"

    # If the project already tracks this exact file in git, keep the tracked file or replace with symlink
    ln -sfn "${mdc}" "${target_mdc}"
    echo "[install] Linked rule: ${target_mdc} -> ${mdc}"

    if [[ -n "${EXCLUDE_FILE}" ]]; then
      if ! grep -qxF "${rel_rule}" "${EXCLUDE_FILE}" 2>/dev/null; then
        printf '\n%s\n' "${rel_rule}" >> "${EXCLUDE_FILE}"
        echo "[install] Added ${rel_rule} to ${EXCLUDE_FILE}"
      fi
    fi
  done
fi

echo "[install] Done!"
