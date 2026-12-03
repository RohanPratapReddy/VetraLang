# PROVIDER AND FRONT END (`.venv`, TOKENIZER, GRAMMAR, SYNTAX TREE, DECLARATION STREAM)

- **NOTE**: Status **DESIGN**. Refines TE Sections 24 and 26.12.2. Index: [`0-index.md`](0-index.md).

## 1. The provider

### 1.1 Resolution (decision D-PY-01)

TE Section 26.12.2 names the provider `python3` (`tool_id` 9) on a pinned path. The owner decision for provider management is that **Python uses `.venv`**. This set therefore fixes the resolution order below. The `tool_id` and the closed provider table are unchanged; only the place where the executable is looked up changes.

| Step | Candidate | Rule |
| :-: | :--- | :--- |
| 1 | `$env:$path` of the descriptor, when it names an interpreter | used as given, still pinned and probed |
| 2 | `<workspace root>/.venv/bin/python3` (Windows: `<workspace root>\.venv\Scripts\python.exe`) | the normal case |
| 3 | none | `ERR_TRANSLATE_FRONTEND_MISSING` with the message of Section 1.5 |

`VIRTUAL_ENV`, `PYTHONHOME`, `PYTHONPATH`, `PYTHONSTARTUP` and `PATH` are **not** consulted for resolution: an environment variable must not be able to choose the interpreter that reads source (TE Section 24.8, exploit-class rules).

### 1.2 Creating the environment

Creation is an explicit command, never a side effect of a build: `vetra translate provider setup python` (proposal P-PY-02). It (1) finds a base interpreter on `PATH` that satisfies the minimum version, (2) runs `[<base>, "-I", "-m", "venv", "<workspace>/.venv"]`, (3) writes the pin rows. If no base interpreter exists, the command installs one through the host package manager when policy allows automatic installation and the host permits it, otherwise it prints the manual installation instruction and fails. Packages are installed into `.venv` only from a hash-pinned requirement file, only by this command, never during translation (TE 24.7: translation is offline).

### 1.3 Pins

`translate.pins` rows (TE Section 24.5) for Python:

| Pinned object | Hash of | Why |
| :--- | :--- | :--- |
| base interpreter | the executable image the `.venv` link resolves to | the parser and the payload compiler |
| `.venv/pyvenv.cfg` | file bytes | selects the base installation |
| standard library | tree hash of the base `lib/python3.X` directory without `__pycache__` | the parser helper imports `ast`; payloads import modules |
| parser helper | file bytes | the only program the engine asks the interpreter to run for parsing |
| site packages | per distribution: name, version, tree hash | only for distributions that a `vm_bridge` payload imports |

A release build requires exact pins (hash policy 0 or 2 of VBF32 Section 2.3).

### 1.4 Probe

Argument vectors only, no shell, no `-c`:

| Probe | Vector | Expected |
| :--- | :--- | :--- |
| version | `["<py>", "-I", "--version"]` | `^Python 3\.(1[2-9]\|[2-9][0-9])\.[0-9]+$` |
| capabilities | `["<py>", "-I", "-S", "<probe_file>"]` | one line per fact: `sys.version_info`, `sys.implementation.name` (`cpython` required), `sys.maxsize` (`2**63-1` required), `sys.byteorder`, free-threaded build (`sysconfig.get_config_var("Py_GIL_DISABLED")`), JIT availability, modules `ast`, `tokenize`, `marshal` importable |

`PyPy` and other implementations are refused: payload code objects and the differential oracle are CPython specific (open question Q-PY-12).

### 1.5 Diagnostics of the provider

| Situation | Code | Message |
| :--- | :--- | :--- |
| no `.venv` | `ERR_TRANSLATE_FRONTEND_MISSING` | `python front end not found: no .venv in <root>; run: vetra translate provider setup python` |
| below 3.12.0 | `ERR_TRANSLATE_FRONTEND_VERSION_UNSUPPORTED` | `python <v> is below the minimum 3.12.0` |
| pin differs | `ERR_TRANSLATE_FRONTEND_HASH_MISMATCH` | `python interpreter differs from translate.pins` |
| source uses syntax the provider cannot parse | `ERR_TRN_HEADER_PARSE` with the provider's message and span | the provider's `SyntaxError` text, verbatim |

### 1.6 Dialect

In words (doc 18): each function run starts with a `0x04` unit word carrying `lang_id` 12 (`0x04_00300A_bbbbuuuu` for `native_transpile`), and a `vm_bridge` distribution is named by a `0x82` word. The records of this document before lowering (the helper's stream) are an internal tool protocol, not VBF or DCVBF.

`PGLM` language row: `lang_id` 12, `dialect` = the minor version of the provider as a decimal number (`312`, `313`, `314`; **`315` is proposed**, P-PY-03), one pin with `role` 0 (front end), `tool_id` 9, and when payloads exist a second with `role` 2 (runtime) and a third with `role` 5 (standard library).

## 2. Source reading and encoding

| Step | Rule |
| :--- | :--- |
| bytes | the block text of a fused unit is LF normalised before hashing (VBF32 Section 3); a module file is read as bytes |
| encoding | PEP 263 coding line in line 1 or 2, else UTF-8; a UTF-8 byte order mark is accepted. The engine **refuses** any coding other than `utf-8` and `ascii` (a custom codec is code executed during decoding) |
| limits | block text 4 MiB (VBF32 Section 12); nesting limits of the provider apply; the engine adds: nesting depth of the tree 200, identifiers 255 bytes (`RNAM` symbol limit; longer names have no recovery row) |
| NUL | a NUL byte is refused (cannot be recorded in `RTX2`) |
| bidirectional controls | Unicode bidirectional override and isolate characters outside string literals are refused; inside literals they produce lint `W_PYL_BIDI_LITERAL` (proposal) |

## 3. Lexical structure (reference: language reference chapter 2; `Grammar/Tokens`)

The engine does not tokenize by itself in the default front end, but the rules below are the contract that the recovery sections, the span arithmetic and the later own tokenizer must meet.

### 3.1 Lines

| Rule | Statement |
| :--- | :--- |
| physical and logical lines | a logical line ends with a `NEWLINE` token; implicit joining inside `()`, `[]`, `{}`; explicit joining with a backslash at line end |
| indentation | `INDENT`/`DEDENT` from a stack of column widths; tabs advance to the next multiple of 8; a mix whose meaning depends on the tab width is an error (`TabError`) |
| blank and comment lines | produce no `NEWLINE`; comments are kept as `RTRV` trivia (doc 13) |
| form feed | resets the column at the start of a line |

### 3.2 Token set (3.15.2)

`ENDMARKER NAME NUMBER STRING NEWLINE INDENT DEDENT`, the operator and delimiter tokens `( ) [ ] : , ; + - * / | & < > = . % { } == != <= >= ~ ^ << >> ** += -= *= /= %= &= |= ^= <<= >>= **= // //= @ @= -> ... := !`, then `OP TYPE_IGNORE TYPE_COMMENT SOFT_KEYWORD FSTRING_START FSTRING_MIDDLE FSTRING_END TSTRING_START TSTRING_MIDDLE TSTRING_END COMMENT NL ERRORTOKEN ENCODING`.

### 3.3 Names and keywords

| Class | Members |
| :--- | :--- |
| hard keywords | `False None True and as assert async await break class continue def del elif else except finally for from global if import in is lambda nonlocal not or pass raise return try while with yield` |
| soft keywords | `_` `case` `lazy` `match` `type` |
| identifiers | Unicode `XID_Start XID_Continue` after **NFKC normalisation**; the normalised form is the identity of the name; `RNFM` keeps the written spelling |
| reserved patterns | `_*` not re-exported by `import *`; `__*__` system names; `__*` inside a class body is mangled to `_Class__name` before symbol analysis (doc 2) |

Identifiers that differ only by confusable characters in one scope raise lint `W_PYL_CONFUSABLE` (proposal).

### 3.4 Literals

| Literal | Forms | Front end result |
| :--- | :--- | :--- |
| integer | decimal, `0b`, `0o`, `0x`, with `_` grouping | arbitrary precision constant; width decision in doc 6. The provider limit on decimal digits (`int_max_str_digits`) is left at its default |
| float | `1.0`, `.5`, `1e10`, `1_000.0` | binary64, round to nearest even; the bytes go to `CNST` as given by the provider (`float.hex`) so no host re-parsing occurs |
| imaginary | `1j`, `2.5J` | `complex(0, x)` |
| string | prefixes `r R u U b B br rb f F fr rf t T tr rt` (case free); single, double, triple quoted | value after escape processing; invalid escape sequences are refused (CPython only warns) |
| formatted string | `f"..."` with nested replacement fields, `=`, `!r !s !a`, format spec; any quote reuse allowed since 3.12 | parts: constant text and fields (doc 3) |
| template string | `t"..."` (3.14) | `Template` value: static strings plus interpolations (doc 3) |
| `...` | `Ellipsis` | singleton |

Adjacent literal concatenation happens in the parser. A numeric literal directly followed by a keyword (`0in x`) is refused (it is deprecated in the reference).

## 4. Grammar and syntax tree

### 4.1 PEG grammar

The reference grammar is `Grammar/python.gram` (a parsing expression grammar with ordered choice, memoised rules, soft keywords and a second pass of `invalid_*` rules used only to produce error messages). The engine does not restate it; it pins it. The properties an own parser must keep are:

| Property | Rule |
| :--- | :--- |
| ordered choice | the first alternative that matches wins; no ambiguity resolution |
| soft keywords | `match`, `case`, `type`, `lazy`, `_` are names unless the rule at that position accepts the keyword |
| lazy imports | `lazy` is accepted only before `import` or `from`; the placement restrictions (module scope only; not inside function, class or `try`; not with `*`; not `__future__`) are checks, not grammar |
| error pass | the first pass fails fast; error text comes from the second pass; the engine forwards provider messages and does not imitate them |

### 4.2 Node set

`Parser/Python.asdl` of 3.15.2 is the closed node set. Every node is covered:

| ASDL type | Constructors | Specified in |
| :--- | :--- | :--- |
| `mod` | `Module Interactive Expression FunctionType` | `Module` only: `Interactive` and `Expression` are refused (they exist for `compile` of strings), `FunctionType` is for type comments |
| `stmt` | `FunctionDef AsyncFunctionDef ClassDef Return Delete Assign TypeAlias AugAssign AnnAssign For AsyncFor While If With AsyncWith Match Raise Try TryStar Assert Import ImportFrom Global Nonlocal Expr Pass Break Continue` | doc 4 |
| `expr` | `BoolOp NamedExpr BinOp UnaryOp Lambda IfExp Dict Set ListComp SetComp DictComp GeneratorExp Await Yield YieldFrom Compare Call FormattedValue Interpolation JoinedStr TemplateStr Constant Attribute Subscript Starred Name List Tuple Slice` | doc 3 |
| `expr_context` | `Load Store Del` | doc 3 |
| `boolop operator unaryop cmpop` | `And Or`; `Add Sub Mult MatMult Div Mod Pow LShift RShift BitOr BitXor BitAnd FloorDiv`; `Invert Not UAdd USub`; `Eq NotEq Lt LtE Gt GtE Is IsNot In NotIn` | docs 3, 6 |
| `comprehension excepthandler arguments arg keyword alias withitem match_case` | one each | docs 3, 4 |
| `pattern` | `MatchValue MatchSingleton MatchSequence MatchMapping MatchClass MatchStar MatchAs MatchOr` | doc 4 |
| `type_ignore` | `TypeIgnore` | ignored |
| `type_param` | `TypeVar ParamSpec TypeVarTuple` | doc 4 |

A node constructor that is not in this table (a provider newer than the pinned grammar) is refused with `ERR_PYL_NODE_UNKNOWN` (doc 14). The helper never guesses.

### 4.3 The parser helper

A single pinned file, run as `["<py>", "-I", "-S", "<helper>", "<input_file>", "<output_fd>"]`:

| Rule | Statement |
| :--- | :--- |
| calls | `ast.parse(source_bytes, filename, "exec", type_comments=False, optimize=0)`; **never** `compile` to code, `exec`, `eval` or import of the input |
| output | a binary record stream (Section 5); no `pickle`, no `repr` text that needs `eval` |
| environment | explicit minimal environment; `PYTHONHASHSEED=0`, `PYTHONDONTWRITEBYTECODE=1`; no network; read access to the input and the interpreter only |
| limits | address space, CPU time and output size limits set by the engine; a crash or timeout is `ERR_TRANSLATE_FRONTEND_PROBE_FAILED` for probes and `ERR_TRN_HEADER_PARSE` for parses |
| trust | the output is **untrusted input**: the engine re-checks every count, depth, span (inside the file, nested inside the parent), string (valid UTF-8) and node tag before use |

## 5. Declaration stream (record format of the helper)

TE Section 0 requires streaming per declaration with no whole-program tree. The stream is:

| Record | Content |
| :--- | :--- |
| `HDR` | magic, stream version, provider version, source length, SHA-256 of the source |
| `SKEL` | the **module skeleton**: for every top-level statement its kind, span and the names it binds; for every `def` and `class` (recursively) its signature line facts. Produced first |
| `DECL` | one top-level statement as a preorder node list: `(tag u16, flags, span 4 ULEB, child counts, immediates)`; constants inline |
| `END` | record count and SHA-256 of the records |

The engine needs two passes over the *skeleton* only: pass one collects names, class shapes and signatures (so forward references and mutual recursion type-check); pass two lowers one `DECL` at a time and releases it. The in-memory working set is the skeleton plus one declaration.

## 6. Own front end versus `ast` (decision D-PY-02)

| Criterion | provider `ast.parse` (default) | own tokenizer and PEG parser in Vetra |
| :--- | :--- | :--- |
| fidelity to the reference | exact by construction | must be proven by differential tests |
| presence rule (TE 24) | satisfied: no provider, no translation | would permit translation without CPython, contradicting TE 24.1 |
| new language versions | arrive with the provider | must be ported |
| determinism | pinned provider | pinned compiler |
| trust | a foreign process parses; its output is re-checked | all inside the engine |
| work | small | tokenizer, about 270 grammar rules, error pass |

**Decision**: `ast.parse` through the `.venv` provider. An own parser may later replace step P2 only when (1) the owner changes the presence rule or requires it for self-containment, and (2) it produces a byte-identical record stream on the corpus of doc 16 Section 4. Until then symbol tables (doc 2) are the first part the engine does itself, cross-checked against the standard module `symtable` in conformance.

## 7. `__future__`, type comments, and optimisation switches

| Item | Rule |
| :--- | :--- |
| `from __future__ import annotations` | accepted; annotations are then read as strings by the reference; the engine parses them as types in both cases (TE Section 13) |
| other `__future__` features | accepted as no-ops (all are mandatory in 3.15); unknown names are the provider's error |
| `from __future__ import braces` and the like | provider error |
| type comments | ignored (`type_comments=False`) |
| `-O` / `__debug__` | the build profile decides: `$release` lowers as `__debug__ == False` only when the descriptor states `$opt` with the flag `-O` (proposal P-PY-04); default is `__debug__ == True` in every profile, so `assert` runs |
