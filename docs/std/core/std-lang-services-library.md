# LANGUAGE SERVICES LIBRARY ($std::lang_services)

- **NOTE**: Covers Python `ast`, `symtable`, `token`, `keyword`, `tokenize`, `tabnanny`, `pyclbr`, `py_compile`, `compileall`, `dis`, `opcode`, `pickletools` (public variables, functions, classes only). These are the Vetra-source equivalents: the subject language is Vetra `.vtra` source and Vetra bytecode (VBC), not Python source.
- **NOTE**: Pure `COMPUTE` except file readers/writers (`ASYNC`, `$handle[Result[T, LangServicesError]]`). Snake_case, no dunder names. No float-dependent APIs except literal evaluation of float literals, which is behind the float gate.

## 1. Purpose and dependencies

Parse, tokenize, inspect, compile and disassemble Vetra source. Depends on `std-lint-and-analysis-library.md` (visitor passes consume `ast`), `std-syntax-highlighting-library.md` (consumes `tokenize`/`keyword`), `std-fs-library.md` (file inputs), `std-serialization-and-marshal-library.md` (`pickletools` reads the Vetra serialization stream), `std-io-library.md`.

## 2. Python-to-Vetra mapping

Status column: B built, S subset, T stub (registered `ERR_LANG_NOT_IMPLEMENTED`), O out of scope.

### 2.1 ast

> **Note (architecture)**: the `ast` module is a user-level library for tools (linters, formatters, highlighters, refactoring helpers). The compiler itself does not build a program-wide syntax tree: its front end streams one declaration at a time into VBF function records plus DCVBF side records ([`../../platform/vbf/24-replacing-the-syntax-tree.md`](../../platform/vbf/24-replacing-the-syntax-tree.md), [`../../platform/dcvbf/20-recovery-instead-of-syntax-tree.md`](../../platform/dcvbf/20-recovery-instead-of-syntax-tree.md)). A tool that needs a tree obtains it either by `parse` (an independent parse of source text) or from DCVBF recovery (`RAST`, the recovered source tree), never from compiler internals. `AstNode` stays the public node type in both cases.

| Python | Vetra | St | Notes |
| :--- | :--- | :-: | :--- |
| `parse(source, filename, mode, ...)` | `parse(str source, str filename, ParseMode mode) -> Result[AstNode, LangServicesError]` | B | `ParseMode`: `MODULE EXPRESSION STATEMENT`; syntax error is `ERR_LANG_SYNTAX` with position |
| `literal_eval(node_or_string)` | `literal_eval(&AstNode node) -> Result[LiteralValue, LangServicesError]` | S | ints, strs, bools, bytes, slices, maps, `$none`; floats gated; others `ERR_LANG_NOT_LITERAL` |
| `dump(node, annotate_fields, include_attributes, indent)` | `dump(&AstNode node, bool annotate_fields, bool include_attributes, Option[uint64] indent) -> str` | B | |
| `unparse(node)` | `unparse(&AstNode node) -> str` | B | canonical formatting |
| `get_docstring(node, clean)` | `get_docstring(&AstNode node, bool clean) -> Option[str]` | B | |
| `get_source_segment(source, node, padded)` | `get_source_segment(str source, &AstNode node, bool padded) -> Option[str]` | B | |
| `fix_missing_locations(node)` | `fix_missing_locations(&mut AstNode node) -> void` | B | |
| `copy_location(new, old)` | `copy_location(&mut AstNode new_node, &AstNode old) -> void` | B | |
| `increment_lineno(node, n)` | `increment_lineno(&mut AstNode node, int64 n) -> void` | B | |
| `iter_fields(node)` | `iter_fields(&AstNode node) -> Iterator[(str, FieldValue)]` | B | |
| `iter_child_nodes(node)` | `iter_child_nodes(&AstNode node) -> Iterator[&AstNode]` | B | |
| `walk(node)` | `walk(&AstNode node) -> Iterator[&AstNode]` | B | breadth first |
| `main()`, `PyCF_*` flags | `PARSE_FLAG_ONLY_AST`, `PARSE_FLAG_TYPE_COMMENTS`, `PARSE_FLAG_ALLOW_TOP_LEVEL_AWAIT` | S | consts of `ParseFlags`; `main` is O (CLI) |
| `AST` (base) | `$cls AstNode` | B | attrs: `kind: AstKind`, `lineno`, `col_offset`, `end_lineno`, `end_col_offset` (all uint64); methods `fields() -> slice[str]`, `children() -> Iterator[&AstNode]`, `clone() -> AstNode` |
| `NodeVisitor` | `$trait NodeVisitor` | B | `visit(&AstNode) -> void`, `generic_visit(&AstNode) -> void`, per-kind `visit_<kind>` (e.g. `visit_function_def`) |
| `NodeTransformer` | `$trait NodeTransformer` | B | `visit(&AstNode) -> Option[AstNode]` (None removes), `generic_visit` |
| `Load Store Del` | `ExprContext` enum | B | `LOAD STORE DEL` |
| `And Or` / `Add Sub Mult MatMult Div Mod Pow LShift RShift BitOr BitXor BitAnd FloorDiv` / `Invert Not UAdd USub` / `Eq NotEq Lt LtE Gt GtE Is IsNot In NotIn` | `BoolOp`, `BinOp`, `UnaryOp`, `CmpOp` enums | B | snake variants: `ADD SUB MUL MAT_MUL DIV MOD POW L_SHIFT R_SHIFT BIT_OR BIT_XOR BIT_AND FLOOR_DIV`, etc. |
| `Num Str Bytes NameConstant Ellipsis Index ExtSlice Suite AugLoad AugStore Param Slice(old)` | none | O | removed in Python 3.14; use `Constant` |

#### 2.1.1 Node classes

Python node classes map to `AstKind` variants and node structs in `snake_case` type names `ModuleNode`, `FunctionDefNode`, etc. Fields follow Python names. Vetra-specific nodes marked V. Every node derives `AstNode`.

| Group | Python classes | Vetra classes |
| :--- | :--- | :--- |
| mod | `Module Interactive Expression FunctionType` | `ModuleNode InteractiveNode ExpressionNode FunctionTypeNode` |
| stmt | `FunctionDef AsyncFunctionDef ClassDef Return Delete Assign TypeAlias AugAssign AnnAssign For AsyncFor While If With AsyncWith Match Raise Try TryStar Assert Import ImportFrom Global Nonlocal Expr Pass Break Continue` | same names + `Node`; `Raise`->`ThrowNode`, `Global/Nonlocal`->`GlobalNode`, `NonlocalNode` kept; V: `ImportNode ExportNode StmacNode StateNode CompIntrNode` |
| expr | `BoolOp NamedExpr BinOp UnaryOp Lambda IfExp Dict Set ListComp SetComp DictComp GeneratorExp Await Yield YieldFrom Compare Call FormattedValue Interpolation JoinedStr TemplateStr Constant Attribute Subscript Starred Name List Tuple Slice` | same + `Node`; V: `ClosureNode MacroCallNode` |
| ctx | `Load Store Del` | `ExprContext` |
| helpers | `comprehension ExceptHandler arguments arg keyword alias withitem match_case` | `ComprehensionNode ExceptHandlerNode ArgumentsNode ArgNode KeywordNode AliasNode WithItemNode MatchCaseNode` |
| pattern | `MatchValue MatchSingleton MatchSequence MatchMapping MatchClass MatchStar MatchAs MatchOr` | same + `Node` |
| types | `TypeIgnore TypeVar ParamSpec TypeVarTuple` | `TypeIgnoreNode TypeVarNode ParamSpecNode TypeVarTupleNode` |

### 2.2 symtable

| Python | Vetra | St | Notes |
| :--- | :--- | :-: | :--- |
| `symtable(code, filename, compile_type)` | `symtable(str source, str filename, ParseMode mode) -> Result[SymbolTable, LangServicesError]` | B | |
| `SymbolTableType` | `SymbolTableKind` enum | B | `MODULE FUNCTION CLASS ANNOTATION TYPE_ALIAS TYPE_PARAMETERS TYPE_VARIABLE` |
| `SymbolTable` | `$cls SymbolTable` | B | `get_type() get_id() get_name() get_lineno() is_optimized() is_nested() has_children() get_identifiers() lookup(name) get_symbols() get_children()` |
| `Function` | `$cls FunctionTable : SymbolTable` | B | `get_parameters() get_locals() get_globals() get_nonlocals() get_frees() get_cells()` (was `get_globals`) |
| `Class` | `$cls ClassTable : SymbolTable` | B | `get_methods()` |
| `Symbol` | `$cls Symbol` | B | `get_name() is_referenced() is_imported() is_parameter() is_global() is_declared_global() is_local() is_annotated() is_free() is_free_class() is_assigned() is_comp_iter() is_comp_cell() is_namespace() get_namespaces() get_namespace()` |
| `main()` | none | O | CLI |

### 2.3 token

| Python | Vetra | St | Notes |
| :--- | :--- | :-: | :--- |
| `tok_name` | `token_names: map[uint64, str]` (const) | B | |
| `EXACT_TOKEN_TYPES` | `EXACT_TOKEN_TYPES: map[str, TokenKind]` | B | operator spelling to kind |
| token constants `ENDMARKER NAME NUMBER STRING NEWLINE INDENT DEDENT OP COMMENT NL ERRORTOKEN ENCODING TYPE_COMMENT TYPE_IGNORE FSTRING_START FSTRING_MIDDLE FSTRING_END TSTRING_*, N_TOKENS, NT_OFFSET`, plus all operator constants (`LPAR RPAR ... COLONEQUAL ELLIPSIS`) | `TokenKind` enum (`ENDMARKER NAME NUMBER STRING NEWLINE INDENT DEDENT OP COMMENT NL ERROR_TOKEN ENCODING STRING_START STRING_MIDDLE STRING_END` + one variant per operator, e.g. `L_PAR R_PAR COLON_EQUAL`) ; `TOKEN_COUNT`, `NON_TERMINAL_OFFSET` | B | V adds sigil kinds `DOLLAR_NAME` (`$name`), `ATTR_AT` (`$@`) |
| `ISTERMINAL(x)`, `ISNONTERMINAL(x)`, `ISEOF(x)` | `is_terminal(uint64)`, `is_non_terminal(uint64)`, `is_eof(uint64)` | B | `bool` |

### 2.4 keyword

| Python | Vetra | St | Notes |
| :--- | :--- | :-: | :--- |
| `kwlist` | `KEYWORD_LIST: slice[str]` (const) | B | Vetra reserved words, including `$` forms without sigil stripping |
| `softkwlist` | `SOFT_KEYWORD_LIST: slice[str]` | B | contextual words |
| `iskeyword(s)` | `is_keyword(str s) -> bool` | B | `O(1)` perfect hash |
| `issoftkeyword(s)` | `is_soft_keyword(str s) -> bool` | B | |

### 2.5 tokenize

| Python | Vetra | St | Notes |
| :--- | :--- | :-: | :--- |
| `generate_tokens(readline)` | `generate_tokens(Fn[() -> str] readline) -> Iterator[Result[TokenInfo, LangServicesError]]` | B | |
| `tokenize(readline)` | `tokenize(Fn[() -> &[uint8]] readline) -> Iterator[Result[TokenInfo, LangServicesError]]` | B | bytes, emits `ENCODING` first |
| `untokenize(iterable)` | `untokenize(Iterable[TokenInfo] it) -> str` | B | |
| `detect_encoding(readline)` | `detect_encoding(Fn[() -> &[uint8]] readline) -> Result[(str, $list[Vec[uint8]]), LangServicesError]` | B | source is UTF-8; BOM and declared tag checked |
| `open(filename)` | `open_source(str path) -> $handle[Result[SourceReader, LangServicesError]]` | B | ASYNC |
| `TokenInfo` | `$struct TokenInfo` | B | fields `kind: TokenKind`, `text: str`, `start: (uint64, uint64)`, `end: (uint64, uint64)`, `line: str`; method `exact_kind() -> TokenKind` |
| `TokenError` | `LangServicesError::ERR_LANG_TOKEN` | B | |
| `StopTokenizing` | none | O | internal control flow |
| `Untokenizer`, `main` | none | O | internal / CLI |
| `tok_name`, `COMMENT NL ENCODING` re-exports, regex vars (`PseudoToken`, ...) | covered by section 2.3 | S | regex tables internal |

### 2.6 tabnanny

| Python | Vetra | St | Notes |
| :--- | :--- | :-: | :--- |
| `verbose`, `filename_only` | `TabNannyOptions` struct fields `verbose`, `filename_only` | B | module globals become options |
| `check(file_or_dir)` | `tab_check(str path, TabNannyOptions o) -> $handle[Result[$list[NannyNag], LangServicesError]]` | B | ASYNC; Vetra indents with spaces: tabs flagged `ERR_LANG_INDENT_AMBIGUOUS` |
| `NannyNag` | `$struct NannyNag` | B | `get_lineno() get_msg() get_line()` |
| `Whitespace` | `$cls Whitespace` | B | `longest_run_of_spaces() indent_level(tabsize) equal(o) not_equal(o) less(o) not_less_than(o)` |
| `process_tokens`, `errprint`, `format_witnesses`, `main` | `process_tokens` B; others O | S | |

### 2.7 pyclbr

| Python | Vetra | St | Notes |
| :--- | :--- | :-: | :--- |
| `readmodule(module, path)` | `read_module(str module, &[str] path) -> $handle[Result[map[str, ClassDescriptor], LangServicesError]]` | B | classes only |
| `readmodule_ex(module, path)` | `read_module_ex(str module, &[str] path) -> $handle[Result[map[str, Descriptor], LangServicesError]]` | B | functions and classes |
| `Class` | `$struct ClassDescriptor` | B | `module name super file lineno end_lineno children parent methods` (`methods: map[str, uint64]`) |
| `Function` | `$struct FunctionDescriptor` | B | `module name file lineno end_lineno is_async children parent` |
| `_Object`, `_nest_function`, `_nest_class`, `_create_tree`, `main` | none | O | internal |

### 2.8 py_compile

| Python | Vetra | St | Notes |
| :--- | :--- | :-: | :--- |
| `compile(file, cfile, dfile, doraise, optimize, invalidation_mode, quiet)` | `compile_source(str path, CompileOptions o) -> $handle[Result[str, LangServicesError]]` | B | writes VBC cache; returns output path |
| `PycInvalidationMode` | `CacheInvalidationMode` enum | B | `TIMESTAMP CHECKED_HASH UNCHECKED_HASH` |
| `PyCompileError` | `LangServicesError::ERR_LANG_COMPILE` with `exc_type_name`, `exc_value`, `file`, `msg` in payload | B | |
| `main` | none | O | CLI |

### 2.9 compileall

| Python | Vetra | St | Notes |
| :--- | :--- | :-: | :--- |
| `compile_dir(dir, maxlevels, ddir, force, rx, quiet, legacy, optimize, workers, invalidation_mode, stripdir, prependdir, limit_sl_dest, hardlink_dupes)` | `compile_dir(str dir, CompileDirOptions o) -> $handle[Result[bool, LangServicesError]]` | B | `workers` fans out on `$tc` |
| `compile_file(fullname, ddir, force, rx, quiet, legacy, optimize, ...)` | `compile_file(str path, CompileOptions o) -> $handle[Result[bool, LangServicesError]]` | B | |
| `compile_path(skip_curdir, maxlevels, force, quiet, legacy, optimize, ...)` | `compile_path(CompileDirOptions o) -> $handle[Result[bool, LangServicesError]]` | B | search path from `sys_runtime` |
| `main` | none | O | CLI |

### 2.10 dis

| Python | Vetra | St | Notes |
| :--- | :--- | :-: | :--- |
| `dis(x, file, depth, show_caches, adaptive)` | `disassemble(&Code x, &mut Writer out, DisOptions o) -> void` | B | |
| `distb`, `disassemble`, `disco` | `disassemble_last_error`, `disassemble_code`, alias | B | |
| `code_info(x)`, `show_code(x, file)` | `code_info(&Code x) -> str`, `show_code(&Code x, &mut Writer out) -> void` | B | |
| `get_instructions(x, first_line, show_caches, adaptive)` | `get_instructions(&Code x, DisOptions o) -> Iterator[Instruction]` | B | |
| `findlinestarts(code)` | `find_line_starts(&Code c) -> Iterator[(uint64, uint64)]` | B | (offset, line) |
| `findlabels(code)` | `find_labels(&Code c) -> $list[uint64]` | B | |
| `stack_effect(opcode, oparg, jump)` | `stack_effect(uint8 opcode, Option[uint64] oparg, Option[bool] jump) -> Result[int64, LangServicesError]` | B | `ERR_LANG_BAD_OPCODE` |
| `pretty_flags(flags)` | `pretty_flags(uint64 flags) -> str` | B | |
| `Instruction` | `$struct Instruction` | B | `opname opcode arg argval argrepr offset start_offset starts_line line_number label positions cache_info`; `is_jump_target`, `jump_target` |
| `Positions` | `$struct Positions` | B | `lineno end_lineno col_offset end_col_offset` |
| `Bytecode` | `$cls Bytecode` | B | `Bytecode::from_code(&Code, DisOptions)`, `dis() -> str`, `info() -> str`, `iter() -> Iterator[Instruction]`, attrs `codeobj first_line show_caches adaptive` |
| `FORMAT_VALUE*`, `MAKE_FUNCTION_FLAGS`, `COMPILER_FLAG_NAMES`, `hasarg`-style lists re-exported from opcode | see 2.11 | S | |
| `main`, `_disassemble_*`, `_get_*` | none | O | internal |

### 2.11 opcode

| Python | Vetra | St | Notes |
| :--- | :--- | :-: | :--- |
| `opmap` | `OP_MAP: map[str, uint8]` | B | VBC opcode names |
| `opname` | `OP_NAME: [str; 256]` | B | `<N>` placeholder for unused |
| `hasarg`, `hasconst`, `hasname`, `hasjump`, `hasjrel`, `hasjabs`, `haslocal`, `hascompare`, `hasfree`, `hasexc` | `HAS_ARG HAS_CONST HAS_NAME HAS_JUMP HAS_JUMP_REL HAS_JUMP_ABS HAS_LOCAL HAS_COMPARE HAS_FREE HAS_EXC: slice[uint8]` | B | |
| `cmp_op` | `CMP_OPS: slice[str]` | B | |
| `HAVE_ARGUMENT`, `EXTENDED_ARG`, `MIN_INSTRUMENTED_OPCODE` | `HAVE_ARGUMENT`, `EXTENDED_ARG`, `MIN_INSTRUMENTED_OPCODE` | B | |
| `stack_effect` | see `dis` | B | |
| `hasnargs`, `hasfree` (removed versions) | none | O | |

### 2.12 pickletools

Operates on the Vetra serialization stream of `std-serialization-and-marshal-library.md`.

| Python | Vetra | St | Notes |
| :--- | :--- | :-: | :--- |
| `dis(pickle, out, memo, indentlevel, annotate)` | `stream_dis(&[uint8] data, &mut Writer out, DisOptions o) -> Result[void, LangServicesError]` | B | |
| `genops(pickle)` | `stream_ops(&[uint8] data) -> Iterator[Result[(OpInfo, Option[Value], uint64), LangServicesError]]` | B | |
| `optimize(p)` | `stream_optimize(&[uint8] data) -> Result[Vec[uint8], LangServicesError]` | B | drops unused memo puts |
| `OpcodeInfo` / `opcodes` | `$struct OpInfo`, `STREAM_OPCODES: slice[OpInfo]` | B | `name code arg stack_before stack_after proto doc` |
| `ArgumentDescriptor` and readers `read_uint1 read_uint2 read_int4 read_stringnl read_string1 read_unicodestring1 read_bytes1 read_decimalnl_short read_floatnl read_float8 ...` | `ArgDescriptor` struct + `read_uint1`, `read_uint2`, `read_int4`, `read_string_nl`, `read_string1`, `read_unicode_string1`, `read_bytes1`, `read_decimal_nl_short`; float readers gated | S | float readers behind float gate |
| `StackObject`, stack objects `pyint pylong pyinteger_or_bool pybool pyfloat pybytes_or_str pystring pybytes pyunicode pynone pytuple pylist pydict pyset pyfrozenset anyobject markobject stackslice` | `StackObject` struct + `STACK_OBJECTS` table | S | |
| `UP_TO_NEWLINE`, `TAKEN_FROM_ARGUMENT1/4/8`, `UnicodeString1/4/8`, `BytesString*`, `decimalnl_long`, `floatnl`, `float8`, `bytes1/4/8`, `bytearray8`, `string1/4`, `stringnl*`, `unicodestringnl`, `uint1/2/4/8`, `int4`, `long1/4` | matching `ARG_*` constants and descriptors | S | |
| `code2op`, `markobject`, `main` | `code_to_op: map[uint8, OpInfo]` B; `main` O | S | |

## 3. Core types

```vetra
$enum: "ParseMode" { MODULE, EXPRESSION, STATEMENT }
$struct: "DisOptions" { Option[uint64] depth; bool show_caches; bool adaptive; bool show_offsets; bool show_positions }
$struct: "CompileOptions" { Option[str] out_path; Option[str] display_name; bool raise_on_error; uint8 optimize; CacheInvalidationMode mode; bool quiet }
$struct: "CompileDirOptions" { CompileOptions base; uint64 max_levels; bool force; Option[str] exclude_pattern; uint64 workers; bool legacy }
$fn: "ast_main_check"(&AstNode n) -> bool;  # internal invariant: every node has a location
```

## 4. Error band

Band `LangServicesError`: numbers PENDING.

| Name | Meaning |
| :--- | :--- |
| `ERR_LANG_SYNTAX` | parse failure (line/col payload) |
| `ERR_LANG_NOT_LITERAL` | `literal_eval` on non-literal |
| `ERR_LANG_TOKEN` | tokenizer error (unterminated string, bad dedent) |
| `ERR_LANG_INDENT_AMBIGUOUS` | tab/space ambiguity (`NannyNag`) |
| `ERR_LANG_COMPILE` | compile to VBC failed |
| `ERR_LANG_BAD_OPCODE` | unknown opcode / bad oparg |
| `ERR_LANG_BAD_STREAM` | malformed serialization stream |
| `ERR_LANG_IO` | file read/write failure |
| `ERR_LANG_NOT_IMPLEMENTED` | stubbed item |

## 5. Decisions

| Item | Decision |
| :--- | :--- |
| Python-source parsing | out of scope: the subject language is Vetra |
| CLI `main` entry points | out of scope (tools live in the CLI package) |
| Python removed node aliases | not provided |
| Float literal evaluation | gated on the float gate; otherwise `ERR_LANG_NOT_IMPLEMENTED` |
| Inline `__code__` introspection of Python objects | not applicable; `Code` is the VBC unit from `sys_runtime` |
| `AstNode` mutability | nodes are owned trees; `NodeTransformer` returns replacements, no shared mutation |

## 6. Examples

```vetra
$var: AstNode m <- parse("1 + 2", "<expr>", ParseMode::EXPRESSION).unwrap();
assert_eq(unparse(&m), "1 + 2");
assert(is_keyword("$if") == false);   # sigil-free word list check, see KEYWORD_LIST
$var: $list[TokenInfo] toks <- tokenize_str("x = 1").collect().unwrap();
```

## 7. Tests

1. `parse` + `unparse` round trip for ten sample sources.
2. `literal_eval` accepts literals, rejects a call (`ERR_LANG_NOT_LITERAL`).
3. `NodeVisitor` counts node kinds; `NodeTransformer` removes a statement.
4. `fix_missing_locations`, `copy_location`, `increment_lineno` adjust positions.
5. `tokenize` then `untokenize` reproduces source; `detect_encoding` on BOM input.
6. `is_keyword`/`is_soft_keyword` over full lists.
7. `symtable` reports locals/globals/frees for a nested function.
8. `tab_check` flags mixed indentation with the right line.
9. `compile_source` writes cache; `compile_dir` with `workers` of 4 equals serial result.
10. `get_instructions`, `find_line_starts`, `stack_effect` match a golden listing; `OP_MAP` and `OP_NAME` agree.
11. `stream_dis`/`stream_optimize` on a known stream; malformed input gives `ERR_LANG_BAD_STREAM`.


## Added constant tables (add-only)

Integer constants that were listed as missing names, added as data tables in the module (`$pub $module`, Linux values taken from a CPython 3.14 run on Linux, names as in the source module; names already defined elsewhere in the library tree were skipped).

| Table file | Source module | Constants added |
| :--- | :--- | :--- |
| `core/lang_services/token_kinds.vtra` | token (prefix TOKEN_) | 71 |
| `core/lang_services/inspect_constants.vtra` | inspect | 13 |
| `core/lang_services/ast_node_kinds.vtra` | ast node kinds (prefix AST_KIND_, numbered by sorted name) | 129 |
