# VBF DEBUG, PROFILE AND VENDOR SECTIONS

- **NOTE**: This file defines the sections that are **not** needed to generate correct code: the debug sections (`DBGL`, `DBGN`, `DBGS`, `SRCH`, all non-core and strippable without changing the core hash), the profile section `PROF` (core but `OPTIONAL`) and vendor sections. Status: **DESIGN**.
- **NOTE (principle)**: a sealed portable payload normally ships **without** debug sections: they are the main place where source structure, local names and file names could leak, and removing them is free (`vbf strip`, [`19-tooling-and-cli-commands.md`](19-tooling-and-cli-commands.md)). When they are kept, the lowering emits DWARF 5, CodeView or the target's equivalent from them ([`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Section 9.5).

## Table of Contents

1. [Rules Common to Debug Sections](#1-rules-common-to-debug-sections)
2. [DBGL: Line Table and SRCH: Source Identities](#2-dbgl-line-table-and-srch-source-identities)
3. [DBGN: Debug Names](#3-dbgn-debug-names)
4. [DBGS: Scopes and Variables](#4-dbgs-scopes-and-variables)
5. [PROF: Profile Hints](#5-prof-profile-hints)
6. [Vendor and Reserved Sections](#6-vendor-and-reserved-sections)
7. [Stripping](#7-stripping)
8. [Cross-Links](#8-cross-links)

---

# 1. Rules Common to Debug Sections

| Rule | Detail |
| :--- | :--- |
| non-core | kinds 32 and above; excluded from `core_hash`, included in `full_hash` ([`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md)) |
| flag | header flag `HAS_DEBUG` is set exactly when at least one non-core section is present |
| references | by function index, block index, instruction index (counting instructions of the block including the terminator) and value number; never by byte offset into `BODY` |
| semantics | debug sections never change the meaning of the code; a reader may ignore all of them |
| names | identifiers use the 6-bit name encoding of [`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) Section 3 in a pool **local to the section** (`DBGN`); text that is not an identifier (file names, doc text) uses **byte text pools**: `ULEB` byte count then UTF-8 bytes, no sorting, deduplicated by first use |
| no host data | no absolute path, user name, host name, timestamp or build directory; paths are logical names after `--remap-path-prefix` ([`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Section 9.5) |
| determinism | the same canonical-form rules as the core ([`9-canonical-form-and-determinism.md`](9-canonical-form-and-determinism.md)); tables sorted by their key |
| verifier | an invalid debug section is a `debug` check failure; a verifier may skip the check on request (it never affects safety) |

# 2. DBGL: Line Table and SRCH: Source Identities

## 2.1 `SRCH`

| Field | Encoding | Meaning |
| :--- | :--- | :--- |
| `count` | `ULEB` | number of source files |
| per file | text-pool string (logical name), `bytes(32)` SHA-256 of the file content | identity of a source file; the name is already remapped |

Files are sorted by logical name bytes; the hash lets a debugger verify that a local source file matches without storing the source.

## 2.2 `DBGL`

Per function with line data (sorted by function index): `function` `ULEB` index, `nrows` `ULEB`, rows:

| Field | Encoding | Meaning |
| :--- | :--- | :--- |
| `block` | `ULEB` | block index (rows are sorted by block then instruction) |
| `insn` | `ULEB` | instruction index in the block |
| `file_delta` | `SLEB` | change of file index from the previous row of the function (first row: absolute) |
| `line_delta` | `SLEB` | change of line |
| `col` | `ULEB` | column (0 unknown) |

Deltas keep the table small and deterministic, as the `.vmar` `LINES` section does ([`../vvm/2-bytecode-and-vmar-image-format.md`](../vvm/2-bytecode-and-vmar-image-format.md) Section 7.4).

## 2.3 Text pools

Documentation strings and any embedded source text (`$keep_docs`, source embedding) live in a `text` pool inside `DBGS`; they are never in the core.

# 3. DBGN: Debug Names

Payload: a 6-bit name pool (same layout as `NAMS`, including `count`, delimiters, MSB-first packing and minimal padding), then entries sorted by `(kind, owner, index)`:

| Field | Encoding | Meaning |
| :--- | :--- | :--- |
| `kind` | `u8` | 0 function, 1 global, 2 value, 3 block, 4 struct field, 5 type |
| `owner` | `ULEB` | function index for values and blocks; type index for fields; 0 otherwise |
| `index` | `ULEB` | function, global, value number, block index, field index or type index |
| `name` | `ULEB` | index into the section's own pool |

This is the **only** place where an internal function or a local variable has a name. Names obey the alphabet rules (a source local with a non-conforming name cannot occur in a conforming program).

# 4. DBGS: Scopes and Variables

| Part | Content |
| :--- | :--- |
| scopes | per function a tree: scope id, parent, first and last instruction (block, index), inlined-from function and call site |
| variables | scope, name index (from `DBGN`), type index, location as a value number (`dbg.value`) with an optional range of instructions in which the value is live |
| inline frames | for an inlined call, the original function and line (so debuggers show the source frames) |
| coroutine frames | for `$micro_routine` state structs, the synthesized `$micro_frame` type reference ([`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Section 9.5) |
| text pool | documentation and source text |

`dbg.value` and `dbg.declare` of VIR are represented here and removed from bodies, so debug presence cannot alter the instruction stream or the core hash. The exact byte layout of `DBGS` is **PENDING CONVENTION (R8-VBF-18)**; it must be settled with the debug engine's DWARF mapping ([`../../engines/debug-engine.md`](../../engines/debug-engine.md)) before a producer is built; the table above fixes only the content.

# 5. PROF: Profile Hints

| Property | Rule |
| :--- | :--- |
| kind | 12, **core** (profile counters change the generated code, so they are in the core hash), flagged `OPTIONAL` |
| source | `.vprof` counters from a profiled run (PGO, [`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Section 4.10) |
| content | per function: entry count; per block: execution count; per `brif`/`switch` edge: taken count; all `ULEB`, saturating at `2^63` |
| use | block layout, inlining, hot/cold splitting at lowering |
| semantics | hints only; a lowering that ignores them is correct |
| determinism | counters are part of the input; two lowerings with the same module (hence the same counters) are identical |

A module whose profile must **not** affect cross-machine identity is shipped without `PROF`.

# 6. Vendor and Reserved Sections

| Kind range | Rule |
| :--- | :--- |
| 48 to 63 | reserved for DCVBF ([`2-relation-to-vir-vmar-and-conversions.md`](2-relation-to-vir-vmar-and-conversions.md) Section 10) |
| 13 to 31, 36 to 47 | reserved for later minors; an unknown kind here is skipped only if `OPTIONAL` is set, otherwise the module is refused |
| 64 to 32767 | reserved; skipped only if `OPTIONAL` |
| 32768 to 65535 | vendor sections: always `OPTIONAL`; the first bytes of the payload are a vendor identifier name in the 6-bit encoding (length-prefixed), then vendor content; unknown vendors are skipped |

Every section, known or not, contributes its leaf hash to the core hash (kinds below 32) or the full hash (32 and above), so skipping never changes what a signature covers ([`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md)).

# 7. Stripping

`strip` removes all kinds 32 and above (and optionally `PROF` and vendor sections): header flag `HAS_DEBUG` cleared, section table rewritten, `full_hash` recomputed; **`core_hash` unchanged** when only non-core sections are removed. Removing `PROF` changes `core_hash` and is therefore a different module for seal purposes.

# 8. Cross-Links

[`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) · [`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) · [`9-canonical-form-and-determinism.md`](9-canonical-form-and-determinism.md) · [`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md) · [`../vvm/11-debugging-profiling-and-checkpoint-interfaces.md`](../vvm/11-debugging-profiling-and-checkpoint-interfaces.md) · [`../../engines/debug-engine.md`](../../engines/debug-engine.md)
