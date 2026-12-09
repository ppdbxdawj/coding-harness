# Plan: <Feature or Task Title>

## Goal / Done Definition
- **Problem to solve**: ...
- **User-observable outcome**: ...
- **Done criteria (verifiable)**: tests / lint / build / screenshot / API sample / log output.

## Non-goals / Scope Boundaries
- What this task explicitly does NOT do.
- Shared components / default `else` branches / unrelated modules that must remain untouched.
- Dependencies and lockfiles that must not be upgraded or downgraded.
- Pre-existing issues to report only (not fix in this change).

## Current State / Code Map
- **Entry points & key files**: ...
- **Data flow / call chain**: ...
- **Reusable components / hooks / utils**: ...
- **Project conventions & constraints**: ...

## Proposed Approach
- **Summary**: ...
- **Why this approach**: ...
- **Alternatives considered & trade-offs**: ...
- **Impact on APIs / state / schema / UI / permissions / deployment**: ...

## Implementation Steps
- **Step 1**: Modify `...` — purpose & local verification check.
- **Step 2**: Modify `...` — purpose & local verification check.
- **Step 3**: Add tests / types / i18n / config.
- **Step 4**: Run end-to-end verification gates.

## Files Expected to Change
| File | Change | Reason |
|---|---|---|
| `path/to/file.ts` | ... | ... |

## Verification Plan
- **Unit / integration tests**: `...`
- **Type / lint / build**: `...`
- **UI verification (if applicable)**: boot dev server -> exercise core path -> screenshot -> check console errors -> cleanup.
- **Regression checks**: existing flows that must remain unchanged.

## Risks / Edge Cases
- Compatibility & fallback behavior (e.g., Protobuf zero-values, `Int64` string comparison).
- Concurrency / async / retry path parity.
- Rollback strategy.

## Review Checklist
- [ ] Changes strictly bounded to declared scope; zero intrusion into shared default branches.
- [ ] Reuses existing codebase patterns and shared utilities.
- [ ] Runnable verification evidence collected.
- [ ] For large / cross-module plans: reviewed via `ce-doc-review mode:headless <plan-path>` prior to implementation.
