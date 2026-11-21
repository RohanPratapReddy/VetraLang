# sys_runtime: interfaces and conventions

Facade `../sys_runtime.vtra`; import `$import: $sc::sys_runtime;`. Parts: `errors`, `sys`, `gc` (with the tracked object graph), `config` (with `sysrt_site_main`).

| Document spelling | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, SysRtError]` | `int64` status, `ERR_SYSRT_*` values 0 to 14 local (13 table full, 14 unknown object) (band pending); negated when a function returns a length | payload enums, generics |
| mutable globals (`recursion_limit`, gc state) | records `SysState`, `GcState` passed by reference | module level state |
| `str` values | functions returning `&[uint8]`, or output buffers with a length result | owned strings |
| `$map` / `$arr` | newline separated text blocks | collections |

Functions: `sysrt_*` (sys, config, site, main) and `gc_*`; records `VersionInfo SysState GcState GcGraph SiteReport`; gc debug masks `DEBUG_*`.
