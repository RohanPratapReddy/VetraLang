# devtools_webui module: interfaces and conventions

Facade `../devtools_webui.vtra`, parts in this folder. Import `$import: $sd::devtools_webui;` (compile with `--root sd=<vetra>/std/devtools/src`). Nothing allocates and nothing calls the operating system: every buffer is the caller's.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, E]`, typed error enum with payloads | status `int64` (0 success, else the band code `ERR_*` of `errors.vtra`) and out parameters | payload enums and generics |
| classes, builders, traits, async handles | records and `*_` functions; operating system parts are stubs | classes, async, OS access |

Functions: `webui_specificity`, `webui_b64_value`, `webui_vlq_decode`, stubs `webui_bundle`, `webui_hmr_serve`, `webui_render_ssr`, `webui_contrast_ratio`.
