# devtools_gui module: interfaces and conventions

Facade `../devtools_gui.vtra`, parts in this folder. Import `$import: $sd::devtools_gui;` (compile with `--root sd=<vetra>/std/devtools/src`). Nothing allocates and nothing calls the operating system: every buffer is the caller's.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, E]`, typed error enum with payloads | status `int64` (0 success, else the band code `ERR_*` of `errors.vtra`) and out parameters | payload enums and generics |
| classes, builders, traits, async handles | records and `*_` functions; operating system parts are stubs | classes, async, OS access |

Functions: `gui_rect_overlap`, `gui_overdraw_percent`, `gui_snapshot_compare`, `gui_hotkey_check`, stubs `gui_window_open`, `gui_inspector_attach`, `gui_a11y_audit`, `gui_gpu_readback`, `gui_bundle_package`.
