# Pragmatic Agent Orchestration & Fresh Reviewer Playbook

## Why "1 Primary Session + 2 Specialized Subagents" Beats 4 Separate Role Agents

In an interactive IDE (Cursor / Claude Code), splitting **Planner** and **Developer** into separate context windows introduces severe **handoff loss**: the Developer loses all mental models built while reading the codebase and must re-read every file from scratch.

Instead, this harness uses a high-signal **1 + 2 + Script** topology:

1. **Primary Agent (`Planner` ➡️ `Developer` in the same session)**:
   - Explores the codebase, writes `.specs/<slug>/01-spec-and-stops.md` and `02-plan-and-tasks.md`, pauses only at genuine **Stop-Points** for human decisions, and then implements the code in the same warm context.
2. **Subagent Type A — `Parallel Explorer` (Pre-Planning Reconnaissance)**:
   - Spawned in parallel **only** when searching across multiple packages or unfamiliar subsystems.
   - Returns a compact code map (file paths, line numbers, reusable hooks/components, and traps) so raw search noise never pollutes the primary context window.
3. **Subagent Type B — `Fresh Reviewer` (Post-Coding Zero-Context Adversarial Review)**:
   - The primary agent suffers from confirmation bias regarding code it just wrote.
   - Once `scripts/verify-gate.sh` passes, spawn a **fresh subagent with zero chat history** and feed it **only** the Spec, the Plan, the `git diff`, and the `.mdc` rules.
4. **Deterministic Scripts as QA (`scripts/verify-gate.sh`)**:
   - Never use an LLM to "guess" whether lint, types, tests, or file-scope boundaries pass — run `scripts/verify-gate.sh` deterministically.

---

## Standard Prompt for Dispatching the `Fresh Reviewer` Subagent

Copy or adapt this prompt when invoking the `Task` tool (`subagent_type: "explore"` or `"generalPurpose"`) after implementation:

```text
You are an independent, zero-context Fresh Code Reviewer. Do NOT assume the implementation is correct.

Read ONLY the following inputs:
1. Spec & Acceptance Criteria: .specs/<slug>/01-spec-and-stops.md
2. Plan & File Scope Contract: .specs/<slug>/02-plan-and-tasks.md
3. Workspace Guardrails: .cursor/rules/feature-scope-isolation.mdc and .cursor/rules/defensive-data-and-state.mdc
4. Actual Code Diff: run `git diff origin/master...HEAD` (and `git diff` for uncommitted changes)

Audit the diff strictly against these 5 dimensions:
1. Scope & Shared-Code Isolation: Did the diff touch any file outside `Allowed Files to Modify`, or alter any shared component, utility, or default `else` branch used by existing production flows?
2. Acceptance Criteria Coverage: Is every AC (`AC-1` .. `AC-N`) and answered Stop-Point (`S-01` ..) genuinely implemented and wired up (no dead toggles or stubbed handlers)?
3. Defensive Data & State Traps:
   - Any `??` used on Protobuf numeric/string fields that default to `0`, `""`, or `"0"`?
   - Any `Int64` ID compared via `===` / `includes` / `findIndex` without `String(id)` normalization on both sides?
   - Any in-place state mutation without shallow-cloning references?
   - Any primary flow change that forgot to update the corresponding retry or incremental backfill path?
4. Silent Fallbacks & Observability: Are missing required inputs or upstream errors surfaced with diagnostic logs rather than masked by fake defaults?
5. Verification Evidence: Are unit tests / mocks updated to cover both the positive path and negative/fallback edge cases?

Output format:
- VERDICT: `APPROVE` or `CHANGES_REQUIRED`
- P0 / P1 Blocking Defects (file:line + root cause + exact fix required)
- P2 Minor Observations (optional)
```
