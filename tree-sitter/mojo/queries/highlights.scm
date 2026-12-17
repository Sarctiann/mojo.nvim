; ----------------------------------------------------------------------------
; Comments
(comment) @comment @spell

((module
  .
  (comment) @keyword.directive @nospell)
  (#lua-match? @keyword.directive "^#!/"))

; ----------------------------------------------------------------------------
; Symbols
[
  "("
  ")"
  "["
  "]"
  "{"
  "}"
] @punctuation.bracket

[
  ","
  "."
  ":"
  ";"
] @punctuation.delimiter

; Reset highlighting in f-string interpolations
(interpolation) @none @nospell

(interpolation
  [
    "{"
    "}"
  ] @punctuation.special)

(format_expression
  [
    "{"
    "}"
  ] @punctuation.special)

[
  (line_continuation)
  (keyword_only_marker)
  (positional_only_marker)
  (infer_only_marker)
  "`"
  (mlir_type_punctuation)
  (mlir_attr_punctuation)
  (mlir_op_punctuation)
] @punctuation.special

[
  (ellipsis)
  (underscore)
  (import_prefix)
  (wildcard_import)
  (mlir_type_prefix)
  (mlir_attr_prefix)
] @character.special

(list_splat_pattern
  "*" @character.special)

(splat_pattern
  [
    "*"
    "**"
  ] @character.special)

(variadic_parameter
  [
    "*"
    "**"
  ] @character.special)

(variadic_parameter_decl
  [
    "*"
    "**"
  ] @character.special)

(constrained_variadic_parameter_decl
  [
    "*"
    "**"
  ] @character.special)

(except_clause
  "except"
  "*" @character.special)

; ----------------------------------------------------------------------------
; Operators
[
  "="
  "->"
  "+"
  "-"
  "~"
  "^"
  "&"
  "|"
  (mlir_operator)
] @operator

(binary_operator
  operator: [
    "**"
    "*"
    "@"
    "/"
    "//"
    "%"
    "<<"
    ">>"
  ] @operator)

(comparison_operator
  operator: [
    "=="
    "!="
    "<"
    "<="
    ">"
    ">="
  ] @operator)

(walrus_operator
  operator: ":=" @operator)

(augmented_assignment
  operator: [
    "+="
    "-="
    "*="
    "/="
    "//="
    "%="
    "**="
    "@="
    "&="
    "|="
    "^="
    "<<="
    ">>="
  ] @operator)

(dictionary_unpacking
  "**" @operator)

(list_unpacking
  "*" @operator)

; ----------------------------------------------------------------------------
; Keywords
[
  "and"
  "del"
  "in"
  "is not"
  "is"
  "not in"
  "not"
  "or"
] @keyword.operator

[
  "__generator_type"
  "__mlir_region"
  "def"
  "lambda"
] @keyword.function

[
  "abi"
  "as"
  "assert"
  "case"
  "comptime"
  "from"
  "global"
  "nonlocal"
  "pass"
  "ref"
  "var"
  "with"
  "where"
  (thin)
] @keyword

(callable_parameters
  [
    "deinit"
    "imm"
    "mut"
    "out"
    "ref"
    "var"
  ] @keyword.modifier)

(function_type_parameters
  [
    "deinit"
    "imm"
    "mut"
    "out"
    "ref"
    "var"
  ] @keyword.modifier)

(capture_parameter
  [
    "imm"
    "mut"
    "ref"
    "var"
  ] @keyword.modifier)

(accesses
  [
    "imm"
    "mut"
    "none"
  ] @keyword.modifier)

[
  "__enum"
  "__extension"
  "__union"
  "class"
  "enum"
  "extension"
  "struct"
  "trait"
  "union"
] @keyword.type

[
  "__async"
  "__await"
  "async"
  "await"
] @keyword.coroutine

[
  "return"
  "yield"
] @keyword.return

(yield
  "from" @keyword.return)

[
  "elif"
  "else"
  "guard"
  "if"
  "match"
] @keyword.conditional

(case_clause
  "case" @keyword.conditional)

(conditional_case_clause
  "case" @keyword.conditional)

[
  "break"
  "continue"
  "for"
  "while"
] @keyword.repeat

[
  "except"
  "finally"
  "raise"
  "raises"
  "try"
] @keyword.exception

(raise_statement
  "from" @keyword.exception)

(try_statement
  (else_clause
    "else" @keyword.exception))

"import" @keyword.import

(aliased_import
  "as" @keyword.import)

(selective_import_statement
  "from" @keyword.import)

; ----------------------------------------------------------------------------
; Literals
[
  (true)
  (false)
] @boolean

; ----------------------------------------------------------------------------
; Numeric literals
(integer) @number

(float) @number.float

; ----------------------------------------------------------------------------
; Strings
(mlir_string) @string.special

(string) @string

(abi
  (string) @string.special)

[
  (escape_sequence)
  (escape_interpolation)
] @string.escape

; ----------------------------------------------------------------------------
; Docstrings
(module
  (string
    (string_content) @spell) @string.documentation)

(block
  (string
    (string_content) @spell) @string.documentation)

; ----------------------------------------------------------------------------
; Variables
(identifier) @variable

(escaped_identifier
  (escaped_identifier_content) @variable)

; ----------------------------------------------------------------------------
; Subscripts
((member_subscript
  value: (identifier) @variable.member)
  (#lua-match? @variable.member "^[a-z0-9_].*$"))

([
  (member_subscript
    value: (identifier) @type)
  (subscript
    value: (identifier) @type)
]
  (#lua-match? @type "^_*[A-Z][A-Za-z0-9_]*$"))

; ----------------------------------------------------------------------------
; Member accesses
((member_access
  member: (identifier) @variable.member)
  (#lua-match? @variable.member "^[a-z0-9_].*$"))

([
  (member_access
    value: (identifier) @type)
  (member_access
    member: (identifier) @type)
]
  (#lua-match? @type "^_*[A-Z][A-Za-z0-9_]*$"))

((member_access
  value: (identifier) @variable.builtin)
  (#eq? @variable.builtin "self"))

; ----------------------------------------------------------------------------
; Function calls
(call
  function: [
    (identifier) @function.call
    (subscript
      value: (identifier) @function.call)
  ])

(member_call
  function: [
    (identifier) @function.method.call
    (member_subscript
      value: (identifier) @function.method.call)
  ])

([
  (call
    function: [
      (identifier) @constructor
      (subscript
        value: (identifier) @constructor)
    ])
  (member_call
    function: [
      (identifier) @constructor
      (member_subscript
        value: (identifier) @constructor)
    ])
]
  (#lua-match? @constructor "^_*[A-Z]"))

((call
  function: (identifier) @function.builtin)
  (#any-of? @function.builtin "conforms_to" "debug_assert" "origin_of" "print" "type_of"))

((call
  function: (subscript
    value: (identifier) @function.builtin))
  (#any-of? @function.builtin "bit_width_of" "debug_assert" "rebind" "rebind_var"))

; ----------------------------------------------------------------------------
; Parameters
(parameter_member
  value: [
    (identifier) @variable.parameter
    (subscript
      value: (identifier) @variable.parameter)
  ])

(parameter_member
  member: (identifier) @variable.parameter)

(generic_parameter
  value: (identifier) @variable.parameter)

(parameter
  (identifier) @variable.parameter)

(named_parameter
  name: (identifier) @variable.parameter)

([
  (parameter_member
    value: [
      (identifier) @type
      (subscript
        value: (identifier) @type)
    ])
  (parameter_member
    member: (identifier) @type)
  (generic_parameter
    value: (identifier) @type)
  (parameter
    (identifier) @type)
  (named_parameter
    name: (identifier) @type)
  (conformance
    (_
      (identifier) @type))
]
  (#lua-match? @type "^_*[A-Z][A-Za-z0-9_]*$"))

; ----------------------------------------------------------------------------
; MLIR
(dotted_mlir_identifier
  (identifier)
  (identifier) @variable.member)

(mlir_op
  (dotted_mlir_identifier
    (identifier)
    (identifier) @function.call))

(mlir_op_template_parameters
  .
  (dotted_mlir_identifier
    (identifier)
    (identifier) @function.call))

(mlir_op
  .
  "__mlir_op" @type.builtin)

(mlir_type
  .
  [
    "__mlir_type"
    "__mlir_deferred_type"
  ] @type.builtin)

(mlir_attr
  .
  [
    "__mlir_attr"
    "__mlir_deferred_attr"
  ] @type.builtin)

((dotted_mlir_identifier
  .
  (identifier) @type.builtin)
  (#any-of? @type.builtin "co" "hlcf" "index" "kgen" "lit" "llvm" "nvvm" "pop"))

; ----------------------------------------------------------------------------
; Callable parameters
(keyword_argument
  name: (identifier) @variable.parameter)

(constrained_mlir_parameter_decl
  name: (identifier) @variable.parameter)

(variadic_parameter_decl
  name: (identifier) @variable.parameter)

(parameter_decl
  name: (identifier) @variable.parameter)

(lambda_default_parameter_decl
  name: (identifier) @variable.parameter)

(constrained_variadic_parameter_decl
  name: (identifier) @variable.parameter)

(constrained_parameter_decl
  name: (identifier) @variable.parameter)

(default_parameter_decl
  name: (identifier) @variable.parameter)

([
  (callable_parameter/parameter_decl
    name: (identifier) @variable.builtin)
  (callable_parameter/constrained_parameter_decl
    name: (identifier) @variable.builtin)
]
  (#eq? @variable.builtin "self"))

; ----------------------------------------------------------------------------
; Capture parameters
(capture_parameter
  name: (identifier) @variable)

; ----------------------------------------------------------------------------
; Parameter declarations
([
  (parameter_declaration/variadic_parameter_decl
    name: (identifier) @type.definition)
  (parameter_declaration/parameter_decl
    name: (identifier) @type.definition)
  (parameter_declaration/constrained_variadic_parameter_decl
    name: (identifier) @type.definition)
  (parameter_declaration/constrained_parameter_decl
    name: (identifier) @type.definition)
  (parameter_declaration/default_parameter_decl
    name: (identifier) @type.definition)
  (parameter_declaration/default_parameter_decl
    (constrained_parameter_decl
      name: (identifier) @type.definition))
  (constrained_comptime_parameter
    name: (identifier) @type.definition)
  (comptime_parameter
    name: (identifier) @type.definition)
]
  (#lua-match? @type.definition "^_*[A-Z][A-Za-z0-9_]*$"))

; ----------------------------------------------------------------------------
; Decorators
(decorator
  "@" @attribute
  [
    (identifier) @attribute
    (member_access
      member: [
        (identifier) @attribute
        (member_call
          function: (identifier) @attribute)
      ] .)
    (member_call
      function: (identifier) @attribute)
    (call
      function: (identifier) @attribute)
  ])

((decorator
  (identifier) @attribute.builtin)
  (#any-of? @attribute.builtin
    "__doc_inline" "always_inline" "doc_hidden" "export" "fieldwise_init" "implicit" "no_inline"
    "staticmethod"))

((decorator
  (call
    function: (identifier) @attribute.builtin))
  (#any-of? @attribute.builtin "align" "always_inline" "deprecated" "export" "inline"))

((decorator
  (member_access
    value: (identifier) @attribute.builtin @_first
    .
    member: (member_call
      function: (identifier) @attribute.builtin @_second)))
  (#eq? @_first "compiler")
  (#eq? @_second "register"))

; ----------------------------------------------------------------------------
; Function declarations
(function_signature
  name: (identifier) @function)

(type_conversion) @function.macro

; ----------------------------------------------------------------------------
; Trait declarations
(trait_header
  name: (identifier) @type.definition)

(trait_declaration
  body: (block
    [
      (function_declaration
        (function_signature
          name: (identifier) @function.method))
      (decorated_declaration
        declaration: (function_declaration
          (function_signature
            name: (identifier) @function.method)))
    ]))

; ----------------------------------------------------------------------------
; EnumLike declarations
(enumlike_header
  name: (identifier) @type.definition)

(enumlike_declaration
  body: (block
    [
      (function_declaration
        (function_signature
          name: (identifier) @function.method))
      (decorated_declaration
        declaration: (function_declaration
          (function_signature
            name: (identifier) @function.method)))
    ]))

((enumlike_declaration
  body: (block
    [
      (function_declaration
        (function_signature
          name: (identifier) @constructor))
      (decorated_declaration
        declaration: (function_declaration
          (function_signature
            name: (identifier) @constructor)))
    ]))
  (#eq? @constructor "__init__"))

; ----------------------------------------------------------------------------
; Extension declarations
(extension_header
  name: (identifier) @type)

(extension_declaration
  body: (block
    [
      (function_declaration
        (function_signature
          name: (identifier) @function.method))
      (decorated_declaration
        declaration: (function_declaration
          (function_signature
            name: (identifier) @function.method)))
    ]))

; ----------------------------------------------------------------------------
; Struct declarations
(struct_header
  name: (identifier) @type.definition)

((struct_declaration
  body: (block
    [
      (assignment
        left: (constrained_lhs
          (identifier) @variable.member))
      (decorated_declaration
        declaration: (assignment
          left: (constrained_lhs
            (identifier) @variable.member)))
    ]))
  (#lua-match? @variable.member "^[a-z0-9_].*$"))

(struct_declaration
  body: (block
    [
      (function_declaration
        (function_signature
          name: (identifier) @function.method))
      (decorated_declaration
        declaration: (function_declaration
          (function_signature
            name: (identifier) @function.method)))
    ]))

((struct_declaration
  body: (block
    [
      (function_declaration
        (function_signature
          name: (identifier) @constructor))
      (decorated_declaration
        declaration: (function_declaration
          (function_signature
            name: (identifier) @constructor)))
    ]))
  (#eq? @constructor "__init__"))

; ----------------------------------------------------------------------------
; MLIR region declarations
(mlir_region_signature
  name: (identifier) @function)

; ----------------------------------------------------------------------------
; Imports
(selective_import_statement
  module: [
    (import
      name: (dotted_identifier
        (identifier) @module))
    (relative_import
      name: (dotted_identifier
        (identifier) @module))
  ])

((import_list
  [
    (import
      name: (dotted_identifier
        (identifier) @type))
    (aliased_import
      name: (dotted_identifier
        (identifier) @type))
    (aliased_import
      alias: (identifier) @type)
  ])
  (#lua-match? @type "^_*[A-Z][A-Za-z0-9_]*$"))

(module_import_statement
  module: [
    (import
      name: (dotted_identifier
        (identifier) @module))
    (aliased_import
      name: (dotted_identifier
        (identifier) @module)
      alias: (identifier) @module)
  ])

; ----------------------------------------------------------------------------
; Constants
((identifier) @constant
  (#lua-match? @constant "^_*[A-Z]{2}[A-Z0-9_]*$"))

(none) @constant.builtin

; ----------------------------------------------------------------------------
; Built-in types
(self) @type.builtin

((member_access
  value: (subscript
    value: (identifier) @type.builtin))
  (#eq? @type.builtin "reflect"))

([
  (generic_parameter
    value: (identifier) @type.builtin)
  (subscript
    value: (identifier) @type.builtin)
]
  (#any-of? @type.builtin "SIMD" "Reflected"))

((import_list
  [
    (import
      name: (dotted_identifier
        (identifier) @type.builtin))
    (aliased_import
      name: (dotted_identifier
        (identifier) @type.builtin))
  ])
  (#any-of? @type.builtin "SIMD" "Reflected"))
