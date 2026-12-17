-- test_conform.lua
-- Run: nvim --headless --cmd "set rtp^=$PWD" -c "luafile tests/test_conform.lua" -c "qa!"

local total_errors = 0

local function fail(msg)
	print("  FAIL: " .. msg)
	total_errors = total_errors + 1
end

local function pass(msg)
	print("  PASS: " .. msg)
end

local config = require("mojo.config")
config.setup({})

local conform_adapter = require("mojo.adapters.conform")

-- 1. Graceful degradation when conform.nvim is absent
print("--- missing conform ---")
package.loaded["conform"] = nil
package.preload["conform"] = function()
	error("module 'conform' not found")
end

if conform_adapter.setup(config.options.format) == false then
	pass("returns false when conform is unavailable")
else
	fail("expected false when conform is unavailable")
end

-- 2. Registers formatter directly without calling conform.setup() or clearing Conform augroup
print("--- preserves Conform augroup and existing formatters ---")
local setup_calls = 0
local mock_conform = {
	formatters = {
		custom = { command = "custom_fmt" },
	},
	formatters_by_ft = {},
}

function mock_conform.setup(opts)
	setup_calls = setup_calls + 1
	opts = opts or {}
	mock_conform.formatters = vim.tbl_extend("force", mock_conform.formatters, opts.formatters or {})
	mock_conform.formatters_by_ft = vim.tbl_extend("force", mock_conform.formatters_by_ft, opts.formatters_by_ft or {})
	local aug = vim.api.nvim_create_augroup("Conform", { clear = true })
	if opts.format_on_save then
		vim.api.nvim_create_autocmd("BufWritePre", {
			group = aug,
			pattern = "*",
			callback = function() end,
		})
	end
end

package.preload["conform"] = nil
package.loaded["conform"] = mock_conform

-- Simulate user's initial conform.setup({ format_on_save = ... })
mock_conform.setup({
	formatters_by_ft = {
		go = { "goimports", lsp_format = "last" },
	},
	format_on_save = { lsp_format = "fallback" },
})
setup_calls = 0

local ok = conform_adapter.setup(config.options.format)
if ok == true then
	pass("conform adapter setup() returns true")
else
	fail("conform adapter setup() did not return true")
end

if setup_calls == 0 then
	pass("does not re-run conform.setup()")
else
	fail(string.format("expected 0 conform.setup() calls, got %d", setup_calls))
end

local autocmds = vim.api.nvim_get_autocmds({ group = "Conform", event = "BufWritePre" })
if #autocmds == 1 then
	pass("preserves Conform BufWritePre format_on_save autocmd")
else
	fail(string.format("expected 1 Conform BufWritePre autocmd, got %d", #autocmds))
end

if mock_conform.formatters.mojo and mock_conform.formatters.custom then
	pass("registers mojo formatter while preserving existing formatters")
else
	fail("missing mojo or existing custom formatter in conform.formatters")
end

if
	vim.deep_equal(mock_conform.formatters_by_ft.mojo, { "mojo" })
	and vim.deep_equal(mock_conform.formatters_by_ft.go, { "goimports", lsp_format = "last" })
then
	pass("registers mojo filetype formatter while preserving existing filetypes")
else
	fail("unexpected conform.formatters_by_ft: " .. vim.inspect(mock_conform.formatters_by_ft))
end

-- 3. Appends mojo without duplicating when user pre-configured formatters_by_ft.mojo
print("--- pre-existing mojo formatters_by_ft ---")
mock_conform.formatters_by_ft.mojo = { "trim_whitespace", lsp_format = "fallback" }
conform_adapter.setup(config.options.format)
conform_adapter.setup(config.options.format)

if
	mock_conform.formatters_by_ft.mojo[1] == "trim_whitespace"
	and mock_conform.formatters_by_ft.mojo[2] == "mojo"
	and #mock_conform.formatters_by_ft.mojo == 2
	and mock_conform.formatters_by_ft.mojo.lsp_format == "fallback"
then
	pass("appends mojo once and preserves filetype options")
else
	fail("unexpected pre-configured mojo entry: " .. vim.inspect(mock_conform.formatters_by_ft.mojo))
end

print(string.rep("=", 60))
print(string.format("Total failures: %d", total_errors))
if total_errors > 0 then
	vim.cmd(string.format("cq %d", math.min(total_errors, 255)))
else
	vim.cmd("cq 0")
end
