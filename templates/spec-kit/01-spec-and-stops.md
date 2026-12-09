# Spec & Stop-Points: <Feature Title>

## 1. Context Snapshot Manifest
> Fetch external docs once and cache locally under `.specs/<slug>/` so later stages and subagents never re-fetch remote URLs on every turn.

| Source Type | Remote URL / Identifier | Local Snapshot Path | Fetched At |
|---|---|---|---|
| **PRD** | `...` | `.specs/<slug>/prd-bundle.md` | `YYYY-MM-DD` |
| **Tech Design / TRD** | `...` | `.specs/<slug>/trd.md` | `YYYY-MM-DD` |
| **Server IDL / Schema** | `...` | `.specs/<slug>/idl.diff` | `YYYY-MM-DD` |
| **Tracking Sheet** | `...` | `.specs/<slug>/tracking.md` | `YYYY-MM-DD` |
| **Target Packages** | `packages/...` | — | — |

---

## 2. Goal & Business Outcome
- **Problem to solve**: ...
- **User-observable outcome**: ...
- **Non-goals (strictly out of scope)**:
  - Do NOT modify shared components or default `else` branches outside this feature.
  - Do NOT upgrade/downgrade dependencies or lockfiles.

---

## 3. Stop-Points & Human Decisions (`Stops`)
> **Stop-Point Rule**: Only interrupt the human for (1) business/architectural trade-offs, (2) external writes (comments, messages, platform config changes), or (3) irreversible overrides. Never ask about facts discoverable from code/IDL/docs. Once answered, record the decision here and reuse across all stages.

| ID | Category (`Arch` / `Product` / `ExternalWrite` / `Risk`) | Question & Options | Safe Default (if deferred) | Status (`OPEN` / `ANSWERED`) | Human Decision |
|---|---|---|---|---|---|
| `S-01` | `Arch` | Option A (...) vs. Option B (...) | Option A | `OPEN` | |
| `S-02` | `Product` | Edge case behavior when `...` is empty | Return explicit error | `OPEN` | |

---

## 4. Acceptance Criteria (`AC`)
| ID | Scenario | Verifiable Pass Signal (Test / Build / Runtime Probe / Screenshot) |
|---|---|---|
| `AC-1` | Primary happy path | Unit test `...` passes + UI renders state `...` |
| `AC-2` | Fallback / zero-value safety | Unset Protobuf `0 / ""` & `Int64` string IDs handled without regression |
| `AC-3` | Existing production flow isolation | When feature flag/condition is off, behavior is 100% identical to baseline |
| `AC-4` | Runtime payload / routing proof | Actual loaded bundle version & request headers / tracking payload verified |
