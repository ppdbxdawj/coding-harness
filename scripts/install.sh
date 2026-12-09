#!/usr/bin/env bash
set -euo pipefail

# Idempotent installer for coding-harness -> ~/.cursor/
# Preserves all existing hooks in ~/.cursor/hooks.json and never duplicates entries.
#
# Usage:
#   ./scripts/install.sh               # install hooks + skills
#   ./scripts/install.sh --hooks-only  # install only the rebase guard hook
#   ./scripts/install.sh --skills-only # install only the skills

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
CURSOR_DIR="${HOME}/.cursor"

INSTALL_HOOKS=1
INSTALL_SKILLS=1

for arg in "$@"; do
  case "$arg" in
    --hooks-only)  INSTALL_SKILLS=0 ;;
    --skills-only) INSTALL_HOOKS=0 ;;
    -h|--help)
      echo "Usage: $0 [--hooks-only | --skills-only]"
      exit 0
      ;;
    *)
      echo "Unknown option: $arg" >&2
      exit 1
      ;;
  esac
done

mkdir -p "${CURSOR_DIR}/hooks" "${CURSOR_DIR}/skills"

if [[ "${INSTALL_HOOKS}" -eq 1 ]]; then
  cp "${REPO_ROOT}/hooks/require-rebase-master.sh" "${CURSOR_DIR}/hooks/require-rebase-master.sh"
  chmod +x "${CURSOR_DIR}/hooks/require-rebase-master.sh"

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
    existing_cmds = {item.get("command") for item in existing if isinstance(item, dict)}
    for entry in entries:
        if entry.get("command") not in existing_cmds:
            existing.append(entry)

with open(dst_path, "w", encoding="utf-8") as f:
    json.dump(dst_cfg, f, indent=2, ensure_ascii=False)
    f.write("\n")

print(f"[install] Merged hooks into {dst_path}")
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

echo "[install] Done! Reload Cursor (or check Settings -> Hooks) if hooks do not appear immediately."
