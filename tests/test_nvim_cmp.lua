-- test_nvim_cmp.lua
-- Run: nvim --headless --cmd "set rtp^=$PWD" -c "luafile tests/test_nvim_cmp.lua" -c "qa!"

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

local function source_names(sources)
	local names = {}
	for _, item in ipairs(sources or {}) do
		if type(item) == "table" and type(item.name) == "string" then
			table.insert(names, item.name)
		end
	end
	return names
end

local function count_name(sources, name)
	local count = 0
	for _, ival in ipairs(source_names(sources)) do
		if ival == name then
			count = count + 1
		end
	end
	return count
end

local function make_fake_cmp(filetypes, existing_registered)
	filetypes = filetypes or {}
	local state = {
		filetypes = filetypes,
		registered = existing_registered or {},
		register_calls = 0,
		setup_calls = 0,
	}
	local cmp = {
		config = {
			sources = function(...)
				local out = {}
				for i, group in ipairs({ ... }) do
					for _, source in ipairs(group) do
						source.group_index = i
						table.insert(out, source)
					end
				end
				return out
			end,
		},
		setup = {
			filetype = function(ft, cfg)
				state.setup_calls = state.setup_calls + 1
				state.filetypes[ft] = cfg
			end,
		},
		register_source = function(name, source)
			state.register_calls = state.register_calls + 1
			table.insert(state.registered, { name = name, source = source })
		end,
		get_registered_sources = function()
			return state.registered
		end,
	}
	package.loaded["cmp"] = cmp
	package.loaded["cmp.config"] = { filetypes = state.filetypes }
	return cmp, state
end

local function load_adapter()
	package.loaded["mojo.adapters.nvim-cmp"] = nil
	return require("mojo.adapters.nvim-cmp")
end

print("--- preserve existing mojo filetype config and sources ---")
do
	local existing_sources = {
		{ name = "user_source", option = { custom = true } },
		{ name = "buffer" },
	}
	local existing_mapping = { ["<C-Space>"] = function() end }
	local _, state = make_fake_cmp({
		mojo = {
			sources = existing_sources,
			mapping = existing_mapping,
		},
	})
	local adapter = load_adapter()
	local ok = adapter.setup({})
	local cfg = state.filetypes.mojo
	check(ok == true, "setup() succeeds with existing mojo filetype config")
	check(cfg.mapping == existing_mapping, "existing mojo filetype mapping is preserved")
	check(
		cfg.sources and cfg.sources[1] and cfg.sources[1].name == "user_source" and cfg.sources[1].option.custom == true,
		"existing user source config/options are preserved"
	)
	check(#cfg.sources == 3 and cfg.sources[2].name == "buffer" and cfg.sources[3].name == "mojo", "mojo source merged after user sources")
	check(count_name(cfg.sources, "mojo") == 1, "mojo source added exactly once")
	check(#existing_sources == 2, "caller's existing source list is not mutated")
end

print("--- default sources and repeated setup ---")
do
	local _, state = make_fake_cmp()
	local adapter = load_adapter()
	local ok1 = adapter.setup({})
	local ok2 = adapter.setup({})
	local cfg = state.filetypes.mojo
	check(ok1 == true and ok2 == true, "repeated setup() calls succeed")
	check(state.register_calls == 1, "mojo source registered exactly once across repeated setup")
	local names = source_names(cfg.sources)
	check(
		#names == 4
			and names[1] == "nvim_lsp"
			and names[2] == "mojo"
			and names[3] == "buffer"
			and names[4] == "path",
		"default mojo filetype sources are set with mojo in order"
	)
	check(count_name(cfg.sources, "mojo") == 1, "repeated setup does not duplicate mojo source")
end

print("--- repeated setup preserves later user additions ---")
do
	local _, state = make_fake_cmp()
	local adapter = load_adapter()
	adapter.setup({})
	table.insert(state.filetypes.mojo.sources, { name = "added_later" })
	adapter.setup({})
	local names = source_names(state.filetypes.mojo.sources)
	check(vim.tbl_contains(names, "added_later"), "source added after first setup is preserved")
	check(count_name(state.filetypes.mojo.sources, "mojo") == 1, "mojo source remains unique after repeated setup")
end

print("--- pre-registered mojo source guard ---")
do
	local _, state = make_fake_cmp({}, { { name = "mojo", source = {} } })
	local adapter = load_adapter()
	adapter.setup({})
	check(state.register_calls == 0, "setup() skips registration when mojo source already registered")
end

print(string.rep("=", 60))
print(string.format("Total failures: %d", total_errors))
if total_errors > 0 then
	vim.cmd(string.format("cq %d", math.min(total_errors, 255)))
else
	vim.cmd("cq 0")
end
