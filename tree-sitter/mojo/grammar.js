/**
 * @file Mojo grammar for tree-sitter
 * @author Max Brunsfeld <maxbrunsfeld@gmail.com>
 * @license MIT
 * @see {@link https://mojolang.org/nightly/docs/reference|Mojo reference}
 * @see {@link https://docs.python.org/3/reference/grammar.html|Python 3 grammar}
 */

/// <reference types="tree-sitter-cli/dsl" />

// https://mojolang.org/nightly/docs/reference/keywords
const MOJO_GLOBAL_KEYWORDS = [
  'Self',
  '__async',
  '__await',
  '__extension',
  '__generator_type',
  '__mlir_region',
  'case',
  'comptime',
  'enum',
  'guard',
  'match',
  'ref',
  'struct',
  'trait',
  'union',
  'var',
];

// https://docs.python.org/3/reference/lexical_analysis.html#keywords
const PYTHON_GLOBAL_KEYWORDS = [
  'False',
  'None',
  'True',
  'and',
  'as',
  'assert',
  'async',
  'await',
  'break',
  'class',
  'continue',
  'def',
  'del',
  'elif',
  'else',
  'except',
  'finally',
  'for',
  'from',
  'global',
  'if',
  'import',
  'in',
  'is',
  'lambda',
  'nonlocal',
  'not',
  'or',
  'pass',
  'raise',
  'return',
  'try',
  'while',
  'with',
  'yield',
];

export default grammar({
  name: 'mojo',

  extras: $ => [
    /[\s\f\uFEFF\u2060\u200B]|\r?\n/,
    $.comment,
    $.line_continuation,
  ],

  externals: $ => [
    $._newline,
    $._indent,
    $._dedent,
    $.mlir_op_punctuation,
    $.mlir_attr_prefix,
    $.mlir_attr_punctuation,
    $.mlir_operator,
    $.mlir_type_prefix,
    $.mlir_type_punctuation,
    $.string_start,
    $._string_content,
    $.escape_interpolation,
    $.string_end,
    $.escaped_identifier_content,

    // Mark comments as external tokens so that the external scanner is always
    // invoked, even if no external token is expected. This allows for better
    // error recovery, because the external scanner can maintain the overall
    // structure by returning dedent tokens whenever a dedent occurs, even
    // if no dedent is expected.
    $.comment,

    // Allow the external scanner to check for the validity of closing brackets
    // so that it can avoid returning dedent tokens between brackets.
    ']',
    ')',
    '}',
    'except',
    $._error_sentinel,
  ],

  conflicts: $ => [
    [$.argument, $._flexible_expression],
    [$.pattern, $.primary_expression],
    [$.pattern, $._primary],
    [$.list_pattern, $.list],
    [$.tuple_pattern, $.tuple],
  ],

  precedences: $ => [
    [$.exception, $.primary_expression],
    [$.with_item, $._flexible_expression],
    [$.aliased_exception, $.primary_expression],
    [$._parameterized_ref_conv, $._ref_conv],
    [$.parameter_decl, $._primary],
    [$.variadic_parameter_decl, $._primary],
    [$._mlir_parameter, $.dotted_mlir_identifier],
    [$.variadic_parameter, $.primary_expression],
    [$.parameter, $._primary],
    [$._non_composite_parameter, $._primary],
    [$._standalone_parameter, $.primary_expression],
    [$.value_pattern, $.binary_operator],
    [$.initializer_list_pattern, $.dictionary_pattern],
    [$._dictionary_elements_pattern, $._pattern],
    [$.parenthesized_expression, $.with_item],
    [$._dictionary_element, $.argument],
    [$.dictionary, $.initializer_list],
    [$._condition, $.ternary_conditional],
    [$.conditional_case_clause, $.ternary_conditional],
    [$.ternary_conditional, $.lambda],
    [$.walrus_operator, $.lambda],
    [$.boolean_operator, $.lambda],
    [$.binary_operator, $.expression],

    // https://mojolang.org/nightly/docs/reference/operators/#from-highest-to-lowest-precedence
    [
      'call',
      $.await,
      'exponentiation',
      'unary',
      'multiplicative',
      'additive',
      'bitwise_shift',
      'bitwise_and',
      'bitwise_xor',
      'bitwise_or',
      'comparisons',
      $.not_operator,
      'and',
      'or',
      $.ternary_conditional,
      $.walrus_operator,
    ],

    ['any_identifier', 'identifier'],
  ],

  supertypes: $ => [
    $.expression_statement,
    $.parameter_declaration,
    $.function_type_parameter,
    $.callable_parameter,
    $.lambda_parameter,
    $.conformance_parameter,
    $.parameter_expression,
    $.argument,
    $.pattern,
    $.expression,
    $.primary_expression,
  ],

  inline: $ => [
    $._simple_statement,
    $._import,
    $._alias,
    $._compound_statement,
    $._if_clause,
    $._async,
    $._exception,
    $._with_item,
    $._function_effect,
    $._access_conv,
    $._ref_capture,
    $._owned_capture,
    $._function_type,
    $._convention,
    $._any_parameter_decl,
    $._lambda_parameter,
    $._parameter_decl,
    $._variadic_parameter_decl,
    $._parameter_member,
    $._constraint,
    $._constraint_parameter,
    $._declaration_convention,
    $._comprehension_clauses,
    $._collection_element,
    $._f_expression,
    $._expressions,
    $._atom,
    $._mlir_identifier,
  ],

  reserved: {
    global: _ => [...MOJO_GLOBAL_KEYWORDS, ...PYTHON_GLOBAL_KEYWORDS],
    any_identifier: _ => [],
  },

  word: $ => $.identifier,

  rules: {
    module: $ => repeat($._statement),

    _statement: $ => choice($._simple_statements, $._compound_statement),

    // -----------------------------------------------------------------------
    // Simple statements

    _simple_statements: $ =>
      seq(sep($._simple_statement, ';', true), $._newline),

    _simple_statement: $ =>
      choice(
        $.module_import_statement,
        $.selective_import_statement,
        $.assert_statement,
        $.return_statement,
        $.del_statement,
        $.raise_statement,
        $.pass_statement,
        $.break_statement,
        $.continue_statement,
        $.global_statement,
        $.nonlocal_statement,
        $.expression_statement,
        $.comptime_statement,
        $.enumlike_case,
      ),

    module_import_statement: $ =>
      seq('import', trailingCommaSep(field('module', $._absolute_import))),

    selective_import_statement: $ =>
      seq(
        'from',
        field('module', choice($.import, $.relative_import)),
        'import',
        choice($.import_list, $.wildcard_import),
      ),

    import_list: $ => choice($._import_list, seq('(', $._import_list, ')')),
    _import_list: $ => trailingCommaSep($._absolute_import),
    _absolute_import: $ => choice($.import, $.aliased_import),

    wildcard_import: _ => '*',
    import: $ => $._import,
    aliased_import: $ => seq($._import, $._alias),
    relative_import: $ => seq($.import_prefix, optional($._import)),

    import_prefix: _ => token(repeat1('.')),
    _import: $ => field('name', $.dotted_identifier),
    _alias: $ => seq('as', field('alias', $._identifier)),

    assert_statement: $ =>
      seq(optional('comptime'), 'assert', commaSep($.expression)),

    return_statement: $ =>
      seq('return', optional(choice($.mlir_attr, $._expressions))),

    del_statement: $ => seq('del', $._expressions),

    raise_statement: $ =>
      seq(
        'raise',
        optional($.expression),
        optional(seq('from', field('cause', $.expression))),
      ),

    pass_statement: _ => prec.left('pass'),
    break_statement: _ => prec.left('break'),
    continue_statement: _ => prec.left('continue'),

    global_statement: $ => seq('global', commaSep($._identifier)),
    nonlocal_statement: $ => seq('nonlocal', commaSep($._identifier)),

    expression_statement: $ =>
      choice($.assignment, $.augmented_assignment, $.yield, $._expressions),

    comptime_statement: $ =>
      seq(
        'comptime',
        choice(
          field('left', $.constrained_comptime_parameter),
          seq(
            field(
              'left',
              choice($.comptime_parameter, $.constrained_comptime_parameter),
            ),
            '=',
            field('right', $._comptime_rhs),
          ),
        ),
      ),

    // -----------------------------------------------------------------------
    // Compound statements

    _compound_statement: $ =>
      choice(
        $.if_statement,
        $.guard_statement,
        $.for_statement,
        $.while_statement,
        $.try_statement,
        $.with_statement,
        $.match_statement,
        $.function_declaration,
        $.mlir_region_declaration,
        $.struct_declaration,
        $.extension_declaration,
        $.enumlike_declaration,
        $.trait_declaration,
        $.decorated_declaration,
      ),

    if_statement: $ =>
      seq(
        $._if_statement_header,
        ':',
        field('consequence', $._suite),
        repeat(field('alternative', $.elif_clause)),
        optional(field('alternative', $.else_clause)),
      ),
    _if_statement_header: $ => seq(optional('comptime'), $._if_clause),
    _if_clause: $ => seq('if', field('condition', $._conditions)),
    _conditions: $ => sep($._condition, ';'),
    _condition: $ => choice($.conditional_case_clause, $.expression),

    elif_clause: $ =>
      seq(
        'elif',
        field('condition', $._conditions),
        ':',
        field('consequence', $._suite),
      ),

    else_clause: $ => seq('else', ':', field('body', $._suite)),

    guard_statement: $ =>
      seq($._guard_statement_header, ':', field('consequence', $._suite)),

    _guard_statement_header: $ =>
      seq(
        optional('comptime'),
        seq('guard', field('condition', $._conditions), 'else'),
      ),

    for_statement: $ =>
      seq(
        $._for_statement_header,
        ':',
        field('body', $._suite),
        field('alternative', optional($.else_clause)),
      ),

    _for_statement_header: $ =>
      seq(
        optional(choice($._async, 'comptime')),
        'for',
        optional($._declaration_convention),
        field('left', $._pattern_list),
        'in',
        field('right', $._expressions),
      ),

    for_in_clause: $ =>
      seq(
        optional($._async),
        'for',
        field('left', $._pattern_list),
        'in',
        seq(field('right', $.expression), repeat($.if_clause)),
      ),

    while_statement: $ =>
      seq(
        'while',
        field('condition', $._condition),
        ':',
        field('body', $._suite),
        optional(field('alternative', $.else_clause)),
      ),

    try_statement: $ =>
      seq(
        'try',
        ':',
        field('body', $._suite),
        repeat($.except_clause),
        optional($.else_clause),
        optional($.finally_clause),
      ),

    except_clause: $ => seq($._except_clause_header, ':', $._suite),
    _except_clause_header: $ =>
      seq(
        'except',
        optional('*'),
        optional(
          choice($.exception, $.aliased_exception, commaSep($.exception)),
        ),
      ),
    exception: $ => $._exception,
    aliased_exception: $ => seq(optional($._exception), $._alias),
    _exception: $ =>
      field(
        'type',
        choice($._non_composite_parameter, $._parameter_member, $.expression),
      ),

    finally_clause: $ => seq('finally', ':', $._suite),

    with_statement: $ =>
      seq($._with_statement_header, ':', field('body', $._suite)),

    _with_statement_header: $ => seq(optional($._async), 'with', $.with_clause),
    with_clause: $ => choice($._with_items, seq('(', $._with_items, ')')),
    _with_items: $ =>
      trailingCommaSep(choice($.with_item, $.aliased_with_item)),

    with_item: $ => $._with_item,
    aliased_with_item: $ => seq($._with_item, $._with_item_alias),
    _with_item: $ => field('value', $.expression),
    _with_item_alias: $ => seq('as', field('alias', $.pattern)),

    match_statement: $ =>
      seq(
        optional('comptime'),
        'match',
        field('subject', $._expressions),
        ':',
        field('body', alias($._match_block, $.block)),
      ),

    _match_block: $ =>
      seq($._indent, repeat(field('alternative', $.case_clause)), $._dedent),

    case_clause: $ =>
      seq(
        'case',
        trailingCommaSep($._case_any_pattern),
        optional(field('guard', $.if_clause)),
        ':',
        field('consequence', $._suite),
      ),

    if_clause: $ => $._if_clause,

    function_declaration: $ =>
      seq($.function_signature, ':', field('body', $._suite)),

    function_signature: $ =>
      seq(
        optional($._async),
        'def',
        field('name', $._any_identifier),
        field('parameters', optional($.parameters_declaration)),
        field('arguments', $.callable_parameters),
        field('effects', optional($.function_effects)),
        field('captures', optional($.capture_parameters)),
        optional($._function_return_type),
        optional($._where_clauses),
      ),
    _async: $ => choice('__async', 'async'),

    function_effects: $ => repeat1($._function_effect),
    _function_effect: $ => choice($.raises, $.abi, $.accesses, $.thin),

    raises: $ =>
      prec.right(
        seq('raises', field('error_type', optional($._standalone_parameter))),
      ),

    abi: $ => seq('abi', '(', $._standalone_parameter, ')'),
    accesses: $ =>
      seq(
        choice('__accesses', 'accesses'),
        '(',
        trailingCommaSep($._access),
        ')',
      ),

    _access: $ => seq($._access_conv, choice($.member_access, $._identifier)),
    _access_conv: $ => choice('imm', 'mut', 'none'),

    _function_return_type: $ =>
      seq(
        '->',
        optional($._parameterized_ref_conv),
        field('return_type', $._return_parameter),
      ),

    mlir_region_declaration: $ =>
      seq($.mlir_region_signature, ':', field('body', $._suite)),

    mlir_region_signature: $ =>
      seq(
        '__mlir_region',
        $._parameter_decl,
        field('arguments', $.mlir_callable_parameters),
      ),

    struct_declaration: $ => seq($.struct_header, ':', field('body', $._suite)),
    struct_header: $ => seq(choice('class', 'struct'), $._any_struct_header),
    _any_struct_header: $ =>
      seq(
        $._comptime_parameter,
        field('conformance', optional($.conformance)),
        optional($._where_clauses),
      ),

    extension_declaration: $ =>
      seq($.extension_header, ':', field('body', $._suite)),

    extension_header: $ =>
      seq(choice('__extension', 'extension'), field('name', $._identifier)),

    enumlike_declaration: $ =>
      seq($.enumlike_header, ':', field('body', $._suite)),

    enumlike_header: $ =>
      seq(choice('__enum', '__union', 'enum', 'union'), $._any_struct_header),

    enumlike_case: $ => seq('case', choice($._identifier, $._union_case)),
    _union_case: $ =>
      seq(
        $._identifier,
        '(',
        optional(field('payload', trailingCommaSep($._standalone_parameter))),
        ')',
      ),

    trait_declaration: $ => seq($.trait_header, ':', field('body', $._suite)),
    trait_header: $ =>
      seq(
        'trait',
        field('name', $._identifier),
        field('refinement', optional($.conformance)),
      ),

    decorated_declaration: $ =>
      seq(repeat1($.decorator), field('declaration', $._decorator_target)),

    _decorator_target: $ =>
      choice(
        seq(
          choice(
            $.module_import_statement,
            $.selective_import_statement,
            $.comptime_statement,
            $.assignment,
          ),
          $._newline,
        ),
        $.function_declaration,
        $.struct_declaration,
        $.enumlike_declaration,
        $.trait_declaration,
      ),

    decorator: $ => seq('@', $.expression, $._newline),

    _suite: $ =>
      choice(
        alias($._newline, $.block),
        seq($._indent, $.block),
        alias($._simple_statements, $.block),
      ),

    block: $ => seq(repeat($._statement), $._dedent),

    // -----------------------------------------------------------------------
    // Parameters declaration

    comptime_parameter: $ =>
      seq($._comptime_parameter, optional($._where_clauses)),

    _comptime_parameter: $ =>
      seq(
        $._parameter_decl,
        field('parameters', optional($.parameters_declaration)),
      ),

    constrained_comptime_parameter: $ =>
      seq($._constrained_comptime_parameter, optional($._where_clauses)),

    _constrained_comptime_parameter: $ =>
      seq($._comptime_parameter, $._constraint),

    parameters_declaration: $ =>
      seq('[', trailingCommaSep($.parameter_declaration), ']'),

    parameter_declaration: $ =>
      choice($._any_parameter_decl, $.infer_only_marker),

    // -----------------------------------------------------------------------
    // Capture parameters

    capture_parameters: $ =>
      seq('{', optional(trailingCommaSep($.capture_parameter)), '}'),

    capture_parameter: $ => choice($._ref_capture, $._owned_capture),

    _ref_capture: $ =>
      choice(seq($._ref_conv, optional($._parameter_decl)), $._parameter_decl),

    _owned_capture: $ =>
      choice(
        seq($._parameter_decl, '^'),
        seq('var', optional($._parameter_decl), optional('^')),
      ),

    // -----------------------------------------------------------------------
    // Function type

    function_type: $ =>
      prec.right(
        seq(
          'def',
          field('parameters', optional($.parameters_declaration)),
          field('arguments', $.function_type_parameters),
          field('effects', optional($.function_effects)),
          optional($._function_return_type),
          optional($._where_clauses),
        ),
      ),

    parenthesized_function_type: $ => seq('(', $.function_type, ')'),

    _function_type: $ => choice($.function_type, $.parenthesized_function_type),

    function_type_parameters: $ =>
      seq('(', optional(trailingCommaSep($._function_type_parameter)), ')'),

    _function_type_parameter: $ =>
      seq(optional($._convention), $.function_type_parameter),

    function_type_parameter: $ =>
      choice(
        $.constrained_parameter_decl,
        $.constrained_variadic_parameter_decl,
        $._non_composite_parameter,
        $._parameter_member,
        $.call,
        $.positional_only_marker,
        $.keyword_only_marker,
      ),

    // -----------------------------------------------------------------------
    // Generator type

    generator_type: $ =>
      seq(
        '__generator_type',
        field('parameters', optional($.parameters_declaration)),
        field('body', $._generator_type),
      ),
    _generator_type: $ =>
      choice(
        $.generator_type,
        $._function_type,
        $.mlir_type,
        $._standalone_parameter,
      ),

    // -----------------------------------------------------------------------
    // Callable parameters

    callable_parameters: $ =>
      seq('(', optional(trailingCommaSep($._callable_parameter)), ')'),

    _callable_parameter: $ =>
      seq(optional($._convention), $.callable_parameter),

    _convention: $ =>
      choice(
        'deinit',
        'var',
        $._out_conv,
        $._ref_conv,
        $._parameterized_ref_conv,
      ),

    _out_conv: $ => prec.right(seq('out', optional($.convention_parameters))),
    _ref_conv: $ => choice('imm', 'mut', 'ref'),
    _parameterized_ref_conv: $ => seq('ref', $.convention_parameters),

    convention_parameters: $ =>
      seq(
        '[',
        trailingCommaSep(choice($._standalone_parameter, $.underscore)),
        ']',
      ),

    callable_parameter: $ => $._any_parameter_decl,
    _any_parameter_decl: $ =>
      choice(
        $.default_parameter_decl,
        $.constrained_parameter_decl,
        $.constrained_variadic_parameter_decl,
        $._lambda_parameter,
      ),

    default_parameter_decl: $ =>
      seq(
        choice($.constrained_parameter_decl, $._parameter_decl),
        '=',
        field('default', $._parameter_rhs),
      ),

    constrained_parameter_decl: $ => seq($._parameter_decl, $._constraint),

    constrained_variadic_parameter_decl: $ =>
      seq($._variadic_parameter_decl, $._constraint),

    // -----------------------------------------------------------------------
    // Lambda parameters

    _lambda_parameters: $ => trailingCommaSep($.lambda_parameter),
    lambda_parameter: $ =>
      choice($._lambda_parameter, $.lambda_default_parameter_decl),

    _lambda_parameter: $ =>
      choice(
        $.parameter_decl,
        $.variadic_parameter_decl,
        $.positional_only_marker,
        $.keyword_only_marker,
      ),

    lambda_default_parameter_decl: $ =>
      seq($._parameter_decl, '=', field('default', $.expression)),

    parameter_decl: $ => $._parameter_decl,
    _parameter_decl: $ => field('name', $._identifier),

    variadic_parameter_decl: $ => $._variadic_parameter_decl,
    _variadic_parameter_decl: $ => seq(choice('*', '**'), $._parameter_decl),

    // -----------------------------------------------------------------------
    // Conformance

    conformance: $ =>
      seq('(', optional(trailingCommaSep($._conformance_expression)), ')'),

    _conformance_expression: $ =>
      seq(
        $.conformance_parameter,
        optional(choice($._where_clauses, $.where_else_clause)),
      ),

    conformance_parameter: $ =>
      choice($.named_parameter, $.variadic_parameter, $._standalone_parameter),

    // -----------------------------------------------------------------------
    // Where clause

    _where_clauses: $ => repeat1($.where_clause),
    where_clause: $ =>
      prec.right(
        seq(
          'where',
          choice($.mlir_attr, $.expression),
          optional($.where_else_clause),
        ),
      ),

    where_else_clause: $ =>
      seq(
        'else',
        choice($._where_else_message, seq('(', $._where_else_message, ')')),
      ),
    _where_else_message: $ => choice($.string, $.concatenated_string),

    // -----------------------------------------------------------------------
    // MLIR

    mlir_callable_parameters: $ =>
      seq('(', trailingCommaSep($.constrained_mlir_parameter_decl), ')'),

    constrained_mlir_parameter_decl: $ =>
      seq($._parameter_decl, $._mlir_constraint),

    _mlir_constraint: $ => seq(':', field('constraint', $.mlir_type)),

    _mlir_op_parameters: $ =>
      seq(
        '.',
        seq('`', $.dotted_mlir_identifier, '`'),
        field('parameters', optional($.mlir_op_parameters)),
      ),

    mlir_op_parameters: $ => seq('[', trailingCommaSep($.named_parameter), ']'),
    mlir_op_template_parameters: $ =>
      seq(
        '[',
        commaSep($._mlir_op_template_escaped_parameters),
        optional(seq(',', $.named_parameter)),
        optional(','),
        ']',
      ),

    _mlir_op_template_escaped_parameters: $ =>
      seq('`', repeat1($._mlir_op_template_escaped_part), '`'),

    _mlir_op_template_escaped_part: $ =>
      choice($.mlir_op_punctuation, $._mlir_parameter, $._mlir_whitespaces),

    mlir_attr: $ =>
      seq(
        choice('__mlir_attr', '__mlir_deferred_attr'),
        choice(
          seq('.', choice($._mlir_attr_escaped_parameters, $._mlir_identifier)),
          seq('[', trailingCommaSep($.mlir_attr_parameter), ']'),
        ),
      ),

    mlir_attr_parameter: $ =>
      choice($._mlir_attr_escaped_parameters, $._standalone_parameter),

    _mlir_attr_escaped_parameters: $ =>
      seq('`', repeat1($._mlir_attr_escaped_part), '`'),

    _mlir_attr_escaped_part: $ =>
      choice(
        $.mlir_attr_prefix,
        $.mlir_attr_punctuation,
        $.mlir_operator,
        $._mlir_type_escaped_part,
      ),

    mlir_type: $ =>
      seq(
        choice('__mlir_type', '__mlir_deferred_type'),
        choice(
          seq('.', choice($._mlir_type_escaped_parameters, $._mlir_identifier)),
          seq('[', trailingCommaSep($.mlir_type_parameter), ']'),
        ),
      ),

    mlir_type_parameter: $ =>
      choice($._mlir_type_escaped_parameters, $._standalone_parameter),

    _mlir_type_escaped_parameters: $ =>
      seq('`', repeat1($._mlir_type_escaped_part), '`'),

    _mlir_type_escaped_part: $ =>
      choice(
        $.mlir_type_prefix,
        $.mlir_type_punctuation,
        $._mlir_parameter,
        $.mlir_string,
        $._mlir_whitespaces,
      ),

    _mlir_parameter: $ =>
      choice($.integer, $.dotted_mlir_identifier, $._mlir_identifier),

    // -----------------------------------------------------------------------
    // Parameters

    parameters: $ =>
      seq('[', optional(trailingCommaSep($.parameter_expression)), ']'),

    parameter_expression: $ =>
      choice(
        $.mlir_attr,
        $.named_parameter,
        $._constraint_parameter,
        $.slice,
        $.underscore,
      ),

    parameter_union: $ =>
      seq(
        $._non_composite_parameter,
        repeat1(seq('|', $._non_composite_parameter)),
      ),

    parameter_composition: $ =>
      seq($._composable_parameter, repeat1(seq('&', $._composable_parameter))),

    _composable_parameter: $ =>
      choice($._function_type, $._non_composite_parameter),

    named_parameter: $ =>
      seq(
        $._parameter_decl,
        '=',
        field(
          'value',
          choice($._function_type, $._parameter_rhs, $.underscore),
        ),
      ),

    variadic_parameter: $ =>
      seq(
        choice('*', '**'),
        choice($._non_composite_parameter, $._parameter_member),
      ),

    parameter: $ => choice($._identifier, $.self),
    _non_composite_parameter: $ =>
      choice($.parameter, alias($.subscript, $.generic_parameter)),

    _parameter_member: $ =>
      alias(
        choice($.member_access, $._inferred_member_access),
        $.parameter_member,
      ),

    _comptime_rhs: $ =>
      choice(
        $._function_type,
        $.generator_type,
        $.mlir_attr,
        $.mlir_type,
        $.parameter_union,
        $.parameter_composition,
        $._standalone_parameter,
      ),

    _parameter_rhs: $ =>
      choice($.mlir_attr, $.mlir_type, $._standalone_parameter, $.slice),

    _constraint: $ => seq(':', field('constraint', $._constraint_parameter)),
    _constraint_parameter: $ =>
      choice(
        $.generator_type,
        $.parameter_composition,
        $.variadic_parameter,
        $._return_parameter,
      ),

    _return_parameter: $ =>
      choice(
        $._function_type,
        $.mlir_type,
        $.parameter_union,
        $._standalone_parameter,
      ),

    _standalone_parameter: $ =>
      choice(
        $._non_composite_parameter,
        $._parameter_member,
        $._flexible_expression,
      ),

    // -----------------------------------------------------------------------
    // Arguments

    arguments: $ => seq('(', optional($._arguments), ')'),
    _arguments: $ => trailingCommaSep($.argument),

    argument: $ =>
      choice(
        $.generator_type,
        $.mlir_attr,
        $.list_unpacking,
        $.dictionary_unpacking,
        $.keyword_argument,
        $.expression,
      ),

    list_unpacking: $ => seq('*', $.expression),
    dictionary_unpacking: $ => seq('**', $.expression),

    keyword_argument: $ =>
      seq(
        field('name', $._identifier),
        '=',
        field('value', choice($.mlir_attr, $.expression)),
      ),

    // -----------------------------------------------------------------------
    // Assignment

    assignment: $ =>
      seq(
        optional($._declaration_convention),
        choice(
          field('left', $.constrained_lhs),
          seq(
            field('left', choice($.constrained_lhs, $._lhs)),
            '=',
            field('right', $._rhs),
          ),
        ),
      ),
    constrained_lhs: $ => seq($._lhs, $._constraint),

    _declaration_convention: $ => choice('var', 'ref'),
    _lhs: $ => choice($._pattern_list, $.call),
    _rhs: $ =>
      choice(
        $.mlir_attr,
        $.assignment,
        $.augmented_assignment,
        $._f_expression,
      ),

    augmented_assignment: $ =>
      seq(
        field('left', $._lhs),
        field(
          'operator',
          choice(
            '+=',
            '-=',
            '*=',
            '/=',
            '@=',
            '//=',
            '%=',
            '**=',
            '>>=',
            '<<=',
            '&=',
            '^=',
            '|=',
          ),
        ),
        field('right', $._rhs),
      ),

    // -----------------------------------------------------------------------
    // Match case patterns

    _case_any_pattern: $ => choice($._case_pattern, $.value_pattern),
    _case_pattern: $ => choice($.aliased_pattern, $._pattern),

    value_pattern: $ => seq('==', $.primary_expression),
    aliased_pattern: $ => seq($._case_pattern, $._alias),

    _pattern: $ =>
      choice(
        $.or_pattern,
        alias($._tuple_pattern, $.tuple_pattern),
        alias($._list_pattern, $.list_pattern),
        $.dictionary_pattern,
        $.struct_pattern,
        $.initializer_list_pattern,
        $.enumlike_case_pattern,
        $.member_access_pattern,
        $._identifier_pattern,
        $.splat_pattern,
        $.complex_literal_pattern,
        $.signed_number,
        $.concatenated_string,
        $.string,
        $.true,
        $.false,
        $.none,
        $.underscore,
      ),

    or_pattern: $ =>
      prec.right(
        seq($._or_pattern, repeat1(prec.left(seq('|', $._or_pattern)))),
      ),
    _or_pattern: $ => choice($.value_pattern, $._pattern),

    _tuple_pattern: $ =>
      seq('(', optional(optional($._collection_elements_pattern)), ')'),

    _list_pattern: $ => seq('[', optional($._collection_elements_pattern), ']'),

    _collection_elements_pattern: $ => trailingCommaSep($._case_any_pattern),

    initializer_list_pattern: $ =>
      seq('{', optional($._initializer_arguments_pattern), '}'),

    _initializer_arguments_pattern: $ =>
      trailingCommaSep(choice($._case_pattern, $.keyword_pattern)),

    keyword_pattern: $ => seq($._identifier, '=', $._pattern),

    dictionary_pattern: $ =>
      seq('{', optional($._dictionary_elements_pattern), '}'),

    _dictionary_elements_pattern: $ =>
      trailingCommaSep(choice($.key_value_pair_pattern, $.splat_pattern)),

    key_value_pair_pattern: $ =>
      seq(field('key', $._pattern), ':', field('value', $._case_pattern)),

    struct_pattern: $ =>
      seq(
        $._identifier,
        optional(seq('.', $.dotted_any_identifier)),
        '(',
        optional($._initializer_arguments_pattern),
        ')',
      ),

    enumlike_case_pattern: $ =>
      seq('.', choice($._any_identifier, $._union_case_pattern)),

    _union_case_pattern: $ =>
      seq($._any_identifier, '(', optional($._union_payloads_pattern), ')'),
    _union_payloads_pattern: $ =>
      field('payload', trailingCommaSep($._case_pattern)),

    member_access_pattern: $ =>
      seq($._identifier, '.', $.dotted_any_identifier),

    _identifier_pattern: $ =>
      seq(optional($._declaration_convention), $._identifier),

    splat_pattern: $ =>
      seq(
        choice('*', '**'),
        choice($.struct_pattern, $._identifier, $.underscore),
      ),

    complex_literal_pattern: $ =>
      seq($.signed_number, choice('+', '-'), choice($.integer, $.float)),

    signed_number: $ => seq(optional('-'), choice($.integer, $.float)),

    // -----------------------------------------------------------------------
    // Conditional patterns

    conditional_case_clause: $ =>
      seq('case', $._case_any_pattern, '=', $.expression),

    // -----------------------------------------------------------------------
    // Patterns

    _pattern_list: $ => choice($.pattern_list, $.pattern),
    pattern_list: $ => sep1($.pattern, ','),

    pattern: $ =>
      choice(
        $.list_pattern,
        $.tuple_pattern,
        $.list_splat_pattern,
        $.member_access,
        $.subscript,
        $._identifier,
        $.underscore,
      ),

    list_pattern: $ => seq('[', optional($._patterns), ']'),
    tuple_pattern: $ => seq('(', optional($._patterns), ')'),
    _patterns: $ =>
      trailingCommaSep(seq(optional($._declaration_convention), $.pattern)),

    list_splat_pattern: $ => seq('*', $.pattern),

    // -----------------------------------------------------------------------
    // Comprehensions

    list_comprehension: $ =>
      seq(
        '[',
        field('body', $._flexible_expression),
        $._comprehension_clauses,
        ']',
      ),

    set_comprehension: $ =>
      seq(
        '{',
        field('body', $._flexible_expression),
        $._comprehension_clauses,
        '}',
      ),

    dictionary_comprehension: $ =>
      seq(
        '{',
        field('body', $._dictionary_element),
        $._comprehension_clauses,
        '}',
      ),

    _comprehension_clauses: $ => repeat1($.for_in_clause),

    // -----------------------------------------------------------------------
    // Parenthesized expressions

    parenthesized_expression: $ =>
      seq(optional('comptime'), seq('(', choice($.yield, $.expression), ')')),

    generator_expression: $ =>
      seq(
        '(',
        field('body', $._flexible_expression),
        $._comprehension_clauses,
        ')',
      ),

    // -----------------------------------------------------------------------
    // Tuple

    tuple: $ => seq('(', optional($._tuple), ')'),
    _tuple: $ => sep1($._collection_element, ','),

    // -----------------------------------------------------------------------
    // Collection displays

    list: $ => seq('[', optional($._collection_elements), ']'),
    set: $ => seq('{', $._collection_elements, '}'),

    _collection_elements: $ => trailingCommaSep($._collection_element),
    _collection_element: $ => choice($.yield, $._flexible_expression),

    initializer_list: $ => seq('{', optional($._arguments), '}'),
    dictionary: $ => seq('{', optional($._dictionary_elements), '}'),

    _dictionary_elements: $ => trailingCommaSep($._dictionary_element),
    _dictionary_element: $ => choice($.dictionary_unpacking, $.key_value_pair),
    key_value_pair: $ =>
      seq(field('key', $.expression), ':', field('value', $.expression)),

    // -----------------------------------------------------------------------
    // Expressions

    slice: $ =>
      seq(
        optional($.expression),
        ':',
        optional($.expression),
        optional(seq(':', optional($.expression))),
      ),

    yield: $ =>
      prec.right(
        seq(
          'yield',
          choice(seq('from', $.expression), optional($._expressions)),
        ),
      ),

    _f_expression: $ => choice($.yield, $._expressions),
    _expressions: $ => choice($.expression_list, $._flexible_expression),

    expression_list: $ => prec.right(sep1($._flexible_expression, ',')),
    _flexible_expression: $ => choice($.list_unpacking, $.expression),

    expression: $ =>
      choice(
        $.lambda,
        $.ternary_conditional,
        $.walrus_operator,
        $.comparison_operator,
        $.not_operator,
        $.boolean_operator,
        $.primary_expression,
      ),

    lambda: $ => seq($.lambda_signature, ':', field('body', $.expression)),
    lambda_signature: $ =>
      seq(
        'lambda',
        field('parameters', optional($.parameters_declaration)),
        field(
          'arguments',
          optional(
            choice(
              $.callable_parameters,
              alias($._lambda_parameters, $.callable_parameters),
            ),
          ),
        ),
        field('effects', optional($.function_effects)),
        field('captures', optional($.capture_parameters)),
        optional($._function_return_type),
      ),

    ternary_conditional: $ =>
      prec.right(seq($.expression, 'if', $.expression, 'else', $.expression)),

    walrus_operator: $ =>
      prec.left(
        seq(
          field('left', $.expression),
          field('operator', ':='),
          field('right', $.expression),
        ),
      ),

    comparison_operator: $ =>
      seq(
        $.primary_expression,
        repeat1(
          prec.left(
            'comparisons',
            seq(
              field('operator', $._comparison_operator),
              $.primary_expression,
            ),
          ),
        ),
      ),

    _comparison_operator: $ =>
      choice(
        '<',
        '<=',
        '==',
        '!=',
        '>=',
        '>',
        'in',
        alias($._not_in, 'not in'),
        'is',
        alias($._is_not, 'is not'),
      ),
    _not_in: _ => seq('not', 'in'),
    _is_not: _ => seq('is', 'not'),

    not_operator: $ => seq('not', field('argument', $.expression)),
    boolean_operator: $ =>
      choice(
        prec.left(
          'and',
          seq(
            field('left', $.expression),
            field('operator', 'and'),
            field('right', $.expression),
          ),
        ),
        prec.left(
          'or',
          seq(
            field('left', $.expression),
            field('operator', 'or'),
            field('right', $.expression),
          ),
        ),
      ),

    primary_expression: $ =>
      choice(
        $.initializer_list,
        $.await,
        $.unary_operator,
        $.transfer_operator,
        $.binary_operator,
        $.member_access,
        alias($._inferred_member_access, $.member_access),
        $._primary,
        $.concatenated_string,
      ),

    await: $ => seq(choice('__await', 'await'), $.primary_expression),

    unary_operator: $ =>
      prec(
        'unary',
        seq(
          field('operator', choice('+', '-', '~')),
          field('argument', $.primary_expression),
        ),
      ),

    transfer_operator: $ =>
      prec.left(
        seq(field('argument', $.primary_expression), field('operator', '^')),
      ),

    binary_operator: $ => {
      const table = [
        [prec.right, 'exponentiation', '**'],
        [prec.left, 'multiplicative', '*'],
        [prec.left, 'multiplicative', '@'],
        [prec.left, 'multiplicative', '/'],
        [prec.left, 'multiplicative', '//'],
        [prec.left, 'multiplicative', '%'],
        [prec.left, 'additive', '+'],
        [prec.left, 'additive', '-'],
        [prec.left, 'bitwise_shift', '<<'],
        [prec.left, 'bitwise_shift', '>>'],
        [prec.left, 'bitwise_and', '&'],
        [prec.left, 'bitwise_xor', '^'],
        [prec.left, 'bitwise_or', '|'],
      ];

      return choice(
        ...table.map(([fn, precedence, operator]) =>
          fn(
            precedence,
            seq(
              field('left', $.primary_expression),
              field('operator', operator),
              field('right', $.primary_expression),
            ),
          ),
        ),
      );
    },

    member_access: $ =>
      prec(
        'call',
        seq(
          field('value', choice($.transfer_operator, $._primary)),
          $._inferred_member_access,
        ),
      ),

    _inferred_member_access: $ => repeat1(seq('.', field('member', $._member))),
    _member: $ => choice($.member_call, $.member_subscript, $._any_identifier),

    call: $ =>
      prec(
        'call',
        seq(
          field('function', $._primary),
          field('arguments', choice($.arguments, $.generator_expression)),
        ),
      ),

    member_call: $ =>
      prec(
        'call',
        seq(
          field('function', $._member),
          field('arguments', choice($.arguments, $.generator_expression)),
        ),
      ),

    mlir_op: $ =>
      seq(
        '__mlir_op',
        choice(
          seq($._mlir_op_parameters, field('arguments', $.arguments)),
          field('parameters', $.mlir_op_template_parameters),
        ),
      ),

    subscript: $ =>
      prec(
        'call',
        seq(field('value', $._primary), field('parameters', $.parameters)),
      ),

    member_subscript: $ =>
      prec(
        'call',
        seq(field('value', $._member), field('parameters', $.parameters)),
      ),

    _primary: $ => choice($.call, $.mlir_op, $.subscript, $._atom),
    _atom: $ =>
      choice(
        $.list_comprehension,
        $.set_comprehension,
        $.dictionary_comprehension,
        $.parenthesized_expression,
        $.generator_expression,
        $.tuple,
        $.list,
        $.set,
        $.dictionary,
        $.string,
        $.integer,
        $.float,
        $._identifier,
        $.true,
        $.false,
        $.none,
        $.self,
        $.ellipsis,
      ),

    // -----------------------------------------------------------------------
    // Strings

    concatenated_string: $ => seq($.string, repeat1($.string)),

    string: $ =>
      seq(
        $.string_start,
        repeat(choice($.interpolation, $.string_content)),
        $.string_end,
      ),

    interpolation: $ =>
      seq(
        '{',
        field('expression', $._f_expression),
        optional('='),
        optional(field('type_conversion', $.type_conversion)),
        optional(field('format_specifier', $.format_specifier)),
        '}',
      ),

    type_conversion: _ => /![a-z]/,

    format_specifier: $ =>
      seq(
        ':',
        repeat(
          choice(
            token(prec(1, /[^{}\n]+/)),
            alias($.interpolation, $.format_expression),
          ),
        ),
      ),

    string_content: $ =>
      prec.right(
        repeat1(
          choice(
            $._string_content,
            $.escape_interpolation,
            $.escape_sequence,
            $._not_escape_sequence,
          ),
        ),
      ),

    escape_sequence: _ =>
      token.immediate(
        seq(
          '\\',
          choice(
            /u[a-fA-F\d]{4}/,
            /U[a-fA-F\d]{8}/,
            /x[a-fA-F\d]{2}/,
            /\d{1,3}/,
            /\r?\n/,
            /['"abfrntv\\]/,
            /N\{[^}]+\}/,
          ),
        ),
      ),

    _not_escape_sequence: _ => token.immediate('\\'),

    mlir_string: $ => token(seq('"', /[^`"\n\v\\]*/, '"')),
    _mlir_whitespaces: _ => /[ \t]+/,

    // -----------------------------------------------------------------------
    // Numeric literals

    integer: _ =>
      token(
        choice(
          seq(choice('0x', '0X'), repeat1(/_?[A-Fa-f0-9]+/), optional(/[Ll]/)),
          seq(choice('0o', '0O'), repeat1(/_?[0-7]+/), optional(/[Ll]/)),
          seq(choice('0b', '0B'), repeat1(/_?[0-1]+/), optional(/[Ll]/)),
          seq(
            repeat1(/[0-9]+_?/),
            choice(
              optional(/[Ll]/), // long numbers
              optional(/[jJ]/), // complex numbers
            ),
          ),
        ),
      ),

    float: _ => {
      const digits = repeat1(/[0-9]+_?/);
      const exponent = seq(/[eE][\+-]?/, digits);

      return token(
        seq(
          choice(
            seq(digits, '.', optional(digits), optional(exponent)),
            seq(optional(digits), '.', digits, optional(exponent)),
            seq(digits, exponent),
          ),
          optional(/[jJ]/),
        ),
      );
    },

    // -----------------------------------------------------------------------
    // Identifiers

    identifier: _ => /[_\p{XID_Start}][_\p{XID_Continue}]*/,
    escaped_identifier: $ => seq('`', $.escaped_identifier_content, '`'),
    dotted_identifier: $ => sep($._identifier, '.'),
    dotted_mlir_identifier: $ => sep($._mlir_identifier, '.'),
    dotted_any_identifier: $ => sep($._any_identifier, '.'),

    _identifier: $ =>
      prec('identifier', choice($.identifier, $.escaped_identifier)),
    _mlir_identifier: $ => reserved('any_identifier', $.identifier),
    _any_identifier: $ =>
      prec('any_identifier', choice($._mlir_identifier, $.escaped_identifier)),

    // -----------------------------------------------------------------------
    // Literals

    true: _ => 'True',
    false: _ => 'False',
    none: _ => 'None',
    self: _ => 'Self',

    thin: _ => 'thin',

    underscore: _ => '_',
    ellipsis: _ => '...',

    infer_only_marker: _ => '//',
    positional_only_marker: _ => '/',
    keyword_only_marker: _ => '*',

    comment: _ => token(seq('#', /.*/)),

    line_continuation: _ =>
      token(seq('\\', choice(seq(optional('\r'), '\n'), '\0'))),
  },
});

/**
 * Creates a rule that matches one or more
 * occurrences of `rule` separated by a comma
 *
 * @param {RuleOrLiteral} rule
 *
 * @returns {SeqRule}
 */
function commaSep(rule) {
  return sep(rule, ',');
}

/**
 * Creates a rule that matches one or more
 * occurrences of `rule` separated by a comma
 * with an optional trailing comma
 *
 * @param {RuleOrLiteral} rule
 *
 * @returns {SeqRule}
 */
function trailingCommaSep(rule) {
  return sep(rule, ',', true);
}

/**
 * Creates a rule that matches one or more
 * occurrences of `rule` separated by `separator`
 * with an optional trailing `separator` if called
 * with `true` as the third parameter
 *
 * @param {RuleOrLiteral} rule
 *
 * @param {RuleOrLiteral} sep
 *
 * @param {boolean} trailing
 *
 * @returns {SeqRule}
 */
function sep(rule, sep, trailing = false) {
  if (trailing) {
    return seq(rule, repeat(seq(sep, rule)), optional(sep));
  } else {
    return seq(rule, repeat(seq(sep, rule)));
  }
}

/**
 * Creates a rule that matches one or more
 * occurrences of `rule` and one or more
 * occurrences of `separator` - either between
 * instances of `rule` or as a trailing character
 *
 * @param {RuleOrLiteral} rule
 *
 * @param {RuleOrLiteral} sep
 *
 * @returns {SeqRule}
 */
function sep1(rule, sep) {
  return seq(rule, choice(sep, seq(repeat1(seq(sep, rule)), optional(sep))));
}
