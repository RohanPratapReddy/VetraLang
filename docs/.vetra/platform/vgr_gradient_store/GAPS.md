# vgr_gradient_store: status and gaps

Status words: `done` (built and tested), `subset` (part built, the rest named), `not built`.

| Item (gradient-stores.md section) | Status | Notes |
| :--- | :--- | :--- |
| Image container, header, section table (4) | done | CRC32C everywhere, payload alignment 64 hot and 4096 cold, reserved fields checked zero |
| Row group grid, directory, packed groups (5) | done | raw and zstd (level 3); readers also accept lz_four and snappy frames (no encoder path uses them) |
| Typed tables: rows, id and overflow id tables, key index, heads, enums, domains, sets, shards, tree (6, 9 to 13) | done | every typed field is parsed strictly from the cell and formatted back to the same text; non canonical text is refused at build |
| Hot store and cold store builders (7, 8) | done | built from derivatives-unified.csv: 48,961 entry rows, 30 domain rows, 53,722 set rows; 36.7 MB hot, 18.9 MB cold |
| Id to row, key, head, domain, pid and ordinal scans, sets, tree reads (9 to 13, 20) | done | |
| Formula and derivative text (10) | done | stored and returned as text; the hex and the segments are never interpreted (only the tag of cell 42) |
| Export to source bytes, oracle dump (22) | done | byte identical on the whole catalog; requires the canonical quote rule (flag) |
| Verification: sections, tables, pairing, source binding (18, 22) | done | deep verify of both images and the pair check of the whole catalog pass |
| Placement from a capability record (14) | subset | a pure function of the record (injected or probed through `cap_probe`) and the sizes; tested with injected records. No byte is ever copied to a device: this host has no GPU, no cache control and no zram/NVMe, so the CPU RAM and file fallbacks are the only executed path |
| Storage class probe (14.4) | subset | mountinfo parser and sysfs rotational read, tested with canned text; the live probe is exercised (class 0 to 4, no error) but its answer depends on the host (the development host is a KVM guest on a virtual disk) |
| Promotion, demotion, heat, sweep, compaction (15, 16) | done | exercised on the whole hot store (pack all, swap all, promote all, pair check); single writer, no concurrent reader protocol (the epoch field is the validation token for the engine) |
| Hot to device transfer through the unified memory controller (14.3) | not built | the controller is not part of this tree; the section bytes are position independent flat arrays |
| Jacobian shape and sparsity, partial formula reference, cost, tier hints (`GradBranchMeta`) (13, 25) | done | derived at build time from the cells by the rules of section 25 (lexer, parser, differentiation by the basic rules, cost count, central difference fallback); format version 2; committed catalog: 2,668 symbolic, 18 numeric_fallback, 46,275 not_applicable (prose); equal to an independent awk oracle on every row. Limits: the formula alphabet is small (the rows that are formulas in the catalog are the minority), an opaque function symbol has no cost, the sparsity of a numeric fallback row is structural dependence only, the probe points are fixed and the central difference bound is an estimate |
| Banks other than 0 from a real catalog (9) | subset | the overflow table is built and tested on a fixture with three bank 1 ids; the committed catalog has none |
| Incremental rebuild when the catalog changes (17, 26) | done | unchanged group frames are copied from the old images, the rest is built; byte identical to the full build (tested for a corrected cell, a removed set row, an appended row, a removed row, the same source); an insert or removal in the middle moves every later row, so every later group is rebuilt (layout property); the typed tables and the metadata are always derived from the whole new source; the row report is by id |
| Crash atomic save of one file or the hot and cold pair (27) | done | rollback journal, temporary file, CRC32C and FNV-1a 64, fsync, atomic rename, recovery; killed after each of the 13 steps (one file and the pair), power loss variant, concurrent reader tested. Not covered: a disk that lies about fsync, writers that bypass the journal (a second journaled writer is refused). Concurrent writers are otherwise not built |

## Known limits

* A cell is at most 8,192 bytes decoded, a row at most 65,535 raw bytes per cell (the cell word keeps 16 bits); the largest cell of the catalog is 5,654 bytes.
* The scanner requires LF line ends and no CR, no NUL and no cell with an embedded line end (the catalog has none).
* The tool allocates virtual buffers of 512 MB (source) and 768 MB (images) per command (anonymous pages, touched only as used); the library itself allocates nothing.
* `check_layout.sh` reports the tool entry point and the `tool` folder as warnings `VPIORPHAN` (the entry point is a program, not a module; the same warning exists for `platform/vdk/pipeline/transport_main.vtra`). No violation.
* The hot index of heads allows 65,535 distinct heads (the catalog has 1,283) and 255 pattern kinds (9).

## Test coverage

`tests/platform/vgr_gradient_store/run.sh`: 12 cases (274 checks of the first ten, then `store_meta_rows` 58 checks and `store_update_rebuild` 19 checks) and `check_files.sh` (128 checks: the metadata against the awk oracle on the small fixture, five update scenarios against the full build, the kill after every save step for one file and for the pair, power loss, a refused second writer, a concurrent reader). Of the first ten cases, `store_hostile_images` now expects version 3 as the newer version (shapes and counts, id and key lookups with oracle answers, bank 1 ids, formula text and tables content, export round trip and packing independence, source rejection with 21 hostile sources, hostile images (every bit flip of the first 900 bytes of both images, sampled flips of the rest, every short prefix, header and directory rules, overlap, backwards end offsets), migration and policy, placement and probe, number text and known answer hashes). `run_full.sh`: the 14 checks on the whole catalog (determinism, deep verify, pair check, source binding, export byte equality, 4.5 million cold cells and 1.36 million hot cells against the awk oracle, row counts, lookup, migration of every group) and the metadata of all 48,961 rows, 4,483 branches and the counts against `oracle/meta_dump.awk`, the update of one corrected cell against the full build and the recovery of a killed pair.
