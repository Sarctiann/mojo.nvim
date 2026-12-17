---
name: mojo-update-workflow
description: Use when a new Mojo release, VS Code extension release, upstream audit, or feature update requires the complete mojo.nvim delivery cycle — updating TODO, completing every task, refreshing tests/docs and human-owned assets, and publishing a community post.
license: MIT
compatibility: opencode
metadata:
  audience: maintainers
  scope: project
---

# Update Workflow

Complete end-to-end process for landing a mojo.nvim update. Never stop after the
audit or after implementing code: all four phases are mandatory unless the user
explicitly scopes something out.

## Mandatory Completion Checklist

- [ ] **1. Update TODO** — `docs/TODO.md` and `docs/TODO-source-focus.md` reflect the current audit
- [ ] **2. Complete all tasks** — every pending task executed and verified
- [ ] **3. Tests, docs, and human validation** — tests updated/passing, docs audited, human-owned changes requested or confirmed
- [ ] **4. Community post** — draft written, de-duplicated, and length-checked

An unchecked phase means the work is not complete. Do not report success with an
open phase.

## Phase 1 — Update TODO

Load `mojo-todo-update`.

- Run the relevant investigation trigger: Mojo releases index `https://mojolang.org/releases/` (version pages such as `/releases/v1.3.0/`), VS Code changelog, upstream grammar, tools, or plugin APIs.
- Record audit findings/statuses in `docs/TODO-source-focus.md` and actionable gaps in `docs/TODO.md`.
- Never bulk-clear pending tasks. Reference material stays in `docs/TODO-source-focus.md`.
- For a Mojo release, update the testing projects under `tests/mojo_samples/` before committing:
  - `test-mojo-pixi`: `pixi update mojo && pixi install` → update `pixi.lock` and `.pixi`
  - `test-mojo-uv`: `uv lock --upgrade-package mojo && uv sync` → update `uv.lock` and `.venv`
  - Verify `mojo --version` in both projects and run their sample `main.mojo`.
- Directly apply small audit-sync updates (keywords, builtins, types, snippets, fixtures) when they are part of the audited change, and mark their audit rows accordingly.

## Phase 2 — Address all tasks

Load `mojo-task-workflow` and complete **every** task in `docs/TODO.md` in priority
order (P0 → P1 → P2).

- Do not stop after one task or only complete easy items.
- If a task is blocked by upstream or requires a user decision, surface it with `question`/the final report; do not silently skip it.
- After each verified completion, load `mojo-todo-update` to delete the task, re-number remaining entries, and update source-focus statuses.
- When no pending tasks remain, set `docs/TODO.md` to the exact `## All up to date` state only after the work is verified.

## Phase 3 — Tests, docs, and human validation

- Run the relevant headless Neovim tests from `CONTRIBUTING.md` (and the full suite when practical); add/update fixtures for new syntax or behavior.
- Update user docs (`README.md`), contributor docs (`CONTRIBUTING.md`, `AGENTS.md` if conventions changed), and audit docs; load `update-docs` and walk its checklist.
- Identify anything that requires human action and request it explicitly before claiming completion:
  - README GIFs, screenshots, or demo captures that need re-recording
  - manual debugger/UI/visual checks that cannot be automated
  - user configuration migrations or decisions, or PR approval
- Give exact commands/steps for the human action. Keep that item open until the user confirms it or explicitly accepts deferring it.

## Phase 4 — Community post

Load `mojo-community-post`.

- Always produce a community post unless the user explicitly opts out.
- Save to `docs/posts/post_<YYYY-MM-DD>.md`; if that file already exists (for example another post same day), add a short version/topic suffix instead of overwriting it.
- If a recent post covered the previous release or base features, write a brief incremental follow-up and omit repeated "already support" details.
- Include `**Required changes:**` only when users must act; use 🔥 in the title with the repo link; thank external contributors.
- Run `python3 scripts/check-post-length.py <post.md>` and keep it under Discord's 2000-character limit.
- Keep the draft synchronized with the final implementation: if a later fix changes or resolves something the draft claims, update the post directly as part of the same workflow instead of asking the user whether to do it.

## Final report

Before finishing, verify all four checklist phases and report:

- audit/TODO status
- tasks completed (and any blocked tasks with reason)
- tests run and docs updated
- required human validation/assets still pending (or confirmed)
- community post path and length
