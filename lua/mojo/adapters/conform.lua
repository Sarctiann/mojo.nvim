local M = {}

--- @param opts Mojo-lang.FormatConfig|nil
--- @return boolean
function M.setup(opts)
	local ok, conform = pcall(require, "conform")
	if not ok then
		return false
	end

	local config = require("mojo.config").options
	local fmt = require("mojo.format").opts(opts or config.format)
	conform.formatters = vim.tbl_extend("force", conform.formatters or {}, fmt.formatters)
	if not conform.formatters_by_ft then
		conform.formatters_by_ft = fmt.formatters_by_ft
	elseif not conform.formatters_by_ft.mojo then
		conform.formatters_by_ft.mojo = fmt.formatters_by_ft.mojo
	elseif
		type(conform.formatters_by_ft.mojo) == "table"
		and not vim.tbl_contains(conform.formatters_by_ft.mojo, "mojo")
	then
		table.insert(conform.formatters_by_ft.mojo, "mojo")
	end

	return true
end

return M

