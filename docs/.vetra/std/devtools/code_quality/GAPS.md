# code_quality: status of the public names per part

The module merges the parts below; each part keeps its own checklist.

## Part `fast_lint` (converted from ruff)

Built: `ruff check` of ruff 0.17.8 for the rule families below on the syntax tree of `source_parsing/syntax_tree`, with ruff's rule names, messages and positions; the output was compared with ruff 0.17.8 on 400 library files (7033 diagnostics, all families identical except two UP034 cases and the SIM117/F841 fix markers listed below). The command is `vquality fast` (`fast_lint_main`).

| Name | Status | Reason |
| :--- | :--- | :--- |
| rule code shape, prefix selectors, `ALL`, `select`, `extend-select`, `ignore`, `extend-ignore` (longest prefix wins, ignore wins ties), the default rule set (E4, E7, E9, F) | built | `rules.vtra`, `rf_main.vtra` |
| `ruff.toml`, `.ruff.toml`, `pyproject.toml` `[tool.ruff]` and `[tool.ruff.lint]`: `line-length`, `select`, `ignore`, `extend-select`, `extend-ignore`, `exclude`, `extend-exclude`, `per-file-ignores` (inline table and table form); `--config FILE`, `--isolated` | built | `rf_config.vtra`, `fast_lint_load_config`; other keys (`extend`, `target-version`, `known-first-party`, `[lint.isort]`, `[lint.pep8-naming]`, plugin settings) are not read |
| `# noqa`, `# noqa: CODE`, `# ruff: noqa`, `# flake8: noqa`, `--ignore-noqa` | built | `rf_main.vtra` (`RUF100` unused noqa is not built) |
| pycodestyle E1xx..E7xx, W, pyflakes F, mccabe C901 (`--max-complexity`), E501 width and exemptions | built | `rf_main.vtra`, `rf_rules_e.vtra`, driven by `style_lint` |
| flake8-bugbear B002..B022, B024, B026..B030, B032..B035, B039, B904, B905 | built | `rf_rules_b.vtra`; B023, B025, B031, B911, B912 are not built |
| flake8-simplify SIM101..SIM118 (SIM109 and SIM116 not), SIM201..SIM223, SIM300, SIM401, SIM905, SIM910, SIM911 | built | `rf_rules_s.vtra` |
| flake8-comprehensions C400..C420 | built | `rf_rules_c.vtra` |
| pyupgrade UP001..UP012, UP015..UP026, UP028..UP037, UP039, UP041, UP045, UP050 | built | `rf_rules_u.vtra`, `rf_rules_f.vtra` (UP030..UP032), `rf_rules_t.vtra` (UP035, UP036), `rf_rules_a.vtra` (UP006, UP007, UP019, UP037, UP045); UP013, UP014, UP027, UP038, UP040, UP042..UP044, UP046, UP047, UP049 are not built |
| pep8-naming N801..N818, N999 | built | `rf_rules_n.vtra` |
| isort I001 (sections, member and module order, wrapping, comments, `isort: split/off/on/skip/skip_file`), first-party modules from the project files | built | `rf_rules_i.vtra`; `I002` required imports and the `[lint.isort]` settings are not built |
| `--output-format` concise (default) | built | `rf_main.vtra`; `full`, `json`, `junit`, `grouped`, `github`, `gitlab`, `pylint`, `rdjson`, `azure`, `sarif` are not built |
| `[*]` fix markers and the "fixable / unsafe fixes" summary | built | `rf_fix_flag` knows which rules have safe fixes (a table of codes plus the F401, F841, SIM117, SIM118, UP035 cases); an unmarked fixable rule counts as an unsafe fix |
| `--fix` of a file, fixes as edits | partly built | `fast_lint_apply_fixes` applies I001, W291, W293, W391, W292 only; the other fixes are not built (the `vquality fast` command does not rewrite files) |
| isort of a source | built | `fast_lint_import_order_sort_imports` |
| `ruff format` | moved | belongs to `code_format` (black style); there is no `fast_lint_format_source` |
| `ruff server`, `ruff analyze graph`, `ruff clean`, `ruff rule`, `ruff linter`, `ruff config`, `ruff version` | not built | no language server; `fast_lint_server_run` was removed |
| cache (`.ruff_cache`), `--watch`, `--preview`, `--diff`, `--statistics` of fixes | not built | file system state |
| the other rule families (PL, RUF, S, D, ANN, ARG, PT, RET, TRY, PERF, FURB, ...) | not built | each needs its own port |

## Part `style_lint` (converted from flake8)

Built: a port of flake8 7.5 with pycodestyle 2.15 (E1xx..E7xx, W1..W6, all logical and physical line checks), pyflakes 4.1 (F401..F901: scopes, bindings, deferred functions, string annotations, str.format and % format checks, doctests with `--doctests`), mccabe 0.7 (C901) and the flake8 driver (E999, noqa, select/ignore, per-file-ignores, formats, configuration files, file discovery). `style_lint_main` is the command line (`vquality style`). Output was compared with flake8 itself: 400 stdlib files for E/W, F and C901 each, 737 pyflakes test snippets, 189 mixed files, 160 of 165 mutated files for E999, and 58 command line scenarios (`tests/vdk/vlib_run/style_lint_test.vtra`).

| Name | Status | Reason |
| :--- | :--- | :--- |
| pycodestyle E1xx..E9xx, W1xx..W6xx (`--max-line-length`, `--max-doc-length`, `--indent-size`, `--hang-closing`) | built | `style_lint/pcs_*.vtra`, `proc.vtra`, `tok.vtra` (a clone of the Python 3.14 tokenizer) |
| pyflakes F401..F901 | built | `style_lint/pf_*.vtra`; `--builtins` works; lazy imports (Python 3.15) are not ported |
| mccabe C901, `--max-complexity` | built | `style_lint/mccabe.vtra` |
| `# noqa`, `# noqa: E501,W291`, `# flake8: noqa`, `--disable-noqa`, the line mapping of multi line statements | built | `driver.vtra`, `sl_util.vtra` |
| --select, --ignore, --extend-select, --extend-ignore, --per-file-ignores, default extend-ignore | built | `sl_util.vtra` (DecisionEngine with the longest prefix rule) |
| --format (default, pylint, quiet-filename, quiet-nothing, format strings), --show-source, --statistics, --count, --exit-zero, --output-file, --tee, --color, -q | built | `driver.vtra` |
| --config, --append-config, --isolated, setup.cfg, tox.ini, .flake8 (discovery upwards from the working folder), `_` or `-` in names | built | `sl_opts.vtra`; the upward search stops at the home folder (passed by the caller) |
| files, folders, `--exclude`, `--extend-exclude`, `--filename`, `-` for standard input, `--stdin-display-name` | built | `driver.vtra` |
| E999 syntax errors | subset | message and position match CPython on all but 1 of the 165 mutated files; the comma suggestion, "':' expected after dictionary key" and the positions of indentation errors are ported; one "expected an indented block" case after a comment line is one column off |
| E902 | built | a missing file, and a file the caller could not read (`bad_names`, `bad_reasons` of `style_lint_main`); token errors are E999 as in flake8 |
| --jobs, -v | accepted | the files are checked one after the other; -v only counts (logging has no effect on the output) |
| plugin entry points (flake8.extension, flake8.report), `[flake8:local-plugins]`, --enable-extensions | out-of-scope | plugins are Python code; a local-plugins section produces a warning on standard error, the other options are accepted and ignored |
| --require-plugins | built | only flake8, mccabe, pycodestyle and pyflakes count as installed; the error text and exit code are those of flake8 |
| --doctests | built | `pf_run.vtra` (port of `doctest.DocTestParser.get_examples` and `handleDoctests`, F721 for a syntax error in an example) |
| --bug-report | built | JSON as flake8 prints it, with the Vetra platform and the three plugin versions |
| --benchmark | subset | the four statistics blocks of flake8; seconds have a resolution of one second (`$sys_time`) |
| source encodings (a coding comment) | built | utf-8, latin-1, ascii, cp1252, iso-8859-15, cp1251; other names and failed decoding read as Latin-1 like flake8 does after a decoding failure |
| `\w` and `str.isidentifier` for non ASCII text, float key repr in F601 | subset | approximations in `cp.vtra`, `pf_check.vtra` |

## Part `semantic_lint` (the linter for Vetra sources)

Built: a linter for `.vtra` sources that decides every rule on the text of one source: units with lines and columns, matching brackets, statements and blocks, then the rules below. Checked by `tests/vdk/vlib_run/semantic_lint_test.vtra` (about 150 cases written from the rule definitions) and by a run over `vlib/stdlib` (about 350 diagnostics; every unused variable and self assignment that were inspected were real). There is no second implementation to compare with, so the rule definitions are the only oracle. The earlier pylint-oriented names of this part (message tables, score, pragma scanner, `semantic_lint_check_paths`, `_tree_parse`, `_load_rcfile`, `_load_plugin`, `_run_parallel`, `_package_diagram`, `_duplicate_scan`) were removed.

| Name | Status | Reason |
| :--- | :--- | :--- |
| FLOW-L01 `unreachable_code`, FLOW-L04 `switch_no_default` | built | `sv_rules.vtra`; `$ret`, `$break`, `$continue`, `$panic`, `$unreachable` end a block |
| UNUSED-L01 `unused_variables`, UNUSED-L04 `unused_parameters` | built | a plain `x <- v;` is a write, not a read; names with a leading `_` stay; names in `f"..."` count as reads |
| BUG-L04 `self_assignment`, BUG-L05 `identical_branches`, BUG-L06 `identical_operands` | built | `a == a`, `a != a`, `a - a` on a name declared float are the NaN tests and are not reported; `a / a` is never reported |
| IMPORT-L02 `duplicate_import`, SAFE-L03 `hardcoded_secret`, DOC-L01 `missing_docs` | built | missing_docs applies to a function named in an `$export` list of the same file |
| CPLX-L01 `cyclomatic_complexity`, CPLX-L03 `too_many_arguments`, CPLX-L04 `function_length`, CPLX-L05 `nesting_depth`, CPLX-L06 `file_length` | built | thresholds from `thresholds.*` of the settings or `--max-*` |
| levels allow, warn, deny, forbid, `--allow/--warn/--deny/--forbid`, `warnings`, settings text, `--deny-warnings`, `--message-format=short|json`, `--list-rules` | built | `sv_main.vtra`; the command `vsem`; exit 0, 2, 9 |
| NAME-L01..L10, L12, L13 naming rules of `docs/conventions/naming-and-identifiers.md` section 10.3 | built | `sv_names.vtra` (the name predicates), `sv_decl.vtra` (which words are declarations). Variables, parameters, functions, fields, modules (import words), attributes: snake_case with the Tier 2 forms; constants: SCREAMING; types, variants, type parameters: snake_case by default and PascalCase with `--type-case=pascal` or `naming.type_case = pascal` (R11-NAME-01, still pending in the document); acronym runs; trailing underscores; length over 63 (allow by default); built-in names; names that differ by case; a `@generated` file reports once; a file or folder name (L13: letters, digits, `_`, `-`, no leading digit, snake_case) |
| NAME-L11 `foreign_name_unmapped` | built | a non-conforming `$fn` inside `$extern` without `@link_name` right before it |
| E0816, E0817, E0818 lexical errors | built | non-ASCII next to a word, name over 255, reserved forms (`___x`, `__x`, `_X`, `a__b`); they start at forbid and no option, setting or attribute lowers them |
| LOOP-L01 `shadow_loop_var`, LOOP-L02 `always_true_cond`, LOOP-L03 `spin_wait`, SUSP-L01 `shadows_keyword_alias`, SUSP-L02 `float_equality`, LINT-L01 `unfulfilled_lint_expectation` | built | the `L_` tags of `conditional,control-and-loops.md` and the lint list of `vetra lint`; the always-true condition is decided for `$for ($var: u8 i <- 0; i <= 255; ...)` with a declared integer type; float equality is a float name or literal against a float name or literal (not `v != v`) |
| `@warn.allow`, `@warn.expect`, `@warn.warn`, `@error.deny`, `@error.forbid` | built | the attribute applies to the item that follows it; the argument is a rule, a tag `L_NAME` or a group; a forbidden rule is not lowered by an attribute |
| groups `correctness style naming perf suspicious pedantic unsafe deprecated future_incompat docs complexity lexical`, `--strict-naming`, `--cap-lints` with `--dependency`, `--max-errors`, `--explain`, `lint.level.<rule>` | built | `naming` is a sub-group of `style`; `--deny warnings` takes the next word |
| report formats | built | `short` (`path:line:col: severity[code]: message`), `--message-format=json` (the flat record of the CLI document), `--error-format=json` (`vetra.diagnostic/1`), `sarif` (2.1.0); messages are one line, lower-case first word, at most 120 symbols, no final period; the same finding twice is collapsed with `(repeated N times)`; findings come in the order of file, line, column, errors before warnings on one span |
| loop labels `'name:` with `$break 'name` / `$continue 'name`: LOOP-L04 `label_shadow` (W_LABEL_SHADOW), LABEL-L01 `undeclared_label`, LABEL-L02 `label_across_fn`; the label name is checked as snake_case | built | the scanner reads `'name` (not followed by a closing apostrophe) as one word, so `'a'` stays a character; the labels in scope are kept per function |
| raw identifiers `r#name` | built | one word for the scanner; the name after `r#` is checked like any name, may be a keyword or built-in name, and `r#self`, `r#Self`, `r#super`, `r#_`, `r#$x`, `r#__x__` are RAW-L01 (a lexical error, no level) |
| NAME-L14 `digit_separated` (sha_256, utf_8) | built, off by default | a word of only digits after a word of only letters; only the writer knows whether the digits are a number of their own (`x86_64`, `sha3_256`, `mat_4x4` pass) |
| FLOW-L06 `unreachable_arm` (L_UNREACHABLE_ARM) | built | a catch-all (`else:`, `$default`, `_ =>`) after unguarded arms that name every variant of an enum, or `Some`+`None`, or `Ok`+`Err`. The enums come from every file of the run (`semantic_lint_enum_index`), so an arm may name a variant of an enum from another file, as `m::E::v`, `E::v` or the bare `v` when one enum only has that variant |
| ASYNC-L01 `cancel_dropped` (L_CANCEL_DROPPED) | built | decided by the type of the parameter: `Deadline`, `CancelToken`, `CancelSource` or `CancellationToken` (also inside `Option[..]`, `&..`), in a function that awaits and never reads it; the name no longer matters. A type alias that hides the name is not followed |
| ASYNC-L02 `select_no_default`, ASYNC-L03 `yield_outside_routine`, PAR-L01 `par_for_mut_capture` | built | `$select` in a `$nano_routine` with no `$default` and no `$timeout`; `$yield` in a plain `$fn` (the stdlib has about 170 of them); a `$par_for` body that writes a name declared outside it, or indexes with something other than the loop variable, unless the name is `$atomic` |
| `--fix`, `--fix=all`, `fixits`, `suggestions`, SARIF `fixes` | built | renames of every spelling in the file (machine_applicable for variables, parameters, type parameters, labels and `a__b`, when the new spelling is free; maybe_incorrect for constants, functions, fields, types, variants, `_Name`, trailing underscores, or a taken spelling), and the `@link_name` that a foreign name gets; the edits of one finding go in together or not at all; a file is replaced by writing a new file and renaming |
| baselines `--baseline=FILE`, `--write-baseline=FILE` | built | a line `rule id TAB path TAB message` covers one finding; line numbers are not part of the key |
| SUSP-L03 `confusable_ident` (L_CONFUSABLE_IDENT) | built, warn | two names in one scope with the same look: I, l, L and 1, O and 0, `rn` and `m`, `vv` and `w`, case ignored. Look-alikes from other scripts are E0816 already, as names are ASCII only |
| a real type check for arms (the type of the `$switch` value) | not built | the arms are matched by the names of the enums of the run; the value that is switched on is not typed |
| FLOW-L02, L03, L05..L14, UNUSED-L02, L03, L05..L08, BUG-L01..L03, L07..L11, SAFE-L01, L02, L04..L07, PERF, DOC-L02, L03, DEAD, DEP, ARCH, IMPORT-L01, L03 | not built | they need names resolved across the module, types, or the whole project |

## Part `security_lint` (converted from bandit)

Port of bandit 1.9.4, checked against bandit on 400 files of the CPython library, hand written corpora and the report of each formatter. Document: `docs/std/devtools/std-devtools-code-quality-library.md`; command line: `vquality security`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| plugins `B101`..`B704` (42), blacklist `B301`..`B323`, `B401`..`B415`, `B001` filter | built | `security_lint/tests_*.vtra`, `blacklist.vtra`; the same findings as bandit |
| `BanditNodeVisitor`, `Context`, `BanditTestSet`, `utils.linerange`, `DeepAssignation` | built | `core`, `ctx`, `scan` |
| `# nosec`, `# nosec B101,name`, `--ignore-nosec` | built | including bandit's last-token quirk and the nosec / skipped counters |
| `-l`, `-i`, `--severity-level`, `--confidence-level`, `-t`, `-s`, `-n`, `-a`, `-q`, `-v`, `--exit-zero` | built | `api` |
| `-r`, `-x`, include / exclude globs, `.bandit` discovery, `--ini` | built | `api`, `config` |
| `-c` YAML and `[tool.bandit]`, per-plugin options | built | `config` (YAML subset: mappings, lists, flow lists, quoted scalars) |
| `-b/--baseline` with candidates | built | `baseline` |
| formatters `txt screen json csv xml yaml custom` | built | `report`; `--msg-template` supports `{name!r:spec}` format specs |
| formatters `html`, `sarif` | not built | reported as an error |
| `-p/--profile`, `profiles`, `blacklist_calls`, `blacklist_imports` | not built | legacy keys; reported as an error |
| stdin target `-`, plugin entry points, `-d` debug log | not built | |

## Part `code_format` (a formatter for Vetra sources)

The formatter of Vetra sources is `vetra fmt` (`vdk/tools/vfmt`, rules in `docs/platform/vdk/21-vetra-fmt-formatter-specification.md`). The library is that formatter as in-memory functions; the command and the library share `tools/vfmt/format.vtra` (the rules) and `tools/vfmt/text.vtra` (the text level and the unified diff), so there is one formatter. Python black is not ported: it formats Python, and the spec forbids what black does (no wrapping or joining of lines, no line length).

| Name | Status | Reason |
| :--- | :--- | :--- |
| `code_format_format_str(src, &out)` | built | the canonical text; `ERR_CODE_FORMAT_CANNOT_PARSE` for an unbalanced delimiter or an unterminated string or comment (spec 2.4); a file written with `$layout: indented` follows its own rules |
| `code_format_format_file_contents(src, &out, &changed)` | built | `changed` replaces the `NothingChanged` exception |
| `code_format_check(src)` | built | 0, or `ERR_CODE_FORMAT_WOULD_REFORMAT` |
| `code_format_diff(name, before, after, &out)` | built | unified diff |
| `code_format_format_file_in_place(path, check_only, &changed)` | built | writes a new file beside the old one and renames it |
| `code_format_assert_equivalent(before, after)` | built | compares the units that are not `;`, `,`, `{`, `}` (the closed list of 11.1) as a multiset: a count and two order independent sums of a 64 bit hash, so a lost, changed or added token is seen, a moved import is not; a collision is possible in principle, not found |
| `code_format_assert_stable(dst)` | built | formatting `dst` gives `dst` |
| `code_format_main_ex(argv, names, srcs, &out, &err, &formatted)` | built | `--check`, `--emit=files\|stdout\|diff`, `--json`, `--ident=`, `--print-ident`; exit 0, 9 (would change), 1 (refused), 2 (bad option); the caller reads and writes the files |
| `--config=FILE`, `--stdin`, `--write`, `--files=` | in the command only | file and process level (`vfmt`) |
| `--modernize` (13.3) | not built | not part of the canonical function |
| rules of black (line length 88, magic trailing comma, blank lines, prefix normalisation) | kept as helpers | `code_format_line_fits`, `code_format_magic_trailing_comma`, `code_format_blank_lines`, `code_format_normalize_prefix`; they are not used by the Vetra formatter |
| Mode, TargetVersion, Feature, WriteBack, black.cache, blackd, black-primer | out-of-scope | Python API, cache and service of black |

The library imports the tools folder (`vdk/tools/vfmt`) because the formatter was written there first; moving the engine into `vlib` is a rename of two imports.

## Part `word_spell` (converted from codespell) and Part `identifier_spell` (converted from typos)

Both are built on one dictionary (`word_spell/ws_dict.vtra`): the codespell line format `wrong->right`, lower case, a comma in the right side makes the line "report only" (candidates, or a reason after the last comma), a typographic apostrophe is added for each key with an apostrophe, a later line replaces an earlier one, sorted keys with binary search (the 65 thousand lines of the codespell `dictionary.txt` load and answer in a few seconds). The command is `vdk/tools/vspell` (`vspell words ...`, `vspell idents ...`).

**Data.** The built-in table (`word_spell/ws_table.vtra`, about 1000 lines of common misspellings of words used in code and comments) was written for this library. The dictionaries of codespell and typos are not copied into the repository (codespell's data is GPL-2): a project passes them with `-D FILE` and they load the same way; with a file that is given, the built-in table is used only with `--builtin`. The locale table (en-us flags British spellings, en-gb the reverse, about 90 pairs) is short; `typos-varcon` is not ported, and en-ca and en-au have no table.

| Name | Status | Reason |
| :--- | :--- | :--- |
| word_spell: words `[\w\-']` (ASCII, `_`, `-`, `'`, every byte above 127) looked up in lower case | built | `word_spell_check_text`; a word with `_` is one word, as in codespell |
| word_spell: `fix_case` | built | `word_spell_fix_case` (Capitalized candidates, UPPER) |
| word_spell: `-I`, `-L`, `--ignore-words-list` | built | the words are kept out of the dictionary and are not looked up as written |
| word_spell: `codespell:ignore [words]`, `codespell:ignore-next-line [words]` | built | after a punctuation mark, as in codespell |
| word_spell: `[sic]` (`--ignore-sic`), the escape rule (`\nteh`) | built | |
| word_spell: `-w` | built | `word_spell_apply`; only entries with one candidate and no reason |
| word_spell: `-q` bit 4 and 8, `--count`, `-D`, `--builtin`, exit 65 | built | `word_spell_main_ex` |
| word_spell: `-` as the standard input format (`line: text`, tab, `word ==> fix`) | built | |
| word_spell: `--uri-ignore-words-list`, `--ignore-regex`, `--ignore-multiline-regex`, `--regex` | not built | no regular expressions |
| word_spell: `-S` skip globs, `-r` walking | in the command | the command walks folders and skips `.git` and files with a NUL byte; no skip globs |
| word_spell: `-C/-B/-A` context, colors, `Summary`, `-i` interactive | not built | terminal |
| word_spell: `-e` encoding detection, `[codespell]` / `[tool.codespell]` config | not built | the files are read as bytes; no INI or pyproject reader |
| identifier_spell: identifiers, words (`_`, digits, lower to upper, capital runs), case of the correction | built | `identifier_spell_check_text`; ASCII only |
| identifier_spell: ignored tokens: hex (8+ digits, `0x`), UUID, base64 (90+ bytes), URL, e-mail | built | |
| identifier_spell: `extend-identifiers`, `extend-words` (ignore when equal) | built | `_typos.toml` subset reader `identifier_spell_load_config` |
| identifier_spell: `check-filename`, `check-file`, `locale`, `[files] extend-exclude` | built | with glob matching of `*`, `**`, `?` |
| identifier_spell: `extend-ignore-re`, `extend-ignore-identifiers-re`, `extend-ignore-words-re`, `[type.*]`, `--type-list` | not built | no regular expressions, no file types |
| identifier_spell: `--format=silent\|brief\|long\|json`, `--diff`, `-w`, `--identifiers`, `--words`, exit 2 | built | the layouts follow typos; the wording of the long format for several candidates ("one of") and the one-hunk-per-line diff are this library's own; `--identifiers` and `--words` list each name once, in order |
| identifier_spell: candidates with a comma or a reason are never written | built | |
| identifier_spell: `--hidden`, `--no-ignore*`, `--threads`, `.gitignore` walking, colors | not built | |
| identifier_spell: `typos-dict`, `typos-vars`, `varcon` data | not copied | pass a dictionary with `-D` |
| word_spell: `word_spell_next_word`, `word_spell_case_kind`, `word_spell_apply_case`, `word_spell_word_in_list`, `word_spell_dict_entry`; identifier_spell: `identifier_spell_next_word`, `identifier_spell_word_count`, `identifier_spell_looks_like_hex`, `identifier_spell_locale_parse`, `identifier_spell_format_parse`, `identifier_spell_exit_code` | kept | the first helpers, on raw slices; the new code does not use them |

## Part `complexity_gate` (converted from xenon)

The threshold policy is built on top of the radon rank tables; analysis, messages and the command line are stubs. Document: `docs/std/devtools/std-devtools-code-quality-library.md`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| rank option values (`-a`, `-m`, `-b`) | built | `complexity_gate_rank_parse` |
| average complexity | built | `complexity_gate_average_x100` (scaled, rounded up) |
| `find_infringements` policy (absolute, modules, average) | built | `complexity_gate_check` computes the mask from aggregates |
| exit status | built | `complexity_gate_exit_code` |
| `xenon.core.analyze` | stub | needs radon analysis, files |
| `find_infringements` message list | stub | needs strings and lists (`complexity_gate_find_infringements`, `complexity_gate_messages`) |
| `main`, `--exclude`, `--ignore`, `--no-assert`, `--version` | stub | argv, files |
| `argparse` layer, logging | out-of-scope | host library behaviour |
| legacy repository source (`xenon.repository`) | out-of-scope | remote protocol of an old release, not used by the policy |

## Part `complexity_metric` (converted from radon)

Complexity arithmetic, ranks and a line based raw counter are built; the AST visitors, floating point metrics and the command line are stubs. Document: `docs/std/devtools/std-devtools-code-quality-library.md`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| `GET_COMPLEXITY`, per construct rules | built | `complexity_metric_cyclomatic_total` over construct counts |
| `cc_rank`, `MI_RANKS`-style tables | built | `complexity_metric_cyclomatic_rank`, `complexity_metric_cyclomatic_rank_x100` |
| `mi_rank` | built | `complexity_metric_maintainability_rank` |
| `raw.analyze`, `Module` | subset | loc, sloc, comments, multi, blank counted by lines; LLOC and multi line strings that are not docstrings missing |
| `average_complexity` | stub | needs the block list (`complexity_metric_average`) |
| `ComplexityVisitor`, `cc_visit`, `cc_visit_ast`, `sorted_results`, `add_inner_blocks` | stub | needs Python front end (`complexity_metric_cyclomatic_visit`) |
| `h_visit`, `HalsteadVisitor`, `HalsteadReport` | stub | needs AST and `log2` (`complexity_metric_halstead`) |
| `mi_visit`, `mi_compute` | stub | needs `ln`, `sin` (`complexity_metric_maintainability_compute`) |
| `Harvester`, `CCHarvester`, `RawHarvester`, `MIHarvester`, `HCHarvester`, `cc`, `raw`, `mi`, `hal` commands | stub | files and text building (`complexity_metric_harvest`, `complexity_metric_main`) |
| `Function`, `Class`, `code2ast`, `dfs` | out-of-scope | `ast` records |
| `tokenize` based `_generate`, `_split` | out-of-scope | Python tokenizer |
| `iter_filenames`, `explore_directories`, `strip_ipython`, `get_content` | out-of-scope | file system and notebooks |
| `cc_to_dict`, `raw_to_dict`, `dict_to_xml`, `dict_to_codeclimate_issues`, `get_remediation_points` | out-of-scope | output formats |
| `radon.cfg`, `setup.cfg`, `tox.ini` `[radon]` keys | out-of-scope | INI reader |

## Part `import_boundary` (converted from import-linter)

Name arithmetic, expressions, the layer rule, contract names and exit status are built; graph building, contract checks, configuration and the command line are stubs. Document: `docs/std/devtools/std-devtools-code-quality-library.md`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| descendant rule (`find_descendants` semantics on names) | built | `import_boundary_is_descendant` |
| `ModuleExpression.matches`, `*`, `**` | subset | at most 16 parts; no partial wildcards inside a part |
| `ImportExpression`, `ignore_imports` lines | built | `import_boundary_ignore_match` |
| layer ordering, `a \| b` independent siblings | built | `import_boundary_layer_violation` (the sweep over the graph is a stub) |
| contract `type` names `forbidden layers independence` | subset | custom dotted classes out of scope |
| exit status | built | `import_boundary_exit_code` |
| `grimp.build_graph`, `ImportGraph` methods (`find_shortest_chain`, `find_upstream_modules`, ...) | stub | needs Python front end, maps and graph search over strings |
| `Contract.check`, `ContractCheck`, `find_illegal_dependencies_for_layers` | stub | needs the graph |
| `.importlinter`, `[tool.importlinter]`, session keys | stub | INI and TOML readers |
| `lint-imports` options, `main` | stub | argv and files |
| Rust scanner `_rustgrimp`, cache | out-of-scope | scanner and file cache |
| `fields.*`, `output`, `render_broken_contract` | out-of-scope | rendering and field classes |
| `unmatched_ignore_imports_alerting`, `exhaustive`, `containers`, `allow_indirect_imports`, `as_packages` | out-of-scope | operate on the graph |

## Part `dead_prune` (converted from skylos)

Scoring model, quality limits, default excludes, grade and gate are built; analysis, the pruning menu and the command line are stubs. Document: `docs/std/devtools/std-devtools-code-quality-library.md`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| confidence scoring | subset | weights follow the document model, not every release of the tool |
| `--confidence` threshold | built | `dead_prune_reported` |
| grade | built | `dead_prune_grade` |
| default excluded folders, `--list-default-excludes` | built | `dead_prune_is_default_excluded` |
| quality limits `complexity`, `nesting`, `max_args`, `max_lines` | built | `dead_prune_quality_limit`, `dead_prune_quality_fired` |
| `duplicate_strings` | stub | needs string tables |
| `--gate`, `--strict` | built | `dead_prune_gate_exit` |
| `Skylos.analyze`, `Analyzer` | stub | needs Python front end and files |
| `--interactive`, `Pruner`, `--dry-run`, `--comment-out` | stub | needs terminal and file rewrite |
| `main`, `--init`, `[tool.skylos]` | stub | argv, TOML, files |
| `Visitor`, tree-sitter grammars | out-of-scope | parser technology |
| `--secrets`, `--danger` scanners | out-of-scope | pattern catalogues of the original |
| `--table`, `--tree`, `--tui`, `--json` | out-of-scope | rendering |

## Part `dead_remove` (converted from deadcode)

Rule table, selection, globs, exit status and span merging are built; the project scan, the fixer and the command line are stubs. Document: `docs/std/devtools/std-devtools-code-quality-library.md`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| rule codes `DC01`..`DC12` | subset | numbers recognised; message texts not stored; codes above `DC08` follow the document model |
| `--only`, `--ignore` code lists | built | `dead_remove_code_selected` (prefix match) |
| `--ignore-names` globs | subset | `*` and `?`, no `[seq]` |
| exit status | built | `dead_remove_exit_code` |
| fixer span merge | built | `dead_remove_merge_span` |
| `Project.scan`, discovery, resolve | stub | needs Python front end and files |
| `Fixer.apply`, `--fix`, `--dry`, diff | stub | needs files and text building |
| `main`, `parse_args` | stub | needs argv |
| `--ignore-names-in-files`, `--ignore-names-if-inherits-from`, `--ignore-names-if-decorated` | out-of-scope | operate on scan records (stubbed layer) |
| `Visitor`, `Definition`, `Usage` | out-of-scope | `ast` records |
| `Config`, `[tool.deadcode]` | out-of-scope | TOML reader and files |
| `--no-color`, `--count`, `--quiet`, `--verbose` | out-of-scope | output rendering |

## Part `unused_find` (converted from vulture)

Algorithms are built; the Python parser based scan, file access and the command line are stubs. Document: `docs/std/devtools/std-devtools-code-quality-library.md`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| confidence table (`DEFAULT_CONFIDENCE`, kinds) | built | `unused_find_confidence` |
| `_is_special_name`, `_ignore_variable` | built | `unused_find_is_special_name` |
| `_match`, `--ignore-names`, `--exclude` globs | subset | `*` and `?` only, no `[seq]` |
| `min_confidence` filter | built | `unused_find_reported` |
| `Item.size`, `--sort-by-size` | subset | size built, sorting needs lists of records |
| noqa codes `V101`..`V107`, `V201` | built | `unused_find_suppress_kind` |
| `Vulture.scan`, `scavenge`, `get_unused_code`, `report` | stub | needs Python front end, strings, lists |
| `--make-whitelist`, `Item.get_whitelist_string` | stub | needs string building |
| `main`, `ExitCode` | stub | needs argv and files |
| `LoggingNodeVisitor`, `visit_*`, `_ignore_class/function/import/method/attribute/property` | out-of-scope | `ast` visitor of Python source |
| `get_modules`, `read_file`, `format_path`, `is_ast_string`, `condition_is_always_false/true` | out-of-scope | file system and `ast` helpers |
| pyproject `[tool.vulture]` keys | out-of-scope | needs a TOML reader and files |

## Part `dependency_check` (converted from deptry)

Name normalisation, specifier arithmetic, rule numbers and exit status are built; manifests, import extraction, reports and the command line are stubs. Document: `docs/std/devtools/std-devtools-code-quality-library.md`.

| Name | Status | Reason |
| :--- | :--- | :--- |
| PEP 503 name normalisation | built | `dependency_check_normalize`, `dependency_check_names_equal` (64 byte limit for equality) |
| specifier operators `==` `!=` `>=` `>` `<=` `<` `~=` | built | `dependency_check_op_parse`, `dependency_check_spec_satisfied` |
| operator `===` | subset | not parsed (arbitrary equality) |
| dotted version compare | subset | numeric components; PEP 440 pre/post/dev/local segments ignored |
| rules `DEP001`..`DEP005` numbers | built | `dependency_check_rule_number` |
| exit status | built | `dependency_check_exit_code` |
| `DependencyGetter` (poetry, pdm, PEP 621, uv, requirements) | out-of-scope | TOML and file readers |
| Rust import extractor, notebook reader | out-of-scope | needs Python source scanner and JSON |
| `ModuleBuilder`, `importlib.metadata` mapping | out-of-scope | installed metadata |
| `--per-rule-ignores`, `--package-module-name-map`, `noqa` handling | stub | covered by `dependency_check_check` (needs strings as values) |
| `dependency_check_check`, `dependency_check_report`, `dependency_check_main` | stub | files, text building, argv |
| `TextReporter`, `JSONReporter`, `--no-ansi` | out-of-scope | rendering |
