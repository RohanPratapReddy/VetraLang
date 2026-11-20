# Standard library merge map: core batch

Same mechanics as `merge-map.md`: a merged library is one module folder with parts as separate files, one `vpi.vtra` facade (one `$export` surface), one `INTERFACES.md`, one `GAPS.md` (the old status lists are kept as sections), and one document under `docs/std/core/`. In a merged document the first document keeps its section numbers; each added document becomes a new top level section (its title, with a note naming its former document) followed by its former sections renumbered by a fixed offset (former section k is section offset + k). Tests of the merged libraries are merged into one suite when the old tests lived in their own suite; tests that live in shared band suites (`algo`, `misc_modules`, `data_utilities`, `program_support`) stay there with updated imports.

## Batch 1: errors, exceptions, diagnostics

| Old | New |
| :--- | :--- |
| `std/core/errors/*` (enums, diag_registry, core, system, algebraic, handling, traps, resilience) | `std/core/errors/*` (unchanged names; the module keeps its name) |
| `std/core/exceptions/{hierarchy,runtime}.vtra` | `std/core/errors/{exception_hierarchy,exception_runtime}.vtra` |
| `std/core/diagnostics/{errors,warnings,traceback,faulthandler,stubs}.vtra` | `std/core/errors/diagnostic_{errors,warnings,traceback,faulthandler,stubs}.vtra` |
| `$import: $stdlib::exceptions;`, `$sc::diagnostics`, `$stdlib::diagnostics` | `$import: $stdlib::errors;` (or `$sc::errors`) |
| `docs/std/core/std-errors-and-exceptions-library.md` | `docs/std/core/std-errors-library.md`, sections 1 to 15 unchanged |
| `docs/std/core/std-exceptions-library.md` | sections 16 to 24 of `std-errors-library.md` (offset 16) |
| `docs/std/core/std-diagnostics-library.md` | sections 25 to 34 of `std-errors-library.md` (offset 25) |
| tests `tests/stdlib/exceptions/*` | `tests/stdlib/errors/*` (same case names; `RENAMES.md` moved) |
| `exceptions/gen_hierarchy.sh`, `exceptions/gen_cases.sh` | `errors/gen_exception_hierarchy.sh`, `errors/gen_exception_cases.sh` |
| `contract.table`, `mutation.table` of exceptions | appended to those of errors (mutation paths updated) |
| `tests/stdlib/algo/gen_band.sh` unit `diagnostics` | reads `std/core/errors/diagnostic_errors.vtra` |

Generators and inputs. All five generators of the merged suite read the one merged document: `gen_enums.sh`, `gen_registry.sh`, `gen_cases.sh` (unchanged logic, new document name), `gen_exception_hierarchy.sh` (the exception classes are now section 19 of the document; the class order of the generated enumeration is kept by reading the document in two passes, section 19 first and sections 4 and 7 second), `gen_exception_cases.sh` (sections 19 and 24.3 and 5.1). Regeneration was compared with the committed parts: `enums.vtra`, `diag_registry.vtra`, `exception_hierarchy.vtra`, `algebraic.vtra` (stamp) and all generated test programs are identical except for the header line that names the source document and generator (`gen_*.sh --check` all report current). The generated header texts in `enums.vtra`, `diag_registry.vtra`, `exception_hierarchy.vtra` and the generated test programs name the new document and generators.

The facade of errors is `$export: $all;`; parts that need the others import them directly (`exception_runtime` imports `enums`, `core`, `system`, `exception_hierarchy`; `diagnostic_*` import `diagnostic_errors` and siblings). Statuses are global registered numbers (`ErrorsLibError`, `ResilienceError`, `ExceptionError` 13365 to 13370, `DiagnosticsError` 14610 to 14622), so no local renumbering was needed.

## Batch 2: config readers

| Old | New |
| :--- | :--- |
| `std/core/configparser/parser.vtra` | `std/core/config_readers/ini_parser.vtra` |
| `std/core/tomllib/status.vtra` | `std/core/config_readers/toml_status.vtra` |
| `$sc::configparser`, `$sc::tomllib` | `$sc::config_readers` |
| `TOMLLIB_OK`, `TOMLLIB_ERR_NOT_IMPLEMENTED` (local 1), `tomllib_unavailable` | `TOML_READER_OK`, `TOML_READER_ERR_NOT_IMPLEMENTED` (local 9, after the INI statuses 1 to 8, one registry namespace), `toml_reader_unavailable` |
| `docs/std/core/std-configparser-library.md` | `docs/std/core/std-config-readers-library.md`, sections 1 to 6 |
| `docs/std/core/std-tomllib-library.md` | sections 7 to 13 of `std-config-readers-library.md` (offset 7) |
| tests `configparser_basic`, `decision_stubs` (case label `tomllib`) in `tests/stdlib/misc_modules` | `config_readers_basic`; `decision_stubs` label `toml_reader` |

Not merged (config formats): `std/file/yaml_toml_ini` (full INI, TOML and YAML readers and writers over the value tree of `serialization_marshal`, own error band 8660 to 8679, root `$sf`, outside `std/core`) and `std/file/json_jsonl` stay: they are data-format libraries (read and write, value tree, float parsing) of the file family and are consumed by the other file formats, a different job from the small key lookup reader of `config_readers`. Note for the owner: the TOML reader stub of `config_readers` is superseded in function by `yaml_toml_ini/toml`; the stub could be retired in favour of that part when the family boundary is decided.

## Batch 3: higher order functions

| Old | New |
| :--- | :--- |
| `std/core/functional_dataclasses/{errors,functools}.vtra` | `std/core/higher_order_functions/{function_errors,function_combinators}.vtra` |
| `std/core/decorators/{errors,policy,wrappers}.vtra` | `std/core/higher_order_functions/{decorator_errors,decorator_policy,decorator_wrappers}.vtra` |
| `$sc::functional_dataclasses`, `$sc::decorators` | `$sc::higher_order_functions` |
| `docs/std/core/std-functional-dataclasses-library.md` | `docs/std/core/std-higher-order-functions-library.md`, sections 1 to 13 |
| `docs/std/core/std-decorators-library.md` | sections 14 to 32 of the merged document (offset 14) |
| tests (suite `tests/stdlib/algo`): `rigor_band_functional_dataclasses`, `rigor_functools`, `rigor_decorators`, `decorators_wrappers`, `traits_functools`, `stub_models` | same names; imports and `mutation.table` paths updated |

Judgement: `utilities/functional.vtra` (function objects and operator functors of the vocabulary library) was left in `utilities`: it is level one and part of the census checked utilities library, while the merged library is level eight; a level one test cannot import a level eight facade.

## Batch 4: generic programming (type constraints and generics)

| Old | New |
| :--- | :--- |
| `std/core/concepts_traits/{errors,scalars,traits}.vtra` | `std/core/generic_programming/{concept_errors,concept_scalars,concept_traits}.vtra` |
| `std/core/generics_templates/{errors,limits,option}.vtra` | `std/core/generic_programming/{generic_errors,generic_limits,generic_option}.vtra` |
| `$sc::concepts_traits`, `$sc::generics_templates` | `$sc::generic_programming` |
| `docs/std/core/std-concepts-and-traits-library.md` | `docs/std/core/std-generic-programming-library.md`, sections 1 to 9 |
| `docs/std/core/std-generics-and-templates-library.md` | sections 10 to 34 of the merged document (offset 10) |
| tests (suite `tests/stdlib/algo`): `rigor_band_concepts_traits`, `rigor_band_generics_templates`, `generics_option`, `rigor_future_generics`, `rigor_concurrency_concepts` | same names; `gen_band.sh` takes an optional module and part for each unit |

This is a separate library from batch 3: it is about type constraints and generic containers, not about wrapping functions.

## Batch 5: identifiers (extra pair found in the scan)

| Old | New |
| :--- | :--- |
| `std/core/uuid_ids/{model,text,md5,generate}.vtra` | `std/core/identifiers/uuid_{model,text,md5,generate}.vtra` |
| `std/core/compact_ids/encode.vtra` | `std/core/identifiers/compact_encode.vtra` |
| `$sc::uuid_ids`, `$sc::compact_ids` | `$sc::identifiers` |
| local statuses `ERR_CID_*` 1 .. 6 | 7 .. 12 (uuid statuses keep 1 .. 6) |
| `docs/std/core/std-uuid-ids-library.md` | `docs/std/core/std-identifiers-library.md`, sections 1 to 6 |
| `docs/std/core/std-compact-ids-library.md` | sections 7 to 13 of `std-identifiers-library.md` (offset 7) |
| tests `uuid_ids_basic` (suite `data_utilities`), `compact_ids_basic` (suite `misc_modules`) | `identifiers_uuid_basic`, `identifiers_compact_basic` |

## Shared files touched

`layout.allow` needed no change (the module rows of the merged families are in the scaffolding table, not in `layout.allow`). `docs/vetra/vetra-codebase-scaffolding.md`: rows of the merged documents replaced by one row per merged library, module lists of the tree updated. `tests/tools/doc_waves.table` and `tests/stdlib/doc_examples.manifest`: rows of the old stems replaced by rows of the merged stems (hashes unchanged; the status values were all derived, so none was lost). `tests/stdlib/trace/expected_paths.table`, `docs/std/core/stdlib-coverage.md`, `README.md`, `vetra/std/README.md`, `tests/tools/compiler_requests.table`: names updated. Every link of the old document names across `docs/` and `vetra/` points to the merged documents; a textual section number that followed such a link was shifted by the offset of the added document. The error registry was rebuilt once (`build_registry.sh -w`), including the table of `docs/conventions/error-handling-and-diagnostics.md`.

## Left unmerged after the scan, with reason

| Candidates | Reason |
| :--- | :--- |
| `annotationlib` + `future_typing_annotations` | tried and reverted: `annotationlib` is a level one decision stub imported by the level one `decision_stubs` test, the other is level eight; a level one unit cannot import a level eight facade (`unit level differs from the root`) |
| `profiler` + `profiling_inspection` | `profiler` is level eight, `profiling_inspection` level one, each with its own suite and mutation table (same level split) |
| `sync` + `sync_lazy` | `sync_lazy` is level eight, `sync` level one with stamp generated atomics and generators; level split |
| `os_services` + `unix_services` + `windows_services` | distinct platform API surfaces (Windows parts built from `lang_s`/`lang_t`/`win_c` fragments, platform gated), each with its own error band and registry namespace; not one job |
| `regex` + `regex_rules` | `regex_rules` is a rule table for another family (generated table, 771 lines), `regex` the engine (1891 lines); different job |
| `strings_format`, `string_methods`, `string_dtype`, `text_locale` | text census group with a shared document census gate (`support_text`) and generated tables; different jobs (formatting, methods, dtype, locale) |
| `stl_containers` | container family of `collections` (its document is already a section source of the collections gaps list), level eight with its own parts; belongs to the collections/dsa merge owned by another pass |
| `os`/`fs`/`io`/`streams` | already one family each with distinct jobs (paths and files, byte streams, stream objects) |
| `debug`, `logging_lib`, `pretty_print`, `hooks` | different jobs (debugger support, logging, printing, hook chains); `logging_lib` level eight, `pretty_print` level six |
| `systems/*` (bus, daemon, driver, engine, firmware, interrupts, kernel, process, simd, supervisor_sync, container_images) | level nine control libraries with one document and one suite each over different subsystems; no pair has the same job |
| `backend/{api,backend,desktop,fullstack,orm_auth}`, `backend/workers` | small level one libraries of different jobs (HTTP surface, desktop shell, full stack, auth ORM); `workers` is level eight |
