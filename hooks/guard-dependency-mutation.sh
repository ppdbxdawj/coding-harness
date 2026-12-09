#!/usr/bin/env bash
set -uo pipefail

# Escape hatch: set CURSOR_SKIP_DEP_GUARD_HOOK=1 to bypass temporarily
if [[ "${CURSOR_SKIP_DEP_GUARD_HOOK:-0}" == "1" ]]; then
  echo '{"permission":"allow"}'
  exit 0
fi

allow() {
  echo '{"permission":"allow"}'
  exit 0
}

command -v python3 >/dev/null 2>&1 || allow

input="$(cat)"
[[ -n "$input" ]] || allow

python3 - "$input" <<'PY'
import json
import os
import re
import sys

raw = sys.argv[1]
try:
    data = json.loads(raw)
except Exception:
    print('{"permission":"allow"}')
    sys.exit(0)

def respond(permission, user_msg=None, agent_msg=None):
    out = {"permission": permission}
    if user_msg:
        out["user_message"] = user_msg
    if agent_msg:
        out["agent_message"] = agent_msg
    print(json.dumps(out, ensure_ascii=False))
    sys.exit(0)

# Case 1: Shell command execution (`beforeShellExecution` or `preToolUse: Shell`)
cmd = data.get("command") or data.get("tool_input", {}).get("command") or ""
if cmd:
    # Match package-mutating commands (adding/removing/upgrading packages)
    # Note: plain `npm install` / `pnpm install` / `yarn` / `rush install` / `rush update` without package args is allowed.
    mutating_patterns = [
        r"\b(?:npm|pnpm|yarn|bun)\s+(?:add|remove|uninstall|upgrade|up|update)\b",
        r"\bnpm\s+(?:i|install)\s+(?!-(?:D|-save-dev|-g|-global)?\s*$)(?:-[A-Za-z-]+\s+)*[@a-zA-Z0-9._/-]+",
        r"\brush\s+(?:add|update\s+--full)\b",
        r"\bpip3?\s+install\s+(?!-r\b)",
        r"\bpoetry\s+(?:add|remove|update)\b",
        r"\bcargo\s+(?:add|remove|update)\b",
        r"\bgo\s+get\s+[^\s]+",
    ]
    for pat in mutating_patterns:
        if re.search(pat, cmd):
            respond(
                "ask",
                f"[Dependency Guard] Agent 请求执行依赖变更命令：`{cmd[:100]}`，是否允许？",
                "Policy check: Adding, upgrading, or downgrading dependencies requires explicit user approval and rationale."
            )
    respond("allow")

# Case 2: File edit (`preToolUse` on Write / StrReplace / Edit / MultiEdit / ApplyPatch)
tool_input = data.get("tool_input") or {}
target_path = (
    tool_input.get("path")
    or tool_input.get("file_path")
    or tool_input.get("target_file")
    or ""
)
base = os.path.basename(target_path)

LOCKFILES = {
    "pnpm-lock.yaml",
    "package-lock.json",
    "yarn.lock",
    "bun.lockb",
    " shrinkwrap.yaml",
    "rush.json",
    "Cargo.lock",
    "poetry.lock",
    "go.sum",
}

if base in LOCKFILES:
    respond(
        "ask",
        f"[Dependency Guard] Agent 请求直接修改锁文件或工程配置 `{base}`，是否允许？",
        f"Policy check: Directly modifying `{base}` requires explicit user confirmation."
    )

if base == "package.json":
    # Inspect whether dependency blocks are being touched (allow pure `scripts` edits!)
    dep_key_pat = re.compile(
        r'"(?:dependencies|devDependencies|peerDependencies|optionalDependencies|resolutions|overrides|pnpm)"\s*:'
    )
    old_str = tool_input.get("old_string") or ""
    new_str = tool_input.get("new_string") or tool_input.get("contents") or ""
    combined = f"{old_str}\n{new_str}"

    # If it's a full file Write (`contents`), compare dependency sections against existing package.json if present
    if "contents" in tool_input and os.path.isfile(target_path):
        try:
            with open(target_path, "r", encoding="utf-8") as f:
                existing_pkg = json.load(f)
            new_pkg = json.loads(tool_input.get("contents") or "{}")
            dep_fields = (
                "dependencies",
                "devDependencies",
                "peerDependencies",
                "optionalDependencies",
                "resolutions",
                "overrides",
            )
            changed_fields = [
                k for k in dep_fields if existing_pkg.get(k) != new_pkg.get(k)
            ]
            if changed_fields:
                respond(
                    "ask",
                    f"[Dependency Guard] Agent 请求修改 `{target_path}` 中的依赖字段（{', '.join(changed_fields)}），是否允许？",
                    f"Policy check: Modifying {', '.join(changed_fields)} in `package.json` requires explicit user approval."
                )
            respond("allow")
        except Exception:
            pass

    # For StrReplace / partial edits: check if dependency keys appear or semver specifiers are being changed
    if dep_key_pat.search(combined) or re.search(r'"\s*:\s*"[\^~>=<]*\d+\.\d+\.\d+', combined):
        # Exclude pure `"version": "x.y.z"` package version bump if not a dependency? Still worth asking!
        respond(
            "ask",
            f"[Dependency Guard] Agent 请求修改 `{target_path}` 中的依赖版本配置，是否允许？",
            "Policy check: Upgrading, downgrading, or adding dependencies in `package.json` requires explicit user approval."
        )

respond("allow")
PY
