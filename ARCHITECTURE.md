# Coding Harness Architecture (5+1 Layers & L0 Tiering)

> **North Star**: The human owns **business goals, key architectural decisions, and risk control**; the agent owns **execution and verifiable delivery**.

Instead of feeding a coding agent one giant prompt and hoping it writes production-ready code from start to finish, this harness structures AI-assisted engineering into **L0 Complexity Tiering + 5 Execution Layers + 1 Continuous Evolution Flywheel**.

---

## 0. L0 Complexity Tiering: Fast Track vs. Spec Track

Not every task deserves heavyweight process ceremony. Before entering the 5 layers, classify the task into one of two tracks:

| Track | When to Use | Path Through the Harness |
|---|---|---|
| **⚡ Fast Track** | `<= 2` files, clear bugfix, copy/style tweak, single tracking field fix, no architectural ambiguity | **L1** (`.mdc` rules + `require-rebase-master.sh`) ➡️ **L3** (direct inline edit) ➡️ **L5** (`scripts/verify-gate.sh` + `guard-git-hygiene.sh`) |
| **🏗️ Spec Track** | Cross-package feature, schema/IDL change, multiple technical options, or ambiguous PRD requirements | **L1** (local context snapshot) ➡️ **L2** (`spec-kit` + human stop-point sign-off) ➡️ **L3 & L4** (implementation + zero-context `Fresh Reviewer`) ➡️ **L5** (`verify-gate.sh` + runtime payload proof) |

---

## 1. Layer 1: Context Engineering (What to Load, When, and How Much)

Treat context window tokens as a strict budget. Give the agent autonomous access to domain context without bloating every turn:

1. **Always-On Code Guardrails (< 30 lines each)**:
   - `.cursor/rules/pre-commit-lint.mdc`
   - `.cursor/rules/feature-scope-isolation.mdc`
   - `.cursor/rules/defensive-data-and-state.mdc`
2. **Hierarchical Repository Memory**:
   - Root `AGENTS.md`: concise (< 100 lines) operational rulebook + local sandbox/mock boot recipe.
   - Package `AGENTS.md` + `agent/memory.md`: chronological architectural and domain decision log.
3. **Fetch Once, Snapshot Locally**:
   - External requirements (PRD docs, embedded tables, unresolved doc comments, IDL diffs) are fetched once at task start and cached in a local git-ignored directory (e.g., `.specs/<slug>/`) so subsequent stages and subagents read local snapshots instead of re-querying remote APIs on every turn.

---

## 2. Layer 2: Spec-Driven Development & Stop-Points Protocol

For **Spec Track** work, the agent produces a two-file contract under `.specs/<feature-slug>/` (`templates/spec-kit/`) before writing production code:

1. **`01-spec-and-stops.md` (Human Decision Surface)**:
   - **Context Snapshot Manifest**: links and local snapshot paths for PRD, TRD, IDL, and tracking sheets.
   - **Stop-Points Table (`Stops / Decisions`)**:
     - **What counts as a Stop-Point**: (a) business or architectural trade-offs, (b) external write operations (posting doc comments, sending messages, mutating remote platform configs), (c) irreversible overrides.
     - **What NEVER counts as a Stop-Point**: facts discoverable from source code, IDL, or docs, or reversible steps with safe defaults.
     - **Persistence**: once answered by the human, the decision is recorded in the table and reused across all later stages — never ask the same question twice.
   - **Acceptance Criteria (`AC-1 .. AC-N`)**: concrete, runnable pass/fail signals.
2. **`02-plan-and-tasks.md` (Execution & Scope Contract)**:
   - **Explicit `Allowed Files to Modify` & `Forbidden Shared Paths`**: machine-checked by `scripts/verify-gate.sh` to prevent spec drift and accidental edits to shared default `else` branches.
   - **Atomic Tasks & Runtime Proof Pack**: step-by-step checklist paired with verification commands and final delivery evidence.

---

## 3. Layer 3: Skills & Tools

High-frequency engineering workflows are packaged as modular, lazy-loaded Agent Skills under `skills/`:

- **Core Engineering & Lifecycle**:
  - `jiangjiang-coding`: cross-project communication gates, working preferences, and the 4-D evolution router.
  - `jiangjiang-project-dev`: 9-stage isolated R&D lifecycle (PRD Review → Review Sync → Tech Design & FE Plan → Branch & Implement → Tech Review & IDL → Tracking 3-Way Audit → Staging Deploy & QA Audit → Observability & One-Pager → Merge & Online Rollout).
  - `codebase-onboarding`: fast architecture map and entrypoint discovery for unfamiliar repositories.
- **Adversarial Review & Hygiene**:
  - `ce-doc-review`: multi-persona parallel review for specs and plans before implementation.
  - `self-adversarial-review`: independent dissent, dimension matrices, and versioned snapshots.
  - `neat-freak`: end-of-session reconciliation of `AGENTS.md`, `docs/`, and `agent/memory.md`.
- **Engineering Writing & Anti-Slop**:
  - `rd-doc-writing`, `technical-doc-writing`, `three-key-doc-writing`, `antislop`.

---

## 4. Layer 4: Pragmatic Agent Orchestration (1 Primary + 2 Specialized Subagents)

Splitting `Planner` and `Developer` into separate context windows in a local IDE causes severe **lossy handoff** (forcing the developer agent to re-read 20 files the planner already understood). Instead, this harness uses **1 Primary Session + 2 Specialized Subagents + Git Worktree Isolation**:

```text
[Parallel Explorer Subagents (Read-Only)]
   │ Broad cross-package search / external repo reconnaissance
   ▼ Returns concise code map to protect primary context window
[Primary Agent: Planner Mode -> Developer Mode (Same Context)]
   │ 1. Drafts 01-spec-and-stops.md + 02-plan-and-tasks.md
   │ 2. Runs ce-doc-review -> Pauses at Stop-Points for Human sign-off
   │ 3. Implements code strictly within Allowed Files to Modify
   │ 4. Loops on scripts/verify-gate.sh until green
   ▼
[Fresh Reviewer Subagent (Zero Chat History Context)]
   │ Fed ONLY: 01-spec-and-stops.md + 02-plan-and-tasks.md + git diff + rules/*.mdc
   │ Hunts for: spec drift, shared-code intrusion, Protobuf/Int64/retry bugs, missing ACs
   ▼
[Verified Delivery Summary -> Human]
```

- **Parallel Task Isolation**: use `scripts/worktree-task.sh create <branch>` to spin up an isolated Git worktree with `.cursor/rules/*.mdc` automatically linked and excluded via `.git/info/exclude`.

---

## 5. Layer 5: Feedback Loop, Quality Gate & Runtime Payload Proof

Code is never "done" when the last edit finishes. The agent must close the verification loop autonomously before reporting back:

1. **Pre-Write & Pre-Commit Deterministic Hooks (`hooks/`)**:
   - `require-rebase-master.sh`: enforces rebasing onto `origin/master` (or `origin/main`) before code edits.
   - `guard-git-hygiene.sh`: blocks raw `--force`, asks on `--amend`, blocks blind `git add -A / .`, blocks staged `.env`/secrets, checks `<= 100` char commit lines in 10ms, and enforces paired bilingual `CHANGELOG` updates.
   - `guard-dependency-mutation.sh`: prompts `ask` before mutating dependencies or lockfiles.
2. **Post-Code Autonomous Verification Loop (`scripts/verify-gate.sh`)**:
   - Compares `git diff --name-only` against `02-plan-and-tasks.md` (`Allowed Files` vs `Forbidden Shared Paths`).
   - Detects modified packages and runs `lint`, `typecheck`, and unit `test` suites automatically.
   - If any check fails, the agent enters a **self-repair loop** (analyze failure → fix → re-run `verify-gate.sh`, capped at 3 attempts before escalating to the human).
3. **Runtime Payload Proof ("A Rendered Page Is Not Proof")**:
   - Staging/release verification requires runtime evidence: actual loaded bundle version, request headers (e.g., lane routing headers), and real tracking/log payloads — never just "the build succeeded" or "the page rendered".

---

## 6. Continuous Evolution: The 4-Dimensional Root-Cause Router

Whenever the agent makes a mistake, requires rework, or is corrected by the human, **do NOT blindly append another paragraph to a prompt file**. Triage the root cause into one of four buckets:

| Root Cause Category | Diagnostic Question | Where It Must Be Codified |
|---|---|---|
| **1. Missing Domain Knowledge** | Did the agent lack project context, historical conventions, or business rules? | Project `AGENTS.md` (< 100 lines) or `agent/memory.md` (dated decision log) |
| **2. Missing Tooling / Connectivity** | Was the agent unable to fetch data, run a sandbox, or automate a repeatable step? | New CLI wrapper, script in `scripts/`, or workflow step in `skills/` |
| **3. Missing Execution Constraint** | Was the rule already written, but the LLM ignored it or took a shortcut? | Deterministic hook in `hooks/*.sh` or file-scoped guardrail in `rules/*.mdc` |
| **4. Missing Verification Gate** | Did a bug slip through because nothing tested or asserted that invariant before delivery? | Unit/integration test, `scripts/verify-gate.sh` check, or runtime probe item |
