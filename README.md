# Coding Harness

A personal, battle-tested **AI Coding Harness** for Cursor (and compatible agent workflows): deterministic **Hooks**, code-level **Workspace Rules (`.mdc`)**, modular **Engineering Skills**, and **Standard Artifact Templates** that keep coding agents disciplined from PRD review and branch hygiene all the way to release verification and end-of-session knowledge cleanup.

一套沉淀自日常工程实战的 **Cursor AI Coding Harness**：将确定性 **Hooks 硬门禁**、代码级 **`.mdc` 贴身护栏**、模块化 **研发 Skills** 与 **标准产物模板 / 发布前安检脚本** 组装在一起，让 AI 编程助手从需求评审、写代码前强制对齐主干，到实现计划、自对抗 Review、上线验收与会话收尾文档整洁全程受控。

---

## Architecture / 全景结构

```text
coding-harness/
├── hooks/
│   ├── hooks.json                        # Cursor preToolUse + beforeShellExecution config
│   ├── require-rebase-master.sh          # Pre-write Git rebase guard (origin/master or origin/main)
│   ├── guard-git-hygiene.sh              # Git gate: no raw --force, ask on --amend, no blind add,
│   │                                     #   staged secret/.env check, <=100 char msg, paired CHANGELOG
│   └── guard-dependency-mutation.sh      # Smart dependency gate: ask on dep/lockfile mutations
├── rules/
│   ├── pre-commit-lint.mdc               # Explicit Git gate + mandatory lint + new vs pre-existing errors
│   ├── feature-scope-isolation.mdc       # Zero intrusion into shared code & default `else` branches
│   └── defensive-data-and-state.mdc      # No silent fallbacks, Protobuf 0-value trap, Int64 & retry parity
├── skills/
│   ├── coding-rules/                     # Core cross-project coding habits & self-update protocol
│   ├── project-dev-workflow/             # 9-stage isolated R&D workflow (PRD -> Plan -> Code -> QA -> Release)
│   ├── ce-doc-review/                    # Multi-persona parallel adversarial review for plans & PRDs
│   ├── self-adversarial-review/          # Multi-dimension self-adversarial review protocol
│   ├── neat-freak/                       # End-of-session docs & knowledge-base cleanup
│   ├── codebase-onboarding/              # Fast architecture map & entrypoint discovery for new repos
│   ├── rd-doc-writing/                   # Engineering design doc & SOP writing standards
│   ├── technical-doc-writing/            # Goal-first, thesis-driven technical & decision doc writing
│   ├── three-key-doc-writing/            # Reader-oriented, structured, plain-language writing
│   └── antislop/                         # Detect and eliminate AI-generated writing patterns
├── templates/
│   ├── fe-plan.template.md               # Standard reviewable AI implementation plan skeleton
│   ├── .env.example                      # Empty-value, zero-fake-placeholder environment variable template
│   └── project-memory/
│       ├── AGENTS.md                     # Operational rulebook (<100 lines, not a changelog)
│       └── agent/memory.md               # Chronological architectural & domain decision log
└── scripts/
    ├── install.sh                        # Idempotent global installer + zero-git-pollution project rule linker
    └── pre-publish-check.sh              # Pre-publish audit (secrets, local paths, git author emails)
```

---

## 1. Deterministic Hooks (`hooks/`)

| Hook Script | Event & Matcher | What It Enforces |
|---|---|---|
| **`require-rebase-master.sh`** | `preToolUse` (`Write\|StrReplace\|Edit\|MultiEdit\|ApplyPatch`) | Ensures the current branch includes `origin/master` (or `origin/main`) before code edits. Includes smart monorepo throttling (never interrupts dirty mid-edit trees, allows conflict resolution during rebase/merge, fails open on network timeouts). |
| **`guard-git-hygiene.sh`** | `beforeShellExecution` (`git `) | ① Denies raw `git push --force / -f` (requires `--force-with-lease`)<br>② Prompts `ask` on `git commit --amend`<br>③ Denies blind `git add . / -A / commit -a` (requires explicit file paths)<br>④ Blocks staged `.env`, `*.docx`, `*.code-workspace`, `.cursor/`, and plaintext tokens/keys<br>⑤ Enforces commit message lines `<= 100` chars in 10ms before slow pre-commit hooks run<br>⑥ Enforces paired updates when both `CHANGELOG.md` and `CHANGELOG-EN.md` exist |
| **`guard-dependency-mutation.sh`** | `beforeShellExecution` & `preToolUse` | Prompts `ask` when adding/upgrading packages via CLI (`npm i <pkg>`, `pnpm add`, `rush add`, etc.) or modifying dependency fields in `package.json` / lockfiles, while allowing normal `"scripts"` edits. |

---

## 2. Workspace Rules (`rules/*.mdc`)

Compact (< 25 lines) code-level guardrails designed for `.cursor/rules/`:

- **`pre-commit-lint.mdc`** (`alwaysApply: true`): Do not touch Git unless asked; run lint before commit; distinguish newly introduced errors from pre-existing repo issues.
- **`feature-scope-isolation.mdc`** (`globs: "**/*.{ts,tsx,js,jsx,vue,py,go}"`): Never alter default behavior of shared components/utilities; isolate new feature logic inside `if (isNewFeature)` guards without touching existing default `else` branches.
- **`defensive-data-and-state.mdc`** (`globs: "**/*.{ts,tsx,js,jsx}"`): Never mask missing inputs with fake defaults; avoid `??` on Protobuf zero-default numeric/string fields; normalize `Int64` IDs with `String(id)`; never mutate state objects in place; keep primary and retry paths in lockstep.

---

## 3. Engineering Skills (`skills/`)

- **Workflow & Review**: `coding-rules`, `project-dev-workflow` (Stages 1–9), `ce-doc-review`, `self-adversarial-review`, `neat-freak`, `codebase-onboarding`.
- **Engineering Documentation & Anti-Slop**: `rd-doc-writing`, `technical-doc-writing`, `three-key-doc-writing`, `antislop`.

---

## 4. Templates & Pre-Publish Audit (`templates/` & `scripts/`)

- **`templates/fe-plan.template.md`**: Reviewable implementation plan template with explicit non-goals, file map, and runnable verification gates.
- **`templates/project-memory/`**: Dual-file starter (`AGENTS.md` operational rulebook + `agent/memory.md` decision log).
- **`templates/.env.example`**: Clean credential template with empty values (no fake placeholders).
- **`scripts/pre-publish-check.sh`**: Scans tracked files and git history for plaintext keys, local `/Users/<name>/` paths, forbidden `.env`/`.docx` files, and corporate git author emails before pushing to public GitHub remotes.

---

## Quick Install / 一键安装

```bash
git clone https://github.com/ppdbxdawj/coding-harness.git
cd coding-harness

# 1. Install global hooks + skills into ~/.cursor/
#    (safely merges ~/.cursor/hooks.json with automatic .bak backup)
./scripts/install.sh

# 2. Attach .mdc rules to any project workspace with ZERO git status pollution
#    (symlinks rules/*.mdc into <project>/.cursor/rules/ and registers them in <project>/.git/info/exclude)
./scripts/install.sh --init-project /path/to/your/project

# 3. Run pre-publish security & privacy audit before pushing any repo to public GitHub
./scripts/pre-publish-check.sh /path/to/your/repo
```

---

## License

MIT
