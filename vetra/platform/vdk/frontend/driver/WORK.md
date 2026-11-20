# driver: work items

Corpus histogram groups (tests/platform/vdk/frontend/convert.sh, 12245 files, 1296 convert): counts are files whose first failure is the reason. Interfaces: ../INTERFACES.md. Add handlers through ../handlers.table.

- Streaming per function output (TRLR) instead of one module; async pipeline hand-off by hash.
- cv_convert_stream limits: 128 imported units, 4 MiB per unit.
- Execution oracle against vmtool; bit flip and truncation cases.
- Done: a unit without functions converts to an empty module (declaration-only units).
