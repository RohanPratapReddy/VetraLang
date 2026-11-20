# units: work items

Corpus histogram groups (tests/platform/vdk/frontend/convert.sh, 12245 files, 1296 convert): counts are files whose first failure is the reason. Interfaces: ../INTERFACES.md. Add handlers through ../handlers.table.

- Module graph for $module children and vpi.vtra facades (resolve.sh does one level of direct imports): transitive re-exports, $reexport, $export filters.
- Cross-unit identity: replace the source digest by the imported unit's core hash once units produce modules.
- Parallel unit pipeline with hand-off by hash (async).
- Import cycles, import of a root-mapped name that is missing: diagnostics.
