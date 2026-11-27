# 10. Error registry file `err.vrg`: format, allocation, reader protocol and triggers

Owner: runtime library `platform/vre/registry/` (package `vre_registry`, import `$import: $vr::registry;`). The numeric registry of [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) Section 8 is kept as the binary `platform/vre/registry/err.vrg`. Only Vetra tools read it; the binary is the source of truth; `registry_tool dump` prints a text view on demand and `registry_tool doctable` generates the table of Section 8.16 of the conventions document. Language level of the tools: `$lang: 2`.

## 10.1 Codes and namespaces

A code is a **56-bit** error band `[namespace:24 | local:32]` embedded in a 64-bit word with MSB classifier byte `0x00` (`(0x00 << 56) | (namespace:u24 << 32) | local:u32`): Byte 7 (MSB) is fixed to `0x00`, Bytes 6..4 (`bits[55:32]`) are the **namespace** (`0..16777215`, `u24`), and Bytes 3..0 (`bits[31:0]`) are the **local** number (`u32`); the pair is unique.

| Namespace | Meaning |
| --: | :-- |
| `0` | the legacy global space: the bands of the master table (Section 8.2 of the conventions document); `E8380` is namespace `0`, local `8380` |
| `1` and up | the id of the owning module in the module table of the file (ids are dense from one, in the order of the sorted module paths) |

The local number is the legacy-compatible number: existing numbers keep their value. A constant that holds a negative status (`0 - n` or `-n` spelling) registers the absolute value; a negative value of at most 200 without an `ERR` part in its name is an OS errno mirror and is not a registry code (the OS bridge tables of `std/core` and `std/backend` map errno and HTTP status by registry code; they are not row fields).

Module of a constant: the nearest ancestor folder that holds `vpi.vtra` (path relative to the `vetra` folder); a file outside any package is its own module (path without `.vtra`).

## 10.2 Assignment rules

1. A constant keeps namespace `0` when its number lies in a non-reserved band of the master table and no other name already holds that number in namespace `0`. Modules that declare a band comment (`E<lo>..E<hi>`) over the number are served first, then the modules in path order.
2. Every other constant gets the namespace of its module. Moving a constant to its module namespace never changes its number.
3. A name is unique over the registry. The same name with the same number in two modules is one row of the first module; the same name with two numbers is a collision and stops the build (the later module renames with a module specific word).
4. Two names on one `(namespace, local)` pair is a collision and stops the build.
5. Value `0` is a success status and has no row. `*_BAND_FIRST` and `*_BAND_LAST` constants are range markers and have no row.
6. Scaffolding rows: one row of status reserved (`BAND_RESERVED_<start>`) at the start of every reserved band of the master table; they carry no owner module.

**Allocation procedure.** A new module registers a band before it uses numbers: (1) take a free block of the master table (Section 8.2) or, for a number space of its own, use its module namespace; (2) declare the band in a comment of its error file (`# band E<lo>..E<hi>`); (3) define the constants; (4) run `tools/build_registry.sh -w`, which extracts, assigns, writes `err.vrg` and refreshes the table of the conventions document; (5) run `tools/error_registry_check.sh`. A constant that is missing from the file, a number that differs from its row, a provisional or local wording in an error file, a stale document table and a file that fails verification all fail the check; the check is part of `lint_names.sh` and `check_layout.sh`.

## 10.3 File layout

All multi byte values are big endian. Offsets are in bytes. Within a row each word is filled MSB first, so a reader may load two, four, eight or sixteen bytes from the start of a row and find the hot fields at the top.

### Header (256 bytes)

| Offset | Size | Field |
| --: | --: | :-- |
| 0 | 8 | magic `56 52 47 45 52 52 1A 0A` |
| 8 | 4 | revision (`1`) |
| 12 | 4 | flags (bit `0`: seal signature present; `0` in this revision) |
| 16 | 4 | module count |
| 20 | 4 | band count |
| 24 | 4 | row count |
| 28 | 4 | name index count (equals the row count) |
| 32, 40, 48, 56 | 8 each | offsets of the module table (`256`), band table, row table, name index |
| 64, 72, 80, 88 | 8 each | offsets of the string pool, links array, schema table, seal signature (`0` when absent) |
| 96, 104, 112, 120 | 8 each | lengths of the string pool, links array, schema table, signature |
| 128 | 32 | `core_hash`: SHA-256 over header bytes `0..127` and the bytes from the module table up to the links array end |
| 160 | 32 | `full_hash`: SHA-256 over `core_hash`, the schema table and the string pool |
| 192 | 64 | reserved, zero |

File length is `pool offset + pool length + signature length`. Tables follow in this order: module table, band table, row table, name index, links array, schema table, string pool. The signature slot (flag bit `0`) is appended after the pool and signs `full_hash`.

### Module table (16 bytes per entry)

`id u32` (dense from one) | `path_ref u32` (pool offset of the path as a NUL terminated byte string) | `row_count u32` (rows owned by the module) | `spare u32`.

### Band table (32 bytes per entry, ascending by start, no overlap)

`start u64` | `end u64` (both are 56-bit codes under MSB classifier `0x00`: `[0x00:8 | namespace:24 | local:32]`) | `owner u16` (module id, `0` shared) | `status u16` (`0` assigned, `1` reserved) | `label_ref u32` (pool offset of a NUL terminated text) | `row_count u32` | `spare u32`. The master bands of namespace `0` come first; then one band `[ns<<32 | 1, ns<<32 | 0xFFFFFFFF]` (`ns <= 0xFFFFFF`) for every module namespace.

### Row (512 bits = 64 bytes), sorted by code

| Bytes | Bits (MSB first) | Fields |
| :-- | :-- | :-- |
| 0-1 | 4, 8, 4 | `trigger_targets`, `trigger_action`, `trigger_priority` |
| 2-3 | 3, 3, 2, 2, 2, 4 | `severity`, `default_action`, `retry_class`, `raising_ring`, `status`, `hot_flags` |
| 4-7 | 16, 8, 6, 2 | `owner_module`, `exit_status`, `category`, `cold_flags` |
| 8-15 | 64 | `code` (namespace and local) |
| 16-23 | 64 | `parent_code` (`0` none) |
| 24-27 | 24, 6, 2 | `links` (offset into the links array, count) and a second `cold_flags` |
| 28-31 | 16, 6, 10 | `band` (index into the band table), `diag_anchor_kind`, spare |
| 32-47 | 24 x 4, 16, 16 | `name_ref`, `message_ref`, `schema_ref`, `hint_ref` (pool offsets, `0` none), `redaction_mask`, `row_check` |
| 48-55 | 64 | `replaced_by` (code, `0` none) |
| 56-63 | 16 x 4 | `doc_id`, `doc_section`, `introduced_in`, `deprecated_in` |

Value tables: `trigger_targets` bits `8` pipeline, `4` vetragot, `2` vctrl, `1` spare. `severity` `0` note, `1` warning, `2` error, `3` fatal, `4` panic. `default_action` `0` propagate, `1` recover, `2` abort_routine, `3` abort_process, `4` retry, `5` ignore, `6` escalate. `retry_class` `0` none, `1` immediate, `2` backoff, `3` manual. `raising_ring` `0..3` (ring of the raiser; `3` is user code). `status` `0` assigned, `1` reserved, `2` deprecated, `3` removed. `hot_flags` bits `8` ring0_only, `4` user_visible, `2` seal_fatal, `1` translation_required. `category` is the top folder of the module (`1` platform, `2` std, `3` cli, `4` engines, `5` engine_controls, `6` non_std, `0` other). `exit_status`: `1` error, `64` usage, `70` fatal, `0` for reserved rows.

`row_check`: the sixteen bit words of the row (all `32`, including `row_check`) add up to `0xFFFF` modulo `65536`.

Fields that this revision leaves zero: `parent_code`, `links`, `message_ref`, `schema_ref`, `hint_ref`, `redaction_mask`, `replaced_by`, `doc_id`, `doc_section`, `deprecated_in`; `introduced_in` is `1`.

### Name index (16 bytes per entry, ascending)

`hash u64` (FNV one a over the ASCII name: offset `0xCBF29CE484222325`, prime `0x100000001B3`) | `row u32` | `spare u32`. Entries are ordered by `(hash, row)`.

### String pool

Byte `0` is a zero byte (reference `0` means none). Module paths and band labels are NUL terminated byte strings. Names use the six bit alphabet: `0` ends the name, `1` underscore, `2..27` `a..z`, `28..53` `A..Z`, `54..63` `0..9`; symbols are packed MSB first and the last byte is padded with zero bits (`AB` is `71 D0 00`). Messages and hints are VLZ compressed texts when a revision fills them (empty in revision one). The pool length is a multiple of `8`.

### Links array and schema table

The links array is a list of `u64` codes (related and cause codes) addressed by `links` of a row; it is empty in revision one. The schema table is a placeholder: a `u32` entry count (`0`) and a `u32` spare.

## 10.4 Reader protocol

1. `vrg_check_shape` (size, magic, revision, offsets) before any lookup; `vrg_verify` before the file is trusted (hashes, reserved header zero, tables, row checks, strictly ascending codes, bands ascending without overlap and holding their rows, owner modules, name decoding, name index order and hashes, links, schema table). Any failure is a status `VRG_E_*`; the failing index is `vrg_verify_at()`.
2. Lookup by code: binary search of the row table on the `u64` at row offset `8`. Lookup by name: FNV hash, binary search of the name index, then compare the decoded name.
3. Hot loads: `vrg_prefix_two` is the first word (`trigger_targets`, `trigger_action`, `trigger_priority`), `vrg_prefix_four` adds `severity` to `hot_flags`, `vrg_prefix_eight` adds `owner_module`, `exit_status`, `category`. Every other field is read with `vrg_row_get(image, row_offset, VRG_F_<FIELD>)`.
4. Text view: `registry_tool dump FILE` (`H` header, `M` modules, `N` bands, `R` rows; the lines repeat the build input). Table of the conventions document: `registry_tool doctable FILE`.

## 10.5 Trigger semantics

The controllers `__pipeline__`, `__vetragot__` and `__vctrl__` read the first two bytes of the row of an error when it is raised and react without decoding the rest of the row.

* `trigger_targets` selects who reacts: bit `8` `__pipeline__`, bit `4` `__vetragot__`, bit `2` `__vctrl__`. A controller whose bit is clear ignores the error.
* `trigger_action` is the reaction, `trigger_priority` (`0` lowest, `15` highest) orders reactions of several errors queued at one controller.

| Action id | Name | Reaction |
| --: | :-- | :-- |
| 0 | none | no reaction |
| 1 | log | record the error in the diagnostics sink |
| 2 | count | increment the counter of the code |
| 3 | notify_vctrl | tell `__vctrl__` about the error |
| 4 | abort_pipeline | stop the pipeline of the raiser |
| 5 | checkpoint | take a checkpoint and continue |
| 6 | quarantine_stage | isolate the failing node of the pipeline |
| 7 | degrade | switch to the degraded profile |
| 8 | retry_stage | run the failing node again (with the `retry_class`) |
| 9 | restart_stage | restart the failing node from its checkpoint |
| 10 | seal_lockdown | refuse further sealed operations (rows with `seal_fatal`) |
| 11 | snapshot_state | write a state snapshot for debugging |
| 12 | notify_vetragot | tell `__vetragot__` about the error |
| 13 | hold_pipeline | pause the pipeline until a controller resumes it |

Defaults written by the assignment: fatal rows (`severity` `3`) target pipeline and vetragot with `abort_pipeline`, priority `12`; seal and tamper rows target all three with `seal_lockdown`; rows with a retry name (timeout, busy, again, unavailable, retry, would block) target the pipeline with `retry_stage`, priority `4`; warnings target `__vctrl__` with `count`; every other error targets `__vctrl__` with `log`, priority `2`; reserved rows have all zero.

## 10.6 Tools

| Tool | Purpose |
| :-- | :-- |
| `tools/extract_errors.sh` | scans every `.vtra` file for error constants and band comments, reads the master band table; prints a tab separated seed (never committed) |
| `tools/assign_errors.awk` | namespaces, module ids, band table, scaffolding rows, field defaults |
| `tools/registry_tool.vtra` | `build`, `verify`, `dump`, `doctable`, `code`, `name` over `err.vrg` (written in `.vtra`) |
| `tools/build_registry.sh` | extract, assign, build, verify, optionally rewrite the table of the conventions document |
| `tools/error_registry_check.sh` | codes `SAMENAME`, `BANDOVERLAP`, `MISSING`, `UNPARSED`, `OUTBAND`, `LOCALCODE`, `VERIFY`, `TABLE`; run by `lint_names.sh` and `check_layout.sh` |

Tests: `tests/platform/vre/registry/` (round trip, lookups, hot field loads, field isolation, six bit names, corruption and truncation sweeps, row bytes against an awk oracle, extractor and checker cases on throwaway trees).
