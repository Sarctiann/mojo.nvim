---
name: mojo-todo-update
description: Use when maintaining docs/TODO.md or docs/TODO-source-focus.md after investigating Mojo language changes, upstream tree-sitter-mojo grammar updates, VS Code releases, Neovim plugin API changes, completing a task, auditing new tooling, or when asked to abort/cerrar/terminar/limpiar pending TODO items.
license: MIT
compatibility: opencode
metadata:
  audience: maintainers
  scope: project
---

# TODO Update

This skill defines the **rules and triggers** for maintaining the project's two
tracking documents:

| Document                    | Purpose                        | Content                                                                       |
| --------------------------- | ------------------------------ | ----------------------------------------------------------------------------- |
| `docs/TODO.md`              | Actionable pending work only   | Priority sections and pending task entries.                                   |
| `docs/TODO-source-focus.md` | Static source/audit reference  | Investigation findings, audit tables, status keys, and things to revisit as Mojo and its ecosystem evolve. |

`docs/TODO.md` is the dynamic task list. `docs/TODO-source-focus.md` is static
relative to task churn: update it when an upstream/source audit happens, never
when a task simply moves through the workflow. Reference and audit information
never belongs in `docs/TODO.md`; actionable tasks never belong in
`docs/TODO-source-focus.md`. Durable design decisions and rationale belong in
`docs/superpowers/specs/` or the relevant user/contributor documentation.

## 󰀦 CRITICAL RULE: Never bulk-clear pending tasks

Deleting an entry from `docs/TODO.md` requires either:

1. Trigger 6 ("Task completed"): the task was actually implemented and
   verified (tests/commands pass, docs updated), or
2. The user's explicit instruction to discard that task without implementing it.

Requests phrased as "abortar", "cancelar", "limpiar", "cerrar", or "terminar"
are ambiguous. Do not treat them as permission to delete pending tasks. Ask
whether the user wants the tasks executed (`mojo-task-workflow`) or discarded.
If the user invokes the task workflow, delete nothing until each task is done.

**No exceptions:**
- Never replace pending tasks with `## All up to date` because they were
  "aborted" or dropped
- Never run this skill as a shortcut to clear unimplemented work
- Never edit `docs/TODO.md` before the corresponding implementation/tests/docs
  are complete
- If tasks were removed by mistake, restore them from git and execute them

| Excuse | Reality |
| ------ | ------- |
| "El usuario dijo abortar/cancelar/limpiar → borrar pendientes" | Ambiguous wording; ask or execute via `mojo-task-workflow`. Deletion needs completion evidence or explicit discard instruction. |
| "Pasar TODO a All up to date cierra el pedido" | `All up to date` means work completed and verified, not tasks erased. |
| "Borro las tareas y el TODO queda limpio" | A clean TODO with deleted work is data loss; restore and implement, or get explicit discard confirmation. |

## Red Flags - STOP

- About to empty `docs/TODO.md` without code/test changes
- About to switch to `## All up to date` for any reason other than verified
  completion or explicit discard
- Treating Spanish "abortar/cancelar" as delete without confirmation
- Using this skill before loading `mojo-task-workflow` to implement

**All of these mean: stop, restore any deleted tasks, and implement them.**

## North Star

Achieve full Mojo editor sovereignty in Neovim:

- Every VS Code feature has a Neovim equivalent wired through mojo.nvim
- No Mojo-specific third-party plugin required
- When Modular ships an official tool, only one module changes

## Investigation triggers

Each trigger below describes what to investigate, where to record findings, and
when to create a task.

### 1. New Mojo language release

Check: https://mojolang.org/releases/ (official release index; per-version notes
live at https://mojolang.org/releases/v<version>/, e.g. `/releases/v1.3.0/`)

- Scan for new syntax, keywords, or semantic changes
- Does the treesitter grammar need updating?
- Does the completion source need new keywords/builtins?
- Does the filetype or indentation config need changes?
- Does the LSP now support new features we could expose?
- Output: update the relevant audit sections/tables in
  `docs/TODO-source-focus.md`; create tasks in `docs/TODO.md` for actionable
  gaps worth implementing; update specs/docs when behavior or decisions change
- After updating the TODO, continue with `mojo-update-workflow` to execute all
  tasks, update tests/docs and human-owned assets, and draft the community post

### 2. Upstream tree-sitter-mojo grammar update

Check: https://github.com/dmitry-salin/tree-sitter-mojo (recent commits, releases/tags, and `nvim-queries/mojo/highlights.scm`)

mojo.nvim vendors this grammar in `tree-sitter/mojo/`; the adoption rationale is
in `docs/superpowers/specs/2026-07-19-adopt-dmitry-salin-grammar-design.md`.

- Compare local `tree-sitter/mojo/grammar.js`, `src/grammar.json`,
  `src/node-types.json`, `src/parser.c`, `src/scanner.c`, and
  `queries/highlights.scm` against upstream `main` / the latest tag (upstream
  highlights live at `nvim-queries/mojo/highlights.scm`)
- Review upstream commits for new syntax, keywords, node names, query captures,
  or release tags affecting Mojo 1.x/nightly support
- Account for intentional local customizations: `package.json` /
  `tree-sitter.json` metadata and file-types, local `queries/tags.scm`, and
  omitted non-C bindings/examples/tests
- Output: update the vendored grammar audit in `docs/TODO-source-focus.md` with
  the synced commit/tag/date; sync grammar/queries and fixtures if needed;
  create tasks in `docs/TODO.md` for actionable gaps; update specs/docs when
  behavior changes

### 3. New VS Code extension release

Check: `https://github.com/modular/vscode-mojo/blob/main/CHANGELOG.md`

- Read the full CHANGELOG, not just the latest version
- Categorize each change: SDK detection, LSP, debugger, formatter, run commands, status bar, settings
- For each new VS Code feature, determine if mojo.nvim already supports it (󰄬), partially (󱎕), or missing (󰅖)
- If blocked by missing upstream binary, mark as 󰔟
- Output: update the audit tables in `docs/TODO-source-focus.md`; create tasks in
  `docs/TODO.md` for each 󰅖 or 󱎕 worth implementing

### 4. New Mojo tool (LSP, debugger, formatter, CLI)

- Check pixi/venv `bin/` for new binaries (e.g. `mojo-lldb-dap`, `mojo-lsp-server`)
- Check `lib/` for supporting files (e.g. `lldb-visualizers/`)
- For each new tool: does mojo.nvim discover it? Does it need an adapter?
- Output: record the finding/status in `docs/TODO-source-focus.md`; add task
  entries in `docs/TODO.md` for missing discovery or integration

### 5. Neovim plugin API change

Triggers: nvim-dap, nvim-lspconfig, nvim-treesitter, conform.nvim, blink.cmp, nvim-cmp, lualine.nvim

- Check the plugin's CHANGELOG or recent commits
- Does the API change break any mojo.nvim adapter?
- Does a new API allow a simpler adapter implementation?
- Does a new plugin ecosystem option exist?
- Output: update `docs/TODO-source-focus.md` with findings/status; update
  adapters or add tasks in `docs/TODO.md` for required changes; update specs if
  the adapter design changes

### 6. Task completed

Apply this trigger only when the task was actually implemented and verified,
or the user explicitly confirmed discarding it without implementation.

- Delete the completed task entry from `docs/TODO.md` — never mark it `[done]`
  or leave it in TODO.md
- Re-number all remaining tasks sequentially
- Remove empty priority sections
- Update `docs/TODO-source-focus.md` if the task changed an audit status or
  resolved tracked source-focus work
- If no pending tasks remain, replace the TODO body with the `All up to date`
  state below
- Load `update-docs` to audit docs consistency after the TODO change

### 7. New feature gap discovered

- If the gap blocks a sovereignty rule → P0
- If it matches VS Code parity → P1
- Otherwise → P2
- Output: add a task entry to `docs/TODO.md`; record background/reference
  findings in `docs/TODO-source-focus.md`, a spec, or docs as appropriate

## Priority definitions

| Priority | Meaning                                                              | Sovereignty rules       |
| -------- | -------------------------------------------------------------------- | ----------------------- |
| **P0**   | Sovereignty gaps — blocks autonomy, env detection, core architecture | Rules 1-7               |
| **P1**   | VS Code feature parity, high user impact                             | Rule 1 (centralization) |
| **P2**   | Quality, polish, docs, minor features                                | Rules 4, 7              |

## Output formats

### `docs/TODO.md` — pending tasks only

`docs/TODO.md` contains a title, optional priority sections with tasks, and
nothing else. Omit priority sections that have no tasks.

```
# mojo.nvim — TODO

## P1

### 1. Task name

**Created:** YYYY-MM-DD | **Updated:** YYYY-MM-DD
**Sovereignty:** Rule X (name) — how it relates.
**Why:** Context and motivation.

**Scope:**
- Action item 1
- Action item 2
```

Every task MUST have a `Created` date (when first added) and an `Updated` date
(when last modified), a sovereignty rule, and a scope. When creating a new task,
both dates are the same. When updating an existing task, only bump the `Updated`
date. Keep tasks numbered sequentially across the document regardless of which
priority section they are in.

When no pending tasks remain, `docs/TODO.md` MUST be exactly this state (title
plus one section and one checklist line):

```
# mojo.nvim — TODO

## All up to date

- [x] YYYY-MM-DD: <mojo-version>
```

Use the ISO date of the audit/task completion and the latest stable Mojo version
accounted for (for example `- [x] 2026-12-17: 1.2.0`). Do not leave priority
headings, completed tasks, audit tables, or notes in this state. Never write
this state as a shortcut to clear pending tasks; it is valid only after all
pending tasks were completed and verified (or explicitly discarded by the
user).

### `docs/TODO-source-focus.md` — static source/audit reference

This document holds audits, feature/status tables, source investigation notes,
and dated checkpoints. It is not a task list and must not contain task entries
or action checkboxes.

Audit tables live here (not in `docs/TODO.md`). After each VS Code release or
source audit:

```
## <Audit Name> (audited: YYYY-MM-DD)

### <Feature Area> (audited: YYYY-MM-DD)

| Feature or Change | Status | Notes |
| ----------------- | ------ | ----- |
| Feature name      | 󰄬/󱎕/󰅖/󰔟 | Module reference |
```

Status: 󰄬 handled/implemented | 󱎕 partial | 󰅖 missing/gap | 󰔟 blocked by
upstream. Every audit table group MUST include the investigation date in its
heading. When a tool audit table is present, use columns:
Tool, Needs adapter?, Needs README?, Notes.

Standalone audit sections may use table columns suited to the audit (for example
`File | Priority | Finding`) as long as the section heading includes
`(audited: YYYY-MM-DD)`.

## Maintenance rules

- `docs/TODO.md` contains only actionable pending tasks
- Completed tasks are deleted from `docs/TODO.md`; never keep `[done]` entries there
- Never delete a pending task without verified completion or explicit user instruction to discard it
- Never reach `All up to date` by bulk-clearing pending tasks
- Re-number all remaining tasks after adding/removing any entry
- Omit empty priority sections and never leave `All up to date` alongside tasks
- Every task has `Created` and `Updated` dates, a sovereignty rule, and scope
- Update `docs/TODO-source-focus.md` audit tables/notes before adding tasks
- Every audit table group in `docs/TODO-source-focus.md` has an investigation date in its heading
- Reference/audit information belongs in `docs/TODO-source-focus.md`, specs, or docs — never in `docs/TODO.md`
- Do not cross-reference mutable TODO task numbers from `docs/TODO-source-focus.md`; describe completed work by date or spec instead
- Keep `docs/TODO-source-focus.md` free of pending task entries/checkboxes
- When investigation is triggered (Mojo release, VS Code release, new tool, API change),
  record the investigation date in the corresponding `docs/TODO-source-focus.md` heading
- If no pending tasks remain after completing work, apply the exact `All up to date` state
