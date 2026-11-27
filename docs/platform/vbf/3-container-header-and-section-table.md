# VBF CONTAINER: MAGIC, HEADER, SECTION TABLE, SECTION KINDS AND LENGTH ENCODINGS

- **NOTE**: This file defines the outer layer of a `.vbf` file (format version **2.0**): the magic, the format version fields, the 96-byte header, the variable-length section table, the compression methods, the section kinds, the integer and length encodings (LEB128), the feature bits and the global limits. The content of the sections is in files 4 to 8. Status: **DESIGN** (no VBF module exists in the wild, so version 2 replaces the first draft outright, [`12-versioning-and-compatibility.md`](12-versioning-and-compatibility.md) Section 7).
- **NOTE (rules)**: all fixed-width fields are **little-endian**; every variable-length integer is **canonical LEB128**; every reserved field must be zero and a verifier rejects a non-zero reserved field so that a later revision can assign it unambiguously (the rule the `.vmar` header already follows, [`../vvm/2-bytecode-and-vmar-image-format.md`](../vvm/2-bytecode-and-vmar-image-format.md) Section 2).
- **NOTE (labels)**: **COMPUTED** is a byte string produced by a private script that implements this specification; **MEASURED** is a number produced by the prototype toolchain on real data (the real `convert.vtra` module, [`18-worked-example.md`](18-worked-example.md) Section 8); the earlier label ESTIMATE no longer applies, because the prototype confirmed the sizes of this file. Normative source of this version: `.dmp/.oth/round4/vbf-v2-format-contract.md` Section 1.
- **NOTE (no names)**: plain VBF stores **no names at all** (no name pool, no module name, no export or import names); everything is identified by ids that are **assigned** by a canonical traversal ([`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) Sections 3 and 7).
- **NOTE (worked bytes)**: a complete header and table with computed values are in Section 2.1 and in [`18-worked-example.md`](18-worked-example.md).

## Table of Contents

1. [File Model](#1-file-model)
2. [The Header (96 Bytes)](#2-the-header-96-bytes)
3. [The Section Table](#3-the-section-table)
4. [Integer and Length Encodings](#4-integer-and-length-encodings)
5. [Section Kinds](#5-section-kinds)
6. [Alignment and Padding](#6-alignment-and-padding)
7. [Header Flags and Feature Bits](#7-header-flags-and-feature-bits)
8. [Global Limits](#8-global-limits)
9. [Reading Algorithm](#9-reading-algorithm)
10. [Unified 64-Bit Word Framing & UVCF Section Payloads](#10-unified-64-bit-word-framing--uvcf-section-payloads)
11. [Cross-Links](#11-cross-links)

---

# 1. File Model

One `.vbf` file holds exactly one **module**. Layout in file order:

```text
offset 0      header                 96 bytes, fixed
offset 96     section table          section_count entries, variable length (table_length bytes)
offset 96 + table_length
              section payloads       back to back, in table order, no padding
end of file   = end of the last payload  (file_size)
```

| Property | Rule |
| :--- | :--- |
| endianness | little-endian for fixed-width fields; byte streams inside payloads are defined by their own grammar |
| self-describing | a reader needs nothing but the file (and, to resolve imports, the modules named by `IMPI`) |
| no trailing data | `file_size` equals the file length; bytes after the last payload are an error |
| no padding | payload `i + 1` starts exactly where payload `i` ends (Section 6) |
| no stored offsets | a payload offset is **computed** from the table; a gap or an overlap cannot be written (Section 3) |
| single pass | the table precedes the payloads, so a reader can verify layout before touching any payload |

## 1.1 Version, magic and retired ids

| Item | Value |
| :--- | :--- |
| magic | `89 56 42 46 0D 0A 1A 0A` (unchanged from the first draft; the `major` field separates the versions) |
| `major` | `2` |
| `minor` | `1` (2.1; a canonical module using no new bit is valid 2.0); a reader accepts any minor of its major ([`12-versioning-and-compatibility.md`](12-versioning-and-compatibility.md) Section 2) |
| DCVBF version | `dcv_major 2`, `dcv_minor 0` (inside `DCVM`); DCVBF v2 requires VBF v2 ([`../dcvbf/2-relation-to-vbf-and-extension-mechanism.md`](../dcvbf/2-relation-to-vbf-and-extension-mechanism.md)) |
| retired section kinds | the first-draft kinds `NAMS` (2), `IMPT` (6), `GLOB` (8), `FUNC` (9), `BODY` (10) and `DBGN` (33) are retired; the numbers 2, 6, 8 and 10 are reused by version 2 with a new meaning (Section 5); this cannot be confused because the `major` field is checked first |

# 2. The Header (96 Bytes)

| Offset | Size | Field | Encoding | Rule |
| --: | --: | :--- | :--- | :--- |
| 0 | 8 | `magic` | bytes | `89 56 42 46 0D 0A 1A 0A` (`0x89`, `VBF`, CR, LF, Ctrl-Z, LF). The high bit detects 7-bit stripping, CR LF and LF detect newline translation, Ctrl-Z stops DOS `type`; distinct from the `.vmar` magic (`VMAR`) |
| 8 | 2 | `major` | `u16` | `2`; `0`, `1` and values above `2` are refused |
| 10 | 2 | `minor` | `u16` | `0`; a reader accepts any minor of its major (Section 7, [`12-versioning-and-compatibility.md`](12-versioning-and-compatibility.md)) |
| 12 | 2 | `header_size` | `u16` | `96`; a version 2.0 reader requires exactly `96` (a later minor may enlarge it in steps of 16) |
| 14 | 2 | `flags` | `u16` | Section 7.1; undefined bits must be zero |
| 16 | 4 | `required_features` | `u32` | bit set of features the reader must understand; an unknown bit means refuse (Section 7.2) |
| 20 | 4 | `optional_features` | `u32` | bit set of features a reader may ignore; unknown bits are ignored (all bits are reserved and zero in 2.0) |
| 24 | 4 | `file_size` | `u32` | equals the file length; at most `2^32 - 1` |
| 28 | 2 | `section_count` | `u16` | at most `64` |
| 30 | 2 | reserved | `u16` | zero |
| 32 | 32 | `core_hash` | bytes | SHA-256 over the core content ([`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md) Section 2) |
| 64 | 32 | `full_hash` | bytes | SHA-256 over header fields, core hash and debug content (same file) |

Total `96` bytes (a multiple of 16). Against the first draft (112 bytes): `header_size` and `flags` shrink to `u16`, `file_size` to `u32`, and the 8 reserved bytes are dropped, which saves 16 bytes per file.

Properties:

1. `core_hash` and `full_hash` are **not** hashes of the header bytes; they are computed from logical content so that moving a payload (for example after compression changes) does not change identity ([`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md)). The `core_hash` includes the **import closure** (the `core_hash` of every imported module, through the `IMPI` leaf), so a module has no file name or module name in its identity.
2. `header_size` is explicit so a later minor version may enlarge the header only if `header_size` grows in steps of 16 and the new bytes are covered by an optional feature; a version 2.0 reader requires exactly `96`.
3. There is no entry-point field: the entry function (if any) is given in `META` as a uid plus one ([`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) Section 2).
4. There is **no signature field and no signature section**. The seal layer signs the core hash externally ([`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md) Section 4). This differs deliberately from the `.vmar` `SIG` section, which is rejected by the implemented VVM.

## 2.1 Worked header (COMPUTED)

The module `demo_sum` (library, no feature, five sections, 156 bytes in total; full file in [`18-worked-example.md`](18-worked-example.md)) has this 96-byte header; the first 32 bytes are fixed fields and the two hashes follow:

| Offset | Bytes (hex) | Field | Value |
| --: | :--- | :--- | :--- |
| 0 | `89 56 42 46 0d 0a 1a 0a` | `magic` | |
| 8 | `02 00` | `major` | 2 |
| 10 | `00 00` | `minor` | 0 |
| 12 | `60 00` | `header_size` | 96 |
| 14 | `02 00` | `flags` | `LIBRARY` (bit 1) |
| 16 | `00 00 00 00` | `required_features` | none |
| 20 | `00 00 00 00` | `optional_features` | none |
| 24 | `9c 00 00 00` | `file_size` | 156 |
| 28 | `05 00` | `section_count` | 5 |
| 30 | `00 00` | reserved | |
| 32 | `fe299cd4fc32ee46594931a2c0535b509cffd9b0b605ebafc91c972af04068c3` | `core_hash` | |
| 64 | `c1e03789c134cd7ae26b82292e5e237e8173e3208cde2bcbf9d66e2d30d5b5d4` | `full_hash` | |

# 3. The Section Table

The table starts at offset `96` and holds `section_count` entries in strictly ascending `kind` order; the payloads follow back to back in table order. An entry is **variable length**:

| Field | Encoding | Rule |
| :--- | :--- | :--- |
| `kind` | `ULEB` | Section 5; strictly ascending along the table; at most `65535` |
| `flags` | `u8` | bit 0 `OPTIONAL`; bits 1 to 3 `comp` (compression method, Section 3.1); bits 4 to 7 zero |
| `stored_size` | `ULEB` | bytes the payload occupies in the file |
| `raw_size` | `ULEB` | **present only when `comp` is not 0**: bytes after decompression; when `comp` is 0 it equals `stored_size` and is not written |

There is **no `offset` field**. The offset of payload `i` is `96 + table_length + sum(stored_size of entries 0 .. i-1)`, where `table_length` is the number of bytes of the whole table. For `convert.vtra` the table is 19 bytes instead of 96 (MEASURED).

Rules (checked by the `container` check, [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) Section 3):

| Rule | Failure family |
| :--- | :--- |
| `kind` strictly ascending (so each kind occurs at most once) | order |
| `96 + table_length + sum(stored_size) == file_size` (no overflow; the last payload ends at `file_size`) | table arithmetic (`V1.14`), file size |
| `comp` zero means `raw_size` is absent; non-zero requires the matching required feature bit (`ZSTD` or `VLZ`, Section 7.2) | compression |
| `raw_size` of any section within the global limits of Section 8 | limit |
| `OPTIONAL` only on kinds a reader may skip (Section 5) | flags |
| a required section is present (Section 5) | missing section |
| the module contains no section with `raw_size` 0 (empty sections are omitted in canonical form) | canonical |

`OPTIONAL` means: a reader that does not understand the `kind` may skip the payload. It is included in the leaf hash of the section ([`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md) Section 2.1), so skipping does not change the hash a signature covers; the compression bits are **not** part of the leaf hash.

Examples of entries (COMPUTED): `META`, 7 bytes, uncompressed: `01 00 07`. `FLOW`, uncompressed, 1408 bytes: `0A 00 80 0B` (`1408` is `80 0B` as `ULEB`). `FLOW` compressed with VLZ (method 2, so `flags = 2 << 1 = 0x04`), 808 bytes stored and 1408 raw (MEASURED by the prototype): `0A 04 A8 06 80 0B`. The complete `demo_sum` table (15 bytes, five entries, nothing compressed): `01 00 07 | 03 00 07 | 06 00 03 | 07 00 03 | 0a 00 19`.

## 3.1 Compression methods

| `comp` | Method | Required feature | Rule |
| :-: | :--- | :--- | :--- |
| 0 | none | none | |
| 1 | zstd (RFC 8878 frame, no dictionary, content size present, checksum off) | `ZSTD` | as in the first draft |
| **2** | **VLZ** (an LZMA-style codec with a normative reference encoder, [`11-compression-and-size-analysis.md`](11-compression-and-size-analysis.md)), `dict_id` 0 only for plain VBF sections | `VLZ` | one stream per section |
| 3 to 7 | reserved | | refused |

A producer compresses a section only when the stored size is smaller than the raw size (the VLZ stream has a 3-byte minimum header, so very small sections stay raw: the 25-byte `FLOW` of `demo_sum` does not shrink). Hashes use the raw payload (the identity rule is unchanged). The ratio cap of Section 8 applies to every compressed section. For `convert.vtra`, `FLOW` compressed with VLZ is 808 bytes stored and the file 1127 bytes (MEASURED by the prototype toolchain).

# 4. Integer and Length Encodings

| Encoding | Definition | Used for |
| :--- | :--- | :--- |
| `u8`, `u16`, `u32`, `u64` | fixed width, little-endian | header, section table `flags` |
| `ULEB` | unsigned LEB128: 7 bits per byte, low group first, bit 7 set on all but the last byte | counts, ids, uids, sizes, distances, indices, flags, unsigned immediates, section kinds and sizes |
| `SLEB` | signed LEB128: as ULEB; sign bit is bit 6 of the last byte | signed immediates, switch case values |
| `bytes(n)` | `n` raw bytes | hash fields, identities, float bit patterns, raw constants |
| `zz(d)` | zigzag: `2d` for `d >= 0`, `-2d - 1` for `d < 0` (`0, -1, 1, -2, 2` map to `0, 1, 2, 3, 4`) | signed edge distances, written as a `ULEB` ([`5-function-bodies-ssa-and-control-flow.md`](5-function-bodies-ssa-and-control-flow.md)) |
| `vec[T]` | `ULEB` count then `count` items | tables |

There is **no `name` or `path` encoding** in plain VBF: the 6-bit name packing of the first draft is retired. The validated symbol set of identifiers now exists only in DCVBF ([`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) Section 3).

## 4.1 Canonical LEB128

| Rule | Detail |
| :--- | :--- |
| minimal length | the encoding of a value uses the fewest bytes; a final byte of `0x00` after a continuation byte (ULEB), or a final byte that only repeats the sign (SLEB), is non-canonical and rejected |
| maximum length | 5 bytes for a `u32`-ranged field, 10 bytes for a 64-bit field (a uid at or above `2^32`, [`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) Section 7.1); longer is rejected |
| range | the decoded value must fit the field's range stated in the table that uses it |
| unused bits | in the last byte of a maximum-length encoding the bits above the field width must be zero (ULEB) or a sign extension (SLEB) |

Examples (unsigned): `0` is `00`; `127` is `7F`; `128` is `80 01`; `300` is `AC 02`; `808` is `A8 06`; `1408` is `80 0B`. Signed: `-1` is `7F`; `63` is `3F`; `64` is `C0 00`; `-64` is `40`; `-65` is `BF 7F`.

The minimality rule is what makes the byte encoding of a logical module unique, a precondition of the hash identity (G5 in [`1-overview-and-goals.md`](1-overview-and-goals.md)).

## 4.2 Counts and lengths

Every `vec` count is checked against the remaining bytes of the section before allocation (a count that cannot fit is rejected before any memory is reserved) and against the limit of Section 8 ([`21-security-considerations.md`](21-security-considerations.md) Section 3).

# 5. Section Kinds

Kinds below `32` are **core** (they determine generated code); kinds `32` and above are **non-core** (strippable without changing the core hash).

| Kind | Name | Content | Core | Required | Defined in |
| :-: | :--- | :--- | :-: | :-: | :--- |
| 1 | `META` | version, build facts, entry uid (no name) | yes | yes | [`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) Section 2 |
| 2 | `IMPI` | import identity table: the imported modules and the used exports | yes | when the module imports or folds anything | same, Section 8 |
| 3 | `TYPS` | type table | yes | when any type is used | same, Section 4 |
| 4 | `CNST` | constant pool | yes | no | same, Section 5 |
| 5 | `DATA` | data blobs (read-only and initialized) | yes | no | same, Section 6 |
| 6 | `ENTY` | entity table: imports, functions, globals, variant sets | yes | when the module has any entity | same, Section 9 |
| 7 | `EXPT` | export runs (local uids) | yes | no | same, Section 10 |
| 8 | `GRPH` | state-machine and pipeline rows | yes | no | same, Section 11 |
| 9 | reserved core | was `FUNC`; never reused in 2.x without a new feature | yes | no | |
| 10 | `FLOW` | the flow table: one body per function entity | yes | when `ENTY` has a function with a body | [`5-function-bodies-ssa-and-control-flow.md`](5-function-bodies-ssa-and-control-flow.md) |
| 11 | `TREQ` | target predicates and variant sets (registry numbers instead of names) | yes | when variants exist | [`7-target-independence-and-layout.md`](7-target-independence-and-layout.md) Section 6 |
| 12 | `PROF` | profile-guided hints, including cold block hints | yes | no (OPTIONAL) | [`8-debug-and-optional-sections.md`](8-debug-and-optional-sections.md) Section 5 |
| 13 | `DIDX` | declaration index (append-only log in stream form, state table in canonical form) | yes | stream form | [`25-streaming-merge-and-async-pipeline.md`](25-streaming-merge-and-async-pipeline.md) Section 2 |
| 14 | `FREC` | function record chunk (stream form; folded into `FLOW` in canonical form) | yes | stream form | [`24-replacing-the-syntax-tree.md`](24-replacing-the-syntax-tree.md) Section 4 |
| 15 | `INST` | generic instantiation table | yes | with `GENI` | same |
| 16 | `INOD` | inode section: one fixed-size record per entity (tree links, direct and indirect edge slots) | yes | with `INOD` feature use | [`26-inode-linked-structure.md`](26-inode-linked-structure.md) |
| 17 | `PGLM` | polyglot manifest: languages, tool pins, blocks (add-only, revision 2.4) | yes | with `POLY` | [`32-polyglot-sections-and-foreign-lowering.md`](32-polyglot-sections-and-foreign-lowering.md) Section 3 |
| 18 | `FTYP` | foreign type descriptors keyed by `TYPS` id | yes | with `POLY` when foreign types exist | same, Section 4 |
| 19 | `FRIT` | foreign runtime import table | yes | when a runtime-support import is used | same, Section 5 |
| 20 | `FPAY` | sealed foreign payloads | yes | when a block has a residual payload | same, Section 6 |
| 21 to 30 | reserved core | assigned by later minors; unknown kind in this range without `OPTIONAL` is a refusal | yes | no | [`12-versioning-and-compatibility.md`](12-versioning-and-compatibility.md) |
| 31 | `TRLR` | stream trailer (framing, not hashed) | no | stream form | [`25-streaming-merge-and-async-pipeline.md`](25-streaming-merge-and-async-pipeline.md) Section 1 |
| 32 | `DBGL` | line table keyed by function uid | no | no | [`8-debug-and-optional-sections.md`](8-debug-and-optional-sections.md) Section 2 |
| 33 | retired | was `DBGN`; names exist only in DCVBF; a module that carries kind 33 is refused | | | |
| 34 | `DBGS` | scopes and variable descriptors keyed by uid (no names) | no | no | same, Section 4 |
| 35 | `SRCH` | source file identities (logical name and content hash) | no | no | same, Section 2.3 |
| 36 | `DIAG` | diagnostic anchors per instruction | no | no | [`24-replacing-the-syntax-tree.md`](24-replacing-the-syntax-tree.md) |
| 37 | `PERR` | partial-module recovery rows | no | no | same |
| 38 | reserved non-core | | no | no | |
| 39 | `DBGI` | inlined frames and variable ranges | no | no | same |
| 40 | `MACX` | macro expansion records | no | no | same |
| 41 | `ELNK` | derived edge arrays (call, type, def-use, scope, import graphs; rebuildable, strippable) | no | no | [`26-inode-linked-structure.md`](26-inode-linked-structure.md) Section 3 |
| 42 | `GRAD` | function to derivative function links (mode, method, step) | no | no | [`29-float-math-number-theory-and-complex-operations.md`](29-float-math-number-theory-and-complex-operations.md) Section 11 |
| 43 | `SEMH` | semantic hashes per function (canonical_dataflow) | no | no | same |
| 44 | `XMOD` | execution mode and tier hints ([`../vvm/37-vbf-executor-execution-modes-and-tiering.md`](../vvm/37-vbf-executor-execution-modes-and-tiering.md)) | no | no (`OPTIONAL`) | same |
| 45 | `EMHT` | emission hints keyed by function uid (add-only, revision 2.4) | no | no (`OPTIONAL`) | [`32-polyglot-sections-and-foreign-lowering.md`](32-polyglot-sections-and-foreign-lowering.md) Section 7 |
| 46, 47 | reserved non-core | assigned by later minors | no | no | |
| 48 to 63 | **DCVBF** (the recoverable variant, [`../dcvbf/1-overview-and-goals.md`](../dcvbf/1-overview-and-goals.md)) | 48 `DCVM`, 49 `DCVW`, 50 `RSRC`, 51 `RMAP`, 52 `RNAM`, 53 `RTRV`, 54 `RLIT`, 55 `RAST`, 56 `RIMP`, 57 `RRES`, 58 `RTX1`, 59 `RTX2`, 60 `RSYM`, 61 `RRNG`, 62 `RTOK`, 63 `RPAR`; defined by the DCVBF set, never by this one ([`../dcvbf/2-relation-to-vbf-and-extension-mechanism.md`](../dcvbf/2-relation-to-vbf-and-extension-mechanism.md) Section 3); a plain VBF reader refuses them unless `OPTIONAL` (and a module that carries them declares `DCV`) | no | no | [`2-relation-to-vir-vmar-and-conversions.md`](2-relation-to-vir-vmar-and-conversions.md) Section 10 |
| 64 to 32767 | reserved | rejected unless `OPTIONAL` | no | no | |
| 32768 to 65535 | vendor | always `OPTIONAL`; the first 4 payload bytes are a `u32` vendor id (registry **PENDING CONVENTION (R14-VBF2-12)**); ignored by readers that do not know the vendor; hashed in the full hash | no | no | [`12-versioning-and-compatibility.md`](12-versioning-and-compatibility.md) Section 5 |

A module must contain `META`. The canonical writer omits every empty optional section and writes the others in ascending kind order.

## 5.1 Reserved ranges

| Range | Rule |
| :--- | :--- |
| kinds 17 to 30, 38, 44 to 47 | reserved; skipped only with `OPTIONAL` |
| kinds 48 to 63 | DCVBF only |
| kinds 64 to 32767 | reserved; skipped only with `OPTIONAL` |
| kinds 32768 to 65535 | vendor |
| opcodes `0D` to `0F`, `1D` to `1F`, `3E`, `3F`, `FC`, `FD` and every byte not in the opcode map | reserved (rejected); `FE` extension prefix, `FF` invalid ([`6-operation-set.md`](6-operation-set.md)) |
| feature bits 16 to 31 | reserved |

# 6. Alignment and Padding

| Item | Rule |
| :--- | :--- |
| header | starts at offset 0; 96 bytes |
| section table | starts at 96 (16-byte aligned); its length is variable and not padded |
| payloads | **byte-aligned, no padding** |

Rationale: VBF payloads are byte streams of variable-length integers; every fixed-width field inside a payload is read byte by byte, so alignment buys nothing and each alignment byte costs size. Contrast `.vmar`, whose sections are 16-byte aligned because the interpreter indexes them in place. A VBF reader always parses into its own structures, so in-place access is not a goal. A module that a tool wants to memory-map for in-place access can be copied to an aligned buffer; the format does not forbid it.

# 7. Header Flags and Feature Bits

## 7.1 `flags`

| Bit | Name | Meaning | In core hash |
| :-: | :--- | :--- | :-: |
| 0 | `HAS_DEBUG` | at least one non-core section is present | no |
| 1 | `LIBRARY` | the module has no entry function (`META.entry` is 0) | yes |
| 2 | `STREAM` | stream form (chunk framing, no section table); never in a sealed or stored module | no |
| 3 to 15 | reserved | zero | |

`HAS_DEBUG` must equal "some non-core section present" (check `container`); only bit 1 enters the core hash.

## 7.2 `required_features` and `optional_features`

A feature bit is **required** when a module that uses it cannot be correctly lowered by a reader that ignores it. A module must set a required bit for **every** capability it uses (the verifier checks "used implies declared" and "declared implies used" is **not** required, so a writer may over-declare; the one exception is `UID64`, which is set exactly when needed).

| Bit | Name | Capability | Gate | Change in 2.0 |
| :-: | :--- | :--- | :--- | :--- |
| 0 | `WIDEINT` | integer types wider than 128 bits | type table | unchanged |
| 1 | `SVEC` | scalable vector types and operations | type table, operations | unchanged |
| 2 | `EH` | `invoke`, `invoke.ind`, `resume`, landing-pad blocks | operations | unchanged |
| 3 | `ASYNC` | `async.*`, `intr.*`, `routine.*`, `chan.*`, `tc.*` | operations | `stmac.step` moves to `GRAPH` |
| 4 | `VMEM` | `vmem.*` operations and `ptr` tiers 1 to 5 | operations, types | unchanged |
| 5 | `CT` | `ct.select`, `mem.wipe` | operations | unchanged |
| 6 | `FLOATX` | `f80`, `f128` | type table | unchanged; no float kind below `f16` or above `f128` exists (micro-floats are lowered by the front end) |
| 7 | `TCOND` | `TREQ` variant sets | sections | unchanged |
| 8 | `ZSTD` | a section with `comp` 1 | section table | unchanged |
| 9 | `ATOMIC` | atomic operations and fences | operations | unchanged |
| 10 | `VECTOR` | fixed vector types and operations | type table, operations | unchanged |
| 11 | `SPEC` | `META` records a pointer-width or endianness assumption | `META` | unchanged |
| 12 | `DCV` | the module carries recovery sections (kinds 48 to 63) and must be handled by a DCVBF-aware reader; **never set by plain VBF**; `vbf strip` refuses a module with this bit ([`19-tooling-and-cli-commands.md`](19-tooling-and-cli-commands.md)); a DCVBF-aware lowering reader accepts it ([`../dcvbf/2-relation-to-vbf-and-extension-mechanism.md`](../dcvbf/2-relation-to-vbf-and-extension-mechanism.md) Section 5) | DCVBF sections | unchanged |
| 13 | `GRAPH` | the module has a `GRPH` section or uses `stmac.step` | sections, operations | new |
| 14 | `VLZ` | a section with `comp` 2 (Section 3.1) | section table | new |
| 15 | `UID64` | some uid or enumeration count exceeds `2^32 - 1` ([`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) Section 7.1) | uid fields | new |
| 16 | `STRM` | stream form chunks (kinds 13, 14, 31 as chunks) | flag `STREAM` | new in 2.1 |
| 17 | `GENI` | the module has an `INST` table | sections | new in 2.1 |
| 18 | `POLY` | the module has any of kinds 17 to 20 or uses `frt.enter`, `frt.leave`, `pay.run`, `exc.class`, `frt.poll` | sections, operations | new in 2.4 ([`32-polyglot-sections-and-foreign-lowering.md`](32-polyglot-sections-and-foreign-lowering.md)) |
| 19 to 31 | reserved | zero | | | |

`optional_features` is for hints a reader may ignore. In 2.0 **all 32 bits are reserved and zero**: the first-draft bit 0 `HINT_COLD_SPLIT` is retired (cold hints live in `PROF`) and bit 1 `HINT_LOOP` is retired together with the `LOOP_HEAD` block flag.

# 8. Global Limits

Design defaults; a stricter policy may lower them (VRE policy, [`../vre/6-memory-limits-security-policy-and-diagnostics.md`](../vre/6-memory-limits-security-policy-and-diagnostics.md)), a verifier may never raise them above these values in version 2.

| Quantity | Limit |
| :--- | :--- |
| file size | `2^32 - 1` bytes (the header field is `u32`; design default policy: 1 GiB) |
| sections | 64 |
| imported modules (`IMPI` entries) | `2^16` |
| entity rows (`ENTY`: imports, functions, globals, variant sets) | `2^22` |
| used entities per imported module | `2^22` |
| `raw_size` of one section | `2^31 - 1` bytes |
| total of all `raw_size` values | 2 GiB |
| decompression ratio (`raw_size / stored_size`) | at most 1024 for any section |
| types | `2^22`; nesting depth of a type at most 64 |
| constants | `2^24` |
| blocks per function | `2^20` |
| instructions per function | `2^22` |
| values per function | `2^22` |
| edge arguments, call arguments, switch cases | 65535 |
| integer width | 16384 bits |
| static stack frame (sum of `alloca` bytes of constant size) | policy value; default 16 MiB |
| names | **none in plain VBF**: the 255-symbol name rule moved to the DCVBF name table ([`../dcvbf/6-recovery-payload-sections.md`](../dcvbf/6-recovery-payload-sections.md)) |

Removed limits: names `2^24` and path segments 64 (there are no names or paths), functions, imports, exports and globals `2^22` each (replaced by the `ENTY` and `IMPI` limits).

The `.vmar` limits (for example 1,048,576 words per function and 255 registers without `WIDE`) are VM lowering limits, not VBF limits ([`2-relation-to-vir-vmar-and-conversions.md`](2-relation-to-vir-vmar-and-conversions.md) Section 4).

# 9. Reading Algorithm

1. Read 96 bytes; check magic, `major`, `header_size`, the reserved `u16`, flags, features.
2. Read the section table (variable length); apply the table rules of Section 3, including `96 + table_length + sum(stored_size) == file_size`.
3. For each section in table order: bound-check, decompress under the ratio cap (VLZ or zstd), compute the leaf hash of the raw payload.
4. Recompute `core_hash` and `full_hash`; compare with the header.
5. Parse the sections in the order `META`, `IMPI`, `TYPS`, `CNST`, `DATA`, `ENTY`, `EXPT`, `GRPH`, `TREQ`, `FLOW` (dependencies run forward; `ENTY` is parsed before `FLOW` because `FLOW` needs the type of every callee, and `FLOW` is parsed last).
6. Run the remaining checks of [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md).

Nothing in steps 1 to 4 allocates memory proportional to an unchecked field.

# 10. Unified 64-Bit Word Framing & UVCF Section Payloads

1. **Unified 64-Bit (8-Byte) Word Framing**: Streamed or container-wrapped VBF/DCVBF word runs encode each word as `[Byte 7 MSB Classifier:8 (bits[63:56]) | Bytes 6..4 Header:24 (bits[55:32]) | Bytes 3..0 Payload/IDs:32 (bits[31:0])]` (canonical table in `.dmp/.vbf/operational-bytecodes-v14.xlsx` `Header Classifier` & `VBF & DCVBF Spec` Tables 1 & 4–12). The classifier partitions the space into System/Control (`0x00` Error Band `err.vrg`, `0x01` Signals/Syscalls/Fast-Ctrl, `0x02` `$vmem` Control, `0x03` Dunder Objects & Kernels, `0x04` Translational Engine), System Reserved (`0x05–0x1F`), 5 Consolidated System Domains (`0x20–0x24`), Free System Expansion (`0x25–0x7F`), and Dynamic/Recovery (`0x80` Custom Interrupts with `0x80 -> 0x01` chaining, `0x81` DCVBF Comments/Trivia `RTRV`/`RLIT`/`RSRC`/`RTX2` `O(1)` strippable, `0x82` Dynamic Packages, `0x83` Dynamic Imports `IMPI`/`FRIT`/`RIMP`, `0x84` Dynamic Modules & Containers, `0x85–0xFF` Workspace/3rd-Party/FFI/JIT).
2. **UVCF Bulk Section Framing (`../../conventions/unified-value-container-format.md`)**: Homogeneous bulk payloads (`CNST(4)`, `DATA(5)`, `GRPH(8)`, `INOD(16)`, `FPAY(20)`, `ELNK(41)`, `GRAD(42)`, `SEMH(43)`, `RTX1(58)`, `RTX2(59)`) may use UVCF 8-byte header factoring (`[Count Header:32 (run_meta:16 | B:16) | Value Header:32 (mode, domain, subtype, flags, N)] + K + K * N` payload bits) for zero per-element header overhead. `Domain 26` subtype `3` (`N = 64`) carries unified 64-bit VBF/DCVBF word runs directly.
3. **UVCF Wrappers (`run_meta`)**: Independent of section-level `comp` (Section 3.1), UVCF `run_meta` supports bit 5 `compressed=1` (`[codec:16][raw_length:64][frame]` over the VVM codec catalog: Zstd, VLZ `dict_id=0/1/2`, LZ4, neural codecs, enforcing the pre-allocation `raw_length` bound and `1024×` ratio cap of Section 8), bit 6 `encrypted=1`, and bit 7 `sealed=1`.

# 11. Cross-Links

[`1-overview-and-goals.md`](1-overview-and-goals.md) · [`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) · [`9-canonical-form-and-determinism.md`](9-canonical-form-and-determinism.md) · [`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md) · [`11-compression-and-size-analysis.md`](11-compression-and-size-analysis.md) · [`12-versioning-and-compatibility.md`](12-versioning-and-compatibility.md) · [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) · [`18-worked-example.md`](18-worked-example.md) · [`../vvm/2-bytecode-and-vmar-image-format.md`](../vvm/2-bytecode-and-vmar-image-format.md)
