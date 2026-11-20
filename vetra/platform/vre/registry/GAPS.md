# vre_registry: gaps

| Item | Status |
| :-- | :-- |
| writer, reader, verifier, text dump, document table | done |
| lookup by code and by name hash | done |
| messages and hints (VLZ compressed pool texts), `schema_ref`, `redaction_mask`, links array, `parent_code`, `replaced_by`, doc fields | slots defined, rows leave them zero |
| seal signature slot | defined (flag bit zero), not written |
| errno and HTTP status data parts in `std/core` os services and `std/backend` | not built: those modules keep their tables, keyed by registry code later |
| negative status constants (`0 - n` spelling in `std/core/time`, `std/core/fs`, `platform/vdk/layout`) | registered with the absolute value; the sign convention of their callers is unchanged |
| rigorous tests (fuzzed seeds, large registries over the buffer limit of eight MiB) | later |
