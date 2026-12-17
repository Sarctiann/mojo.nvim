local env = require("mojo.env")
local status = require("mojo.status")

local M = {}

--- @type Mojo-lang.StatuslineConfig|nil
local setup_opts = nil

--- @type table|nil
local hooked_lualine = nil

--- Define highlight groups for inline coloring via %#...#%* syntax.
--- @param opts Mojo-lang.StatuslineConfig|nil
local function _define_highlights(opts)
	opts = opts or setup_opts
	if not opts then
		return
	end
	local c = opts.color or "#ff9e64"
	local ic = opts.icon_color or "#ff6f00"
	local green = "#a6da95"
	local yellow = "#d4b44e"
	local red = "#ed8796"

	vim.api.nvim_set_hl(0, "MojoIcon", { fg = ic })
	vim.api.nvim_set_hl(0, "MojoText", { fg = c })
	vim.api.nvim_set_hl(0, "MojoSep", { fg = c })
	vim.api.nvim_set_hl(0, "MojoGood", { fg = green })
	vim.api.nvim_set_hl(0, "MojoNeutral", { fg = "#5a5a5a" })
	vim.api.nvim_set_hl(0, "MojoWarn", { fg = yellow })
	vim.api.nvim_set_hl(0, "MojoErr", { fg = red })
end

--- Build the display string with inline highlight groups.
--- @param opts Mojo-lang.StatuslineConfig
--- @return string
local function _display(opts)
	if vim.bo.filetype ~= "mojo" and not vim.b.mojo_debug and not vim.b.mojo_run then
		return ""
	end

	_define_highlights(opts)

	local parts = {}

	table.insert(parts, "%#MojoIcon#" .. (opts.icon or "󰈸") .. "%*")

	local env_parts = {}
	if opts.show_env_name then
		local detected = env.detect()
		if detected then
			local label = detected.type
			if detected.env_name and detected.env_name ~= "default" then
				label = string.format("%s %s", detected.type, detected.env_name)
			end
			table.insert(env_parts, label)
		end
	end
	if opts.show_sdk_version then
		local v = env.get_version()
		if v then
			table.insert(env_parts, v)
		end
	end
	if #env_parts > 0 then
		table.insert(parts, "%#MojoText#" .. table.concat(env_parts, " ") .. "%*")
	end

	local function add_indicator(state, label)
		local icon = status.status_icon(state)
		local hl = "MojoNeutral"
		if state == "running" or state == "active" or state == "available" then
			hl = "MojoGood"
		elseif state == "crashed" or state == "capped" or state == "unavailable" then
			hl = "MojoErr"
		end
		table.insert(parts, "%#MojoSep#·%*")
		table.insert(parts, "%#" .. hl .. "#" .. icon .. "%*" .. " " .. label)
	end

	if opts.show_lsp ~= false then
		add_indicator(status.lsp_status(), "lsp")
	end

	if opts.show_fmt ~= false then
		add_indicator(status.fmt_status(), "fmt")
	end

	if opts.show_dbg ~= false then
		local state = status.dbg_status()
		local icon = status.dbg_icon()
		local hl = "MojoNeutral"
		if state == "active" then
			hl = "MojoGood"
		elseif state == "unavailable" then
			hl = "MojoErr"
		end
		local ok, debug = pcall(require, "mojo.debug")
		local label = " dbg"
		if ok then
			local st = debug.status()
			if st.active == "native" then
				label = " dbg_ntv"
			elseif st.active == "dap" then
				label = " dbg_dap"
			end
		end
		table.insert(parts, "%#MojoSep#·%*")
		table.insert(parts, "%#" .. hl .. "#" .. icon .. "%*" .. label)
	end

	if opts.show_diag ~= false then
		local dt = status.diag_text()
		if dt then
			local hl = status.diag_color() == "#ed8796" and "MojoErr" or "MojoWarn"
			table.insert(parts, "%#MojoSep#·%*")
			table.insert(parts, "%#" .. hl .. "#" .. dt .. "%*")
		end
	end

	return table.concat(parts, " ")
end

--- @param entry any
--- @return boolean
local function is_mojo_component(entry)
	return type(entry) == "table" and entry._mojo_statusline == true
end

--- @param sections table
--- @param component table
--- @return boolean
local function inject_sections(sections, component)
	local target = sections.lualine_x or sections.lualine_y
	if not target then
		return false
	end
	for i, entry in ipairs(target) do
		if is_mojo_component(entry) then
			target[i] = component
			return true
		end
	end
	table.insert(target, component)
	return true
end

--- @param lualine table
local function install_setup_hook(lualine)
	if hooked_lualine == lualine then
		return
	end
	local orig_setup = lualine.setup
	if type(orig_setup) ~= "function" then
		return
	end
	lualine.setup = function(config)
		if type(config) == "table" and type(config.sections) == "table" then
			inject_sections(config.sections, M.section(setup_opts))
		end
		return orig_setup(config)
	end
	hooked_lualine = lualine
end

--- Build the Mojo statusline component for explicit lualine section use.
--- @param opts Mojo-lang.StatuslineConfig|nil
--- @return table
function M.section(opts)
	opts = opts or setup_opts or {}
	local component = {
		function()
			return _display(opts)
		end,
		_mojo_statusline = true,
	}

	if opts.clickable ~= false then
		component.on_click = function()
			status.show_menu()
		end
	end

	return component
end

--- @param opts Mojo-lang.StatuslineConfig
--- @return boolean
function M.setup(opts)
	opts = opts or {}
	setup_opts = opts

	_define_highlights(opts)

	local augroup = vim.api.nvim_create_augroup("MojoLualine", { clear = true })
	vim.api.nvim_create_autocmd("ColorScheme", {
		group = augroup,
		callback = function()
			_define_highlights(setup_opts)
		end,
	})
	vim.api.nvim_create_autocmd("WinEnter", {
		group = augroup,
		callback = function()
			_define_highlights(setup_opts)
		end,
	})

	if package.loaded["lualine"] then
		local lualine = package.loaded["lualine"]
		if type(lualine) == "table" then
			local ok_config, lualine_config = pcall(require, "lualine.config")
			if
				ok_config
				and type(lualine_config) == "table"
				and type(lualine_config.config) == "table"
				and type(lualine_config.config.sections) == "table"
			then
				inject_sections(lualine_config.config.sections, M.section(opts))
				if type(lualine.refresh) == "function" then
					lualine.refresh()
				end
			end
			install_setup_hook(lualine)
		end
	end

	return true
end

return M
