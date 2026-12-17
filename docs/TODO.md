# mojo.nvim — TODO

## P1

### 1. Register blink.cmp source without calling `blink.setup()`

**Created:** 2026-12-17 | **Updated:** 2026-12-17 **Sovereignty:** Rule 4
(Adapter Pattern) — adapter must remain stateless and non-invasive. **Why:**
`adapters/blink.lua` calls `blink.setup({ providers = ..., sources = ... })`. In
blink.cmp 1.x, `setup()` runs only once (`has_setup` guard): if the user's setup
ran first, Mojo registration is silently dropped; if Mojo runs first, the user's
`setup()` is ignored and its partial config is locked in. The returned config
shape (`providers`, `sources.completion.enabled_providers`) is also incompatible
with blink.cmp 1.x (`sources.providers`, `sources.per_filetype`).

**Scope:**

- Register the provider at runtime via `blink.add_source_provider` (or merge
  into `require("blink.cmp.config").sources.providers`) without calling
  `setup()`
- Register the `mojo` source for the `mojo` filetype via
  `blink.add_filetype_source` / `sources.per_filetype`, preserving user sources
  and `inherit_defaults` behavior
- Update `M.opts()` for the LazyVim adapter to the blink.cmp 1.x schema
- Add tests covering both setup orders (mojo before/after user blink config) and
  existing user providers/filetype sources

### 2. Preserve user DAP configurations and adapter overrides

**Created:** 2026-12-17 | **Updated:** 2026-12-17 **Sovereignty:** Rule 4
(Adapter Pattern) — integrate with nvim-dap without owning its configuration.
**Why:** `adapters/dap.lua` assigns `dap.configurations.mojo = { ... }`,
discarding any Mojo configurations the user defined. It also blindly assigns
`dap.adapters["mojo-lldb"]`, losing a user-supplied adapter override.

**Scope:**

- Merge/append Mojo's default configurations only when absent (or preserve
  existing entries and avoid duplicates on repeated setup)
- Preserve an existing user `dap.adapters["mojo-lldb"]` override, or
  document/scope the overwrite explicitly if plugin defaults must win
- Add tests with pre-populated `dap.configurations.mojo` and
  `dap.adapters["mojo-lldb"]`

## P2

### 3. Make nvim-cmp integration merge-safe and idempotent

**Created:** 2026-12-17 | **Updated:** 2026-12-17 **Sovereignty:** Rule 4
(Adapter Pattern) — add Mojo completion without discarding user filetype config.
**Why:** `adapters/nvim-cmp.lua` calls `cmp.setup.filetype("mojo", ...)` with
hardcoded sources, potentially replacing user-configured Mojo sources/options,
and re-registers the `mojo` source on every setup call.

**Scope:**

- Preserve existing `mojo` filetype config/sources where nvim-cmp permits, or
  merge Mojo's source into the user's list instead of replacing it
- Guard `cmp.register_source("mojo", ...)` against repeated registration
- Add tests for pre-existing Mojo filetype sources and repeated setup

### 4. Stop monkeypatching `_G.require` in the lualine adapter

**Created:** 2026-12-17 | **Updated:** 2026-12-17 **Sovereignty:** Rule 4
(Adapter Pattern) — adapter must not hijack global editor state. **Why:**
`adapters/lualine.lua` wraps global `require` and `lualine.setup` when lualine
is not loaded; repeated `mojo.setup()` can stack wrappers and inject duplicate
components.

**Scope:**

- Replace the global `require` monkeypatch with a non-invasive integration path
  (e.g., documented `section` consumption or an idempotent setup hook)
- Deduplicate the injected statusline component if `mojo.setup()` is called more
  than once
- Add tests for lualine loaded/unloaded and repeated setup

### 5. Make setup idempotent and mutation-free in filetype, terminal, and LazyVim helpers

**Created:** 2026-12-17 | **Updated:** 2026-12-17 **Sovereignty:** Rule 1
(Centralization) — setup must be safe to run repeatedly. **Why:** `filetype.lua`
and `terminal.lua` create autocmds without a namespaced augroup, duplicating
callbacks (and environment activation) on repeated `mojo.setup()`.
`adapters/lazyvim.lua`'s `treesitter()` mutates the caller's
`opts.ensure_installed` table in place.

**Scope:**

- Register `BufReadPre`/`BufNewFile` and `TermOpen` autocmds in namespaced
  augroups cleared on setup (e.g., `MojoFiletype`, `MojoTerminal`)
- Copy `opts` / `opts.ensure_installed` before inserting `"mojo"` in
  `adapters/lazyvim.lua`
- Add tests asserting a second `mojo.setup()` does not duplicate autocmds or
  mutate caller tables
