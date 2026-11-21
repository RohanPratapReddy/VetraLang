# devtools module: interfaces and conventions

Facade `../devtools/base.vtra`, parts in this folder. Import `$import: $sd::devtools;` (compile with `--root sd=<vetra>/std/devtools`). Nothing allocates and nothing calls the operating system: every buffer is the caller's.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, E]`, typed error enum with payloads | status `int64` (0 success, else the band code `ERR_*` of `errors.vtra`) and out parameters | payload enums and generics |
| classes, builders, traits, async handles | records and `*_` functions; operating system parts are stubs | classes, async, OS access |

Functions: `devtools_content_key`, `devtools_debounce_due`, `devtools_build_order`, stubs `devtools_watch_start`, `devtools_telemetry_open`, `devtools_sarif_write`, `devtools_lsp_publish`, `devtools_cache_fetch`.
