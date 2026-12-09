#!/usr/bin/env bash
set -euo pipefail

# Layer 5: Autonomous Verification & Spec Scope Gate
#
# 1) Compares modified files (`git diff`) against `--plan <02-plan-and-tasks.md>`
#    (`Allowed Files to Modify` & `Forbidden Shared Paths`) to catch Spec Drift.
# 2) Automatically detects affected packages in a monorepo or single-repo and
#    runs package-level `lint`, `typecheck`, and `test` scripts when present.
# 3) Emits a deterministic `VERIFY_GATE: PASSED` or `VERIFY_GATE: FAILED` verdict.
#
# Usage:
#   ./scripts/verify-gate.sh [--repo <dir>] [--base <git_ref>] [--plan <plan_md>] [--skip-tests]

REPO_DIR="$(pwd)"
BASE_REF=""
PLAN_FILE=""
SKIP_TESTS=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --repo)
      REPO_DIR="$2"
      shift 2
      ;;
    --base)
      BASE_REF="$2"
      shift 2
      ;;
    --plan)
      PLAN_FILE="$2"
      shift 2
      ;;
    --skip-tests)
      SKIP_TESTS=1
      shift
      ;;
    -h|--help)
      cat <<'EOF'
Usage:
  ./scripts/verify-gate.sh [--repo <dir>] [--base <git_ref>] [--plan <02-plan-and-tasks.md>] [--skip-tests]
EOF
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 1
      ;;
  esac
done

REPO_ROOT="$(git -C "${REPO_DIR}" rev-parse --show-toplevel 2>/dev/null || true)"
if [[ -z "${REPO_ROOT}" ]]; then
  echo "VERIFY_GATE: FAILED (Not inside a git repository: ${REPO_DIR})" >&2
  exit 1
fi

if [[ -z "${BASE_REF}" ]]; then
  if git -C "${REPO_ROOT}" show-ref --verify --quiet refs/remotes/origin/master; then
    BASE_REF="origin/master"
  elif git -C "${REPO_ROOT}" show-ref --verify --quiet refs/remotes/origin/main; then
    BASE_REF="origin/main"
  else
    BASE_REF="HEAD"
  fi
fi

echo "=== [verify-gate] Repo: ${REPO_ROOT} (base: ${BASE_REF}) ==="

# 1. Collect changed files (committed since merge-base + staged + unstaged tracked)
CHANGED_FILES="$(python3 - "${REPO_ROOT}" "${BASE_REF}" "${PLAN_FILE}" <<'PY'
import fnmatch
import os
import re
import subprocess
import sys

repo_root, base_ref, plan_file = sys.argv[1], sys.argv[2], sys.argv[3]

def git_lines(*args):
    try:
        out = subprocess.check_output(["git", "-C", repo_root, *args], stderr=subprocess.DEVNULL, text=True)
        return [x.strip() for x in out.splitlines() if x.strip()]
    except Exception:
        return []

changed = set()
if base_ref != "HEAD":
    mb = git_lines("merge-base", base_ref, "HEAD")
    if mb:
        changed.update(git_lines("diff", "--name-only", f"{mb[0]}...HEAD"))
changed.update(git_lines("diff", "--name-only"))
changed.update(git_lines("diff", "--cached", "--name-only"))

changed_sorted = sorted(changed)
if not changed_sorted:
    print("NO_CHANGES")
    sys.exit(0)

# Optional Spec Scope Check against 02-plan-and-tasks.md
if plan_file:
    if not os.path.isabs(plan_file):
        plan_file = os.path.join(repo_root, plan_file)
    if not os.path.isfile(plan_file):
        print(f"SCOPE_ERROR: Plan file not found: {plan_file}", file=sys.stderr)
        sys.exit(2)

    with open(plan_file, "r", encoding="utf-8") as f:
        text = f.read()

    def extract_patterns(heading):
        m = re.search(rf"###\s+{re.escape(heading)}\s*\n([\s\S]*?)(?=\n##|\n###|\Z)", text)
        if not m:
            return []
        pats = []
        for line in m.group(1).splitlines():
            for code in re.findall(r"\x60([^\x60]+)\x60", line):
                if not code.startswith("<"):
                    pats.append(code.strip())
        return pats

    allowed = extract_patterns("Allowed Files to Modify")
    forbidden = extract_patterns("Forbidden Shared Paths")

    def matches_any(path, patterns):
        for pat in patterns:
            if pat.endswith("/**"):
                prefix = pat[:-3].rstrip("/")
                if path == prefix or path.startswith(prefix + "/"):
                    return True
            if fnmatch.fnmatch(path, pat):
                return True
        return False

    violations = []
    for fpath in changed_sorted:
        if forbidden and matches_any(fpath, forbidden):
            violations.append(f"  - FORBIDDEN PATH TOUCHED: {fpath}")
        elif allowed and not matches_any(fpath, allowed):
            violations.append(f"  - UNDECLARED FILE (outside Allowed Files to Modify): {fpath}")

    if violations:
        print("SCOPE_ERROR: Spec Drift detected against " + plan_file, file=sys.stderr)
        for v in violations:
            print(v, file=sys.stderr)
        sys.exit(2)

for f in changed_sorted:
    print(f)
PY
)" || {
  echo "VERIFY_GATE: FAILED (Spec Scope Drift check failed — update the Plan or revert out-of-scope edits)" >&2
  exit 1
}

if [[ "${CHANGED_FILES}" == "NO_CHANGES" ]]; then
  echo "No modified tracked files detected."
  echo "VERIFY_GATE: PASSED"
  exit 0
fi

echo "Modified files:"
echo "${CHANGED_FILES}" | sed 's/^/  - /'

# 2. Discover nearest package roots (directories containing package.json) for modified files
PKG_DIRS="$(python3 - "${REPO_ROOT}" "${CHANGED_FILES}" <<'PY'
import os
import sys

repo_root = sys.argv[1]
files = [x.strip() for x in sys.argv[2].splitlines() if x.strip()]

pkg_dirs = set()
for rel in files:
    cur = os.path.dirname(os.path.join(repo_root, rel))
    while cur.startswith(repo_root):
        if os.path.isfile(os.path.join(cur, "package.json")):
            pkg_dirs.add(cur)
            break
        if cur == repo_root:
            break
        cur = os.path.dirname(cur)

for d in sorted(pkg_dirs):
    print(d)
PY
)"

FAILURES=0

if [[ -n "${PKG_DIRS}" ]]; then
  while IFS= read -r pkg_dir; do
    [[ -n "${pkg_dir}" ]] || continue
    rel_pkg="${pkg_dir#${REPO_ROOT}/}"
    [[ "${rel_pkg}" != "${pkg_dir}" ]] || rel_pkg="."

    echo "=== [verify-gate] Checking package: ${rel_pkg} ==="

    # Choose runner: rushx (if inside a rush monorepo), pnpm, yarn, or npm
    RUNNER="npm run"
    if [[ -f "${REPO_ROOT}/rush.json" ]] && command -v rushx >/dev/null 2>&1; then
      RUNNER="rushx"
    elif command -v pnpm >/dev/null 2>&1 && [[ -f "${REPO_ROOT}/pnpm-lock.yaml" || -f "${pkg_dir}/pnpm-lock.yaml" ]]; then
      RUNNER="pnpm run"
    fi

    # Detect available scripts in package.json
    SCRIPTS_TO_RUN="$(python3 - "${pkg_dir}/package.json" "${SKIP_TESTS}" <<'PY'
import json
import sys

pkg_json_path, skip_tests = sys.argv[1], sys.argv[2] == "1"
with open(pkg_json_path, "r", encoding="utf-8") as f:
    scripts = (json.load(f).get("scripts") or {})

ordered = []
for candidate in ("doctor", "lint", "_phase:lint", "typecheck", "type-check", "check-types"):
    if candidate in scripts:
        ordered.append(candidate)
        if candidate in ("lint", "_phase:lint"):
            break

# Deduplicate lint if both exist
if "lint" in ordered and "_phase:lint" in ordered:
    ordered.remove("_phase:lint")

if not skip_tests and "test" in scripts:
    ordered.append("test")

for s in ordered:
    print(s)
PY
)"

    while IFS= read -r script_name; do
      [[ -n "${script_name}" ]] || continue
      echo "--> Running (${rel_pkg}): ${RUNNER} ${script_name}"
      if ! (cd "${pkg_dir}" && ${RUNNER} "${script_name}"); then
        echo "!! FAILED (${rel_pkg}): ${RUNNER} ${script_name}" >&2
        FAILURES=$((FAILURES + 1))
      fi
    done <<< "${SCRIPTS_TO_RUN}"
  done <<< "${PKG_DIRS}"
fi

if [[ "${FAILURES}" -gt 0 ]]; then
  echo "" >&2
  echo "VERIFY_GATE: FAILED (${FAILURES} check(s) failed. Enter self-repair loop: inspect errors -> fix -> re-run verify-gate.sh; escalate to human after 3 failed attempts.)" >&2
  exit 1
fi

echo ""
echo "VERIFY_GATE: PASSED"
