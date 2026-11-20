# type_checker: interfaces and conventions per part

The module merges the parts below; each part keeps its own checklist.

## Part `incremental_check` (converted from ty)

Part `incremental_check` of the module `type_checker`; all parts share the facade `vpi.vtra`. `$import: $sd::type_checker;`  (`--root sd=<vetra>/std/devtools`).


| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, E]`, diagnostics list | status `int64` (0 success, else `ERR_INCREMENTAL_CHECK_*`) and out parameters | generics, lists |
| `Level` enum, rule registry | kebab-case `&[uint8]` name, level 0 ignore, 1 warn, 2 error, 3 unknown | enums with payloads |
| `PythonVersion {major, minor}` | packed `uint64` major * 100 + minor | tuples |
| type inference engine | stubs | generics, recursion over trees |

Functions: `incremental_check_same`, `incremental_check_at`, `incremental_check_rule_level(rule)`, `incremental_check_ignore_scan(line, &tool, &kind, &after)`, `incremental_check_ignore_covers(line, rule, respect_type_ignore, &covered)`, `incremental_check_parse_version(text, &packed)`, `incremental_check_version_supported(packed)`, `incremental_check_exit_code(errors, warnings, error_on_warning, exit_zero, failed)`; stubs `incremental_check_check_source`, `incremental_check_check_project`, `incremental_check_load_config`, `incremental_check_discover_environment`, `incremental_check_server_run`.

## Part `scale_check` (converted from pyrefly)

Part `scale_check` of the module `type_checker`; all parts share the facade `vpi.vtra`. `$import: $sd::type_checker;`  (`--root sd=<vetra>/std/devtools`).


| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, E]`, error list | status `int64` (0 success, else `ERR_SCALE_CHECK_*`) and out parameters | generics, lists |
| `ErrorKind` enum, severity map | kebab-case `&[uint8]` name, severity 0 ignore, 1 warn, 2 error, 3 unknown | enums with payloads |
| solver, `Type` graph | stubs | generics, recursion over trees |

Functions: `scale_check_same`, `scale_check_at`, `scale_check_kind_severity(kind)`, `scale_check_ignore_scan(line, &tool, &kind, &after)`, `scale_check_ignore_covers(line, kind, &covered)`, `scale_check_exit_code(errors, failed)`; stubs `scale_check_check_source`, `scale_check_infer_annotations`, `scale_check_init_config`, `scale_check_load_config`, `scale_check_suppress_errors`, `scale_check_language_server_run`.

## Part `standard_check` (converted from pyright)

Part `standard_check` of the module `type_checker`; all parts share the facade `vpi.vtra`. `$import: $sd::type_checker;`  (`--root sd=<vetra>/std/devtools`).


| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, E]`, diagnostics list | status `int64` (0 success, else `ERR_STANDARD_CHECK_*`) and out parameters | generics, lists |
| `DiagnosticLevel` enum | `uint64` 0 none, 1 information, 2 warning, 3 error, 4 unknown rule | enums with payloads |
| `typeCheckingMode` | `uint64` 0 off, 1 basic, 2 standard, 3 strict | enums |
| type evaluator | stubs | generics, recursion over trees |

Functions: `standard_check_same`, `standard_check_at`, `standard_check_rule_level(rule, mode)`, `standard_check_parse_level(word, &level)`, `standard_check_comment_mode(line, &mode)`, `standard_check_ignore_scan(line, &tool, &kind, &after)`, `standard_check_ignore_covers(line, rule, enable_type_ignore, &covered)`, `standard_check_exit_code(errors, warnings, count_warnings, fatal, config_error, bad_args)`; stubs `standard_check_check_source`, `standard_check_check_project`, `standard_check_load_config`, `standard_check_resolve_import`, `standard_check_verify_types`, `standard_check_language_server_run`.

## Part `strict_check` (converted from basedpyright)

Part `strict_check` of the module `type_checker`; all parts share the facade `vpi.vtra`. `$import: $sd::type_checker;`  (`--root sd=<vetra>/std/devtools`).


| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, E]`, `Diagnostic` lists | status `int64` (0 success, else `ERR_STRICT_CHECK_*`) and out parameters `&uint64` | generics, lists |
| rule names as strings, `Severity` enum | rule index `BPR_RULE_*`, severity `BPR_SEV_*` numbers | enums with payloads |
| `Config` object | stub `strict_check_load_config` | strings as values, files |

Functions: `strict_check_eq`, `strict_check_find`, `strict_check_mode_parse(name, &mode)`, `strict_check_rule_find(name, &rule)`, `strict_check_rule_severity(mode, rule)`, `strict_check_ignore_scan(line, &kind, &nrules)` (kind 1 pyright, 2 basedpyright, 3 type comment; nrules 0 = blanket), stubs `strict_check_check_project`, `strict_check_check_source`, `strict_check_serve_language_server`, `strict_check_write_baseline`, `strict_check_load_config`.

## Part `legacy_check` (converted from mypy)

Part `legacy_check` of the module `type_checker`; all parts share the facade `vpi.vtra`. `$import: $sd::type_checker;`  (`--root sd=<vetra>/std/devtools`).


| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, E]`, `Error` lists | status `int64` (0 success, else `ERR_LEGACY_CHECK_*`) and out parameters | generics, lists |
| error code as a string | index of the subset table (`legacy_check_code_find`) | enums with payloads |
| `Options` object | stub `legacy_check_load_config` | strings as values, files |

Functions: `legacy_check_eq`, `legacy_check_starts`, `legacy_check_find`, `legacy_check_code_find(name, &idx)`, `legacy_check_ignore_covers(line, code, &covered)`, `legacy_check_parse_report_line(line, &lineno, &sev)`, `legacy_check_exit_code(errors, crashed)`, stubs `legacy_check_check_source`, `legacy_check_check_project`, `legacy_check_daemon_start`, `legacy_check_daemon_check`, `legacy_check_stub_generation`, `legacy_check_load_config`.
