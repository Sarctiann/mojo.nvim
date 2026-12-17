-- test_blink.lua
-- Run: nvim --headless --cmd "set rtp^=$PWD" -c "luafile tests/test_blink.lua" -c "qa!"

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

local function make_fake_blink()
	local config = {
		sources = {
			default = { "lsp", "path", "snippets", "buffer" },
			per_filetype = {},
			providers = {
				lsp = { name = "lsp", module = "blink.cmp.sources.lsp" },
				buffer = { name = "buffer", module = "blink.cmp.sources.buffer" },
			},
		},
	}
	local state = {
		config = config,
		setup_calls = 0,
		filetype_provider_ids = {},
	}
	local blink
	blink = {
		config = config,
		setup = function(opts)
			state.setup_calls = state.setup_calls + 1
			if state.setup_calls > 1 then
				return
			end
			config = vim.tbl_deep_extend("force", config, opts or {})
			state.config = config
			package.loaded["blink.cmp.config"] = config
			blink.config = config
		end,
		add_source_provider = function(id, provider)
			if config.sources.providers[id] ~= nil then
				error("Provider with id " .. id .. " already exists")
			end
			config.sources.providers[id] = provider
		end,
		add_filetype_source = function(filetype, id)
			state.filetype_provider_ids[filetype] = state.filetype_provider_ids[filetype] or {}
			table.insert(state.filetype_provider_ids[filetype], id)
		end,
	}
	package.loaded["blink.cmp"] = blink
	package.loaded["blink.cmp.config"] = config
	return blink, state
end

local function load_adapter()
	package.loaded["mojo.adapters.blink"] = nil
	return require("mojo.adapters.blink")
end

local function enabled_provider_ids(state, filetype)
	local cfg = state.config
	local default = cfg.sources.default
	local providers = {}
	local per = cfg.sources.per_filetype[filetype]
	local user_defined = per ~= nil
	if per ~= nil then
		vim.list_extend(providers, per)
		if per.inherit_defaults then
			vim.list_extend(providers, default)
		end
	end
	vim.list_extend(providers, state.filetype_provider_ids[filetype] or {})
	if not user_defined then
		vim.list_extend(providers, default)
	end
	local seen, out = {}, {}
	for _, id in ipairs(providers) do
		if not seen[id] then
			seen[id] = true
			table.insert(out, id)
		end
	end
	return out
end

print("--- M.opts schema ---")
do
	local adapter = load_adapter()
	local cfg = adapter.opts({})
	check(cfg.providers == nil, "opts() omits legacy top-level providers")
	local provider = vim.tbl_get(cfg, "sources", "providers", "mojo")
	check(
		type(provider) == "table" and provider.module == "mojo.adapters.blink" and type(provider.opts) == "table",
		"opts() exposes sources.providers.mojo with module and opts"
	)
	local per = vim.tbl_get(cfg, "sources", "per_filetype", "mojo")
	check(
		type(per) == "table" and vim.tbl_contains(per, "mojo") and vim.tbl_contains(per, "lsp"),
		"opts() exposes sources.per_filetype.mojo provider list"
	)
	check(
		vim.tbl_get(cfg, "sources", "completion") == nil,
		"opts() omits legacy sources.completion.enabled_providers"
	)
end

print("--- mojo setup before user blink setup ---")
do
	local blink, state = make_fake_blink()
	local adapter = load_adapter()
	local ok = adapter.setup({})
	check(ok == true, "setup() succeeds before user blink setup")
	check(state.setup_calls == 0, "setup() does not call blink.setup()")
	check(state.config.sources.providers.mojo ~= nil, "setup() registers mojo provider at runtime")

	blink.setup({
		sources = {
			providers = {
				user_provider = { name = "user", module = "user.module" },
			},
		},
	})
	check(state.setup_calls == 1, "user's later blink.setup() still runs")
	check(state.config.sources.providers.mojo ~= nil, "mojo provider survives later user setup")
	check(state.config.sources.providers.user_provider ~= nil, "later user provider is kept")
	local enabled = enabled_provider_ids(state, "mojo")
	check(vim.tbl_contains(enabled, "mojo"), "mojo filetype source active after later user setup")
end

print("--- mojo setup after user blink setup with existing sources ---")
do
	local blink, state = make_fake_blink()
	local adapter = load_adapter()
	blink.setup({
		sources = {
			providers = {
				user_provider = { name = "user", module = "user.module" },
			},
			per_filetype = {
				mojo = { "user_source", inherit_defaults = true },
			},
		},
	})
	local ok = adapter.setup({})
	check(ok == true, "setup() succeeds after user blink setup")
	check(state.setup_calls == 1, "setup() does not call blink.setup() after user config")
	check(state.config.sources.providers.mojo ~= nil, "mojo provider registered on existing config")
	check(state.config.sources.providers.user_provider ~= nil, "existing user provider preserved")
	local per = state.config.sources.per_filetype.mojo
	check(
		per and per[1] == "user_source" and per.inherit_defaults == true,
		"existing per-filetype sources and inherit_defaults preserved"
	)
	local enabled = enabled_provider_ids(state, "mojo")
	check(
		vim.tbl_contains(enabled, "user_source")
			and vim.tbl_contains(enabled, "mojo")
			and vim.tbl_contains(enabled, "lsp"),
		"user sources, mojo source, and inherited defaults all enabled"
	)
end

print("--- existing mojo provider and repeated setup ---")
do
	local _, state = make_fake_blink()
	local adapter = load_adapter()
	local custom = { name = "custom mojo", module = "user.custom_mojo" }
	state.config.sources.providers.mojo = custom
	local ok1 = adapter.setup({})
	local ok2 = adapter.setup({})
	check(ok1 == true and ok2 == true, "repeated setup() calls succeed")
	check(state.config.sources.providers.mojo == custom, "existing user mojo provider is not overwritten")
	local ids = state.filetype_provider_ids.mojo or {}
	local count = 0
	for _, id in ipairs(ids) do
		if id == "mojo" then
			count = count + 1
		end
	end
	check(count == 1, "mojo filetype source registered once across repeated setup")
end

print(string.rep("=", 60))
print(string.format("Total failures: %d", total_errors))
if total_errors > 0 then
	vim.cmd(string.format("cq %d", math.min(total_errors, 255)))
else
	vim.cmd("cq 0")
end
