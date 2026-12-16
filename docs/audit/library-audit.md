# Library audit, one row per module (phase A of [library-plan.md](library-plan.md), 2026-12-04)

A text scan of the working tree (head `bc47ccb60`, with uncommitted files as they were on disk). Nothing here was compiled or run, so a row says what is written, not what works.

## How the figures were counted

| Item | Rule |
| :--- | :--- |
| Module | a folder at most two levels below a library root; deeper folders count into it; `.` is the files directly in the root |
| Files, lines | `.vtra` files outside `tests` folders and `*_test.vtra` |
| Kernel | occurrences of `$sys_...(` outside comment lines |
| Buffers | declarations at the start of a line that reserve a fixed array outside any function (`$buf[`, `$static` or `$var` of `Arr` or `$buf`); locals are not counted |
| Flush / number / hash | definitions (`$fn`, `$mtd`) whose name contains `flush`, matches a number to text pattern (`u64_to_`, `to_chars`, `fmt_u64`, `put_dec`, `itoa` and the like), or names a hash (`sha...`, `md5`, `crc32`, `fnv`, `xxh`, `murmur`, `siphash`, `blake`). Wrappers count too |
| Shared | top level function names of the module that another module also defines (a copy, or only a common name) |
| Tests | `.vtra` test files under `tests/` and `vetra/**/tests` that import a file of the module directly by a relative path. Imports through a facade count for the facade's module, and `$stdlib::` paths are not followed, so real coverage can be higher. A test importing a module says nothing about which functions it calls |
| Ledger | rows of `docs/std/capability_ledger/{system,structures,services}.vcf` placed in the module: open (partial, missing or closed) of all. Empty means no row names the module. 220 rows (198 open) name no module and are not in any row |

## Totals

| Library | Modules | Files | Lines | Kernel calls (modules) | Buffers | Flush / number / hash | Modules with a test |
| :--- | ---: | ---: | ---: | :--- | ---: | :--- | ---: |
| `vlib/_base` | 136 | 2068 | 1230237 | 665 (31) | 216 | 38 / 35 / 136 | 23 |
| `vlib/stdlib` | 127 | 1341 | 123706 | 11 (4) | 143 | 7 / 21 / 42 | 34 |
| `vlib/mvc` | 17 | 125 | 11772 | 1 (1) | 16 | 5 / 0 / 0 | 17 |
| `vlib/vndi` | 1 | 4 | 13508 | 2 (1) | 0 | 0 / 1 / 0 | 1 |
| `others` | 10 | 82 | 9672 | 2 (1) | 1 | 0 / 0 / 2 | 3 |
| `vdk/tools` | 21 | 414 | 175569 | 578 (14) | 328 | 10 / 13 / 32 | 2 |
| `vre/vvm` | 7 | 38 | 9695 | 100 (5) | 0 | 1 / 1 / 2 | 0 |
| `vdk/tools/vetrac/engines` | 27 | 426 | 42214 | 0 | 0 | 0 / 2 / 1 | 23 |
| `vdk/tools/vetrac/lookups` | 6 | 554 | 505760 | 0 | 0 | 0 / 0 / 0 | 2 |
| `vre/{delivery,foundation,operation,settings}` | 19 | 83 | 8496 | 1 (1) | 0 | 1 / 0 / 0 | 15 |

In all 371 modules: 1360 kernel call sites in 58 modules; 251 modules have no test importing them directly; 4691 top level function names are defined in more than one module (the generated math files account for most).

## What stands out

| Finding | Detail |
| :--- | :--- |
| No single operating system layer | the largest users are `_base/os/services` (175 sites), `tools/vetrac/seed` (127), `tools/vetrac/compl` (124), `_base/os/process` (86), `tools/vetrac/kernels` (72), `tools/vetrac/mvc` (71), `_base/fs/native` (58), `_base/hw/bus` and `tools/tool_support` (48 each). Phase C starts with `os`, `fs`, `stdio`, `hw` |
| Output buffering is repeated | 62 definitions with `flush` in the name; the stream writers are in `_base/stdio`, `_base/streams`, `_base/diag/logging_lib`, `_base/mem`, and again in `stdlib` (`db/orm`, `net`, `loom`, `file/text_markdown`). None is run at process end except through what a program calls |
| Number to text is repeated | 73 definitions outside and inside `_base/encoding/strings_format` (`charconv` is the natural home) |
| Hashing is repeated | `_base/crypto` and `stdlib/crypto/primitives` each carry their own families; SHA-256 and HMAC inside `_base/crypto` were merged by `bc47ccb60`, the `stdlib` copies remain |
| Fixed buffers | `tools/vetrac/kernels` (318), `stdlib/backend/service` (33), `stdlib/science/units` (30), `_base/encoding/codec` (28), `_base/fs/native` (24), `_base/encoding/compression` (20) hold the most global arrays: shared state, not safe for two threads without a lock |
| Untested system code | `_base/os/services`, `os/process`, `hw` (all but `driver`), `fs/native`, `sync/primitives`, `streams`, `stdio/direct` and all of `vre/vvm` have no test importing them directly |

## Design pages

For each area the function names declared in its design page or pages, how many are defined under the same name in the library, and how many are defined under that name or a name ending in `_` plus it (a loose match: it also counts unrelated functions). This measures spelling. Many modules use prefixed names (`io_println` for `println`), and methods may do a declared job under another name, so a low figure is a gap in the interface as written, not proof of a missing capability. The ledger column of the module tables is the capability view.

| Library area | Design pages (`docs/std/`) | Declared | Same name | Name or ending |
| :--- | :--- | ---: | ---: | ---: |
| `_base/algorithm` | `core/std-algorithms-library.md` | 542 | 493 | 502 |
| `_base/concurrency` | `core/std-concurrency-library.md` | 156 | 0 | 35 |
| `_base/container` | `core/std-data-structures-library.md` | 522 | 250 | 271 |
| `_base/crypto` | `crypto/` (4) | 1229 | 31 | 66 |
| `_base/diag` | `core/std-debug-library.md` | 66 | 4 | 14 |
| `_base/encoding` | `core/std-encoding-library.md` | 100 | 5 | 44 |
| `_base/errors` | `core/std-errors-library.md` | 226 | 148 | 174 |
| `_base/fs` | `core/std-fs-library.md` | 238 | 16 | 128 |
| `_base/generics` | `core/std-generic-programming-library.md` | 101 | 15 | 26 |
| `_base/math` | `math/` (11) | 2244 | 12 | 135 |
| `_base/mem` | `core/std-mem-library.md` | 99 | 34 | 81 |
| `_base/os` | `core/std-os-services-library.md` | 33 | 0 | 15 |
| `_base/re` | `core/std-regex-library.md` | 102 | 0 | 16 |
| `_base/routines` | `core/std-routines-library.md` | 61 | 15 | 22 |
| `_base/stdio` | `core/std-io-library.md` | 167 | 8 | 101 |
| `_base/streams` | `core/std-streams-library.md` | 147 | 0 | 53 |
| `_base/sync` | `core/std-sync-library.md` | 163 | 4 | 86 |
| `_base/sys` | `core/std-sys-runtime-library.md` | 2 | 0 | 0 |
| `_base/time` | `core/std-time-library.md` | 177 | 42 | 123 |
| `_base/vetra_net` | `net/` (5) | 813 | 0 | 62 |
| `_base/vetra_util` | `core/std-utilities-library.md` | 159 | 2 | 29 |
| `stdlib/backend` | `backend/` (6) | 543 | 0 | 99 |
| `stdlib/cache` | `cache/` (1) | 45 | 4 | 23 |
| `stdlib/crypto` | `crypto/` (4) | 1229 | 23 | 163 |
| `stdlib/db` | `db/` (6) | 1014 | 3 | 91 |
| `stdlib/devtools` | `devtools/` (15) | 919 | 221 | 290 |
| `stdlib/file` | `file/` (17) | 487 | 4 | 66 |
| `stdlib/graphics_flow` | `graphics-flow/` (3) | 181 | 2 | 20 |
| `stdlib/loom` | `loom/` (21) | 1037 | 0 | 374 |
| `stdlib/math` | `math/` (11) | 2244 | 0 | 285 |
| `stdlib/ml_dl` | `ml-dl/` (4) | 8928 | 0 | 163 |
| `stdlib/net` | `net/` (5) | 813 | 6 | 125 |
| `stdlib/science` | `science/` (1) | 326 | 0 | 12 |

Not compared: `_base/{hw,pipe,sys parts,ucf,uda,vetra_io_nio,vetra_lang}`, `stdlib/graphs`, `mvc`, `vndi`, `others`, `vdk`, `vre` (no single design page of declared names was matched to them). The records under `docs/.vetra/std` describe an older source tree and were not used.

## Modules

Columns as counted above. `flush/number/hash` and `ledger` are empty when there is nothing to report.

### _base

|module|files|lines|kernel|buffers|flush/number/hash|shared|tests|ledger|
|:--|--:|--:|--:|--:|:--|--:|:--|:--|
|.|1|40|||||||
|algorithm|1|23||||||0 of 1|
|algorithm/core|2|773||||1||40 of 40|
|algorithm/ecosystem|16|34752|||0/0/11||1|0 of 20|
|algorithm/functional|3|228||||||0 of 4|
|algorithm/geo|2|1960||||||17 of 20|
|algorithm/graph|15|21978||||||10 of 25|
|algorithm/iterator|9|3170||||1||0 of 4|
|algorithm/math_nt|4|5969|||0/1/0||1|4 of 17|
|algorithm/paradigm|5|3654||||||3 of 4|
|algorithm/parallel|2|308||||||2 of 3|
|algorithm/polyglot|7|4425|||||||
|algorithm/search|4|2386||||||0 of 3|
|algorithm/sort|5|4486|||0/1/0||1|0 of 4|
|algorithm/stl_algo|6|2694|||0/2/0|3||1 of 13|
|algorithm/string_algo|4|3524||||||2 of 9|
|concurrency|1|14||||||0 of 4|
|concurrency/contextvars|2|86|||||||
|concurrency/execution|8|955|25|4|||1|0 of 8|
|concurrency/sched|3|224|3|||||0 of 2|
|concurrency/tasking|7|895|2|1||||0 of 28|
|container|1|13|||||||
|container/byte|3|1587|||0/0/6|1||5 of 8|
|container/ds|78|88531||1|1/3/4|2|6|79 of 122|
|container/math|17|5563||||1||12 of 23|
|container/stmac|2|2603||||||1 of 1|
|container/string|13|4240||||5||5 of 37|
|crypto|6|3888|1||0/0/9||11|26 of 28|
|crypto/fixed|4|869|||0/0/9||1||
|crypto/hash|17|2816||3|0/1/71||4|0 of 7|
|diag|6|2208|5|||||1 of 3|
|diag/debug|9|1055||1||||0 of 2|
|diag/interactive_shell|11|1085||3||||0 of 2|
|diag/lint_analysis|5|1005|||||||
|diag/logging_lib|13|1651|1|2|1/0/0|||0 of 8|
|diag/pretty_print|6|276||2|0/1/0|||0 of 1|
|diag/profiler|9|925|1||||||
|diag/profiling_inspection|6|531||||||0 of 1|
|diag/syntax_highlighting|5|752|||||||
|diag/testing|9|1366||6||||0 of 8|
|encoding|7|2845|||0/3/1|3||3 of 14|
|encoding/codec|14|4992||28|0/0/1|||0 of 28|
|encoding/compression|38|7654||20|3/0/9|1|7|0 of 9|
|encoding/config_readers|13|1712||1||3||0 of 2|
|encoding/html_entities|2|99|||||||
|encoding/identifiers|6|711||4|0/0/6|||0 of 5|
|encoding/serialization_marshal|7|878||||||0 of 5|
|encoding/string|12|1558||||||0 of 10|
|encoding/strings_format|11|3948|||0/3/0|2||0 of 9|
|encoding/text_locale|11|1736||9|0/1/0|||6 of 23|
|encoding/value_container|21|2461|||0/3/0||||
|errors|2|3401|15||0/0/1|27|3|35 of 49|
|errors/runtime|23|5712|5|7|0/2/0|25||3 of 16|
|fs|3|793||||||1 of 3|
|fs/native|20|4858|58|24|0/0/2|1||1 of 87|
|generics|7|2621|||0/0/1|||4 of 8|
|generics/annotationlib|8|744||1|0/1/0|||0 of 1|
|generics/future_typing_annotations|4|188||||||0 of 1|
|generics/generic_programming|7|293|||||||
|generics/higher_order_functions|7|365||||||0 of 1|
|generics/operator_funcs|7|249|||||1|0 of 1|
|hw|3|647|||||||
|hw/bit_fields|2|108||||||0 of 1|
|hw/bus|36|2652|48||3/1/0|||0 of 1|
|hw/driver|51|4286|29||1/2/0|1|1|0 of 1|
|hw/engine|17|1043|||3/0/0||||
|hw/firmware|25|2674|30|1|1/0/2|||0 of 1|
|hw/interrupts|37|2907|8|||2||0 of 2|
|hw/kernel|8|784||||||0 of 1|
|hw/simd|26|1202||2||||0 of 1|
|math|1|13||||||11 of 11|
|math/calculus|141|526266||||4402|||
|math/discrete|482|172160||||3547|||
|math/distribution|3|548||||||0 of 17|
|math/inference|2|304||||||0 of 11|
|math/integer|4|1244||||||1 of 12|
|math/kernel|4|1060||||4|3||
|math/math|105|66027||||4095|||
|math/plain|1|421|||||||
|math/random|5|354||||||0 of 18|
|math/signal|12|3338|||||3|15 of 18|
|math/special|4|573||||||0 of 15|
|math/statistics|6|769||||||0 of 26|
|math/transforms|105|53836||||3628|||
|mem|6|2512|||1/0/0|7||0 of 6|
|mem/allocation|21|3852|10|1|3/0/0|2|2|1 of 20|
|mem/memory|21|5971|||0/2/0|11|2|2 of 19|
|os|2|244||||||1 of 3|
|os/application_dirs|2|113||||||0 of 2|
|os/clib|18|4058|16|7||3|2|1 of 4|
|os/container_images|3|203||||||0 of 2|
|os/daemon|16|1827|7|2|1/0/0|||0 of 1|
|os/native_ffi|8|1092|21|10||||2 of 4|
|os/platform_info|5|462|5|2||||0 of 1|
|os/process|25|3741|86|11|0/3/0|2||0 of 21|
|os/services|22|2702|175|2||||1 of 55|
|os/unix_services|10|1501||10|1/0/0|||0 of 6|
|os/user_credentials|5|473|2|2||||0 of 3|
|os/windows_services|7|1690||12||3||1 of 1|
|pipe|2|50||||||4 of 5|
|re|2|158|||||1|1 of 7|
|re/regex|8|2659||||||2 of 12|
|routines|6|1816|||1/0/0|||8 of 11|
|routines/engine|9|1118|||1/0/0|1|||
|stdio|11|1330|31||3/0/0|1||1 of 23|
|stdio/direct|13|3046|23|5|12/0/0|||1 of 42|
|streams|2|113||||||0 of 3|
|streams/iostreams|7|1021|||2/0/0|||0 of 9|
|sync|2|21|||||1||
|sync/primitives|24|3340|13|2||||1 of 39|
|sync/supervisor_sync|18|1602|15|2||2||0 of 2|
|sys|3|1271||||||7 of 8|
|sys/builtins_ref|6|492|||||||
|sys/cli_args|18|1540|1|1||||0 of 7|
|sys/hooks|3|157|||||||
|sys/import_system|8|1189||9||1|1|0 of 2|
|sys/ipc|9|2317|6||0/1/1||||
|sys/process_sandbox|5|1206|||||1||
|sys/runtime|6|752||||1||3 of 6|
|time|6|1788|||||2|1 of 4|
|time/clocks|12|3828|6|12||||1 of 28|
|time/zone_database|6|928||2||1||0 of 2|
|ucf|2|2739|||0/4/1|||4 of 5|
|uda|5|49154|||0/0/1|||11 of 13|
|vetra_io_nio|3|214|2|||||0 of 1|
|vetra_lang|2|342|||||||
|vetra_lang/flowchart_rules|2|395|||||||
|vetra_lang/lang_services|12|1717||3|||1|0 of 2|
|vetra_lang/schema_rules|2|143||||||0 of 1|
|vetra_net|2|180|15||||||
|vetra_net/http_servers|9|1384||||||1 of 3|
|vetra_net/legacy_net_clients|6|1098||||||0 of 1|
|vetra_net/mail_protocols|12|2319||1||||0 of 6|
|vetra_net/url_tools|9|1594||||||0 of 2|
|vetra_util|2|243||||||2 of 2|
|vetra_util/utilities|6|1990|||||||

### stdlib

|module|files|lines|kernel|buffers|flush/number/hash|shared|tests|ledger|
|:--|--:|--:|--:|--:|:--|--:|:--|:--|
|.|1|24|||||||
|backend|1|11|||||||
|backend/api|7|521||||||0 of 4|
|backend/desktop|22|2053|||0/1/1|||1 of 1|
|backend/fullstack|15|1502|||0/1/1||||
|backend/orm_auth|22|1842||||||0 of 5|
|backend/service|30|4260|1|33|||2|1 of 9|
|backend/workers|40|2690||14|0/2/1||1|0 of 5|
|cache|2|71||||1|||
|cache/control|7|368||||||1 of 1|
|cache/model|3|312|||||||
|cache/stores|6|174||||||1 of 1|
|crypto|1|10|||||||
|crypto/advanced_schemes|30|3189||2|0/1/0|1|4|3 of 7|
|crypto/authentication|2|283|||0/0/2||1|0 of 2|
|crypto/core|7|1004||||2||1 of 4|
|crypto/primitives|33|6429|1|17|0/0/29|9|7|1 of 20|
|crypto/secure_transport|23|4386|3||1/0/0||2|1 of 12|
|db|1|13|||||||
|db/core|14|1809|||0/1/0||4|3 of 11|
|db/dataframe|8|1429||||||0 of 4|
|db/nosql|7|1289|||||1|0 of 1|
|db/orm|16|2779|||1/0/0||2|0 of 1|
|db/reshape|4|277||||||0 of 6|
|db/text_sql|3|252||||||0 of 3|
|db/time_series|3|160|||0/1/0|||1 of 2|
|db/vector_index|3|157||||||0 of 1|
|devtools|1|29|||||||
|devtools/cli|5|189||||||0 of 2|
|devtools/code_quality|59|1870||||||2 of 2|
|devtools/console_output|2|177|||||1|0 of 1|
|devtools/debugger|25|803|||0/1/0||||
|devtools/editor_support|18|1029||||||2 of 2|
|devtools/firmware|5|112|||||||
|devtools/gui|4|93||||||1 of 1|
|devtools/log_records|3|315|||||1|1 of 4|
|devtools/profiler|36|890|||0/2/0|||1 of 1|
|devtools/release_support|4|393||||||0 of 6|
|devtools/source_parsing|13|267||||||2 of 2|
|devtools/sysdev|4|85|||||||
|devtools/terminal_ui|40|1933|||0/3/0|1||0 of 2|
|devtools/test_support|2|105||||||0 of 2|
|devtools/testing|64|1731|||0/2/0||1|2 of 3|
|devtools/toolkit|4|89|||||||
|devtools/tui|6|211|||||||
|devtools/type_checker|21|844||||||1 of 1|
|devtools/webui|5|110|||||||
|file|1|27|||||||
|file/archive_bundle|7|1035|||||7|0 of 3|
|file/brotli_stream|5|853||12||2|2|1 of 1|
|file/csv_tsv|6|619||||||0 of 1|
|file/excel|16|2683||||2|||
|file/external_store_formats|15|1425|||||2|3 of 3|
|file/geospatial_formats|3|191||||||1 of 1|
|file/json_jsonl|8|1169||||||0 of 2|
|file/lakehouse_tables|3|143|||||||
|file/media_formats|48|3280||3|0/0/1|||2 of 15|
|file/model_formats|3|244||||||1 of 1|
|file/notebook_cells|3|118|||||||
|file/object_store|3|186|||||||
|file/parquet_arrow|16|1963|||||||
|file/pdf_docx|15|1989||6|0/2/2|||1 of 1|
|file/property_list|4|946|||||3|1 of 1|
|file/raster_images|7|619|||||1|1 of 10|
|file/rich_text|2|118||||||0 of 1|
|file/sound_samples|4|324|||||1|0 of 7|
|file/sqlite_hdf_five_binary|23|2472||6|0/2/1||1|1 of 8|
|file/text_markdown|7|1123|||1/0/0||||
|file/xml_html|7|1226||||4|3|1 of 5|
|file/yaml_toml_ini|7|1650||1||2|1|0 of 1|
|graphics_flow|1|10|||||||
|graphics_flow/charts|2|147||||||1 of 2|
|graphics_flow/disp|5|318||||||1 of 3|
|graphics_flow/graphics|11|1213||6||||1 of 4|
|graphics_flow/interface_models|4|180||||||1 of 5|
|graphics_flow/plane_geometry|5|408||||||0 of 7|
|graphs|1|6||||||2 of 2|
|graphs/vgr|20|2746|||0/1/1||||
|loom|1|35|||||||
|loom/architecture|4|100|||||||
|loom/blueprints|2|105|||||1||
|loom/build_deploy|11|638|||||||
|loom/channels|10|449|||1/0/0||||
|loom/compilers|16|773|||||||
|loom/consensus|8|420|||||||
|loom/errors|4|892|||||||
|loom/execution|12|499|||||||
|loom/identity|16|579|||||||
|loom/memory|8|316|||1/0/0||||
|loom/messaging|8|407|||||||
|loom/networking|23|918|||||||
|loom/observability|12|700|||||||
|loom/pipelines|6|286|||||||
|loom/reference_tables|6|3297|||||||
|loom/storage|18|656|||1/0/0||||
|loom/sysdgn|10|419|||||1||
|loom/testing|2|70|||||||
|math|3|637|||||4|0 of 1|
|math/advanced_math|5|271|||||||
|math/control|3|326|||||||
|math/elementary|10|1794||||||0 of 5|
|math/linalg|15|1544||||4|1||
|math/linalg_float|10|472|||||1||
|math/matrix_tensor|4|269|||||||
|math/numerics|18|2457||9|||1|0 of 17|
|math/transforms|3|328|||||||
|ml_dl|2|137||||||9 of 9|
|ml_dl/deep_learning|40|4019||3|0/0/3||2|0 of 5|
|ml_dl/learning_blocks|3|163||||||0 of 2|
|ml_dl/machine_learning|9|1933||||||0 of 18|
|ml_dl/statistics|8|1119||||||1 of 26|
|net|1|17|||||||
|net/address_forms|3|387||||||0 of 5|
|net/address_translation|15|1673|||1/0/0||1|1 of 2|
|net/directory_services|18|3493|||0/1/0|||2 of 4|
|net/edge_ingress|6|827|||||2|1 of 1|
|net/header_packing|3|389||||||0 of 1|
|net/message_queue|3|154|||||1||
|net/protocol_text|2|219||||||0 of 5|
|net/proxy_negotiation|2|102||||||0 of 1|
|net/remote_shell|4|219||||||0 of 1|
|net/transport|38|7316|6|1|||3|2 of 24|
|net/web_platform|5|383||||||1 of 2|
|net/wire_headers|3|183||||||0 of 5|
|science|1|5|||||||
|science/physics|15|829|||||1|0 of 1|
|science/units|18|2482||30|||2||

### mvc

|module|files|lines|kernel|buffers|flush/number/hash|shared|tests|ledger|
|:--|--:|--:|--:|--:|:--|--:|:--|:--|
|arch/arm64|6|633|||||2||
|arch/riscv64|7|484|||||2||
|arch/x86_64|12|909||||2|6||
|communication|4|445|||||2||
|core|7|334||||1|14||
|drivers|13|1267|||||6||
|filesystem|6|673|||1/0/0||4||
|firmware|6|759||6||1|4||
|formats|3|278|||||2||
|handover|4|281|||||2||
|hardware|5|255|||||6||
|kernel|16|1462|||||9||
|memory|6|498|||1/0/0|2|2||
|network|11|1197|||||3||
|operations|13|1350|1||3/0/0||4||
|services|2|78|||||1||
|verify|4|869||10||1|3||

### vndi

|module|files|lines|kernel|buffers|flush/number/hash|shared|tests|ledger|
|:--|--:|--:|--:|--:|:--|--:|:--|:--|
|.|4|13508|2||0/1/0||50|13 of 15|

### others

|module|files|lines|kernel|buffers|flush/number/hash|shared|tests|ledger|
|:--|--:|--:|--:|--:|:--|--:|:--|:--|
|virt|1|12|||||||
|virt/cgroup|8|646|||||||
|virt/common|3|170|||||1||
|virt/container|12|1439|2|1|0/0/1||||
|virt/enclave|9|640|||0/0/1||||
|virt/hypervisor|7|416|||||||
|virt/memory|9|672|||||||
|virt/sandbox|6|539|||||1||
|virt/virtio|17|2427|||||||
|virt/wasm|10|2711||||2|1||

### tools

|module|files|lines|kernel|buffers|flush/number/hash|shared|tests|ledger|
|:--|--:|--:|--:|--:|:--|--:|:--|:--|
|tool_support|4|918|48||0/0/3||||
|var|3|475|||||||
|vcmd|1|6|||||||
|vcmd/front|2|61|||||||
|vcmd/matrix|14|6551|25|||7|||
|vdb|8|4371|||0/2/0||||
|vdigest|1|153||||1|||
|vetrac/compl|32|44110|124||2/3/12|75|||
|vetrac/ec|2|266|||||||
|vetrac/seal|55|4813|13||0/0/3|2|||
|vetrac/kernels|79|50439|72|318|8/0/13|19|114||
|vetrac/mvc|76|12111|71|4||58|||
|vetrac/seal|9|2276|38|||5|7||
|vetrac/seed|49|25057|127||0/7/1|32|||
|vetrac/pbc/translate|60|11634|17||||||
|vetradoc|1|563|3|||3|||
|vfmt|2|2617|10||0/1/0|1|||
|vlint|1|608|2|||2|||
|vmake|4|2794|17|||3|||
|vpackage|10|4480||6||2|||
|vtest|1|1266|11|||1|||

### vre/vvm

|module|files|lines|kernel|buffers|flush/number/hash|shared|tests|ledger|
|:--|--:|--:|--:|--:|:--|--:|:--|:--|
|exec/exec|11|2333|26||1/0/0|6|||
|exec/interpreter|15|5142|15||0/1/0|5|||
|exec/runner|2|543|45|||4|||
|loader_subsystem/bootstrap_loader|3|570|12|||2|||
|runtime_data_areas/heap|1|121|2|||5|||
|runtime_data_areas/method_area|1|26||||1|||
|runtime_data_areas/native_method_stack|5|960|||0/0/2||||

### engines

|module|files|lines|kernel|buffers|flush/number/hash|shared|tests|ledger|
|:--|--:|--:|--:|--:|:--|--:|:--|:--|
|.|1|26|||||||
|agent_graph|4|319|||||2||
|agent_orch|3|253|||||1||
|cache|4|356|||||1||
|compilation|4|369||||1|1||
|compression|5|215|||||1||
|database|5|748|||||1||
|distributed|4|444|||||2||
|dsa|6|394|||||1||
|math|1|51|||||||
|math/calculus|63|12915|||0/1/1|6|5||
|math/core|7|2680||||2|5||
|math/discrete|186|11685|||||3||
|math/math|41|2448|||||1||
|math/plain|11|2627|||||7||
|math/router|2|238|||||1||
|math/transforms|41|2362|||||1||
|network|5|392|||||1||
|pipe|1|7|||||||
|pipe/graph|6|1073|||||1||
|re|1|7|||||||
|re/linear|5|743|||||1||
|security|6|638|||0/1/0||2||
|swarm_dcompute|3|286||||1|1||
|system_mesh|3|154|||||1||
|tensor|4|397|||||1||
|testing|4|387||||1|1||

### lookups

|module|files|lines|kernel|buffers|flush/number/hash|shared|tests|ledger|
|:--|--:|--:|--:|--:|:--|--:|:--|:--|
|.|1|5|||||||
|math|2|83|||||||
|math/calculus|71|354648|||||1||
|math/discrete|334|93791|||||1||
|math/math|73|31348|||||||
|math/transforms|73|25885|||||||

### vre/delivery

|module|files|lines|kernel|buffers|flush/number/hash|shared|tests|ledger|
|:--|--:|--:|--:|--:|:--|--:|:--|:--|
|.|1|9|||||||
|distribution|4|890|||1/0/0||6||
|install|4|529|||||9||
|integrity|6|478|||||7||

### vre/foundation

|module|files|lines|kernel|buffers|flush/number/hash|shared|tests|ledger|
|:--|--:|--:|--:|--:|:--|--:|:--|:--|
|.|1|10|||||||
|files|4|398|1||||17||
|layout|7|507|||||20||
|module_catalog|6|477|||||3||
|modules|4|370|||||3||

### vre/operation

|module|files|lines|kernel|buffers|flush/number/hash|shared|tests|ledger|
|:--|--:|--:|--:|--:|:--|--:|:--|:--|
|.|1|12|||||||
|conformance|3|88|||||1||
|diagnostics|4|257|||||2||
|hosting|3|179|||||2||
|launcher|7|1054|||||3||
|registry|8|1493|||||3||

### vre/settings

|module|files|lines|kernel|buffers|flush/number/hash|shared|tests|ledger|
|:--|--:|--:|--:|--:|:--|--:|:--|:--|
|.|1|9|||||||
|config|7|502|||||3||
|policy|7|788|||||8||
|profiles|5|446|||||4||
