# STANDARD DEVTOOLS CODE QUALITY LIBRARY ($std::devtools::code_quality)

- **NOTE**: This specification defines **`$std::devtools::code_quality`**, the member module of the [`std-devtools`](std-devtools-library.md) package that groups every function of one area under function based names. It replaces the former stand alone modules listed below; each former module is one **part** of this module with the identifier prefix of its part.
- **NOTE**: Registered in **`$default`** via `at $env:$path::$default <- "std.devtools.code_quality" get .`. One facade `vetra/std/devtools/code_quality/vpi.vtra` exports every function of every part; names, status checklists and small known answer tests are kept per part (`code_quality/GAPS.md`, `code_quality/INTERFACES.md`, `tests/stdlib/devtools_code_quality`).
- **NOTE**: Reference tools (brand names) appear only in this prose and in the mapping tables; every module, file, function, constant and test name is function based.

## Parts of this module

| Part | Function | Identifier prefix | Reference tool converted | Former module |
| :--- | :--- | :--- | :--- | :--- |
| `fast_lint` | fast linter and formatter | `fast_lint_` | ruff | `fast_linter` |
| `style_lint` | style linter | `style_lint_` | flake8 | `style_linter` |
| `semantic_lint` | semantic linter | `semantic_lint_` | pylint | `semantic_linter` |
| `security_lint` | security linter | `security_lint_` | bandit | `security_linter` |
| `code_format` | code formatter | `code_format_` | black | `code_formatter` |
| `identifier_spell` | identifier spell checker | `identifier_spell_` | typos | `identifier_spellchecker` |
| `word_spell` | word spell checker | `word_spell_` | codespell | `word_spellchecker` |
| `complexity_gate` | complexity threshold gate | `complexity_gate_` | xenon | `complexity_gate` |
| `complexity_metric` | complexity metrics | `complexity_metric_` | radon | `complexity_metrics` |
| `import_boundary` | import boundary checker | `import_boundary_` | import-linter | `import_boundary_checker` |
| `dead_prune` | dead code scanner | `dead_prune_` | skylos | `dead_code_pruner` |
| `dead_remove` | dead code remover | `dead_remove_` | deadcode | `dead_code_remover` |
| `unused_find` | unused code finder | `unused_find_` | vulture | `unused_code_finder` |
| `dependency_check` | dependency checker | `dependency_check_` | deptry | `dependency_checker` |

---

## PART 1: FAST LINT (module part `fast_lint`, converted from ruff)

- **NOTE**: This specification defines **`$std::devtools::code_quality`**, the converted design of ruff (Astral), the Rust Python linter, import sorter and code formatter that replaces flake8, isort, pydocstyle, pyupgrade and black. Black is covered by [`std-devtools-code-quality-library`](std-devtools-code-quality-library.md).
- **NOTE**: ruff is a command line tool with no stable Python API; the public surface is the subcommands, options, rule selectors, configuration keys, `noqa` forms and the language server.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`snake_case`, `$import`/`$export`, `vpi.vtra` facade, status `int64` with registered `ERR_` codes, out parameters).
- **NOTE (execution model)**: Parsing, rule checks, fix application and formatting are pure `COMPUTE` over one file; discovery, cache, config reading and the server are `IO`.

#### Table of contents

1. Purpose and architecture
2. Pipeline of `ruff check`
3. Rule families and codes
4. Selection: select, ignore, per-file-ignores
5. noqa comments and suppression
6. Subcommands and command line options
7. Configuration keys
8. Fixes, formatter, import sorting
9. Language server and caching
10. Edge cases, platform, security
11. Converted design in Vetra
12. Real code
13. Export declarations

---

### 1. PURPOSE AND ARCHITECTURE

The ruff workspace (`crates/`) is layered: `ruff_python_parser` (hand written lexer and recursive descent parser producing the `ruff_python_ast` tree with `TextRange` offsets, error recovery, and a tokens vector), `ruff_python_trivia` (comments, whitespace, `Cursor`), `ruff_python_semantic` (`SemanticModel`: scopes, bindings, references, `BindingKind`, name resolution, typing module detection), `ruff_python_stdlib` (builtins and standard module lists per version), `ruff_linter` (`checkers/{ast,tokens,physical_lines,logical_lines,imports,noqa,filesystem}`, `rules/<linter>/`, `registry.rs` `Rule`, `Linter`, `RuleCodePrefix`, `fix/`, `settings/`, `noqa.rs`, `message`), `ruff_diagnostics` (`Diagnostic`, `Fix`, `Edit`, `Applicability` of safe, unsafe, display-only), `ruff_formatter` (generic IR `Format`, `Document`, `Printer`, `group`, `indent`, `soft_line_break`) with `ruff_python_formatter` on top, `ruff_workspace` (`pyproject.rs`, `configuration.rs`, `options.rs`, discovery), `ruff_cache`, `ruff_server` (LSP), `ruff_python_import_conventions`, and `ruff` (the CLI crate with `args.rs`, `commands/`, `cache.rs`, `printer.rs`, `diagnostics.rs`).

### 2. PIPELINE OF `ruff check`

1. Parse arguments (`clap`), resolve the configuration per directory (hierarchical `pyproject.toml`, `ruff.toml`, `.ruff.toml`; the closest file wins unless `extend` is set).
2. Discover Python files (`ignore` crate walker, `exclude`, `extend-exclude`, `force-exclude`, `.gitignore` when `respect-gitignore`), in parallel (`rayon`).
3. For each file: check the cache (key from content, settings hash, version); read the source; parse; build the `SemanticModel` while traversing the AST once, firing the AST rules at each node (`checkers::ast::check_ast`) and deferring function bodies, type annotations and string annotations (deferred visits).
4. Run token rules, physical line rules (E501, W291 ...), logical line rules, import rules (isort over blocks), filesystem rules (`INP001`, `A005`), `noqa` rule (`RUF100` for unused `noqa`).
5. Filter diagnostics by the enabled rule set (`RuleTable`), then by `noqa` directives and `per-file-ignores`.
6. If fixes are enabled, apply non-overlapping fixes in rule order, re-lint up to 100 passes until stable (`fix::fix_file`), then write the file.
7. Print through the `Printer` in the chosen `--output-format`; exit status 0, 1 or 2.

### 3. RULE FAMILIES AND CODES

A rule code is 1 to 3 uppercase letters (the linter prefix) followed by three digits (a few linters use four, for example `PLR0912`). Linter prefixes include: `F` pyflakes, `E`/`W` pycodestyle (errors, warnings), `C90` mccabe, `I` isort, `N` pep8-naming, `D` pydocstyle, `UP` pyupgrade, `YTT` flake8-2020, `ANN` annotations, `ASYNC`, `S` bandit, `BLE` blind-except, `FBT` boolean-trap, `B` bugbear, `A` builtins, `COM` commas, `CPY` copyright, `C4` comprehensions, `DTZ` datetimez, `T10` debugger, `DJ` django, `EM` errmsg, `EXE`, `FA` future-annotations, `ISC` implicit-str-concat, `ICN` import-conventions, `LOG`, `G` logging-format, `INP`, `PIE`, `T20` print, `PYI`, `PT` pytest-style, `Q` quotes, `RSE`, `RET`, `SLF`, `SIM`, `SLOT`, `TID`, `TC` type-checking, `INT`, `ARG`, `PTH` use-pathlib, `TD`/`FIX` todos, `ERA` eradicate, `PD` pandas-vet, `PGH`, `PL` pylint (`PLC`, `PLE`, `PLR`, `PLW`), `TRY`, `FLY`, `NPY`, `FAST` fastapi, `AIR` airflow, `PERF`, `FURB`, `DOC`, `RUF`. Each rule has a name (`unused-import`), a code (`F401`), a default state (stable, preview, deprecated, removed), a fix availability, and an explanation (`ruff rule F401`).

### 4. SELECTION

`select` (default `["E4", "E7", "E9", "F"]`), `extend-select`, `ignore`, `extend-ignore`, `fixable`, `unfixable`, `extend-fixable`, `per-file-ignores`, `extend-per-file-ignores`. A selector is `ALL`, a linter prefix (`E`), or any code prefix (`E50`, `E501`). Resolution (`RuleSelector` specificity): when a code matches selectors in more than one list, the most specific selector wins (`ALL` below a linter prefix below a longer prefix); with equal specificity `ignore` beats `select`. The same specificity rule decides `fixable` against `unfixable`. Selectors in `per-file-ignores` are glob-keyed (`"tests/**" = ["S101"]`) and match the path relative to the project root.

### 5. NOQA COMMENTS AND SUPPRESSION

Line level: `# noqa` (blanket) and `# noqa: E501, F401` (comma, space or both separated, the keyword case insensitive, a space after `#` optional). Matching is by EXACT rule code (a prefix like `E5` is not accepted in `noqa`, unlike flake8; ruff reports `RUF102` invalid rule code). The directive applies to the physical line it is on; for a multi-line string it must be on the last line, for a multi-line statement on the line of the violation. File level: `# ruff: noqa` or `# ruff: noqa: F401` on its own line (the flake8 form `# flake8: noqa` is also honoured). Isort: `# isort: skip_file`, `# isort: off`/`on`, `# isort: skip`, `# isort: split`. `RUF100` flags unused directives (and with `--add-noqa` the CLI inserts directives for all current violations). Formatter: `# fmt: off`, `# fmt: on`, `# fmt: skip`.

### 6. SUBCOMMANDS AND OPTIONS

Subcommands: `check`, `format`, `rule`, `config`, `linter`, `clean`, `server`, `analyze graph`, `version`, `help`, `generate-shell-completion`. Global: `--config`, `--isolated`, `--verbose/-v`, `--quiet/-q`, `--silent/-s`, `--color`, `--no-cache`, `--cache-dir`, `--preview/--no-preview`, `--target-version`, `--line-length`, `--respect-gitignore`, `--exclude`, `--extend-exclude`, `--force-exclude`, `--stdin-filename`, `--exit-zero`, `--exit-non-zero-on-fix`. Check: `--select`, `--ignore`, `--extend-select`, `--per-file-ignores`, `--fix`, `--unsafe-fixes`, `--show-fixes`, `--fix-only`, `--diff`, `--add-noqa`, `--ignore-noqa`, `--output-format {concise,full,json,json-lines,junit,grouped,github,gitlab,pylint,rdjson,azure,sarif}`, `--output-file`, `--statistics`, `--watch/-w`, `--show-settings`, `--show-files`, `--preview`, `--extension`, `--fixable`, `--unfixable`, `--statistics`. Format: `--check`, `--diff`, `--line-length`, `--range`, `--stdin-filename`. Exit status of `check`: 0 no violations (or `--exit-zero`), 1 violations remain, 2 abnormal termination (invalid config, IO error, internal error).

### 7. CONFIGURATION KEYS

Top level: `extend`, `exclude`, `extend-exclude`, `force-exclude`, `include`, `extend-include`, `respect-gitignore`, `line-length` (88), `indent-width` (4), `tab-size`, `target-version` (`py37` to `py314`), `required-version`, `src`, `namespace-packages`, `builtins`, `cache-dir`, `fix`, `unsafe-fixes`, `fix-only`, `show-fixes`, `output-format`, `preview`, `extension`. `[lint]`: `select`, `ignore`, `extend-select`, `extend-ignore`, `fixable`, `unfixable`, `per-file-ignores`, `exclude`, `dummy-variable-rgx`, `external`, `logger-objects`, `task-tags`, `typing-modules`, `allowed-confusables`, `explicit-preview-rules`, and one sub table per linter (`lint.isort`, `lint.pydocstyle` with `convention`, `lint.mccabe` with `max-complexity`, `lint.pylint` with `max-args`, `max-branches`, `max-returns`, `max-statements`, `lint.flake8-quotes`, `lint.pep8-naming`, `lint.pycodestyle` with `max-line-length`, `max-doc-length`, `ignore-overlong-task-comments`, ...). `[format]`: `quote-style`, `indent-style`, `skip-magic-trailing-comma`, `line-ending`, `docstring-code-format`, `docstring-code-line-length`, `exclude`, `preview`. `[analyze]`: `detect-string-imports`, `include-dependencies`.

### 8. FIXES, FORMATTER, IMPORT SORTING

A `Fix` is a vector of `Edit` (`TextRange` plus replacement) with an `Applicability`. `fix_file` sorts fixes by rule then by start offset and skips any fix whose range overlaps one already taken, which is why several passes are needed. Unsafe fixes change semantics (comment loss, exception types) and need `--unsafe-fixes`. The formatter lowers the AST to a document IR (`group`, `indent`, `soft_line_break_or_space`, `if_group_breaks`, `trailing_comma`), then the printer fits groups to `line-length`, expanding outer groups first; the magic trailing comma forces expansion; comments are attached as leading, dangling or trailing to nodes before formatting; `# fmt: off` ranges are copied verbatim. isort groups imports in sections (`future`, `standard-library`, `third-party`, `first-party`, `local-folder`), sorts within a section by module with `force-sort-within-sections` and `order-by-type` options, and rewrites the block.

### 9. LANGUAGE SERVER AND CACHING

`ruff server` speaks LSP over stdio (`lsp-server`): `textDocument/didOpen|didChange|didSave|didClose`, `textDocument/diagnostic`, `textDocument/codeAction` (quick fix, `source.fixAll.ruff`, `source.organizeImports.ruff`), `textDocument/formatting`, `textDocument/rangeFormatting`, `workspace/didChangeConfiguration`, `workspace/executeCommand` (`ruff.applyFormat`, `ruff.applyAutofix`, `ruff.applyOrganizeImports`, `ruff.printDebugInformation`). The cache stores per file a content hash, mtime and the diagnostics, in `.ruff_cache/<version>/<package hash>`; `ruff clean` removes it.

### 10. EDGE CASES, PLATFORM, SECURITY

A syntax error is reported as a diagnostic (`E999` is no longer a rule; the parser error is shown without a code) and rule checks that need a complete tree are skipped for that file; the formatter refuses files with syntax errors. Encoding: source is UTF-8 (a `coding:` comment is honoured only for utf-8 aliases). Line endings: `\n`, `\r\n`, `\r` all recognised; the formatter keeps the first one (`line-ending = "auto"`). E501 width: Unicode width (East Asian wide counts 2), tabs expand to `tab-size`. Windows: path globs use `/`. Security: ruff never executes the analysed code; configuration `extend` paths and `src` are resolved relative to the config file; `ruff server` trusts the workspace settings. Fuzz inputs: deeply nested expressions are bounded by the parser recursion guard.

### 11. CONVERTED DESIGN IN VETRA

```vetra
$import: $sd::fast_linter;
$const: int64 ERR_FAST_LINT_UNKNOWN_RULE <- 11580;
$fn:"fast_lint_selector_match"(&[uint8] code, &[uint8] sel) -> uint64;     # 0 none, 1 ALL, 1 + prefix length
$fn:"fast_lint_rule_enabled"(&[uint8] code, &[uint8] select, &[uint8] ignore) -> bool;
$fn:"fast_lint_suppress_covers"(&[uint8] line, &[uint8] code, &uint64 covered) -> int64;
$fn:"fast_lint_line_too_long"(&[uint8] line, uint64 limit, uint64 tab_size) -> bool;
$fn:"fast_lint_exit_code"(uint64 remaining, uint64 fixed, bool failed, bool exit_zero, bool nonzero_on_fix) -> int64;
$fn:"fast_lint_check_source"(&[uint8] src, &uint64 violations) -> int64;   # stub
```

The full design: a diagnostic is `$struct: RuffDiagnostic { uint64 rule_index; uint64 start; uint64 end; uint64 fix_id; }` appended to a caller buffer; the rule table is a fixed array of `(letters, number, group, default_state)` rows indexed by `rule_index`; an `Edit` is `$struct: RuffEdit { uint64 start; uint64 end; uint64 text_off; uint64 text_len; }` and fix application is a sort plus overlap scan over a caller `Arr`. Band 11580 to 11587: `ERR_FAST_LINT_UNKNOWN_RULE`, `_CONFIG_PARSE_FAILED`, `_SYNTAX_ERROR`, `_FIX_CONFLICT`, `_BAD_NOQA`, `_FORMAT_FAILED`, `_IO_FAILED`, `_NOT_IMPLEMENTED`.

### 12. REAL CODE

Source: `vetra/std/devtools/code_quality/` (`vpi.vtra`, `errors.vtra`, `rules.vtra`, `stubs.vtra`, `INTERFACES.md`, `GAPS.md`); tests `vetra/tests/stdlib/devtools_code_quality/`.

| Group | Status | Reason |
| :--- | :--- | :--- |
| code shape, selector specificity, `select`/`ignore` resolution, noqa (exact), E501 width and exemption, exit status | built | pure byte and integer logic |
| fixes, formatter, isort, config, server | stub | `ERR_FAST_LINT_NOT_IMPLEMENTED`; needs AST, strings as values, files, OS |
| the 800+ rules, output formats, cache, per-file globs, `RUF100` | out-of-scope | needs AST and semantic model, file system |

### 13. EXPORT DECLARATIONS

```vetra
$export: { ERR_FAST_LINT_UNKNOWN_RULE, ERR_FAST_LINT_CONFIG_PARSE_FAILED, ERR_FAST_LINT_SYNTAX_ERROR, ERR_FAST_LINT_FIX_CONFLICT, ERR_FAST_LINT_BAD_SUPPRESS,
    ERR_FAST_LINT_FORMAT_FAILED, ERR_FAST_LINT_IO_FAILED, ERR_FAST_LINT_NOT_IMPLEMENTED,
    FAST_LINT_SUPPRESS_NONE, FAST_LINT_SUPPRESS_BLANKET, FAST_LINT_SUPPRESS_CODED, FAST_LINT_DEFAULT_LINE_LENGTH, FAST_LINT_DEFAULT_TAB_SIZE,
    fast_lint_code_letters, fast_lint_code_valid, fast_lint_selector_match, fast_lint_list_best, fast_lint_rule_enabled,
    fast_lint_suppress_scan, fast_lint_suppress_covers, fast_lint_line_width, fast_lint_line_too_long, fast_lint_exit_code,
    fast_lint_check_source, fast_lint_apply_fixes, fast_lint_format_source, fast_lint_load_config, fast_lint_import_order_sort_imports, fast_lint_server_run };
```

---

## PART 2: STYLE LINT (module part `style_lint`, converted from flake8)

- **NOTE**: This specification defines **`$std::devtools::flake_eight`**, the converted design of flake8, the Python lint driver that runs pycodestyle (style), pyflakes (logic errors) and mccabe (complexity) and applies selection, `noqa` and reporting. The module path spells the digit out because Vetra paths carry no digits; function names keep the `style_lint_` spelling.
- **NOTE**: flake8 is a command line tool and a plugin host (`flake8.api.legacy`); the public surface is the command options, configuration keys, codes, `noqa` forms and the plugin entry points.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`snake_case`, `$import`/`$export`, `vpi.vtra` facade, status `int64` with registered `ERR_` codes, out parameters).
- **NOTE (execution model)**: Checks on one physical line are pure `COMPUTE`; logical line checks need tokens; file discovery, config and multiprocessing are `IO`.

#### Table of contents

1. Purpose and architecture
2. Processing pipeline
3. Error code families
4. Selection: select, ignore, per-file-ignores
5. noqa comments
6. Command line options
7. Configuration files
8. Plugins
9. Physical line checks and mccabe (real code)
10. Edge cases, platform, security
11. Converted design in Vetra
12. Real code
13. Export declarations

---

### 1. PURPOSE AND ARCHITECTURE

flake8 (`src/flake8`): `main/application.py` (`Application`, option registration, run), `main/cli.py` (`main`), `options/` (`manager.py` `OptionManager`, `config.py` config discovery and parsing, `aggregator.py` merge of CLI and file options, `parse_args.py`), `plugins/` (`finder.py` entry point discovery, `pycodestyle.py` and `pyflakes.py` wrappers `FlakesChecker`, `loaded.py`), `checker.py` (`Manager`, `FileChecker`, `_try_initialize_processpool`), `processor.py` (`FileProcessor`, tokens and logical lines), `style_guide.py` (`StyleGuideManager`, `StyleGuide`, `DecisionEngine`), `formatting/` (`default.py` `Default`, `pylint` format, `SimpleFormatter`), `statistics.py`, `defaults.py` (`NOQA_INLINE_REGEX`, `NOQA_FILE`, `VALID_CODE_PREFIX`), `violation.py` (`Violation`), `api/legacy.py`, `exceptions.py` (`Flake8Exception`, `ExecutionError`, `EarlyQuit`, `PluginRequestedUnknownParameters`, `PluginExecutionFailed`).

### 2. PROCESSING PIPELINE

1. Parse CLI, discover config (`setup.cfg`, `tox.ini`, `.flake8`), merge: CLI beats config beats defaults.
2. Discover plugins from entry points groups `flake8.extension` and `flake8.report`; builtin `F` (pyflakes), `E`/`W` (pycodestyle), `C90` (mccabe).
3. Expand filenames (`--exclude`, `--filename`, recursion; `-` is stdin).
4. For each file (possibly in a process pool, `--jobs`): read lines, tokenize (`tokenize.generate_tokens`), build the AST; run `ast` plugins on the tree, `logical_line` plugins per logical line, `physical_line` plugins per physical line. A tokenize or syntax failure yields `E902` or `E999` and skips later checks.
5. Each result `(code, line, column, text)` passes the `StyleGuide`: select/ignore decision, then `noqa` check; kept violations are formatted, counted, and printed.
6. Exit status: 1 if any violation was reported (unless `--exit-zero`), else 0.

### 3. ERROR CODE FAMILIES

`E1xx` indentation (E101 mixed, E111 not multiple of four, E117 over-indented, E121 to E131 continuation lines), `E2xx` whitespace (E201, E202, E203, E211, E221 to E228, E231, E241, E251, E261, E262, E265, E266, E271 to E275), `E3xx` blank lines (E301 to E306), `E4xx` imports (E401, E402), `E5xx` line length (E501, E502), `E7xx` statements (E701 to E704, E711 to E714, E721, E722, E731, E741 to E743), `E9xx` runtime (E901, E902), `W1xx` W191, `W2xx` W291 trailing whitespace, W292 no newline at end, W293 whitespace on blank line, W391 blank line at end, `W5xx` W503/W504 line break around binary operator, W505 doc line length, `W6xx` deprecated. pyflakes: `F401` unused import, `F402` shadowed loop variable, `F403` star import, `F405` possibly from star, `F501` to `F509` percent format, `F521` to `F525` str.format, `F541` f-string without placeholders, `F601`, `F621`, `F622`, `F631` assert on tuple, `F632` `is` with literal, `F633`, `F634`, `F701` to `F707`, `F811` redefinition, `F821` undefined name, `F822` undefined in `__all__`, `F823` referenced before assignment, `F841` unused local, `F842`, `F901`. mccabe: `C901` too complex (needs `--max-complexity`).

### 4. SELECTION: SELECT, IGNORE, PER-FILE-IGNORES

Options: `--select`, `--ignore`, `--extend-select`, `--extend-ignore`, `--per-file-ignores`. Default `select` is empty meaning "E,F,W,C90" through plugin registration; default `ignore` is `E121,E123,E126,E226,E24,E704,W503,W504`. DecisionEngine (`style_guide.py`): matching is by prefix on the code. If the code matches both lists, the longer matching prefix wins and a tie goes to ignore; if only select matches it is selected; if only ignore matches it is ignored; if neither, it is selected when `select` was never given, otherwise ignored. `per-file-ignores` (`pattern:codes` entries, glob patterns) build one extra StyleGuide per matching file.

### 5. NOQA COMMENTS

Regex (`defaults.NOQA_INLINE_REGEX`): `# noqa` (any case, spaces allowed after `#`) optionally followed by `:` then one or more codes separated by commas and/or whitespace. No codes means blanket. Coded matches use prefix semantics: `# noqa: E5` suppresses E501. The comment is searched on the physical lines of the whole logical line (multi-line strings and statements use the joined span). File level: `# flake8: noqa` on a line alone skips the file; `# flake8: noqa: E123` ignores those codes for the whole file. `--disable-noqa` turns it off.

### 6. COMMAND LINE OPTIONS

`-h/--help`, `--version`, `-v/--verbose`, `-q/--quiet`, `--count`, `--exclude`, `--extend-exclude`, `--filename`, `--stdin-display-name`, `--format {default,pylint,quiet-filename,quiet-nothing}` or a plugin name or a format string with `%(path)s %(row)d %(col)d %(code)s %(text)s`, `--hang-closing`, `--max-line-length` (default 79), `--max-doc-length`, `--indent-size`, `--select`, `--ignore`, `--extend-select`, `--extend-ignore`, `--per-file-ignores`, `--max-complexity`, `--builtins`, `--doctests`, `--include-in-doctest`, `--exclude-from-doctest`, `--show-source`, `--no-show-source`, `--statistics`, `--exit-zero`, `--jobs/-j` (`auto`), `--output-file`, `--tee`, `--append-config`, `--config`, `--isolated`, `--enable-extensions`, `--require-plugins`, `--color {auto,always,never}`, `--benchmark`, `--bug-report`, `--disable-noqa`, `--max-line-length`.

### 7. CONFIGURATION FILES

Section `[flake8]` in `setup.cfg`, `tox.ini` or `.flake8` (first found in the cwd; `.flake8` last in precedence among those three since 5.0). Keys equal the long options with `-` or `_` (`max-line-length = 100`, `per-file-ignores = tests/*: E501`, multi-line comma lists). pyproject.toml is not read (plugins such as Flake8-pyproject add it). Plugin options register through `add_options`.

### 8. PLUGINS

Entry point group `flake8.extension`: `name = module:Class_or_function`, with the code prefix as the entry name (`X = mypkg:Check`). A plugin declares `name`, `version`, parameters by argument name (`tree`, `lines`, `filename`, `file_tokens`, `logical_line`, `physical_line`, `noqa`, `indent_level`, `blank_lines`, `max_line_length`, `checker_state`, ...): flake8 inspects the signature and supplies those. Tree plugins are classes with `run()` yielding `(line, col, text, type)`; line plugins are functions yielding `(offset, text)`. Reporters use group `flake8.report`.

### 9. PHYSICAL LINE CHECKS AND MCCABE (REAL CODE)

- **E501**: length counted in characters; exempt when the line is a single chunk inside a multi-line string, or the two chunks `# url`, and `len(line) - len(last chunk) < max - 7`.
- **W291/W293**: strip `\n\r`; whitespace-only gives W293, trailing space or tab gives W291.
- **mccabe**: complexity of a function = edges - nodes + 2 of its control flow graph (equal to decision points + 1); C901 when above `--max-complexity`.
- **noqa** and **decision**: as sections 4 and 5, implemented byte by byte.

### 10. EDGE CASES, PLATFORM, SECURITY

- Tabs: `E101`, `W191`; column offsets are character based for reporting but pycodestyle expands tabs to 8 for indentation width.
- Windows: `--jobs` uses `multiprocessing` spawn; stdin handling for `-`.
- A `# noqa` inside a string literal still matches when the regex hits the physical text (known behaviour).
- Security: plugins execute arbitrary code at import (entry points) - install only trusted ones; flake8 never executes the checked files (pyflakes works on the AST), but `--doctests` still only parses.

### 11. CONVERTED DESIGN IN VETRA

```vetra
$import: $sd::style_linter;
$fn:"style_lint_suppress_scan"(&[uint8] line, &uint64 kind, &uint64 after) -> int64;
$fn:"style_lint_suppress_covers"(&[uint8] line, &[uint8] code, &uint64 covered) -> int64;
$fn:"style_lint_decide"(&[uint8] code, &[uint8] select, &[uint8] ignore) -> bool;
$fn:"style_lint_line_too_long"(&[uint8] line, uint64 max, bool multiline) -> bool;
$fn:"style_lint_trailing_ws"(&[uint8] line) -> uint64;
```

The full design represents a violation as `$struct: Flake8Violation { uint64 code_class; uint64 code_number; uint64 line; uint64 col; uint64 text_id; }` written into a caller buffer; plugins become registered function ids of a fixed table keyed by code prefix, called with the same parameter set. Band 11628 to 11635: `ERR_STYLE_LINT_BAD_SUPPRESS`, `_UNKNOWN_CODE`, `_CONFIG_PARSE_FAILED`, `_PLUGIN_LOAD_FAILED`, `_SYNTAX_ERROR`, `_TOKENIZE_FAILED`, `_INTERNAL_ERROR`, `_NOT_IMPLEMENTED`.

### 12. REAL CODE

Source: `vetra/std/devtools/code_quality/` (`vpi.vtra`, `errors.vtra`, `rules.vtra`, `stubs.vtra`, `INTERFACES.md`, `GAPS.md`); tests `vetra/tests/stdlib/devtools_code_quality/`.

| Group | Status | Reason |
| :--- | :--- | :--- |
| noqa, select/ignore decision, default ignore, E501, W291, W293, mccabe formula, exit code | built | pure byte and integer logic |
| plugins, config, formatters, parallel run, `check_*` | stub | strings as values, files, OS |
| logical line checks, pyflakes, per-file-ignores globbing | out-of-scope | needs tokens, AST |

### 13. EXPORT DECLARATIONS

```vetra
$export: { style_lint_lower, style_lint_alnum, style_lint_starts_ci, style_lint_suppress_scan, style_lint_suppress_covers, style_lint_best_prefix, style_lint_decide,
    style_lint_default_ignored, style_lint_line_too_long, style_lint_trailing_ws, style_lint_cyclomatic_complexity, style_lint_exit_code,
    style_lint_check_source, style_lint_check_paths, style_lint_plugin_load, style_lint_load_config, style_lint_format_report, style_lint_run_parallel,
    STYLE_LINT_DEFAULT_MAX_LINE_LENGTH, STYLE_LINT_DEFAULT_MAX_COMPLEXITY, STYLE_LINT_SUPPRESS_NONE, STYLE_LINT_SUPPRESS_BLANKET, STYLE_LINT_SUPPRESS_CODED };
```

---

## PART 3: SEMANTIC LINT (module part `semantic_lint`, converted from pylint)

- **NOTE**: This specification defines **`$std::devtools::code_quality`**, the converted design of pylint, the Python static code analyser that reports errors, style issues, refactoring hints and a code score using inference over the astroid tree.
- **NOTE**: pylint is a command line tool (`pylint`, `pyreverse`, `symilar`, `epylint` removed) and a library (`pylint.lint.PyLinter`, checker plugin API). The public surface documented here is its commands, options, message model, pragmas, score and reporters.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`snake_case`, `$import`/`$export`, `vpi.vtra` facade, status `int64` with registered `ERR_` codes).
- **NOTE (execution model)**: Checking one module is `COMPUTE` over its astroid tree; file discovery, rcfile loading and parallel runs are `IO`.

#### Table of contents

1. Purpose and architecture
2. Message model and exit status
3. Checkers
4. Options
5. Pragmas
6. Score
7. Reporters
8. Plugins, parallel runs, pyreverse, symilar
9. Edge cases, platform, security
10. Converted design in Vetra
11. Real code
12. Export declarations

---

### 1. PURPOSE AND ARCHITECTURE

Source modules (`pylint/`): `lint/pylinter.py` (`PyLinter`: option store, checker registry, file iteration, message routing), `lint/run.py` (`Run`, command line), `lint/expand_modules.py` (module discovery, `--ignore*`), `lint/parallel.py`, `lint/message_state_handler.py` (enable/disable per scope), `config/` (argument manager, rcfile and pyproject loaders, `find_default_config_files`), `checkers/` (one module per checker, base class `BaseChecker`, `BaseRawFileChecker`, `BaseTokenChecker`), `message/` (`Message`, `MessageDefinition`, `MessageIdStore`), `reporters/`, `extensions/` (optional plugins such as `docparams`, `mccabe`, `bad_builtin`), `pyreverse/`, `checkers/similar.py` (symilar). It uses `astroid` for trees with inference (`node.infer()`), brain plugins that model the stdlib, and `tokenize` for token checkers.

Execution per file: raw checkers see the lines; token checkers see `tokenize` tokens; AST checkers get `visit_<nodetype>`/`leave_<nodetype>` callbacks through an `ASTWalker` and add messages with `self.add_message("symbol", node=node, args=...)`. After all modules, `close()` hooks run (duplicate code, cyclic imports).

### 2. MESSAGE MODEL AND EXIT STATUS

Message id = category letter + four digits, a symbol (`unused-import`) and a template. Categories and exit bits:

| Letter | Meaning | Bit |
| :--- | :--- | :--- |
| F | fatal (pylint could not continue) | 1 |
| E | error (probable bug) | 2 |
| W | warning | 4 |
| R | refactor | 8 |
| C | convention | 16 |
| I | informational (not in exit status) | 0 |
| (usage error) | bad command line | 32 |

Exit status is the OR of bits of all categories seen (`--fail-on` restricts, `--fail-under` compares the score). Id ranges encode the checker: `C01xx` basic naming/docstrings, `C03xx` format, `C04xx` imports ordering, `E01xx` classes and basic, `E06xx` variables, `W06xx` variables, `W07xx` exceptions, `R09xx` design. Subset implemented: `invalid-name C0103`, `missing-module-docstring C0114`, `missing-class-docstring C0115`, `missing-function-docstring C0116`, `line-too-long C0301`, `unused-import W0611`, `unused-variable W0612`, `broad-exception-caught W0718`, `undefined-variable E0602`, `too-many-arguments R0913`.

### 3. CHECKERS

`basic` (names, docstrings, `dangerous-default-value`, `pointless-statement`), `classes` (`no-self-use` moved to extension, `attribute-defined-outside-init`, `protected-access`, `abstract-method`), `design` (R09xx thresholds), `exceptions` (`bare-except`, `broad-exception-raised`), `format` (line length, trailing whitespace, `missing-final-newline`), `imports` (`cyclic-import`, `wrong-import-order`, `ungrouped-imports`, `import-outside-toplevel`), `logging` (`logging-fstring-interpolation`), `refactoring` (`too-many-nested-blocks`, `inconsistent-return-statements`, `simplifiable-if-expression`, `use-a-generator`), `similarities` (`duplicate-code R0801`), `spelling` (needs pyenchant), `stdlib` (deprecated modules and methods), `strings` (format string checks), `typecheck` (`no-member`, `not-callable`, `unsubscriptable-object` via inference), `variables` (undefined, unused, `redefined-outer-name`, `global-statement`), `async`, `dunder`, `nonascii`, `unicode`, `threading`, `match`.

### 4. OPTIONS

Master: `--rcfile`, `--output`, `--init-hook`, `--ignore`, `--ignore-patterns`, `--ignore-paths`, `--persistent`, `--load-plugins`, `--fail-under`, `--fail-on`, `--jobs/-j`, `--limit-inference-results`, `--suggestion-mode`, `--extension-pkg-allow-list`, `--recursive`, `--py-version`, `--ignored-modules`, `--analyse-fallback-blocks`, `--clear-cache-post-run`, `--from-stdin`. Messages control: `--enable/-e`, `--disable/-d`, `--confidence`, `--disable=all`, `--help-msg`, `--list-msgs`, `--list-msgs-enabled`, `--list-groups`, `--list-conf-levels`, `--list-extensions`, `--full-documentation`, `--generate-rcfile`, `--generate-toml-config`, `--errors-only/-E`, `--verbose`, `--score`, `--reports`, `--msg-template`, `--output-format/-f`, `--evaluation`, `--exit-zero`, `--enable-all-extensions`. Checker options (defaults of the built table): `max-args` 5, `max-locals` 15, `max-returns` 6, `max-branches` 12, `max-statements` 50, `max-attributes` 7, `max-parents` 7, `max-bool-expr` 5, `min-public-methods` 2, `max-line-length` 100, `max-module-lines` 1000; others `good-names`, `bad-names`, `good-names-rgxs`, `variable-rgx` and the naming family (`function-naming-style`, `class-naming-style`, `const-naming-style`), `docstring-min-length`, `no-docstring-rgx`, `dummy-variables-rgx`, `ignored-argument-names`, `max-nested-blocks`, `max-positional-arguments`, `max-public-methods`, `max-returns`, `indent-string`, `ignore-long-lines`, `single-line-if-stmt`, `known-third-party`, `allow-wildcard-with-all`, `min-similarity-lines`, `ignore-comments`, `ignore-docstrings`, `ignore-imports`, `logging-modules`, `notes`.

Config files, searched in order: `pylintrc`, `.pylintrc`, `pylintrc.toml`, `.pylintrc.toml`, `pyproject.toml` (`[tool.pylint.*]`), `setup.cfg`/`tox.ini` (`[pylint.*]`), then `~/.pylintrc`, `~/.config/pylintrc`, `/etc/pylintrc`.

### 5. PRAGMAS

`# pylint: disable=name1,name2` (symbol or id) at the end of a code line disables for that line; alone on a line it disables from there to the end of the enclosing block or file; `# pylint: enable=...` re-enables; `# pylint: disable-next=...` the next line; `# pylint: skip-file` skips the module; `disable=all` / `enable=all`. Names split by commas, whitespace trimmed, scan stops at a following `#`. An empty list or unknown keyword is `bad-inline-option` (here `ERR_SEMANTIC_LINT_BAD_DISABLE_PRAGMA`). `useless-suppression` (I0021, disabled by default) reports pragmas that suppress nothing.

### 6. SCORE

`evaluation = max(0, 0 if fatal else 10.0 - ((float(5 * error + warning + refactor + convention) / statement) * 10))`. `statement` is the count of statements (zero statements: no score). Printed as `Your code has been rated at 8.97/10`. Hundredths are used here: `penalty = ((5E+W+R+C) * 1000 + statements // 2) // statements`, `score = 1000 - penalty` clamped at 0 (half-up rounding of the float expression; tied cases may differ in the last digit from float printing).

### 7. REPORTERS

`text` (default `{path}:{line}:{column}: {msg_id}: {msg} ({symbol})`), `parseable`, `colorized`, `json`, `json2` (messages plus statistics), `msvs`, `github` annotations, `grouped`; custom `--msg-template` fields: `path module obj line column end_line end_column msg_id symbol msg C category`. `--reports=y` adds summary tables (stats by type, messages by module, duplication, raw metrics).

### 8. PLUGINS, PARALLEL RUNS, PYREVERSE, SYMILAR

A plugin module exposes `register(linter)` and optionally `load_configuration(linter)`; checkers subclass `BaseChecker` with `name`, `msgs = {"W9901": ("text %s", "symbol", "description")}`, `options`. `--jobs N` splits files across processes (`parallel.py`), merging messages and stats; `--jobs 0` uses all CPUs (results can differ for `duplicate-code` and cyclic imports). `pyreverse -o dot|puml|mmd|html -p name paths` writes class and package diagrams. `symilar` finds duplicate line blocks with a hashed sliding window of `min-similarity-lines` (default 4) stripped lines.

### 9. EDGE CASES, PLATFORM, SECURITY

- Inference limits (`--limit-inference-results`) cause false negatives; `no-member` is a classic false positive source, handled with `--ignored-modules`, `generated-members`.
- `--init-hook` executes arbitrary Python; `--load-plugins` imports modules: lint only trusted code and configs. The checked code is not executed, but astroid can import C extensions listed in `--extension-pkg-allow-list`.
- Paths: `--ignore-paths` regexes use `/` on all platforms (`\\` on Windows is normalized).

### 10. CONVERTED DESIGN IN VETRA

```vetra
$import: $sd::semantic_linter;
$fn:"semantic_lint_msg_bit"(&[uint8] id, &uint64 bit) -> int64;
$fn:"semantic_lint_symbol_find"(&[uint8] name, &uint64 letter, &uint64 number) -> int64;
$fn:"semantic_lint_option_default"(&[uint8] name, &uint64 v) -> int64;
$fn:"semantic_lint_score_centi"(uint64 fatal, uint64 error, uint64 warning, uint64 refactor,
    uint64 convention, uint64 statements, &uint64 score) -> int64;
$fn:"semantic_lint_pragma_scan"(&[uint8] line, &uint64 kind, &uint64 names) -> int64;
```

The full design stores a message as `$struct: PylintMessage { uint64 letter; uint64 number; uint64 line; uint64 col; uint64 end_line; uint64 end_col; uint64 obj_id; }` into a caller buffer; the astroid tree becomes a node arena of `(kind, first_child, next_sibling, line, col)` records walked by a visitor table indexed by node kind. Band 11636 to 11643: `ERR_SEMANTIC_LINT_BAD_MESSAGE_ID`, `_UNKNOWN_SYMBOL`, `_BAD_DISABLE_PRAGMA`, `_ZERO_STATEMENTS`, `_CONFIG_PARSE_FAILED`, `_PLUGIN_LOAD_FAILED`, `_ASTROID_FAILED`, `_NOT_IMPLEMENTED`. Reuse check: `core/lint_analysis` (Vetra naming linter) and `core/lang_services` (Python tokenizer) were evaluated and not imported, no shared logic.

### 11. REAL CODE

Source: `vetra/std/devtools/code_quality/` (`vpi.vtra`, `errors.vtra`, `messages.vtra`, `stubs.vtra`, `INTERFACES.md`, `GAPS.md`); tests `vetra/tests/stdlib/devtools_code_quality/`.

| Group | Status | Reason |
| :--- | :--- | :--- |
| message bits, ten symbols, eleven option defaults, score, pragma scanner | built / subset | integers and byte slices |
| checkers, astroid, plugins, rcfile, parallel, pyreverse, symilar | stub | trees, generics, files, processes |
| reporters, remaining messages and options | out-of-scope | strings as values, terminal |

### 12. EXPORT DECLARATIONS

```vetra
$export: { semantic_lint_eq, semantic_lint_starts, semantic_lint_find, semantic_lint_msg_bit, semantic_lint_symbol_find, semantic_lint_option_default, semantic_lint_score_centi,
    semantic_lint_count_names, semantic_lint_pragma_scan, semantic_lint_check_source, semantic_lint_check_paths, semantic_lint_tree_parse, semantic_lint_load_rcfile,
    semantic_lint_load_plugin, semantic_lint_run_parallel, semantic_lint_package_diagram, semantic_lint_duplicate_scan,
    SEMANTIC_LINT_EXIT_FATAL, SEMANTIC_LINT_EXIT_ERROR, SEMANTIC_LINT_EXIT_WARNING, SEMANTIC_LINT_EXIT_REFACTOR, SEMANTIC_LINT_EXIT_CONVENTION, SEMANTIC_LINT_EXIT_USAGE,
    SEMANTIC_LINT_PRAGMA_NONE, SEMANTIC_LINT_PRAGMA_DISABLE, SEMANTIC_LINT_PRAGMA_ENABLE, SEMANTIC_LINT_PRAGMA_DISABLE_NEXT, SEMANTIC_LINT_PRAGMA_SKIP_FILE };
```

---

## PART 4: SECURITY LINT (module part `security_lint`, converted from bandit)

- **NOTE**: This specification defines **`$std::devtools::code_quality`**, a member module of the [`std-devtools`](std-devtools-library.md) package (registered in **`$default`** via `at $env:$path::$default <- "std.devtools.code_quality" get .`). It is the reverse engineered and converted design of the Python tool `bandit` (AST based security linter).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Statuses are `int64` (0 success, else `ERR_SECURITY_LINT_*`); results travel in out parameters.
- **NOTE**: The AST walk and the plugins need the Python front end; test id parsing, level filtering, `# nosec` matching, test selection lists and the exit status are built.

#### Table of contents

1. Purpose and architecture
2. Public surface (options, plugin ids, configuration keys)
3. Internals (visitor, context, issue model, nosec)
4. Edge cases, platform and security notes
5. Converted design in Vetra syntax
6. Real code
7. Export declarations (`$export`)

---

### 1. PURPOSE AND ARCHITECTURE

`bandit` parses each Python file into an `ast`, walks it once and, at every node type a plugin registered for (`Call`, `Import`, `ImportFrom`, `Str`/`Constant`, `FunctionDef`, `ExceptHandler`, `Assert`, ...), invokes the plugin with a `Context`. A plugin returns an `Issue` (test id, severity, confidence, text, CWE, line). Results are filtered, aggregated and rendered by a formatter.

Components:

- `BanditManager`: holds the config, the plugin registry (`BanditTestSet`), the results list, the baseline, and drives file discovery (`--recursive`, `--exclude`, `--ini`).
- `BanditNodeVisitor`: `generic_visit` over nodes; maintains the namespace (`module.class.function`), imports and import aliases, and builds the `Context` for each node.
- `Context`: read-only view with `call_function_name`, `call_function_name_qual`, `call_args`, `call_keywords`, `string_val`, `node`, `filename`, `file_data`, `import_aliases`, `is_module_being_imported`, `check_call_arg_value`, `get_call_arg_at_position`, `call_args_count`, `bytes_val`.
- Plugins: functions decorated with `@test.checks(...)`, `@test.test_id("B602")`, `@test.takes_config`; blacklist plugins (`B3xx` calls, `B4xx` imports) read the `blacklist_calls` / `blacklist_imports` data tables.
- Formatters: `csv`, `custom`, `html`, `json`, `sarif`, `screen`, `txt`, `xml`, `yaml`.

### 2. PUBLIC SURFACE

#### 2.1 Levels

Severity and confidence share the scale `UNDEFINED=0`, `LOW=1`, `MEDIUM=2`, `HIGH=3`. `-l`, `-ll`, `-lll` report severity at least LOW/MEDIUM/HIGH; `-i`, `-ii`, `-iii` the same for confidence. Both filters apply (logical and).

#### 2.2 Command line

`bandit [targets ...]` with `-r/--recursive`, `-a/--aggregate {file,vuln}`, `-n/--number N` (context lines), `-c/--configfile`, `-p/--profile`, `-t/--tests IDS`, `-s/--skip IDS`, `-l`, `-i`, `-f/--format`, `--msg-template`, `-o/--output`, `-v/--verbose`, `-d/--debug`, `-q/--quiet`, `--ignore-nosec`, `-x/--exclude PATHS`, `-b/--baseline`, `--ini`, `--exit-zero`, `--version`. Exit status: `0` no issue (or `--exit-zero`), `1` at least one issue passing the filters, `2` usage error.

#### 2.3 Plugin ids (families)

| Range | Family | Examples |
| :--- | :--- | :--- |
| `B1xx` | miscellaneous | `B101` assert_used, `B102` exec_used, `B103` set_bad_file_permissions, `B104` hardcoded_bind_all_interfaces, `B105` hardcoded_password_string, `B106` hardcoded_password_funcarg, `B107` hardcoded_password_default, `B108` hardcoded_tmp_directory, `B110` try_except_pass, `B112` try_except_continue, `B113` request_without_timeout |
| `B2xx` | application/framework | `B201` flask_debug_true, `B202` tarfile_unsafe_members |
| `B3xx` | blacklisted calls | `B301` pickle, `B302` marshal, `B303` md5/sha1, `B304`/`B305` ciphers and modes, `B306` mktemp_q, `B307` eval, `B308` mark_safe, `B310` urllib_urlopen, `B311` random, `B312` telnetlib, `B313`..`B320` xml parsers, `B321` ftplib, `B323` unverified_context, `B324` hashlib, `B325` tempnam |
| `B4xx` | blacklisted imports | `B401` telnetlib .. `B415` pyghmi |
| `B5xx` | cryptography/TLS | `B501` request_with_no_cert_validation, `B502`..`B504` ssl versions, `B505` weak_cryptographic_key, `B506` yaml_load, `B507` ssh_no_host_key_verification |
| `B6xx` | injection | `B601` paramiko_calls, `B602` subprocess_popen_with_shell_equals_true, `B603` subprocess_without_shell_equals_true, `B604` any_other_function_with_shell_equals_true, `B605` start_process_with_a_shell, `B606` start_process_with_no_shell, `B607` start_process_with_partial_path, `B608` hardcoded_sql_expressions, `B609` linux_commands_wildcard_injection, `B610`/`B611` django, `B612` logging_config_insecure_listen |
| `B7xx` | templates/XSS | `B701` jinja2_autoescape_false, `B702` use_of_mako_templates, `B703` django_mark_safe |

#### 2.4 Configuration keys

YAML or `pyproject.toml` `[tool.bandit]`: `tests`, `skips`, `exclude_dirs`, per-plugin tables (`hardcoded_tmp_directory: {tmp_dirs: [...]}`, `shell_injection: {subprocess: [...], shell: [...], no_shell: [...]}`, `weak_cryptographic_key: {weak_key_size_dsa_high: 1024, ...}`), `profiles`, `include`, `exclude`, `blacklist_calls`, `blacklist_imports`, `assert_used: {skips: ["*_test.py"]}`.

#### 2.5 Library names

`bandit.core.manager.BanditManager`, `config.BanditConfig`, `context.Context`, `issue.Issue` (`test_id`, `severity`, `confidence`, `text`, `cwe`, `lineno`, `col_offset`, `end_col_offset`, `linerange`, `fname`), `issue.Cwe`, `node_visitor.BanditNodeVisitor`, `test_set.BanditTestSet`, `meta_ast.BanditMetaAst`, `constants` (`LOW`, `MEDIUM`, `HIGH`, `RANKING`, `CONFIDENCE_DEFAULT`), `utils` (`get_qual_attr`, `get_call_name`, `linerange`, `escaped_bytes_representer`, `check_ast_node`, `parse_ini_file`), `blacklists.calls`, `blacklists.imports`.

### 3. INTERNALS

#### 3.1 Visitor and context

For each node the visitor calls `self.tester.run_tests(context, node_type)`; the test set holds `{node_type: [plugin ...]}`. Results of a plugin are added to the manager after the nosec check. Qualified call names are resolved through `import_aliases` (`from os import system as s` makes `s` resolve to `os.system`).

#### 3.2 `# nosec`

A comment `# nosec` on the issue line (or any line of a multi-line statement) suppresses all issues of that line. `# nosec B602, B603` (comma or space separated ids) suppresses only the listed test ids. The matching is *per id*; a bare nosec matches everything. `--ignore-nosec` disables the mechanism.

#### 3.3 Filtering

An issue is kept when `severity >= min_severity` and `confidence >= min_confidence`, its id is in `-t` (when given) and not in `-s`, and no nosec applies. Baseline mode drops issues already present in the baseline report (matching on `code`, `filename`, `test_id`).

### 4. EDGE CASES, PLATFORM, SECURITY

- Files that do not parse yield a `skipped` entry with reason `syntax error while parsing AST` and do not fail the run.
- `exec`/`eval` strings inside docstrings are not analysed.
- Jupyter notebooks are not scanned.
- Large files are parsed with a recursion guard (`RecursionError` turns into a skip).
- Security: bandit never imports or runs the scanned code; baseline and config files are parsed with safe loaders.

### 5. CONVERTED DESIGN IN VETRA SYNTAX

```vetra
$import: $std::devtools::code_quality;

$fn:"security_lint_parse_id"(&[uint8] text, &uint64 number, &uint64 family) -> int64 { ... }      # "B602" -> 602, family 6
$fn:"security_lint_level_from_flags"(uint64 flag_count, &uint64 level) -> int64 { ... }            # -l/-ll/-lll
$fn:"security_lint_issue_reported"(uint64 sev, uint64 conf, uint64 min_sev, uint64 min_conf) -> uint64 { ... }
$fn:"security_lint_id_in_list"(&[uint8] list, &[uint8] id) -> uint64 { ... }                        # -t / -s lists
$fn:"security_lint_skip_matches"(&[uint8] line, &[uint8] id) -> uint64 { ... }                     # # nosec [ids]
$fn:"security_lint_exit_code"(uint64 issues, uint64 exit_zero) -> uint64 { ... }

$fn:"security_lint_scan"(&[uint8] path, &uint64 issues) -> int64 { $ret ERR_SECURITY_LINT_NOT_IMPLEMENTED; }
$fn:"security_lint_format"(uint64 format, &[uint8] out, &uint64 len) -> int64 { $ret ERR_SECURITY_LINT_NOT_IMPLEMENTED; }
```

### 6. REAL CODE

Folder `vetra/std/devtools/code_quality/` (facade `vpi.vtra`, parts `errors`, `logic`, `stubs`; band 11720..11727). Checklist summary (full table in `GAPS.md`): built 6 (`security_lint_parse_id`, `security_lint_level_from_flags`, `security_lint_issue_reported`, `security_lint_id_in_list`, `security_lint_skip_matches`, `security_lint_exit_code`), subset 1 (nosec matches ids only, not plugin names), stub 4 (`security_lint_scan`, `security_lint_format`, `security_lint_baseline`, `security_lint_main`), out-of-scope 6 (visitor, `Context`, the plugin catalogue `B1xx`..`B7xx`, blacklist tables, formatters, config readers).

### 7. EXPORT DECLARATIONS (`$export`)

```vetra
$export: {
    $fn: { security_lint_parse_id, security_lint_level_from_flags, security_lint_issue_reported, security_lint_id_in_list, security_lint_skip_matches,
           security_lint_exit_code, security_lint_scan, security_lint_format, security_lint_baseline, security_lint_main };
}
```

---

## PART 5: CODE FORMAT (module part `code_format`, converted from black)

- **NOTE**: This specification defines **`$std::devtools::code_quality`** (a member module of the [`std-devtools`](std-devtools-library.md) package) as the reverse engineered design of the Python formatter `black` (`src/black/__init__.py`, `linegen.py`, `lines.py`, `brackets.py`, `strings.py`, `comments.py`, `trans.py`, `mode.py`, `blib2to3`).
- **NOTE**: Black is mentioned only in passing in the source note (it is replaced by `ruff format`, which reimplements its style). This document records the style rules and the API so the Vetra formatter reproduces them; the command line and Python API are the public surface.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE (execution model)**: formatting a string is `COMPUTE` (pure, deterministic, idempotent); `format_file_in_place`, the cache and the daemon are `ASYNC` file or network parts and are stubs here.

#### Table of contents

1. Purpose and architecture
2. Public surface: API and command line
3. The formatting pipeline
4. Style rules
5. Configuration keys
6. Safety checks, exit codes, edge cases
7. Platform and security notes
8. Reverse engineered converted design (Vetra)
9. Real code
10. Equivalent features in other tools
11. Export declarations (`$export`)

---

### 1. PURPOSE AND ARCHITECTURE

Black produces one canonical layout ("uncompromising"): the same AST always yields the same text, independent of the input layout, apart from the magic trailing comma. Pipeline: source -> `decode_bytes` (encoding, newline detection) -> `lib2to3_parse` (blib2to3, a fork of lib2to3 with a pgen grammar, keeps comments/prefix in tokens) -> `LineGenerator` (visitor producing logical `Line` objects) -> `transform_line` (right-hand split, delimiter split, left-hand split, string transformers) -> `EmptyLineTracker` -> text. Afterwards, in safe mode, `assert_equivalent` (compares `ast.parse` trees with `_stringify_ast`) and `assert_stable` (format twice) run.

### 2. PUBLIC SURFACE

| Name | Kind | Meaning |
| :--- | :--- | :--- |
| `format_str(src_contents, *, mode)` | function | formatted text |
| `format_file_contents(src_contents, *, fast, mode, lines=())` | function | raises `NothingChanged` when equal, `InvalidInput` on parse failure |
| `format_file_in_place(src, fast, mode, write_back=WriteBack.NO, lock=None)` | function | file rewrite, returns bool changed |
| `format_stdin_to_stdout(fast, *, content=None, write_back, mode)` | function | filter mode |
| `assert_equivalent(src, dst)`, `assert_stable(src, dst, mode)` | functions | safety checks |
| `decode_bytes(src)`, `get_features_used(node)`, `get_grammars(target_versions)` | functions | helpers |
| `Mode(target_versions, line_length=88, string_normalization=True, is_pyi=False, is_ipynb=False, skip_source_first_line=False, magic_trailing_comma=True, python_cell_magics, preview, unstable, enabled_features)` | dataclass | style options |
| `TargetVersion` (PY33..PY314), `Feature`, `WriteBack` (NO, YES, DIFF, CHECK, COLOR_DIFF), `Preview` | enums | |
| `Report`, `Changed` (NO, CACHED, YES) | classes | summary and counts |
| `main` command: `-c/--code`, `-l/--line-length`, `-t/--target-version`, `--pyi`, `--ipynb`, `--python-cell-magics`, `-x/--skip-source-first-line`, `-S/--skip-string-normalization`, `-C/--skip-magic-trailing-comma`, `--preview`, `--unstable`, `--enable-unstable-feature`, `--check`, `--diff`, `--color/--no-color`, `--line-ranges`, `--fast/--safe`, `--required-version`, `--include`, `--exclude`, `--extend-exclude`, `--force-exclude`, `--stdin-filename`, `-W/--workers`, `-q/--quiet`, `-v/--verbose`, `--version`, `--config`, `--no-cache`-style cache dir via `BLACK_CACHE_DIR` | CLI | |
| `blackd` | daemon | HTTP POST formatter (`X-Line-Length`, `X-Skip-String-Normalization`, ...) |
| exceptions `InvalidInput`, `NothingChanged`, `CannotSplit`, `CannotTransform`, `ASTSafetyError` | classes | |

### 3. PIPELINE DETAILS

`LineGenerator.visit_default` collects leaves into a `Line` with `append_comment`; bracket depth and delimiter priorities come from `BracketTracker` (`COMMA_PRIORITY` 18, `TERNARY` 16, `LOGIC` 14, `STRING` 12, `COMPARATOR` 10, bitwise/shift/arith 9..3, `DOT_PRIORITY` 1). `transform_line` picks transformers: if the line fits (`str(line)` width <= `line_length`, no multiline string, no magic trailing comma) it is emitted as is; else `delimiter_split`, `standalone_comments`, `rhs` (right hand split with `_maybe_split_omitting_optional_parens`, prefer omitting trailers, `can_omit_invisible_parens`, `can_be_split`) are tried in order; for definitions `left_hand_split`. Invisible parentheses (atom with invisible parens) are made visible only when splitting helps. Width uses `str_width` (East Asian wide = 2, combining = 0).

### 4. STYLE RULES

- Line length default 88 (`CODE_FORMAT_DEFAULT_LINE_LENGTH`).
- **Magic trailing comma**: a pre-existing trailing comma in a collection, call, def, subscript (tuple subscripts excepted: single element) forces one element per line; one-tuples `(1,)` exempt.
- Blank lines (`EmptyLineTracker`): at most 2 at module level, 1 inside blocks; 2 around top-level defs/classes; 1 around nested defs; 0 after a decorator; 0 directly after a block opener (preview: allowed before comments); 1 after module docstring; overloads and stubs (`is_stub_def`, `is_pyi`) are packed; imports followed by non-import get 1 (2 after imports at depth 0 only before def/class).
- Strings: prefix normalisation (`normalize_string_prefix`: remove `u`/`U`, lowercase all but `R`), quote normalisation to double quotes unless more escapes result (`normalize_string_quotes`), escaped docstring handling (`docstring` indentation fix, strip trailing space, closing quote placement), hex literals upper case digits with lower case `0x` (`format_hex`), exponent lower case, `j` suffix lower, `L` removed.
- Whitespace: no space inside brackets, power operand hugging (`x**2`, `x**f(y)` spaced), slice colon treated as lowest priority binary operator with complex-subscript spacing, unary operators hugged, `return (…)`/`in (…)`/`for … in (…)` redundant parentheses removed (`normalize_invisible_parens`), `del (a, b)` parenthesis handling, `with` statements target-version aware (parenthesised context managers when all targets support them), `print(* args)` -> `print(*args)`, walrus spacing, return annotations, `async` keyword handling, backslash continuation kept, `# fmt: off`/`# fmt: on`/`# fmt: skip` and `# fmt: skip` trailing pragma honoured via `convert_one_fmt_off_pair`.
- Comments: two spaces before an inline comment, `#!` shebang kept, `#:` kept, space after `#` added except for `#!`, `#:`, type comments (`# type:`).

### 5. CONFIGURATION KEYS

`pyproject.toml` `[tool.black]`: `line-length`, `target-version` (list), `include`, `exclude`, `extend-exclude`, `force-exclude`, `skip-string-normalization`, `skip-magic-trailing-comma`, `preview`, `unstable`, `enable-unstable-feature`, `required-version`, `quiet`, `verbose`, `check`, `diff`, `color`, `fast`, `workers`, `pyi`, `ipynb`, `python-cell-magics`, `skip-source-first-line`, `line-ranges`. Discovery: `find_project_root` walks up to `.git`/`.hg`/`pyproject.toml`; default excludes regex covers `.git`, `.venv`, `build`, `dist`, `__pypackages__`, `_build`; `.gitignore` honoured; user level config under `XDG_CONFIG_HOME/black`.

### 6. SAFETY, EXIT CODES, EDGE CASES

Exit status: 0 success (or already formatted in `--check`), 1 would reformat (`--check`) , 123 internal error / cannot parse (`InvalidInput`), 2 usage error. `--fast` skips the equivalence and stability asserts. Edge cases: files with mixed `\r\n`/`\n` keep the first newline style; empty file stays empty; form feeds preserved only on their own line (preview); `# fmt: off` regions inside brackets; deeply nested expressions hit the recursion limit and are reported as errors; a line that cannot be split stays long (no error).

### 7. PLATFORM AND SECURITY

Reading files follows symlinks only inside the project root unless `--force-exclude` covers them; parallel formatting with `ProcessPoolExecutor` (`-W`), cache file per version under the user cache dir (key: size and mtime, `Cache.get_file_data`). `blackd` binds to localhost by default and has no authentication: do not expose it. Formatting executes no code, but unsafe `--fast` can silently change semantics if a bug exists; safe mode guards by comparing ASTs.

### 8. REVERSE ENGINEERED CONVERTED DESIGN (Vetra)

The line model is a record `BlackLine { depth, leaf_start, leaf_end, has_magic_comma }` over an arena of token ranges; decisions are small pure functions.

```vtra
$lang: 1;
$import: $std::devtools::code_quality;   # facade vpi.vtra
$const: uint64 CODE_FORMAT_DEFAULT_LINE_LENGTH <- 88;
$const: int64 ERR_CODE_FORMAT_INVALID_PREFIX <- 11669;
$const: int64 ERR_CODE_FORMAT_NOT_IMPLEMENTED <- 11673;

$fn:"code_format_line_fits"(&[uint8] line, uint64 limit) -> uint64 { ... }
$fn:"code_format_magic_trailing_comma"(&[uint8] text) -> uint64 { ... }
$fn:"code_format_blank_lines"(uint64 depth, uint64 is_def, uint64 prev_is_decorator, uint64 user_blank) -> uint64 { ... }
$fn:"code_format_normalize_prefix"(&[uint8] prefix, &[uint8] out, &uint64 len) -> int64 { ... }

$fn:"code_format_format_str"(&[uint8] src, uint64 mode, &[uint8] out, &uint64 len) -> int64;   # ERR_CODE_FORMAT_CANNOT_PARSE, ERR_CODE_FORMAT_BUFFER_TOO_SMALL
$fn:"code_format_main"(&[uint8] argv, &uint64 exit_code) -> int64;                              # exit 0, 1 (ERR_CODE_FORMAT_WOULD_REFORMAT), 123
```

Mode becomes an integer handle of a record in the caller's arena; `NothingChanged` is the status `0` with an unchanged length, `InvalidInput` is `ERR_CODE_FORMAT_CANNOT_PARSE`.

### 9. REAL CODE

Module `vetra/std/devtools/code_quality/` (band E11668..E11675). Checklist in `GAPS.md`:

| Name | Status | Reason |
| :--- | :--- | :--- |
| line length and fit test | built | `code_format_line_fits` (UTF-8 lead bytes; wide characters not modelled) |
| magic trailing comma | subset | `code_format_magic_trailing_comma`, no string or comment skipping |
| blank line rules | subset | `code_format_blank_lines`, no overload/comment rules |
| string prefix normalisation | built | `code_format_normalize_prefix` |
| `format_str`, `format_file_contents`, `format_file_in_place`, asserts, `main` | stub | parser, splitter, files; `ERR_CODE_FORMAT_NOT_IMPLEMENTED` |
| `Mode`, enums, cache, `blackd` | out-of-scope | dataclasses, cache dir, network daemon |

### 10. EQUIVALENT FEATURES

| Capability | Python | Rust | Vetra |
| :--- | :--- | :--- | :--- |
| Canonical formatter | `black` | `ruff format` | `code_format_format_str` (stub) |
| Import sorting | `isort` | `ruff` (I rules) | see `std-devtools-code-quality-library.md` |
| Trees | `blib2to3`, `ast`, `libcst` | `ruff_python_parser` | see `std-devtools-source-parsing-library.md`, `std-devtools-source-parsing-library.md` |

### 11. EXPORT DECLARATIONS ($export)

```vtra
$export: { ERR_CODE_FORMAT_INVALID_INPUT, ERR_CODE_FORMAT_INVALID_PREFIX, ERR_CODE_FORMAT_BUFFER_TOO_SMALL, ERR_CODE_FORMAT_CANNOT_PARSE, ERR_CODE_FORMAT_WOULD_REFORMAT,
    ERR_CODE_FORMAT_NOT_IMPLEMENTED, CODE_FORMAT_DEFAULT_LINE_LENGTH, code_format_line_fits, code_format_magic_trailing_comma, code_format_blank_lines, code_format_normalize_prefix,
    code_format_format_str, code_format_format_file_contents, code_format_format_file_in_place, code_format_assert_equivalent, code_format_assert_stable, code_format_main };
```

---

## PART 6: IDENTIFIER SPELL (module part `identifier_spell`, converted from typos)

- **NOTE**: This specification defines **`$std::devtools::code_quality`**, a member module of the [`std-devtools`](std-devtools-library.md) package (registered in **`$default`** via `at $env:$path::$default <- "std.devtools.code_quality" get .`). It is the reverse engineered and converted design of the Rust tool `typos` (crate-ci/typos: low false positive source code spell checker working on identifiers and words).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Statuses are `int64` (0 success, else `ERR_IDENTIFIER_SPELL_*`); results travel in out parameters.
- **NOTE**: Dictionaries (generated word tables), file walking and the config reader need files and maps; the identifier splitter, locale and format parsing, ignore of hex-like tokens and the exit status are built.

#### Table of contents

1. Purpose and architecture
2. Public surface (options, configuration keys, crates)
3. Internals (tokenizer, identifier splitting, dictionary, fixes)
4. Edge cases, platform and security notes
5. Converted design in Vetra syntax
6. Real code
7. Export declarations (`$export`)

---

### 1. PURPOSE AND ARCHITECTURE

`typos` finds misspellings in source files and file names. It is a Cargo workspace: `typos-cli` (binary, option parsing, walking, reporting), `typos` (library: `check_str`, `check_bytes`, `Parser`, `Tokenizer`, `Dictionary` trait, `Typo`, `Status`), `typos-dict` (generated lookup of known typos), `typos-vars` (locale variants, for example colour/color), `typos-git` helpers and `varcon` data.

Pipeline:

1. **Walk**: `ignore::WalkBuilder` honours `.gitignore`, `.ignore`, global ignores, hidden-file rules and `files.extend-exclude`; `--file-list` and explicit files bypass walking.
2. **Per file config**: the nearest `_typos.toml`/`typos.toml`/`.typos.toml`/`pyproject.toml [tool.typos]` chain is merged with `[type.<lang>]` overrides by glob (for example `[type.po] extend-glob = ["*.po"]`, `check-file = false`).
3. **Bytes to text**: binary files (NUL in the first bytes) are skipped unless `binary = true`; invalid UTF-8 is handled lossily with `unicode` option.
4. **Tokenize**: `Tokenizer::parse_str` extracts *identifiers* (runs of letters, digits, `_`, plus the `'` rules for contractions) and hands each to the `Dictionary`. UUIDs, hex, base64 blobs, emails and URLs are recognised and skipped.
5. **Lookup**: `Dictionary::correct_ident(identifier)` first (so `extend-identifiers` and exact table hits win), then identifiers are split into *words* and `correct_word(word)` is queried per word, the lookup being on the lowercase form with the original case re-applied.
6. **Report/fix**: formats `long` (default, with context and caret), `brief` (`path:line:col: typo -> fix`), `json` (one object per typo), `silent`; `-w` writes the single unambiguous fix, `--diff` prints a patch.
7. **Exit**: `0` clean (typos fixed with `-w` do not count), `2` typos found, `1` for errors.

### 2. PUBLIC SURFACE

#### 2.1 Command line

`typos [PATH ...]`, `--file-list FILE`, `--format silent|brief|long|json`, `-w/--write-changes`, `--diff`, `--exclude GLOB`, `--hidden`, `--no-ignore`, `--no-ignore-dot`, `--no-ignore-global`, `--no-ignore-parent`, `--no-ignore-vcs`, `--force-exclude`, `-c/--config FILE`, `--isolated`, `--locale en|en-us|en-gb|en-ca|en-au`, `--no-check-filenames`, `--no-check-files`, `--no-unicode`, `--binary`, `--threads N` (`-j`), `--color auto|always|never`, `-v`, `-q`, `--version`, `--dump-config`, `--type-list`, `--write-config`, `--identifiers`, `--words`.

#### 2.2 Configuration keys

`[files]` `extend-exclude`, `ignore-hidden`, `ignore-files`, `ignore-dot`, `ignore-vcs`, `ignore-global`, `ignore-parent`; `[default]` `binary`, `check-filename`, `check-file`, `unicode`, `locale`, `extend-ignore-re`, `extend-ignore-identifiers-re`, `extend-ignore-words-re`, `extend-identifiers` (table `ident = "fix"` or `ident = "ident"` to accept), `extend-words`; `[type.NAME]` the same keys plus `extend-glob`. Mapping a word to itself marks it as correct.

#### 2.3 Library names

`typos::Typo`, `typos::Status` (`Valid`, `Invalid`, `Corrections(Vec)`), `typos::Dictionary` (`correct_ident`, `correct_word`), `typos::tokens::{Tokenizer, TokenizerBuilder, Identifier, Word, Case}` (`Case::{None, Lower, Upper, Title}`), `typos::report::{Report, Message, Typo, PathContext, BrokenFile, ...}`, `typos::check_str`, `check_bytes`, `check_path`, `check_file`, `check_filename`, `check_reader`, `ParserBuilder`.

### 3. INTERNALS

#### 3.1 Identifier splitting (`Identifier::split`)

An identifier is split into words at: underscores and any non letter; every transition from a lower case letter to an upper case letter (`fooBar` -> `foo`, `Bar`); the last upper case letter of an upper case run when a lower case letter follows (`HTTPServer` -> `HTTP`, `Server`); digits, which are boundaries and never part of a word (`foo2bar` -> `foo`, `bar`). Each word has a `Case`: Lower (`foo`), Title (`Foo`), Upper (`FOO`, acronym) or None. Words shorter than the minimum length (2) are skipped.

#### 3.2 Corrections and case

A dictionary hit stores the lowercase correction list; `Case` is re-applied: Lower keeps lowercase, Title capitalizes the first letter, Upper upper-cases all. `Status::Corrections` with several entries are reported but never auto-written; `Status::Invalid` means the word is a typo without a known fix.

#### 3.3 Locale

`--locale` selects which regional spelling variants are *typos*: `en` accepts all, `en-us` flags British spellings, `en-gb` flags American ones, `en-ca`, `en-au` follow their own tables.

#### 3.4 Ignored tokens

Hex strings (`[0-9a-fA-F]` runs of length at least 8, with `0x` prefix), UUIDs, base64 over 90 characters, URLs and e-mail addresses are skipped before lookup.

#### 3.5 Exit status

`0` nothing found; `2` at least one typo remains after filtering; `1` for fatal errors; with `-w` the fixed typos do not count.

### 4. EDGE CASES, PLATFORM, SECURITY

- Non ASCII identifiers are split by the Unicode categories in the original; this module is ASCII only.
- `extend-ignore-re` runs on whole lines before tokenizing; word level regexes run after splitting.
- Windows paths use `\`; globs are normalised to `/`.
- Large files are processed in streaming chunks; files above a size limit may be skipped by configuration.
- Security: read only unless `-w`; `-w` rewrites files atomically through a temporary file.

### 5. CONVERTED DESIGN IN VETRA SYNTAX

```vetra
$import: $std::devtools::code_quality;

$fn:"identifier_spell_next_word"(&[uint8] ident, uint64 from, &uint64 start, &uint64 end, &uint64 case_kind) -> uint64 { ... }
$fn:"identifier_spell_word_count"(&[uint8] ident) -> uint64 { ... }
$fn:"identifier_spell_looks_like_hex"(&[uint8] token) -> uint64 { ... }
$fn:"identifier_spell_locale_parse"(&[uint8] text, &uint64 locale) -> int64 { ... }      # en en-us en-gb en-ca en-au
$fn:"identifier_spell_format_parse"(&[uint8] text, &uint64 format) -> int64 { ... }      # silent brief long json
$fn:"identifier_spell_exit_code"(uint64 remaining) -> uint64 { ... }

$fn:"identifier_spell_check_path"(&[uint8] path, &uint64 found) -> int64 { $ret ERR_IDENTIFIER_SPELL_NOT_IMPLEMENTED; }
$fn:"identifier_spell_correct_word"(&[uint8] word, &[uint8] out, &uint64 len) -> int64 { $ret ERR_IDENTIFIER_SPELL_NOT_IMPLEMENTED; }
```

### 6. REAL CODE

Folder `vetra/std/devtools/code_quality/` (facade `vpi.vtra`, parts `errors`, `logic`, `stubs`; band 11736..11743). Checklist summary (full table in `GAPS.md`): built 6 (`identifier_spell_next_word`, `identifier_spell_word_count`, `identifier_spell_looks_like_hex`, `identifier_spell_locale_parse`, `identifier_spell_format_parse`, `identifier_spell_exit_code`), subset 2 (ASCII identifiers; hex rule only), stub 5 (`identifier_spell_check_path`, `identifier_spell_correct_word`, `identifier_spell_write_fixes`, `identifier_spell_load_config`, `identifier_spell_main`), out-of-scope 5 (generated dictionaries, varcon locale tables, walker with ignore files, regex options, reporters).

### 7. EXPORT DECLARATIONS (`$export`)

```vetra
$export: {
    $fn: { identifier_spell_next_word, identifier_spell_word_count, identifier_spell_looks_like_hex, identifier_spell_locale_parse, identifier_spell_format_parse,
           identifier_spell_exit_code, identifier_spell_check_path, identifier_spell_correct_word, identifier_spell_write_fixes, identifier_spell_load_config, identifier_spell_main };
}
```

---

## PART 7: WORD SPELL (module part `word_spell`, converted from codespell)

- **NOTE**: This specification defines **`$std::devtools::code_quality`**, a member module of the [`std-devtools`](std-devtools-library.md) package (registered in **`$default`** via `at $env:$path::$default <- "std.devtools.code_quality" get .`). It is the reverse engineered and converted design of the Python tool `codespell` (dictionary based misspelling finder and fixer for source code).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Statuses are `int64` (0 success, else `ERR_WORD_SPELL_*`); results travel in out parameters.
- **NOTE**: The dictionaries and file walking need files and hash maps; the word scanner, case rule, dictionary line parser, ignore list match and exit status are built.

#### Table of contents

1. Purpose and architecture
2. Public surface (options, configuration keys, dictionaries)
3. Internals (word extraction, lookup, case fixing, writing)
4. Edge cases, platform and security notes
5. Converted design in Vetra syntax
6. Real code
7. Export declarations (`$export`)

---

### 1. PURPOSE AND ARCHITECTURE

`codespell` compares the words of text files against a dictionary of *common misspellings* (not a full word list, so false positives stay low). Each dictionary line is `misspelling->fix[, fix2 ...][,]`. The program loads the selected built-in dictionaries (`clear`, `rare`, `informal`, `usage`, `code`, `names`, `en-GB_to_en-US`) and user dictionaries into a `misspellings` mapping (lowercase word -> `Misspelling(data, fix, reason)`), then scans files line by line.

Pipeline:

1. `main(*args)`: `parse_options` (argparse), read the config (`setup.cfg`, `tox.ini`, `.codespellrc`, `pyproject.toml [tool.codespell]`), build the dictionary and the ignore sets (`-I`, `-L`, `--ignore-regex`, `--uri-ignore-words-list`).
2. For every path (recursively; `--skip` globs; hidden files skipped unless `-H`), `parse_file` reads the file (encoding detected by `chardet` when `-e`), skips binary files, and for each line extracts words and looks them up.
3. A hit is reported `file:line: word ==> fix1, fix2`; with `-w` the first fix is written back when the entry is unambiguous; `-i` asks interactively.
4. The exit status is the number of misspellings found (0 means clean).

### 2. PUBLIC SURFACE

#### 2.1 Command line

`-d/--disable-colors`, `-c/--count`, `-C/--after-context`, `-B/--before-context`, `-A`, `-D/--dictionary FILE` (repeatable, `-` = builtin), `--builtin LIST`, `-e/--hard-encoding-detection`, `-f/--check-filenames`, `-F/--check-regex`, `-H/--check-hidden`, `-I/--ignore-words FILE`, `-L/--ignore-words-list LIST`, `--ignore-multiline-regex`, `-r/--regex RE`, `-R/--ignore-regex RE`, `-S/--skip GLOBS`, `-x/--exclude-file FILE`, `-i/--interactive N`, `-q/--quiet-level N`, `-s/--summary`, `-w/--write-changes`, `--uri-ignore-words-list`, `--stdin-single-line`, `--config FILE`, `--toml FILE`, `-V/--version`, `-h/--help`.

#### 2.2 Configuration keys

Section `[codespell]` of INI files and `[tool.codespell]` of TOML: `skip`, `count`, `quiet-level`, `ignore-words`, `ignore-words-list`, `ignore-regex`, `check-filenames`, `check-hidden`, `builtin`, `dictionary`, `write-changes`, `uri-ignore-words-list`, `regex`, `interactive`, `summary`.

#### 2.3 Dictionary line format

`misspelling->fix`, `misspelling->fix1, fix2` (several candidates: never auto written), `misspelling->fix1, fix2, reason` where a trailing comma after the candidates opens a reason text and also forbids auto fix. Lines are lowercase; a `#` line is a comment; encodings are UTF-8.

#### 2.4 Library names

`codespell_lib.main`, `_codespell.parse_options`, `build_dict`, `build_ignore_re`, `build_uri_ignore_re`, `parse_file`, `parse_lines`, `fix_case`, `extract_words`, `ask_for_word_fix`, `is_hidden`, `is_text_file`, `FileOpener`, `Summary`, `TermColors`, `QuietLevels`, `Misspelling`, `EXIT_STATUS_*`, `word_regex_def`, `regex_ignore_words`.

### 3. INTERNALS

#### 3.1 Word extraction

Default word regex `[\w\-'’]+`: letters, digits, underscore, hyphen, apostrophe. `extract_words(text, word_regex, ignore_word_regex)` first blanks out text matched by the ignore regex (URLs, hashes), then collects the matches. Lookup uses the lowercase of the word; a word is also tried without a trailing apostrophe suffix.

#### 3.2 Case fixing (`fix_case`)

The replacement takes the case style of the matched word: all lower case -> lower; all upper case -> upper; first letter upper followed by lower -> capitalized (rest lowered); any other mix -> the dictionary spelling unchanged.

#### 3.3 Ignoring

`-I` and `-L` give lowercase words never reported (compare case-insensitively); `--ignore-regex` blanks text before extraction; `--uri-ignore-words-list` applies only inside URIs; `--skip` globs prune files; `# codespell:ignore word` markers (recent versions) skip a word on that line.

#### 3.4 Writing

With `-w` the file is rewritten line by line replacing `word` by `fix` only for entries with exactly one fix and no reason, preserving line endings and encoding; filenames are renamed with `-f -w`.

#### 3.5 Exit status

The exit code is the number of misspellings found (capped by the OS at 255), `EXIT_STATUS_ERROR` 1 for usage and configuration errors when nothing was found.

### 4. EDGE CASES, PLATFORM, SECURITY

- Hyphenated words are looked up whole and by parts.
- Words with digits (`b2b`) are looked up as is.
- Windows line endings are preserved; byte order marks are stripped before reading.
- Large binary files are detected by a NUL byte in the first 1024 bytes.
- Security: file contents are only read; `-w` is the sole writer and it keeps a `.bak` only when asked.

### 5. CONVERTED DESIGN IN VETRA SYNTAX

```vetra
$import: $std::devtools::code_quality;

$fn:"word_spell_next_word"(&[uint8] text, uint64 from, &uint64 start, &uint64 end) -> uint64 { ... }   # 1 found
$fn:"word_spell_case_kind"(&[uint8] word) -> uint64 { ... }                      # 0 lower, 1 title, 2 upper, 3 mixed
$fn:"word_spell_apply_case"(uint64 kind, &[uint8] fix, &[uint8] out, &uint64 len) -> int64 { ... }
$fn:"word_spell_word_in_list"(&[uint8] list, &[uint8] word) -> uint64 { ... }    # case-insensitive comma list
$fn:"word_spell_dict_entry"(&[uint8] line, &uint64 arrow, &uint64 fixes, &uint64 has_reason) -> int64 { ... }
$fn:"word_spell_exit_code"(uint64 found) -> uint64 { ... }

$fn:"word_spell_check_file"(&[uint8] path, &uint64 found) -> int64 { $ret ERR_WORD_SPELL_NOT_IMPLEMENTED; }
$fn:"word_spell_load_dictionary"(&[uint8] path) -> int64 { $ret ERR_WORD_SPELL_NOT_IMPLEMENTED; }
```

#### 5.1 Worked example

Line `The quik brown Fox, DEFENITELY lazy` against the entries `quik->quick`, `defenitely->definitely`: the scanner yields the words `The`, `quik`, `brown`, `Fox`, `DEFENITELY`, `lazy` (the comma is a separator). Lookup is on the lowercase form. `quik` has case kind 0 so the fix is `quick`; `DEFENITELY` has case kind 2 so the fix becomes `DEFINITELY`. A title case hit such as `Teh` becomes `The`, a mixed case word such as `tEh` keeps the dictionary spelling `the`. The exit status of the run is the number of hits, here 2.

### 6. REAL CODE

Folder `vetra/std/devtools/code_quality/` (facade `vpi.vtra`, parts `errors`, `logic`, `stubs`; band 11728..11735). Checklist summary (full table in `GAPS.md`): built 6 (`word_spell_next_word`, `word_spell_case_kind`, `word_spell_apply_case`, `word_spell_word_in_list`, `word_spell_dict_entry`, `word_spell_exit_code`), subset 2 (word regex ASCII only; reason text not extracted), stub 4 (`word_spell_check_file`, `word_spell_load_dictionary`, `word_spell_write_changes`, `word_spell_main`), out-of-scope 5 (built-in dictionaries, chardet detection, interactive prompts, `Summary` colours, config readers).

### 7. EXPORT DECLARATIONS (`$export`)

```vetra
$export: {
    $fn: { word_spell_next_word, word_spell_case_kind, word_spell_apply_case, word_spell_word_in_list, word_spell_dict_entry,
           word_spell_exit_code, word_spell_check_file, word_spell_load_dictionary, word_spell_write_changes, word_spell_main };
}
```

---

## PART 8: COMPLEXITY GATE (module part `complexity_gate`, converted from xenon)

- **NOTE**: This specification defines **`$std::devtools::code_quality`**, a member module of the [`std-devtools`](std-devtools-library.md) package (registered in **`$default`** via `at $env:$path::$default <- "std.devtools.code_quality" get .`). It is the reverse engineered and converted design of the Python tool `xenon`, a monitoring layer over `radon` that fails a build when code complexity exceeds configured ranks.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Statuses are `int64` (0 success, else `ERR_COMPLEXITY_GATE_*`); results travel in out parameters.
- **NOTE**: The rank tables come from the `radon` module (`$import: $sd::complexity_metrics;`), so the two cannot drift apart. Source analysis is a stub there and here; the threshold policy is built.

#### Table of contents

1. Purpose and architecture
2. Public surface (options, exit status, library names)
3. Internals (analysis, thresholds, messages)
4. Edge cases, platform and security notes
5. Converted design in Vetra syntax
6. Real code
7. Export declarations (`$export`)

---

### 1. PURPOSE AND ARCHITECTURE

`xenon` is a small program: it asks `radon` for the complexity blocks of every Python file under the given paths and compares three aggregates with ranks supplied on the command line:

1. **absolute**: the worst single block (function, method, class) must not be ranked above `--max-absolute`;
2. **modules**: the average complexity of the blocks of every module must not be ranked above `--max-modules`;
3. **average**: the average over all blocks of the whole run must not be ranked above `--max-average`.

Only the options that were given are enforced. The process exits `1` when any infringement was found (and logs one line per infringement), else `0`. It is meant for continuous integration; the ranks are the same letters as `radon cc` (A best .. F worst).

Structure: `xenon.core` (`analyze`, `find_infringements`, `Infringement` messages), `xenon.repository` (legacy remote source, not part of the converted design), `xenon.__main__` (`main`, argument parsing with `argparse`, logging).

### 2. PUBLIC SURFACE

#### 2.1 Command line

`xenon [options] PATH...` with `-a/--max-absolute RANK`, `-m/--max-modules RANK`, `-b/--max-average RANK`, `-e/--exclude GLOBS` (comma separated, matched against file paths), `-i/--ignore DIRS` (directory names skipped while walking), `--no-assert` (asserts do not count towards complexity), `-v/--version`, `-h/--help`. A rank is one letter `A`..`F`, case insensitive; other values are a usage error.

#### 2.2 Exit status

`0` all enforced thresholds met, `1` at least one infringement or a usage error.

#### 2.3 Library names

`xenon.core.analyze(paths, exclude=None, ignore=None, no_assert=False)` returns the per file complexity results; `xenon.core.find_infringements(cc_data, args)` returns the list of messages; `xenon.core.Infringement`-style messages: `block "<name>:<line>" has a rank of <R>`, `module '<path>' has a rank of <R>`, `total average complexity is ranked <R>`; `xenon.main(args=None)`; helpers `xenon.core.cc_rank`, `average_complexity` re-exported from `radon.complexity`.

### 3. INTERNALS

#### 3.1 Analysis

`analyze` walks the paths with `radon.cli.tools.iter_filenames` (so `--exclude`/`--ignore` behave as in radon), runs `radon.cli.harvest.CCHarvester` and keeps for each file the list of blocks `(name, lineno, complexity)`. Files that fail to parse are logged and skipped.

#### 3.2 Thresholds

For every block `rank(cc) > max_absolute` is an infringement. For every file the module value is `average_complexity(blocks)` (sum of block complexities over the block count; a module with no blocks is skipped); `cc_rank(avg) > max_modules` is an infringement. The run value is the average over all blocks; `cc_rank(avg) > max_average` is an infringement. Ranks compare as letters (`B > A`). The average is a real number and boundaries are applied to the real value (5.4 is B, 5.0 is A); this module scales averages by 100 and rounds *up*, which keeps `exactly on the boundary` in the better rank and anything above it in the worse one.

#### 3.3 Messages

One message per infringement, blocks first in file order, then modules, then the run average. Messages are logged at error level.

### 4. EDGE CASES, PLATFORM, SECURITY

- A tree without Python files yields no blocks: no infringement (average of nothing is not computed).
- Option ranks lower than the actual ranks of trivial code (`-a A` with a function of complexity 6) fail at once.
- Notebooks are not scanned unless radon converts them.
- Windows paths work through `iter_filenames`.
- Security: no code is executed.

### 5. CONVERTED DESIGN IN VETRA SYNTAX

```vetra
$import: $sd::complexity_metrics;
$import: $std::devtools::code_quality;

$fn:"complexity_gate_rank_parse"(&[uint8] text, &uint64 rank) -> int64 { ... }                 # "B" -> 1
$fn:"complexity_gate_average_x100"(uint64 total_cc, uint64 blocks, &uint64 avg100) -> int64 { ... }
$fn:"complexity_gate_check"(uint64 max_abs, uint64 max_mod, uint64 max_avg,
                  uint64 worst_block_cc, uint64 worst_module_avg100, uint64 run_avg100, &uint64 mask) -> int64 { ... }
$fn:"complexity_gate_exit_code"(uint64 mask) -> uint64 { ... }

$fn:"complexity_gate_analyze"(&[uint8] path, &uint64 blocks) -> int64 { $ret ERR_COMPLEXITY_GATE_NOT_IMPLEMENTED; }
```

A rank bound of 6 (or more) disables a threshold, which models an option that was not given. The mask has bit 0 absolute, bit 1 modules, bit 2 average.

#### 5.1 Worked example

A tree has three modules whose blocks have complexities `{3, 4}`, `{7}` and `{12, 2, 2}`. Run `xenon -a C -m B -b A`:

| Aggregate | Value | Rank | Limit | Result |
| :--- | :--- | :--- | :--- | :--- |
| worst block | 12 | C | C | kept (not above) |
| module averages | 3.5, 7.0, 5.33 | A, B, B | B | kept |
| run average | 29 / 6 = 4.83 | A | A | kept |

Now the third module gets a block of 15: the worst block is still C, the module average becomes 7.75 (B), the run average 32 / 6 = 5.33 which is B, above `A`: bit 2 of the mask is set, `complexity_gate_exit_code` returns 1 and the report names `total average complexity is ranked B`. In Vetra terms the call is `complexity_gate_average_x100(32, 6, &avg)` giving 534 (5.33 rounded up) and `complexity_gate_check(2, 1, 0, 15, 775, avg, &mask)` giving mask 4.

#### 5.2 Rank arithmetic notes

The thresholds are the closed upper bounds 5, 10, 20, 30, 40 (rank A..E) and anything above 40 is F; the scaled variants multiply them by 100. Because the module average is a ratio, a module with one block of complexity 6 is already B while a module with blocks 5 and 6 averages 5.5 which is also B; two blocks 5 and 5 give exactly 5.0 and stay A. The rounding up to hundredths can only move a value that lies strictly between two hundredths across a boundary in the conservative direction, never in the lenient one.

#### 5.3 Integration points

The radon module supplies the data (`complexity_metric_cyclomatic_total` for each block, `complexity_metric_average` once the visitors exist); xenon only decides. A continuous integration step is therefore `complexity_gate_analyze` then `complexity_gate_check` then `complexity_gate_exit_code`; until the analysis stub is replaced the same three numbers can be supplied by hand, which is how the module is tested.

### 6. REAL CODE

Folder `vetra/std/devtools/code_quality/` (facade `vpi.vtra`, parts `errors`, `logic`, `stubs`; band 11760..11767). It imports `$sd::complexity_metrics` for `complexity_metric_cyclomatic_rank` and `complexity_metric_cyclomatic_rank_x100`. Checklist summary (full table in `GAPS.md`): built 4 (`complexity_gate_rank_parse`, `complexity_gate_average_x100`, `complexity_gate_check`, `complexity_gate_exit_code`), stub 4 (`complexity_gate_analyze`, `complexity_gate_find_infringements`, `complexity_gate_main`, `complexity_gate_messages`), out-of-scope 3 (argparse layer, logging, legacy repository source).

### 7. EXPORT DECLARATIONS (`$export`)

```vetra
$export: {
    $fn: { complexity_gate_rank_parse, complexity_gate_average_x100, complexity_gate_check, complexity_gate_exit_code,
           complexity_gate_analyze, complexity_gate_find_infringements, complexity_gate_main, complexity_gate_messages };
}
```

---

## PART 9: COMPLEXITY METRIC (module part `complexity_metric`, converted from radon)

- **NOTE**: This specification defines **`$std::devtools::code_quality`**, a member module of the [`std-devtools`](std-devtools-library.md) package (registered in **`$default`** via `at $env:$path::$default <- "std.devtools.code_quality" get .`). It is the reverse engineered and converted design of the Python package `radon` (cyclomatic complexity, raw metrics, maintainability index and Halstead metrics).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Statuses are `int64` (0 success, else `ERR_COMPLEXITY_METRIC_*`); results travel in out parameters.
- **NOTE**: The AST visitors, tokenizer based raw analysis of arbitrary Python and the logarithmic formulas (Halstead volume, maintainability index) need the Python front end or floating point. The cyclomatic formula, rank tables, a line based raw counter and the maintainability rank are built.

#### Table of contents

1. Purpose and architecture
2. Public surface (commands, options, configuration keys, API)
3. Internals (visitors, formulas, ranks)
4. Edge cases, platform and security notes
5. Converted design in Vetra syntax
6. Real code
7. Export declarations (`$export`)

---

### 1. PURPOSE AND ARCHITECTURE

`radon` computes four families of metrics on Python source:

1. **Cyclomatic complexity (CC)**: `radon.visitors.ComplexityVisitor` walks the AST and produces `Function`/`Class` blocks with a complexity number each; `radon.complexity` ranks and sorts them.
2. **Raw metrics**: `radon.raw.analyze(source)` tokenizes with `tokenize` and counts LOC, LLOC, SLOC, comments, multi-line strings and blank lines.
3. **Maintainability index (MI)**: `radon.metrics.mi_visit` combines Halstead volume, total CC and SLOC.
4. **Halstead**: `radon.metrics.h_visit` counts operators/operands from the AST (`HalsteadVisitor`) per module and per function.

`radon.cli` wires these to `cc`, `raw`, `mi`, `hal` commands through `harvest` classes that gather per-file results and format them as text, JSON, Markdown, XML or Code Climate issues. `xenon` is a thin policy layer over the CC harvester (see [`std-devtools-code-quality-library`](std-devtools-code-quality-library.md)).

### 2. PUBLIC SURFACE

#### 2.1 Commands and options

`radon cc PATH...`: `-a/--average`, `-s/--show-complexity`, `-m/--min RANK`, `-x/--max RANK`, `-e/--exclude GLOBS`, `-i/--ignore DIRS`, `-n/--no-assert`, `-o/--order SCORE|LINES|ALPHA`, `-j/--json`, `--md`, `--xml`, `--codeclimate`, `-t/--total-average`, `--show-closures`. `radon raw PATH...`: `-s/--summary`, `-j`, `-e`, `-i`. `radon mi PATH...`: `-m/--min`, `-x/--max`, `-s/--show`, `-j`, `--multi/--no-multi`, `--sort`, `-e`, `-i`. `radon hal PATH...`: `-f/--functions`, `-j`, `-e`, `-i`. Configuration in `radon.cfg`, `setup.cfg`, `tox.ini` section `[radon]`: `exclude`, `ignore`, `cc_min`, `cc_max`, `no_assert`, `show_closures`, `average`, `total_average`, `order`, `show_complexity`, `multi`, `sort`.

#### 2.2 Library API

`radon.complexity`: `cc_visit(code, **kw)`, `cc_visit_ast(ast_node, **kw)`, `cc_rank(cc)`, `average_complexity(blocks)`, `sorted_results(blocks, order)`, `add_inner_blocks(blocks)`, constants `SCORE`, `LINES`, `ALPHA`. `radon.visitors`: `ComplexityVisitor` (`from_code`, `from_ast`, `functions`, `classes`, `blocks`, `complexity`, `total_complexity`, `functions_complexity`, `classes_complexity`), `HalsteadVisitor`, `Function`, `Class`, `GET_COMPLEXITY`, `code2ast`, `dfs`. `radon.raw`: `analyze`, `Module` (loc, lloc, sloc, comments, multi, blank, single_comments), `_generate`, `_split`. `radon.metrics`: `mi_visit`, `mi_compute`, `mi_rank`, `h_visit`, `h_visit_ast`, `halstead_visitor_report`, `Halstead`, `HalsteadReport`, `MI_RANKS`. `radon.cli`: `cc`, `raw`, `mi`, `hal`, `Config`, `log`, `log_list`, `log_result`; `radon.cli.harvest`: `Harvester`, `CCHarvester`, `RawHarvester`, `MIHarvester`, `HCHarvester`; `radon.cli.tools`: `iter_filenames`, `explore_directories`, `cc_to_dict`, `raw_to_dict`, `dict_to_xml`, `dict_to_codeclimate_issues`, `get_remediation_points`, `strip_ipython`, `get_content`.

### 3. INTERNALS

#### 3.1 Cyclomatic complexity

A block starts at 1. Added per construct: `if`/`elif` (an `elif` is a nested `If`) +1; `for`/`while`/`async for` +1 and +1 more when the loop has an `else`; `except` handler +1 each; `try` with an `else` +1; `assert` +1 (not with `--no-assert`); comprehension: +1 per generator and +1 per `if` filter; boolean operation: operands minus one; conditional expression +1; `lambda` +1; `match` case +1. `with` and `finally` add nothing. Closures are blocks of their own, nested complexity is *not* added to the parent unless `--show-closures` reporting is used.

Rank table: A 1-5, B 6-10, C 11-20, D 21-30, E 31-40, F 41 and above. Average complexity is the sum of block complexities divided by block count; the rank of a non integer average uses the same boundaries on the real value (5.4 is B).

#### 3.2 Raw metrics

LOC every physical line; blank lines with only whitespace; single comments lines whose first non blank character is `#`; multi counts lines belonging to triple quoted strings that stand alone as a statement (docstrings); SLOC the remaining source lines; LLOC logical lines from the token stream (statements, not physical lines). The line classifier of this module reproduces LOC, SLOC, comment, multi and blank counts for source without strings spanning lines other than docstrings; LLOC needs the tokenizer.

#### 3.3 Halstead and maintainability index

Operators and operands are counted by `HalsteadVisitor`; `h1`, `h2` distinct, `N1`, `N2` totals; vocabulary `h = h1 + h2`, length `N = N1 + N2`, volume `V = N * log2(h)`, difficulty `D = h1/2 * N2/h2`, effort `E = D * V`, time `E/18`, bugs `V/3000`. Maintainability index `MI = max(0, 100 * (171 - 5.2 ln V - 0.23 G - 16.2 ln SLOC + 50 sin(sqrt(2.4 C))) / 171)` where `G` is total complexity and `C` the comment ratio (the sine term only with `--multi`). Ranks: A above 19, B 10..19, C 0..9.

### 4. EDGE CASES, PLATFORM, SECURITY

- Files that fail to parse produce an error record and do not stop the run.
- IPython notebooks are converted by `strip_ipython` (magics removed) before analysis.
- Nested functions and methods get qualified names `Class.method`; decorators do not change complexity.
- `async` constructs count as their synchronous forms.
- Windows paths are normalised by `iter_filenames`.
- Security: radon parses and never runs the code under analysis.

### 5. CONVERTED DESIGN IN VETRA SYNTAX

```vetra
$import: $std::devtools::code_quality;

$fn:"complexity_metric_cyclomatic_total"(&[uint64] counts, &uint64 cc) -> int64 { ... }          # 11 construct counts -> 1 + sum
$fn:"complexity_metric_cyclomatic_rank"(uint64 cc, &uint64 rank) -> int64 { ... }                # 0 A .. 5 F
$fn:"complexity_metric_cyclomatic_rank_x100"(uint64 cc_times_100, &uint64 rank) -> int64 { ... } # averages scaled by 100
$fn:"complexity_metric_maintainability_rank"(uint64 mi) -> uint64 { ... }                             # 0 A, 1 B, 2 C
$fn:"complexity_metric_raw_counts"(&[uint8] text, &[uint64] out) -> int64 { ... }        # loc sloc comments multi blank

$fn:"complexity_metric_cyclomatic_visit"(&[uint8] source, &uint64 blocks) -> int64 { $ret ERR_COMPLEXITY_METRIC_NOT_IMPLEMENTED; }
$fn:"complexity_metric_halstead"(&[uint8] source, &[uint64] out) -> int64 { $ret ERR_COMPLEXITY_METRIC_NOT_IMPLEMENTED; }
$fn:"complexity_metric_maintainability_compute"(uint64 volume, uint64 complexity, uint64 sloc, uint64 comments, &uint64 mi) -> int64 { $ret ERR_COMPLEXITY_METRIC_NOT_IMPLEMENTED; }
```

### 6. REAL CODE

Folder `vetra/std/devtools/code_quality/` (facade `vpi.vtra`, parts `errors`, `logic`, `stubs`; band 11752..11759). Checklist summary (full table in `GAPS.md`): built 5 (`complexity_metric_cyclomatic_total`, `complexity_metric_cyclomatic_rank`, `complexity_metric_cyclomatic_rank_x100`, `complexity_metric_maintainability_rank`, `complexity_metric_raw_counts`), subset 1 (raw counts without LLOC and without strings spanning lines), stub 6 (`complexity_metric_cyclomatic_visit`, `complexity_metric_halstead`, `complexity_metric_maintainability_compute`, `complexity_metric_average`, `complexity_metric_harvest`, `complexity_metric_main`), out-of-scope 6 (visitors, `tokenize`, harvest formatters, notebook stripping, Code Climate mapping, config readers).

### 7. EXPORT DECLARATIONS (`$export`)

```vetra
$export: {
    $fn: { complexity_metric_cyclomatic_total, complexity_metric_cyclomatic_rank, complexity_metric_cyclomatic_rank_x100, complexity_metric_maintainability_rank, complexity_metric_raw_counts,
           complexity_metric_cyclomatic_visit, complexity_metric_halstead, complexity_metric_maintainability_compute, complexity_metric_average, complexity_metric_harvest, complexity_metric_main };
}
```

---

## PART 10: IMPORT BOUNDARY (module part `import_boundary`, converted from import-linter)

- **NOTE**: This specification defines **`$std::devtools::code_quality`**, a member module of the [`std-devtools`](std-devtools-library.md) package (registered in **`$default`** via `at $env:$path::$default <- "std.devtools.code_quality" get .`). It is the reverse engineered and converted design of the Python tool `import-linter` (command `lint-imports`) together with the import graph library `grimp` it is built on.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Statuses are `int64` (0 success, else `ERR_IMPORT_BOUNDARY_*`); results travel in out parameters.
- **NOTE**: The import graph construction needs the Python front end and files; module name arithmetic, wildcard expression matching, layer rules, contract type names, ignore import matching and exit status are built.

#### Table of contents

1. Purpose and architecture
2. Public surface (command, configuration keys, contract types, library API)
3. Internals (graph, expressions, contract checks)
4. Edge cases, platform and security notes
5. Converted design in Vetra syntax
6. Real code
7. Export declarations (`$export`)

---

### 1. PURPOSE AND ARCHITECTURE

`import-linter` enforces architectural rules over the *import graph* of a Python package: which modules may (transitively) import which. Rules are *contracts* declared in configuration; `lint-imports` builds the graph once, checks every contract and prints kept/broken results with the offending import chains.

Layers:

1. **Graph** (`grimp.ImportGraph`): nodes are dotted module names, edges are direct imports (with details: importer, imported, line number, line contents). `grimp.build_graph(*packages, include_external_packages, exclude_type_checking_imports, cache_dir)` scans the source files of the root packages with a Rust scanner (`_rustgrimp`) that finds `import` statements, resolves relative imports, and records `as_packages`.
2. **Configuration** (`user_options`): `.importlinter` (INI), `setup.cfg`, `tox.ini` or `pyproject.toml [tool.importlinter]`, turned into `UserOptions` (`session_options`, `contracts_options`).
3. **Contracts** (`contracts/*`): `forbidden`, `layers`, `independence` (plus user supplied classes through `type = "dotted.path.Class"`). Each implements `check(graph, verbose) -> ContractCheck(kept, metadata)` and `render_broken_contract`.
4. **Adapters and application**: `use_cases.lint_imports` runs `read_user_options`, `create_report`, `render_report`; the CLI `lint_imports_command` maps broken contracts to exit status.

### 2. PUBLIC SURFACE

#### 2.1 Command

`lint-imports [--config PATH] [--contract ID ...] [--cache-dir DIR | --no-cache] [--debug] [--show-timings] [--verbose] [--isolated-cache]`. Exit status `0` all contracts kept, `1` at least one broken (also for invalid configuration, with a different message).

#### 2.2 Session keys

`[importlinter]`: `root_package`, `root_packages` (several, one per line), `include_external_packages` (bool), `exclude_type_checking_imports` (bool), `contract_types` (custom `name: dotted.Class`).

#### 2.3 Contract sections `[importlinter:contract:ID]`

Common: `name`, `type`, `ignore_imports` (lines `importer -> imported`, wildcards), `unmatched_ignore_imports_alerting` (`error` default, `warn`, `none`).

| Type | Keys | Rule |
| :--- | :--- | :--- |
| `forbidden` | `source_modules`, `forbidden_modules`, `allow_indirect_imports`, `as_packages` | no source module (and its descendants) may import a forbidden module, directly or via a chain unless indirect imports are allowed |
| `layers` | `layers` (highest first, `a | b` for independent siblings on one layer, `(a)` optional), `containers`, `exhaustive`, `exhaustive_ignores` | a lower layer must not import a higher layer, directly or indirectly; siblings joined with `|` must not import each other |
| `independence` | `modules`, `ignore_imports` | no listed module may import another listed one, directly or indirectly |

#### 2.4 Module and import expressions

A module expression is a dotted name, `a.b.*` (`*` exactly one part, a segment may not contain a partial wildcard in this module), or `a.**.c` (`**` one or more parts). `ModuleExpression.matches(module)` and `ImportExpression(importer, imported)` apply them. Ignore lines look like `pkg.a.* -> pkg.b.**`.

#### 2.5 Library API (grimp and contracts)

`ImportGraph` methods: `modules`, `find_children`, `find_descendants`, `find_modules_directly_imported_by`, `find_modules_that_directly_import`, `find_upstream_modules`, `find_downstream_modules`, `find_shortest_chain`, `find_shortest_chains`, `chain_exists`, `direct_import_exists`, `get_import_details`, `count_imports`, `add_module`, `add_import`, `remove_module`, `remove_import`, `squash_module`, `is_module_squashed`, `find_illegal_dependencies_for_layers`, `copy`. `import_linter.Contract`, `ContractCheck`, `fields.{Field, StringField, ListField, DirectImportField, ModuleField}`, `output` helpers, `Layer`, `Module`.

### 3. INTERNALS

#### 3.1 Descendants

A module `a.b.c` is a descendant of `a.b` and `a.b` of itself for contract purposes; `source_modules = pkg.a` therefore covers `pkg.a.x.y`. Name arithmetic is on dot boundaries (`pkg.ab` is not a descendant of `pkg.a`).

#### 3.2 Chains

Forbidden and independence contracts compute, for each (source, forbidden) pair, the shortest chain by breadth first search after removing ignored imports; layer contracts call `find_illegal_dependencies_for_layers` which sweeps layers from the bottom and records upstream reachability.

#### 3.3 Layer rule

Layers are numbered from the top (0 = highest). An import from layer `i` of something in layer `j` is illegal when `i > j` (a lower layer reaching a higher one). Within one layer with independent siblings (`a | b`) an import between different siblings is illegal.

#### 3.4 Ignored imports

Each ignore expression removes matching direct edges before checking; with alerting `error` an expression that matches nothing is itself an error.

#### 3.5 Exit status

The CLI exits `1` when `report.contains_failures`, else `0`.

### 4. EDGE CASES, PLATFORM, SECURITY

- Namespace packages need all roots listed; external packages are squashed to their top-level name.
- Type checking only imports are included unless `exclude_type_checking_imports`.
- The cache stores per-file import data keyed by mtime and size.
- Windows module paths are derived from file paths with separator conversion.
- Security: sources are scanned, never imported; custom contract types import the class named in the configuration, which is code execution of trusted configuration.

### 5. CONVERTED DESIGN IN VETRA SYNTAX

```vetra
$import: $std::devtools::code_quality;

$fn:"import_boundary_is_descendant"(&[uint8] module, &[uint8] ancestor) -> uint64 { ... }
$fn:"import_boundary_pattern_match"(&[uint8] expression, &[uint8] module, &uint64 ok) -> int64 { ... }     # * one part, ** one or more
$fn:"import_boundary_ignore_match"(&[uint8] spec, &[uint8] importer, &[uint8] imported, &uint64 ok) -> int64 { ... }   # "a.* -> b.**"
$fn:"import_boundary_layer_violation"(uint64 importer_layer, uint64 imported_layer, uint64 independent_siblings, uint64 same_module) -> uint64 { ... }
$fn:"import_boundary_contract_type"(&[uint8] text, &uint64 type) -> int64 { ... }                          # forbidden layers independence
$fn:"import_boundary_exit_code"(uint64 broken) -> uint64 { ... }

$fn:"import_boundary_build_graph"(&[uint8] root, &uint64 handle) -> int64 { $ret ERR_IMPORT_BOUNDARY_NOT_IMPLEMENTED; }
$fn:"import_boundary_check_contract"(uint64 handle, uint64 contract, &uint64 kept) -> int64 { $ret ERR_IMPORT_BOUNDARY_NOT_IMPLEMENTED; }
```

The graph will be fed from the `core/lang_services` import table once it exposes edges; the module arithmetic above is shared with it.

### 6. REAL CODE

Folder `vetra/std/devtools/code_quality/` (facade `vpi.vtra`, parts `errors`, `logic`, `stubs`; band 11744..11751). Checklist summary (full table in `GAPS.md`): built 6 (`import_boundary_is_descendant`, `import_boundary_pattern_match`, `import_boundary_ignore_match`, `import_boundary_layer_violation`, `import_boundary_contract_type`, `import_boundary_exit_code`), subset 2 (expression depth 16 parts; partial wildcards inside a part not supported), stub 5 (`import_boundary_build_graph`, `import_boundary_check_contract`, `import_boundary_find_shortest_chain`, `import_boundary_load_config`, `import_boundary_main`), out-of-scope 5 (grimp Rust scanner, cache, custom contract classes, report rendering, field classes).

### 7. EXPORT DECLARATIONS (`$export`)

```vetra
$export: {
    $fn: { import_boundary_is_descendant, import_boundary_pattern_match, import_boundary_ignore_match, import_boundary_layer_violation, import_boundary_contract_type, import_boundary_exit_code,
           import_boundary_build_graph, import_boundary_check_contract, import_boundary_find_shortest_chain, import_boundary_load_config, import_boundary_main };
}
```

---

## PART 11: DEAD PRUNE (module part `dead_prune`, converted from skylos)

- **NOTE**: This specification defines **`$std::devtools::code_quality`**, a member module of the [`std-devtools`](std-devtools-library.md) package (registered in **`$default`** via `at $env:$path::$default <- "std.devtools.code_quality" get .`). It is the reverse engineered and converted design of the Python tool `skylos` (static dead code detector with an interactive pruning menu, plus optional security and quality passes).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Statuses are `int64` (0 success, else `ERR_DEAD_PRUNE_*`); results travel in out parameters.
- **NOTE**: Parsing and the interactive terminal UI need the Python front end and a terminal. The confidence model, quality limits, default excludes, grade and gate status are built. Penalty weights are a modelled reconstruction of the heuristic (the public tool tunes them between releases); the table in 3.2 is the contract of this module, not a claim about every release of the tool.

#### Table of contents

1. Purpose and architecture
2. Public surface (commands, options, configuration keys)
3. Internals (definition graph, confidence, quality rules)
4. Edge cases, platform and security notes
5. Converted design in Vetra syntax
6. Real code
7. Export declarations (`$export`)

---

### 1. PURPOSE AND ARCHITECTURE

`skylos` builds a project wide *reference graph* of Python definitions (functions, classes, methods, imports, variables, parameters) and reports the ones with no incoming reference. Parsing is done per file (older releases with `ast`, newer ones with a tree-sitter grammar for several languages), results are merged into one graph, and every unreferenced node gets a **confidence** from 0 to 100 reflecting how likely the node is really dead given Python's dynamic features.

Pipeline:

1. **Collect**: walk the roots, skip the default excluded folders and `--exclude-folder` entries, load `[tool.skylos]`.
2. **Define and reference**: one visitor pass per file produces definitions and references (calls, attribute loads, name loads, decorators, base classes, `__all__`, string references in `getattr`).
3. **Propagate**: references from *dead* code do not count in strict mode; the default marks a node live if any non-test file references it.
4. **Score**: apply the penalty model to every unreferenced node (section 3.2).
5. **Filter** with `--confidence N` (default 60), whitelist and `# skylos: ignore` markers.
6. **Present**: plain list, `--table`, `--tree`, `--json`, or the interactive menu (`--interactive`) with `--dry-run` and `--comment-out` for the pruning step.
7. **Gate**: with `--gate` the process exit status reflects the configured thresholds.

Optional analyzers: `--secrets` (hardcoded credential patterns), `--danger` (dangerous calls such as `eval`, `pickle.loads`, `subprocess(shell=True)`), `--quality` (complexity, nesting, argument count, function length, duplicate strings).

### 2. PUBLIC SURFACE

#### 2.1 Command line

| Option | Meaning |
| :--- | :--- |
| `PATH...` | roots to analyse |
| `--confidence N` | minimum confidence (0..100, default 60) |
| `--interactive`, `-i` | pick findings to delete or comment out in a menu |
| `--dry-run` | show what the pruning would change |
| `--comment-out` | comment lines out instead of deleting |
| `--json`, `--table`, `--tree`, `--tui` | output formats |
| `--exclude-folder DIR`, `--include-folder DIR`, `--no-default-excludes`, `--list-default-excludes` | folder control |
| `--secrets`, `--danger`, `--quality` | extra analyzers |
| `--gate`, `--strict` | exit status policy |
| `--init` | write a `[tool.skylos]` skeleton |
| `--verbose`, `--version`, `--help` | usual |

#### 2.2 Configuration keys

`[tool.skylos]`: `complexity` (default 10), `nesting` (3), `max_args` (5), `max_lines` (50), `duplicate_strings` (3), `ignore` (list of names), `whitelist` (list of names), `exclude` (list of folders), `confidence`, `gate` (table: `fail_on_critical`, `max_new_findings`).

#### 2.3 Default excluded folders

`__pycache__`, `.git`, `.venv`, `venv`, `env`, `node_modules`, `build`, `dist`, `.tox`, `.mypy_cache`, `.pytest_cache`, `.ruff_cache`, `htmlcov`, `.idea`, `.vscode`, `site-packages`, `.eggs`.

#### 2.4 Library objects

`Skylos.analyze(path, conf, exclude_folders)`, `Definition`, `Reference`, `Visitor`, `Analyzer`, `QualityChecker`, `SecretScanner`, `DangerScanner`, `Pruner` (interactive), `Config`, `main`.

### 3. INTERNALS

#### 3.1 Reference resolution

Name based with qualification: `module.func` references resolve through import aliases; `self.method` resolves to the enclosing class; methods overriding a base class method inherit liveness from the base. Calls inside `if __name__ == "__main__"` count as references.

#### 3.2 Confidence model (this module)

Start at 100; subtract the penalties of the flags set; floor at 0. Flags force 0 (never reported) when the node is a dunder, listed in `__all__`, a framework entry (route handler, pytest fixture, signal receiver) or in a test file.

| Flag | Bit | Effect |
| :--- | :--- | :--- |
| private (`_name`) | 1 | minus 30 |
| dunder | 2 | forced 0 |
| test file | 4 | forced 0 |
| decorated | 8 | minus 40 |
| listed in `__all__` | 16 | forced 0 |
| module uses dynamic access (`getattr`, `globals`) | 32 | minus 20 |
| inside `__init__.py` | 64 | minus 15 |
| framework magic | 128 | forced 0 |

#### 3.3 Quality limits

| Metric | Default limit | Rule fires when |
| :--- | :--- | :--- |
| 0 cyclomatic complexity | 10 | value above limit |
| 1 nesting depth | 3 | value above limit |
| 2 argument count | 5 | value above limit |
| 3 function length (lines) | 50 | value above limit |

#### 3.4 Grade

A project score maps to a grade: 90 and above A, 80 B, 70 C, 60 D, else F.

#### 3.5 Pruner

The interactive pruner lists findings with a checkbox menu, then rewrites the selected line ranges (delete or comment out); `--dry-run` prints the diff. It never touches files outside the scanned roots.

### 4. EDGE CASES, PLATFORM, SECURITY

- Dynamic dispatch and plugin registries cause false positives; whitelist them.
- Parallel analysis uses a process pool; the result order is sorted by file and line for determinism.
- The interactive menu needs a TTY and raw terminal mode; on a pipe it degrades to the plain list.
- Security: analysis is static. `--comment-out` and the pruner rewrite files; use version control.

### 5. CONVERTED DESIGN IN VETRA SYNTAX

```vetra
$import: $std::devtools::code_quality;

$fn:"dead_prune_confidence"(uint64 flags, &uint64 conf) -> int64 { ... }           # section 3.2
$fn:"dead_prune_reported"(uint64 conf, uint64 threshold) -> uint64 { ... }
$fn:"dead_prune_grade"(uint64 score) -> uint64 { ... }                              # 0 A .. 3 D, 4 F
$fn:"dead_prune_is_default_excluded"(&[uint8] folder) -> uint64 { ... }             # section 2.3
$fn:"dead_prune_quality_limit"(uint64 metric, &uint64 limit) -> int64 { ... }
$fn:"dead_prune_quality_fired"(uint64 metric, uint64 value, &uint64 fired) -> int64 { ... }
$fn:"dead_prune_gate_exit"(uint64 findings, uint64 strict) -> uint64 { ... }

$fn:"dead_prune_analyze"(&[uint8] root, &uint64 findings) -> int64 { $ret ERR_DEAD_PRUNE_NOT_IMPLEMENTED; }
$fn:"dead_prune_interactive"(&[uint8] root) -> int64 { $ret ERR_DEAD_PRUNE_NOT_IMPLEMENTED; }
```

### 6. REAL CODE

Folder `vetra/std/devtools/code_quality/` (facade `vpi.vtra`, parts `errors`, `logic`, `stubs`; band 11704..11711). Checklist summary (full table in `GAPS.md`): built 7 (`dead_prune_confidence`, `dead_prune_reported`, `dead_prune_grade`, `dead_prune_is_default_excluded`, `dead_prune_quality_limit`, `dead_prune_quality_fired`, `dead_prune_gate_exit`), subset 1 (confidence weights), stub 4 (`dead_prune_analyze`, `dead_prune_interactive`, `dead_prune_prune`, `dead_prune_main`), out-of-scope 5 (visitor, tree-sitter grammars, secret scanner patterns, danger scanner, TUI).

### 7. EXPORT DECLARATIONS (`$export`)

```vetra
$export: {
    $fn: { dead_prune_confidence, dead_prune_reported, dead_prune_grade, dead_prune_is_default_excluded, dead_prune_quality_limit,
           dead_prune_quality_fired, dead_prune_gate_exit, dead_prune_analyze, dead_prune_interactive, dead_prune_prune, dead_prune_main };
}
```

---

## PART 12: DEAD REMOVE (module part `dead_remove`, converted from deadcode)

- **NOTE**: This specification defines **`$std::devtools::code_quality`**, a member module of the [`std-devtools`](std-devtools-library.md) package (registered in **`$default`** via `at $env:$path::$default <- "std.devtools.code_quality" get .`). It is the reverse engineered and converted design of the Python tool `deadcode` (AST based detection plus `--fix`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Statuses are `int64` (0 success, else `ERR_DEAD_REMOVE_*`); results travel in out parameters.
- **NOTE**: Detection needs the Python front end; the rule code table, selection filters, name ignore globs and exit status are built; see section 6.

#### Table of contents

1. Purpose and architecture
2. Public surface (rule codes, CLI options, configuration keys)
3. Internals (two pass analysis, fixer)
4. Edge cases, platform and security notes
5. Converted design in Vetra syntax
6. Real code
7. Export declarations (`$export`)

---

### 1. PURPOSE AND ARCHITECTURE

`deadcode` finds and removes unused Python code across a project. Unlike a per-file linter it first collects *definitions* and *usages* for every file and then reports definitions with no usage. Compared to `vulture` it has stable rule codes (`DC01` ..), a project aware usage resolution (names imported from other modules count as used there), a configurable ignore model (names, decorators, base classes, files) and an automatic fixer that rewrites files.

Pipeline:

1. **Discovery**: expand the path arguments to `*.py` files, skipping `--exclude`d globs and files matched by `.gitignore` when enabled.
2. **Parse and collect**: each file is parsed by `ast`; a visitor produces `Definition` records (name, kind, file, line, end line, column, parents, decorators, bases) and `Usage` records (name, file, line, context).
3. **Resolve**: names are matched project wide by *name* (not by object), with the exception of names whose definition scope is a function (local variables are resolved inside the function only). Imports are definitions of kind `import`; `__all__` entries are usages.
4. **Filter**: apply `--only` / `--ignore` rule selection and every ignore option.
5. **Report or fix**: print `path:line:col: DCxx <message>` lines, or with `--fix` compute the line spans to delete and rewrite the files (`--dry` prints the diff only).
6. **Exit**: `0` when nothing is reported (or everything was fixed), `1` when problems remain.

### 2. PUBLIC SURFACE

#### 2.1 Rule codes

| Code | Name | Meaning |
| :--- | :--- | :--- |
| `DC01` | unused-variable | assigned variable never read |
| `DC02` | unused-function | function never called or referenced |
| `DC03` | unused-class | class never used |
| `DC04` | unused-method | method never called |
| `DC05` | unused-attribute | attribute never read |
| `DC06` | unused-name | other unused name (for example loop target) |
| `DC07` | unused-import | import never used |
| `DC08` | unused-property | property never read |
| `DC09` | unused-file | whole module never imported |
| `DC10` | unreachable-code | statements after `return`/`raise`/`break`/`continue` |
| `DC11` | empty-body | block left empty after removal (needs `pass`) |
| `DC12` | unused-argument | argument never used |

Rule selection (`--only`, `--ignore`) accepts a comma separated list of codes or code prefixes (`DC0` selects `DC01`..`DC09`).

#### 2.2 Command line

| Option | Meaning |
| :--- | :--- |
| `filenames` | paths to analyse (default: current directory) |
| `--fix` | delete the dead code in place |
| `--dry` | with `--fix`: print the unified diff instead of writing |
| `--only CODES` | report only these rules |
| `--ignore CODES` | skip these rules |
| `--exclude GLOBS` | skip files and directories |
| `--ignore-names GLOBS` | names never reported |
| `--ignore-names-in-files GLOBS` | files whose names are never reported |
| `--ignore-names-if-inherits-from GLOBS` | classes (and members) deriving from these bases are skipped |
| `--ignore-names-if-decorated GLOBS` | decorated definitions are skipped |
| `--no-color`, `--count`, `--quiet`, `--verbose`, `--version`, `--config PATH` | output and configuration controls |

#### 2.3 Configuration keys

`pyproject.toml` `[tool.deadcode]`: `exclude`, `ignore`, `only`, `ignore_names`, `ignore_names_in_files`, `ignore_names_if_inherits_from`, `ignore_names_if_decorated`, `no_color`, `count`, `quiet`, `verbose`, `fix`, `dry`. Defaults: nothing ignored except special names (`_`, dunders, `self`, `cls`).

#### 2.4 Library objects

`Definition`, `Usage`, `Project` (collection of both), `Visitor`, `Fixer` (`plan(definitions) -> spans`, `apply(file, spans)`), `Config`, `parse_args`, `main`.

### 3. INTERNALS

#### 3.1 Visitor

Scopes are tracked with a stack. `FunctionDef`/`ClassDef` push a scope and define a name in the parent; assignments define variables (module and class variables are project visible, function locals are scope local); attribute stores define attributes; `Name`/`Attribute` loads create usages; `decorator_list` entries are usages of the decorator name. Special names (`__init__`, `__all__`, `self`, `cls`, `_`) are skipped.

#### 3.2 Fixer

For each reported definition the fixer deletes the line span `[line .. end_line]` extended upward over decorators and trailing blank lines so that two blank lines remain between top level blocks. When removing the last statement of a block it inserts `pass`. Removal repeats to a fix point (a function used only by removed code becomes dead on the next round) with a bounded number of rounds. Spans are applied from the bottom of the file upward so earlier line numbers stay valid; overlapping spans merge.

#### 3.3 Name ignore globs

`fnmatch` style: `*` any run and `?` one character, comma separated. A name is ignored if any glob matches the whole name.

### 4. EDGE CASES, PLATFORM, SECURITY

- Usage by name: a use of `run` anywhere rescues every `run`.
- Dynamic access (`getattr`, `globals()`) is invisible; use ignore options.
- `--fix` rewrites source files; run it on a clean version control tree. `--dry` is read only.
- Files with syntax errors are skipped with a warning and never rewritten.
- Windows line endings are preserved by the fixer.
- Security: the tool parses and never executes code.

### 5. CONVERTED DESIGN IN VETRA SYNTAX

```vetra
$import: $std::devtools::code_quality;

$struct: DeadcodeDefinition { uint64 rule; uint64 first_line; uint64 last_line; $str name; $str file; }

$fn:"dead_remove_parse_code"(&[uint8] text, &uint64 number) -> int64 { ... }          # "DC07" -> 7, ERR_DEAD_REMOVE_BAD_CODE otherwise
$fn:"dead_remove_code_selected"(&[uint8] spec, &[uint8] code) -> uint64 { ... }      # --only / --ignore prefix lists
$fn:"dead_remove_name_ignored"(&[uint8] globs, &[uint8] name) -> uint64 { ... }      # comma separated fnmatch subset
$fn:"dead_remove_exit_code"(uint64 remaining) -> uint64 { ... }                       # 0 none, 1 remaining
$fn:"dead_remove_merge_span"(uint64 a_first, uint64 a_last, uint64 b_first, uint64 b_last, &uint64 first, &uint64 last) -> int64 { ... }

$fn:"dead_remove_scan"(&[uint8] path, &uint64 found) -> int64 { $ret ERR_DEAD_REMOVE_NOT_IMPLEMENTED; }
$fn:"dead_remove_fix"(&[uint8] path, uint64 dry) -> int64 { $ret ERR_DEAD_REMOVE_NOT_IMPLEMENTED; }
```

### 6. REAL CODE

Folder `vetra/std/devtools/code_quality/` (facade `vpi.vtra`, parts `errors`, `logic`, `stubs`; band 11688..11695). Checklist summary (full table in `GAPS.md`): built 5 (`dead_remove_parse_code`, `dead_remove_code_selected`, `dead_remove_name_ignored`, `dead_remove_exit_code`, `dead_remove_merge_span`), stub 3 (`dead_remove_scan`, `dead_remove_fix`, `dead_remove_main`), subset 1 (rule table: codes 1..12 recognised, messages are not stored), out-of-scope 3 (`Visitor`, `Config` TOML reading, `--no-color` rendering).

### 7. EXPORT DECLARATIONS (`$export`)

```vetra
$export: {
    $struct: { DeadcodeDefinition };
    $fn: { dead_remove_parse_code, dead_remove_code_selected, dead_remove_name_ignored, dead_remove_exit_code,
           dead_remove_merge_span, dead_remove_scan, dead_remove_fix, dead_remove_main };
}
```

---

## PART 13: UNUSED FIND (module part `unused_find`, converted from vulture)

- **NOTE**: This specification defines **`$std::devtools::code_quality`**, a member module of the [`std-devtools`](std-devtools-library.md) package (registered in **`$default`** via `at $env:$path::$default <- "std.devtools.code_quality" get .`). It is the reverse engineered and converted design of the Python tool `vulture`.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard; dunder syntax is converted to the `$xxx` form. Return values are `int64` status codes (0 success, else a registered `ERR_UNUSED_FIND_*`), results travel in out parameters.
- **NOTE**: The scan itself needs a parser and string values. Only the algorithms (confidence table, ignore rules, glob matching, filtering) are built; see section 6 and `docs/.vetra/std/devtools/code_quality/GAPS.md`.

#### Table of contents

1. Purpose and architecture
2. Public surface (items, CLI options, configuration keys, whitelists)
3. Internals (visitor, name sets, confidence, reachability)
4. Edge cases, platform and security notes
5. Converted design in Vetra syntax
6. Real code
7. Export declarations (`$export`)

---

### 1. PURPOSE AND ARCHITECTURE

`vulture` finds unused Python code. It never executes the project: it parses every file with `ast`, records every *definition* (a name that is introduced) and every *use* (a name that is read) in two global multi-sets, and reports each definition whose name never appears in the use set. Because Python is dynamic (`getattr`, decorators that register callbacks, framework entry points) the result is a heuristic, so each finding carries a **confidence** percentage.

Pipeline (one pass, no fix-point):

1. `get_modules(paths, exclude)` expands directories to `*.py` files, applies `--exclude` glob patterns, reads each file as bytes and decodes with the PEP 263 coding cookie.
2. For each file `Vulture.scan(code, filename)` builds `ast.parse(code)` and runs the visitor (`generic_visit` over all nodes).
3. The visitor fills `defined_attrs`, `defined_classes`, `defined_funcs`, `defined_imports`, `defined_methods`, `defined_props`, `defined_vars` (lists of `Item`) and `used_names` (a set of strings). Attribute accesses `a.b` add `b` to `used_names` too, so attribute use is name based, not type based.
4. `Vulture.get_unused_code(min_confidence, sort_by_size)` filters each definition list by `item.name not in used_names`, by `_ignore_*` predicates and by `item.confidence >= min_confidence`; unreachable-code reports (`return`/`raise`/`break`/`continue` followed by statements, `if False:`, constant conditions) are appended.
5. The CLI prints `file:line: unused <typ> '<name>' (<conf>% confidence[, <size> lines])` and exits `0` (nothing found) or `3` (dead code found); invalid usage exits `1`/`2`.

Whitelists are ordinary Python files that *use* the names (`obj.attr`, `func`) so that they land in `used_names`. `--make-whitelist` prints such a file.

### 2. PUBLIC SURFACE

#### 2.1 Item kinds and default confidence

| Kind (`typ`) | Meaning | Confidence |
| :--- | :--- | :--- |
| `import` | unused `import` / `from .. import` name | 90 |
| `variable` (function argument) | unused function argument | 100 |
| `unreachable` | code after `return`/`raise`/`break`/`continue`, constant false branch | 100 |
| `function` | unused function | 60 |
| `class` | unused class | 60 |
| `method` | unused method | 60 |
| `property` | unused property | 60 |
| `attribute` | unused attribute (`self.x`, class attribute) | 60 |
| `variable` | unused local/module/class variable | 60 |

Module constants: `DEFAULT_CONFIDENCE = 60`, `ERROR_CODES = {"syntax": 1, "usage": 1, "dead": 3}` (`ExitCode.NoDeadCode = 0`, `ExitCode.InvalidInput = 1`, `ExitCode.InvalidCmdlineArguments = 2`, `ExitCode.DeadCode = 3`).

#### 2.2 Command line

| Option | Meaning |
| :--- | :--- |
| `paths` (positional) | files and directories to scan (also a whitelist file may be passed) |
| `--exclude=PATTERNS` | comma separated glob patterns of files/directories to skip (`fnmatch`) |
| `--ignore-decorators=PATTERNS` | names or globs of decorators whose decorated function is never reported (for example `@app.route`, `@require_*`) |
| `--ignore-names=PATTERNS` | names or globs never reported (for example `visit_*`, `do_*`) |
| `--make-whitelist` | print a whitelist covering all findings |
| `--min-confidence=N` | minimum confidence 0..100 (default 0, so everything) |
| `--sort-by-size` | sort findings by the number of lines of the dead item |
| `--version`, `-v/--verbose`, `--help` | usual meaning; verbose prints every scanned file |

#### 2.3 Configuration keys

`pyproject.toml` table `[tool.vulture]`: `exclude` (list), `ignore_decorators` (list), `ignore_names` (list), `make_whitelist` (bool), `min_confidence` (int), `paths` (list), `sort_by_size` (bool), `verbose` (bool). Command line values override the file; lists from the command line replace the file lists.

#### 2.4 Library classes and functions

`Vulture(verbose=False, ignore_names=None, ignore_decorators=None)` with `.scan(code, filename)`, `.scavenge(paths, exclude)`, `.get_unused_code(min_confidence=0, sort_by_size=False)`, `.report(...)`; `Item(name, typ, filename, first_lineno, last_lineno, message, confidence)` with `.get_report(add_size)`, `.get_whitelist_string()`, `.size`, `.tuple`; `LoggingNodeVisitor`, `_ignore_class`, `_ignore_function`, `_ignore_import`, `_ignore_variable`, `_ignore_method`, `_ignore_attribute`, `_ignore_property`, `_is_special_name`, `_is_test_file`, `_match(name, patterns)`, `_is_test_file`, `noqa` handling (`# noqa: V101..V107` codes, see 3.4), `utils.condition_is_always_false/true`, `utils.get_decorator_name`, `utils.format_path`, `utils.get_modules`, `utils.read_file`, `utils.is_ast_string`, `utils.LoggingNodeVisitor`.

### 3. INTERNALS

#### 3.1 Visitor

`visit_Name` classifies by context: `Load` adds the identifier to `used_names`, `Store` calls `_define_variable`, `Del` counts as a use. `visit_FunctionDef` defines a function, or a method when the parent is a class, or a property when decorated with `@property`; each argument becomes a variable of confidence 100. `visit_ClassDef` defines the class and visits the body. `visit_Import`/`visit_ImportFrom` define one import per alias unless `__future__` or `as` with the same name (re-export idiom). `visit_Attribute` adds the attribute name to `used_names` on `Load`/`Del` and defines an attribute on `Store`. `visit_Assign` of `__all__` marks every listed string as used. Strings inside `__all__` are the only strings treated as names.

#### 3.2 Ignore rules

A definition is skipped when its name matches one of: the special variables `_`, `self`, `object` and any dunder `__x__`; names starting with `test` in files recognised as tests (`test_*.py`, `*_test.py`, `conftest.py`); `unittest`/`pytest` hooks `setUp`, `tearDown`, `setUpClass`; any `--ignore-names` glob; any decorator whose dotted name matches `--ignore-decorators`; and classes whose bases are `Enum` members. Glob syntax is `fnmatch`: `*` any run, `?` one character, `[abc]` class.

#### 3.3 Confidence and sorting

The confidence is a function of the kind only (table 2.1). `get_unused_code` keeps an item when `confidence >= min_confidence`. `Item.size = last_lineno - first_lineno + 1`; `--sort-by-size` sorts descending by size, otherwise by `(filename.lower(), first_lineno)`.

#### 3.4 Unreachable code and noqa

After a terminating statement the first following statement is reported as `unreachable code after 'return'` with confidence 100 and the size of the rest of the block. A line ending in `# noqa` or `# noqa: V103` suppresses findings on that line: `V101` attribute, `V102` class, `V103` function, `V104` import, `V105` method, `V106` property, `V107` variable, `V201` unreachable code, `V301` is reserved for argument. The codes are an exact table (`NOQA_CODES`).

### 4. EDGE CASES, PLATFORM, SECURITY

- Name based matching: a use of `x.run` in any file rescues every method `run`. Duplicate definitions across files are all rescued by one use.
- Decorated functions are by default reported; frameworks need `--ignore-decorators`.
- Star imports and `eval`/`getattr` strings defeat the analysis; whitelist them.
- `# type:` comments and string annotations are parsed for names (`ast.parse(.., type_comments=True)`).
- Files that fail `ast.parse` produce a `syntax` error line and exit code 1 but scanning continues.
- Paths are printed relative to the current directory, with the platform separator.
- Security: vulture parses but never imports or executes code; whitelists are parsed, not run. Treat a very large file as a memory risk (AST size).

### 5. CONVERTED DESIGN IN VETRA SYNTAX

```vetra
$import: $std::devtools::code_quality;

$enum: VultureKind { attribute, class_, function_, import_, method, property, variable, unreachable, argument }

$struct: VultureItem { uint64 kind; uint64 first_line; uint64 last_line; uint64 confidence; $str name; $str file; }

# Algorithm layer (built): kind -> confidence, special names, glob, threshold filter.
$fn:"unused_find_confidence"(int64 kind, &uint64 conf) -> int64 { ... }          # ERR_UNUSED_FIND_BAD_KIND on unknown kind
$fn:"unused_find_is_special_name"(&[uint8] name) -> uint64 { ... }                 # `_`, self, object, dunder
$fn:"unused_find_glob_match"(&[uint8] pattern, &[uint8] name) -> uint64 { ... }    # fnmatch subset: * and ?
$fn:"unused_find_reported"(uint64 conf, uint64 min_conf) -> uint64 { ... }
$fn:"unused_find_item_size"(uint64 first, uint64 last) -> uint64 { ... }
$fn:"unused_find_suppress_kind"(&[uint8] code, &uint64 kind) -> int64 { ... }          # V101.. -> kind

# Scan layer (needs the language front end and strings as values): not-implemented status.
$fn:"unused_find_scan"(&[uint8] path, &uint64 found) -> int64 { $ret ERR_UNUSED_FIND_NOT_IMPLEMENTED; }
$fn:"unused_find_make_whitelist"(&[uint8] path, &[uint8] out, &uint64 len) -> int64 { $ret ERR_UNUSED_FIND_NOT_IMPLEMENTED; }
```

The visitor is expected to be driven by the compiler front end (`$import: $std::core::lang_services`), which already exposes definition and reference tables; the Vetra scan therefore reuses `core/lint_analysis` rather than re-parsing.

### 6. REAL CODE

Folder `vetra/std/devtools/code_quality/` (facade `vpi.vtra`, parts `errors`, `logic`, `stubs`; band 11680..11687). Checklist summary (full table in `GAPS.md`): built 6 (`unused_find_confidence`, `unused_find_is_special_name`, `unused_find_glob_match`, `unused_find_reported`, `unused_find_item_size`, `unused_find_suppress_kind`), stub 3 (`unused_find_scan`, `unused_find_make_whitelist`, `unused_find_main`), subset 1 (`Item.size` and sort key as integers), out-of-scope 2 (Python `ast` visitor classes, `# type:` comment parser: they belong to the Python front end, not to this module).

### 7. EXPORT DECLARATIONS (`$export`)

```vetra
$export: {
    $enum: { VultureKind };
    $struct: { VultureItem };
    $fn: { unused_find_confidence, unused_find_is_special_name, unused_find_glob_match, unused_find_reported, unused_find_item_size,
           unused_find_suppress_kind, unused_find_scan, unused_find_make_whitelist, unused_find_main };
}
```

---

## PART 14: DEPENDENCY CHECK (module part `dependency_check`, converted from deptry)

- **NOTE**: This specification defines **`$std::devtools::code_quality`**, a member module of the [`std-devtools`](std-devtools-library.md) package (registered in **`$default`** via `at $env:$path::$default <- "std.devtools.code_quality" get .`). It is the reverse engineered and converted design of the Python tool `deptry` (checks a project's declared dependencies against its imports).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Statuses are `int64` (0 success, else `ERR_DEPENDENCY_CHECK_*`); results travel in out parameters.
- **NOTE**: Reading manifests (TOML, requirements files, installed metadata) and scanning imports needs files and parsers; the name normalisation, version arithmetic, rule numbers and exit status are built.

#### Table of contents

1. Purpose and architecture
2. Public surface (rules, CLI options, configuration keys)
3. Internals (import extraction, module to package mapping, rules)
4. Edge cases, platform and security notes
5. Converted design in Vetra syntax
6. Real code
7. Export declarations (`$export`)

---

### 1. PURPOSE AND ARCHITECTURE

`deptry` answers: *are the dependencies a project declares exactly the ones it imports?* The implementation is Python plus a Rust extension (`deptry._rust`) for the hot parts (file discovery, import extraction from `ast`-free source scanning with a tree-sitter style parser, notebook cell extraction).

Pipeline:

1. **Dependency discovery** (`DependencyGetter`): detect the manager from the project files (`pyproject.toml` with `[tool.poetry]`, `[tool.pdm]`, `[project]` PEP 621, `[tool.uv]`; `requirements*.txt`; `setup.py` is not supported). Result: list of `Dependency(name, definition_file, module_names)` for the regular and the development groups.
2. **Import extraction** (Rust): every `*.py` and (unless `--ignore-notebooks`) `*.ipynb` file under the root, minus excludes, is scanned; every `import x.y` / `from x.y import z` yields the *top level module name* `x` with its location (file, line, column). Relative imports are dropped.
3. **Module classification** (`ModuleBuilder`): each imported name becomes a `Module(name, standard_lib, local_module, is_dependency, is_dev_dependency, dependency, package)`. `standard_lib` uses `sys.stdlib_module_names`, `local_module` means first party (a directory or `.py` file at the root, or listed by `--known-first-party`), `package` is resolved with `importlib.metadata` (`packages_distributions()`), falling back to the PEP 503 normalised name.
4. **Violation finding** (`violations/*`): one finder per rule, then `--ignore` / per-rule ignores / `# noqa: DEPxxx` lines filter the list.
5. **Reporting**: text (`TextReporter`, ANSI unless `--no-ansi`) or JSON (`JSONReporter`, `--json-output`); exit code `1` when any violation remains, else `0`.

### 2. PUBLIC SURFACE

#### 2.1 Rules

| Code | Name | Meaning |
| :--- | :--- | :--- |
| `DEP001` | missing | module imported but no dependency provides it |
| `DEP002` | unused | dependency declared but never imported |
| `DEP003` | transitive | module imported and provided only by a transitive dependency |
| `DEP004` | misplaced dev | development dependency imported by the regular code |
| `DEP005` | standard library shadowing | declared dependency name collides with a standard library module |

#### 2.2 Command line

`deptry [root ...]` (default `.`) with options: `--config PATH`, `--ignore/-i RULES`, `--per-rule-ignores/-pri "DEP002=pkg1|pkg2,DEP001=x"`, `--extend-exclude/-ee REGEX`, `--exclude/-e REGEX`, `--ignore-notebooks/-nb`, `--requirements-files/-rf FILES`, `--requirements-files-dev/-rd FILES`, `--known-first-party/-kf MODULE`, `--json-output/-o FILE`, `--no-ansi`, `--pep621-dev-dependency-groups/-ddg GROUPS`, `--package-module-name-map/-pmnm "pkg=mod1|mod2"`, `--experimental-namespace-package`, `--using` (manager override), `--verbose/-v`, `--version`, `--help`.

#### 2.3 Configuration keys

Table `[tool.deptry]`: `exclude`, `extend_exclude`, `ignore_notebooks`, `ignore`, `per_rule_ignores` (table of rule to package list), `known_first_party`, `package_module_name_map`, `pep621_dev_dependency_groups`, `requirements_files`, `requirements_files_dev` (table group to files), `experimental_namespace_package`, `json_output`, `no_ansi`, `verbose`. `# noqa: DEP001` on an import line silences that import for that rule (bare `# noqa` silences all).

### 3. INTERNALS

#### 3.1 Name normalisation (PEP 503)

Package names compare after `re.sub(r"[-_.]+", "-", name).lower()`. Module names of a package are guessed from the normalised name replacing `-` by `_`, extended by distribution metadata (`top_level.txt`, `RECORD`) and the explicit map option.

#### 3.2 Version specifiers

Requirement strings follow PEP 508: `name[extras] op version ; marker`. Operators: `==`, `!=`, `>=`, `>`, `<=`, `<`, `~=`, `===`. Versions compare numerically per dotted component, missing components are zero; `~=1.4.2` means `>=1.4.2, ==1.4.*`. Pre-release and local segments follow PEP 440 and are *outside the built subset* (digits after a letter in a component are ignored).

#### 3.3 Rules

- DEP001: imported, not local, not stdlib, no declared dependency matches -> missing.
- DEP002: declared regular dependency whose module names are never imported (dev dependencies exempt).
- DEP003: imported module maps to an installed distribution that is not declared but is required by one that is.
- DEP004: imported by non-test code but declared only in the dev group (`tests/`, `conftest.py` files are dev code).
- DEP005: a declared dependency shares its name with a stdlib module.

Ignore order: rule ignore, per rule package ignore, noqa.

### 4. EDGE CASES, PLATFORM, SECURITY

- Namespace packages (`google.cloud`) need `--experimental-namespace-package`.
- Conditional imports and `importlib.import_module` strings are not seen.
- Virtual environment must be active for metadata; otherwise DEP003 cannot be computed and DEP001 can over-report.
- Windows path regexes use `/` normalisation internally.
- Security: manifests are parsed, nothing is executed; an installed distribution's `RECORD` is read only.

### 5. CONVERTED DESIGN IN VETRA SYNTAX

```vetra
$import: $std::devtools::code_quality;

$fn:"dependency_check_normalize"(&[uint8] name, &[uint8] out, &uint64 len) -> int64 { ... }   # PEP 503, ERR_DEPENDENCY_CHECK_BUFFER_TOO_SMALL
$fn:"dependency_check_names_equal"(&[uint8] a, &[uint8] b) -> uint64 { ... }
$fn:"dependency_check_op_parse"(&[uint8] text, &uint64 op) -> int64 { ... }                    # == != >= > <= < ~=
$fn:"dependency_check_version_cmp"(&[uint8] a, &[uint8] b, &uint64 order) -> int64 { ... }     # 0 less, 1 equal, 2 greater
$fn:"dependency_check_spec_satisfied"(uint64 op, &[uint8] version, &[uint8] bound, &uint64 ok) -> int64 { ... }
$fn:"dependency_check_rule_number"(&[uint8] code, &uint64 number) -> int64 { ... }             # "DEP003" -> 3
$fn:"dependency_check_exit_code"(uint64 violations) -> uint64 { ... }

$fn:"dependency_check_check"(&[uint8] root, &uint64 violations) -> int64 { $ret ERR_DEPENDENCY_CHECK_NOT_IMPLEMENTED; }
```

#### 5.1 Worked example

Manifest: `PyYAML>=6.0`, `requests~=2.31.0`, dev `pytest`. Imports found: `yaml`, `requests`, `urllib3`, `numpy`. Name mapping `PyYAML` to module `yaml` comes from metadata (the guess `pyyaml` fails, the normalised names `pyyaml` and `PyYAML` are equal under `dependency_check_names_equal`). `yaml` and `requests` are declared (kept); `numpy` has no provider: DEP001; `urllib3` is provided by `requests` only: DEP003; `pytest` is never imported by the regular code: no DEP002 because it is a dev dependency. A specifier check such as installed `2.31.5` against `~=2.31.0` is `dependency_check_spec_satisfied(6, "2.31.5", "2.31.0", &ok)` giving 1, against `2.32.0` giving 0.

### 6. REAL CODE

Folder `vetra/std/devtools/code_quality/` (facade `vpi.vtra`, parts `errors`, `logic`, `stubs`; band 11696..11703). Checklist summary (full table in `GAPS.md`): built 6 (`dependency_check_normalize`, `dependency_check_names_equal`, `dependency_check_op_parse`, `dependency_check_version_cmp`, `dependency_check_spec_satisfied`, `dependency_check_rule_number`) plus `dependency_check_exit_code`, subset 2 (PEP 440 pre-release, `===`), stub 3 (`dependency_check_check`, `dependency_check_report`, `dependency_check_main`), out-of-scope 4 (Rust import extractor, notebook reader, metadata reader, TOML reader).

### 7. EXPORT DECLARATIONS (`$export`)

```vetra
$export: {
    $fn: { dependency_check_normalize, dependency_check_names_equal, dependency_check_op_parse, dependency_check_version_cmp, dependency_check_spec_satisfied,
           dependency_check_rule_number, dependency_check_exit_code, dependency_check_check, dependency_check_report, dependency_check_main };
}
```
