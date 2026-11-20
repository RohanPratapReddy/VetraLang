# STANDARD DEVTOOLS TYPE CHECKER LIBRARY ($std::devtools::type_checker)

- **NOTE**: This specification defines **`$std::devtools::type_checker`**, the member module of the [`std-devtools`](std-devtools-library.md) package that groups every function of one area under function based names. It replaces the former stand alone modules listed below; each former module is one **part** of this module with the identifier prefix of its part.
- **NOTE**: Registered in **`$default`** via `at $env:$path::$default <- "std.devtools.type_checker" get .`. One facade `vetra/std/devtools/type_checker/vpi.vtra` exports every function of every part; names, status checklists and small known answer tests are kept per part (`type_checker/GAPS.md`, `type_checker/INTERFACES.md`, `tests/stdlib/devtools_type_checker`).
- **NOTE**: Reference tools (brand names) appear only in this prose and in the mapping tables; every module, file, function, constant and test name is function based.

## Parts of this module

| Part | Function | Identifier prefix | Reference tool converted | Former module |
| :--- | :--- | :--- | :--- | :--- |
| `incremental_check` | incremental type checker | `incremental_check_` | ty | `incremental_type_checker` |
| `scale_check` | large code base type checker | `scale_check_` | pyrefly | `scale_type_checker` |
| `standard_check` | standard type checker | `standard_check_` | pyright | `standard_type_checker` |
| `strict_check` | strict type checker | `strict_check_` | basedpyright | `strict_type_checker` |
| `legacy_check` | legacy type checker | `legacy_check_` | mypy | `legacy_type_checker` |

---

## PART 1: INCREMENTAL CHECK (module part `incremental_check`, converted from ty)

- **NOTE**: This specification defines **`$std::devtools::type_checker`**, the converted design of ty (Astral), the Rust Python type checker and language server built next to ruff and uv, sharing the ruff parser and the Salsa incremental framework.
- **NOTE**: ty is a command line tool and an LSP server; the public surface is the subcommands, options, rules with levels, configuration keys, suppression comments and exit status.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`snake_case`, `$import`/`$export`, `vpi.vtra` facade, status `int64` with registered `ERR_` codes, out parameters).
- **NOTE (execution model)**: Type inference of one scope given its dependencies is `COMPUTE`; environment discovery, project walking, config and the server are `IO`.

#### Table of contents

1. Purpose and architecture
2. Pipeline: semantic index, use-def maps, inference
3. Type model
4. Rules and levels
5. Suppression comments
6. Subcommands and command line options
7. Configuration keys
8. Language server
9. Edge cases, platform, security
10. Converted design in Vetra
11. Real code
12. Export declarations

---

### 1. PURPOSE AND ARCHITECTURE

ty lives in the ruff repository: `ty_python_semantic` (the core: `semantic_index/` building per file `SemanticIndex` with `Scope`, `Symbol`, `Definition`, `Expression`, `UseDefMap`, `Constraint`, `reachability`; `types/` with `Type`, `infer`, `class`, `function`, `signatures`, `call`, `narrow`, `subclass_of`, `generics`, `protocol_class`, `typed_dict`, `ide_support`; `module_resolver/`, `site_packages.rs`, `python_platform.rs`, `program.rs` `Program` with settings, `lint.rs` rule registry, `suppression.rs`), `ty_project` (`Project`, `ProjectMetadata`, `options.rs`, `walk`, `check`), `ty` (CLI: `args`, `printer`, `logging`), `ty_ide` (completion, goto, hover, inlay hints, semantic tokens), `ty_server`, `ty_vendored` (a vendored typeshed with `stdlib/VERSIONS`), `ty_test` (Markdown based tests `mdtest`), and shared crates `ruff_db` (`Db`, `File`, `system`, `vendored`), `ruff_python_ast`, `ruff_python_parser`, `ruff_text_size`, `salsa`.

### 2. PIPELINE: SEMANTIC INDEX, USE-DEF MAPS, INFERENCE

All analysis is a Salsa query graph, so edits recompute only dependants. (1) `parsed_module(file)` parses and caches. (2) `semantic_index(file)` walks the tree once, creating scopes (module, class, function, comprehension, type parameters), symbol tables, definitions per binding site, and for each scope a `UseDefMap` recording for every use which definitions can reach it, with narrowing constraints and reachability constraints attached to control flow edges. (3) `infer_scope_types`, `infer_definition_types`, `infer_expression_types` infer types lazily per region; cycles are broken with fixpoint iteration (`cycle_recovery`, `Divergent` placeholders). (4) Lints and checks (`check_types`) run per file, producing `Diagnostic`s with a `LintId`, a primary and secondary spans and a message. (5) Suppression: each diagnostic is matched against the file's suppression table; unmatched suppressions can raise `unused-ignore-comment`.

### 3. TYPE MODEL

`Type` variants: `Dynamic(Any | Unknown | Todo)`, `Never`, `IntLiteral`, `BooleanLiteral`, `StringLiteral`, `BytesLiteral`, `LiteralString`, `EnumLiteral`, `ClassLiteral`, `GenericAlias`, `NominalInstance`, `SubclassOf`, `FunctionLiteral`, `BoundMethod`, `Callable`, `Union`, `Intersection`, `Tuple`, `ModuleLiteral`, `TypeVar`, `NewTypeInstance`, `TypeIs`, `TypeAlias`, `ProtocolInstance`, `TypedDict`. Two design points distinguish ty: the gradual guarantee (`Unknown` is `Any` that the checker did not infer, so inference never produces false positives from missing information) and set-theoretic types (unions and intersections are normalised; narrowing is intersection with the constraint type, negative narrowing is intersection with the negation). Subtyping (`is_subtype_of`), assignability (`is_assignable_to`), equivalence, and disjointness are separate relations; a constraint solver handles generics and ParamSpec in a `SpecializationBuilder`.

### 4. RULES AND LEVELS

Every rule has a kebab-case name, a default level (`ignore`, `warn`, `error`), a status (stable, preview, deprecated, removed), a summary. Defaults are errors for: `unresolved-reference`, `unresolved-import`, `unresolved-attribute`, `invalid-assignment`, `invalid-argument-type`, `invalid-return-type`, `invalid-type-form`, `invalid-method-override`, `invalid-await`, `invalid-base`, `invalid-context-manager`, `invalid-declaration`, `invalid-exception-caught`, `invalid-generic-class`, `invalid-metaclass`, `invalid-overload`, `invalid-parameter-default`, `invalid-protocol`, `invalid-raise`, `invalid-super-argument`, `invalid-type-alias-type`, `invalid-type-arguments`, `invalid-type-checking-constant`, `invalid-type-variable-constraints`, `missing-argument`, `too-many-positional-arguments`, `unknown-argument`, `parameter-already-assigned`, `no-matching-overload`, `call-non-callable`, `call-abstract-method`, `not-subscriptable`, `not-iterable`, `index-out-of-bounds`, `unsupported-operator`, `unsupported-base`, `unsupported-bool-conversion`, `non-subscriptable`, `conflicting-declarations`, `conflicting-metaclass`, `cyclic-class-definition`, `duplicate-base`, `escape-character-in-forward-annotation`, `byte-string-type-annotation`, `fstring-type-annotation`, `raw-string-type-annotation`, `implicit-concatenated-string-type-annotation`, `inconsistent-mro`, `instance-layout-conflict`, `invalid-ignore-comment`, `division-by-zero` (ignore by default), `possibly-unresolved-reference`, `possibly-missing-attribute`, `possibly-missing-implicit-call`, `possibly-missing-import` (warn), `redundant-cast` (warn), `undefined-reveal` (warn), `deprecated` (warn), `unused-ignore-comment` (ignore), `unused-awaitable`, `static-assert-error`, `subclass-of-final-class`, `type-assertion-failure`, `unavailable-implicit-super-arguments`, `zero-stepsize-in-slice`, `ambiguous-protocol-member`. The `[rules]` table sets any to `ignore`, `warn` or `error`; `--error`, `--warn`, `--ignore` override per run.

### 5. SUPPRESSION COMMENTS

`# ty: ignore` silences every ty diagnostic on that line; `# ty: ignore[rule-a, rule-b]` silences only the listed rules (and a bare form with an unknown rule raises `invalid-ignore-comment`). `# type: ignore` (PEP 484, with or without `[codes]`) silences all diagnostics when `respect-type-ignore-comments` is true (default); a `# type: ignore` at the top of a file (before code) suppresses the whole file. A suppression applies to the line it ends on; for a diagnostic spanning several lines, a comment on the first line, the last line, or inside a multi-line string's closing line works (the span's first and last lines are considered). `# ty: ignore` inside f-string expression parts is treated as part of the logical line. `unused-ignore-comment` reports comments that matched nothing.

### 6. SUBCOMMANDS AND COMMAND LINE OPTIONS

`ty check [PATH...]`, `ty server`, `ty version`, `ty help`, `ty explain rule`, `ty generate-shell-completion SHELL`. Options of `check`: `--project`, `--python`, `--venv`, `--typeshed`, `--extra-search-path`, `--python-version/--target-version` (3.7 to 3.14), `--python-platform` (`all`, `linux`, `win32`, `darwin`, `android`, `ios`), `--respect-ignore-files/--no-respect-ignore-files`, `--exclude`, `--config/-c` key=value overrides, `--config-file`, `--error RULE`, `--warn RULE`, `--ignore RULE`, `--error-on-warning`, `--exit-zero`, `--output-format {full,concise,github,gitlab,junit}`, `--color {auto,always,never}`, `--watch/-W`, `--verbose/-v`, `--quiet/-q`, `--no-progress`, `--force-exclude`, `--fix-ignores`. Exit status: 0 no errors (warnings alone are 0 unless `--error-on-warning`; `--exit-zero` forces 0), 1 diagnostics at error level, 2 abnormal termination (invalid arguments, config error, IO failure, panic).

### 7. CONFIGURATION KEYS

`pyproject.toml` `[tool.ty]` or `ty.toml`: `[environment]` (`python`, `python-version`, `python-platform`, `root`, `extra-paths`, `typeshed`), `[src]` (`include`, `exclude`, `respect-ignore-files`, `root`), `[rules]` (rule name = `ignore|warn|error`), `[overrides]` (array of tables with `include`, `exclude`, `rules`), `[terminal]` (`output-format`, `error-on-warning`), `respect-type-ignore-comments`. User level config lives in `~/.config/ty/ty.toml`. Project discovery walks up for `ty.toml`, then `pyproject.toml` with `[tool.ty]`; the interpreter is found from `--python`, `VIRTUAL_ENV`, `CONDA_PREFIX`, `.venv`, then `PATH`, and `python-version` defaults to the version of that interpreter (else the latest supported).

### 8. LANGUAGE SERVER

`ty server` over stdio: `initialize`, `textDocument/didOpen|didChange|didSave|didClose`, pull diagnostics (`textDocument/diagnostic`, `workspace/diagnostic`) and push, `hover`, `definition`, `typeDefinition`, `declaration`, `references`, `documentHighlight`, `completion` with auto-import, `signatureHelp`, `inlayHint`, `documentSymbol`, `workspaceSymbol`, `semanticTokens`, `selectionRange`, `rename`, `codeAction` (quick fixes for unresolved imports, add ignore); settings `ty.disableLanguageServices`, `ty.diagnosticMode` (`off`, `openFilesOnly`, `workspace`), `ty.inlayHints`, `ty.configurationFile`.

### 9. EDGE CASES, PLATFORM, SECURITY

Unreachable code (after `NoReturn`, `sys.version_info` and `sys.platform` branches, `TYPE_CHECKING`) is not checked and produces no diagnostics. Unresolved imports are `Unknown`, not errors for the importing expression. Cyclic definitions converge by fixpoint with a bounded iteration count. Stub files (`.pyi`) beside sources win over `.py`; stub-only packages (`foo-stubs`) are honoured. ty never executes user code; the one external process is the optional interpreter query used to find `site-packages`. Case-insensitive file systems: module resolution checks the real case. Memory: the vendored typeshed is embedded in the binary.

### 10. CONVERTED DESIGN IN VETRA

```vetra
$import: $sd::incremental_type_checker;
$const: int64 ERR_INCREMENTAL_CHECK_BAD_VERSION <- 11599;
$fn:"incremental_check_rule_level"(&[uint8] r) -> uint64;                 # 0 ignore, 1 warn, 2 error, 3 unknown
$fn:"incremental_check_ignore_covers"(&[uint8] line, &[uint8] rule, bool respect_type_ignore, &uint64 covered) -> int64;
$fn:"incremental_check_parse_version"(&[uint8] v, &uint64 packed) -> int64;   # "3.13" -> 313
$fn:"incremental_check_exit_code"(uint64 errors, uint64 warnings, bool error_on_warning, bool exit_zero, bool failed) -> int64;
$fn:"incremental_check_check_source"(&[uint8] src, &uint64 errors) -> int64;  # stub
```

The full design: a use-def map is two flat `Arr[uint64:N]` (definition ids reaching each use, constraint ids per edge); a type is `{ tag, a, b }` referencing other type ids with union and intersection stored as sorted id ranges (normal form); queries are memo slots in a caller table with a state byte (absent, running, done) to detect cycles. Band 11596 to 11603: `ERR_INCREMENTAL_CHECK_UNKNOWN_RULE`, `_CONFIG_PARSE_FAILED`, `_BAD_IGNORE`, `_BAD_VERSION`, `_SYNTAX_ERROR`, `_IMPORT_UNRESOLVED`, `_IO_FAILED`, `_NOT_IMPLEMENTED`.

### 11. REAL CODE

Source: `vetra/std/devtools/type_checker/` (`vpi.vtra`, `errors.vtra`, `rules.vtra`, `stubs.vtra`, `INTERFACES.md`, `GAPS.md`); tests `vetra/tests/stdlib/devtools_type_checker/`.

| Group | Status | Reason |
| :--- | :--- | :--- |
| suppression comments, version strings, rule levels (subset), exit status | built / subset | bytes and integers |
| check, project, config, environment discovery, server | stub | `ERR_INCREMENTAL_CHECK_NOT_IMPLEMENTED`; needs trees, generics, TOML, files |
| the full rule list, output formats, watch, unused-ignore detection | out-of-scope | needs the inference engine, terminal |

### 12. EXPORT DECLARATIONS

```vetra
$export: { ERR_INCREMENTAL_CHECK_UNKNOWN_RULE, ERR_INCREMENTAL_CHECK_CONFIG_PARSE_FAILED, ERR_INCREMENTAL_CHECK_BAD_IGNORE, ERR_INCREMENTAL_CHECK_BAD_VERSION, ERR_INCREMENTAL_CHECK_SYNTAX_ERROR,
    ERR_INCREMENTAL_CHECK_IMPORT_UNRESOLVED, ERR_INCREMENTAL_CHECK_IO_FAILED, ERR_INCREMENTAL_CHECK_NOT_IMPLEMENTED,
    INCREMENTAL_CHECK_LEVEL_IGNORE, INCREMENTAL_CHECK_LEVEL_WARN, INCREMENTAL_CHECK_LEVEL_ERROR, INCREMENTAL_CHECK_TOOL_NONE, INCREMENTAL_CHECK_TOOL_INCREMENTAL, INCREMENTAL_CHECK_TOOL_TYPE, INCREMENTAL_CHECK_IGNORE_NONE, INCREMENTAL_CHECK_IGNORE_BLANKET, INCREMENTAL_CHECK_IGNORE_CODED,
    incremental_check_rule_level, incremental_check_ignore_scan, incremental_check_ignore_covers, incremental_check_parse_version, incremental_check_version_supported, incremental_check_exit_code,
    incremental_check_check_source, incremental_check_check_project, incremental_check_load_config, incremental_check_discover_environment, incremental_check_server_run };
```

---

## PART 2: SCALE CHECK (module part `scale_check`, converted from pyrefly)

- **NOTE**: This specification defines **`$std::devtools::type_checker`**, the converted design of pyrefly (Meta), the Rust Python type checker and language server (successor of Pyre, adopted by Google as its default checker).
- **NOTE**: pyrefly is a command line tool and an LSP server; the public surface is the subcommands, options, configuration keys, error kinds, suppression comments and exit status.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`snake_case`, `$import`/`$export`, `vpi.vtra` facade, status `int64` with registered `ERR_` codes, out parameters).
- **NOTE (execution model)**: Checking one module given solved dependencies is `COMPUTE`; import resolution, file discovery, config and the server are `IO`.

#### Table of contents

1. Purpose and architecture
2. Pipeline: modules, bindings, solving
3. Type model and inference
4. Error kinds and severity
5. Suppression comments
6. Subcommands and command line options
7. Configuration keys
8. Language server
9. Edge cases, platform, security
10. Converted design in Vetra
11. Real code
12. Export declarations

---

### 1. PURPOSE AND ARCHITECTURE

The source is organised as crates and modules: `pyrefly_python` (parsing glue over the ruff parser crates, `module_name`, `module_path`, `sys_info` with `PythonVersion` and `PythonPlatform`, `dunder`, `ast` helpers), `pyrefly_types` (`Type`, `Class`, `TypeVar`, `ParamSpec`, `Callable`, `Union`, `Literal`, `TypedDict`, `Quantified`, `Substitution`), `pyrefly_config` (`ConfigFile`, `ConfigOrigin`, `error_kind` severities, `finder`, `migration` for mypy and pyright configs), `pyrefly_util` (`lock`, `arc_id`, `thread_pool`, `visit`, `prelude`), and the `pyrefly` crate (`state/` with `State`, `Transaction`, `Require`, `Subscriber`; `binding/` building bindings; `solver/`; `alt/` the `AnswersSolver` with `class`, `call`, `attr`, `operators`, `overload`, `unwrap`, `narrow`; `export/` per module `Exports` and `Definitions`; `error/` `Error`, `ErrorCollector`, `ErrorKind`, `style`, `suppress`; `commands/` `check`, `init`, `infer`, `lsp`, `suppress`, `dump_config`).

### 2. PIPELINE: MODULES, BINDINGS, SOLVING

Checking is demand driven and incremental (a Salsa-like `State`). Steps per module: (1) read and parse; (2) compute `Exports` (names a module defines or re-exports, `__all__`); (3) lower the AST into `Bindings`, a table of keyed bindings (`Key::Definition`, `Key::Use`, `Key::Return`, `Key::Anywhere`, `Key::Phi` for control flow joins) where every key refers to others by index; (4) solve: `Answers` computes each key lazily with cycle breaking (a recursion produces a placeholder `Var` that is later forced to a type), caching results; (5) emit errors into an `ErrorCollector`; (6) suppression filtering and sorting. Modules form a dependency graph, solved in parallel with a lock free scheduler; strongly connected import cycles are solved together (`Load` state, `Steps`).

### 3. TYPE MODEL AND INFERENCE

Types: `Any` (explicit, implicit, error), `Never`, `None`, `Literal[...]`, `ClassType` with type arguments, `Union`, `Intersect` (for narrowing), `Callable` with `Params` (positional, keyword, `*args`, `**kwargs`, `ParamSpec`), `Overload`, `Module`, `TypeVar`, `Quantified` (bound variables), `Type[T]`, `SuperInstance`, `TypedDict`, `Tuple` with unpacked variadics, `Var` (inference variable). Subtyping (`is_subset_eq`) is structural for protocols and nominal for classes with MRO (C3 linearization of bases), variance of type parameters is inferred from usage (`variance_inference`). Attribute lookup walks the MRO and applies descriptors, `__getattr__`, properties and dataclass transforms (`dataclass_transform`, `NamedTuple`, `Enum`). Unannotated return types are inferred from the body; unannotated parameters take `Any` unless `infer-with-first-use` or default value inference applies. Narrowing handles `isinstance`, `issubclass`, `is None`, `==` literals, `in`, `callable`, `TypeGuard`, `TypeIs`, truthiness, `match` patterns, and walrus. The `pyrefly infer` command writes annotations back, using the inferred types printed in source form.

### 4. ERROR KINDS AND SEVERITY

`ErrorKind` (kebab-case in config and comments) includes: `bad-argument-count`, `bad-argument-type`, `bad-assignment`, `bad-class-definition`, `bad-context-manager`, `bad-function-definition`, `bad-index`, `bad-instantiation`, `bad-keyword-argument`, `bad-override`, `bad-param-name-override`, `bad-return`, `bad-specialization`, `bad-typed-dict`, `bad-typed-dict-key`, `bad-unpacking`, `index-error`, `internal-error`, `invalid-annotation`, `invalid-argument`, `invalid-decorator`, `invalid-inheritance`, `invalid-literal`, `invalid-overload`, `invalid-param-spec`, `invalid-super-call`, `invalid-syntax`, `invalid-type-var`, `invalid-type-var-tuple`, `invalid-yield`, `match-error`, `missing-attribute`, `missing-argument`, `missing-import`, `missing-module-attribute`, `missing-source`, `no-access`, `no-matching-overload`, `not-a-type`, `not-callable`, `not-iterable`, `parse-error`, `protocol-implicitly-abstract`, `read-only`, `redundant-cast`, `redundant-condition`, `reveal-type`, `unbound-name`, `unexpected-keyword`, `unknown-name`, `unsupported`, `unsupported-operation`, `unused-coroutine`, `unused-ignore`, plus opt-in `implicit-any`, `unannotated-return`, `unannotated-parameter`, `implicit-import`, `deprecated`. The `[errors]` table maps a kind to `true` or `false`; most kinds are errors by default, `unused-ignore` and the `implicit-*` kinds are off, a few are warnings. Every error has a line and column range, a kind, and a message; `--output-format` selects `min-text`, `full-text`, `json`, `github`.

### 5. SUPPRESSION COMMENTS

Line level: `# pyrefly: ignore` suppresses every error on the line (or on the next line when the comment sits alone on the line above); `# pyrefly: ignore[kind-a, kind-b]` suppresses only those kinds. `# type: ignore` (optionally with bracket codes) is honoured by default (`permissive-ignores` controls `# type: ignore` forms of other checkers, such as `# mypy: ignore`, `# pyright: ignore`); bracket codes on `# type: ignore` are not checked by pyrefly. File level: `# pyrefly: ignore-errors` at the top suppresses all errors of the file. `unused-ignore` (off by default) reports comments that suppress nothing; `pyrefly suppress` inserts comments for all current errors and `--remove-unused-ignores` deletes stale ones. The comment must start with `#` after optional blanks; the keyword is case sensitive.

### 6. SUBCOMMANDS AND OPTIONS

Subcommands: `check` (default), `init`, `infer`, `suppress`, `lsp`, `dump-config`, `get-config`, `buck-check`, `report`, `version`. `check` options: file/dir globs, `--project-includes`, `--project-excludes`, `--search-path`, `--python-version`, `--python-platform`, `--python-interpreter-path`, `--site-package-path`, `--ignore-missing-imports`, `--config/-c`, `--output-format`, `--output`, `--error`, `--warn`, `--ignore`, `--summarize-errors`, `--count-errors`, `--remove-unused-ignores`, `--suppress-errors`, `--threads/-j`, `--watch`, `--color`, `--verbose`, `--debug-info`, `--report-binding-memory`, `--expectations`. Exit status: 0 when no errors (warnings do not count), 1 when errors were reported, 2 when the run itself failed (config or I/O).

### 7. CONFIGURATION KEYS

`pyrefly.toml` or `[tool.pyrefly]` in `pyproject.toml`: `project-includes`, `project-excludes`, `search-path`, `python-platform`, `python-version`, `site-package-path`, `python-interpreter-path`, `conda-environment`, `fallback-search-path`, `replace-imports-with-any`, `ignore-missing-imports`, `ignore-errors-in-generated-code`, `use-untyped-imports`, `untyped-def-behavior` (`check-and-infer-return-type`, `check-and-infer-return-any`, `skip-and-infer-return-any`), `infer-with-first-use`, `permissive-ignores`, `enabled-ignores`, `disable-type-errors-in-ide`, `errors` (table), `sub-config` (per path overrides), `check-unannotated-defs`. Discovery walks parents for `pyrefly.toml` then `pyproject.toml`; `pyrefly init` creates one, migrating `mypy.ini`, `[tool.mypy]`, `pyrightconfig.json` and `[tool.pyright]`.

### 8. LANGUAGE SERVER

`pyrefly lsp` over stdio (`lsp-server`): `initialize`, `textDocument/didOpen|didChange|didSave|didClose`, `publishDiagnostics`, `hover`, `definition`, `typeDefinition`, `references`, `rename`, `completion` with auto-import, `signatureHelp`, `documentSymbol`, `workspace/symbol`, `codeAction` (quick fixes, import actions), `inlayHint`, `semanticTokens`, `documentHighlight`; a transaction per edit is cancelled when a newer edit arrives.

### 9. EDGE CASES, PLATFORM, SECURITY

A syntax error reports `invalid-syntax` or `parse-error` and the module still gets best effort bindings. Import cycles and recursive aliases use placeholder variables, bounded by a solver depth guard. `python-platform` and `python-version` decide `sys.platform` and `sys.version_info` branches (unreachable code is not checked). Third party packages: `site-package-path` or the interpreter's `sys.path` is queried by running the configured interpreter (the only place pyrefly executes external code); `use-untyped-imports` allows untyped packages. Paths are normalised per platform; the threads default is the core count.

### 10. CONVERTED DESIGN IN VETRA

```vetra
$import: $sd::scale_type_checker;
$const: int64 ERR_SCALE_CHECK_BAD_IGNORE <- 11590;
$fn:"scale_check_kind_severity"(&[uint8] k) -> uint64;       # 0 off, 1 warn, 2 error, 3 unknown
$fn:"scale_check_ignore_scan"(&[uint8] line, &uint64 tool, &uint64 kind, &uint64 after) -> int64;
$fn:"scale_check_ignore_covers"(&[uint8] line, &[uint8] kname, &uint64 covered) -> int64;
$fn:"scale_check_exit_code"(uint64 errors, bool failed) -> int64;
$fn:"scale_check_check_source"(&[uint8] src, &uint64 errors) -> int64;   # stub
```

The full design: bindings are `$struct: PyreflyBinding { uint64 key_kind; uint64 a; uint64 b; uint64 range_start; uint64 range_end; }` in a caller `Arr`, answers an `Arr[uint64:N]` of type ids with a cycle mark byte, types a tagged record `{ tag, arg0, arg1 }` referencing other ids. Errors are `{ kind_id, start, end, msg_id }`. Band 11588 to 11595: `ERR_SCALE_CHECK_UNKNOWN_KIND`, `_CONFIG_PARSE_FAILED`, `_BAD_IGNORE`, `_IMPORT_UNRESOLVED`, `_SYNTAX_ERROR`, `_SOLVER_LIMIT`, `_IO_FAILED`, `_NOT_IMPLEMENTED`.

### 11. REAL CODE

Source: `vetra/std/devtools/type_checker/` (`vpi.vtra`, `errors.vtra`, `rules.vtra`, `stubs.vtra`, `INTERFACES.md`, `GAPS.md`); tests `vetra/tests/stdlib/devtools_type_checker/`.

| Group | Status | Reason |
| :--- | :--- | :--- |
| suppression comment grammar, kind severity subset, exit status | built / subset | bytes and integers only |
| check, infer, init, suppress, config, lsp | stub | `ERR_SCALE_CHECK_NOT_IMPLEMENTED`; needs trees, generics, files, protocol I/O |
| full error kind list, file level ignore, output formats, watch | out-of-scope | needs the solver or the terminal |

### 12. EXPORT DECLARATIONS

```vetra
$export: { ERR_SCALE_CHECK_UNKNOWN_KIND, ERR_SCALE_CHECK_CONFIG_PARSE_FAILED, ERR_SCALE_CHECK_BAD_IGNORE, ERR_SCALE_CHECK_IMPORT_UNRESOLVED,
    ERR_SCALE_CHECK_SYNTAX_ERROR, ERR_SCALE_CHECK_SOLVER_LIMIT, ERR_SCALE_CHECK_IO_FAILED, ERR_SCALE_CHECK_NOT_IMPLEMENTED,
    SCALE_CHECK_SEV_IGNORE, SCALE_CHECK_SEV_WARN, SCALE_CHECK_SEV_ERROR, SCALE_CHECK_TOOL_NONE, SCALE_CHECK_TOOL_SCALE, SCALE_CHECK_TOOL_TYPE,
    SCALE_CHECK_IGNORE_NONE, SCALE_CHECK_IGNORE_BLANKET, SCALE_CHECK_IGNORE_CODED,
    scale_check_kind_severity, scale_check_ignore_scan, scale_check_ignore_covers, scale_check_exit_code,
    scale_check_check_source, scale_check_infer_annotations, scale_check_init_config, scale_check_load_config, scale_check_suppress_errors, scale_check_language_server_run };
```

---

## PART 3: STANDARD CHECK (module part `standard_check`, converted from pyright)

- **NOTE**: This specification defines **`$std::devtools::type_checker`**, the converted design of pyright (Microsoft), the TypeScript Python static type checker and language server that powers Pylance. basedpyright is covered by [`std-devtools-type-checker-library`](std-devtools-type-checker-library.md).
- **NOTE**: pyright is a CLI (`pyright`), a language server (`pyright-langserver`) and an npm/PyPI wrapper; the public surface is the command options, configuration keys, diagnostic rules per mode, comment directives and exit codes.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`snake_case`, `$import`/`$export`, `vpi.vtra` facade, status `int64` with registered `ERR_` codes, out parameters).
- **NOTE (execution model)**: Evaluating one file given resolved imports is `COMPUTE`; import resolution, configuration, file watching and the language server are `IO`.

#### Table of contents

1. Purpose and architecture
2. Pipeline: tokenizer, parser, binder, checker
3. Type evaluator and code flow
4. Diagnostic rules and modes
5. Comment directives and suppression
6. Command line options and exit codes
7. Configuration keys
8. Language server
9. Edge cases, platform, security
10. Converted design in Vetra
11. Real code
12. Export declarations

---

### 1. PURPOSE AND ARCHITECTURE

The monorepo `packages/pyright-internal/src` holds: `parser/` (`tokenizer.ts`, `parser.ts`, `parseNodes.ts`, `stringTokenUtils`, `characters`, `localize` messages), `analyzer/` (`program.ts` `Program` over `SourceFile`s, `service.ts` `AnalyzerService` with file watching, `sourceFile.ts`, `binder.ts`, `checker.ts`, `typeEvaluator.ts` (about 25k lines), `codeFlowEngine.ts`, `typeGuards.ts`, `types.ts` the `Type` union with `TypeCategory`, `typeUtils.ts`, `constraintSolver.ts`, `importResolver.ts`, `packageTypeVerifier.ts`, `scope.ts`, `symbol.ts`, `declaration.ts`, `parseTreeWalker.ts`, `typeStubWriter.ts`), `common/` (`configOptions.ts` with `DiagnosticRule` and per mode defaults, `diagnosticRules.ts`, `pathUtils`, `fileSystem`, `commandLineOptions.ts`), `languageService/` (completion, hover, definition, rename, callHierarchy, codeAction), `languageServerBase.ts`, `pyright.ts` (the CLI main with `runSingleThreaded`, `reportDiagnosticsAsText/Json`), and `typeshed-fallback` (vendored stubs).

### 2. PIPELINE: TOKENIZER, PARSER, BINDER, CHECKER

Per source file: (1) tokenize into `Token`s with indentation tracking (`Indent`/`Dedent` tokens, `NewLine`, string flags, f-string segments, type annotation comments); (2) parse into the parse tree (`ModuleNode`, `StatementList`, ...) with error recovery; (3) bind: create `Scope`s and `Symbol`s, collect `Declaration`s (variable, parameter, function, class, alias, special builtin), and build the code flow graph (`FlowNode`: assignment, branch label, loop label, call, condition true/false, narrowing for pattern, exhausted match, post-context-manager, wildcard import, unbind); (4) check: walk the tree, ask the evaluator for the type of each expression and report rule violations; (5) collect diagnostics, filter by rule level, `# type: ignore` and `# pyright: ignore` comments, sort, report. Files are analysed in dependency order lazily; the checker only runs on files that are open or in the project `include`, while imports are bound and evaluated on demand.

### 3. TYPE EVALUATOR AND CODE FLOW

`TypeCategory`: `Unbound`, `Unknown`, `Any`, `Never`, `Function`, `Overloaded`, `Class`, `Module`, `TypeVar`, `Union`. Classes carry `details` (MRO, fields, type parameters, flags) and `typeArguments`; literals are class instances with `literalValue`. Evaluation is bidirectional: `getTypeOfExpression(node, flags, inferenceContext)` passes an expected type down (for lists, dicts, lambdas, calls) and the result up. Declared types come from annotations; inferred types from assigned values, unioned over all assignments for variables without a declared type. The code flow engine answers "what is the narrowed type of this reference at this node" by walking flow nodes backwards (`getTypeFromFlowNode`), caching per reference key, handling loops with incomplete types and a fixpoint; narrowing forms: `x is None`, `x == L`, `isinstance`, `issubclass`, `callable`, `in`, `len(x) == n`, `TypeGuard/TypeIs`, truthiness, discriminated unions, `match` patterns, `x.y` member access chains, subscripts with literal indexes. Generic solving uses a `ConstraintTracker` (`assignTypeVar`) with widening of lower bounds and narrowing of upper bounds, ParamSpec and TypeVarTuple support. Protocol assignability is structural with recursion guards (`assignClassToProtocol`). Overload evaluation tries each overload with arguments evaluated once, using relevance filtering and union expansion of arguments.

### 4. DIAGNOSTIC RULES AND MODES

`typeCheckingMode`: `off`, `basic`, `standard` (default since 1.1.339), `strict`. Each `report*` rule has a level `none`, `information`, `warning` or `error` (`true` means error, `false` none), set by mode and overridden by config. Rules (default for basic / standard / strict): `reportMissingImports` error all; `reportMissingModuleSource` warning all; `reportMissingTypeStubs` none none error; `reportInvalidTypeForm` error; `reportAttributeAccessIssue`, `reportGeneralTypeIssues`, `reportArgumentType`, `reportAssignmentType`, `reportCallIssue`, `reportIndexIssue`, `reportReturnType`, `reportAbstractUsage`, `reportAssertTypeFailure`, `reportInconsistentOverload`, `reportInvalidTypeArguments`, `reportNoOverloadImplementation`, `reportOperatorIssue`, `reportRedeclaration`, `reportTypedDictNotRequiredAccess` error; `reportOptionalSubscript`, `reportOptionalMemberAccess`, `reportOptionalCall`, `reportOptionalIterable`, `reportOptionalContextManager`, `reportOptionalOperand` error; `reportUndefinedVariable` error; `reportPossiblyUnbound` warning; `reportUnusedCoroutine`, `reportUnusedExcept`, `reportSelfClsParameterName`, `reportUnhashable`, `reportUnusedExpression` (warning warning error in strict; none in off); `reportIncompatibleMethodOverride`, `reportIncompatibleVariableOverride`, `reportOverlappingOverload` none error error; `reportUnusedImport`, `reportUnusedClass`, `reportUnusedFunction`, `reportUnusedVariable`, `reportPrivateUsage`, `reportConstantRedefinition`, `reportUnknownParameterType`, `reportUnknownArgumentType`, `reportUnknownLambdaType`, `reportUnknownVariableType`, `reportUnknownMemberType`, `reportMissingParameterType`, `reportMissingTypeArgument`, `reportUnnecessaryIsInstance`, `reportUnnecessaryCast`, `reportUnnecessaryComparison`, `reportUnnecessaryContains`, `reportMatchNotExhaustive`, `reportUntypedFunctionDecorator`, `reportUntypedClassDecorator`, `reportUntypedBaseClass`, `reportUntypedNamedTuple`, `reportMissingSuperCall` (none), `reportInvalidStubStatement`, `reportIncompleteStub`, `reportInvalidStringEscapeSequence` (warning), `reportUnsupportedDunderAll` (warning), `reportTypeCommentUsage`, `reportDeprecated`, `reportPropertyTypeMismatch`, `reportImportCycles`, `reportShadowedImports`, `reportImplicitOverride`, `reportUnusedCallResult`, `reportUninitializedInstanceVariable`, `reportCallInDefaultInitializer`, `reportImplicitStringConcatenation`, `reportUnnecessaryTypeIgnoreComment` none in all modes except by config; and in strict the `none` entries of the "unused/unknown/unnecessary" group become `error`.

### 5. COMMENT DIRECTIVES AND SUPPRESSION

File level: `# pyright: basic`, `# pyright: standard`, `# pyright: strict` select a mode for the file; `# pyright: reportFoo=false` (also `true`, `none`, `information`, `warning`, `error`, with or without quotes) overrides one rule; several directives separate with commas on one comment (`# pyright: strict, reportUnusedVariable=false`). Line level: `# type: ignore` suppresses all diagnostics on the line when `enableTypeIgnoreComments` is true (default), and on its own at the top of a file suppresses the whole file; `# pyright: ignore` suppresses all pyright diagnostics on the line, `# pyright: ignore[reportA, reportB]` only those rules. `# type: ignore[code]` bracket contents are not validated. `reportUnnecessaryTypeIgnoreComment` reports comments that suppressed nothing. A suppression comment applies to the line holding it, which for a multi-line expression is the line where the diagnostic range starts or ends. Directives are case sensitive.

### 6. COMMAND LINE OPTIONS AND EXIT CODES

`pyright [files...]` with: `--createstub IMPORT`, `--dependencies`, `--ignoreexternal`, `--level {error,warning}`, `--outputjson`, `--project/-p`, `--pythonplatform`, `--pythonpath`, `--pythonversion`, `--skipunannotated`, `--stats`, `--threads [n]`, `--typeshedpath/-t`, `--venvpath/-v`, `--verbose`, `--verifytypes PACKAGE`, `--version`, `--warnings` (count warnings in the exit code), `--watch/-w`, `-` (read a file from stdin). Exit codes: 0 no errors, 1 errors reported, 2 fatal error, 3 config file parse error, 4 illegal command line options. Warnings only give 0 unless `--warnings`.

### 7. CONFIGURATION KEYS

`pyrightconfig.json` or `[tool.pyright]`: `include`, `exclude`, `strict` (paths), `ignore`, `defineConstant`, `typeshedPath`, `stubPath` (default `typings`), `venvPath`, `venv`, `verboseOutput`, `extraPaths`, `pythonVersion`, `pythonPlatform`, `executionEnvironments` (`root`, `pythonVersion`, `pythonPlatform`, `extraPaths`, plus rule overrides), `typeCheckingMode`, `useLibraryCodeForTypes`, `strictListInference`, `strictDictionaryInference`, `strictSetInference`, `analyzeUnannotatedFunctions`, `strictParameterNoneValue`, `enableTypeIgnoreComments`, `enableReachabilityAnalysis`, `deprecateTypingAliases`, `disableBytesTypePromotions`, `enableExperimentalFeatures`, and every `report*` rule as a key.

### 8. LANGUAGE SERVER

`pyright-langserver --stdio` (also node IPC): `textDocument/didOpen|didChange|didClose`, `publishDiagnostics`, `hover`, `completion` and `completionItem/resolve`, `signatureHelp`, `definition`, `typeDefinition`, `declaration`, `references`, `documentSymbol`, `workspace/symbol`, `documentHighlight`, `rename`/`prepareRename`, `codeAction` (organize imports, add import), `callHierarchy`, `executeCommand` (`pyright.organizeimports`, `pyright.restartserver`, `pyright.createtypestub`), `workspace/didChangeConfiguration` (`python.analysis.*` settings), `didChangeWatchedFiles` for config and source changes. Cancellation tokens interrupt long evaluations at checkpoints.

### 9. EDGE CASES, PLATFORM, SECURITY

Circular imports are bound lazily; circular type dependencies in the evaluator use incomplete types and `isSpeculative` caches. Very large unions or deep call chains stop at `maxSubtypeCountForTypePrinter`, `maxReturnTypeInferenceStackSize` and code flow complexity limits (`maxCodeComplexity`) and report `codeTooComplexToAnalyze`. Python 2 style source is a syntax error. `sys.platform` and `sys.version_info` conditions are evaluated from settings and make branches unreachable (no diagnostics there). Windows paths are case normalised per `isFileSystemCaseSensitive`. Security: pyright never imports or runs analysed code; it runs the configured interpreter only to get `sys.path` (and in a trusted workspace). Config `extraPaths` resolve relative to the config file.

### 10. CONVERTED DESIGN IN VETRA

```vetra
$import: $sd::standard_type_checker;
$const: int64 ERR_STANDARD_CHECK_BAD_LEVEL <- 11607;
$fn:"standard_check_rule_level"(&[uint8] r, uint64 mode) -> uint64;     # 0 none 1 information 2 warning 3 error 4 unknown
$fn:"standard_check_comment_mode"(&[uint8] line, &uint64 mode) -> int64;
$fn:"standard_check_parse_level"(&[uint8] v, &uint64 level) -> int64;
$fn:"standard_check_ignore_covers"(&[uint8] line, &[uint8] rule, bool enable_type_ignore, &uint64 covered) -> int64;
$fn:"standard_check_exit_code"(uint64 errors, uint64 warnings, bool count_warnings, bool fatal, bool config_error, bool bad_args) -> int64;
$fn:"standard_check_check_source"(&[uint8] src, uint64 mode, &uint64 errors) -> int64;   # stub
```

The full design: flow nodes are `$struct: PyrightFlowNode { uint64 kind; uint64 prev_a; uint64 prev_b; uint64 ref_key; uint64 node; }` in a caller `Arr`, the narrowing walk is an explicit stack loop over node indexes with a cache `Arr` keyed by `(reference, node)`; types are tagged `{ category, a, b }` records referencing other ids. Band 11604 to 11611: `ERR_STANDARD_CHECK_UNKNOWN_RULE`, `_CONFIG_PARSE_FAILED`, `_BAD_COMMENT`, `_BAD_LEVEL`, `_SYNTAX_ERROR`, `_IMPORT_UNRESOLVED`, `_IO_FAILED`, `_NOT_IMPLEMENTED`.

### 11. REAL CODE

Source: `vetra/std/devtools/type_checker/` (`vpi.vtra`, `errors.vtra`, `rules.vtra`, `stubs.vtra`, `INTERFACES.md`, `GAPS.md`); tests `vetra/tests/stdlib/devtools_type_checker/`.

| Group | Status | Reason |
| :--- | :--- | :--- |
| modes, rule levels (subset), comment directives, level words, suppression comments, exit codes | built / subset | bytes and integers |
| check, project, config, import resolution, verifytypes, language server | stub | `ERR_STANDARD_CHECK_NOT_IMPLEMENTED`; needs trees, generics, JSON, files, protocol I/O |
| remaining rules, JSON output, watch, createstub, stats | out-of-scope | needs the evaluator, terminal |

### 12. EXPORT DECLARATIONS

```vetra
$export: { ERR_STANDARD_CHECK_UNKNOWN_RULE, ERR_STANDARD_CHECK_CONFIG_PARSE_FAILED, ERR_STANDARD_CHECK_BAD_COMMENT, ERR_STANDARD_CHECK_BAD_LEVEL,
    ERR_STANDARD_CHECK_SYNTAX_ERROR, ERR_STANDARD_CHECK_IMPORT_UNRESOLVED, ERR_STANDARD_CHECK_IO_FAILED, ERR_STANDARD_CHECK_NOT_IMPLEMENTED,
    STANDARD_CHECK_MODE_OFF, STANDARD_CHECK_MODE_BASIC, STANDARD_CHECK_MODE_STANDARD, STANDARD_CHECK_MODE_STRICT,
    STANDARD_CHECK_LEVEL_NONE, STANDARD_CHECK_LEVEL_INFORMATION, STANDARD_CHECK_LEVEL_WARNING, STANDARD_CHECK_LEVEL_ERROR,
    standard_check_rule_level, standard_check_parse_level, standard_check_comment_mode, standard_check_ignore_scan, standard_check_ignore_covers, standard_check_exit_code,
    standard_check_check_source, standard_check_check_project, standard_check_load_config, standard_check_resolve_import, standard_check_verify_types, standard_check_language_server_run };
```

---

## PART 4: STRICT CHECK (module part `strict_check`, converted from basedpyright)

- **NOTE**: This specification defines **`$std::devtools::type_checker`**, the converted design of basedpyright (a fork of Microsoft pyright with stricter defaults, extra rules, a baseline file and `recommended`/`all` modes). It is a member module of the `std-devtools` package family.
- **NOTE**: The tool is a command line program and a language server; its "public surface" here is the commands, options, configuration keys, modes, ignore comments and diagnostic model.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`snake_case` names, `$import`/`$export`, `vpi.vtra` package facade). Traditional dunder syntax is forbidden.
- **NOTE (execution model)**: Checking one file is `COMPUTE` (pure over the source text and the resolved stubs). Import resolution, the baseline file, watch mode and the language server are `IO`.

#### Table of contents

1. Purpose and position
2. Architecture (tokenizer, parser, binder, checker, evaluator)
3. Modes and rule severities
4. Command line interface
5. Configuration keys
6. Ignore comments and inline configuration
7. Baseline file
8. Language server
9. Edge cases, platform and security notes
10. Converted design in Vetra
11. Real code
12. Export declarations

---

### 1. PURPOSE AND POSITION

basedpyright checks Python source against type annotations without running it. It adds to pyright: the modes `recommended` and `all`, rules such as `reportAny`, `reportUnreachable`, `reportImplicitOverride`, `reportUnusedCallResult`, `reportUnannotatedClassAttribute`, `reportIgnoreCommentWithoutRule`, a baseline of accepted errors, `failOnWarnings`, and inline `# basedpyright: ignore`. Within the devtools family it sits beside `mypy` (a different inference model), `ruff` (syntax level lints) and `pylint`.

### 2. ARCHITECTURE

The pipeline per source file, as in the public source tree (`packages/pyright-internal/src/analyzer`, `parser`):

| Stage | Source module | Work |
| :--- | :--- | :--- |
| Tokenizer | `parser/tokenizer.ts` | indentation tokens, string prefixes, f-string segments, type-ignore comment capture (`# type: ignore`, `# pyright: ignore[...]`) |
| Parser | `parser/parser.ts` | recursive descent producing a node tree with parse errors in place |
| Binder | `analyzer/binder.ts` | scopes, symbol tables, code flow graph (assignment, branch, loop, call nodes), `__all__` |
| Checker | `analyzer/checker.ts` | walks the tree, requests types, reports rules |
| Type evaluator | `analyzer/typeEvaluator.ts` | lazy, cached expression types, narrowing over the code flow graph, constraint solving for generics, protocol and overload matching |
| Program | `analyzer/program.ts`, `sourceFile.ts` | file graph, dirty tracking, import resolution (`importResolver.ts`), typeshed stubs |
| Service | `analyzer/service.ts` | configuration, file watching, background analysis |

Type model: `Unknown` (implicit Any, reported by strict rules), `Any` (explicit), classes with type arguments, functions with parameter lists, modules, `Never`, `TypeVar` (with ParamSpec and TypeVarTuple), unions. Narrowing forms: `is None`, `isinstance`, `in`, literal comparison, `TypeGuard`/`TypeIs`, truthiness, discriminated unions by field, `callable`.

### 3. MODES AND RULE SEVERITIES

`typeCheckingMode` (config key, `--level` selects the minimum severity to print): `off`, `basic`, `standard` (default of pyright 1.1.339 and later), `strict`, `recommended` (basedpyright default: almost all rules, warnings for stylistic ones), `all` (every rule as error).

Severity values: `none` (false), `information`, `warning`, `error` (true). Subset table implemented in real code:

| Rule | off | basic | standard | strict | recommended | all |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `reportMissingImports` | none | error | error | error | error | error |
| `reportOptionalMemberAccess` | none | error | error | error | error | error |
| `reportUnusedImport` | none | none | none | error | warning | error |
| `reportAny` | none | none | none | none | warning | error |
| `reportUnusedCallResult` | none | none | none | none | warning | error |
| `reportImplicitOverride` | none | none | none | none | warning | error |

Other rule families (each is one config key named `report<Name>`): imports (`reportMissingModuleSource`, `reportImportCycles`, `reportWildcardImportFromLibrary`), attributes (`reportAttributeAccessIssue`, `reportPrivateUsage`, `reportPrivateImportUsage`), calls (`reportCallIssue`, `reportArgumentType`, `reportRedeclaration`), types (`reportGeneralTypeIssues`, `reportAssignmentType`, `reportReturnType`, `reportIndexIssue`, `reportOperatorIssue`, `reportInvalidTypeForm`, `reportAbstractUsage`), optional handling (`reportOptionalSubscript`, `reportOptionalCall`, `reportOptionalIterable`, `reportOptionalContextManager`, `reportOptionalOperand`), unknown propagation (`reportUnknownParameterType`, `reportUnknownArgumentType`, `reportUnknownVariableType`, `reportUnknownMemberType`, `reportMissingParameterType`, `reportMissingTypeArgument`), hygiene (`reportUnusedClass`, `reportUnusedFunction`, `reportUnusedVariable`, `reportUnusedExpression`, `reportUnnecessaryIsInstance`, `reportUnnecessaryCast`, `reportUnnecessaryComparison`, `reportUnnecessaryContains`, `reportUntypedFunctionDecorator`, `reportDeprecated`, `reportMatchNotExhaustive`, `reportUnusedCoroutine`, `reportUnsupportedDunderAll`, `reportSelfClsParameterName`, `reportConstantRedefinition`, `reportInconsistentConstructor`, `reportOverlappingOverload`, `reportPossiblyUnbound`, `reportTypedDictNotRequiredAccess`, `reportUnhashable`), and the based additions listed in section 5.

### 4. COMMAND LINE INTERFACE

Commands: `basedpyright [options] [files...]` and `basedpyright-langserver --stdio`.

| Option | Meaning |
| :--- | :--- |
| `--version`, `-h/--help` | print version, usage |
| `-p/--project <file or dir>` | configuration file (`pyrightconfig.json` or `pyproject.toml` `[tool.basedpyright]`) |
| `--pythonpath <exe>`, `--pythonplatform <Darwin\|Linux\|Windows\|All>`, `--pythonversion <3.x>` | environment overrides |
| `-t/--typeshedpath <dir>`, `-v/--venvpath <dir>` | stubs and virtual environments |
| `-w/--watch` | re-check on change |
| `--outputjson` | machine output: `{version, time, generalDiagnostics[], summary{filesAnalyzed,errorCount,warningCount,informationCount,timeInSec}}` |
| `--level <error\|warning\|information>` | minimum printed severity |
| `--stats`, `--verbose`, `--dependencies`, `--threads [n]` | diagnostics about the run, parallelism |
| `--verifytypes <pkg>`, `--ignoreexternal`, `--lib`, `--createstub <pkg>`, `--skipunannotated` | library type completeness, stub creation |
| `--warnings` | warnings also cause exit status 1 (basedpyright `failOnWarnings`) |
| `--writebaseline`, `--baselinefile <path>` | write or select the baseline |

Exit status: 0 no errors, 1 errors, 2 fatal config error, 3 config file parse error, 4 illegal arguments.

### 5. CONFIGURATION KEYS

Environment keys: `include`, `exclude`, `ignore`, `strict` (glob list forcing strict), `defineConstant`, `typeshedPath`, `stubPath`, `venvPath`, `venv`, `verboseOutput`, `extraPaths`, `pythonVersion`, `pythonPlatform`, `executionEnvironments` (list with `root` and per-root overrides). Analysis keys: `typeCheckingMode`, `useLibraryCodeForTypes`, `analyzeUnannotatedFunctions`, `strictListInference`, `strictDictionaryInference`, `strictSetInference`, `strictParameterNoneValue`, `enableTypeIgnoreComments`, `enableReachabilityAnalysis`, `deprecateTypingAliases`, `disableBytesTypePromotions`, `enableExperimentalFeatures`. Based keys: `baselineFile`, `failOnWarnings`, `reportAny`, `reportExplicitAny`, `reportUnreachable`, `reportUnusedCallResult`, `reportUnusedParameter`, `reportImplicitOverride`, `reportImplicitStringConcatenation`, `reportUnannotatedClassAttribute`, `reportIgnoreCommentWithoutRule`, `reportUnnecessaryTypeIgnoreComment`, `reportPrivateLocalImportUsage`, `reportImplicitRelativeImport`, `reportInvalidCast`, `reportUnsafeMultipleInheritance`, `reportMissingSuperCall`, `reportShadowedImports`, `reportUninitializedInstanceVariable`, `reportCallInDefaultInitializer`, `reportImportCycles`.

### 6. IGNORE COMMENTS AND INLINE CONFIGURATION

| Form | Effect |
| :--- | :--- |
| `# type: ignore` | suppress all diagnostics of the line (when `enableTypeIgnoreComments`); first line of file suppresses the whole file |
| `# pyright: ignore` | blanket line suppression |
| `# pyright: ignore[ruleA, ruleB]` | only the listed rules; an unlisted rule still reports |
| `# basedpyright: ignore[...]` | same, based spelling; `reportIgnoreCommentWithoutRule` flags the blanket form |
| `# pyright: basic`, `# pyright: strict`, `# pyright: standard` | file level mode |
| `# pyright: reportFoo=false`, `=warning`, `=true` | file level rule override |

The scanner is a pure function: find the comment marker in the physical line, then an optional bracketed, comma separated rule list. An unterminated `[` is an error (`ERR_STRICT_CHECK_BAD_IGNORE`).

### 7. BASELINE FILE

`.basedpyright/baseline.json` stores accepted diagnostics per file as `{code, range, ...}` keyed by relative path, written by `--writebaseline`; on a run each stored entry hides one equal diagnostic; entries that no longer match are reported only with `--writebaseline` pruning. The match key is rule name plus a position-independent text hash so shifts do not re-expose old errors.

### 8. LANGUAGE SERVER

`basedpyright-langserver --stdio` speaks LSP 3.17 JSON-RPC over `Content-Length` framed stdio: initialize, `textDocument/didOpen|didChange|didClose`, `publishDiagnostics`, hover, completion, signatureHelp, definition, declaration, typeDefinition, references, documentSymbol, workspace/symbol, rename, prepareRename, codeAction (quick fixes, "ignore rule"), semanticTokens, inlayHint, callHierarchy, `workspace/didChangeConfiguration` for the `basedpyright.analysis.*` settings. It is the engine behind Pylance-like features.

### 9. EDGE CASES, PLATFORM AND SECURITY

- Analysis is lazy and cyclic; circular type alias and class base cycles are broken by "partially evaluated" markers.
- `Unknown` is contagious; strict rules exist to stop it spreading.
- Platform: `pythonPlatform` changes `sys.platform` narrowing; paths are case-insensitive on Windows and macOS defaults.
- Security: the checker never imports checked code, but `venv` discovery runs the Python interpreter (`pythonPath`) to query `sys.path`; a hostile workspace could point it at a hostile executable. Config files are data; `executionEnvironments.extraPaths` can widen import resolution.

### 10. CONVERTED DESIGN IN VETRA

```vetra
$import: $sd::strict_type_checker;
# status int64 (0 success, else ERR_STRICT_CHECK_*), out parameters, snake_case
$fn:"strict_check_mode_parse"(&[uint8] name, &uint64 mode) -> int64;
$fn:"strict_check_rule_find"(&[uint8] name, &uint64 rule) -> int64;
$fn:"strict_check_rule_severity"(uint64 mode, uint64 rule) -> uint64;
$fn:"strict_check_ignore_scan"(&[uint8] line, &uint64 kind, &uint64 nrules) -> int64;
$fn:"strict_check_check_source"(&[uint8] src, &uint64 error_count) -> int64;
```

Final design of the diagnostic model: `$struct: BprDiagnostic { uint64 rule; uint64 severity; uint64 start_line; uint64 start_col; uint64 end_line; uint64 end_col; uint64 message_id; }`, the checker returns the count through an out parameter and fills a caller supplied `&[BprDiagnostic]` buffer (no allocation). The baseline is a sorted array of `(file_id, rule, text_hash)` triples; matching is a merge walk.

Error band 11612 to 11619: `ERR_STRICT_CHECK_UNKNOWN_MODE`, `_UNKNOWN_RULE`, `_BAD_IGNORE`, `_SPAN_INVALID`, `_CONFIG_PARSE_FAILED`, `_LSP_FAILED`, `_PROJECT_LOAD_FAILED`, `_NOT_IMPLEMENTED`.

### 11. REAL CODE

Source: `vetra/std/devtools/type_checker/` (`vpi.vtra`, `errors.vtra`, `modes.vtra`, `stubs.vtra`, `INTERFACES.md`, `GAPS.md`); tests `vetra/tests/stdlib/devtools_type_checker/`.

| Group | Status | Reason |
| :--- | :--- | :--- |
| mode names, six rule severity table | built / subset | pure integers |
| ignore comment scanner | built | byte slices |
| checker, evaluator, baseline, config, LSP | stub | strings as values, files, generics, I/O |
| rule families, typeshed, import resolution | out-of-scope | full type system |

### 12. EXPORT DECLARATIONS

```vetra
$export: { strict_check_eq, strict_check_find, strict_check_mode_parse, strict_check_rule_find, strict_check_rule_severity, strict_check_ignore_scan,
    strict_check_check_project, strict_check_check_source, strict_check_serve_language_server, strict_check_write_baseline, strict_check_load_config,
    STRICT_CHECK_MODE_OFF, STRICT_CHECK_MODE_BASIC, STRICT_CHECK_MODE_STANDARD, STRICT_CHECK_MODE_STRICT, STRICT_CHECK_MODE_RECOMMENDED, STRICT_CHECK_MODE_ALL,
    STRICT_CHECK_SEV_NONE, STRICT_CHECK_SEV_INFO, STRICT_CHECK_SEV_WARNING, STRICT_CHECK_SEV_ERROR, STRICT_CHECK_RULE_COUNT };
```

---

## PART 5: LEGACY CHECK (module part `legacy_check`, converted from mypy)

- **NOTE**: This specification defines **`$std::devtools::type_checker`**, the converted design of mypy, the reference static type checker for Python (PEP 484 and successors).
- **NOTE**: mypy is a command line tool (`mypy`, `dmypy`, `stubgen`, `stubtest`) and a library (`mypy.api`, plugin API); the public surface documented here is its commands, flags, configuration, error codes, ignore comments and report format.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`snake_case` names, `$import`/`$export`, `vpi.vtra` facade, status `int64` with registered `ERR_` codes).
- **NOTE (execution model)**: Checking is `COMPUTE` over source plus stubs; cache, daemon and file access are `IO`.

#### Table of contents

1. Purpose
2. Architecture and pipeline
3. Type system model
4. Error codes and ignore comments
5. Command line flags
6. Configuration files
7. Daemon, stubgen, stubtest
8. Output formats and exit status
9. Edge cases, platform, security
10. Converted design in Vetra
11. Real code
12. Export declarations

---

### 1. PURPOSE

mypy verifies annotations by whole-program analysis. Unlike pyright it infers variable types from the first assignment, uses join for conditional expressions and has an incremental cache and a fine-grained daemon. In the devtools family it is the "inference" counterpart of `basedpyright`.

### 2. ARCHITECTURE AND PIPELINE

Source modules (`mypy/`): `build.py` (build manager, dependency graph, SCC processing, cache), `parse.py` (uses the CPython `ast` module, converted by `fastparse.py` into mypy's own node classes in `nodes.py`), `semanal.py` (semantic analysis in several passes: names, classes, imports, type aliases, `semanal_main.py` iterates to a fixed point over strongly connected components), `checker.py` (`TypeChecker`), `checkexpr.py` (expression types, call checking, overloads), `subtypes.py` (`is_subtype`, `is_proper_subtype`), `meet.py`/`join.py`, `constraints.py` + `solve.py` (generic inference), `typeops.py`, `expandtype.py`, `types.py` (`Type` classes: `AnyType`, `NoneType`, `Instance`, `CallableType`, `Overloaded`, `TupleType`, `TypedDictType`, `UnionType`, `TypeVarType`, `ParamSpecType`, `TypeVarTupleType`, `LiteralType`, `TypeType`, `UnboundType`, `PartialType`, `UninhabitedType`), `errors.py` (collection, ordering, ignore handling), `report.py` (html, xml, txt reports), `plugin.py` and `plugins/` (dataclasses, attrs, ctypes, enums, functools, `default.py`), `stubgen.py`, `stubtest.py`, `dmypy_server.py`, `server/` (fine-grained update: `astdiff.py`, `deps.py`, `update.py`).

Per module the passes are: parse, semantic analysis (all modules of an SCC), type check. The cache stores per module `.meta.json` (mtime, size, hash, dependencies, interface hash) and `.data.json` (serialized symbol table). A module is reprocessed when its source hash or a dependency interface hash changes.

### 3. TYPE SYSTEM MODEL

Core relations: `is_subtype(left, right)` is structural for protocols and nominal otherwise, handles `Any` as compatible both ways, variance of type arguments, callable contravariance, `Literal`, `TypedDict` (required and not-required keys), tuples (fixed and variadic), `Type[C]`, and overload items. `join(a, b)` finds the least upper bound (used for `x if c else y`, list literals, branch merging); `meet` the greatest lower bound (used for narrowing `isinstance`). Generic call inference builds constraints `T :> A` or `T <: B` and solves per TypeVar. Partial types allow `x = []` then `x.append(1)`. Narrowing: `is None`, `isinstance`, `issubclass`, `callable`, `in`, `==` with literals, `TypeGuard`/`TypeIs`, `match` patterns, walrus, `assert`.

### 4. ERROR CODES AND IGNORE COMMENTS

Each error carries a code (shown with `--show-error-codes`, default since 0.990 as `[code]`). Subset table of the real code: `arg-type`, `assignment`, `attr-defined`, `call-arg`, `return-value`, `name-defined`, `import`, `misc`, `override`, `union-attr`, `no-untyped-def`, `unused-ignore`. Further codes (not tabled): `index`, `operator`, `valid-type`, `type-arg`, `var-annotated`, `abstract`, `call-overload`, `dict-item`, `list-item`, `has-type`, `no-redef`, `str-format`, `type-var`, `typeddict-item`, `truthy-bool`, `redundant-expr`, `possibly-undefined`, `no-any-return`, `no-any-unimported`, `unreachable`, `exit-return`, `name-match`, `syntax`, `empty-body`, `import-untyped`, `import-not-found`, `annotation-unchecked`, `prop-decorator`, `ignore-without-code`, `explicit-override`, `mutable-override`, `unimported-reveal`, `top-level-await`, `await-not-async`, `comparison-overlap`, `overload-overlap`, `overload-cannot-match`, `safe-super`, `used-before-def`, `literal-required`, `assert-type`, `unused-coroutine`, `unused-awaitable`, `func-returns-value`, `no-untyped-call`.

Comments: `# type: ignore` (all errors of the line, or of the file when it stands alone before code), `# type: ignore[code1, code2]` (only those; whitespace trimmed; an unlisted code still reports), `# mypy: flag` / `# mypy: disallow-untyped-defs` (file level inline config), `warn_unused_ignores` turns an unneeded ignore into `unused-ignore`, `--enable-error-code ignore-without-code` flags blanket ignores.

### 5. COMMAND LINE FLAGS

Selection: `-m/--module`, `-p/--package`, `-c/--command`, `--exclude`, `--namespace-packages`, `--explicit-package-bases`. Imports: `--ignore-missing-imports`, `--follow-imports {normal,silent,skip,error}`, `--python-executable`, `--no-site-packages`, `--no-silence-site-packages`. Environment: `--python-version`, `--platform`, `--always-true`, `--always-false`. Strictness: `--strict` (bundle of `--warn-unused-configs`, `--disallow-any-generics`, `--disallow-subclassing-any`, `--disallow-untyped-calls`, `--disallow-untyped-defs`, `--disallow-incomplete-defs`, `--check-untyped-defs`, `--disallow-untyped-decorators`, `--warn-redundant-casts`, `--warn-unused-ignores`, `--warn-return-any`, `--no-implicit-reexport`, `--strict-equality`, `--extra-checks`), `--no-implicit-optional`, `--strict-optional/--no-strict-optional`, `--disallow-any-unimported|expr|decorated|explicit`, `--warn-no-return`, `--warn-unreachable`, `--local-partial-types`, `--allow-redefinition`, `--no-warn-no-return`, `--enable-error-code`, `--disable-error-code`. Output: `--show-error-codes`, `--hide-error-codes`, `--show-column-numbers`, `--show-error-end`, `--pretty`, `--no-color-output`, `--no-error-summary`, `--show-absolute-path`, `-v`, `--tb`, `--junit-xml`, `--html-report`, `--linecount-report`, `--any-exprs-report`, `--txt-report`, `--xml-report`, `--cobertura-xml-report`. Cache: `--cache-dir`, `--sqlite-cache`, `--incremental/--no-incremental`, `--skip-version-check`, `--skip-cache-mtime-checks`, `--cache-fine-grained`. Other: `--config-file`, `--version`, `--install-types`, `--non-interactive`, `--custom-typeshed-dir`, `--bazel`, `--shadow-file`, `--fast-exit`.

### 6. CONFIGURATION FILES

Lookup order: `--config-file`, `mypy.ini`, `.mypy.ini`, `pyproject.toml` (`[tool.mypy]`), `setup.cfg` (`[mypy]`), then the user file `$XDG_CONFIG_HOME/mypy/config` and `~/.mypy.ini`. Global section keys equal the flags in snake case (`disallow_untyped_defs = True`). Per module sections `[mypy-pkg.*]` (glob suffix `.*` matches the package and submodules; more specific sections win) override per-module flags; `[mypy-*.tests]` style patterns, `follow_imports`, `ignore_errors`, `ignore_missing_imports`, and `plugins = pkg.module` are accepted. Values: booleans, comma lists, `files` globs, regexes for `exclude`.

### 7. DAEMON, STUBGEN, STUBTEST

`dmypy start|restart|stop|status|check|run|recheck|suggest|inspect|kill|daemon`; it keeps the fine-grained dependency graph (`name -> triggers`) in memory behind a Unix socket (named pipe on Windows) and rechecks only the affected targets; `--status-file`, `--timeout`, `-- flags`. `stubgen` writes `.pyi` skeletons from source (AST based) or runtime introspection (`--inspect-mode`), options `-m -p -o --include-private --export-less --no-import --parse-only`. `stubtest` compares stubs to the runtime module (imports it; never run on untrusted packages).

### 8. OUTPUT FORMATS AND EXIT STATUS

Line format: `path:line[:col]: error|warning|note: message  [code]`; the final line is `Found N errors in M files (checked K source files)` or `Success: no issues found in K source files`. `--pretty` adds the source line and a caret. Exit status: 0 no errors, 1 errors reported, 2 crash or usage error (also `--fast-exit`). Notes follow their error and carry no code.

### 9. EDGE CASES, PLATFORM, SECURITY

- The first colon splits the path, so a Windows drive letter `C:\x.py:3: error:` confuses naive parsers (mypy prints absolute paths only with `--show-absolute-path`; the real parser resolves the drive).
- `# type: ignore` inside multi-line statements applies to the line where the error is reported (the first line of an expression since 0.9xx; with `--show-error-end` the end line).
- Plugins and `--python-executable` run code: only check trusted repositories.
- The cache directory `.mypy_cache` is not safe to share between mypy versions (the meta file records the version).

### 10. CONVERTED DESIGN IN VETRA

```vetra
$import: $sd::legacy_type_checker;
$fn:"legacy_check_code_find"(&[uint8] name, &uint64 idx) -> int64;
$fn:"legacy_check_ignore_covers"(&[uint8] line, &[uint8] code, &uint64 covered) -> int64;
$fn:"legacy_check_parse_report_line"(&[uint8] line, &uint64 lineno, &uint64 sev) -> int64;
$fn:"legacy_check_exit_code"(uint64 errors, bool crashed) -> int64;
```

The full design keeps type terms as an arena array of records `$struct: MypyType { uint64 kind; uint64 a; uint64 b; uint64 n; }` indexed by id (kind: any, none, instance, callable, tuple, union, typevar, literal, never), so `is_subtype`, `join` and `meet` are loops over ids with memo tables as fixed arrays; the cache is a sorted array of module records. Band 11620 to 11627: `ERR_LEGACY_CHECK_BAD_IGNORE`, `_UNKNOWN_CODE`, `_BAD_REPORT_LINE`, `_CONFIG_PARSE_FAILED`, `_DAEMON_FAILED`, `_INTERNAL_ERROR`, `_MODULE_NOT_FOUND`, `_NOT_IMPLEMENTED`.

### 11. REAL CODE

Source: `vetra/std/devtools/type_checker/` (`vpi.vtra`, `errors.vtra`, `report.vtra`, `stubs.vtra`, `INTERFACES.md`, `GAPS.md`); tests `vetra/tests/stdlib/devtools_type_checker/`.

| Group | Status | Reason |
| :--- | :--- | :--- |
| twelve error codes, ignore coverage, report line, exit status | built / subset | byte slices and integers |
| checker, semantic analysis, daemon, stubgen, config | stub | generics, files, sockets, strings as values |
| remaining codes, plugins, cache, stubtest | out-of-scope | needs the full checker or runtime import |

### 12. EXPORT DECLARATIONS

```vetra
$export: { legacy_check_eq, legacy_check_starts, legacy_check_find, legacy_check_code_find, legacy_check_ignore_covers, legacy_check_parse_report_line, legacy_check_exit_code,
    legacy_check_check_source, legacy_check_check_project, legacy_check_daemon_start, legacy_check_daemon_check, legacy_check_stub_generation, legacy_check_load_config,
    LEGACY_CHECK_SEV_NOTE, LEGACY_CHECK_SEV_WARNING, LEGACY_CHECK_SEV_ERROR, LEGACY_CHECK_CODE_COUNT, LEGACY_CHECK_EXIT_OK, LEGACY_CHECK_EXIT_ERRORS, LEGACY_CHECK_EXIT_CRASH };
```
