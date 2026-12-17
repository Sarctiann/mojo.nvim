# Contributing to mojo.nvim

## Issues & PRs

Issues and pull requests are always welcome and appreciated — whether it's a bug
report, a feature request, or a code contribution. Every merged PR makes you a
contributor. Thank you.

## Repository Access

Contributors who demonstrate consistent, high-quality contributions can request
**Write-level collaborator access** to the repository. This is a trust-based
invitation, not an entitlement — I'll offer it when I see a pattern of solid
work.

Write access allows:

| Capability                 | Description                                       |
| -------------------------- | ------------------------------------------------- |
| **Review PRs**             | Approve, request changes, comment                 |
| **Merge to `main`**        | Merge approved PRs (subject to branch protection) |
| **Push branches**          | Push feature/fix branches directly                |
| **Manage issues & labels** | Triage, assign, label, close                      |
| **Edit wiki & settings**   | Non-sensitive repo settings                       |

Note: Write is _not_ admin. Sensitive operations (branch protection rules,
secrets, collaborator management) remain with maintainers.

## Project Purpose

This project exists to bridge the gap between the software Modular provides and
our beloved Neovim editor. Its reason for being is directly tied to this gap —
if Modular ships official Neovim support, the plugin's scope adapts accordingly.

## Priority Hierarchy

When deciding how to implement a feature, follow this priority order:

1. **Modular official tools** — vendor-provided binaries (LSP server, formatter,
   DAP server, CLI) are always the first choice. We discover them at runtime,
   never bundle them.
2. **Our own implementations** — centralized in this repository for correct
   Neovim integration. Designed so each piece can be replaced by Modular's
   official tool when it ships (see Sovereignty Rule 2).
3. **Third-party tools** — temporary, transitional, or last-resort dependencies
   only. Any Mojo-specific Neovim tool by a third party must be re-implemented
   here rather than added as a dependency (see Sovereignty Rule 3).

---

## Sovereignty Rules

The full sovereignty rules are defined in `AGENTS.md` and apply to all
contributions. The short version:

1. **Complete Centralization** — mojo.nvim is the single source of truth for Mojo
   support in Neovim. No additional Mojo-specific plugins needed.
2. **Modular → Official Replacement Path** — each feature is one module, swappable
   when Modular ships official tooling.
3. **No Third-Party Mojo Plugin Dependencies** — re-implement rather than depend
   on external Mojo-specific plugins.
4. **Adapter Pattern** — generic Neovim plugin integrations are stateless adapters
   in `lua/mojo/adapters/`.
5. **Zero-Bundle** — never bundle Modular binaries; discover them at runtime.
6. **Environmental Autonomy** — detect and activate the correct language
   environment transparently.
7. **One Breaking-Change Point** — when Modular ships a breaking change, the
   update surface is a single module.

---

## Project Structure

```
mojo.nvim/
├── lua/mojo/                # Plugin source
│   ├── init.lua             # Entrypoint — wires modules, no business logic
│   ├── config.lua           # Config defaults, merge logic, EmmyLua type classes
│   ├── <feature>.lua        # One concern per module (lsp.lua, terminal.lua, ...)
│   ├── env/                 # Environment detection subsystem
│   │   ├── init.lua         # Public API re-exports
│   │   ├── detect.lua       # SDK detection (pixi, venv)
│   │   ├── bin.lua          # Binary discovery (mojo, lsp, dap)
│   │   ├── version.lua      # SDK version parsing
│   │   ├── activate.lua     # Environment activation
│   │   └── util.lua         # Shared utilities
│   ├── debug/               # Debug subsystem
│   │   ├── init.lua         # Public API + adapter wiring
│   │   ├── breakpoints.lua  # Breakpoint management & sync
│   │   ├── keymaps.lua      # Debug terminal keybindings
│   │   ├── native.lua       # Native LLDB terminal debug
│   │   └── window.lua       # Debug window helpers
│   └── adapters/            # Optional, stateless generic-plugin integrations
│       ├── lualine.lua      # lualine.nvim adapter
│       ├── lspconfig.lua    # native vim.lsp.config adapter
│       ├── conform.lua      # conform.nvim adapter
│       ├── dap.lua          # nvim-dap adapter
│       ├── blink.lua        # blink.cmp adapter
│       ├── nvim-cmp.lua     # nvim-cmp adapter
│       ├── treesitter.lua   # nvim-treesitter adapter
│       └── lazyvim.lua      # LazyVim adapter
├── tests/                   # Test files (see Testing section below)
├── docs/
│   ├── TODO.md              # Pending tasks only
│   ├── TODO-source-focus.md # Static source/audit reference
│   ├── superpowers/
│   │   ├── specs/           # Design documents
│   │   └── plans/           # Implementation plans
│   └── posts/               # Community update drafts
├── AGENTS.md                # Sovereignty rules & conventions (AI + contributors)
├── CONTRIBUTING.md          # This file
└── README.md                # User-facing documentation
```

## Module Conventions

- `lua/mojo/<feature>.lua` — one concern, one file.
- `lua/mojo/adapters/<name>.lua` — stateless adapters for generic plugins. Never
  become hard dependencies.
- `init.lua` wires modules together; it contains no business logic.
- `config.lua` owns all defaults, merge logic, and EmmyLua type class definitions
  (namespace `Mojo-lang.*`).

## Configuration

Adding a new config option requires changes in two places:

1. **`config.lua`** — define the type class (e.g., `Mojo-lang.StatuslineConfig`),
   add defaults to `M.defaults`, and a field in the parent `Mojo-lang.Config`.
2. **`init.lua`** — read the option from `opts` and wire it to the relevant module
   during `setup()`.

Type annotations use EmmyLua format:

```lua
--- @class Mojo-lang.MyFeatureConfig
--- @field enabled boolean|nil
--- @field some_option string|nil
--- @field adapter (fun(opts: Mojo-lang.MyFeatureConfig): boolean)|nil
```

Optional function types must be parenthesized before `|nil`:

```lua
--- @field adapter (fun(opts: Mojo-lang.MyFeatureConfig): boolean)|nil
```

Public functions MUST have `@param` and `@return` annotations. The `Mojo-lang.*`
namespace is defined in `config.lua` only — other files reference it without
redefining.

## Dependencies

- No `require()` of a third-party Mojo-specific plugin.
- Generic plugins (`nvim-treesitter`, `conform.nvim`, `nvim-dap`, etc.) use
  `pcall` — optional. (LSP uses the native `vim.lsp.config` API, no
  `nvim-lspconfig` dependency.)
- If a generic plugin is missing, the feature degrades gracefully (returns
  `false`).

## Documentation

| File                      | Audience                 | Content                                           |
| ------------------------- | ------------------------ | ------------------------------------------------- |
| `README.md`               | Users                    | Installation, setup, features. No internal rules. |
| `AGENTS.md`               | Contributors & AI agents | Sovereignty rules, conventions.                   |
| `CONTRIBUTING.md`         | Contributors             | This file — governance, structure, workflow.      |
| `docs/superpowers/specs/` | Contributors             | Design documents for new subsystems.              |
| `docs/superpowers/plans/` | Contributors             | Implementation plans.                             |
| `docs/TODO.md`            | All                      | Pending actionable tasks only.                   |
| `docs/TODO-source-focus.md` | All                    | Static source/audit reference (Mojo, VS Code, tools, APIs). |

Keep all docs consistent by running `update-docs` after features land, after
TODO updates, or periodically as a maintenance pass.

Commit messages use conventional commits: `feat:`, `fix:`, `docs:`, `refactor:`.

## Testing

Tests live in `tests/` and run via Neovim's headless mode.

**Running tests:**

```bash
nvim --headless --cmd "set rtp^=$PWD" -c "luafile tests/<test_file>.lua" -c "qa!"
```

The `--cmd "set rtp^=$PWD"` prepends the checkout to the runtimepath so tests exercise
the local mojo.nvim, not whatever is installed in the runner's config.

**Existing tests:** `tests/test_queries.lua` (treesitter), `tests/test_completion.lua` (completion), `tests/test_detect.lua` (env),
`tests/test_lualine.lua` (statusline), `tests/test_commands.lua` (commands),
`tests/test_sdk_path.lua` (SDK path), `tests/test_status.lua` (status),
`tests/test_version.lua` (version), `tests/test_dap.lua` (debug adapters + native fallback),
`tests/test_blink.lua` (blink.cmp adapter), `tests/test_nvim_cmp.lua` (nvim-cmp adapter),
`tests/test_setup_idempotence.lua` (repeated setup + LazyVim helper copying).

**Test pattern:**

- Tests are standalone Lua files executed by `luafile`.
- They report PASS/FAIL per assertion and aggregate errors.
- On failure, exit with code `cq <error_count>` (non-zero).
- Test samples and fixtures go in `tests/` subdirectories
  (e.g., `tests/mojo_samples/`).

There is no test framework dependency — tests use plain Lua and `nvim` API calls.
New tests should follow this pattern.

---

## Workflow

The plugin uses skills (in `.agents/skills/`) to automate workflows:

| Skill                 | When to use                                                    |
| --------------------- | -------------------------------------------------------------- |
| `mojo-update-workflow` | Release/audit/feature update end-to-end: TODO → tasks → tests/docs/validation → community post |
| `mojo-task-workflow`  | Executing a task from `docs/TODO.md`                           |
| `mojo-todo-update`    | Updating `docs/TODO.md` / `docs/TODO-source-focus.md` after audit or task completion |
| `mojo-community-post` | Drafting community update posts                                |
| `update-docs`         | Auditing docs for accuracy and consistency after features land |

For AI agents: load the relevant skill before starting a task.
