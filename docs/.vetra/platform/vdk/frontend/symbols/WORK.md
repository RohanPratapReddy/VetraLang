# symbols: work items

Corpus histogram groups (tests/platform/vdk/frontend/convert.sh, 12245 files, 1296 convert): counts are files whose first failure is the reason. Interfaces: ../INTERFACES.md. Add handlers through ../handlers.table.

- Scopes and visibility: flat hash tables replace the linear find (cv_find_fn, cv_ext_find); honor $export / $reexport / $pub filters for imported units (today every function of an imported package is visible).
- Imported constants of non-integer type, imported structs and enums (needs types).
- 'name not in the converted subset': 141 files (globals, statics, enum members).
- Function table limit 1000 and extern limit 4096: growable arenas.
