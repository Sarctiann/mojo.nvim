-- test_setup_idempotence.lua
-- Run: nvim --headless --cmd "set rtp^=$PWD" -c "luafile tests/test_setup_idempotence.lua" -c "qa!"

local total_errors = 0

local function fail(msg)
	print("  FAIL: " .. msg)
	total_errors = total_errors + 1
end

local function pass(msg)
	print("  PASS: " .. msg)
end

local function check(cond, msg)
	if cond then
		pass(msg)
	else
		fail(msg)
	end
end

local function get_group_autocmds(group, event)
	local ok, result = pcall(vim.api.nvim_get_autocmds, { group = group, event = event })
	return ok and result or {}
end

print("--- repeated mojo.setup() autocmds ---")
do
	local mojo = require("mojo")
	local opts = {
		filetype = { enabled = true },
		terminal = { enabled = true, auto_activate = true },
		treesitter = { enabled = false },
		lsp = { enabled = false },
		format = { enabled = false },
		completion = { enabled = false },
		statusline = { enabled = false },
		debug = { enabled = false },
		keymaps = { enabled = false },
		commands = { master = false, spread = false },
	}
	mojo.setup(opts)
	mojo.setup(opts)

	local buf_read = get_group_autocmds("MojoFiletype", "BufReadPre")
	local buf_new = get_group_autocmds("MojoFiletype", "BufNewFile")
	local term_open = get_group_autocmds("MojoTerminal", "TermOpen")

	check(#buf_read == 3, "MojoFiletype augroup has one BufReadPre autocmd per pattern after repeated setup")
	check(#buf_new == 3, "MojoFiletype augroup has one BufNewFile autocmd per pattern after repeated setup")
	check(#term_open == 1, "MojoTerminal augroup has one TermOpen autocmd after repeated setup")
end

print("--- LazyVim treesitter opts are copied ---")
do
	local lazyvim = require("mojo.adapters.lazyvim")
	local caller = {
		foo = "bar",
		ensure_installed = { "lua" },
	}
	local result = lazyvim.treesitter(caller)

	check(result ~= caller, "treesitter() returns a new opts table")
	check(result.ensure_installed ~= caller.ensure_installed, "treesitter() copies ensure_installed")
	check(
		caller.foo == "bar" and #caller.ensure_installed == 1 and caller.ensure_installed[1] == "lua",
		"treesitter() does not mutate caller opts"
	)
	check(
		result.foo == "bar"
			and vim.tbl_contains(result.ensure_installed, "lua")
			and vim.tbl_contains(result.ensure_installed, "mojo"),
		"treesitter() result keeps user entries and adds mojo"
	)

	local already = lazyvim.treesitter({ ensure_installed = { "mojo" } })
	check(#already.ensure_installed == 1, "treesitter() does not duplicate existing mojo entry")
	local defaults = lazyvim.treesitter(nil)
	check(
		type(defaults) == "table"
			and type(defaults.ensure_installed) == "table"
			and vim.tbl_contains(defaults.ensure_installed, "mojo"),
		"treesitter() handles nil opts"
	)
end

print(string.rep("=", 60))
print(string.format("Total failures: %d", total_errors))
if total_errors > 0 then
	vim.cmd(string.format("cq %d", math.min(total_errors, 255)))
else
	vim.cmd("cq 0")
end
