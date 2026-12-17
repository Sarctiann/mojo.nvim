-- test_lualine.lua
-- Run: nvim --headless --cmd "set rtp^=$PWD" -c "luafile tests/test_lualine.lua" -c "qa!"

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

local orig_require = _G.require
local orig_lualine = package.loaded["lualine"]
local orig_lualine_config = package.loaded["lualine.config"]

-- Setup config first
local config = require("mojo.config")
config.setup({
	statusline = {
		icon = "󰈸",
		show_env_name = true,
		show_sdk_version = true,
		show_lsp = true,
		show_dbg = true,
		show_fmt = true,
		show_diag = true,
		clickable = true,
		colored = true,
		color = "#ff9e64",
		icon_color = "#ff6f00",
	},
})

package.loaded["lualine"] = nil
package.loaded["lualine.config"] = nil

local lualine_adapter = require("mojo.adapters.lualine")

-- setup returns true (even without lualine installed)
print("--- setup ---")
local ok, result = pcall(lualine_adapter.setup, config.options.statusline)
if ok then
	pass("lualine adapter setup() succeeds")
else
	fail("lualine adapter setup() errored: " .. tostring(result))
end

-- Highlight groups are defined after setup
print("--- highlight groups ---")
local hl_groups = { "MojoIcon", "MojoText", "MojoSep", "MojoGood", "MojoNeutral", "MojoWarn", "MojoErr" }
for _, name in ipairs(hl_groups) do
	local id = vim.api.nvim_get_hl_id_by_name(name)
	if id and id ~= 0 then
		pass(string.format("highlight %s defined (id=%d)", name, id))
	else
		fail(string.format("highlight %s not defined", name))
	end
end

-- Verify highlight colors
local icon_hl = vim.api.nvim_get_hl(0, { name = "MojoIcon" })
if icon_hl and icon_hl.fg then
	pass(string.format("MojoIcon fg = #%06x", icon_hl.fg))
else
	fail("MojoIcon has no fg color")
end

print("--- unloaded lualine is non-invasive ---")
check(_G.require == orig_require, "setup() does not monkeypatch _G.require when lualine is unloaded")
local ok_again = lualine_adapter.setup(config.options.statusline)
check(ok_again == true, "repeated setup() succeeds when lualine is unloaded")
check(_G.require == orig_require, "repeated setup() does not monkeypatch _G.require")
_G.require = orig_require

check(type(lualine_adapter.section) == "function", "adapter exports section() for explicit use")
if type(lualine_adapter.section) == "function" then
	local section = lualine_adapter.section(config.options.statusline)
	check(
		type(section) == "table" and type(section[1]) == "function",
		"section() returns a callable lualine component"
	)
	if type(section) == "table" and type(section[1]) == "function" then
		local out = section[1]()
		check(type(out) == "string", "section component renders a string")
	end
end

print("--- loaded lualine injection and hook ---")
do
	package.loaded["mojo.adapters.lualine"] = nil
	local adapter = require("mojo.adapters.lualine")

	local refresh_calls = 0
	local captured = nil
	local fake_lualine = {
		setup = function(cfg)
			captured = cfg
		end,
		refresh = function()
			refresh_calls = refresh_calls + 1
		end,
	}
	local legacy_sections = { lualine_x = { "user_x" } }
	local fake_config_mod = {
		config = { sections = legacy_sections },
	}
	package.loaded["lualine"] = fake_lualine
	package.loaded["lualine.config"] = fake_config_mod

	local ok1 = adapter.setup(config.options.statusline)
	local ok2 = adapter.setup(config.options.statusline)
	check(ok1 == true and ok2 == true, "setup() succeeds with loaded lualine")
	check(
		#legacy_sections.lualine_x == 2 and legacy_sections.lualine_x[1] == "user_x",
		"loaded lualine sections preserved and component injected once"
	)
	check(refresh_calls >= 1, "loaded lualine refresh called after injection")

	local user_cfg = { sections = { lualine_x = { "user_x" } } }
	fake_lualine.setup(user_cfg)
	check(captured == user_cfg, "wrapped lualine.setup still calls original setup")
	check(
		#user_cfg.sections.lualine_x == 2 and user_cfg.sections.lualine_x[1] == "user_x",
		"lualine.setup hook injects mojo component once"
	)

	local manual = adapter.section(config.options.statusline)
	local manual_cfg = { sections = { lualine_x = { "user_x", manual } } }
	fake_lualine.setup(manual_cfg)
	check(#manual_cfg.sections.lualine_x == 2, "setup hook deduplicates existing mojo section")

	local wrapped_once = fake_lualine.setup
	adapter.setup(config.options.statusline)
	check(fake_lualine.setup == wrapped_once, "repeated setup() does not stack lualine.setup wrappers")
end

package.loaded["lualine"] = orig_lualine
package.loaded["lualine.config"] = orig_lualine_config
_G.require = orig_require

-- Summary
print(string.rep("=", 60))
print(string.format("Total failures: %d", total_errors))
if total_errors > 0 then
	vim.cmd(string.format("cq %d", math.min(total_errors, 255)))
else
	vim.cmd("cq 0")
end
