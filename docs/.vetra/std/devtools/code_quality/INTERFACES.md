# code_quality: interfaces and conventions per part

The module merges the parts below; each part keeps its own checklist.

## Part `fast_lint` (converted from ruff)

Part `fast_lint` of the module `code_quality`; all parts share the facade `vpi.vtra`. `$import: $sd::code_quality;`  (`--root sd=<vetra>/std/devtools`).


| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, E]`, diagnostics list | status `int64` (0 success, else `ERR_FAST_LINT_*`) and out parameters | generics, lists |
| `RuleSelector`, `set[str]` | comma separated `&[uint8]` list, specificity rank | collections of strings |
| checkers, fixes | `fast_lint_main` (the `ruff check` command on in-memory files), `fast_lint_check_source`, `fast_lint_apply_fixes`, `fast_lint_import_order_sort_imports`, `fast_lint_load_config` | none; the formatter belongs to `code_format` |

Functions: `fast_lint_code_letters`, `fast_lint_code_valid`, `fast_lint_selector_match(code, sel)` (0 none, 1 ALL, 1+len prefix), `fast_lint_list_best`, `fast_lint_rule_enabled(code, select, ignore)`, `fast_lint_suppress_scan(line, &kind, &after)`, `fast_lint_suppress_covers(line, code, &covered)` (exact code), `fast_lint_line_width(line, tab)`, `fast_lint_line_too_long(line, limit, tab)`, `fast_lint_exit_code(remaining, fixed, failed, exit_zero, nonzero_on_fix)`; and the built `fast_lint_main(argv, names, sources, cwd, stdin, &out, &err) -> int64`, `fast_lint_check_source(name, src, args, &out) -> int64`, `fast_lint_apply_fixes(name, src, args, &out, &applied) -> int64` (I001, W291, W293, W391, W292), `fast_lint_import_order_sort_imports(src, &out, &blocks) -> int64`, `fast_lint_load_config(text, pyproject) -> RfConf`. `fast_lint_format_source` and `fast_lint_server_run` are gone (formatter: `code_format`; no language server).

## Part `style_lint` (converted from flake8)

Part `style_lint` of the module `code_quality`; the folder `style_lint/` has its own facade `vpi.vtra` (parts `errors`, `rules`, `cp`, `tok`, `fctx`, `pcs_phys`, `pcs_a`, `pcs_b`, `pcs_c`, `proc`, `pf_state`, `pf_fmt`, `pf_scope`, `pf_check`, `pf_run`, `mccabe`, `sl_util`, `sl_opts`, `driver`). `$import: $sd::code_quality;`

| Python | Vetra | Reason |
| :--- | :--- | :--- |
| `flake8.main.cli.main(argv)` | `style_lint_main(argv, names, sources, bad_names, bad_reasons, cwd, home, stdin, &mut out, &mut err, &mut out_name, &mut out_file) -> int64` | no file system access: the files of the project are passed in (`names` relative to `cwd` or absolute, `sources` their bytes; `bad_names` / `bad_reasons` the files that exist but cannot be read, `home` the folder where the search for a configuration file stops), the output comes back in lists; `out_name` / `out_file` hold the `--output-file` target and its text |
| `FileChecker.run_checks` | `sl_check_file(o, name, src, &mut f)` | one file: E999, or C901, F, E/W sorted by line and column |
| `DecisionEngine` | `sl_decider_new(...)`, `sl_decide(d, code)` | select / ignore with the explicit and the longest prefix rules |
| `Violation.is_inline_ignored` | `sl_inline_ignored(physical_line, code)` | `# noqa` regular expression by hand |
| `utils.parse_files_to_codes_mapping` | `sl_parse_per_file(text, &mut patterns, &mut codes)` | per-file-ignores |
| `configparser.RawConfigParser` | `sl_ini_read(&mut ini, text)` | sections, keys, continuation lines |
| `pyflakes.checker.Checker` | `pf_check_tree(&mut ast, &mut pf, is_init)` | the messages are in `pf.mline`, `pf.mcol`, `pf.mtext` |
| `mccabe.PathGraphingAstVisitor` | `mc_check(ast, max_complexity, &mut lines, &mut cols, &mut texts)` | C901 |
| `pycodestyle` checks | `pcs_<name>(ctx, &mut out)` per logical line, `pcs_physical` per physical line, `fl_process_tokens(&mut ctx)` | token based |

Older helpers `style_lint_lower`, `style_lint_alnum`, `style_lint_starts_ci`, `style_lint_suppress_scan`, `style_lint_suppress_covers`, `style_lint_best_prefix`, `style_lint_decide`, `style_lint_default_ignored`, `style_lint_line_too_long`, `style_lint_trailing_ws`, `style_lint_cyclomatic_complexity`, `style_lint_exit_code` stay in `rules.vtra`. The stubs `style_lint_check_source`, `style_lint_check_paths`, `style_lint_plugin_load`, `style_lint_load_config`, `style_lint_format_report`, `style_lint_run_parallel` and `ERR_STYLE_LINT_NOT_IMPLEMENTED` are gone.

Command line: `vquality style [-C <folder>] [flake8 options] FILE|FOLDER...`.

## Part `semantic_lint` (the linter for Vetra sources)

Part `semantic_lint` of the module `code_quality`; all parts share the facade `vpi.vtra`. The part lints `.vtra` sources (the rule catalog of `docs/std/core/std-lint-and-analysis-library.md` section 4); it is not a port of pylint. The command is `vsem` (`vetra/vdk/tools/vsem/vsem.vtra`).

Types: `SvCfg { level (one per rule), cyclomatic, arguments, fn_lines, nesting, file_lines, type_case, name_length }`, `SvDiag { rule, level, line, col, eline, ecol, bstart, bend, text, help, reps, fstart, fend, ftext, fmode }` (the edits of the fix and how far it can be trusted: 0 none, 1 machine_applicable, 2 maybe_incorrect). The parts: `sv_scan`, `sv_names` (name predicates: `sv_snake_ok`, `sv_screaming_ok`, `sv_reserved_form`, `sv_to_snake`), `sv_core` (rule table, levels, attribute scopes, `sv_rule_tag`, `sv_rule_doc`), `sv_decl` (declaration and naming rules, `sv_check_file`), `sv_rules` (`semantic_lint_check_source_in(src, &cfg, enum_names, enum_variants, &out)` for the enums of other files, `semantic_lint_enum_index(sources, &names, &variants)` to build them), `sv_fix` (`semantic_lint_apply_fixes(src, &cfg, enum_names, enum_variants, all, &out) -> uint64`, the baseline helpers), `sv_main` (`semantic_lint_main_ex(argv, names, sources, &out, &err, &fixed, baseline_text, &write_baseline_text)` for `--fix` and baselines).

Functions: `semantic_lint_check_source(src, &cfg, &out) -> int64` (the diagnostics in the order of the lines), `semantic_lint_load_config(text, &cfg, &bad_line) -> bool` (lines `rule = level` and `thresholds.name = N`), `semantic_lint_main(argv, names, sources, &out, &err) -> int64` (options `--allow=R --warn=R --deny=R --forbid=R --deny-warnings --strict-naming --cap-lints=L --dependency=P --max-errors=N --type-case=snake|pascal --message-format=short|json|sarif --error-format=short|json|sarif --explain=R --list-rules --fix[=all] --baseline=P --write-baseline=P --max-*`; exit 0, 1 at the error limit, 2, 9), `sv_cfg_new`, `sv_rule_find(name)`, `sv_rule_id/name/group(r)`, `sv_scan(src) -> SvSrc` (units with lines, columns and matching brackets). Levels `SV_LV_ALLOW/WARN/DENY/FORBID`; `SV_RULES` is the number of rules.

## Part `security_lint` (converted from bandit)

Part `security_lint` of the module `code_quality`; all parts share the facade `vpi.vtra`. `$import: $sd::code_quality;`  (`--root sd=<vetra>/std/devtools`).


| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Issue`, `Context` classes | numbers: severity and confidence 0 undefined, 1 low, 2 medium, 3 high; test id as number plus family | classes, strings as values |
| `-t`, `-s` lists | comma separated `&[uint8]` text scanned in place | lists of strings |
| boolean results | `uint64` 1 or 0 | none |
| `Result[T, E]` | status `int64` (0 success, else `ERR_SECURITY_LINT_*`) | generics |

Functions: `security_lint_parse_id`, `security_lint_level_from_flags`, `security_lint_issue_reported`, `security_lint_id_in_list`, `security_lint_skip_matches`, `security_lint_exit_code`; built: `security_lint_main`, `security_lint_scan_source`, `security_lint_blacklist_records`, `security_lint_baseline_parse`, `security_lint_baseline_compare`, `security_lint_issue_equal`, `security_lint_config_yaml`, `security_lint_config_ini`. Existing modules reused: none.

## Part `code_format` (a formatter for Vetra sources)

Import `$import: $sd::code_quality;` and use the names below. The texts are `$list[uint8]`; the library reads and writes a file only in `code_format_format_file_in_place`.

| Name | Meaning |
| :--- | :--- |
| `code_format_format_str(&src, &out) -> int64` | 0 and the canonical text appended to `out`, or `ERR_CODE_FORMAT_CANNOT_PARSE` |
| `code_format_format_file_contents(&src, &out, &changed) -> int64` | the same; `out` is written only when `changed` |
| `code_format_check(&src) -> int64` | 0 or `ERR_CODE_FORMAT_WOULD_REFORMAT` |
| `code_format_diff(&name, &before, &after, &out) -> bool` | unified diff, true when they differ |
| `code_format_format_file_in_place(path, check_only, &changed) -> int64` | |
| `code_format_assert_equivalent(&before, &after) -> int64` | 0, `ERR_CODE_FORMAT_CANNOT_PARSE` or `ERR_CODE_FORMAT_INVALID_INPUT` (the tokens differ) |
| `code_format_assert_stable(&dst) -> int64` | 0 or `ERR_CODE_FORMAT_WOULD_REFORMAT` |
| `code_format_main_ex(&argv, &names, &srcs, &out, &err, &formatted) -> int64` | the command on texts the caller has read; `formatted[i]` is the new text of file i when `--emit=files` changes it |

Helpers kept from black: `code_format_line_fits`, `code_format_magic_trailing_comma`, `code_format_blank_lines`, `code_format_normalize_prefix`.

## Part `identifier_spell` (converted from typos)

Part `identifier_spell` of the module `code_quality`; all parts share the facade `vpi.vtra`. `$import: $sd::code_quality;`  (`--root sd=<vetra>/std/devtools`).


| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Identifier::split` iterator of `Word` | `identifier_spell_next_word` returning start, end and a case kind (1 lower, 2 title, 3 upper) | iterators, records of strings |
| `Case`, locale and format enums | numbers (locale 0 en, 1 en-us, 2 en-gb, 3 en-ca, 4 en-au; format 0 silent, 1 brief, 2 long, 3 json) | enums with parsing |
| `Status`, `Typo` | stubs return `ERR_IDENTIFIER_SPELL_NOT_IMPLEMENTED` | maps, strings as values |
| `Result[T, E]` | status `int64` (0 success, else `ERR_IDENTIFIER_SPELL_*`) | generics |

Functions: `identifier_spell_next_word`, `identifier_spell_word_count`, `identifier_spell_looks_like_hex`, `identifier_spell_locale_parse`, `identifier_spell_format_parse`, `identifier_spell_exit_code` (helpers `identifier_spell_is_upper`, `identifier_spell_is_lower`, `identifier_spell_equal_ci` are internal); stubs `identifier_spell_check_path`, `identifier_spell_correct_word`, `identifier_spell_write_fixes`, `identifier_spell_load_config`, `identifier_spell_main`. Existing modules reused: none.

## Part `word_spell` (converted from codespell)

Part `word_spell` of the module `code_quality`; all parts share the facade `vpi.vtra`. `$import: $sd::code_quality;`  (`--root sd=<vetra>/std/devtools`).


| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| regex word iterator | `word_spell_next_word` returning start and end indices | iterators, regex |
| `Misspelling` record, dictionary mapping | line parser only (`word_spell_dict_entry`); no map | hash maps, strings as values |
| case style | number 0 lower, 1 title, 2 upper, 3 mixed | enums |
| `Result[T, E]` | status `int64` (0 success, else `ERR_WORD_SPELL_*`) | generics |

Functions: `word_spell_next_word`, `word_spell_case_kind`, `word_spell_apply_case`, `word_spell_word_in_list`, `word_spell_dict_entry`, `word_spell_exit_code` (helpers `word_spell_is_word_byte`, `word_spell_lower` are internal); stubs `word_spell_check_file`, `word_spell_load_dictionary`, `word_spell_write_changes`, `word_spell_main`. Existing modules reused: none.

## Part `complexity_gate` (converted from xenon)

Part `complexity_gate` of the module `code_quality`; all parts share the facade `vpi.vtra`. `$import: $sd::code_quality;`  (`--root sd=<vetra>/std/devtools`).


Reused module: `radon` (`$import: $sd::complexity_metrics;` in `logic.vtra`) supplies `complexity_metric_cyclomatic_rank` and `complexity_metric_cyclomatic_rank_x100`; the rank tables are not duplicated here.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| rank letters `A`..`F` | numbers 0..5 (`complexity_gate_rank_parse`); 6 or more disables a threshold | enums, optional values |
| list of infringement messages | bit mask (1 absolute, 2 modules, 4 average) | lists of strings |
| real average | integer scaled by 100, rounded up | floats |
| `Result[T, E]` | status `int64` (0 success, else `ERR_COMPLEXITY_GATE_*`) | generics |

Functions: `complexity_gate_rank_parse`, `complexity_gate_average_x100`, `complexity_gate_check`, `complexity_gate_exit_code`; stubs `complexity_gate_analyze`, `complexity_gate_find_infringements`, `complexity_gate_messages`, `complexity_gate_main`.

## Part `complexity_metric` (converted from radon)

Part `complexity_metric` of the module `code_quality`; all parts share the facade `vpi.vtra`. `$import: $sd::code_quality;`  (`--root sd=<vetra>/std/devtools`).


| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Function`, `Class` blocks, `Module` namedtuple | `&[uint64]` slices: construct counts (11 slots) in, `loc sloc comments multi blank` (5 slots) out | records, lists of blocks |
| rank letters `A`..`F` | numbers 0..5 (maintainability 0..2) | enums |
| float averages | integer scaled by 100 (`complexity_metric_cyclomatic_rank_x100`) | floats |
| `Result[T, E]` | status `int64` (0 success, else `ERR_COMPLEXITY_METRIC_*`) | generics |

Functions: `complexity_metric_cyclomatic_total`, `complexity_metric_cyclomatic_rank`, `complexity_metric_cyclomatic_rank_x100`, `complexity_metric_maintainability_rank`, `complexity_metric_raw_counts` (helper `complexity_metric_triples` is internal); stubs `complexity_metric_cyclomatic_visit`, `complexity_metric_halstead`, `complexity_metric_maintainability_compute`, `complexity_metric_average`, `complexity_metric_harvest`, `complexity_metric_main`. Existing modules reused: none.

## Part `import_boundary` (converted from import-linter)

Part `import_boundary` of the module `code_quality`; all parts share the facade `vpi.vtra`. `$import: $sd::code_quality;`  (`--root sd=<vetra>/std/devtools`).


| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `ModuleExpression`, `ImportExpression` objects | text expressions matched in place (`import_boundary_pattern_match`, `import_boundary_ignore_match`) with an `ok` out parameter | classes |
| `ImportGraph` | handle number from `import_boundary_build_graph` (stub) | maps, graphs of strings |
| contract classes | number 0 forbidden, 1 layers, 2 independence | classes with inheritance |
| `Result[T, E]` | status `int64` (0 success, else `ERR_IMPORT_BOUNDARY_*`) | generics |

Functions: `import_boundary_is_descendant`, `import_boundary_pattern_match`, `import_boundary_ignore_match`, `import_boundary_layer_violation`, `import_boundary_contract_type`, `import_boundary_exit_code` (helpers `import_boundary_segments`, `import_boundary_part_equal`, `import_boundary_same` are internal); stubs `import_boundary_build_graph`, `import_boundary_check_contract`, `import_boundary_find_shortest_chain`, `import_boundary_load_config`, `import_boundary_main`. Existing modules reused: none (the graph will be fed by `core/lang_services`).

## Part `dead_prune` (converted from skylos)

Part `dead_prune` of the module `code_quality`; all parts share the facade `vpi.vtra`. `$import: $sd::code_quality;`  (`--root sd=<vetra>/std/devtools`).


| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Definition` flags as booleans | one `uint64` bit set (1 private, 2 dunder, 4 test file, 8 decorated, 16 in `__all__`, 32 dynamic, 64 init file, 128 framework) | records of enums |
| metric enum | numbers 0 complexity, 1 nesting, 2 arguments, 3 lines | enums |
| grade enum | 0 A, 1 B, 2 C, 3 D, 4 F | enums |
| `Result[T, E]` | status `int64` (0 success, else `ERR_DEAD_PRUNE_*`) | generics |

Functions: `dead_prune_confidence`, `dead_prune_reported`, `dead_prune_grade`, `dead_prune_is_default_excluded`, `dead_prune_quality_limit`, `dead_prune_quality_fired`, `dead_prune_gate_exit`; stubs `dead_prune_analyze`, `dead_prune_interactive`, `dead_prune_prune`, `dead_prune_main`. Existing modules reused: none.

## Part `dead_remove` (converted from deadcode)

Part `dead_remove` of the module `code_quality`; all parts share the facade `vpi.vtra`. `$import: $sd::code_quality;`  (`--root sd=<vetra>/std/devtools`).


| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| rule code `DCxx` as text | number 1..12 via `dead_remove_parse_code` | none |
| comma separated option lists | `&[uint8]` text scanned in place (no split lists) | lists of strings |
| `Result[T, E]` | status `int64` (0 success, else `ERR_DEAD_REMOVE_*`) and out parameters | generics |
| boolean results | `uint64` 1 or 0 | none |

Functions: `dead_remove_parse_code`, `dead_remove_code_selected`, `dead_remove_name_ignored`, `dead_remove_exit_code`, `dead_remove_merge_span`; stubs `dead_remove_scan`, `dead_remove_fix`, `dead_remove_main`. Existing modules reused: none.

## Part `unused_find` (converted from vulture)

Part `unused_find` of the module `code_quality`; all parts share the facade `vpi.vtra`. `$import: $sd::code_quality;`  (`--root sd=<vetra>/std/devtools`).


| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Item`, `Vulture` classes, `$str` fields | kind numbers (0 attribute .. 8 argument) and `uint64` out parameters | strings as values, classes |
| `Result[T, E]` | status `int64` (0 success, else `ERR_UNUSED_FIND_*`) | generics |
| boolean results | `uint64` 1 or 0 | none |

Functions: `unused_find_confidence`, `unused_find_is_special_name`, `unused_find_glob_match`, `unused_find_reported`, `unused_find_item_size`, `unused_find_suppress_kind`; stubs `unused_find_scan`, `unused_find_make_whitelist`, `unused_find_main`. Existing modules reused: none (the scan layer will use `core/lint_analysis`).

## Part `dependency_check` (converted from deptry)

Part `dependency_check` of the module `code_quality`; all parts share the facade `vpi.vtra`. `$import: $sd::code_quality;`  (`--root sd=<vetra>/std/devtools`).


| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| version objects, `Dependency`, `Module` classes | dotted text compared in place, components read on demand | strings as values, classes |
| comparison operator enum | numbers 0 `==`, 1 `!=`, 2 `>=`, 3 `>`, 4 `<=`, 5 `<`, 6 `~=` | enums with parsing |
| ordering result | out parameter 0 less, 1 equal, 2 greater | none |
| `Result[T, E]` | status `int64` (0 success, else `ERR_DEPENDENCY_CHECK_*`) | generics |

Functions: `dependency_check_normalize`, `dependency_check_names_equal`, `dependency_check_op_parse`, `dependency_check_version_cmp`, `dependency_check_spec_satisfied`, `dependency_check_rule_number`, `dependency_check_exit_code` (helpers `dependency_check_component`, `dependency_check_component_count` are internal); stubs `dependency_check_check`, `dependency_check_report`, `dependency_check_main`. Existing modules reused: none.
