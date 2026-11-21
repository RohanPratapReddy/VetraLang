# import_system: status per section

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2.1 importlib top level | blocked | `import_module`, `reload`, `invalidate_caches`, `find_spec`, `module_from_spec`, `spec_from_*`, `run_module`, `run_path` need the loader runtime and `Module` handles (no dynamic loading in the language); circular detection (`import_begin`/`import_end`) done; the former stub registry was removed, nothing answers a fixed not-implemented status |
| 2.2 importlib.util | subset | `resolve_name`, `source_hash`, `cache_from_source`, `source_from_cache`, UTF-8 check done; `VBC_MAGIC_NUMBER` value not in the doc (blocked-by-owner); `LazyLoader`, specs blocked-by-rung (classes) |
| 2.3 machinery | subset | suffix constants, `all_suffixes`, `spec_parent`; finders and loaders blocked-by-rung (classes, traits) and fs |
| 2.4 abc | blocked-by-rung | traits |
| 2.5 metadata | subset | header parsing, `Version`, `get_all`, entry point split and extras; `distributions`: `imp_dist_find`, `imp_dist_at`, `imp_dist_version`, `imp_dist_metadata`, `imp_entry_point_nth`, `imp_record_nth` (files), `imp_dist_provides` (packages_distributions) over `*.dist-info` folders; `Distribution` objects, `PackagePath.hash` verification and `requires` marker evaluation not built |
| 2.6 resources | subset | `package_files`: `imp_package_dir`, `imp_read_text`, `imp_read_binary`, `imp_get_data`, `imp_is_resource`, `imp_contents`, `imp_resource_path` (as_file needs no copy for a real file), `imp_open_resource`; resources inside sealed bundles and `Traversable` joinpath not built |
| 2.7 pkgutil | subset | `resolve_target`; `imp_iter_modules`, `imp_walk_packages`, `imp_extend_path` over folders (a package is a folder with `vpi.vtra`); `get_loader`, `get_importer`, `iter_importers`, `read_code` blocked with the loader runtime |
| 2.8 runpy | blocked | needs the loader runtime and an evaluator |
| 2.9 zipimport, 2.10 modulefinder | stub | need archives and the parser |
| 2.11 venv | subset | options, context, `__VENV_*__` replacement; `environment_create`: `create_env` (layout bin include lib, `vetra_env.cfg`, interpreter link or copy, activation scripts for sh fish csh bat ps1, `.gitignore`, clear); `with_pip` and `upgrade_deps` answer ERR_IMPORT_ENV because the bundled package-manager wheel is not in this tree; `CORE_ENV_DEPS` not published (empty) |
| 2.12 ensurepip | blocked | `bootstrap_version` is empty and `bootstrap` is not built: the bundled wheel is not part of this tree |
| 4 errors | done | |

Rigorous tests needed later: relative-name matrix, UTF-8 matrix, cache path round trips, metadata fixtures, loader tests once fs and runtime exist.
