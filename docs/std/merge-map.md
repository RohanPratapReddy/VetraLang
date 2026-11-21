# Standard library merge map

Old name to new name for every library merged by the merge pass. A merged library is one module folder with one `vpi.vtra` facade, one `INTERFACES.md`, one `GAPS.md` (the old status lists are kept as sections of the merged file) and one document under `docs/std/`. In a merged document the first document keeps its section numbers; each added document becomes a new top level section (its title) followed by its former sections renumbered by a fixed offset (the offset is given per row).

## Batch 1: collections

| Old | New |
| :--- | :--- |
| `std/core/collections_abc/ordered.vtra` | `std/core/collections/ordered.vtra` |
| `std/core/collections_abc/containers.vtra` | `std/core/collections/containers.vtra` |
| `std/core/collections_abc/abc_table.vtra` | `std/core/collections/abstract_table.vtra` |
| `std/core/collections_abc/abc_traits.vtra` | `std/core/collections/abstract_traits.vtra` |
| `$import: $sc::collections_abc;` | `$import: $sc::collections;` |
| `abc_*` functions, `ABC_*` constants | `abstract_*`, `ABSTRACT_*` (the local variable `abc` became `abstract_kind`) |
| `CollectionAbcError`, `ERR_COLABC_*` (13371 .. 13376) | `CollectionInterfaceError`, `ERR_COLLECTION_INTERFACE_*` (numbers unchanged) |
| `E_ABC_ABSTRACT_MISSING` (document only) | `E_INTERFACE_ABSTRACT_MISSING` |
| `docs/std/core/std-collections-abc-library.md` | sections 11 to 24 of `docs/std/core/std-collections-library.md` (offset 11) |
| tests `abc_containers`, `abc_table`, `abc_traits`, `rigor_abc_containers`, `oracle_abc.awk` (suite `tests/stdlib/algo`) | `abstract_containers`, `abstract_table`, `abstract_traits`, `rigor_abstract_containers`, `oracle_abstract.awk` in suite `tests/stdlib/collections` |

## Batch 2: fs

| Old | New |
| :--- | :--- |
| `std/core/fs_utils/{stat,cmp,input,lines}.vtra` | `std/core/fs/{stat,cmp,input,lines}.vtra` |
| `std/core/fs_utils/errors.vtra` | `std/core/fs/utility_errors.vtra` |
| `$import: $sc::fs_utils;` | `$import: $sc::fs;` |
| `ERR_FSU_*` | `ERR_FS_UTILITY_*` |
| `docs/std/core/std-fs-utils-library.md` | sections 13 to 22 of `docs/std/core/std-fs-library.md` (offset 13) |
| tests `fs_utils`, `rigor_fs_utils`, `oracle_fsutils.awk` (suites `system_services`, `algo`) | `file_utilities`, `rigor_file_utilities`, `oracle_file_utilities.awk` in suite `tests/stdlib/fs` |

## Batch 3: cache

| Old | New |
| :--- | :--- |
| `std/cache/general_and_distributed/*.vtra` (memo, policy, keys, kv, serial, http, stubs) | `std/cache/cache/*.vtra` (same part names) |
| `std/cache/model_state_and_prompt/*.vtra` (schema, state, presets, prompt) | `std/cache/cache/*.vtra` (same part names) |
| `$sk::general_and_distributed`, `$sk::model_state_and_prompt` | `$sk::cache` |
| `docs/std/cache/std-cache-general-and-distributed-library.md` | sections 6 to 11 of `docs/std/cache/std-cache-library.md` (offset 6) |
| `docs/std/cache/std-cache-model-state-and-prompt-library.md` | sections 12 to 18 of `docs/std/cache/std-cache-library.md` (offset 12) |

## Batch 4: advanced math

| Old | New |
| :--- | :--- |
| `std/math/advmath_<area>/<part>.vtra` for area in calculus_limits, catalog, combinatorics_prob, diffeq, discrete_calculus, discrete_math, discrete_transforms, geometry_fields, roots_optimize, series_approx | `std/math/advanced_math/<area>_<part>.vtra` |
| `std/math/advmath_common/{fixed,gate,rational}.vtra` | `std/math/advanced_math/common/{fixed,gate,rational}.vtra` (a plain folder, not a package: the other math modules import it, and a package would make an import cycle) |
| `std/math/advmath_float/*`, `std/math/advmath_symbolic/*` | `std/math/advanced_math/float/float_*`, `symbolic_*` (language level six, so not merged into the level one `advanced_math`) |
| `$sm::advmath_<area>` | `$sm::advanced_math::base` (float and symbolic: `$sm::advanced_math::float`) |
| `../advmath_common/<part>` | `../advanced_math_common/<part>` |
| `adv_member_name(i)` data (`advmath_<area>`) | the area name (`calculus_limits`, ...); `adv_member_doc` and the catalog host rows name `std-advanced-math-library` |
| `docs/std/math/std-advmath-<area>-library.md`, `std-advmath-catalog-index.md` | sections of `docs/std/math/std-advanced-math-library.md`; offsets: calculus-limits 8, combinatorics-prob 17, diffeq 23, discrete-calculus 30, discrete-math 31, discrete-transforms 32, geometry-fields 33, roots-optimize 39, series-approx 47, catalog-index 63 |
| tests `advmath_*` in `tests/stdlib/math` | `advanced_math_*` |

## Batch 5: db

| Old | New |
| :--- | :--- |
| `std/db/sqlalchemy/{errors,ast,render,stmt,compile,schema,ddl,engine}.vtra` | `std/db/orm/{sql_errors,sql_ast,sql_render,sql_statements,sql_compile,sql_schema,sql_ddl,sql_engine}.vtra` |
| `$sd::sqlalchemy` | `$sd::orm` |
| `sa_*`, `SA_*`, `Sa*` identifiers | `sql_*`, `SQL_*`, `Sql*` |
| `SqlAlchemyError`, `ERR_SQL_ALCHEMY_*` (8050 .. 8069) | `SqlBuilderError`, `ERR_SQL_BUILDER_*` (numbers unchanged; `ALEMBIC_REVISION` became `MIGRATION_REVISION`, `MISSING_GREENLET` became `MISSING_COROUTINE_CONTEXT`) |
| `docs/std/db/std-db-sqlalchemy-library.md` | sections 17 and up of `docs/std/db/std-db-orm-library.md` (offset 17) |
| tests `sa_precedence`, `sqlalchemy_dml`, `sqlalchemy_query` | `sql_precedence`, `sql_dml`, `sql_query` |

## Batch 6: net

| Old | New |
| :--- | :--- |
| `std/net/http_client/<part>.vtra` | `std/net/net/http_client_<part>.vtra` (`client` became `http_client_entry`) |
| `std/net/automation/<part>.vtra` | `std/net/net/automation_<part>.vtra` (`automation` became `automation_entry`) |
| `std/net/browser_scraping/<part>.vtra` | `std/net/net/browser_scraping_<part>.vtra` (`browser` became `browser_scraping_driver`) |
| `$sn::http_client`, `$sn::automation`, `$sn::browser_scraping`, `$sn::net::<part>` of those | `$sn::net`, `$sn::net::<new part>` |
| `docs/std/net/std-http-client-library.md` | sections 10 and up of `docs/std/net/std-net-library.md` (offset 10) |
| `docs/std/net/std-net-automation-library.md` | sections of `std-net-library.md` (offset 29) |
| `docs/std/net/std-browser-scraping-library.md` | sections of `std-net-library.md` (offset 37) |

## Batch 7: scalar dtypes

| Old | New |
| :--- | :--- |
| `std/core/decimal/<part>.vtra`, `std/core/fraction/<part>.vtra`, `std/core/complex/<part>.vtra`, `std/core/byte_dtype/<part>.vtra` | `std/core/scalar_dtypes/{decimal,fraction,complex,byte}_<part>.vtra` |
| `$sc::decimal`, `$sc::fraction`, `$sc::complex`, `$sc::byte_dtype` | `$sc::scalar_dtypes` |
| local status values `ERR_CMPLX_*`, `ERR_DEC_*`, `ERR_FRAC_*` (1 .. 7 each) | offset by 7 (complex), 14 (decimal), 21 (fraction) so the four dtypes have distinct local numbers in one registry namespace (byte stays 1 .. 7); the expect files of tests/stdlib/dtypes that print status codes were updated, only those numbers changed |
| documents | unchanged: the three dtype documents live in `docs/conventions/` and stay there |

## Batch 8: documents moved

| Old | New |
| :--- | :--- |
| `docs/std/sysdesign/std-sysdesign-library.md` | `docs/std/loom/std-loom-sysdgn-library.md` |
| `docs/std/sysdesign/std-sysdesign-components-and-builders-library.md` | `docs/std/loom/std-loom-sysdgn-components-and-builders-library.md` |
| `docs/std/sysdesign/std-sysdesign-nodes-daemons-and-dcompute-library.md` | `docs/std/loom/std-loom-sysdgn-nodes-daemons-and-dcompute-library.md` |

The code folder `std/loom/sysdgn` and the test folder `tests/stdlib/sysdgn` already carry the same name and are unchanged.

## Not merged in this pass

See the report of the pass: algo, dsa and graphs families, errors/exceptions/diagnostics, configparser and the other config readers, functional_dataclasses/decorators, ml_dl, crypto, science, loom parts, the remaining net single part modules and the other cache-like families. The reasons are recorded there (generated parts and document-driven generators, shared flat namespaces, language level splits, registry namespaces).

## Follow-up pass notes

- Core modules `annotationlib`, `application_dirs`, `bit_fields`, `compact_ids`, `configparser`, `contextvars`, `graphlib`, `html_entities`, `sched`, `schema_rules`, `tomllib`, `zoneinfo` now have their own rows in `docs/vetra/vetra-codebase-scaffolding.md`; the matching `layout.allow` rows are removed.
- `crypto_core` (contract lines `CRYPTO_E_*` reported missing) and `memory_ops_casting` (`bits_table.vtra is out of date`) fail identically at the commit before the merge batches (checked in a throw-away worktree), so they are not caused by the merges.
- Shipped library table (`platform/vre/layout/shipped.vtra`, generated by `tests/platform/vre/gen_shipped.sh` from the tables in `docs/platform/vre/4-*` and `8-*`): its stems (`collections-abc`, `db-sqlalchemy`, `http-client`, `net-automation`, `browser-scraping`, `advmath-*`) are shipping and profile units, not documents. Their membership differs per profile (for example the container profile drops `browser-scraping` and `net-automation` but keeps `http-client`), so collapsing them changes profile semantics and the closure tests. They were left as they are until the profile granularity is decided; the table links already point to the merged documents.
- Not merged yet: algo, dsa and graphs; errors, exceptions and diagnostics; config readers; functional_dataclasses and decorators; ml_dl; crypto, science, loom parts and the single-part net modules.

