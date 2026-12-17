local M = {}

local completion = require("mojo.completion")

local source_registered = false

local DEFAULT_SOURCES = {
	{ name = "nvim_lsp" },
	{ name = "mojo" },
	{ name = "buffer" },
	{ name = "path" },
}

--- @param cmp table
--- @return boolean
local function has_registered_source(cmp)
	if type(cmp.get_registered_sources) == "function" then
		local ok, sources = pcall(cmp.get_registered_sources)
		if ok and type(sources) == "table" then
			for _, src in pairs(sources) do
				if type(src) == "table" and src.name == "mojo" then
					return true
				end
			end
		end
	end
	return false
end

--- @param cmp table
--- @return table|nil
local function get_existing_filetype_config(cmp)
	local ok, config_mod = pcall(require, "cmp.config")
	if ok and type(config_mod) == "table" and type(config_mod.filetypes) == "table" then
		return config_mod.filetypes["mojo"]
	end
	if type(cmp.config) == "table" and type(cmp.config.filetypes) == "table" then
		return cmp.config.filetypes["mojo"]
	end
	return nil
end

--- @param value any
--- @return table|nil
local function resolve_sources(value)
	if type(value) == "function" then
		local ok, resolved = pcall(value)
		return ok and type(resolved) == "table" and resolved or nil
	end
	if type(value) == "table" then
		local mt = getmetatable(value)
		if mt and type(mt.__call) == "function" and #value == 0 then
			local ok, resolved = pcall(value)
			return ok and type(resolved) == "table" and resolved or nil
		end
		return value
	end
	return nil
end

--- @param sources table
--- @param name string
--- @return boolean
local function has_source(sources, name)
	for _, item in ipairs(sources) do
		if type(item) == "table" and item.name == name then
			return true
		end
	end
	return false
end

--- @param opts Mojo-lang.CompletionConfig|nil
--- @return boolean
function M.setup(opts)
	opts = opts or {}
	if opts.enabled == false then
		return false
	end

	local ok, cmp = pcall(require, "cmp")
	if not ok then
		return false
	end

	if not source_registered and not has_registered_source(cmp) then
		local source = {}

		function source.new()
			return setmetatable({}, { __index = source })
		end

		function source:get_trigger_characters()
			return {}
		end

		function source:complete(request, callback)
			local line = request.context.cursor_before_line or ""
			if line:match("[%.:]%s*$") then
				callback({ items = {} })
				return
			end
			callback({ items = completion.all_items() })
		end

		cmp.register_source("mojo", source.new())
		source_registered = true
	else
		source_registered = true
	end

	local existing = get_existing_filetype_config(cmp)
	local merged = {}
	if type(existing) == "table" then
		for key, value in pairs(existing) do
			merged[key] = value
		end
	end

	local existing_sources = resolve_sources(merged.sources)
	local sources = {}
	if existing_sources then
		for _, item in ipairs(existing_sources) do
			table.insert(sources, type(item) == "table" and vim.deepcopy(item) or item)
		end
		if not has_source(sources, "mojo") then
			table.insert(sources, { name = "mojo" })
		end
	else
		sources = vim.deepcopy(DEFAULT_SOURCES)
	end

	merged.sources = sources
	cmp.setup.filetype("mojo", merged)

	return true
end

return M

