#!/usr/bin/env bash
set -euo pipefail

# Layer 4: Git Worktree Isolation Helper
# Creates, lists, or removes isolated Git worktrees for parallel agent tasks,
# automatically linking the harness `.cursor/rules/*.mdc` into the worktree
# and registering them in `.git/info/exclude` (zero git status pollution).
#
# Usage:
#   ./scripts/worktree-task.sh create <branch_name> [base_ref]
#   ./scripts/worktree-task.sh list
#   ./scripts/worktree-task.sh remove <branch_name_or_path>

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HARNESS_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

ACTION="${1:-}"
if [[ -z "${ACTION}" || "${ACTION}" == "-h" || "${ACTION}" == "--help" ]]; then
  cat <<'EOF'
Usage:
  ./scripts/worktree-task.sh create <branch_name> [base_ref]
  ./scripts/worktree-task.sh list
  ./scripts/worktree-task.sh remove <branch_name_or_path>
EOF
  exit 0
fi

REPO_ROOT="$(git rev-parse --show-toplevel 2>/dev/null || true)"
if [[ -z "${REPO_ROOT}" ]]; then
  echo "Error: Must be run inside a Git repository." >&2
  exit 1
fi

REPO_NAME="$(basename "${REPO_ROOT}")"
WORKTREES_BASE="$(dirname "${REPO_ROOT}")/${REPO_NAME}-worktrees"

case "${ACTION}" in
  create)
    BRANCH="${2:-}"
    BASE_REF="${3:-}"
    if [[ -z "${BRANCH}" ]]; then
      echo "Error: create requires <branch_name>." >&2
      exit 1
    fi

    if [[ -z "${BASE_REF}" ]]; then
      if git -C "${REPO_ROOT}" show-ref --verify --quiet refs/remotes/origin/master; then
        BASE_REF="origin/master"
        git -C "${REPO_ROOT}" fetch --no-tags --quiet origin master || true
      elif git -C "${REPO_ROOT}" show-ref --verify --quiet refs/remotes/origin/main; then
        BASE_REF="origin/main"
        git -C "${REPO_ROOT}" fetch --no-tags --quiet origin main || true
      else
        BASE_REF="HEAD"
      fi
    fi

    SLUG="$(echo "${BRANCH}" | tr '/:' '--')"
    TARGET_WT="${WORKTREES_BASE}/${SLUG}"
    mkdir -p "${WORKTREES_BASE}"

    if git -C "${REPO_ROOT}" show-ref --verify --quiet "refs/heads/${BRANCH}"; then
      git -C "${REPO_ROOT}" worktree add "${TARGET_WT}" "${BRANCH}"
    else
      git -C "${REPO_ROOT}" worktree add -b "${BRANCH}" "${TARGET_WT}" "${BASE_REF}"
    fi

    # Automatically link harness .mdc rules into the new worktree with zero git pollution
    "${HARNESS_ROOT}/scripts/install.sh" --hooks-only --init-project "${TARGET_WT}" >/dev/null
    echo "[worktree-task] Created isolated worktree at: ${TARGET_WT} (branch: ${BRANCH}, base: ${BASE_REF})"
    ;;

  list)
    git -C "${REPO_ROOT}" worktree list
    ;;

  remove)
    TARGET="${2:-}"
    if [[ -z "${TARGET}" ]]; then
      echo "Error: remove requires <branch_name_or_path>." >&2
      exit 1
    fi
    if [[ -d "${TARGET}" ]]; then
      WT_PATH="${TARGET}"
    else
      SLUG="$(echo "${TARGET}" | tr '/:' '--')"
      WT_PATH="${WORKTREES_BASE}/${SLUG}"
    fi
    git -C "${REPO_ROOT}" worktree remove "${WT_PATH}"
    git -C "${REPO_ROOT}" worktree prune
    echo "[worktree-task] Removed worktree: ${WT_PATH}"
    ;;

  *)
    echo "Unknown action: ${ACTION}" >&2
    exit 1
    ;;
esac
