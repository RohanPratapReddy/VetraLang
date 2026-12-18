# STANDARD DEVTOOLS CODE QUALITY LIBRARY ($std::devtools::code_quality)

- **NOTE**: This specification defines **`$std::devtools::code_quality`**, the member module of the [`std-devtools`](std-devtools-library.md) package that groups every function of one area under function based names. It replaces the former stand alone modules listed below; each former module is one **part** of this module with the identifier prefix of its part.
- **NOTE**: Registered in **`$default`** via `at $env:$path::$default <- "std.devtools.code_quality" get .`. One facade `vetra/std/devtools/code_quality/vpi.vtra` exports every function of every part; names, status checklists and small known answer tests are kept per part (`code_quality/GAPS.md`, `code_quality/INTERFACES.md`, `tests/stdlib/devtools/code_quality`).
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
$fn: fast_lint_check_source(name: &$list[uint8], src: &$list[uint8], args: &$list[$list[uint8]], out: &mut $list[uint8]) -> int64;   # ruff check of one source; the command is `vquality fast`
```

The full design: a diagnostic is `$struct: RuffDiagnostic { uint64 rule_index; uint64 start; uint64 end; uint64 fix_id; }` appended to a caller buffer; the rule table is a fixed array of `(letters, number, group, default_state)` rows indexed by `rule_index`; an `Edit` is `$struct: RuffEdit { uint64 start; uint64 end; uint64 text_off; uint64 text_len; }` and fix application is a sort plus overlap scan over a caller `Arr`. Band 11580 to 11587: `ERR_FAST_LINT_UNKNOWN_RULE`, `_CONFIG_PARSE_FAILED`, `_SYNTAX_ERROR`, `_FIX_CONFLICT`, `_BAD_NOQA`, `_FORMAT_FAILED`, `_IO_FAILED`, `_NOT_IMPLEMENTED`.

### 12. REAL CODE

Source: `vetra/std/devtools/code_quality/` (`vpi.vtra`, `errors.vtra`, `rules.vtra`, `stubs.vtra`, `INTERFACES.md`, `GAPS.md`); tests `vetra/tests/stdlib/devtools/code_quality/`.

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
    fast_lint_check_source, fast_lint_apply_fixes, fast_lint_main, fast_lint_load_config, fast_lint_import_order_sort_imports };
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

Folder `vetra/vdk/vre/vlib/stdlib/devtools/code_quality/style_lint/` (facade `vpi.vtra`; parts `errors`, `rules`, `cp`, `tok`, `fctx`, `pcs_phys`, `pcs_a`, `pcs_b`, `pcs_c`, `proc`, `pf_state`, `pf_fmt`, `pf_scope`, `pf_check`, `pf_run`, `mccabe`, `sl_util`, `sl_opts`, `driver`; band 11628..11634). A port of flake8 7.5 with pycodestyle 2.15, pyflakes 4.1 and mccabe 0.7 over the syntax tree and the token stream of `source_parsing/syntax_tree` and `style_lint/tok.vtra`; `style_lint_main(argv, names, sources, cwd, stdin, &mut out, &mut err, &mut out_name, &mut out_file)` is the whole command line (`vquality style`). Tested against flake8 itself: `tests/vdk/vlib_run/style_lint_test.vtra` (58 command line scenarios, generator `gen_style_lint_test.py`), and in comparison runs on 400 CPython library files (E/W, F, C901), 737 pyflakes test snippets and 165 mutated sources (E999).

| Group | Status | Reason |
| :--- | :--- | :--- |
| pycodestyle E/W, pyflakes F, mccabe C901, E999, noqa, select/ignore, per-file-ignores, formats, configuration files, file discovery, standard input | built | `style_lint/` |
| plugin entry points, `--doctests`, `--benchmark`, `--bug-report`, multiprocessing | out-of-scope | no package metadata, no processes; `--jobs` is accepted |
| E999 message of "Perhaps you forgot a comma?", a few indentation error positions, other source encodings than UTF-8 / Latin-1 | subset | see `GAPS.md` |

### 13. EXPORT DECLARATIONS

```vetra
$export: { style_lint_lower, style_lint_alnum, style_lint_starts_ci, style_lint_suppress_scan, style_lint_suppress_covers, style_lint_best_prefix, style_lint_decide,
    style_lint_default_ignored, style_lint_line_too_long, style_lint_trailing_ws, style_lint_cyclomatic_complexity, style_lint_exit_code,
    style_lint_main,
    STYLE_LINT_DEFAULT_MAX_LINE_LENGTH, STYLE_LINT_DEFAULT_MAX_COMPLEXITY, STYLE_LINT_SUPPRESS_NONE, STYLE_LINT_SUPPRESS_BLANKET, STYLE_LINT_SUPPRESS_CODED };
```

---

## PART 3: SEMANTIC LINT (module part `semantic_lint`, converted from pylint)

- **NOTE (as built)**: the built part is the linter for Vetra sources, not a pylint port; it implements the rules listed in `code_quality/GAPS.md` of the rule catalog in [`../core/std-lint-and-analysis-library.md`](../core/std-lint-and-analysis-library.md) section 4, with the command `vsem`. The pylint design below stays as the specification of the Python-side message model and is not built. The linter also follows `docs/conventions`: the naming group NAME-L01 to L13 of `naming-and-identifiers.md` section 10, the lexical errors E0816 to E0818, the `L_` lints of `conditional,control-and-loops.md`, the levels, groups, `@warn`/`@error` attributes and report formats of `error-handling-and-diagnostics.md` 3.3 to 3.7, and the options of `vetra lint` (`vetra-cli-architecture-and-commands.md` 3.3).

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

Source: `vetra/std/devtools/code_quality/` (`vpi.vtra`, `errors.vtra`, `messages.vtra`, `stubs.vtra`, `INTERFACES.md`, `GAPS.md`); tests `vetra/tests/stdlib/devtools/code_quality/`.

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

$fn: security_lint_main(argv: &$list[$list[uint8]], names: &$list[$list[uint8]], sources: &$list[$list[uint8]], bad_names: &$list[$list[uint8]], bad_reasons: &$list[$list[uint8]],
        cwd: &$list[uint8], now_text: &$list[uint8], now_json: &$list[uint8], out: &mut $list[uint8], err: &mut $list[uint8], out_file: &mut $list[uint8]) -> int64   # bandit 1.9.4: 0 clean, 1 findings, 2 usage
$fn: security_lint_scan_source(o: &BdOpts, name: &$list[uint8], src: &$list[uint8], out: &mut $list[BdIssue], fm: &mut BdFile) -> bool           # one file: all plugins and the blacklist
$fn: security_lint_baseline_parse(src, items, msg) -> bool;  security_lint_baseline_compare(...);  security_lint_config_yaml(src, tree) -> bool;  security_lint_config_ini(src, keys, vals) -> bool
```

### 6. REAL CODE

Folder `vetra/vdk/vre/vlib/stdlib/devtools/code_quality/security_lint/` (facade `vpi.vtra`; parts `errors`, `logic`, `blacklist`, `core`, `ctx`, `tests_a`, `tests_b`, `tests_c`, `scan`, `report`, `config`, `baseline`, `api`; band 11720..11726). A port of bandit 1.9.4: the syntax tree of the file (`source_parsing/syntax_tree`), the node visitor and `Context`, the 42 plugins `B101`..`B704` and the blacklist of calls and imports (`B301`..`B323`, `B401`..`B415`), `# nosec` handling, metrics, and the formatters `txt`, `screen`, `json`, `csv`, `xml`, `yaml` and `custom` (`--msg-template` with `str.format` specs), baselines (`-b`), `.bandit` INI files, YAML and `[tool.bandit]` configuration, file discovery (`-r`, `-x`, include and exclude globs). The command line is `vquality security`. Checked against bandit itself: the findings (test id, line, columns, line range, severity, confidence, CWE, text) of 400 files of the CPython library and of the hand written corpora are identical, and the reports of every formatter above are byte for byte the same on the test projects (`tests/vdk/vlib_run/security_lint_test.vtra`, written by `gen_security_lint_test.py` from bandit's own output). Not done: the `html` and `sarif` formatters, legacy `-p` profiles and the `profiles`/`blacklist_calls`/`blacklist_imports` configuration keys, `-` (stdin), plugins loaded from entry points, the exact wording of JSON errors in a baseline, `--version`'s Python line, and the AST cases where our parser differs from CPython's.