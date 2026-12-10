# Coding Harness

A personal, battle-tested **5+1 Layer AI Coding Harness** for Cursor (and compatible agent workflows): **L0 Complexity Tiering**, **Context Engineering (`.mdc` + local snapshots)**, **Spec-Driven Development (`spec-kit` + Stop-Points)**, **Modular Engineering Skills**, **Pragmatic Agent Orchestration (`Fresh Reviewer` + Git Worktrees)**, **Autonomous Verification Gates (`verify-gate.sh`)**, and a **4-Dimensional Evolution Router**.

一套沉淀自日常工程实战的 **5+1 层 Cursor AI Coding Harness**：人主要负责**业务目标、关键技术决策和风险控制**，Agent 负责**具体执行与可验证交付**。详见完整架构设计文档 👉 **[`ARCHITECTURE.md`](ARCHITECTURE.md)**。

---

## Architecture / 5+1 层全景结构

```text
coding-harness/
├── ARCHITECTURE.md                      # 5+1 Layer methodology, L0 tiering, Stop-Points & 4-D evolution
├── README.md                            # Quick reference & installation guide
├── hooks/                               # [L5 Execution Constraints] Deterministic pre-write & git gates
│   ├── hooks.json                       #   Cursor preToolUse + beforeShellExecution config
│   ├── require-rebase-master.sh         #   Pre-write Git rebase guard (origin/master or origin/main)
│   ├── guard-git-hygiene.sh             #   Git gate: no raw --force, ask on --amend, no blind add,
│   │                                    #     staged secret/.env check, <=100 char msg, paired CHANGELOG
│   └── guard-dependency-mutation.sh     #   Smart dependency gate: ask on dep/lockfile mutations
├── rules/                               # [L1 Context Engineering] File-scoped code guardrails (.mdc)
│   ├── pre-commit-lint.mdc              #   Explicit Git gate + mandatory lint + new vs pre-existing errors
│   ├── feature-scope-isolation.mdc      #   Zero intrusion into shared code & default `else` branches
│   └── defensive-data-and-state.mdc     #   No silent fallbacks, Protobuf 0-value trap, Int64 & retry parity
├── templates/                           # [L1 & L2 Spec-Driven Dev] Contracts, Stop-Points & Memory
│   ├── spec-kit/                        #   OpenSpec + Stop-Points two-file contract
│   │   ├── 01-spec-and-stops.md         #     Context snapshot manifest + Stop-Points table + ACs
│   │   └── 02-plan-and-tasks.md         #     Allowed/Forbidden file scope + atomic tasks + Proof Pack
│   ├── fe-plan.template.md              #   Single-file lightweight implementation plan template
│   ├── .env.example                     #   Empty-value, zero-fake-placeholder env template
│   └── project-memory/
│       ├── AGENTS.md                    #   Operational rulebook (<100 lines) + Sandbox/Mock smoke recipe
│       └── agent/memory.md              #   Chronological architectural & domain decision log
├── orchestration/                       # [L4 Agent Orchestration] 1 Primary + 2 Specialized Subagents
│   └── fresh-reviewer-playbook.md       #   Zero-context Fresh Reviewer prompt & Parallel Explorer rules
├── skills/                              # [L3 Skills & Tools + Evolution] 11 modular Agent Skills
│   ├── jiangjiang-coding/               #   Core habits, L0 tiering, Stop-Points & 4-D evolution router
│   ├── jiangjiang-project-dev/          #   9-stage isolated R&D workflow (PRD -> Plan -> Code -> Release)
│   ├── model-cast/                      #   Cognitive role casting & spec-bound cross-family tribunal
│   ├── ce-doc-review/                   #   Multi-persona parallel adversarial review for plans & PRDs
│   ├── self-adversarial-review/         #   Multi-dimension self-adversarial review protocol
│   ├── neat-freak/                      #   End-of-session docs & 4-D root-cause cleanup
│   ├── codebase-onboarding/             #   Fast architecture map & entrypoint discovery
│   ├── rd-doc-writing/                  #   Engineering design doc & SOP writing standards
│   ├── technical-doc-writing/           #   Goal-first, thesis-driven technical & decision doc writing
│   ├── three-key-doc-writing/           #   Reader-oriented, structured, plain-language writing
│   └── antislop/                        #   Detect and eliminate AI-generated writing patterns
└── scripts/                             # [L4 & L5 Automation & Quality Gates]
    ├── install.sh                       #   Idempotent global installer + zero-git-pollution rule linker
    ├── verify-gate.sh                   #   Autonomous verification loop (Spec scope drift + pkg lint/test)
    ├── worktree-task.sh                 #   Git Worktree isolation manager with auto .mdc linking
    └── pre-publish-check.sh             #   Pre-publish security & privacy audit
```

---

## Key Design Highlights / 核心设计亮点

### 0. L0 Complexity Tiering (`Fast Track` vs. `Spec Track`)
- **⚡ Fast Track (`<= 2` files, clear bug/tweak)**: skips heavyweight specs and multi-agent handoffs; runs `.mdc` guardrails ➡️ direct edit ➡️ `scripts/verify-gate.sh`.
- **🏗️ Spec Track (cross-package feature, schema change, architectural trade-offs)**: runs the full `spec-kit` contract ➡️ human Stop-Point sign-off ➡️ implementation ➡️ zero-context `Fresh Reviewer` ➡️ Runtime Proof Pack.

### 1. Stop-Points Protocol (`templates/spec-kit/01-spec-and-stops.md`)
- Never interrupt the human for facts discoverable from source code, IDL, or docs.
- Only stop for: **(1) business/architectural forks**, **(2) external write operations** (comments, messages, remote config mutations), or **(3) irreversible overrides**.
- Answered decisions are persisted in the Spec and reused across all stages.

### 2. Lossless Orchestration (`orchestration/fresh-reviewer-playbook.md`)
- Keeps `Planner ➡️ Developer` in the **same primary session** to eliminate lossy markdown handoffs.
- Spawns isolated subagents only where fresh context helps: **`Parallel Explorer`** (broad read-only search) and **`Fresh Reviewer`** (post-coding zero-history adversarial audit fed only `Spec + Plan + git diff + Rules`).
- Isolates concurrent tasks on disk via `scripts/worktree-task.sh`.

### 3. Autonomous Verification & Runtime Payload Proof (`scripts/verify-gate.sh`)
- Checks `git diff` against `Allowed Files to Modify` & `Forbidden Shared Paths` in `02-plan-and-tasks.md`.
- Automatically runs package-level `doctor / lint / typecheck / test` across modified packages.
- Enforces **"A rendered page is not proof"**: staging/release verification requires actual loaded bundle versions, request headers, and runtime tracking/log payloads.

### 4. The 4-Dimensional Evolution Router
When the agent makes a mistake, route the fix by root cause instead of bloating prompts:
1. **Missing Domain Knowledge** ➡️ `AGENTS.md` / `agent/memory.md`
2. **Missing Tooling** ➡️ `scripts/` / CLI wrapper / `skills/`
3. **Missing Execution Constraint (LLM ignored a rule)** ➡️ `hooks/*.sh` / `rules/*.mdc`
4. **Missing Verification Gate (bug slipped through)** ➡️ unit test / `scripts/verify-gate.sh`

---

## Quick Usage / 快速上手

```bash
git clone https://github.com/ppdbxdawj/coding-harness.git
cd coding-harness

# 1. Install global hooks + skills into ~/.cursor/
./scripts/install.sh

# 2. Link .mdc rules into a project with ZERO git status pollution (.git/info/exclude)
./scripts/install.sh --init-project /path/to/your/project

# 3. Create an isolated Git Worktree for a parallel feature (auto-links .mdc rules)
./scripts/worktree-task.sh create feat/my-feature

# 4. Run autonomous Spec-scope + package lint/typecheck/test gate before claiming done
./scripts/verify-gate.sh --repo /path/to/your/project --plan .specs/my-feature/02-plan-and-tasks.md

# 5. Audit any repo before pushing to public GitHub
./scripts/pre-publish-check.sh /path/to/your/repo
```

---

## License

MIT
