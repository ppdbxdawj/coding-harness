#!/usr/bin/env bash
set -uo pipefail

# Escape hatch: set CURSOR_SKIP_REBASE_HOOK=1 to temporarily bypass
if [[ "${CURSOR_SKIP_REBASE_HOOK:-0}" == "1" ]]; then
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
  jq -n \
    --arg um "$user_msg" \
    --arg am "$agent_msg" \
    '{"permission":"deny","user_message":$um,"agent_message":$am}'
  exit 0
}

# Require jq and git; fail-open if unavailable
command -v jq >/dev/null 2>&1 || allow
command -v git >/dev/null 2>&1 || allow

input="$(cat)"
[[ -n "$input" ]] || allow

session_id="$(printf '%s' "$input" | jq -r '.conversation_id // .session_id // .generation_id // "default"' 2>/dev/null || echo "default")"
target_path="$(printf '%s' "$input" | jq -r '.tool_input.path // .tool_input.file_path // .tool_input.target_file // ""' 2>/dev/null || echo "")"
workspace_root="$(printf '%s' "$input" | jq -r '(.workspace_roots[0] // .cwd // "")' 2>/dev/null || echo "")"

# Resolve target directory from the file being edited first, so edits outside git repos (e.g. /tmp, ~/.cursor) never get blocked
check_dir=""
if [[ -n "$target_path" ]]; then
  if [[ "$target_path" != /* && -n "$workspace_root" ]]; then
    target_path="${workspace_root%/}/$target_path"
  fi
  probe="$target_path"
  while [[ -n "$probe" && "$probe" != "/" ]]; do
    if [[ -d "$probe" ]]; then
      check_dir="$probe"
      break
    fi
    probe="$(dirname "$probe")"
  done
fi

if [[ -z "$check_dir" && -n "$workspace_root" && -d "$workspace_root" ]]; then
  check_dir="$workspace_root"
fi

[[ -n "$check_dir" ]] || allow

# Must be inside a git repository
repo_root="$(git -C "$check_dir" rev-parse --show-toplevel 2>/dev/null || true)"
[[ -n "$repo_root" ]] || allow

git_dir="$(git -C "$repo_root" rev-parse --git-dir 2>/dev/null || true)"
[[ -n "$git_dir" ]] || allow
if [[ "$git_dir" != /* ]]; then
  git_dir="$repo_root/$git_dir"
fi

# Never block while a rebase / merge / cherry-pick / revert is in progress (needed to resolve conflicts!)
if [[ -d "$git_dir/rebase-merge" || -d "$git_dir/rebase-apply" || -f "$git_dir/MERGE_HEAD" || -f "$git_dir/CHERRY_PICK_HEAD" || -f "$git_dir/REVERT_HEAD" ]]; then
  allow
fi

# Must have an origin remote
git -C "$repo_root" remote get-url origin >/dev/null 2>&1 || allow

# Skip detached HEAD (e.g. bisect / tag checkout)
branch="$(git -C "$repo_root" symbolic-ref --short HEAD 2>/dev/null || true)"
[[ -n "$branch" ]] || allow

# Detect origin default branch (prefer master, then main, then origin/HEAD)
base_branch=""
if git -C "$repo_root" show-ref --verify --quiet refs/remotes/origin/master; then
  base_branch="master"
elif git -C "$repo_root" show-ref --verify --quiet refs/remotes/origin/main; then
  base_branch="main"
else
  origin_head="$(git -C "$repo_root" symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null || true)"
  if [[ -n "$origin_head" ]]; then
    base_branch="${origin_head#origin/}"
  fi
fi
[[ -n "$base_branch" ]] || allow

# Smart session + clean-tree throttling
# - New conversation OR branch switch: always check.
# - Same conversation + dirty tracked tree (mid-edit): allow without interrupting in-progress edits.
# - Same conversation + clean tree (e.g. after commit): re-check if >= 15 min since last pass.
cache_dir="/tmp/cursor-rebase-hook-cache"
mkdir -p "$cache_dir" 2>/dev/null || true

hash_str() {
  if command -v shasum >/dev/null 2>&1; then
    printf '%s' "$1" | shasum -a 256 | awk '{print $1}'
  else
    printf '%s' "$1" | cksum | awk '{print $1}'
  fi
}

pass_key="$(hash_str "${repo_root}|${branch}|${session_id}")"
fetch_key="$(hash_str "${repo_root}|${base_branch}")"
pass_file="$cache_dir/pass_${pass_key}"
fetch_file="$cache_dir/fetch_${fetch_key}"

now="$(date +%s)"
recheck_interval=900   # 15 minutes when working tree is clean
fetch_cooldown=60      # avoid hammering network on rapid retries

is_dirty=0
if [[ -n "$(git -C "$repo_root" status --porcelain --untracked-files=no 2>/dev/null || true)" ]]; then
  is_dirty=1
fi

if [[ -f "$pass_file" ]]; then
  last_pass="$(cat "$pass_file" 2>/dev/null || echo 0)"
  age=$((now - last_pass))
  if [[ "$is_dirty" -eq 1 ]]; then
    allow
  fi
  if [[ "$age" -lt "$recheck_interval" ]]; then
    allow
  fi
fi

# Fetch origin/<base_branch> with 8s timeout (throttled by fetch_cooldown)
need_fetch=1
if [[ -f "$fetch_file" ]]; then
  last_fetch="$(cat "$fetch_file" 2>/dev/null || echo 0)"
  if [[ $((now - last_fetch)) -lt "$fetch_cooldown" ]]; then
    need_fetch=0
  fi
fi

if [[ "$need_fetch" -eq 1 ]]; then
  if command -v perl >/dev/null 2>&1; then
    if perl -e 'alarm shift; exec @ARGV' 8 git -C "$repo_root" fetch --no-tags --quiet origin "$base_branch" >/dev/null 2>&1; then
      printf '%s\n' "$now" > "$fetch_file" 2>/dev/null || true
    fi
  else
    if git -C "$repo_root" fetch --no-tags --quiet origin "$base_branch" >/dev/null 2>&1; then
      printf '%s\n' "$now" > "$fetch_file" 2>/dev/null || true
    fi
  fi
fi

# Verify origin/<base_branch> is an ancestor of HEAD
if git -C "$repo_root" merge-base --is-ancestor "origin/$base_branch" HEAD 2>/dev/null; then
  printf '%s\n' "$now" > "$pass_file" 2>/dev/null || true
  allow
fi

behind="$(git -C "$repo_root" rev-list --count "HEAD..origin/$base_branch" 2>/dev/null || echo "?")"
repo_name="$(basename "$repo_root")"

if [[ "$branch" == "$base_branch" ]]; then
  cmd_hint="git pull --rebase origin $base_branch"
else
  cmd_hint="git rebase origin/$base_branch"
fi

if [[ "$is_dirty" -eq 1 ]]; then
  dirty_hint="（检测到当前工作区有未提交改动，请先确认是否需要 git stash / --autostash 或先提交，再执行 ${cmd_hint}）"
else
  dirty_hint="（当前工作区干净，可直接执行 ${cmd_hint}）"
fi

user_msg="[Rebase Hook] 仓库 ${repo_name} 当前分支 ${branch} 落后 origin/${base_branch} 共 ${behind} 个提交，已要求 Agent 先执行 ${cmd_hint} 再修改代码。"
agent_msg="Blocked by preToolUse hook: repository '${repo_name}' (branch '${branch}') is ${behind} commit(s) behind 'origin/${base_branch}'. Before editing any code, run \`git fetch origin ${base_branch} && ${cmd_hint}\` in '${repo_root}'${dirty_hint}. Resolve any rebase conflicts if they occur, then retry the file edit."

deny "$user_msg" "$agent_msg"
