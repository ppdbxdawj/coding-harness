<div align="center">

# Coding Harness

**English** · [简体中文](./README.zh-CN.md)

> A 5+1 Layer AI Coding Harness for Cursor and compatible coding agents.<br/>
> Humans own goals, key decisions, and risk control; agents own contract-bound execution and verifiable delivery.

[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](./LICENSE)
[![Architecture](https://img.shields.io/badge/Architecture-5%2B1%20Layers-blue)](./ARCHITECTURE.md)
[![Skills](https://img.shields.io/badge/Skills-11-10B981)](#bundled-skills)
[![Agent Skills](https://img.shields.io/badge/Agent%20Skills-Standard-8B5CF6)](https://agentskills.io)
[![Compatible](https://img.shields.io/badge/Cursor%20%7C%20Claude%20Code%20%7C%20Codex-Ready-111827)](#quick-start)

</div>

---

Instead of stuffing every instruction into one giant prompt and hoping the model behaves, **Coding Harness** separates AI-assisted software engineering into **L0 Complexity Tiering**, **5 Execution Layers** (Context, Spec, Skills, Orchestration, Verification), and a **4-Dimensional Evolution Router**. See **[`ARCHITECTURE.md`](./ARCHITECTURE.md)** for the full design write-up.

## Repository Layout

```text
coding-harness/
├── ARCHITECTURE.md                      # Full 5+1 Layer methodology & design rationale
├── README.md                            # English overview & quick start
├── README.zh-CN.md                      # Simplified Chinese overview & quick start
├── hooks/                               # [L5] Deterministic pre-write & Git gates
│   ├── hooks.json                       #   Cursor preToolUse + beforeShellExecution config
│   ├── require-rebase-master.sh         #   Pre-write rebase check against origin/master (or main)
│   ├── guard-git-hygiene.sh             #   Blocks raw --force, blind git add, secrets & >100-char msg
│   └── guard-dependency-mutation.sh     #   Prompts confirmation before mutating deps or lockfiles
├── rules/                               # [L1] File-scoped code guardrails (.mdc)
│   ├── pre-commit-lint.mdc              #   Explicit Git gate, mandatory lint & new vs pre-existing errors
│   ├── feature-scope-isolation.mdc      #   Zero intrusion into shared components & default else branches
│   └── defensive-data-and-state.mdc     #   No silent fallbacks, Protobuf 0-value trap, Int64 & retry parity
├── templates/                           # [L1 & L2] Specs, Stop-Points & project memory templates
│   ├── spec-kit/
│   │   ├── 01-spec-and-stops.md         #   Snapshot manifest, Stop-Points table & acceptance criteria
│   │   └── 02-plan-and-tasks.md         #   Allowed/Forbidden file scope, atomic tasks & runtime proof
│   ├── fe-plan.template.md              #   Single-file implementation plan template
│   ├── .env.example                     #   Empty-value env template without fake placeholders
│   └── project-memory/
│       ├── AGENTS.md                    #   Concise (<100 lines) operational rulebook & sandbox recipe
│       └── agent/memory.md              #   Chronological architectural & domain decision log
├── orchestration/                       # [L4] Subagent dispatch playbook
│   └── fresh-reviewer-playbook.md       #   Parallel Explorer & zero-context Fresh Reviewer prompts
├── skills/                              # [L3] 11 modular Agent Skills
└── scripts/                             # [L4 & L5] Automation & quality gates
    ├── install.sh                       #   Idempotent global installer + zero-git-pollution rule linker
    ├── verify-gate.sh                   #   Spec file-scope check + modified package lint/typecheck/test
    ├── worktree-task.sh                 #   Git Worktree isolation manager with auto .mdc linking
    └── pre-publish-check.sh             #   Pre-publish secret & internal-identifier audit
```

## Core Design

### Complexity Tiering (`Fast Track` vs. `Spec Track`)
- **Fast Track (`<= 2` files, unambiguous bugfix or tweak)**: Skips heavyweight spec files and multi-agent handoffs. Runs `.mdc` guardrails → inline edit → `scripts/verify-gate.sh` with zero process tax.
- **Spec Track (cross-package feature, schema change, or competing designs)**: Locks the `spec-kit` contract and human Stop-Point decisions first, then runs implementation, cross-family zero-context review, and runtime payload verification.

### Stop-Points Protocol
- **Never interrupt the human for discoverable facts**: Anything answerable by reading source code, schemas, or existing docs — or reversible operations with safe defaults — must be resolved by the agent directly.
- **Pause only at three genuine gates**: (1) business or architectural trade-offs, (2) external write operations (posting doc comments, sending messages, mutating remote platform configs), and (3) irreversible overrides. Answered decisions are recorded in `01-spec-and-stops.md` and reused across stages without asking twice.

### Lossless Orchestration & Cross-Family Tribunal
- **Single warm primary context**: `Planner → Developer` stays inside the same primary session so codebase mental models are never lost across window handoffs.
- **Targeted subagents & cross-family review**: Spawn read-only `Parallel Explorer` agents for broad reconnaissance, and use [`model-cast`](./skills/model-cast) before merge to dispatch a **different model family** (with zero chat history, fed `.specs/` + `.mdc` contracts + `git diff`) so author blind spots are caught without uninformed false-positive P1 noise. Isolate parallel workstreams on disk via `scripts/worktree-task.sh`.

### Verification Gate & Runtime Proof
- **Automated scope & static checks**: `scripts/verify-gate.sh` verifies `git diff` against allowed and forbidden paths in `02-plan-and-tasks.md` and runs `lint`, `typecheck`, and `test` across touched packages.
- **A rendered page is not proof**: Staging and rollout verification require inspecting actual loaded bundle versions, routing headers, and runtime tracking/log payloads — never just a green build or static screenshot.

### Root-Cause Evolution Router
When an agent makes a mistake or requires rework, route the fix by root cause rather than appending another paragraph to a prompt:

| Root Cause | Where It Belongs |
|---|---|
| **Missing Domain Knowledge** | Project `AGENTS.md` (< 100 lines) or `agent/memory.md` decision log |
| **Missing Tooling** | Script in `scripts/`, CLI wrapper, or workflow step in `skills/` |
| **Missing Execution Constraint** | Deterministic hook in `hooks/*.sh` or file-scoped guardrail in `rules/*.mdc` |
| **Missing Verification Gate** | Unit test, `scripts/verify-gate.sh` check, or runtime probe item |

## Bundled Skills

| Skill | Description |
|---|---|
| [`jiangjiang-coding`](./skills/jiangjiang-coding) | Cross-project coding conventions, communication gates, L0 tiering, Stop-Points, and 4-D evolution routing. |
| [`jiangjiang-project-dev`](./skills/jiangjiang-project-dev) | Stage-gated 9-step R&D workflow from PRD review and dual tech specs through three-way tracking audit, staging verification, observability setup, and production rollout. |
| [`model-cast`](./skills/model-cast) | Cognitive role casting and spec-bound cross-family tribunal via native `Task(model=...)` subagents or read-only local `codex` / `claude` CLIs (`Blind Dual-Plan`, `Spec-Bound Review`, and 3-bucket `Arbiter Verdict Table`). |
| [`ce-doc-review`](./skills/ce-doc-review) | Multi-persona parallel adversarial review for PRDs and technical plans before implementation. |
| [`self-adversarial-review`](./skills/self-adversarial-review) | Self-adversarial review protocol enforcing independent dissent, dimension matrices, and versioned snapshots. |
| [`neat-freak`](./skills/neat-freak) | End-of-session cleanup reconciling `README.md`, `AGENTS.md`, and `agent/memory.md` against actual code. |
| [`codebase-onboarding`](./skills/codebase-onboarding) | Fast architecture mapping and entrypoint discovery for unfamiliar codebases. |
| [`rd-doc-writing`](./skills/rd-doc-writing) | Engineering documentation guide for design docs, SOPs, research write-ups, and postmortems. |
| [`technical-doc-writing`](./skills/technical-doc-writing) | Goal-first, thesis-driven structure for technical, status, and decision documents. |
| [`three-key-doc-writing`](./skills/three-key-doc-writing) | Reader-oriented writing focused on closing context gaps, scanable layout, and plain language. |
| [`antislop`](./skills/antislop) | Detect and remove AI-generated filler patterns and translationese. |

## Quick Start

```bash
git clone https://github.com/ppdbxdawj/coding-harness.git
cd coding-harness

# Install global hooks and skills into ~/.cursor/
./scripts/install.sh

# Link .mdc rules into a target project without polluting git status (.git/info/exclude)
./scripts/install.sh --init-project /path/to/your/project

# Create an isolated Git Worktree for a parallel feature (auto-links .mdc rules)
./scripts/worktree-task.sh create feat/my-feature

# Run Spec file-scope check + package lint/typecheck/test before claiming done
./scripts/verify-gate.sh --repo /path/to/your/project --plan .specs/my-feature/02-plan-and-tasks.md

# Run secret & internal-identifier audit before publishing to GitHub
./scripts/pre-publish-check.sh /path/to/your/repo
```

## License

[MIT](./LICENSE)
