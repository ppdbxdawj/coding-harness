# Implementation Plan, Scope Contract & Proof: <Feature Title>

## 1. Current State & Code Map
- **Entry points**: ...
- **Data flow & state management**: ...
- **Existing utilities/components to reuse**: ...

---

## 2. File Scope Contract (Enforced by `scripts/verify-gate.sh`)
> `scripts/verify-gate.sh --plan <this-file>` parses the two lists below and fails if `git diff` touches any file outside `Allowed Files to Modify` or inside `Forbidden Shared Paths`.

### Allowed Files to Modify
<!-- List exact repo-relative file paths or glob prefixes inside backticks -->
- `packages/example-pkg/src/features/new-feature/**`
- `packages/example-pkg/src/pages/index.tsx`

### Forbidden Shared Paths
<!-- Shared components, global utils, or lockfiles that must NEVER be touched -->
- `packages/example-pkg/src/components/shared/**`
- `packages/example-pkg/src/utils/common/**`
- `pnpm-lock.yaml`

---

## 3. Atomic Implementation Tasks
- [ ] **Task 1**: ...
  - **Verify**: `...`
- [ ] **Task 2**: ...
  - **Verify**: `...`
- [ ] **Task 3**: Run `scripts/verify-gate.sh --plan .specs/<slug>/02-plan-and-tasks.md`
- [ ] **Task 4**: Dispatch zero-context `Fresh Reviewer` subagent (`orchestration/fresh-reviewer-playbook.md`)

---

## 4. Verified Delivery Proof Pack
> Fill with real command outputs, exit codes, and runtime evidence before claiming the task is complete.

- **Scope Check (`verify-gate.sh`)**: `PENDING`
- **Lint / Typecheck / Unit Tests**: `PENDING`
- **Fresh Reviewer Verdict**: `PENDING`
- **Runtime Payload Proof (Bundle Version / Headers / Tracking / Screenshot)**:
  - *Note: A rendered page alone is NOT proof of lane routing or bundle deployment.*
  - Evidence: `...`
- **Residual Risks & Rollback Plan**: `...`
