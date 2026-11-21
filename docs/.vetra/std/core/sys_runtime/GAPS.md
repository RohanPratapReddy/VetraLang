# sys_runtime: status of std-sys-runtime-library.md

| Section | Status | Notes |
| :--- | :--- | :--- |
| 3 sys variables | subset | constants, version record, hexversion, limits, flags; `argv/executable/modules/stdin` etc. need process and import system access; `float_info` float gate |
| 4 sys functions | subset | validated setters (recursion, int digits, switch interval), audit hook count, size_of, intern count; hook calling, frames, trace and profile, exit, exception state: blocked-by-rung (closures, runtime hooks) and return ERR_SYSRT_NOT_IMPLEMENTED |
| 5 sysconfig | subset | schemes, path names, templates with `{name}` expansion, platform tag, version; `parse_config_h` and file paths not built |
| 6 site | subset | user site path, `.pth` line classifier, dedupe, user site check; `site_main` and directory scanning stub |
| 7 `__main__` | subset | entry module name check |
| 8 gc | subset | state, thresholds, counts, freeze, collect generation check; real collection and referrers need the memory module (stub) |
| 10 errors | done | statuses 0 to 13 |
| tests | subset | smoke in `tests/stdlib/sys_runtime/sys_runtime`; needed later: threshold promotion matrix, template expansion for every scheme and name, pth fuzz |
