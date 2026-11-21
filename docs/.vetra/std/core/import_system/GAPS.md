# import_system: status per section

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2.1 importlib top level | stub | `import_module`, `reload`, `invalidate_caches`, `import_name` need the loader runtime and `Module` handles; circular detection (`import_begin`/`import_end`) done |
| 2.2 importlib.util | subset | `resolve_name`, `source_hash`, `cache_from_source`, `source_from_cache`, UTF-8 check done; `VBC_MAGIC_NUMBER` value not in the doc (blocked-by-owner); `LazyLoader`, specs blocked-by-rung (classes) |
| 2.3 machinery | subset | suffix constants, `all_suffixes`, `spec_parent`; finders and loaders blocked-by-rung (classes, traits) and fs |
| 2.4 abc | blocked-by-rung | traits |
| 2.5 metadata | subset | header parsing, `Version`, `get_all`, entry point split and extras; distribution discovery needs fs |
| 2.6 resources | stub | needs fs, bundles |
| 2.7 pkgutil | subset | `resolve_target`; module walks stubs |
| 2.8 runpy | stub | needs the loader runtime |
| 2.9 zipimport, 2.10 modulefinder | stub | need archives and the parser |
| 2.11 venv | subset | options, context, `__VENV_*__` replacement; creation stub; `CORE_ENV_DEPS` not published (empty) |
| 2.12 ensurepip | stub | `bootstrap_version` empty |
| 4 errors | done | |

Rigorous tests needed later: relative-name matrix, UTF-8 matrix, cache path round trips, metadata fixtures, loader tests once fs and runtime exist.
