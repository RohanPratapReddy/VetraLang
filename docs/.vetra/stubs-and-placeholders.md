# Stubs, placeholders, dummies and weak tests in vetra

Owner request (queued item 16): every stub, placeholder, dummy implementation, marker, "not built" answer, weak test, skip and scaffolding gap in `vetra/`, found recursively and iteratively by several independent methods. The table is `docs/.vetra/stubs-and-placeholders.tsv`; this page gives the method, the counts, the pass history, the limits and the proposed implementation waves. The scanners live in `vetra/platform/vdk/tools/stub_audit/` (README: `docs/.vetra/platform/vdk/tools/stub_audit/README.md`), so the audit can be repeated: `sh vetra/platform/vdk/tools/stub_audit/run_audit.sh -o <outdir>`.

Scanned tree: 35,372 files; 16,496 `.vtra` files, 32,415 functions of the product code (std, platform, engines, cli, non_std, engine_controls) plus 36,947 functions of `tests/`; 18,334 text source files for the pattern scans; 349 GAPS.md, 348 INTERFACES.md and 968 files under docs/.vetra; the std ledger (368,884 rows) and the engine ledgers (868 + 320 rows).

## The table

Columns: `id` (sequential in path order of one run, not stable across runs), `path`, `line_or_symbol` (`line:symbol`), `kind` (stub, placeholder, dummy, todo, unsupported, weak_test, missing_file, skip, doc_claim), `what_it_should_do`, `severity`, `owner_area`, `linked_ledger_or_doc_ref`, `suggested_package` (the module folder that must receive the real code; ledger rows name the std ledger wave), `state` (open or in_flight), and the extra column `found_by` (the scanners that produced the row, joined by `+`).

Kinds as used: `stub` = a function or code that answers a fixed not-implemented, no-system-call or gate status instead of doing the work; `unsupported` = a function that always answers an unsupported/unavailable status (a stand-in unless a probe with a real fallback exists), a ledger row that is blocked, or an unresolved compiler request; `doc_claim` = a document, source header, ledger row (subset) or documented name that says part of the facility is not built; `missing_file` = a scaffolding row, empty folder, lowering unit, export or ledger requirement with nothing behind it; `weak_test` and `skip` = tests that pin a stub answer, runners that never exercise a path, conditional skips, empty expectations, waiver lists; `placeholder` and `dummy` = wording or values that stand in for real data or logic; `todo` = explicit TODO markers (none found in product code: the only hits are the TAP reporter's `# TODO` output and variables).

Severity: high = a function or error code that is a stub with live call sites, always-ok or passthrough dummies, missing exports, fully missing lowering targets; medium = partial stubs, ledger not-started rows, always-skipped runners, doc claims of missing facilities; low = subset ledger rows, weak-wording hits, conditional skips that run on this host.

## Counts (11,366 rows)

| Kind | Rows |
| :--- | ---: |
| doc_claim | 6068 |
| stub | 2914 |
| unsupported | 1212 |
| missing_file | 507 |
| skip | 241 |
| weak_test | 198 |
| placeholder | 141 |
| dummy | 85 |

| Severity | Rows |
| :--- | ---: |
| low | 4715 |
| medium | 4583 |
| high | 2068 |

| State | Rows |
| :--- | ---: |
| open | 10352 |
| in_flight | 1014 |

Per area (first two path levels for std and platform):

| Area | Rows | stub | unsupported | doc_claim | missing_file | weak_test+skip | placeholder+dummy | high | in_flight |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| std/core | 3773 | 853 | 249 | 2505 | 0 | 109 | 57 | 646 | 0 |
| std/devtools | 1252 | 596 | 30 | 603 | 0 | 19 | 4 | 566 | 0 |
| platform/vdk | 1166 | 546 | 29 | 388 | 16 | 88 | 99 | 31 | 822 |
| engines | 1090 | 213 | 8 | 337 | 457 | 73 | 2 | 206 | 1 |
| std/systems | 628 | 26 | 489 | 107 | 0 | 4 | 2 | 19 | 0 |
| std/net | 609 | 10 | 10 | 581 | 0 | 5 | 3 | 7 | 0 |
| std/crypto | 382 | 111 | 28 | 224 | 0 | 16 | 3 | 104 | 0 |
| platform/vvm | 330 | 32 | 9 | 218 | 23 | 38 | 10 | 25 | 164 |
| std/file | 249 | 99 | 15 | 131 | 0 | 4 | 0 | 95 | 0 |
| std/math | 237 | 92 | 1 | 133 | 0 | 6 | 5 | 91 | 0 |
| std/backend | 222 | 155 | 7 | 56 | 0 | 4 | 0 | 153 | 0 |
| tests | 222 | 14 | 195 | 0 | 11 | 2 | 0 | 0 | 14 |
| non_std | 195 | 4 | 66 | 117 | 0 | 7 | 1 | 1 | 0 |
| std/ml_dl | 189 | 50 | 1 | 122 | 0 | 16 | 0 | 40 | 0 |
| std/loom | 111 | 15 | 0 | 60 | 0 | 5 | 31 | 15 | 0 |
| cli | 90 | 12 | 0 | 76 | 0 | 1 | 1 | 2 | 0 |
| std/graphics_flow | 77 | 42 | 5 | 26 | 0 | 4 | 0 | 42 | 0 |
| std/science | 75 | 14 | 0 | 59 | 0 | 2 | 0 | 14 | 0 |
| platform/vbf | 72 | 7 | 1 | 61 | 0 | 1 | 2 | 0 | 0 |
| std/db | 68 | 0 | 10 | 52 | 0 | 4 | 2 | 0 | 0 |
| std/support | 59 | 0 | 49 | 0 | 0 | 10 | 0 | 0 | 0 |
| platform/vre | 54 | 0 | 1 | 47 | 0 | 5 | 1 | 0 | 0 |
| platform/seal | 53 | 1 | 1 | 48 | 0 | 3 | 0 | 0 | 0 |
| platform/dcvbf | 48 | 0 | 3 | 44 | 0 | 1 | 0 | 0 | 0 |
| platform/vc | 34 | 0 | 2 | 30 | 0 | 1 | 1 | 0 | 0 |
| std/cache | 29 | 12 | 1 | 14 | 0 | 2 | 0 | 11 | 0 |
| platform/vgr_gradient_store | 13 | 0 | 1 | 7 | 0 | 3 | 2 | 0 | 13 |
| engine_controls | 9 | 0 | 0 | 8 | 0 | 1 | 0 | 0 | 0 |
| platform/storage_container | 9 | 0 | 0 | 7 | 0 | 2 | 0 | 0 | 0 |
| std/graphs | 9 | 1 | 1 | 5 | 0 | 2 | 0 | 0 | 0 |
| std/vetra | 9 | 9 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| std/simd_math | 3 | 0 | 0 | 2 | 0 | 1 | 0 | 0 | 0 |

Per scanner (a row found by two scanners counts for both):

| Scanner tag | Rows |
| :--- | ---: |
| doc_claim_scan | 3114 |
| std_ledger_status_subset | 2474 |
| fn_sole_stub_error | 1681 |
| fn_sole_unsupported_error | 580 |
| engine_ledger_status_not_started | 457 |
| handlers_table_status_todo | 419 |
| error_table_const | 337 |
| compiler_requests_unresolved | 244 |
| std_ledger_status_stub | 224 |
| engine_ledger_status_subset | 212 |
| text_pattern | 195 |
| std_ledger_status_blocked | 195 |
| named_stub_file | 123 |
| error_message_table | 119 |
| runner_path_b_unset | 114 |
| test_pins_stub_answer | 86 |
| fn_fixed_value_unused_params | 85 |
| fn_sole_const_in_stub_file | 82 |
| unit_without_oracle_file | 78 |
| runner_path_b_implicit | 76 |
| fn_partial_stub_error | 54 |
| dictionary_nonok_rows | 54 |
| engine_ledger_status_design_done | 49 |
| engine_ledger_status_partial | 47 |
| text_pattern_weak | 45 |
| tool_conditional_skip | 42 |
| archetype_without_method_bodies | 34 |
| engine_ledger_status_not_built | 23 |
| script_swallows_failure | 19 |
| waiver_list | 14 |
| rungs_table_pending | 14 |
| doc_names_without_definition | 14 |
| layout_allow_missing | 11 |
| runner_path_b_note | 9 |
| fn_forward_to_stub_transitive | 9 |
| empty_folder | 9 |
| fn_zero_body_in_stub_file | 8 |
| dictionary_lowering_gap | 7 |
| handlers_table_status_part | 6 |
| fn_two_way_fixed_answer | 2 |
| fn_forward_to_stub | 1 |
| empty_expect | 1 |

## What was found (headline numbers)

- Stub and unsupported functions in product code: 2,416 functions whose whole body is a fixed answer (1,681 sole not-implemented/gate/nosys returns, 580 sole unsupported/unavailable returns, 82 fixed answers in stub files, 54 partial stubs with a not-implemented branch, 2 two-way fixed answers, 9 forwarders to stubs, 8 zero bodies in stub files), plus 85 functions that return a fixed value whatever their parameters. 149 files are stub files (name, `$module: stubs`, or `surface.vtra` / `catalog_rows.vtra` / `platform_info/probe.vtra`); 123 files are named stubs.
- Biggest stub bodies: std/core/algorithms (289 rows: graph construction 275 answers of `ERR_GALGO_NOT_IMPLEMENTED`), std/core/data_structures (185, tree and container stubs), std/systems (interrupts 123, driver 104, process 87, simd 56, firmware 44, bus 42, engine 19, daemon 19: whole `surface.vtra` files that return unsupported), std/devtools (testing 119, profiler 102, code_quality 96, terminal_ui 68, debugger 68, type_checker 40, editor_support 31, source_parsing 28), std/crypto/advanced_schemes (83: zk and post-quantum), std/math (advanced_math 65 and the math surface modules), std/backend (six whole modules answer `*_NOT_IMPLEMENTED`: api, backend, desktop, fullstack, orm_auth, workers; 155 stubs), std/graphics_flow (disp, graphics), std/ml_dl deep_learning (40), std/file (excel, external_store_formats, sqlite_hdf_five_binary, media_formats), engines (18 `stubs.vtra`: testing_bench, flowchart_parser, hw_control, tensor, system_design_mesh_and_nodes, security, cache, regex_parser, vmem_succinct_store, modern_agent_orchestration, memory_safety, dsa, agentic_chain_and_graph, database, swarm_fabric_and_dcompute, network, autograd_engine, distributed), platform vvm executor and debugger, vdk compilation and translational.
- Error tables: 337 error constants named not-implemented, nosys, gate or unsupported (168 are answered at live sites: high; 11 are defined and never answered: dead codes); 119 message strings that say a facility is not built (for example the command line: debug, execute, keys, checkpoint_load, `command_registry/planned.vtra`).
- Ledgers: std ledger 224 stub rows, 195 blocked rows, 2,474 subset rows (297,928 unmapped, 67,167 out of scope and 4,409 blank rows are not individually listed: they are the item 15 inventory, see `docs/std/ledger/coverage.md`); engine ledgers 457 not started (memory_safety 395, vmem_store 62), 23 not built and 47 partial and 49 design_done (compress_sources), 212 subset; `handlers.table`: 419 of 443 front end words are `todo` and 6 are `part`; `rungs.table`: 14 pending rungs; 244 unresolved compiler requests (195 of 211 rows in `tests/tools`, 49 in the three std support tables; each is a std workaround for a language feature no rung offers).
- Scaffolding: 11 `layout.allow` MISSING rows (cmd_translate, completions, examples, mpu_prearm_controller, vmem_boundary_guard, rules folders of flowchart_parser and regex_parser, registrar manifest, root makefile), 9 empty folders, 7 dictionary targets with fewer lowering files (nvptx hopper and volta, spirv_sixtyfour: none; systemz linux, ia_thirtytwo windows, bpf, x86_64 macos: partial), 2 `$export` lists naming undefined functions (std/loom/storage: 12 names), 14 documented function names with no definition, 34 std/loom archetype modules whose method tables list names but have no method bodies, 54 dictionary rows groups with `NOT_APPLICABLE` status (60,485 rows; counted as placeholder low, probably legitimate).
- Tests: 114 runners unset `VTEST_PATH_B` and 76 never mention it, so the interpreter path prints `SKIP(path-b)` for every case in every suite (no runner configures it: this is the one "always skips" finding); 86 files pin a not-implemented answer; 1 empty expectation; 78 folders with units without an oracle file; 42 host-tool conditional skips (all tools are present on this host, so none skips here); 18 scripts swallow failures; 14 waiver lists.
- Markers: no TODO/FIXME/HACK in product code. No always-ok verifier, no passthrough codec and no transitive forwarder was found by the structural rules (they are in the scanners and the self test, and will fire if such code appears).
- Real test doubles (not findings): 70 files under `tests/` named stub, mock, fake or dummy, and the std testing mock folders; they are listed by `scan_structure.sh` in `<out>.doubles`.

## Method and pass history

Pass one built and ran the eight independent methods: (1) text patterns over all source types, (2) a function parser over every `.vtra` with structural classification (stub bodies, constant returns, forwarders, unused parameters), (3) error-code tables and message tables with call-site counts, (4) claims in docs/.vetra against code, (5) ledgers and status tables, (6) tests (empty expectations, tests that pin stubs, runners, skips, oracles), (7) scaffolding: `layout.allow`, empty folders, dictionary lowering coverage, (8) names (stub-named files) and data tables. Pass two used different heuristics: fixed value with unused parameters, always-ok verifiers, passthrough codecs, transitive forwarders, weak wording (stand-in, toy, simplified, only supports), archetype modules without bodies, swallowed failures. Pass three focused on the areas with most findings (stub files, std/core algorithms and data structures, devtools, systems, crypto, backend): two-way fixed answers, zero bodies in stub files, documented function names with no definition, `$export` names with no definition. Pass four added the std support request tables and waiver lists. Pass five re-ran everything as one repeatable driver; pass six re-ran the driver unchanged.

| Pass | Rows after the pass | New rows | Comment |
| :--- | ---: | ---: | :--- |
| 1 (methods 1 to 8) | 11,021 | 11,021 | first complete scan |
| 2 (new heuristics) | 11,203 | 182 | dummies, weak wording, archetypes, swallowed failures |
| 3 (focused) | 11,229 | 26 | stub-file bodies, documented names, exports |
| 4 (more tables) | 11,292 | 63 | support request tables, waiver lists |
| 5 (driver) | 11,365 | 90 new, 17 gone | the tree moved meanwhile (new cli planned module, compiler and compression edits); not new heuristics |
| 6 (driver rerun) | 11,365 | 0 | nothing new; final table 11,366 after one later tree edit |

The sixth pass finding nothing new proves that the scanners are exhausted for their patterns, not that the tree is clean: see the limits.

## Limits

- The function parser flags fixed answers by shape. A function that does real work but ends in a hard-wired branch, or a stub that returns a computed constant through several statements, is not found. Stubs that return a non-error constant without a stub-file context (for example a bare `$ret 0;` in a normal file) are only found when parameters are unused (85 rows, low) .
- A sole `$ret ERR_...UNSUPPORTED` function may be a correct rejection on this platform; the 580 `unsupported` function rows therefore carry severity medium and need a decision per function (real behaviour, or a documented capability probe with a working fallback).
- Test oracles that mirror the implementation cannot be detected by text rules: only the pinned stub answers, empty expectations and missing oracle files are. The generator scripts name the document as oracle (spot-checked: gen scripts of core, crypto, compress, fs, io, time call host tools or parse the documents, not the code under test). A mutation or differential review per suite remains for the final test pass.
- `doc_claim` rows are one per claim line of GAPS, INTERFACES, README and notes: they overlap with the function rows of the same module on purpose (two methods agreeing), so the sum of rows is not the number of distinct missing facilities. Subset ledger rows (2,474 std, 212 engine) mean exported but untested or partial, not absent.
- Documents were cross-checked only through the names they list (14 files with "Functions:" lines) and through the ledgers; a feature that is described in prose in docs/std or docs/engines and is neither listed nor in a ledger row is not found. The 297,928 unmapped std ledger rows are the measure of that gap.
- Front end and compiler `$var` exports (`cv_*` globals) look undefined to the export checker (declared in another form); that area is in flight and was skipped. `platform/vdk/compiler/unit/compiler.vtra` and `platform/vvm/interpreter/unit/vmtool.vtra` are generated amalgams and are skipped; their parts are scanned.
- Dictionary data tables (866,562 `ok` rows) were checked only by status column; encodings were not re-verified.
- Markers inside binary or generated test artifacts (`.out`, `.hex`, `.rej`, ...) were not scanned.
- In flight (state `in_flight`, 1,014 rows, to be re-scanned by the coordinator): platform/vvm/compression (neural_blocks, content_classify, neural_mixing, neural_adapt, neural_seek, media_predict, wide_units and the compress_sources ledger rows), platform/vgr_gradient_store, platform/vdk/frontend (including 419 handler todo rows) and platform/vdk/compiler, and their tests, docs and ledger rows. They are listed, not planned below.

## Proposed implementation waves (5 agents per wave, dependency-ordered)

Rules for every agent: real code only, one module family each, nested modules, tests that mirror the sources with independent oracles, each stub removal also deletes its stub-pinning test and its GAPS.md / INTERFACES.md claim, the ledger row moves to built only through the status tool, errors through the registry, no commits by agents. Stubs that are blocked by a compiler gate (floats, generics, closures, async, sockets, system calls) wait for wave zero.

- Wave 0 (coordinator, not agents; after the in-flight work lands): resolve the language gates behind the 244 unresolved compiler requests and the 14 pending rungs, finish the 419 front end handler rows, re-scan the in-flight areas. It decides which later rows can start.
- Wave 1, host access (everything else imports it): (a) std/core os_services, unix_services (resource, termios, syslog, pty), clib/system; (b) std/core fs, io terminal and tty, lines, cmp, platform_info, user_credentials, windows_services; (c) std/core concurrency, sync, time clock, sched, native_ffi, sys_runtime; (d) std/core errors/diagnostic, debug, logging_lib, import_system, lang_services, cli_args, interactive_shell; (e) std/core decision stubs: zoneinfo, annotationlib, typing, generic_programming, hooks, higher_order_functions, config_readers, text_locale, builtins_ref.
- Wave 2, algorithms and numerics: (a) std/core/algorithms graph construction and flows, sorts, searches, strings; (b) std/core/data_structures tree and container stubs; (c) std/core scalar_dtypes, stats_basic, compress, string, identifiers; (d) std/math advanced_math (calculus, diffeq, roots, series, geometry, combinatorics), numerics, transforms, signals, control; (e) std/math linalg, matrix_tensor, std/science physics and std/ml_dl (deep_learning, machine_learning).
- Wave 3, systems surfaces (bare-metal parts keep SKIP with a recorded reason, per the host rule): (a) interrupts; (b) driver and bus; (c) process, daemon, kernel; (d) simd and engine; (e) firmware and supervisor_sync, plus platform vvm executor and debugger stubs.
- Wave 4, security, network, backend, data: (a) std/crypto advanced_schemes (zk, post-quantum) and primitives gaps; (b) std/crypto secure_transport, std/net net, mail_protocols, legacy_net_clients; (c) std/backend api, backend, workers; (d) std/backend desktop, fullstack, orm_auth, std/db; (e) std/file excel, external_store_formats, sqlite_hdf_five_binary, media_formats, pdf_docx and the other subset formats.
- Wave 5, developer tools: (a) std/devtools testing (unit, property, parallel, benchmark, coverage, browser automation, session run); (b) profiler and code_quality; (c) debugger (adapter, step, console, line trace, print inspect) and type_checker; (d) terminal_ui, tui, cli, gui, webui, editor_support, source_parsing; (e) firmware, sysdev, devtools facades, std/graphics_flow (disp, graphics), std/cache model.
- Wave 6, loom and engines: (a) std/loom method bodies for the 34 archetype modules (observability, memory, storage first) and the missing `loom_sto_*` exports; (b) engines with stubs.vtra: tensor, autograd_engine, distributed, swarm_fabric_and_dcompute, network; (c) engines database, cache, dsa, agentic_chain_and_graph, modern_agent_orchestration, system_design_mesh_and_nodes; (d) engines security, hw_control (including mpu_prearm_controller), regex_parser and flowchart_parser rules, testing_bench; (e) engines memory_safety (395 not started) and vmem_succinct_store (62), vmem_boundary_guard.
- Wave 7, platform, cli and scaffolding: (a) platform/vdk compilation and translational stubs, dictionary lowering for nvptx, spirv, systemz, ia_thirtytwo windows, bpf, x86_64 macos; (b) cli commands answering "not built" (debug, execute, keys, checkpoint_load, translate, completions, planned commands); (c) non_std (virt hypervisor backends, cgroup, container, sys, net) and engine_controls; (d) layout.allow MISSING rows (examples, registrar manifest, root makefile) and the empty folders; (e) std ledger closure of the 224 stub, 195 blocked and 2,474 subset rows left after waves 1 to 6 (this is the hand-over to item 15).
- Wave 8, tests (after the code waves): (a) a real interpreter path for the case harness so no runner prints `SKIP(path-b)`; (b) replace the 86 stub-pinning tests, the empty expectation, and the 78 oracle-less folders; (c) mutation and differential review of the oracles of waves 1 to 4; (d) mutation and differential review of waves 5 to 7; (e) re-run `run_audit.sh`, update this table and the GAPS files, then release item 15.

Hold item 15 (std library build from the ledger) until wave 7(e) is done.
