#!/usr/bin/env bash
set -uo pipefail

# Escape hatch: set CURSOR_SKIP_GIT_HYGIENE_HOOK=1 to bypass temporarily
if [[ "${CURSOR_SKIP_GIT_HYGIENE_HOOK:-0}" == "1" ]]; then
  echo '{"permission":"allow"}'
  exit 0
fi

allow() {
  echo '{"permission":"allow"}'
  exit 0
}

deny() {
  local user_msg="$1"
  local agent_msg="$2"
  jq -n --arg um "$user_msg" --arg am "$agent_msg" \
    '{"permission":"deny","user_message":$um,"agent_message":$am}'
  exit 0
}

ask() {
  local user_msg="$1"
  local agent_msg="$2"
  jq -n --arg um "$user_msg" --arg am "$agent_msg" \
    '{"permission":"ask","user_message":$um,"agent_message":$am}'
  exit 0
}

command -v jq >/dev/null 2>&1 || allow
command -v python3 >/dev/null 2>&1 || allow

input="$(cat)"
[[ -n "$input" ]] || allow

python3 - "$input" <<'PY'
import json
import os
import re
import subprocess
import sys

raw = sys.argv[1]
try:
    data = json.loads(raw)
except Exception:
    print('{"permission":"allow"}')
    sys.exit(0)

cmd = data.get("command") or data.get("tool_input", {}).get("command") or ""
cwd = data.get("cwd") or (data.get("workspace_roots") or [os.getcwd()])[0] or os.getcwd()

if not cmd or "git" not in cmd:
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

# Resolve effective repo directory (respect `git -C <dir>` if present)
repo_dir = cwd
m_c = re.search(r"\bgit\s+-C\s+([^\s;|&\"']+|\"[^\"]+\"|'[^']+')", cmd)
if m_c:
    cand = m_c.group(1).strip("\"'")
    if os.path.isdir(cand):
        repo_dir = cand
    elif os.path.isdir(os.path.join(cwd, cand)):
        repo_dir = os.path.join(cwd, cand)

# 1. Block raw `git push --force` / `git push -f` (allow `--force-with-lease`)
if re.search(r"\bgit\s+(?:-C\s+\S+\s+)?push\b", cmd):
    # Remove --force-with-lease / --force-if-includes first, then check if --force or -f remains
    sanitized_push = re.sub(r"--force-(?:with-lease|if-includes)(?:=\S+)?", "", cmd)
    if re.search(r"(?:^|\s)(?:--force|-f)(?:\s|$)", sanitized_push):
        respond(
            "deny",
            "[Git Hygiene Hook] 已拦截裸 `git push --force / -f`，请改用 `--force-with-lease`。",
            "Blocked by guard-git-hygiene hook: raw `git push --force` / `-f` is forbidden. Use `git push --force-with-lease` instead so remote commits are never overwritten blindly."
        )

# 2. Block blind `git add .` / `git add -A` / `git add --all` / `git commit -a`
if re.search(r"\bgit\s+(?:-C\s+\S+\s+)?add\s+(?:-[A-Za-z]*A|--all|\.|\*/?)(?:\s|$|;|&|\|)", cmd) or \
   re.search(r"\bgit\s+(?:-C\s+\S+\s+)?commit\s+(?:-[A-Za-z]*a|--all)(?:\s|$)", cmd):
    respond(
        "deny",
        "[Git Hygiene Hook] 已拦截全量盲目暂存（`git add . / -A / commit -a`），请显式指定本次任务修改的文件路径。",
        "Blocked by guard-git-hygiene hook: blind staging (`git add .`, `git add -A`, `git add --all`, `git commit -a`) is forbidden. Stage only the exact files belonging to this task (`git add <file1> <file2>`)."
    )

# 3. Checks on `git commit`
if re.search(r"\bgit\s+(?:-C\s+\S+\s+)?commit\b", cmd):
    # 3a. `--amend` requires explicit confirmation
    if re.search(r"(?:^|\s)--amend(?:\s|$)", cmd):
        respond(
            "ask",
            "Agent 请求执行 `git commit --amend` 改写上一次提交，是否允许？（若因 hook 失败重提，建议新建 commit 而非 amend）",
            "Policy check: `git commit --amend` requires explicit user approval. Unless the user specifically asked to amend an unpushed commit, create a new commit instead."
        )

    # 3b. Commit message line length <= 100 chars check
    messages = []
    # Match heredoc EOF blocks first
    for m_heredoc in re.finditer(r"<<-?\s*['\"]?(\w+)['\"]?\s*\n([\s\S]*?)\n\1", cmd):
        messages.append(m_heredoc.group(2))
    if not messages:
        for m_flag in re.finditer(r'(?:^|\s)-m\s+(?:"((?:[^"\\]|\\.)*)"|\'([^\']*)\')', cmd):
            msg = m_flag.group(1) if m_flag.group(1) is not None else m_flag.group(2)
            messages.append(msg.replace('\\"', '"').replace("\\n", "\n"))

    full_msg = "\n\n".join(messages).strip()
    if full_msg:
        violating = []
        for idx, line in enumerate(full_msg.splitlines(), 1):
            if len(line) > 100:
                violating.append(f"Line {idx} ({len(line)} chars): {line[:60]}...")
        if violating:
            detail = "; ".join(violating[:3])
            respond(
                "deny",
                f"[Git Hygiene Hook] Commit message 存在单行超过 100 字符（{detail}），已要求 Agent 折行后重试。",
                f"Blocked by guard-git-hygiene hook: commit message lines must be <= 100 characters (to pass commitlint). Offending line(s): {detail}. Wrap lines to <= 100 chars and retry `git commit`."
            )

    # 3c. Inspect staged files in repo_dir for forbidden files, plaintext secrets & paired CHANGELOGs
    try:
        top = subprocess.check_output(
            ["git", "-C", repo_dir, "rev-parse", "--show-toplevel"],
            stderr=subprocess.DEVNULL,
            text=True,
        ).strip()
    except Exception:
        top = ""

    if top and os.path.isdir(top):
        try:
            staged_out = subprocess.check_output(
                ["git", "-C", top, "diff", "--cached", "--name-only", "--diff-filter=ACMR"],
                stderr=subprocess.DEVNULL,
                text=True,
            )
            staged_files = [f.strip() for f in staged_out.splitlines() if f.strip()]
        except Exception:
            staged_files = []

        bad_files = []
        for f in staged_files:
            base = os.path.basename(f)
            if base == ".env" or (base.startswith(".env.") and base not in (".env.example", ".env.sample", ".env.template")):
                bad_files.append(f"{f} (env secret file)")
            elif base.endswith(".docx") or base.endswith(".code-workspace"):
                bad_files.append(f"{f} (local doc/workspace file)")
            elif f == ".cursor" or f.startswith(".cursor/"):
                bad_files.append(f"{f} (personal .cursor config)")

        if bad_files:
            joined = ", ".join(bad_files)
            respond(
                "deny",
                f"[Git Hygiene Hook] 暂存区包含禁止提交的敏感或个人环境文件：{joined}",
                f"Blocked by guard-git-hygiene hook: staged files include forbidden personal/secret files ({joined}). Unstage them (`git reset HEAD <file>`) before committing."
            )

        # Scan staged added lines for high-confidence plaintext tokens/keys
        try:
            diff_text = subprocess.check_output(
                ["git", "-C", top, "diff", "--cached", "-U0"],
                stderr=subprocess.DEVNULL,
                text=True,
            )
        except Exception:
            diff_text = ""

        secret_pat = re.compile(
            r"(-----BEGIN (?:RSA |EC |OPENSSH |PRIVATE )?KEY-----|"
            r"\bgh[pousr]_[A-Za-z0-9]{20,}\b|"
            r"\bsk-(?:proj-)?[A-Za-z0-9]{20,}\b|"
            r"\bxox[baprs]-[A-Za-z0-9-]{20,}\b)"
        )
        for line in diff_text.splitlines():
            if line.startswith("+") and not line.startswith("+++"):
                m_sec = secret_pat.search(line)
                if m_sec:
                    respond(
                        "deny",
                        f"[Git Hygiene Hook] 暂存区新增内容检测到疑似明文密钥（`{m_sec.group(0)[:12]}...`），已拦截提交。",
                        "Blocked by guard-git-hygiene hook: staged diff contains a suspected plaintext credential/private key. Move secrets to `.env` and remove them from staged changes."
                    )

        # Paired bilingual CHANGELOG check (CHANGELOG.md <-> CHANGELOG-EN.md)
        staged_set = set(staged_files)
        missing_pairs = []
        for f in staged_files:
            base = os.path.basename(f)
            parent = os.path.dirname(f)
            if base == "CHANGELOG.md":
                counterpart = os.path.join(parent, "CHANGELOG-EN.md") if parent else "CHANGELOG-EN.md"
                if os.path.exists(os.path.join(top, counterpart)) and counterpart not in staged_set:
                    missing_pairs.append(f"{f} -> missing {counterpart}")
            elif base == "CHANGELOG-EN.md":
                counterpart = os.path.join(parent, "CHANGELOG.md") if parent else "CHANGELOG.md"
                if os.path.exists(os.path.join(top, counterpart)) and counterpart not in staged_set:
                    missing_pairs.append(f"{f} -> missing {counterpart}")

        if missing_pairs:
            pair_msg = "; ".join(missing_pairs)
            respond(
                "deny",
                f"[Git Hygiene Hook] 检测到只暂存了单语 Changelog（{pair_msg}），请同步更新中英双语 Changelog 后再提交。",
                f"Blocked by guard-git-hygiene hook: bilingual changelogs must be updated in lockstep ({pair_msg}). Update and stage both `CHANGELOG.md` and `CHANGELOG-EN.md` before committing."
            )

respond("allow")
PY
