#!/usr/bin/env bash
set -euo pipefail

# Universal Pre-Publish Security & Privacy Audit
# Scans a repository before pushing to a public GitHub remote:
#   1) Plaintext API keys, tokens, and private keys
#   2) Local machine absolute paths (/Users/<user>, /home/<user>)
#   3) Forbidden tracked files (.env, *.code-workspace, *.docx)
#   4) Git commit history author emails (warns if non-noreply / corporate emails appear)
#   5) Custom sensitive regex via PRE_PUBLISH_EXTRA_REGEX env var
#
# Usage:
#   ./scripts/pre-publish-check.sh [target_repo_dir]

TARGET_DIR="${1:-$(pwd)}"
TARGET_DIR="$(cd "${TARGET_DIR}" && pwd)"

echo "=== Pre-Publish Audit: ${TARGET_DIR} ==="

python3 - "${TARGET_DIR}" "${PRE_PUBLISH_EXTRA_REGEX:-}" <<'PY'
import os
import re
import subprocess
import sys

repo_dir = sys.argv[1]
extra_regex = sys.argv[2]

issues = []

# 1. Check tracked files if git repo
is_git = os.path.isdir(os.path.join(repo_dir, ".git"))
if is_git:
    tracked = subprocess.check_output(
        ["git", "-C", repo_dir, "ls-files"], text=True
    ).splitlines()
else:
    tracked = []
    for r, ds, fs in os.walk(repo_dir):
        ds[:] = [d for d in ds if d not in (".git", "node_modules", "dist", "build")]
        for fn in fs:
            tracked.append(os.path.relpath(os.path.join(r, fn), repo_dir))

SECRET_PAT = re.compile(
    r"(-----BEGIN (?:RSA |EC |OPENSSH |PRIVATE )?KEY-----|"
    r"\bgh[pousr]_[A-Za-z0-9]{20,}\b|"
    r"\bsk-(?:proj-)?[A-Za-z0-9]{20,}\b|"
    r"\bAKIA[0-9A-Z]{16}\b|"
    r"\bxox[baprs]-[A-Za-z0-9-]{20,}\b)"
)
# Match real local user paths while ignoring generic placeholders like /Users/<username>/
LOCAL_PATH_PAT = re.compile(r"/(?:Users|home)/(?!<|username\b|user\b|me\b|example\b)[A-Za-z0-9._-]+/")
EXTRA_PAT = re.compile(extra_regex, re.IGNORECASE) if extra_regex else None

for rel in tracked:
    base = os.path.basename(rel)
    if base == ".env" or (base.startswith(".env.") and base not in (".env.example", ".env.sample", ".env.template")):
        issues.append(f"[FORBIDDEN FILE] {rel}")
        continue
    if base.endswith(".code-workspace") or base.endswith(".docx"):
        issues.append(f"[FORBIDDEN FILE] {rel}")
        continue

    fpath = os.path.join(repo_dir, rel)
    if not os.path.isfile(fpath):
        continue
    try:
        with open(fpath, "r", encoding="utf-8") as f:
            text = f.read()
    except UnicodeDecodeError:
        continue

    for idx, line in enumerate(text.splitlines(), 1):
        m_sec = SECRET_PAT.search(line)
        if m_sec:
            issues.append(f"[SECRET] {rel}:{idx}: {m_sec.group(0)[:16]}...")
        # Skip self-references inside the audit script itself
        if rel != "scripts/pre-publish-check.sh":
            m_path = LOCAL_PATH_PAT.search(line)
            if m_path:
                issues.append(f"[LOCAL PATH] {rel}:{idx}: {m_path.group(0)}")
        if EXTRA_PAT:
            m_ext = EXTRA_PAT.search(line)
            if m_ext:
                issues.append(f"[CUSTOM REGEX] {rel}:{idx}: matched '{m_ext.group(0)}'")

# 2. Check git commit history emails
if is_git:
    try:
        authors = subprocess.check_output(
            ["git", "-C", repo_dir, "log", "--format=%an <%ae>"],
            stderr=subprocess.DEVNULL,
            text=True,
        ).splitlines()
        unique_authors = sorted(set(a.strip() for a in authors if a.strip()))
        print(f"Git history authors ({len(unique_authors)}): {', '.join(unique_authors)}")
        for a in unique_authors:
            if not ("users.noreply.github.com" in a or "example.com" in a or "gmail.com" in a or "outlook.com" in a or "icloud.com" in a or "qq.com" in a or "163.com" in a):
                issues.append(f"[GIT AUTHOR EMAIL] Non-personal/corporate email in git history: {a}")
    except Exception:
        pass

if issues:
    print(f"\nFAILED: {len(issues)} issue(s) found:", file=sys.stderr)
    for item in issues[:50]:
        print("  " + item, file=sys.stderr)
    sys.exit(1)

print(f"PASSED: {len(tracked)} tracked files audited, 0 leaks or forbidden files found.")
PY
