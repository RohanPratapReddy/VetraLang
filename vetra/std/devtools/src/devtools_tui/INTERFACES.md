# devtools_tui module: interfaces and conventions

Facade `../devtools_tui.vtra`, parts in this folder. Import `$import: $sd::devtools_tui;` (compile with `--root sd=<vetra>/std/devtools/src`). Nothing allocates and nothing calls the operating system: every buffer is the caller's.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, E]`, typed error enum with payloads | status `int64` (0 success, else the band code `ERR_*` of `errors.vtra`) and out parameters | payload enums and generics |
| classes, builders, traits, async handles | records and `*_` functions; operating system parts are stubs | classes, async, OS access |

Functions: `tui_wcwidth`, `tui_braille_bit`, `tui_braille_char`, `tui_diff_count`, `tui_layout_split`, stubs `tui_session_enter`, `tui_probe_capabilities`, `tui_poll_event`, `tui_vt_spawn`, `tui_image_draw`.
Part `widgets` needs `$lang: 8`; units that import the package build at level nine (tests/stdlib/devtools/build_unit.sh). Generic calls name the instance: `tui_render_all[TuiLabel](&w, ...)`.
