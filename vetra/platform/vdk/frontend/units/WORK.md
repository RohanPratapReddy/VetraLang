# units: work items

Corpus histogram groups (tests/platform/vdk/frontend/convert.sh, 12245 files, 1296 convert): counts are files whose first failure is the reason. Interfaces: ../INTERFACES.md. Add handlers through ../handlers.table.

- Module graph for $module children and vpi.vtra facades (resolve.sh does one level of direct imports): transitive re-exports, $reexport, $export filters.
- Cross-unit identity: replace the source digest by the imported unit's core hash once units produce modules.
- Parallel unit pipeline with hand-off by hash (async).
- Import cycles, import of a root-mapped name that is missing: diagnostics.
- Done: resolve.sh resolves root aliases from the nearest build_unit.sh (`--root` flags), relative and `$root::a::b` forms with symbol tails, package facades (children plus facade imports), VETRA_CLOSURE=1 post-order closure, VETRA_LIST=1 unit paths. Open: `$export` name filter, per-unit module identity, merge of unit modules (vbf/merge) for executable programs; tests/platform/vdk/frontend/programs.sh counts programs whose closure units all convert.
- Done: prelude of struct and enum items of imported units (cv_pre), structs scanned in imported units.

- Done: root aliases from every build script of a test folder and the default root list (resolve.sh).
