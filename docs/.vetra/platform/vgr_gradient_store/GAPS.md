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
| Jacobian, cost class, tier hints (`GradBranchMeta`) (13) | not built | no source in the CSV; `meta_id` is stored as 0 |
| Banks other than 0 from a real catalog (9) | subset | the overflow table is built and tested on a fixture with three bank 1 ids; the committed catalog has none |
| Incremental rebuild when the catalog changes (17) | not built | the stores are rebuilt from the source; ids are stable, rows may move |
| Concurrent writers, crash atomic save to a file | not built | `build-both` writes the images to descriptors; atomic replace is the caller's (rename) |

## Known limits

* A cell is at most 8,192 bytes decoded, a row at most 65,535 raw bytes per cell (the cell word keeps 16 bits); the largest cell of the catalog is 5,654 bytes.
* The scanner requires LF line ends and no CR, no NUL and no cell with an embedded line end (the catalog has none).
* The tool allocates virtual buffers of 512 MB (source) and 768 MB (images) per command (anonymous pages, touched only as used); the library itself allocates nothing.
* `check_layout.sh` reports the tool entry point and the `tool` folder as warnings `VPIORPHAN` (the entry point is a program, not a module; the same warning exists for `platform/vdk/pipeline/transport_main.vtra`). No violation.
* The hot index of heads allows 65,535 distinct heads (the catalog has 1,283) and 255 pattern kinds (9).

## Test coverage

`tests/platform/vgr_gradient_store/run.sh`: 10 cases, 274 checks (shapes and counts, id and key lookups with oracle answers, bank 1 ids, formula text and tables content, export round trip and packing independence, source rejection with 21 hostile sources, hostile images (every bit flip of the first 900 bytes of both images, sampled flips of the rest, every short prefix, header and directory rules, overlap, backwards end offsets), migration and policy, placement and probe, number text and known answer hashes). `run_full.sh`: 14 checks on the whole catalog (determinism, deep verify, pair check, source binding, export byte equality, 4.5 million cold cells and 1.36 million hot cells against the awk oracle, row counts, lookup, migration of every group).
