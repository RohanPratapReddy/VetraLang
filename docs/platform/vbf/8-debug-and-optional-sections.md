# VBF DEBUG, PROFILE AND VENDOR SECTIONS

- **NOTE**: This file defines the sections that are **not** needed to generate correct code: the debug sections (`DBGL`, `DBGS`, `SRCH`, all non-core and strippable without changing the core hash), the profile section `PROF` (core but `OPTIONAL`) and vendor sections. Status: **DESIGN**. Normative source of this version: `.dmp/.oth/round4/vbf-v2-format-contract.md` Sections 1.4, 1.7 and 4.
- **NOTE (principle)**: a sealed portable payload normally ships **without** debug sections: they are the main place where source structure and file names could leak, and removing them is free (`vbf strip`, [`19-tooling-and-cli-commands.md`](19-tooling-and-cli-commands.md)). When they are kept, the lowering emits DWARF 5, CodeView or the target's equivalent from them ([`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Section 9.5).
- **NOTE (no names)**: plain VBF stores **no names at all**, so there is **no debug name section**: the section `DBGN` (kind 33) of the first draft is retired. Every name (function, global, local, field, type, file) is a DCVBF fact: it lives once, keyed by uid, in the recovery name table ([`../dcvbf/6-recovery-payload-sections.md`](../dcvbf/6-recovery-payload-sections.md)). The debug sections below refer to code by **uid, block index, instruction index and value number** only.

## Table of Contents

1. [Rules Common to Debug Sections](#1-rules-common-to-debug-sections)
2. [DBGL: Line Table and SRCH: Source Identities](#2-dbgl-line-table-and-srch-source-identities)
3. [DBGN: Retired (Names Are DCVBF Only)](#3-dbgn-retired-names-are-dcvbf-only)
4. [DBGS: Scopes and Variables](#4-dbgs-scopes-and-variables)
5. [PROF: Profile Hints](#5-prof-profile-hints)
6. [Vendor and Reserved Sections](#6-vendor-and-reserved-sections)
7. [Stripping](#7-stripping)
8. [GRAD(42) and SEMH(43): Analytical Signatures and DAG Hooks](#8-grad42-and-semh43-analytical-signatures-and-dag-hooks)
9. [Cross-Links](#9-cross-links)

---

# 1. Rules Common to Debug Sections

| Rule | Detail |
| :--- | :--- |
| non-core | kinds 32 and above; excluded from `core_hash`, included in `full_hash` ([`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md)) |
| flag | header flag `HAS_DEBUG` is set exactly when at least one non-core section is present |
| references | by **function entity uid** (the uid of a local `FUNC` row of `ENTY`), block index, instruction index (counting instructions of the block including the terminator) and value number; never by byte offset into `FLOW` |
| semantics | debug sections never change the meaning of the code; a reader may ignore all of them |
| names | **none**: plain VBF has no name pool and no debug name section; a variable, scope or function is identified by uid, value number or block index. Text that is not an identifier (logical file names, documentation text) uses **byte text pools**: `ULEB` byte count then UTF-8 bytes, no sorting, deduplicated by first use. Whoever needs names uses DCVBF ([`../dcvbf/1-overview-and-goals.md`](../dcvbf/1-overview-and-goals.md)) |
| no host data | no absolute path, user name, host name, timestamp or build directory; paths are logical names after `--remap-path-prefix` ([`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Section 9.5) |
| determinism | the same canonical-form rules as the core ([`9-canonical-form-and-determinism.md`](9-canonical-form-and-determinism.md)); tables sorted by their key (Section 4 of the contract: sorted arrays, delta coded keys) |
| verifier | an invalid debug section is a `debug` check failure (check 17: `DBGL` keyed by function uid; a module that contains kind 33 is refused); a verifier may skip the check on request (it never affects safety) |

# 2. DBGL: Line Table and SRCH: Source Identities

## 2.1 `SRCH`

| Field | Encoding | Meaning |
| :--- | :--- | :--- |
| `count` | `ULEB` | number of source files |
| per file | text-pool string (logical name), `bytes(32)` SHA-256 of the file content | identity of a source file; the name is already remapped |

Files are sorted by logical name bytes; the hash lets a debugger verify that a local source file matches without storing the source. The logical file name is the only name-like text a debug section may hold; it is a path, not an identifier of the code.

## 2.2 `DBGL`

Per function with line data, **sorted by function entity uid** and delta coded (`uid - previous - 1`, the first absolute): `function` `ULEB` (the uid delta), `nrows` `ULEB`, rows:

| Field | Encoding | Meaning |
| :--- | :--- | :--- |
| `block` | `ULEB` | block index in layout order (rows are sorted by block then instruction) |
| `insn` | `ULEB` | instruction index in the block |
| `file_delta` | `SLEB` | change of file index from the previous row of the function (first row: absolute) |
| `line_delta` | `SLEB` | change of line |
| `col` | `ULEB` | column (0 unknown) |

Block and instruction indices refer to the layout of the v2 `FLOW` body of that function. Deltas keep the table small and deterministic, as the `.vmar` `LINES` section does ([`../vvm/2-bytecode-and-vmar-image-format.md`](../vvm/2-bytecode-and-vmar-image-format.md) Section 7.4).

## 2.3 Text pools

Documentation strings and any embedded source text (`$keep_docs`, source embedding) live in a `text` pool inside `DBGS`; they are never in the core.

# 3. DBGN: Retired (Names Are DCVBF Only)

| Item | Rule |
| :--- | :--- |
| kind 33 | retired; a module that contains it is refused (check 17) |
| why | plain VBF is nameless by decision: an internal function or a local variable has **no name anywhere** in a plain module ([`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) Section 13) |
| where the names went | the DCVBF name table `RNAM` (kind 52), keyed by uid, with the strings in the text stream `RTX1` (kind 58); roles 0 to 5 of `RNAM` (function, global, value, block label, field, type) cover what `DBGN` kinds 0 to 5 held |
| debugger | a debugger that wants variable names reads them from a DCVBF module (the holder of the tier 1 key); a plain module shows uids and value numbers |

# 4. DBGS: Scopes and Variables

| Part | Content |
| :--- | :--- |
| scopes | per function (by uid) a tree: scope id, parent, first and last instruction (block, index), inlined-from function (uid) and call site |
| variables | scope, type index, location as a value number (`dbg.value`) with an optional range of instructions in which the value is live; **no name** (the variable is identified by its value number, whose name is a DCVBF fact) |
| inline frames | for an inlined call, the original function (uid) and line (so debuggers show the source frames) |
| coroutine frames | for `$micro_routine` state structs, the synthesized `$micro_frame` type reference ([`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Section 9.5) |
| text pool | documentation and source text |

`dbg.value` and `dbg.declare` of VIR are represented here and removed from bodies, so debug presence cannot alter the instruction stream or the core hash. The exact byte layout of `DBGS` is **PENDING CONVENTION (R14-VBF2-11, was R8-VBF-18)**; it must be settled with the debug engine's DWARF mapping ([`../../engines/debug-engine.md`](../../engines/debug-engine.md)) before a producer is built; the table above fixes only the content (no names inside).

# 5. PROF: Profile Hints

| Property | Rule |
| :--- | :--- |
| kind | 12, **core** (profile counters change the generated code, so they are in the core hash), flagged `OPTIONAL` |
| source | `.vprof` counters from a profiled run (PGO, [`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Section 4.10) |
| content | per function (sorted by function uid, delta coded): entry count; per block: execution count; per `brif`/`brcmp`/`switch` edge: taken count; all `ULEB`, saturating at `2^63` |
| cold hints | the **cold block hints** live here: a block whose count is zero, or an explicit cold list, is cold. The `COLD` block flag of the first draft no longer exists in `FLOW` (there is no block header), and the optional feature `HINT_COLD_SPLIT` is retired |
| use | block layout, inlining, hot/cold splitting at lowering |
| semantics | hints only; a lowering that ignores them is correct |
| determinism | counters are part of the input; two lowerings with the same module (hence the same counters) are identical |

A module whose profile must **not** affect cross-machine identity is shipped without `PROF`. The remaining layout of `PROF` is as before apart from the keying by function uid.

# 6. Vendor and Reserved Sections

| Kind range | Rule |
| :--- | :--- |
| 48 to 63 | reserved for DCVBF: 48 `DCVM` to 57 `RRES` as before, **58 `RTX1` and 59 `RTX2` new**, 60 to 63 reserved ([`2-relation-to-vir-vmar-and-conversions.md`](2-relation-to-vir-vmar-and-conversions.md) Section 10) |
| 13 to 31, 36 to 47 | reserved for later minors; an unknown kind here is skipped only if `OPTIONAL` is set, otherwise the module is refused |
| 64 to 32767 | reserved; skipped only if `OPTIONAL` |
| 32768 to 65535 | vendor sections: always `OPTIONAL`; the first 4 bytes of the payload are a **`u32` vendor id** (little-endian; registry **PENDING CONVENTION R14-VBF2-12**, was R8-VBF-21) instead of a vendor name, then vendor content; unknown vendors are skipped |

Every section, known or not, contributes its leaf hash to the core hash (kinds below 32) or the full hash (32 and above), so skipping never changes what a signature covers ([`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md)).

# 7. Stripping

`strip` removes all kinds 32 and above (and optionally `PROF` and vendor sections): header flag `HAS_DEBUG` cleared, the variable-length section table rewritten (offsets are implicit, so only the sizes of the remaining entries and `file_size` change), `full_hash` recomputed; **`core_hash` unchanged** when only non-core sections are removed. Removing `PROF` changes `core_hash` and is therefore a different module for seal purposes. Stripping never removes a name, because a plain module holds none; removing the DCVBF sections (kinds 48 to 63) is the separate strip-recovery operation ([`../dcvbf/9-strip-recovery-and-downgrade-resistance.md`](../dcvbf/9-strip-recovery-and-downgrade-resistance.md)).

# 8. GRAD(42) and SEMH(43): Analytical Signatures and DAG Hooks

In addition to `DBGL`, `DBGS`, `SRCH`, and `PROF`, the `adv-math-calc` analytical pipeline attaches non-core, `OPTIONAL` sections `GRAD` (kind `42`) and `SEMH` (kind `43`) ([`29-float-math-number-theory-and-complex-operations.md`](29-float-math-number-theory-and-complex-operations.md) Section 11) and links them to core `GRPH` (kind `8`) / `INOD` (kind `16`) and non-core `ELNK` (kind `41`) DAG structures:

| Construct / Source | 64-Bit Word & Section Hook | Analytical & DAG Payload |
| :--- | :--- | :--- |
| `$fn`, `$cls`/`$struct`, `$trait`/`$enum` | `0x84` Dynamic Modules & Containers word -> `SEMH(43)` | `canonical_dataflow` (`h7`/`h3`/`h1`) semantic hash, domain/codomain `D_32` (`0x21`) type signatures, differentiability class |
| `$piecewise` | `0x84` container word -> `SEMH(43)` + `GRAD(42)` | Piecewise breakpoints (ordered, non-overlapping), per-region `D_32` domain/codomain, and boundary differentiability |
| `$pl` / `$ppl`, `$stmac` | `0x84` container word -> `GRPH(8)` / `INOD(16)` / `ELNK(41)` + `SEMH(43)` | Pipeline and state-machine UVCF DAGs (`INOD`/`ELNK` arrays) with `0x01` Fast-Ctrl (`__pipeline__`/`__vetragot__`/`__vctrl__`) wave/task hooks |
| `$tensor` / `$poly` | `0x84` container word -> `GRAD(42)` + `SEMH(43)` | Calculus (gradients, integrals, limits, residues, ODE/PDE), transforms, discrete/logic/proofs, and math/series DAGs |
| Comments / Docstrings / Trivia | `0x81` MSB Classifier (DCVBF) | Plain VBF remains nameless (`DBGN` retired); DCVBF trivia/docstrings use `0x81` words and `RTRV`/`RTX1`/`RTX2` |

Large homogeneous `INOD`/`ELNK`/`GRAD`/`SEMH` DAG arrays and `0x81` streams use **UVCF** ([`../../conventions/unified-value-container-format.md`](../../conventions/unified-value-container-format.md)) 8-byte header factoring (`[Count:32 | Value:32]` + `K*N` payload, `Domain 26` subtype `3` `N=64` for 64-bit word streams), supporting `compressed=1` (`[codec:16][raw_length:64][frame]`, `1024×` cap), `encrypted=1`, and `sealed=1`. Stripping `GRAD(42)`, `SEMH(43)`, `ELNK(41)`, and `DBGL`/`DBGS`/`SRCH` leaves `core_hash` unchanged.

# 9. Cross-Links

[`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) · [`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) · [`9-canonical-form-and-determinism.md`](9-canonical-form-and-determinism.md) · [`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md) · [`../vvm/11-debugging-profiling-and-checkpoint-interfaces.md`](../vvm/11-debugging-profiling-and-checkpoint-interfaces.md) · [`../../engines/debug-engine.md`](../../engines/debug-engine.md)
