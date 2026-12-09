# Project Agent Guide

> Keep this file concise (< 100 lines). It is an **operational rulebook**, NOT a changelog. Record dated architectural and product decisions in [`agent/memory.md`](agent/memory.md).

## Toolchain & Commands

- **Install**: `...`
- **Dev**: `...`
- **Lint**: `...` (Mandatory before any commit)
- **Typecheck / Test / Build**: `...`

## Sandbox & Deterministic Mock Smoke Recipe

> Allow agents to boot and verify UI/API changes locally without blocking on interactive SSO login or missing staging data:

- **Local Mock / Auth-Bypass Boot**: `...`
- **Smoke Route & Expected Probe**:
  - Open `http://127.0.0.1:<port>/...`
  - Verify actual loaded bundle version / response headers (`x-tt-env` or probe header) — *a rendered page alone is not proof of routing*.

## Architecture & Directory Map

- `src/pages/` — Route entrypoints
- `src/components/` — Shared UI components (do not alter default behavior during feature work)
- `src/services/` — API / RPC client layer
- `agent/memory.md` — Chronological project decision log

## Hard Guardrails

1. **Rebase Before Coding**: Ensure the active branch is rebased onto `origin/master` (or `origin/main`) before editing code.
2. **Scope Isolation**: Gate new feature logic behind explicit feature flags or dedicated modules; never mutate shared default `else` branches.
3. **No Silent Fallbacks**: Surface missing required inputs or upstream errors with structured diagnostics; never mask errors with fake defaults.
4. **Explicit Git Gate**: Do not commit, push, or amend unless explicitly instructed by the user.
