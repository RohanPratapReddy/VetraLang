# type_checker: status of the public names per part

The module merges the parts below; each part keeps its own checklist.

## Part `incremental_check` (converted from ty)

Built: suppression comments, default rule levels (subset), Python version strings, exit status. The type inference engine, project/environment discovery, configuration and the server are stubs or out of scope.

| Name | Status | Reason |
| :--- | :--- | :--- |
| `# ty: ignore`, `# ty: ignore[rule, rule]` | built | `incremental_check_ignore_scan`, `incremental_check_ignore_covers` |
| `# type: ignore` (`respect-type-ignore-comments`) | built | same functions, flag argument |
| rule registry and default levels (`[rules]` table: ignore, warn, error) | subset | `incremental_check_rule_level`: 25 of about 80 rules |
| `unused-ignore-comment` detection | out-of-scope | needs the full diagnostic set |
| `python-version` (3.7 to 3.14), `--python-version` | built | `incremental_check_parse_version`, `incremental_check_version_supported` |
| `ty check` exit status, `--exit-zero`, `--error-on-warning` | built | `incremental_check_exit_code` |
| `ty check` (semantic index, use-def maps, type inference, narrowing, protocols, generics) | stub | `incremental_check_check_source`, `incremental_check_check_project`; needs trees and generics |
| `pyproject.toml [tool.ty]`, `ty.toml`, `[environment]`, `[src]`, `[rules]`, `[overrides]`, `[terminal]`, `--config-file` | stub | `incremental_check_load_config`; TOML, strings as values |
| `--python`, `--venv` discovery, `extra-paths`, `typeshed`, `--python-platform`, `root` | stub | `incremental_check_discover_environment`; file system |
| `ty server`, `ty version`, `ty explain rule`, `ty generate-shell-completion` | stub | `incremental_check_server_run`; protocol I/O, terminal |
| `--output-format` (full, concise, github, gitlab, junit), `--color`, `--watch`, `--respect-ignore-files`, `--exclude`, `--no-progress` | out-of-scope | terminal and file system |

## Part `scale_check` (converted from pyrefly)

Built: the suppression comment grammar, the default severity of error kinds and the exit status. Type checking itself, inference, configuration and the language server are stubs or out of scope.

| Name | Status | Reason |
| :--- | :--- | :--- |
| `# pyrefly: ignore`, `# pyrefly: ignore[kind, kind]` | built | `scale_check_ignore_scan`, `scale_check_ignore_covers` |
| `# type: ignore` (honoured by default, `permissive-ignores`) | built | same functions, tool 2 suppresses all kinds |
| `# pyrefly: ignore-errors` file level, `# pyrefly: ignore-all-errors` | out-of-scope | whole file scan, not tabled |
| error kinds and default severities (`errors` config table) | subset | `scale_check_kind_severity` covers about 27 of the 70+ kinds |
| `pyrefly check` exit status | built | `scale_check_exit_code` |
| `pyrefly check` (inference, binding, solving, subset, variance, overloads, TypedDict, ParamSpec) | stub | `scale_check_check_source`; needs trees, generics, recursion |
| `pyrefly infer` | stub | `scale_check_infer_annotations` |
| `pyrefly init` (mypy/pyright config migration) | stub | `scale_check_init_config`; files, TOML |
| `pyrefly.toml`, `pyproject.toml [tool.pyrefly]`, `--config`, `project-includes`, `project-excludes`, `search-path`, `python-version`, `python-platform`, `site-package-path`, `replace-imports-with-any`, `ignore-missing-imports`, `use-untyped-imports`, `untyped-def-behavior`, `check-unannotated-defs`, `infer-with-first-use`, `tensor-shapes` | stub | `scale_check_load_config`; strings as values, TOML |
| `pyrefly suppress`, `pyrefly check --suppress-errors`, `--remove-unused-ignores` | stub | `scale_check_suppress_errors`; source edits |
| `pyrefly lsp`, `pyrefly dump-config`, `pyrefly get-config`, `pyrefly check --output-format`, `--summarize-errors`, `--report-binding-memory` | stub | `scale_check_language_server_run`; protocol I/O |
| Python 3.14 deferred annotations, `--color`, `-j/--threads`, `--watch`, `--baseline`, `--min-severity` | out-of-scope | runtime and terminal options |

## Part `standard_check` (converted from pyright)

Built: type checking modes with a subset of the rule level table, comment directives, suppression comments, exit status. The evaluator, binder, import resolution, configuration and the language server are stubs or out of scope.

| Name | Status | Reason |
| :--- | :--- | :--- |
| `typeCheckingMode` off, basic, standard, strict | built | `PYRIGHT_MODE_*`, `standard_check_rule_level` |
| `report*` rule levels per mode | subset | about 55 of the 95 rules tabled, in `standard_check_rule_level` |
| `# pyright: basic`, `standard`, `strict` comment | built | `standard_check_comment_mode` |
| `# pyright: reportFoo=value` level words | subset | `standard_check_parse_level` parses the value; applying it to a table is a stub |
| `# pyright: ignore`, `# pyright: ignore[rule]`, `# type: ignore` | built | `standard_check_ignore_scan`, `standard_check_ignore_covers` |
| `enableTypeIgnoreComments`, `reportUnnecessaryTypeIgnoreComment` | subset | flag argument; unnecessary detection is out-of-scope |
| exit codes 0 to 4 | built | `standard_check_exit_code` |
| checker (binder, code flow engine, type evaluator, narrowing, overloads, protocols, TypeVar solver) | stub | `standard_check_check_source`, `standard_check_check_project`; trees, generics |
| `pyrightconfig.json`, `[tool.pyright]`, `include`, `exclude`, `ignore`, `strict`, `extraPaths`, `pythonVersion`, `pythonPlatform`, `venv`, `executionEnvironments` | stub | `standard_check_load_config`; JSON, TOML, files |
| import resolution (stubPath, typeshed, `-stubs`, `py.typed`, site-packages) | stub | `standard_check_resolve_import`; file system |
| `--verifytypes`, `--ignoreexternal`, `--createstub`, `--outputjson`, `--stats`, `--dependencies`, `--watch`, `--threads`, `--skipunannotated`, `--level`, `--warnings`, `--project`, `--pythonpath`, `--pythonplatform`, `--pythonversion`, `--typeshedpath`, `--venvpath`, `--verbose`, `--version`, `-` stdin | stub | `standard_check_verify_types` for verifytypes; the rest is terminal and file options (out-of-scope) |
| `pyright-langserver` (`--stdio`, hover, completion, rename, code actions, semantic tokens, call hierarchy) | stub | `standard_check_language_server_run`; protocol I/O |

## Part `strict_check` (converted from basedpyright)

Built: mode names, a six rule subset of the severity table, ignore comment scanning. Everything that analyses source or touches files, the network or the terminal is a stub returning `ERR_STRICT_CHECK_NOT_IMPLEMENTED`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| typeCheckingMode off, basic, standard, strict, recommended, all | built | `strict_check_mode_parse` |
| reportMissingImports, reportUnusedImport, reportOptionalMemberAccess, reportAny, reportUnusedCallResult, reportImplicitOverride | subset | severity per mode in `strict_check_rule_severity`; the other rules (about 100) are not tabled |
| other report* rules and their config keys | out-of-scope | needs the checker; keys are rule names |
| `# pyright: ignore[...]`, `# basedpyright: ignore[...]`, `# type: ignore` | built | `strict_check_ignore_scan` |
| `# pyright: basic/strict/standard` file comments, `# pyright: reportX=false` | stub | needs a comment grammar with strings as values |
| CLI options --project --pythonpath --pythonplatform --pythonversion --typeshedpath --venvpath --watch --outputjson --level --stats --verbose --verifytypes --ignoreexternal --lib --skipunannotated --dependencies --createstub --warnings --threads --writebaseline --baselinefile --version | stub | `strict_check_check_project`, `strict_check_load_config`: needs strings, files, OS |
| baseline file (.basedpyright/baseline.json) | stub | `strict_check_write_baseline`: JSON, files |
| basedpyright-langserver (LSP over stdio) | stub | `strict_check_serve_language_server`: needs I/O, JSON-RPC |
| config keys include, exclude, ignore, strict, pythonVersion, pythonPlatform, venvPath, venv, extraPaths, stubPath, typeshedPath, executionEnvironments, defineConstant, failOnWarnings, enableTypeIgnoreComments, analyzeUnannotatedFunctions | stub | `strict_check_load_config` |
| tokenizer, parser, binder, type evaluator, checker, type narrowing, constraint solver | out-of-scope | a full type system needs generics and trees |
| typeshed stubs, import resolution, venv discovery | out-of-scope | file system and Python environment access |

## Part `legacy_check` (converted from mypy)

Built: a twelve code subset of the error code table, `# type: ignore[...]` coverage test, report line parser, exit status. The checker, daemon, stubgen and configuration are stubs returning `ERR_LEGACY_CHECK_NOT_IMPLEMENTED`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| error codes arg-type assignment attr-defined call-arg return-value name-defined import misc override union-attr no-untyped-def unused-ignore | built | `legacy_check_code_find` |
| other error codes (about 100: index, operator, valid-type, type-arg, var-annotated, abstract, ...) | out-of-scope | needs the checker |
| `# type: ignore`, `# type: ignore[code, code]` | built | `legacy_check_ignore_covers` |
| report line `path:line: error|warning|note: text [code]` | subset | line number and severity; column and code span are not parsed |
| exit status 0, 1, 2 | built | `legacy_check_exit_code` |
| flags --strict --ignore-missing-imports --disallow-untyped-defs --disallow-any-generics --warn-unused-ignores --warn-return-any --no-implicit-optional --python-version --platform --config-file --follow-imports --cache-dir --namespace-packages --show-error-codes --pretty --junit-xml --html-report | stub | `legacy_check_load_config`: needs strings, files |
| mypy.ini, setup.cfg, pyproject.toml [tool.mypy] sections, per-module overrides | stub | `legacy_check_load_config`: INI/TOML parsing, globbing |
| dmypy start, check, run, status, stop, restart, suggest | stub | `legacy_check_daemon_start`, `legacy_check_daemon_check`: sockets, processes |
| stubgen, stubtest | stub | `legacy_check_stub_generation`; stubtest out-of-scope (imports runtime modules) |
| semantic analyzer, type inference, join and meet, subtype relation, constraint solver, plugins API | out-of-scope | full type system needs generics and trees |
| incremental cache (.mypy_cache JSON), fine-grained dependency graph | out-of-scope | file system and JSON |
