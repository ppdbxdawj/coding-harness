# Coding Harness

A personal, battle-tested **AI Coding Harness** for Cursor (and compatible agent workflows): deterministic **Hooks** + modular **Engineering Skills** that keep coding agents disciplined from PRD review and branch hygiene all the way to release verification and end-of-session knowledge cleanup.

一套沉淀自日常工程实战的 **Cursor AI Coding Harness**：将确定性 **Hooks 门禁** 与模块化 **研发 Skills** 组装在一起，让 AI 编程助手从需求评审、写代码前强制对齐主干，到实现计划、自对抗 Review、上线验收与会话收尾文档整洁全程受控。

---

## Architecture / 组件总览

```text
coding-harness/
├── hooks/
│   ├── hooks.json                     # Cursor preToolUse config snippet
│   └── require-rebase-master.sh       # Pre-write Git rebase guard (origin/master or origin/main)
├── skills/
│   ├── coding-rules/                  # Cross-project coding habits, scope gates & self-update protocol
│   ├── project-dev-workflow/          # 9-stage isolated R&D workflow (PRD -> Plan -> Code -> QA -> Release)
│   ├── neat-freak/                    # End-of-session docs & knowledge-base cleanup
│   └── self-adversarial-review/       # Multi-dimension self-adversarial review protocol
└── scripts/
    └── install.sh                     # Idempotent installer (safely merges ~/.cursor/hooks.json)
```

---

## 1. Hooks

### `hooks/require-rebase-master.sh` (`preToolUse`)

Automatically enforces **"always rebase onto `origin/master` (or `origin/main`) before writing code"** without breaking active monorepo workflows:

- **Triggers on file writes only** (`matcher: "Write|StrReplace|Edit|MultiEdit|ApplyPatch"`).
- **Safe deny-and-instruct mode**: when the current branch is behind `origin/master`, it denies the write and instructs the agent to run `git rebase origin/master` visibly (so conflicts are properly resolved instead of silently aborting or breaking the working tree).
- **Monorepo-friendly smart throttling**:
  - **New conversation / branch switch**: always runs a fresh `git fetch` + ancestry check (`git merge-base --is-ancestor`).
  - **Same session + dirty tree (mid-edit)**: never interrupts an in-progress multi-file edit just because upstream moved 5 minutes later.
  - **Same session + clean tree (e.g. after commit)**: re-checks once every 15 minutes.
  - **Conflict resolution safe**: automatically allows edits whenever `.git/rebase-merge`, `MERGE_HEAD`, or `CHERRY_PICK_HEAD` is active.
  - **Non-git safe**: resolves the Git root from the target file path first, so writing to `/tmp` or non-repo configs never triggers false blocks.
  - **Fail-open on network issues**: 8-second fetch timeout + 60-second fetch cooldown; bypass anytime with `CURSOR_SKIP_REBASE_HOOK=1`.

---

## 2. Engineering Skills

| Skill | Focus | Highlights |
|---|---|---|
| [`skills/coding-rules`](skills/coding-rules/SKILL.md) | **Core Coding & Collaboration Rules** | Bilingual output, option-based confirmation gates, strict scope restraint, sourced assertions, Git/changelog hygiene, plan-writing standards, and an always-on self-update protocol. |
| [`skills/project-dev-workflow`](skills/project-dev-workflow/SKILL.md) | **9-Stage Isolated R&D Workflow** | Strict stage boundaries with lazy-loaded stage references: PRD Review → Review Sync → Tech Design & AI FE Plan → Branch & Implement → Tech Review & IDL → Tracking 3-Way Audit → Staging Deploy & QA Audit → Observability & One-Pager → Merge & Online Rollout. |
| [`skills/self-adversarial-review`](skills/self-adversarial-review/SKILL.md) | **Self-Adversarial Review** | Breaks sycophantic confirmation bias during design, planning, and implementation via independent dissent, dimension matrices, ranked real gaps, and versioned snapshots. |
| [`skills/neat-freak`](skills/neat-freak/SKILL.md) | **End-of-Session Knowledge Cleanup** | Reconciles project docs (`CLAUDE.md` / `AGENTS.md`), architecture notes, and memory files at session end without letting instruction files bloat into changelogs. |

---

## Quick Install / 一键安装

```bash
git clone https://github.com/ppdbxdawj/coding-harness.git
cd coding-harness

# Install both hooks and skills into ~/.cursor/
# (safely merges ~/.cursor/hooks.json with automatic .bak backup)
./scripts/install.sh

# Or install selectively:
./scripts/install.sh --hooks-only
./scripts/install.sh --skills-only
```

### Requirements

- `bash`, `git`, `jq`, `python3`, `rsync`
- Cursor (or any agent harness supporting Cursor-compatible `hooks.json` & Agent Skills)

---

## Customization / 自定义扩展

1. **Add repo-specific rules**: add `references/<your-repo>.md` under `skills/coding-rules/` and register a row in §3.2 of `skills/coding-rules/SKILL.md`.
2. **Tune rebase re-check interval**: edit `recheck_interval` (default `900` seconds) or `fetch_cooldown` (default `60` seconds) inside `hooks/require-rebase-master.sh`.
3. **Disable hook temporarily**: export `CURSOR_SKIP_REBASE_HOOK=1` in your shell environment.

---

## License

MIT
