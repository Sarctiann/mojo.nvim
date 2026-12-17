local M = {}

--- @class Mojo-lang.CompletionItem
--- @field label string
--- @field kind integer vim.lsp.protocol.CompletionItemKind
--- @field detail string|nil

--- Mojo declaration keywords (anonymous tokens in the grammar).
--- @type string[]
M.keywords = {
	-- Python-compatible
	"as",
	"assert",
	"__async",
	"__await",
	"break",
	"class",
	"continue",
	"def",
	"del",
	"elif",
	"else",
	"except",
	"finally",
	"for",
	"from",
	"global",
	"if",
	"import",
	"in",
	"is",
	"lambda",
	"nonlocal",
	"not",
	"or",
	"and",
	"pass",
	"raise",
	"return",
	"try",
	"while",
	"with",
	"yield",
	"match",
	"case",
	"enum",
	"union",
	"guard",
	-- Mojo-specific
	"struct",
	"trait",
	"var",
	"comptime",
	"raises",
	"type_of",
	"origin_of",
	"conforms_to",
	"where",
	"thin",
	"abi",
	"mut",
	"imm",
	"ref",
	"out",
	"deinit",
	"self",
	"Self",
	"True",
	"False",
	"None",
}

--- Audited against Mojo stdlib tag mojo/v1.3.0 (Mojo/stdlib/std/prelude/__init__.mojo).
--- Python-only names dropped; capitalized types go in M.types.
--- @type string[]
M.builtins = {
	"abs",
	"all",
	"alloc",
	"any",
	"ascii",
	"atof",
	"atol",
	"bin",
	"breakpoint",
	"chr",
	"debug_assert",
	"deinit",
	"divmod",
	"enumerate",
	"filter",
	"hash",
	"hash_bytes",
	"hex",
	"index",
	"input",
	"iter",
	"len",
	"map",
	"materialize",
	"max",
	"min",
	"next",
	"oct",
	"open",
	"ord",
	"partition",
	"pow",
	"print",
	"range",
	"rebind",
	"rebind_var",
	"reflect",
	"repr",
	"reversed",
	"round",
	"slice",
	"sort",
	"swap",
	"zip",
}

--- Mojo standard-library types (capitalized, match @constructor highlight).
--- @type string[]
M.types = {
	"Bool",
	"Int",
	"Int8",
	"Int16",
	"Int32",
	"Int64",
	"UInt8",
	"UInt16",
	"UInt32",
	"UInt64",
	"Float16",
	"Float32",
	"Float64",
	"String",
	"List",
	"Dict",
	"Set",
	"Tuple",
	"Optional",
	"Error",
	"Path",
	"FileHandle",
	"FileDescriptor",
	"BorrowedFileDescriptor",
	"IOError",
	"IOErrorKind",
	"SIMD",
	"SIMDLength",
	"DType",
	"Pointer",
	"MutPointer",
	"ImmPointer",
	"OptionalPointer",
	"Span",
	"ImmSpan",
	"MutSpan",
	"Array",
	"StringSpan",
	"StringSlice",
	"StringDict",
	"BinaryHeap",
	"WeakPointer",
	"Allocation",
	"ThinAllocation",
	"Layout",
	"Alignment",
	"UntrackedOrigin",
	"UnsafeUntrackedOrigin",
	"ImmUnsafeUntrackedOrigin",
	"MutUnsafeUntrackedOrigin",
	"ImmAnyOrigin",
	"UnsafeAnyOrigin",
	"DevicePointer",
	"DeviceContextList",
	"ReflectedFn",
	"InlineLevel",
	"CompilationTarget",
	"CallingConvention",
	"MaybeUninit",
	"CStringSpan",
	"RawFileDescriptor",
	"Endian",
}

--- @class Mojo-lang.Snippet
--- @field trigger string
--- @field body string
--- @field description string

--- @type Mojo-lang.Snippet[]
M.snippets = {
	{
		trigger = "def",
		body = "def ${1:name}(${2})$3 -> ${4:Type}:\n\t$0",
		description = "def definition with return type",
	},
	{ trigger = "sdef", body = "def ${1:name}(${2})${3}:\n\t$0", description = "def definition without return type" },
	{ trigger = "struct", body = "struct ${1:Name}:\n\t$0", description = "struct definition" },
	{ trigger = "trait", body = "trait ${1:Name}:\n\t$0", description = "trait definition" },
	{ trigger = "enum", body = "enum ${1:Name}:\n\tcase ${2:first}\n\t$0", description = "enum declaration" },
	{ trigger = "union", body = "union ${1:Name}:\n\tcase ${2:variant}()\n\t$0", description = "union declaration" },
	{ trigger = "vdef", body = "var ${1:name}: ${2:Type} = ${3:value}", description = "var definition" },
	{ trigger = "comptime", body = "comptime ${1:Name} = ${2:Type}", description = "comptime alias declaration" },
	{ trigger = "dinit", body = "def __deinit__(deinit self):\n\t$0", description = "destructor definition" },
	{ trigger = "ifl", body = "if ${1:cond}:\n\t$0", description = "if block" },
	{ trigger = "elfl", body = "elif ${1:cond}:\n\t$0", description = "elif block" },
	{ trigger = "ell", body = "else:\n\t$0", description = "else block" },
	{ trigger = "forl", body = "for ${1:x} in ${2:range}:\n\t$0", description = "for loop" },
	{ trigger = "wl", body = "while ${1:cond}:\n\t$0", description = "while loop" },
	{ trigger = "guard", body = "guard ${1:condition} else:\n\t$0", description = "guard statement" },
	{ trigger = "tc", body = "try:\n\t$0\nexcept ${1:Error}:\n\t${2:pass}", description = "try/except block" },
	{
		trigger = "match",
		body = "match ${1:value}:\n\tcase ${2:_}:\n\t\t$0",
		description = "match statement",
	},
	{
		trigger = "ifcase",
		body = "if case ${1:pattern} = ${2:value}:\n\t$0",
		description = "if case pattern match",
	},
	{
		trigger = "whilecase",
		body = "while case ${1:pattern} = ${2:value}:\n\t$0",
		description = "while case pattern match",
	},
}

local KWORD = 14
local FUNC = 3
local CLASS = 7
local SNIP = 15

--- @return Mojo-lang.CompletionItem[]
function M.all_items()
	local items = {} --- @type Mojo-lang.CompletionItem[]

	for _, kw in ipairs(M.keywords) do
		table.insert(items, { label = kw, kind = KWORD, detail = "keyword" })
	end

	for _, fn in ipairs(M.builtins) do
		table.insert(items, { label = fn, kind = FUNC, detail = "builtin" })
	end

	for _, ty in ipairs(M.types) do
		table.insert(items, { label = ty, kind = CLASS, detail = "type" })
	end

	for _, sn in ipairs(M.snippets) do
		table.insert(items, { label = sn.trigger, kind = SNIP, detail = sn.description })
	end

	return items
end

return M
