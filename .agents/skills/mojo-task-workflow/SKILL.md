---
name: mojo-task-workflow
description: Use when executing any task from docs/TODO.md, including requests to abort, cerrar, terminar, or limpiar pending TODO items. Covers the full lifecycle: identify → spec → plan → implement → docs → PR.
license: MIT
compatibility: opencode
metadata:
  audience: maintainers
  scope: project
---

# Task Workflow

Full lifecycle for taking a `docs/TODO.md` item to completion on `main`.
This skill **consumes** TODO entries — it does not define them (see
`mojo-todo-update` for that).

If during implementation you discover something that should be tracked but
isn't, load `mojo-todo-update` to add an actionable task to `docs/TODO.md` (or
update `docs/TODO-source-focus.md` for reference findings), then resume here.

## 󰀦 CRITICAL RULE: Clearing/aborting pending TODOs means implementing them

When asked to abort, cancel, clear, close, or finish pending `docs/TODO.md`
tasks (including Spanish wording like "abortemos", "terminemos", "cerremos",
"limpiemos"), execute every pending task through this workflow until none
remain. Do not delete TODO entries or switch to `## All up to date` as if the
work were done.

Only discard tasks without implementing them when the user explicitly says
they should be deleted/dropped and not worked on. If wording is ambiguous, ask
one clarifying question before editing `docs/TODO.md`; when the user names this
workflow, interpret it as execution, not deletion.

**No exceptions:**
- Never bulk-clear `docs/TODO.md` to `## All up to date`
- Never remove a task without implementation/test evidence or the user's
  explicit instruction to discard it
- Never treat a TODO as empty until this workflow completed each entry
- If tasks were removed by mistake, restore them from git and execute them

| Excuse | Reality |
| ------ | ------- |
| "El usuario dijo abortar → hay que borrar tareas" | "Abortar/cerrar/terminar" pending tasks means execute them; only explicit discard authorizes deletion. |
| "Actualizo TODO con mojo-todo-update y queda All up to date" | `mojo-todo-update` removes a task only after completion evidence; it is not a bulk-clear tool. |
| "Son muchas tareas, las elimino para cerrar el TODO" | Multiple tasks are executed and verified before deletion; never empty `docs/TODO.md` to look finished. |

## Red Flags - STOP

- Editing `docs/TODO.md` before implementing any task
- `docs/TODO.md` becoming `All up to date` with no code/test changes
- Interpreting Spanish "abortar/cancelar" as delete without confirmation
- Loading `mojo-todo-update` before finishing implementation

**All of these mean: restore the tasks and run this workflow.**

## 󰀦 CRITICAL RULE: Never touch main

**NEVER make changes directly on the `main` branch.** All work happens on
feature branches. Main is always stable, always deployable, always clean.

## Steps

### 1. Identify the task

Pick the highest-priority pending item from `docs/TODO.md` (P0 before P1,
P1 before P2). If `docs/TODO.md` contains only `## All up to date`, stop — there
is no pending task to execute.

**Staleness check:** If the task's `Updated` date is 7 or more days old, load
`mojo-todo-update` first to verify the task is still relevant and up-to-date
(use `docs/TODO-source-focus.md` and upstream sources for context). Resume only
after the review is complete and the task has been refreshed.

Create a branch from `main`:

```
git checkout main
git pull origin main
git checkout -b feat/<task-name>
```

### 2. Spec (if needed)

If the task introduces a new subsystem or significant behavior:

- Load `brainstorming` skill
- Create a spec at `docs/superpowers/specs/YYYY-MM-DD-<topic>-design.md`
- Get user approval before proceeding

For trivial tasks or pure bugfixes, skip the spec.

### 3. Plan

Write an implementation plan at `docs/superpowers/plans/YYYY-MM-DD-<feature-name>.md`.
Load `writing-plans` skill for the format. Get user approval on execution approach.

### 4. Implement

Execute each task from the plan. Use `executing-plans` for inline execution,
or `subagent-driven-development` for isolated per-task subagents.

Project conventions:

- One commit per logical step
- Conventional commits (`feat:`, `fix:`, `docs:`, `refactor:`)
- No commits without user request

### 5. Tests, documentation, and community post

- Run the relevant tests and update fixtures for new behavior.
- `README.md` — add to "What it provides" + feature details block
- `AGENTS.md` / `CONTRIBUTING.md` — update if conventions, workflow, or skills change
- `docs/TODO-source-focus.md` — update audit statuses/findings
- Request required human-owned updates before claiming completion: README GIFs/screenshots/demo captures, manual debugger/visual checks, or config decisions. Give exact steps and wait for confirmation or explicit deferral.
- Draft the community post with `mojo-community-post` unless the user explicitly opts out.

For a release/audit/feature update that spans the whole cycle (audit TODO →
all tasks → tests/docs/human validation → community post), load
`mojo-update-workflow` and follow its four-phase checklist.

Only after steps 2–4 are complete and tests pass, load `mojo-todo-update` to
delete the completed task from `docs/TODO.md`, re-number remaining tasks,
update `docs/TODO-source-focus.md` if a tracked audit status changed, and
switch `docs/TODO.md` to the `## All up to date` state if that was the last
pending task. If the request covers all pending tasks, repeat steps 1–5 for
every entry before removing it.

Finally, load `update-docs` to audit cross-document consistency and suggest
any remaining doc improvements before merging.

### 6. Open a PR to main

Load `finishing-a-development-branch` skill.
Verify tests pass.

**NEVER merge directly to `main` locally.** Instead, push the branch and open
a pull request against `main` on the remote:

```
git push origin feat/<task-name>
gh pr create --base main --head feat/<task-name> --title "<description>"
```

The PR workflow keeps `main` protected and provides a review checkpoint before
changes land. Delete the local branch only after the PR is merged.
