# sys_runtime: status of std-sys-runtime-library.md

| Section | Status | Notes |
| :--- | :--- | :--- |
| 3 sys variables | subset | constants, version record, hexversion, limits, flags; `argv/executable/modules/stdin` etc. need process and import system access; `float_info` float gate |
| 4 sys functions | subset | validated setters (recursion, int digits, switch interval), audit hook count, size_of, intern count; hook calling, frames, trace and profile, exit, exception state are not provided (they need closures with captures and runtime hooks): there is no function that answers a stand-in status |
| 5 sysconfig | subset | schemes, path names, templates with `{name}` expansion, platform tag, version; `parse_config_h` and file paths not built |
| 6 site | built (text level) | user site path, `.pth` line classifier, dedupe, user site check, and `sysrt_site_main(home, ids, pth text, out, &SiteReport)`: the search path list site builds (user site first when the ids agree, path lines trimmed and deduplicated, import lines counted, NUL lines reported as warnings); reading directories and running the import lines is `import_system` |
| 7 `__main__` | subset | entry module name check |
| 8 gc | built | state, thresholds, counts, freeze, collect generation check, and a real cycle collector over a registered graph (`GcGraph`: `gc_track`, `gc_add_edge`, `gc_referrers`, `gc_referents`, `gc_objects`, `gc_graph_collect` with generations, promotion, DEBUG_SAVEALL garbage list, freeze as roots); test `graph_collector`. Automatic collection from the allocator needs the memory module to register its handles |
| 10 errors | done | statuses 0 to 14 (13 and 14 replace the not-implemented status) |
| tests | subset | smoke in `tests/stdlib/core/sys_runtime`; needed later: threshold promotion matrix, template expansion for every scheme and name, pth fuzz |
