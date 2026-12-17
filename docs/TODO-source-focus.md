# mojo.nvim — TODO Source Focus

> Static reference companion to `docs/TODO.md`. This document tracks
> source-focus audits and things to review as Mojo, the VS Code extension, Mojo
> tools, Neovim plugin APIs, and the plugin's integrations evolve. It is
> reference material, not a task list: actionable work belongs in
> `docs/TODO.md`, and design decisions belong in `docs/superpowers/specs/`.
>
> Status key: 󰄬 handled/implemented | 󱎕 partial | 󰅖 missing/gap | 󰔟 blocked (no
> upstream binary).

## Upstream tree-sitter-mojo Audit (audited: 2026-12-17)

> Tracks the vendored grammar in `tree-sitter/mojo/` against
> [dmitry-salin/tree-sitter-mojo](https://github.com/dmitry-salin/tree-sitter-mojo).
> Latest upstream release: `v2.1.0` (`482c211`, 2026-12-15 UTC / 2026-12-16 +0300).
> Intentional local differences: local patch to `aliased_exception` allowing an
> omitted exception type (`except as error:`, required by Mojo 1.3.0), `package.json`
> / `tree-sitter.json` metadata and file-types, local `queries/tags.scm`, and
> omitted non-C bindings/examples/tests.

| Upstream source                                   | Local vendored path                         | Status | Notes                                                                 |
| ------------------------------------------------- | ------------------------------------------- | ------ | --------------------------------------------------------------------- |
| `grammar.js`                                      | `tree-sitter/mojo/grammar.js`               | 󰄬      | `v2.1.0` (`482c211`) + local patch: `aliased_exception` accepts an omitted type (`except as error:`) |
| `src/` (`grammar.json`, `node-types.json`, `parser.c`, `scanner.c`) | `tree-sitter/mojo/src/`                     | 󰄬      | Generated from the local grammar with tree-sitter-cli 0.26.9; scanner unchanged from `v2.1.0`          |
| `nvim-queries/mojo/highlights.scm`                | `tree-sitter/mojo/queries/highlights.scm`   | 󰄬      | Identical to `v2.1.0` (`482c211`)                                      |

Mojo v1.3.0 syntax check (audited: 2026-12-17): v2.1.0 plus the local
`aliased_exception` patch parses `enum`, `union`, `guard`/`comptime guard`,
multiple typed `except` clauses, bare `except`, untyped aliased
`except as error:` handlers, and untyped/partially typed `lambda` inference.
Preserve the local patch when syncing a future upstream grammar release until
upstream ships the same fix.

Re-verify on each Mojo release or when upstream pushes grammar/query changes,
using the trigger in `.agents/skills/mojo-todo-update/SKILL.md`.

## Integration Configuration Audit (audited: 2026-12-17)

> **Integration-configuration audit (audited: 2026-12-17).** Triggered by PR
> #14's conform.nvim augroup-reset fix. Criterion: mojo.nvim integrations must
> never call a third-party plugin's `setup()` in a way that resets user
> configuration, clear third-party augroups, overwrite user-owned tables, or
> lose user settings depending on load order. The conform adapter issue is
> resolved by PR #14 and is not listed below. All findings below were resolved
> on 2026-12-17.

| File                                    | Priority | Status | Resolution                                                                                                                                                                                                                                                                                         |
| --------------------------------------- | -------- | ------ | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `lua/mojo/adapters/blink.lua`           | P1       | 󰄬      | Registers the `mojo` provider and filetype source via blink.cmp 1.x runtime APIs without calling `blink.setup()`; `M.opts()` uses `sources.providers` / `sources.per_filetype`, preserving user providers, sources, and `inherit_defaults`.                                                      |
| `lua/mojo/adapters/dap.lua`             | P1       | 󰄬      | Preserves existing user `dap.adapters["mojo-lldb"]` overrides and merges default `dap.configurations.mojo` entries by name without replacing user configurations or duplicating entries on repeated setup.                                                                                         |
| `lua/mojo/adapters/nvim-cmp.lua`        | P2       | 󰄬      | Merges the `mojo` source into existing Mojo filetype config/sources without replacing user settings, and guards `register_source("mojo", ...)` against repeated registration.                                                                                                                     |
| `lua/mojo/adapters/lualine.lua`         | P2       | 󰄬      | Removes the global `_G.require` monkeypatch; exports `M.section()` for explicit use (required for lazy-loaded lualine setups such as LazyVim), injects once when loaded lualine section config is available, and installs an idempotent `lualine.setup` hook that deduplicates the component. |
| `lua/mojo/filetype.lua`, `terminal.lua` | P2       | 󰄬      | Registers autocmds in cleared `MojoFiletype` and `MojoTerminal` augroups so repeated setup does not duplicate callbacks; `adapters/lazyvim.lua` copies `opts` and `ensure_installed` before adding `mojo`.                                                                                         |

---

## VS Code Extension Feature Audit (audited: 2026-12-17)

> Based on `modular-mojotools.vscode-mojo` v26.6.1 (2026-08-03) plus `main`
> commit `6cc5750` (#323, 2026-12-15). Audited: 2026-12-17. Key: 󰄬 in mojo.nvim
> | 󱎕 partial | 󰅖 missing | 󰔟 blocked (no upstream binary)

### SDK Detection & Status Bar (audited: 2026-12-17)

| VS Code Feature                             | Status | Notes                                                                                     |
| ------------------------------------------- | ------ | ----------------------------------------------------------------------------------------- |
| SDK auto-detection (pixi + venv + PATH)     | 󰄬      | `env/detect.lua` — pixi `.pixi` + `.venv`, filesystem-first                               |
| Status bar: SDK version / clickable warning | 󰄬      | lualine adapter shows env + SDK version; `status.MojoVersion()`                           |
| LSP status bar (running/stopped/crashed)    | 󰄬      | `status.lua` — lsp_status() runtime tracking in statusline                                |
| Crashed-state distinction (26.6.0)          | 󰄬      | Crash counter with capped-out state + exponential backoff                                 |
| Click-to-restart LSP from status bar        | 󰄬      | Clickable status component with action menu                                               |
| `Mojo: Refresh SDK Detection` command       | 󰄬      | `:Mojo refresh` (or `:MojoRefreshSDK` with `commands.spread = true`)                     |
| `mojo.sdk.path` override setting            | 󰄬      | `config.sdk_path` + `$MOJO_SDK_PATH` env var                                              |
| `mojo.preferWorkspaceEnv` setting           | 󱎕      | sdk_path override bypasses auto-detect; no soft priority                                  |
| `.derived/` monorepo SDK detection          | 󰄬      | Added `derived` type to `detect.lua`                                                      |
| Conda / wheel SDK detection (main #323)     | 󰄬      | Plugin never reads `modular.cfg`; resolves `.pixi/envs` and `.venv` bins directly by path |
| Python extension integration                | 󰅖      | Doesn't use Python extension at all (good for autonomy)                                   |
| SDK version display                         | 󰄬      | `env/version.lua` — `mojo --version` parsing with caching                                 |

### LSP Features (audited: 2026-12-17)

| VS Code Feature                       | Status | Notes                                                                                              |
| ------------------------------------- | ------ | -------------------------------------------------------------------------------------------------- |
| Code completion                       | 󰄬      | Via nvim-cmp & blink.cmp adapters                                                                  |
| Hover / doc hints                     | 󰄬      | LSP provides it, but no keybinding documented                                                      |
| Signature help (overloaded functions) | 󰄬      | `<C-S-space>` mapped to `vim.lsp.buf.signature_help`                                               |
| Go to symbol                          | 󰄬      | LSP provides it via telescope/trouble                                                              |
| Outline view                          | 󰄬      | Documented in README "Outline view" subsection (LSP document symbols via native/telescope/trouble) |
| Code diagnostics                      | 󰄬      | Via LSP health in trouble/telescope                                                                |
| Quick fixes / code actions            | 󰄬      | `<leader>ca` mapped to `vim.lsp.buf.code_action` (n + v modes)                                     |
| Doc string code blocks LSP            | 󱎕      | LSP provides it automatically; no mention in docs                                                  |
| Filter diagnostics in docstrings      | 󰄬      | `config.lsp.filter_docstring_diagnostics` option                                                   |
| `mojo.lsp.includeDirs`                | 󰄬      | `config.lsp.include_dirs` option                                                                   |
| Stop LSP server command               | 󰄬      | `:Mojo stop` command                                                                               |
| Restart extension command             | 󰄬      | `:Mojo restart` command                                                                            |
| Inline error display                  | 󰅖      | No Error Lens equivalent                                                                           |

### Debugging (audited: 2026-12-17)

| VS Code Feature                    | Status | Notes                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                           |
| ---------------------------------- | ------ | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| LLDB debug adapter                 | 󰄬      | `mojo-lldb-dap` + `_mojo-lldb-dap` (arm64); also `lldb-dap` from system PATH                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                    |
| AOT compile + LLDB attach (26.6.0) | 󰄬      | AOT via `mojo build --debug-level=full -O0`; re-signed with `get-task-allow` on macOS                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                           |
| Debug Mojo File action             | 󰄬      | `:Mojo debug` (auto), `:Mojo debug-native`, `:Mojo debug-dap`                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                   |
| `mojoFile` (JIT compile on launch) | 󱎕      | DAP via `adapters/dap.lua` (compile first, pass `program`); native AOT only                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                     |
| `buildArgs` in debug config        | 󰄬      | `config.debug.build_args` passed to `mojo build` in DAP + native adapters (completed 2026-08-18)                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                |
| Attach to process                  | 󰄬      | Via `dap.configurations.mojo` `Attach to Process` entry                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                         |
| `mojo debug --vscode` support      | 󱎕      | DAP + native `mojo-lldb <bin>` cover the case                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                   |
| Mojo LLDB plugin + visualizers     | 󰄬      | `find_visualizers()` detects `lib/lldb-visualizers` + `libMojoLLDB.<ext>` in venv (`site-packages/modular/lib`) + pixi (`env_dir/lib`). The Mojo plugin `libMojoLLDB` (the part that visualizes Mojo values) is the primary load: DAP via `?!plugin load` (fatal on failure) and native via `plugin load`. The two `.py` formatter scripts (which pretty-print compiler C++ internals, not Mojo values) are best-effort extras: DAP via `?command script import`, native only when the LLDB build supports Python scripting (`lldb --batch -o 'script pass'` probe). The `mojo-lldb-dap` shell wrapper is bypassed in favor of the real `_mojo-lldb-dap` binary |
| LLDB init/pre-run/post-run cmds    | 󱎕      | Source-map set via `initCommands`; pre/post commands not exposed                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                |
| Editor → LLDB breakpoint sync      | 󱎕      | Reads from nvim-dap breakpoint API (or `MojoBreakpoint` fallback); incremental sync + LLDB ID tracking pending                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  |

### Run (audited: 2026-12-17)

| VS Code Feature              | Status | Notes                                         |
| ---------------------------- | ------ | --------------------------------------------- |
| Run Mojo File                | 󰄬      | `:Mojo run` opens terminal split                      |
| Run in Dedicated Terminal    | 󰄬      | `:Mojo dedicated` dedicated buffer per file            |
| Right-click / contextual run | 󰄬      | Covered by `:Mojo run`                                 |
| Command palette run actions  | 󰄬      | Covered by `:Mojo run` / `:Mojo dedicated`             |

### Formatting (audited: 2026-12-17)

| VS Code Feature          | Status | Notes                                           |
| ------------------------ | ------ | ----------------------------------------------- |
| Format Document          | 󰄬      | Via conform.nvim adapter `adapters/conform.lua` |
| Format on Save           | 󰄬      | Standard conform.nvim feature, documented       |
| Default formatter config | 󰄬      | In README                                       |

### Other (audited: 2026-12-17)

| VS Code Feature                                  | Status | Notes                                                                          |
| ------------------------------------------------ | ------ | ------------------------------------------------------------------------------ |
| Syntax highlighting (26.6.1: `imm`/`__deinit__`) | 󰄬      | Grammar v2.1.0 highlights `imm`, `__deinit__`, `comptime`, and `var` modifiers |
| `comptime` keyword support                       | 󰄬      | Treesitter parses it and highlights it (`@keyword`)                            |
| Function modifier syntax                         | 󰄬      | Treesitter handles `var`/`mut`/`imm`                                           |
| Restart extension command                        | 󰄬      | `:Mojo restart` command                                                        |
| Terminal env auto-activation                     | 󰄬      | `terminal.lua` — TermOpen autocmd                                              |

---

## Mojo Language Changelog Audit (audited: 2026-12-17)

> Based on Mojo v1.0.0 (2026-08-11), v1.1.0 (2026-09-17), v1.2.0 (2026-10-22),
> v1.3.0 (2026-12-17), plus grammar coverage in tree-sitter-mojo v2.1.0
> (2026-12-15). Release notes index: https://mojolang.org/releases/.
> Investigated: 2026-08-18 (v1.0.0), 2026-12-17 (v1.1.0/v1.2.0/v1.3.0). Key:
> 󰄬 handled | 󱎕 partial | 󰅖 gap | 󰔟 blocked

### Mojo v1.0.0 — Keywords & Syntax (audited: 2026-08-18)

| Mojo Change                                  | Status | Notes                                                     |
| -------------------------------------------- | ------ | --------------------------------------------------------- |
| `fn` keyword now a compilation error         | 󰄬      | Removed from completion/snippets; grammar is `def`-only   |
| `read` → `imm` argument/capture convention   | 󰄬      | `imm` in completion keywords; grammar synced to v1.0.4    |
| `lambda` expressions                         | 󰄬      | Grammar v1.0.4 parses `lambda (x: Int) -> Int` / captures |
| `var` required on all declarations           | 󱎕      | `var` in completion; snippets don't enforce it            |
| `__del__` → `__deinit__` destructor          | 󰄬      | `dinit` snippet emits `def __deinit__(self)`              |
| Trailing `where` + `where (cond, "msg")`     | 󱎕      | `where` in grammar; message form is new                   |
| `**kwargs` → `var **kwargs`                  | 󱎕      | No snippet emits `**kwargs`                               |
| `import .module` removed                     | 󰄬      | Grammar v1.0.4 removed `relative_aliased_import`          |
| Escaped-identifier imports                   | 󰄬      | Grammar v1.0.4 adds `dotted_escaped_identifier`           |
| Param-list `where` no longer supported       | 󰄬      | Already removed in grammar                                |
| `@explicit_destroy` requires error string    | 󱎕      | Grammar parses generic decorators; semantics not enforced |
| Reserved words banned as free-function names | 󱎕      | Compiler-enforced; no grammar impact                      |

### Mojo v1.0.0 — Tooling (audited: 2026-08-18)

| Mojo Change                               | Status | Notes                                                                   |
| ----------------------------------------- | ------ | ----------------------------------------------------------------------- |
| `mojo package` → `mojo precompile`        | 󱎕      | No references in codebase; terminal cmds fine                           |
| `.mojopkg` deprecated → `.mojoc`          | 󰄬      | `.mojoc` added to filetype detection; `.mojo` covers JIT files          |
| `mojo --print-cache-location`             | 󰄬      | `:Mojo cache-location` user command (completed 2026-08-18)              |
| `mojo --clear-cache`                      | 󰄬      | `:Mojo clear-cache` user command with confirmation (completed 2026-08-18) |
| LSP: docstring diagnostics off by default | 󱎕      | Server behavior; could expose `-check-docstrings` option                |
| LSP: no folding-range support             | 󰄬      | Neovim falls back to indentation folding                                |
| `--fp-mode`, `--lld-path` CLI flags       | 󱎕      | No plugin exposure; debug/native flows unaffected                       |
| `mojo build --emit shared-lib`            | 󱎕      | Not exposed; out of scope for now                                       |

### Mojo v1.0.0 — Stdlib (audited: 2026-08-18)

| Mojo Change                                                        | Status | Notes                                                                                                          |
| ------------------------------------------------------------------ | ------ | -------------------------------------------------------------------------------------------------------------- |
| `UnsafePointer` → `Pointer` unification                            | 󰄬      | Completion lists `Pointer` + `Mut/Imm/OptionalPointer`; `UnsafePointer` was a deprecated 1.2 alias, removed in 1.3.0 and now dropped from completion |
| `InlineArray` → `Array`                                            | 󰄬      | `Array` added; `InlineArray` removed from completion (completed 2026-12-17)                                    |
| `StringSlice` → `StringSpan`                                       | 󰄬      | `StringSpan` added; legacy `StringSlice` remains in the v1.3.0 prelude as a deprecated alias                    |
| `ImplicitlyDestructible` → `Deinitable`                            | 󰄬      | `Deinitable` in prelude/grammar; completion lists concrete types, not traits                                   |
| `SIMDSize` → `SIMDLength`; `size` → `length`                       | 󰄬      | `SIMDLength` added; no `SIMDSize` in completion                                                                |
| `OwnedKwargsDict` → `StringDict`                                   | 󰄬      | `StringDict` added (completed 2026-08-18)                                                                      |
| `Variant.take` → `unwrap`; `steal_data` → `unsafe_take_allocation` | 󱎕      | Method-level; not applicable to type list                                                                      |
| List expressions construct `Array` by default                      | 󱎕      | Completion/snippets unaffected                                                                                 |
| `Int` alias for `Scalar[DType.int]`                                | 󱎕      | `Int` already in completion types                                                                              |
| `range()` dtype-parameterized family                               | 󱎕      | `range` already in builtins                                                                                    |

### Mojo v1.1.0 & v1.2.0 — Language (audited: 2026-12-17)

| Mojo Change                                                             | Version       | Status | Notes                                                                                                         |
| ----------------------------------------------------------------------- | ------------- | ------ | ------------------------------------------------------------------------------------------------------------- |
| Contextually inferred member refs `.member`                             | 1.1.0         | 󰄬      | Grammar v2.1.0 parses; fixture added in `expressions.mojo`                                                    |
| `@inline` decorator + `InlineLevel`                                     | 1.1.0         | 󰄬      | Grammar/highlights support; `InlineLevel` in completion types                                                 |
| Thin function type trailing `where`                                     | 1.1.0         | 󰄬      | Grammar v2.1.0 parses                                                                                         |
| `@__doc_inline` import decorator                                        | 1.1.0         | 󰄬      | Grammar v2.1.0 parses (generic decorator)                                                                     |
| `alias`, `fn`, `__comptime_assert`; `@parameter if/for` removed         | 1.1.0         | 󰄬      | `alias` removed from completion/snippets; grammar is `comptime`-only                                          |
| `match`/`case`, `comptime match`, list patterns/destructuring           | 1.2.0         | 󰄬      | Grammar v2.1.0 parses; `match` snippet added; `match`/`case` in keywords                                      |
| `if case` / `while case`                                                | 1.2.0         | 󰄬      | Grammar v2.1.0 parses; `ifcase`/`whilecase` snippets added                                                    |
| `where <cond> else "<message>"`                                         | 1.2.0         | 󰄬      | Grammar v2.1.0 parses; fixture added                                                                          |
| `not <Trait>` conformance opt-out                                       | 1.2.0         | 󰄬      | Grammar v2.1.0 parses; fixture added                                                                          |
| `async`/`await` → `__async`/`__await`                                   | 1.2.0         | 󰄬      | Completion uses prefixed spellings; grammar accepts both                                                      |
| `()` vs `Tuple[]` empty tuple                                           | 1.2.0         | 󰄬      | Grammar handles; no plugin config needed                                                                      |
| Walrus only updates existing variable                                   | 1.2.0         | 󱎕      | Compiler-enforced; completion/snippets unaffected                                                             |
| `type` statement removed; `enum`/`union`/`guard`/`out` params (nightly) | 2.1.0 grammar | 󰄬      | Grammar v2.1.0 parses; fixtures use `comptime Name = Type`; stabilized in 1.3.0 and added to completion below |
| `@parameter` → `@__parameter` for legacy closures                       | 1.1.0         | 󱎕      | Grammar accepts decorator generically; no snippet                                                             |

### Mojo v1.1.0 & v1.2.0 — Tooling (audited: 2026-12-17)

| Mojo Change                                                        | Version | Status | Notes                                                                                      |
| ------------------------------------------------------------------ | ------- | ------ | ------------------------------------------------------------------------------------------ |
| `mojo doc` conditional conformance + `where` rendering             | 1.1.0   | 󰄬      | Upstream doc tool behavior; no plugin change                                               |
| `--mlir-timing`, `--llvm-timing`, `--timing-json`, `--timing-file` | 1.1.0   | 󱎕      | Hidden compiler flags; not exposed in `:Mojo` commands; pass via CLI or `debug.build_args` |
| `mojo build --emit` per offload kernel; Metal `air`                | 1.2.0   | 󱎕      | Not exposed; pass via `debug.build_args` for debug builds                                  |
| LSP semantic token modifier `addressSpace0..15`                    | 1.2.0   | 󰄬      | Server-side; Neovim consumes semantic tokens automatically                                 |
| Compiler jemalloc allocator on Linux                               | 1.2.0   | 󰄬      | Upstream binary behavior; no plugin change                                                 |

### Mojo v1.1.0 & v1.2.0 — Stdlib (audited: 2026-12-17)

| Mojo Change                                                                   | Version | Status | Notes                                                               |
| ----------------------------------------------------------------------------- | ------- | ------ | ------------------------------------------------------------------- |
| `InlineArray` alias removed                                                   | 1.1.0   | 󰄬      | Removed from completion types (completed 2026-12-17)                |
| Origin/pointer/`size` aliases removed; `deinit()`/`write()` added             | 1.1.0   | 󰄬      | Completion uses canonical names; `deinit` added to builtins         |
| `CStringSlice` → `CStringSpan`; `UnsafeMaybeUninit` → `MaybeUninit`           | 1.1.0   | 󰄬      | `CStringSpan`, `MaybeUninit` added to completion types              |
| `trait_downcast` removed                                                      | 1.1.0   | 󰄬      | Removed from completion builtins (completed 2026-12-17)             |
| `StringSpan` immutable; `MutStringSpan`/`MutStringSlice` removed              | 1.2.0   | 󰄬      | `StringSpan` in completion types; removed mut types not suggested   |
| `std.hashlib` → `std.hash`; `hash_bytes`; `isspace` → `is_ascii_whitespace`   | 1.2.0   | 󰄬      | `hash_bytes` added to completion builtins; methods via LSP          |
| `FileDescriptor` → `RawFileDescriptor`                                        | 1.2.0   | 󰄬      | `RawFileDescriptor` added to completion types                       |
| `Endian` type + SIMD `to_endian`/`from_endian`/`from_bytes` endian param      | 1.2.0   | 󰄬      | `Endian` added to completion types                                  |
| `Layout` `alignment` param + `Alignment` type                                 | 1.2.0   | 󰄬      | `Alignment` added to completion types                               |
| `InlineLevel`, `CompilationTarget` public types                               | 1.1.0   | 󰄬      | Added to completion types                                           |
| `has_*_gpu_accelerator()`, `CoordLike.sum()`, `Coord.inner_product()` removed | 1.2.0   | 󰄬      | Not present in completion lists; use `CompilationTarget` predicates |

### Mojo v1.3.0 — Language (audited: 2026-12-17)

| Mojo Change                                                                 | Status | Notes                                                                                      |
| --------------------------------------------------------------------------- | ------ | ------------------------------------------------------------------------------------------ |
| `enum` declarations and `case` patterns                                     | 󰄬      | Grammar v2.1.0 parses/highlights; `enum` keyword and snippet added to completion           |
| `union` declarations and payload `case` patterns                            | 󰄬      | Grammar v2.1.0 parses/highlights; `union` keyword and snippet added to completion          |
| `guard` statement, including `comptime guard` and `case` patterns           | 󰄬      | Grammar v2.1.0 parses; `guard` keyword and snippet added; fixture covers both forms        |
| Multiple typed `except` clauses and final bare `except`                     | 󰄬      | Grammar v2.1.0 parses repeated clauses; fixture added                                      |
| Untyped aliased handler `except as error:`                                  | 󰄬      | Local grammar patch (2026-12-17) allows omitted exception type; fixture added             |
| Lambda type inference (partially typed and untyped, no parentheses)         | 󰄬      | Grammar v2.1.0 parses; fixture added                                                       |
| `abi(.c)` calling convention shorthand and `CallingConvention` type         | 󰄬      | `CallingConvention` added to completion types; fixture added                               |
| Typed pattern bindings, tuple destructuring, conditional-type refinement    | 󰄬      | Grammar/compiler behavior; no plugin config change                                         |
| Vararg forwarding, auto-parameter `_` holes, dependent parameter defaults   | 󰄬      | Grammar/compiler behavior; no plugin config change                                         |
| `@explicit_destroy` deprecated; trivial conformance flags renamed           | 󰄬      | Compiler diagnostics/API changes; no completion or snippet impact                          |
| Legacy closures removed (`capturing`, `@__parameter`, capture decorators)   | 󰄬      | Grammar accepts capture-list closures; no snippets emit the removed syntax                 |
| `match` non-exhaustive warnings and new compiler diagnostics                | 󰄬      | Compiler/LSP diagnostics consumed automatically; no plugin change                          |
| Prelude renames (`Optional` `.some`/`.none`, numeric limits, `TypeList.Of`) | 󰄬      | Case/field/method-level names surfaced by LSP; curated completion list unchanged           |

### Mojo v1.3.0 — Tooling (audited: 2026-12-17)

| Mojo Change                                                                     | Status | Notes                                                                                              |
| ------------------------------------------------------------------------------- | ------ | -------------------------------------------------------------------------------------------------- |
| LSP completion and signature help performance                                   | 󰄬      | Server-side improvement; no plugin change                                                          |
| `mojo precompile --namespace` and `mojo doc --namespace`                        | 󱎕      | CLI-only options; not exposed in `:Mojo` commands                                                  |
| Hidden `--elaboration-stats`, `--parser-stats`, `--max-expr-nesting-depth`      | 󱎕      | Hidden flags; not exposed in `:Mojo` commands; pass via CLI or `debug.build_args` for debug builds |
| `--timing-json` / `--timing-file` elaboration and parser report output          | 󱎕      | Hidden flags; not exposed in `:Mojo` commands                                                      |
| `mojo debug` forwards target options; `--march` / `--mcpu` honored              | 󰄬      | Upstream CLI behavior; compiler invocations inherit it                                             |
| `mojo run` preserves crash signal; macOS crash reports off by default           | 󰄬      | Upstream runtime behavior; no plugin change                                                        |
| Compiler cache shared across Mojo versions                                      | 󰄬      | `:MojoCacheLocation` / `:MojoClearCache` remain compatible                                          |
| `mojo format` preserves `*args: *Ts` spacing                                    | 󰄬      | Formatter behavior via conform adapter; no configuration change                                   |
| New hidden/forwarded run/precompile flags (`--warn-on-unstable-apis`, etc.)     | 󱎕      | CLI flags not exposed in `:Mojo` commands                                                          |

### Mojo v1.3.0 — Stdlib (audited: 2026-12-17)

| Mojo Change                                                                   | Status | Notes                                                                                                 |
| ----------------------------------------------------------------------------- | ------ | ----------------------------------------------------------------------------------------------------- |
| `UnsafePointer` alias and `std.memory.unsafe_pointer` removed                  | 󰄬      | `UnsafePointer` removed from completion types                                                         |
| `ImmSpan`, `MutSpan` aliases stabilized                                       | 󰄬      | Added to completion types                                                                             |
| `FileDescriptor`, `BorrowedFileDescriptor` added to `std.io`                  | 󰄬      | Added to completion types                                                                             |
| `IOError`, `IOErrorKind` added to `std.io`                                    | 󰄬      | Added to completion types                                                                             |
| Origin renames (`ImmAnyOrigin`, `Unsafe*UntrackedOrigin`)                     | 󰄬      | Added canonical names to completion types; deprecated aliases remain valid upstream                    |
| `filter()` builtin added                                                      | 󰄬      | Added to completion builtins                                                                          |
| Interior origins and stricter lifetime checks                                 | 󰄬      | Compiler diagnostics; no plugin change                                                                |
| `Dict`/`Set` `HasherBuilder` parameter (`DefaultHashBuilder[DefaultHasher]`)   | 󰄬      | Trait-level API; curated completion lists concrete types, not traits                                  |
| `StringSlice`, `Optional*Pointer`, `ImmutAnyOrigin`, prelude `alloc` deprecated | 󱎕     | Kept in completion while the v1.3.0 prelude still exports them; LSP warns on use                       |
| Stdlib method/import renames (`Optional` cases, numeric limits, `std.traits`)  | 󰄬      | Method/case-level names via LSP; curated completion unchanged                                         |
| `Optional` size reductions, `MaybeUninit` conformance, pointer/string API changes | 󰄬   | Method/behavior-level via LSP; no completion or snippet impact                                         |
| New `Dict.keep_if`, Iterator `count`/`fold`/`reduce`, `Span.map_reduce`, etc.  | 󰄬      | Method-level via LSP; no completion list change                                                       |
