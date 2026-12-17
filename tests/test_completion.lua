-- test_completion.lua
-- Run: nvim --headless --cmd "set rtp^=$PWD" -c "luafile tests/test_completion.lua" -c "qa!"

local total_errors = 0

local function fail(msg)
	print("  FAIL: " .. msg)
	total_errors = total_errors + 1
end

local function pass(msg)
	print("  PASS: " .. msg)
end

local completion = require("mojo.completion")

local function has(list, item)
	for _, v in ipairs(list) do
		if v == item then
			return true
		end
	end
	return false
end

local function check_present(list, label, names)
	for _, name in ipairs(names) do
		if has(list, name) then
			pass(label .. " contains " .. name)
		else
			fail(label .. " missing " .. name)
		end
	end
end

local function check_absent(list, label, names)
	for _, name in ipairs(names) do
		if not has(list, name) then
			pass(label .. " does not contain " .. name)
		else
			fail(label .. " should NOT contain " .. name)
		end
	end
end

-- Types still in v1.3.0 prelude (deprecated aliases retained upstream)
check_present(completion.types, "types", { "StringSlice", "OptionalPointer" })

-- Types: removed from stdlib -> must be removed; File -> FileHandle
check_absent(completion.types, "types", {
	"UnsafePointer",
	"InlineArray",
	"Result",
	"Regex",
	"File",
	"Address",
	"Reference",
	"Vector",
	"DynamicVector",
	"StringRef",
	"CompletionFlag",
	"Deinitable",
})
check_present(completion.types, "types", {
	"FileHandle",
	"InlineLevel",
	"CompilationTarget",
	"MaybeUninit",
	"CStringSpan",
	"RawFileDescriptor",
	"FileDescriptor",
	"BorrowedFileDescriptor",
	"IOError",
	"IOErrorKind",
	"Endian",
	"Alignment",
	"ImmSpan",
	"MutSpan",
	"CallingConvention",
	"ImmAnyOrigin",
	"UnsafeUntrackedOrigin",
	"ImmUnsafeUntrackedOrigin",
	"MutUnsafeUntrackedOrigin",
})

-- Keywords: real v1.3.0 keywords missing
check_present(completion.keywords, "keywords", {
	"where",
	"abi",
	"type_of",
	"origin_of",
	"conforms_to",
	"__async",
	"__await",
})
check_present(completion.keywords, "keywords", { "match", "case", "comptime", "enum", "union", "guard" })

-- Keywords: stale (removed in v1.1.0 / superseded in v1.2.0)
check_absent(completion.keywords, "keywords", {
	"alias",
	"async",
	"await",
	"read",
	"borrowed",
	"inout",
	"exec",
	"fn",
	"register_passable",
})

-- Builtins: need explicit imports (not in prelude) -> removed; trait_downcast removed in 1.1
check_absent(completion.builtins, "builtins", {
	"abort",
	"external_call",
	"constrained",
	"trait_downcast",
})

-- Builtins: in prelude but missing -> added
check_present(completion.builtins, "builtins", { "alloc", "index", "deinit", "hash_bytes", "filter" })

-- Snippets: ldef emits `let` which is not in the grammar -> removed
local ldef = nil
for _, s in ipairs(completion.snippets) do
	if s.trigger == "ldef" then
		ldef = s
		break
	end
end
if ldef == nil then
	pass("snippets does not contain ldef (let is not a Mojo keyword)")
else
	fail("snippets should not contain ldef (emits invalid `let`)")
end

-- Snippets: match / pattern-matching / 1.3 declaration snippets present
local function find_snippet(trigger)
	for _, s in ipairs(completion.snippets) do
		if s.trigger == trigger then
			return s
		end
	end
	return nil
end

if find_snippet("alias") == nil then
	pass("snippets does not contain alias (keyword removed in Mojo 1.1)")
else
	fail("snippets should not contain alias (keyword removed in Mojo 1.1)")
end

local comptime = find_snippet("comptime")
if comptime and comptime.body:find("comptime ", 1, true) then
	pass("comptime snippet emits comptime alias declaration")
else
	fail("comptime snippet should emit 'comptime <Name> = <Type>'")
end

for _, trigger in ipairs({ "match", "ifcase", "whilecase", "enum", "union", "guard" }) do
	if find_snippet(trigger) then
		pass("snippets contains " .. trigger)
	else
		fail("snippets missing " .. trigger)
	end
end

-- Snippets: dinit must use the `deinit` convention
local dinit = find_snippet("dinit")
if dinit and dinit.body == "def __deinit__(deinit self):\n\t$0" then
	pass("dinit snippet uses def __deinit__(deinit self):")
else
	fail("dinit snippet should be 'def __deinit__(deinit self):', got: " .. tostring(dinit and dinit.body or "nil"))
end

print(string.rep("=", 60))
print(string.format("Total failures: %d", total_errors))
if total_errors > 0 then
	vim.cmd(string.format("cq %d", math.min(total_errors, 255)))
else
	vim.cmd("cq 0")
end
