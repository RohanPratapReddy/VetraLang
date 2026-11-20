# STANDARD DEVTOOLS SOURCE PARSING LIBRARY ($std::devtools::source_parsing)

- **NOTE**: This specification defines **`$std::devtools::source_parsing`**, the member module of the [`std-devtools`](std-devtools-library.md) package that groups every function of one area under function based names. It replaces the former stand alone modules listed below; each former module is one **part** of this module with the identifier prefix of its part.
- **NOTE**: Registered in **`$default`** via `at $env:$path::$default <- "std.devtools.source_parsing" get .`. One facade `vetra/std/devtools/source_parsing/vpi.vtra` exports every function of every part; names, status checklists and small known answer tests are kept per part (`source_parsing/GAPS.md`, `source_parsing/INTERFACES.md`, `tests/stdlib/devtools_source_parsing`).
- **NOTE**: Reference tools (brand names) appear only in this prose and in the mapping tables; every module, file, function, constant and test name is function based.

## Parts of this module

| Part | Function | Identifier prefix | Reference tool converted | Former module |
| :--- | :--- | :--- | :--- | :--- |
| `syntax_tree` | syntax tree helpers | `syntax_tree_` | ast | `syntax_tree` |
| `concrete_tree` | lossless concrete tree helpers | `concrete_tree_` | libcst | `concrete_syntax_tree` |
| `incremental_parse` | incremental parser | `incremental_parse_` | tree-sitter-python | `incremental_parser` |

---

## PART 1: SYNTAX TREE (module part `syntax_tree`, converted from ast)

- **NOTE**: This specification defines **`$std::devtools::syntax_tree`** (a member module of the [`std-devtools`](std-devtools-library.md) package) as the reverse engineered design of the CPython built-in `ast` module (`Lib/ast.py`, `Parser/Python.asdl`, `Python/Python-ast.c`, `Parser/parser.c`).
- **NOTE**: Provides the abstract syntax tree of Python source: `parse`, node classes, `dump`, `unparse`, `literal_eval`, `walk`, `NodeVisitor`/`NodeTransformer`, location helpers and the `python -m ast` command.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form (`_fields` is `$fields`, `__class__` is `$class`).
- **NOTE**: Tokenizing is not part of this module; `$std::core::lang_services` (tokenize, token, keyword) is the lexical layer and is imported, never copied.
- **NOTE (execution model)**: `parse`, `dump`, `unparse`, `walk`, `get_docstring`, `literal_eval` are `COMPUTE` (pure over the source; no I/O, no parking). Nothing here has a `SYNC-GATE`.

#### Table of contents

1. Purpose and architecture
2. Public surface: functions, classes, constants
3. Node families and ASDL
4. How parsing works (PEG, `compile(..., PyCF_ONLY_AST)`)
5. Locations: lineno, col_offset, end positions
6. `unparse`: precedence and parenthesisation
7. `literal_eval`, `dump`, `walk`, visitors
8. Edge cases, platform and security notes
9. Reverse engineered converted design (Vetra)
10. Real code
11. Equivalent features in other tools
12. Export declarations (`$export`)

---

### 1. PURPOSE AND ARCHITECTURE

`ast` exposes the parse tree that the CPython compiler builds before bytecode generation. The pipeline is: source text -> tokenizer (`Parser/tokenizer.c`, C) -> PEG parser with memoisation (`Parser/parser.c`, generated from `Grammar/python.gram`) -> C AST structs (`Python-ast.c`, generated from `Python.asdl`) -> Python objects (`ast.AST` subclasses) created lazily by `PyAST_mod2obj`. `ast.parse(source)` is `compile(source, filename, mode, PyCF_ONLY_AST | flags)`. `compile` also accepts an `ast.AST` and turns it back into a code object (`PyAST_obj2mod`, with validation by `PyAST_Validate`).

Layering of the Python side: `ast.py` is pure Python on top of the `_ast` extension (node classes). It adds: `parse`, `literal_eval`, `dump`, `copy_location`, `fix_missing_locations`, `increment_lineno`, `iter_fields`, `iter_child_nodes`, `get_docstring`, `get_source_segment`, `walk`, `NodeVisitor`, `NodeTransformer`, `unparse` (class `_Unparser`), the main command (`python -m ast`), and the legacy `Num`/`Str`/`Bytes`/`NameConstant`/`Ellipsis` shims (removed in 3.12 era releases).

### 2. PUBLIC SURFACE

| Name | Kind | Meaning |
| :--- | :--- | :--- |
| `parse(source, filename="<unknown>", mode="exec", *, type_comments=False, feature_version=None, optimize=-1)` | function | tree of `Module` (exec), `Expression` (eval), `Interactive` (single), `FunctionType` (func_type) |
| `literal_eval(node_or_string)` | function | evaluate a literal expression (str, bytes, numbers, tuple, list, dict, set, bool, None, Ellipsis, unary minus and complex `+`/`-` of numbers) |
| `dump(node, annotate_fields=True, include_attributes=False, *, indent=None, show_empty=False)` | function | readable string of the tree |
| `unparse(node)` | function | source text from a tree |
| `walk(node)` | generator | breadth first over all descendants |
| `iter_fields(node)`, `iter_child_nodes(node)` | generators | (name, value) pairs of `_fields`; direct children |
| `get_docstring(node, clean=True)` | function | docstring of Module/ClassDef/FunctionDef/AsyncFunctionDef (`inspect.cleandoc`) |
| `get_source_segment(source, node, *, padded=False)` | function | source text of a located node (uses UTF-8 byte offsets) |
| `copy_location`, `fix_missing_locations`, `increment_lineno` | functions | maintain `lineno`/`col_offset`/`end_lineno`/`end_col_offset` |
| `NodeVisitor` (`visit`, `generic_visit`, `visit_Constant`) | class | dispatch to `visit_<ClassName>` |
| `NodeTransformer` | class | visitor whose results replace nodes |
| `AST`, `mod`, `stmt`, `expr`, `expr_context`, `boolop`, `operator`, `unaryop`, `cmpop`, `excepthandler`, `pattern`, `type_ignore`, `type_param` | base classes | abstract families |
| `PyCF_ONLY_AST`, `PyCF_TYPE_COMMENTS`, `PyCF_ALLOW_TOP_LEVEL_AWAIT`, `PyCF_OPTIMIZED_AST` | constants | `compile` flags |
| `main` (`python -m ast [-m mode] [--no-type-comments] [-a] [--feature-version V] [-O N] [-i N] [infile]`) | function | dump a file |

Node attributes: every `AST` has `_fields` (tuple of names), `_field_types`, `_attributes` (`lineno`, `col_offset`, `end_lineno`, `end_col_offset` for `expr`, `stmt`, `arg`, `keyword`, `alias`, `excepthandler`, `pattern`, `type_param`), `__match_args__`, `__reduce__`/`copy` support. Constructors accept positional and keyword arguments; missing optional fields default to `None` or `[]` since the 3.13 line.

### 3. NODE FAMILIES (ASDL)

- `mod`: `Module(body, type_ignores)`, `Interactive`, `Expression`, `FunctionType`.
- `stmt`: `FunctionDef`, `AsyncFunctionDef`, `ClassDef`, `Return`, `Delete`, `Assign`, `TypeAlias`, `AugAssign`, `AnnAssign`, `For`, `AsyncFor`, `While`, `If`, `With`, `AsyncWith`, `Match`, `Raise`, `Try`, `TryStar`, `Assert`, `Import`, `ImportFrom`, `Global`, `Nonlocal`, `Expr`, `Pass`, `Break`, `Continue`.
- `expr`: `BoolOp`, `NamedExpr`, `BinOp`, `UnaryOp`, `Lambda`, `IfExp`, `Dict`, `Set`, `ListComp`, `SetComp`, `DictComp`, `GeneratorExp`, `Await`, `Yield`, `YieldFrom`, `Compare`, `Call`, `FormattedValue`, `Interpolation`, `JoinedStr`, `TemplateStr`, `Constant`, `Attribute`, `Subscript`, `Starred`, `Name`, `List`, `Tuple`, `Slice`.
- Auxiliary: `comprehension`, `ExceptHandler`, `arguments`, `arg`, `keyword`, `alias`, `withitem`, `match_case`, `pattern` family (`MatchValue`, `MatchSingleton`, `MatchSequence`, `MatchMapping`, `MatchClass`, `MatchStar`, `MatchAs`, `MatchOr`), `type_param` (`TypeVar`, `ParamSpec`, `TypeVarTuple`), contexts `Load`/`Store`/`Del`, operators `And Or`, `Add Sub Mult MatMult Div Mod Pow LShift RShift BitOr BitXor BitAnd FloorDiv`, `Invert Not UAdd USub`, `Eq NotEq Lt LtE Gt GtE Is IsNot In NotIn`.

### 4. HOW PARSING WORKS

The tokenizer produces NEWLINE/INDENT/DEDENT with an indent stack (tabs to multiples of eight, alternate tab size 1 for consistency checks), handles line joining, f-string mode (3.12+: tokens FSTRING_START/MIDDLE/END), and `type_comments`. The PEG parser is packrat: each rule memoises per (position, rule); left recursion is handled by seed growing; invalid-syntax pass: on failure the parser reruns with `call_invalid_rules` enabled to produce the specific `SyntaxError` messages. `feature_version=(3, N)` restricts accepted grammar (walrus, positional-only, match, except*). Recursion limit: `RecursionError`/`MemoryError` for deeply nested source ("too many nested parentheses", C stack guard). Errors carry `lineno`, `offset`, `end_lineno`, `end_offset`, `text`.

### 5. LOCATIONS

`lineno` is 1-based; `col_offset` is the **UTF-8 byte offset** within the line (not character count); `end_*` are exclusive. `get_source_segment` and any editor integration must convert (a line of `"caféx"` has `x` at byte column 5, character column 4). Nodes created by hand have no location; `fix_missing_locations` copies the parent's location (and sets `end_*` to the same). `increment_lineno` moves a subtree (also `end_lineno`, and the `type_ignores` of `Module`).

### 6. UNPARSE: PRECEDENCE AND PARENTHESES

`_Unparser` writes source into a list of fragments; it keeps a precedence stack through `get_precedence` / `set_precedence` / `require_parens`. Enum `_Precedence` (IntEnum): `NAMED_EXPR` 0, `TUPLE` 1, `YIELD` 2, `TEST` 3, `OR` 4, `AND` 5, `NOT` 6, `CMP` 7, `EXPR`=`BOR` 8, `BXOR` 9, `BAND` 10, `SHIFT` 11, `ARITH` 12, `TERM` 13, `FACTOR` 14, `POWER` 15, `AWAIT` 16, `ATOM` 17. Operator-to-precedence table `binop_precedence`: Or 4, And 5, BitOr 8, BitXor 9, BitAnd 10, LShift/RShift 11, Add/Sub 12, Mult/MatMult/Div/Mod/FloorDiv 13, Pow 15; unary: Not 6, Invert/UAdd/USub 14. A child gets parentheses when `child_precedence < parent_precedence`. Right associativity of `**` is handled by raising the left operand and keeping the right at `POWER`; left-associative operators raise the right operand by one. f-strings are unparsed by escaping braces and choosing quotes not used in the expression part; docstrings are emitted with the quote style that avoids backslashes (`_write_docstring`).

### 7. literal_eval, dump, walk, visitors

`literal_eval` accepts only `Constant`, `Tuple`, `List`, `Set`, `Dict` (via `_convert`), `Call` of `set()`, `UnaryOp(UAdd|USub)` over numbers, and `BinOp(Add|Sub)` with a real left and an imaginary right operand; any other node raises `ValueError("malformed node or string")`. A length cap exists on string input (strips leading blanks/tabs; "source code string cannot contain null bytes"; `MemoryError`/`RecursionError` on deep nesting). `dump` prints `ClassName(field=value, ...)`, omits `None` and empty lists unless `show_empty`, honours `indent` (int or string) and `include_attributes`. `walk` uses a deque (breadth first); `iter_child_nodes` yields AST fields and AST items of list fields. `NodeVisitor.visit` looks up `'visit_' + node.__class__.__name__`, falls back to `generic_visit`; `NodeTransformer.generic_visit` removes a list item when `visit` returns `None` and splices lists.

### 8. EDGE CASES, PLATFORM, SECURITY

- Null bytes in source: `ValueError`. Form feed resets indentation. `\r\n`, `\r` normalised to `\n`. BOM accepted (UTF-8). Encoding cookie honoured for `bytes`.
- `parse` never executes code but can consume unbounded memory; limit input size and nesting before parsing untrusted text. `literal_eval` is safe against code execution but not against resource exhaustion (`'9' * 10**6`, deeply nested lists, `2**...` is rejected as BinOp Pow).
- Tree objects are mutable and shared; `copy.deepcopy` is the supported clone. The tree is not stable across minor versions: node classes were added (`TryStar`, `Match*`, `TypeAlias`, `type_param`, template strings), and `Constant` replaced `Num`/`Str`.
- `ast.parse` result differs from `compile` result only by optimisation flags (`optimize`, `PyCF_OPTIMIZED_AST` folds constants).

### 9. REVERSE ENGINEERED CONVERTED DESIGN (Vetra)

The tree is a flat arena of records addressed by index (no pointers), the source is a byte slice, and every operation returns a status.

```vtra
$lang: 1;
$import: $std::devtools::syntax_tree;   # facade vpi.vtra
$const: int64 ERR_SYNTAX_TREE_BAD_OPERATOR <- 11644;
$const: int64 ERR_SYNTAX_TREE_BAD_OFFSET <- 11645;
$const: int64 ERR_SYNTAX_TREE_SYNTAX_ERROR <- 11646;
$const: int64 ERR_SYNTAX_TREE_NOT_IMPLEMENTED <- 11649;

$struct:PyAstNode { uint64 kind; uint64 lineno; uint64 col_offset; uint64 end_lineno; uint64 end_col_offset; uint64 first_child; uint64 next_sibling; uint64 payload; }

# precedence of unparse for an operator code, parenthesis rule, byte -> character column
$fn:"syntax_tree_precedence"(int64 op, &uint64 prec) -> int64 { ... }
$fn:"syntax_tree_needs_parens"(uint64 parent_prec, uint64 child_prec) -> uint64 { $if (child_prec < parent_prec) { $ret 1; } $ret 0; }
$fn:"syntax_tree_byte_to_char_col"(&[uint8] line, uint64 byte_col, &uint64 char_col) -> int64 { ... }

$fn:"syntax_tree_parse"(&[uint8] src, uint64 mode, &uint64 root) -> int64;          # ERR_SYNTAX_TREE_SYNTAX_ERROR with line/offset in an error record
$fn:"syntax_tree_unparse"(uint64 root, &[uint8] out, &uint64 len) -> int64;
$fn:"syntax_tree_literal_eval"(&[uint8] src, &uint64 value) -> int64;              # ERR_SYNTAX_TREE_NOT_LITERAL
$fn:"syntax_tree_walk"(uint64 root, uint64 cursor, &uint64 node) -> int64;         # cursor 0 starts; returns 0 until the queue is empty
```

Error contract: status 0 is success; otherwise a registered `ERR_SYNTAX_TREE_*`. Visitors become a `$switch` over `kind` written by the caller (no name based dispatch). Locations stay UTF-8 byte based, identical to CPython, and conversion is explicit.

### 10. REAL CODE

Module `vetra/std/devtools/source_parsing/` (band E11644..E11651). Checklist in `GAPS.md`:

| Name | Status | Reason |
| :--- | :--- | :--- |
| `_Precedence` / operator table | built | `syntax_tree_precedence` |
| parenthesis rule | built | `syntax_tree_needs_parens` |
| col_offset byte -> character | built | `syntax_tree_byte_to_char_col` |
| `parse`, `dump`, `unparse`, `literal_eval`, `walk`, `get_docstring` | stub | trees, strings as values; return `ERR_SYNTAX_TREE_NOT_IMPLEMENTED` |
| `NodeVisitor`, `NodeTransformer`, location helpers, node classes, `main` | out-of-scope | class dispatch, tree mutation, ~100 record kinds, CLI wrapper |

### 11. EQUIVALENT FEATURES

| Capability | Python | Rust | Vetra |
| :--- | :--- | :--- | :--- |
| Parse to tree | `ast.parse` | `rustpython-parser`, `ruff_python_parser` | `syntax_tree_parse` (stub) |
| Lossless tree | `libcst` | `ruff_python_trivia` | see `std-devtools-source-parsing-library.md` |
| Incremental tree | none | `tree-sitter` | see `std-devtools-source-parsing-library.md` |
| Source from tree | `ast.unparse` | `ruff_python_codegen` | `syntax_tree_unparse` (stub) |

### 12. EXPORT DECLARATIONS ($export)

```vtra
$export: { ERR_SYNTAX_TREE_BAD_OPERATOR, ERR_SYNTAX_TREE_BAD_OFFSET, ERR_SYNTAX_TREE_SYNTAX_ERROR, ERR_SYNTAX_TREE_RECURSION_LIMIT, ERR_SYNTAX_TREE_NOT_LITERAL,
    ERR_SYNTAX_TREE_NOT_IMPLEMENTED, SYNTAX_TREE_OP_OR, SYNTAX_TREE_OP_AND, SYNTAX_TREE_OP_NOT, SYNTAX_TREE_OP_ADD, SYNTAX_TREE_OP_SUB, SYNTAX_TREE_OP_MULT, SYNTAX_TREE_OP_MATMULT,
    SYNTAX_TREE_OP_DIV, SYNTAX_TREE_OP_MOD, SYNTAX_TREE_OP_FLOORDIV, SYNTAX_TREE_OP_POW, SYNTAX_TREE_OP_LSHIFT, SYNTAX_TREE_OP_RSHIFT, SYNTAX_TREE_OP_BITOR, SYNTAX_TREE_OP_BITXOR,
    SYNTAX_TREE_OP_BITAND, SYNTAX_TREE_OP_INVERT, SYNTAX_TREE_OP_UADD, SYNTAX_TREE_OP_USUB, SYNTAX_TREE_OP_CMP, syntax_tree_precedence, syntax_tree_needs_parens,
    syntax_tree_byte_to_char_col, syntax_tree_parse, syntax_tree_dump, syntax_tree_unparse, syntax_tree_literal_eval, syntax_tree_walk, syntax_tree_get_docstring };
```

---

## PART 2: CONCRETE TREE (module part `concrete_tree`, converted from libcst)

- **NOTE**: This specification defines **`$std::devtools::source_parsing`** (a member module of the [`std-devtools`](std-devtools-library.md) package) as the reverse engineered design of Instagram/Meta `libcst` (`libcst/_nodes`, `_parser`, `_visitors`, `matchers`, `metadata`, `codemod`, `native/` Rust parser).
- **NOTE**: A concrete syntax tree keeps every byte: whitespace, comments, parentheses, commas, line continuations. `Module.code` of an unmodified tree equals the input exactly, which makes it the base of refactoring tools and codemods.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: The lexical layer is `$std::core::lang_services`; this module reuses it and adds layout facts only.
- **NOTE (execution model)**: parse, code generation, visiting, matching and metadata resolution are `COMPUTE`; codemod runs over many files are `ASYNC` (file I/O) and live outside this module.

#### Table of contents

1. Purpose and architecture
2. Public surface
3. Node model and whitespace nodes
4. Parsing: native parser and the Python fallback
5. Visitors, transformers, matchers
6. Metadata providers
7. Codemods and the command line
8. Edge cases, platform and security notes
9. Reverse engineered converted design (Vetra)
10. Real code
11. Equivalent features in other tools
12. Export declarations (`$export`)

---

### 1. PURPOSE AND ARCHITECTURE

Pipeline: source bytes -> `libcst_native` (Rust, `libcst/native/src`: tokenizer + PEG parser written with `peg`, whitespace parser state) -> typed Python dataclasses (`libcst._nodes`, frozen, `@dataclass(frozen=True)`) -> `Module._codegen` writes the exact text back through a `CodegenState` (indent stack, default newline, token list). All nodes are immutable; "modification" is `node.with_changes(**fields)` / `deep_clone` / `deep_replace` / `deep_remove` / `visit`. The pure-Python parser (`_parser/`) is retained for the `LIBCST_PARSER_TYPE=pure` fallback and for feature checks (`config.py`: `PartialParserConfig(python_version="3.x", encoding, future_imports, default_indent, default_newline)`).

### 2. PUBLIC SURFACE

| Name | Kind | Meaning |
| :--- | :--- | :--- |
| `parse_module(source, config=PartialParserConfig())` | function | `Module` |
| `parse_expression(source, config)`, `parse_statement(source, config)` | functions | single node |
| `Module.code`, `Module.bytes`, `Module.code_for_node(node)` | property/method | regenerate text (`encoding` honoured for bytes) |
| `Module.default_indent`, `default_newline`, `has_trailing_newline`, `encoding` | fields | layout facts inferred during parse |
| `CSTNode.visit(visitor)`, `with_changes`, `deep_clone`, `deep_equals`, `deep_replace`, `deep_remove`, `with_deep_changes` | methods | tree edits |
| `CSTVisitor`, `CSTTransformer` (`visit_X`, `leave_X`, `on_visit`, `on_leave`, `visit_X_field`), `RemoveFromParent`, `FlattenSentinel`, `MaybeSentinel` | classes/sentinels | traversal |
| `matchers`: `matches`, `findall`, `extract`, `extractall`, `replace`, `MatcherDecoratableTransformer`, `@m.visit`, `@m.leave`, `m.DoNotCare`, `m.DoesNotMatch`, `m.OneOf`, `m.AllOf`, `m.AtLeastN`, `m.ZeroOrMore`, `m.SaveMatchedNode`, `m.TypeOf`, `m.MatchIfTrue`, `m.MatchRegex`, `m.MatchMetadata` | module | structural patterns |
| `MetadataWrapper(module, unsafe_skip_copy=False)`, `resolve`, `resolve_many`, `MetadataDependent`, `BatchableMetadataProvider` | classes | metadata |
| providers: `PositionProvider`, `WhitespaceInclusivePositionProvider`, `ByteSpanPositionProvider`, `ParentNodeProvider`, `ScopeProvider`, `QualifiedNameProvider`, `FullyQualifiedNameProvider`, `ExpressionContextProvider`, `TypeInferenceProvider` (Pyre), `AccessorProvider`, `FilePathProvider`, `FullRepoManager` | classes | per node facts |
| `codemod`: `Codemod`, `ContextAwareTransformer`, `ContextAwareVisitor`, `CodemodContext`, `VisitorBasedCodemodCommand`, `CodemodCommand`, `transform_module`, `SkipFile`, `exec_transform_with_prettyprint`, `parallel_exec_transform_with_prettyprint` | module | refactor drivers; helpers `AddImportsVisitor`, `RemoveImportsVisitor`, `GatherImportsVisitor`, `ApplyTypeAnnotationsVisitor`, `ImportItem` |
| `libcst.tool` (`python -m libcst.tool print | codemod | list | initialize | codegen`) | CLI | print tree, run codemods |
| exceptions `ParserSyntaxError` (message, lines, raw_line, raw_column), `CSTValidationError`, `CSTLogicError`, `MetadataException`, `SkipFile` | classes | errors |

### 3. NODE MODEL AND WHITESPACE NODES

About 200 node classes mirror the grammar: `Module`, `SimpleStatementLine`, `If`, `FunctionDef`, `Param`, `Name`, `Call`, `Arg`, `BinaryOperation`, `Comparison`, `ConcatenatedString`, `FormattedString`, `Integer` ... Operators are nodes (`Add`, `Subtract`, `And`, ...) carrying `whitespace_before` / `whitespace_after`. Whitespace is data: `SimpleWhitespace(value)`, `Newline(value)`, `TrailingWhitespace(whitespace, comment, newline)`, `EmptyLine(indent, whitespace, comment, newline)`, `Comment(value)`, `ParenthesizedWhitespace(first_line, empty_lines, indent, last_line)`, `IndentedBlock(body, header, indent, footer)`, plus parentheses as `LeftParen`/`RightParen` lists on expressions, and `Comma`/`Semicolon`/`Colon`/`Dot` separators with their own whitespace. `MaybeSentinel.DEFAULT` marks an omitted separator so codegen inserts the conventional one. Validation (`_validate`) checks e.g. that `SimpleWhitespace` has only blanks and that parenthesis counts match (`CSTValidationError`).

### 4. PARSING

The tokenizer follows the CPython rules (indent stack, tab stops at multiples of eight with alt-tab check, line continuation, f-string parts, `type_comments`); the whitespace parser owns the text between tokens, so nothing is dropped. Newline style: `default_newline` is the first line break found (`\n`, `\r\n`, `\r`), indentation `default_indent` is inferred from the first indented block (default four spaces). A partial parse is not offered; errors give 1-based line and 0-based column with the offending line (`ParserSyntaxError.__str__` draws a caret). `PartialParserConfig.python_version` restricts syntax like `ast.feature_version`.

### 5. VISITORS, TRANSFORMERS, MATCHERS

`visit` is depth first: `on_visit(node)` (calls `visit_<Name>`; return `False` to skip children) -> children in field order (`visit_<Name>_<field>` / `leave_<Name>_<field>` hooks) -> `on_leave(original, updated)` (calls `leave_<Name>`, may return a replacement node, `RemoveFromParent()` or `FlattenSentinel([...])`). Matchers are node-shaped patterns whose fields default to `DoNotCare`; `matches(node, pattern, *, metadata_resolver=None)` compares structurally; `findall` walks; wildcard sequences use `ZeroOrMore`/`AtLeastN`; captures via `SaveMatchedNode`. Matchers are generated from the node classes (`libcst/matchers/__init__.py` is a 12k line generated file).

### 6. METADATA

`MetadataWrapper` deep-copies the module (unless `unsafe_skip_copy`) so node identity is stable, runs providers in dependency order (`METADATA_DEPENDENCIES`) and caches results in a mapping node -> value. `PositionProvider` yields `CodeRange(start=CodePosition(line, column), end=...)` computed by a code generation pass that tracks lines and columns of every emitted token (columns count characters, not bytes). `ScopeProvider` builds `GlobalScope`/`FunctionScope`/`ClassScope`/`ComprehensionScope` with `Assignment`/`Access` records; `QualifiedNameProvider` yields `QualifiedName(name, source=IMPORT|BUILTIN|LOCAL)`.

### 7. CODEMODS AND CLI

`Codemod.transform_module(tree)` wraps `transform_module_impl`; `CodemodContext` holds `filename`, `full_module_name`, `metadata_manager`, `scratch`. `transform_module` returns `TransformSuccess(code, warning_messages)`, `TransformFailure(error)`, `TransformSkip(skip_reason)` or `TransformExit`. `python -m libcst.tool codemod -j N --no-format --include-stubs --show-successes ... module path` runs a command over files in a process pool, optionally formatting the result with the configured formatter (black/ufmt via `.libcst.codemod.yaml` `formatter`, `blacklist_patterns`, `modules`). Exit status non-zero when any file fails.

### 8. EDGE CASES, PLATFORM, SECURITY

- Mixed newlines: a module keeps each `Newline` node's own value; `default_newline` only affects new nodes. Form feed and tab in indentation survive verbatim in `EmptyLine.indent`/`whitespace`.
- Trees are immutable and share subtrees; never mutate fields of a frozen node. Deep recursion on huge expressions needs raised recursion limits in the pure parser; the native parser guards with an explicit depth limit and a `ParserSyntaxError`.
- Python version drift: the native grammar follows the newest syntax; older targets must be set with `python_version`.
- Security: parsing is safe (no execution) but codemods import and run user code (`codemod` command loads modules by name); resource limits apply to untrusted input only at the process pool level.
- The native extension is platform wheels (manylinux, macOS, Windows); the pure fallback is slower by an order of magnitude.

### 9. REVERSE ENGINEERED CONVERTED DESIGN (Vetra)

Nodes become records in an arena; whitespace nodes become byte ranges into the source (nothing is copied), so code generation is "emit ranges in order".

```vtra
$lang: 1;
$import: $std::devtools::source_parsing;   # facade vpi.vtra
$const: int64 CONCRETE_TREE_NL_LF <- 0;
$const: int64 CONCRETE_TREE_NL_CRLF <- 1;
$const: int64 CONCRETE_TREE_NL_CR <- 2;
$const: int64 ERR_CONCRETE_TREE_BAD_INDENT <- 11654;

$struct:LibcstNode { uint64 kind; uint64 start; uint64 end; uint64 ws_before_start; uint64 ws_before_end; uint64 ws_after_start; uint64 ws_after_end; uint64 first_child; uint64 next_sibling; }

$fn:"concrete_tree_indent_width"(&[uint8] line, &uint64 width) -> int64 { ... }    # tabs to multiples of eight, form feed resets
$fn:"concrete_tree_detect_newline"(&[uint8] src, &int64 kind) -> int64 { ... }     # first break decides, LF when none
$fn:"concrete_tree_is_blank_line"(&[uint8] line) -> uint64 { ... }
$fn:"concrete_tree_count_lines"(&[uint8] src) -> uint64 { ... }

$fn:"concrete_tree_parse_module"(&[uint8] src, &uint64 root) -> int64;              # ERR_CONCRETE_TREE_PARSER_SYNTAX_ERROR
$fn:"concrete_tree_module_code"(uint64 root, &[uint8] out, &uint64 len) -> int64;   # byte exact round trip
```

Traversal becomes a caller-written `$switch` over `kind` with an explicit cursor; matchers become predicate functions over `kind` and child index. Every operation returns a status; errors are registered `ERR_CONCRETE_TREE_*` codes.

### 10. REAL CODE

Module `vetra/std/devtools/source_parsing/` (band E11652..E11659). Checklist in `GAPS.md`:

| Name | Status | Reason |
| :--- | :--- | :--- |
| `default_newline` | built | `concrete_tree_detect_newline` |
| indent width | built | `concrete_tree_indent_width` |
| `EmptyLine` blank test, line count | subset | `concrete_tree_is_blank_line`, `concrete_tree_count_lines` |
| `parse_*`, `Module.code`, `visit`, `matches`, metadata, codemod | stub | trees, closures; `ERR_CONCRETE_TREE_NOT_IMPLEMENTED` |
| CLI, native parser wheel, node classes | out-of-scope | wrapper, foreign library, record kinds of a later tree module |

### 11. EQUIVALENT FEATURES

| Capability | Python | Rust | Vetra |
| :--- | :--- | :--- | :--- |
| Lossless tree | `libcst`, `parso` | `rowan`, `ruff_python_trivia` | `concrete_tree_parse_module` (stub) |
| Plain tree | `ast` | `rustpython-parser` | see `std-devtools-source-parsing-library.md` |
| Codemods | `libcst.codemod`, `bowler` | `ast-grep` | `concrete_tree_run_codemod` (stub) |

### 12. EXPORT DECLARATIONS ($export)

```vtra
$export: { ERR_CONCRETE_TREE_PARSER_SYNTAX_ERROR, ERR_CONCRETE_TREE_VALIDATION_ERROR, ERR_CONCRETE_TREE_BAD_INDENT, ERR_CONCRETE_TREE_BAD_NEWLINE, ERR_CONCRETE_TREE_METADATA_ERROR,
    ERR_CONCRETE_TREE_NOT_IMPLEMENTED, CONCRETE_TREE_NL_LF, CONCRETE_TREE_NL_CRLF, CONCRETE_TREE_NL_CR, concrete_tree_indent_width, concrete_tree_detect_newline, concrete_tree_is_blank_line,
    concrete_tree_count_lines, concrete_tree_parse_module, concrete_tree_parse_expression, concrete_tree_parse_statement, concrete_tree_module_code, concrete_tree_visit, concrete_tree_matches,
    concrete_tree_resolve_metadata, concrete_tree_run_codemod };
```

---

## PART 3: INCREMENTAL PARSE (module part `incremental_parse`, converted from tree-sitter-python)

- **NOTE**: This specification defines **`$std::devtools::source_parsing`** (a member module of the [`std-devtools`](std-devtools-library.md) package) as the reverse engineered design of the `tree_sitter_python` grammar package and the `tree_sitter` runtime API it plugs into (`lib/src/*.c`, `py-tree-sitter` bindings, `tree-sitter-python/grammar.js`, `src/scanner.c`, `queries/*.scm`).
- **NOTE**: Provides a fast, error tolerant, incremental concrete syntax tree for Python, suited to editors (highlighting, folding, symbol tags, structural search).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: Lexing helpers of `$std::core::lang_services` and the editor facade of `$std::core::syntax_highlighting` are reused, not copied.
- **NOTE (execution model)**: parse, edit, query and cursor movement are `COMPUTE`; a parse may be cancelled by a timeout or a flag (`ERR_INCREMENTAL_PARSE_PARSE_CANCELLED`).

#### Table of contents

1. Purpose and architecture
2. Public surface
3. Grammar and external scanner
4. Parsing algorithm: GLR, error recovery, incremental reuse
5. Edits and points
6. Queries
7. Edge cases, platform and security notes
8. Reverse engineered converted design (Vetra)
9. Real code
10. Equivalent features in other tools
11. Export declarations (`$export`)

---

### 1. PURPOSE AND ARCHITECTURE

The package `tree_sitter_python` is tiny: one function `language()` returning a pointer to the C `TSLanguage` generated by `tree-sitter generate` from `grammar.js` (`src/parser.c`, `src/grammar.json`, `src/node-types.json`) plus a hand-written external scanner (`src/scanner.c`). The runtime (`tree_sitter` Python module over `lib/src`) supplies `Language`, `Parser`, `Tree`, `TreeCursor`, `Node`, `Query`, `QueryCursor`, `Point`, `Range`. The runtime is plain C11 with no dependencies; trees are persistent (reference counted subtrees) so an old tree stays valid after an edit and parse.

### 2. PUBLIC SURFACE

| Name | Kind | Meaning |
| :--- | :--- | :--- |
| `tree_sitter_python.language()` | function | capsule of the Python `TSLanguage` |
| `HIGHLIGHTS_QUERY`, `TAGS_QUERY` | constants | text of `queries/highlights.scm`, `queries/tags.scm` |
| `Language(ptr)`; `.name`, `.abi_version`, `.node_kind_count`, `.id_for_node_kind`, `.node_kind_for_id`, `.field_id_for_name`, `.field_name_for_id`, `.query(source)` | class | grammar handle |
| `Parser(language, *, included_ranges, timeout_micros)`; `.parse(source|callback, old_tree=None, encoding="utf8")`, `.reset()`, `.language`, `.included_ranges` | class | parse driver |
| `Tree`; `.root_node`, `.edit(start_byte, old_end_byte, new_end_byte, start_point, old_end_point, new_end_point)`, `.changed_ranges(other)`, `.walk()`, `.copy()`, `.included_ranges`, `.root_node_with_offset` | class | result |
| `Node`; `.type`, `.kind_id`, `.grammar_name`, `.is_named`, `.is_extra`, `.is_missing`, `.has_error`, `.has_changes`, `.start_byte`, `.end_byte`, `.start_point`, `.end_point`, `.range`, `.text`, `.parent`, `.children`, `.named_children`, `.child_count`, `.child(i)`, `.child_by_field_name`, `.children_by_field_name`, `.next_sibling`, `.prev_sibling`, `.next_named_sibling`, `.descendant_for_byte_range`, `.named_descendant_for_point_range`, `.walk()`, `.sexp()` / `str(node)` | class | tree node |
| `TreeCursor`; `.goto_first_child`, `.goto_next_sibling`, `.goto_parent`, `.goto_descendant`, `.node`, `.field_name`, `.depth`, `.reset` | class | cheap traversal |
| `Query(language, source)`; `.pattern_count`, `.capture_names`, `.disable_capture`, `.disable_pattern`, `.is_pattern_rooted`; `QueryCursor(query)`; `.captures(node)`, `.matches(node)`, `.set_byte_range`, `.set_point_range`, `.set_match_limit`, `.set_timeout_micros`, `.did_exceed_match_limit` | class | structural search |
| `Point(row, column)`, `Range(start_point, end_point, start_byte, end_byte)` | tuples | positions (row 0-based, column in bytes) |
| `LANGUAGE_VERSION`, `MIN_COMPATIBLE_LANGUAGE_VERSION` | constants | ABI check (`ValueError` on mismatch) |
| CLI of the generator: `tree-sitter generate`, `parse`, `query`, `highlight`, `test`, `playground` | commands | grammar development |

### 3. GRAMMAR AND EXTERNAL SCANNER

`grammar.js` declares `extras` (whitespace, comments, line continuation), `conflicts`, `supertypes` (`_simple_statement`, `_compound_statement`, `expression`, `primary_expression`, `pattern`, `parameter`), `externals` (`_newline`, `_indent`, `_dedent`, `string_start`, `_string_content`, `escape_interpolation`, `string_end`, `comment`, `close_paren`, `close_bracket`, `close_brace`, `_except`), and about 200 rules: `module`, `function_definition`, `class_definition`, `decorated_definition`, `if_statement`, `match_statement`, `try_statement`, `with_statement`, `assignment`, `call`, `attribute`, `subscript`, `binary_operator`, `comparison_operator`, `lambda`, `list_comprehension`, `string` (with `interpolation`, `format_specifier`), `type_alias_statement` ... Precedence table: `PREC.call` 20 ... `PREC.lambda` -2, `PREC.conditional` -1 and so on with `prec.left`/`prec.right`. The scanner keeps an indent stack (`Array(uint16_t)`) and a stack of open string delimiters (flags: raw, format, bytes, triple, quote kind) and serialises both into the 1 KB buffer given by `ts_parser__serialize` so the parser can snapshot and restore it; tabs count as eight columns (`indent_length += 8 - indent_length % 8`), form feed resets, comments at lower indent do not dedent, closing brackets suppress NEWLINE.

### 4. PARSING ALGORITHM

Table driven LR(1) with GLR splitting at declared conflicts (`ts_parser__advance` over a stack with several heads, `ts_stack_*`). Error recovery: on a failed lookahead the parser tries skipping tokens, inserting a `MISSING` token, or wrapping skipped text in an `ERROR` node, scored by `ts_parser__better_version_exists` (cost per skipped character/line, error cost 500+). `has_error` is true for any subtree containing ERROR/MISSING. Incremental reuse: with `old_tree`, a `ReusableNode` iterator offers old subtrees whose range is not marked `has_changes` and whose lex state and external scanner state match; the parser jumps over them in O(1), so reparsing after a small edit costs roughly the changed region plus a path to the root. `included_ranges` restricts parsing to ranges (embedded languages). `timeout_micros` and the progress callback stop long parses.

### 5. EDITS AND POINTS

`Tree.edit` applies an `InputEdit` before reparsing: every subtree's padding/size is adjusted and the ones overlapping the edit are flagged `has_changes`. The offset rule (`ts_subtree_edit`, `ts_length_sub/add`): a position at or before `start_byte` is unchanged; a position strictly inside the old range `[start, old_end)` collapses onto `new_end`; a position at or after `old_end` moves by `new_end - old_end`. The same rule is applied to `Point` (row/column; when the point is on the row of `old_end` the column is rebased on `new_end_point.column`). Points count rows by `\n` only and columns in bytes (UTF-8) or 16-bit units (UTF-16 input). `Point` ordering is lexicographic (row, then column). `changed_ranges(old, new)` compares two trees and returns minimal ranges whose structure changed (`ts_tree_get_changed_ranges`).

### 6. QUERIES

An S-expression language compiled to a small state machine: `(node_type field: (child) @capture)`, anchors `.`, alternations `[a b]`, quantifiers `* + ?`, negated fields `!field`, wildcard `_`/`(_)`, predicates `#eq?`, `#not-eq?`, `#match?`, `#not-match?`, `#any-of?`, `#is?`, `#set!` evaluated by the host binding, not by the C runtime (older binding versions evaluate `#eq?`/`#match?` in Python). Errors: `QueryError` with kinds Syntax, NodeType, Field, Capture, Structure, Language, offset reported in bytes. Match limit prevents exponential patterns.

### 7. EDGE CASES, PLATFORM, SECURITY

- The language ABI version must lie in `[MIN_COMPATIBLE_LANGUAGE_VERSION, LANGUAGE_VERSION]` (`ERR_INCREMENTAL_PARSE_LANGUAGE_VERSION`). Node text needs the original byte string; trees do not own the source.
- Invalid UTF-8 and NUL bytes are lexed as ERROR text; the parser never panics, always returns a tree (timeout or cancel returns none).
- Deep recursion is avoided (explicit stacks); memory is bounded by input size times a constant, but very long lines slow the scanner; set `timeout_micros` for untrusted input.
- Scanner state is serialised into at most 1024 bytes; a deeply nested string or indent stack truncates silently, a documented limit.
- Wheels: manylinux, macOS, Windows; the grammar is a separate wheel per ABI; no network access.

### 8. REVERSE ENGINEERED CONVERTED DESIGN (Vetra)

Parsing tables are data (a Vetra `$const` table file generated from `grammar.json`, bit for bit equal to `parser.c` states); the runtime becomes a loop over a status returning step function; the tree is an arena of subtree records.

```vtra
$lang: 1;
$import: $std::devtools::source_parsing;   # facade vpi.vtra
$const: int64 ERR_INCREMENTAL_PARSE_BAD_OFFSET <- 11660;
$const: int64 ERR_INCREMENTAL_PARSE_BAD_EDIT <- 11661;
$const: int64 ERR_INCREMENTAL_PARSE_NOT_IMPLEMENTED <- 11665;

$struct:TspSubtree { uint64 symbol; uint64 padding; uint64 size; uint64 error_cost; uint64 flags; uint64 first_child; uint64 next_sibling; }

$fn:"incremental_parse_point_of"(&[uint8] src, uint64 offset, &uint64 row, &uint64 col) -> int64 { ... }
$fn:"incremental_parse_point_compare"(uint64 row_a, uint64 col_a, uint64 row_b, uint64 col_b) -> uint64 { ... }
$fn:"incremental_parse_edit_offset"(uint64 pos, uint64 start, uint64 old_end, uint64 new_end, &uint64 out) -> int64 { ... }
$fn:"incremental_parse_range_touches_edit"(uint64 a_start, uint64 a_end, uint64 start, uint64 old_end) -> uint64 { ... }

$fn:"incremental_parse_parse"(&[uint8] src, uint64 old_tree, &uint64 tree) -> int64;     # old_tree 0 = fresh parse
$fn:"incremental_parse_tree_edit"(uint64 tree, uint64 start, uint64 old_end, uint64 new_end) -> int64;
$fn:"incremental_parse_query_captures"(uint64 query, uint64 node, &uint64 cursor) -> int64;
```

### 9. REAL CODE

Module `vetra/std/devtools/source_parsing/` (band E11660..E11667). Checklist in `GAPS.md`:

| Name | Status | Reason |
| :--- | :--- | :--- |
| `Point`, ordering, byte offset to point | built | `incremental_parse_point_of`, `incremental_parse_point_compare` |
| `Tree.edit` offset rule, `has_changes` overlap | subset | `incremental_parse_edit_offset`, `incremental_parse_range_touches_edit` (tree update itself is a stub) |
| `language()`, `Parser.parse`, `Tree.root_node`, `Node.child`, `Node.type`, `Query`, `QueryCursor.captures` | stub | tables, trees, patterns; `ERR_INCREMENTAL_PARSE_NOT_IMPLEMENTED` |
| `HIGHLIGHTS_QUERY`, `TAGS_QUERY`, `scanner.c`, `grammar.js`, `node-types.json` | out-of-scope | data files and generator inputs of the package |

### 10. EQUIVALENT FEATURES

| Capability | Python | Rust | Vetra |
| :--- | :--- | :--- | :--- |
| Incremental parse | `tree_sitter` | `tree-sitter` crate | `incremental_parse_parse` (stub) |
| Plain tree | `ast` | `rustpython-parser` | see `std-devtools-source-parsing-library.md` |
| Lossless tree | `libcst` | `rowan` | see `std-devtools-source-parsing-library.md` |
| Highlight queries | `pygments` (regex lexer) | `tree-sitter-highlight` | `$std::core::syntax_highlighting` |

### 11. EXPORT DECLARATIONS ($export)

```vtra
$export: { ERR_INCREMENTAL_PARSE_BAD_OFFSET, ERR_INCREMENTAL_PARSE_BAD_EDIT, ERR_INCREMENTAL_PARSE_QUERY_SYNTAX, ERR_INCREMENTAL_PARSE_LANGUAGE_VERSION, ERR_INCREMENTAL_PARSE_PARSE_CANCELLED, ERR_INCREMENTAL_PARSE_NOT_IMPLEMENTED,
    incremental_parse_point_of, incremental_parse_point_compare, incremental_parse_edit_offset, incremental_parse_range_touches_edit, incremental_parse_language, incremental_parse_parse, incremental_parse_tree_edit, incremental_parse_root_node,
    incremental_parse_node_child, incremental_parse_node_kind, incremental_parse_query_new, incremental_parse_query_captures };
```
