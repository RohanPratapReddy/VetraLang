# VBF CONTAINER: MAGIC, HEADER, SECTION TABLE, ALIGNMENT AND LENGTH ENCODINGS

- **NOTE**: This file defines the outer layer of a `.vbf` file: the magic, the format version fields, the 112-byte header, the section table, the section kinds, alignment, the integer and length encodings (LEB128) and the global limits. The content of the sections is in files 4 to 8. Status: **DESIGN**.
- **NOTE (rules)**: all fixed-width fields are **little-endian**; every variable-length integer is **canonical LEB128**; every reserved field must be zero and a verifier rejects a non-zero reserved field so that a later revision can assign it unambiguously (the rule the `.vmar` header already follows, [`../vvm/2-bytecode-and-vmar-image-format.md`](../vvm/2-bytecode-and-vmar-image-format.md) Section 2).
- **NOTE (worked bytes)**: a complete header and table with computed values are in [`18-worked-example.md`](18-worked-example.md).

## Table of Contents

1. [File Model](#1-file-model)
2. [The Header (112 Bytes)](#2-the-header-112-bytes)
3. [The Section Table](#3-the-section-table)
4. [Integer and Length Encodings](#4-integer-and-length-encodings)
5. [Section Kinds](#5-section-kinds)
6. [Alignment and Padding](#6-alignment-and-padding)
7. [Header Flags and Feature Bits](#7-header-flags-and-feature-bits)
8. [Global Limits](#8-global-limits)
9. [Reading Algorithm](#9-reading-algorithm)
10. [Cross-Links](#10-cross-links)

---

# 1. File Model

One `.vbf` file holds exactly one **module**. Layout in file order:

```text
offset 0      header                 112 bytes, fixed
offset 112    section table          section_count * 16 bytes
offset 112 + 16 * section_count
              section payloads       back to back, in table order, no padding
end of file   = end of the last payload  (file_size)
```

| Property | Rule |
| :--- | :--- |
| endianness | little-endian for fixed-width fields; byte streams inside payloads are defined by their own grammar |
| self-describing | a reader needs nothing but the file |
| no trailing data | `file_size` equals the file length; bytes after the last payload are an error |
| no padding | payload `i + 1` starts exactly where payload `i` ends (Section 6) |
| single pass | the table precedes the payloads, so a reader can verify layout before touching any payload |

# 2. The Header (112 Bytes)

| Offset | Size | Field | Rule |
| --: | --: | :--- | :--- |
| 0 | 8 | `magic` | `89 56 42 46 0D 0A 1A 0A` (`0x89`, `VBF`, CR, LF, Ctrl-Z, LF). The high bit detects 7-bit stripping, CR LF and LF detect newline translation, Ctrl-Z stops DOS `type`; distinct from the `.vmar` magic (`VMAR`) |
| 8 | 2 | `major` | `1`; a reader refuses a higher major; `0` is rejected |
| 10 | 2 | `minor` | `0`; a reader accepts any minor of its major (Section 7, [`12-versioning-and-compatibility.md`](12-versioning-and-compatibility.md)) |
| 12 | 4 | `header_size` | `112` |
| 16 | 4 | `flags` | Section 7.1; undefined bits must be zero |
| 20 | 4 | `required_features` | bit set of features the reader must understand; an unknown bit means refuse (Section 7.2) |
| 24 | 4 | `optional_features` | bit set of features a reader may ignore; unknown bits are ignored |
| 28 | 4 | `section_count` | at most `64` |
| 32 | 8 | `file_size` | equals the file length; in version 1 at most `0xFFFFFFFF` |
| 40 | 32 | `core_hash` | SHA-256 over the core content ([`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md) Section 2) |
| 72 | 32 | `full_hash` | SHA-256 over header fields, core hash and debug content (same file) |
| 104 | 8 | reserved | zero |

Total `112` bytes (a multiple of 16).

Properties:

1. `core_hash` and `full_hash` are **not** hashes of the header bytes; they are computed from logical content so that moving a payload (for example after compression changes) does not change identity ([`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md)).
2. `header_size` is explicit so a later minor version may enlarge the header only if `header_size` grows in steps of 16 and the new bytes are covered by an optional feature; a version-1 reader requires exactly `112`.
3. There is no entry-point field: the entry function (if any) is named in `META` ([`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) Section 2).
4. There is **no signature field and no signature section**. The seal layer signs the core hash externally ([`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md) Section 4). This differs deliberately from the `.vmar` `SIG` section, which is rejected by the implemented VVM.

# 3. The Section Table

At offset `112`, `section_count` entries of 16 bytes:

| Offset | Size | Field | Rule |
| --: | --: | :--- | :--- |
| 0 | 2 | `kind` | Section 5; strictly ascending along the table |
| 2 | 2 | `flags` | bit 0 `OPTIONAL`, bits 1 to 2 `compression` (0 none, 1 zstd, 2 and 3 reserved), bits 3 to 15 zero |
| 4 | 4 | `offset` | from the start of the file; equals the end of the previous payload (or the end of the table for the first) |
| 8 | 4 | `stored_size` | bytes occupied in the file |
| 12 | 4 | `raw_size` | bytes after decompression; equals `stored_size` when `compression` is 0 |

Rules (checked by the `container` check, [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) Section 3):

| Rule | Failure family |
| :--- | :--- |
| `kind` strictly ascending (so each kind occurs at most once) | order |
| payloads lie inside the file, behind the table, contiguous, in table order | bounds, gap, overlap |
| `offset + stored_size` does not overflow and the last payload ends at `file_size` | file size |
| `compression` zero implies `raw_size == stored_size`; non-zero requires the matching required feature bit (`ZSTD`, Section 7.2) | compression |
| `raw_size` of any section within the global limits of Section 8 | limit |
| `OPTIONAL` only on kinds a reader may skip (Section 5) | flags |
| a required section is present (Section 5) | missing section |
| the module contains no section with `raw_size` 0 (empty sections are omitted in canonical form) | canonical |

`OPTIONAL` means: a reader that does not understand the `kind` may skip the payload. It is included in the leaf hash of the section ([`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md) Section 2.1), so skipping does not change the hash a signature covers.

# 4. Integer and Length Encodings

| Encoding | Definition | Used for |
| :--- | :--- | :--- |
| `u8`, `u16`, `u32`, `u64` | fixed width, little-endian | header, section table |
| `ULEB` | unsigned LEB128: 7 bits per byte, low group first, bit 7 set on all but the last byte | counts, ids, sizes, distances, indices, flags, unsigned immediates |
| `SLEB` | signed LEB128: as ULEB; sign bit is bit 6 of the last byte | signed immediates, switch case values |
| `bytes(n)` | `n` raw bytes | hash fields, float bit patterns, raw constants |
| `name` | a sequence of 6-bit symbols, MSB-first, NULL-delimited (only inside a name pool) | identifiers ([`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) Section 3) |
| `path` | `ULEB` head `(segments << 1) \| root`, then `segments` name indices | qualified names such as `$std::io` (same file, Section 3.5) |
| `vec[T]` | `ULEB` count then `count` items | tables |

## 4.1 Canonical LEB128

| Rule | Detail |
| :--- | :--- |
| minimal length | the encoding of a value uses the fewest bytes; a final byte of `0x00` after a continuation byte (ULEB), or a final byte that only repeats the sign (SLEB), is non-canonical and rejected |
| maximum length | 5 bytes for a `u32`-ranged field, 10 bytes for a 64-bit field; longer is rejected |
| range | the decoded value must fit the field's range stated in the table that uses it |
| unused bits | in the last byte of a maximum-length encoding the bits above the field width must be zero (ULEB) or a sign extension (SLEB) |

Examples (unsigned): `0` is `00`; `127` is `7F`; `128` is `80 01`; `300` is `AC 02`. Signed: `-1` is `7F`; `63` is `3F`; `64` is `C0 00`; `-64` is `40`; `-65` is `BF 7F`.

The minimality rule is what makes the byte encoding of a logical module unique, a precondition of the hash identity (G5 in [`1-overview-and-goals.md`](1-overview-and-goals.md)).

## 4.2 Counts and lengths

Every `vec` count is checked against the remaining bytes of the section before allocation (a count that cannot fit is rejected before any memory is reserved) and against the limit of Section 8 ([`21-security-considerations.md`](21-security-considerations.md) Section 3).

# 5. Section Kinds

Kinds below `32` are **core** (they determine generated code); kinds `32` and above are **non-core** (strippable without changing the core hash).

| Kind | Name | Content | Core | Required | Defined in |
| :-: | :--- | :--- | :-: | :-: | :--- |
| 1 | `META` | module name, version, build profile, optimization level, target assumptions, entry function | yes | yes | [`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) Section 2 |
| 2 | `NAMS` | name pool: 6-bit alphabet, NULL-delimited, sorted | yes | when any section uses names | same, Section 3 |
| 3 | `TYPS` | type table | yes | when any type is used | same, Section 4 |
| 4 | `CNST` | constant pool | yes | no | same, Section 5 |
| 5 | `DATA` | data blobs (read-only and initialized) | yes | no | same, Section 6 |
| 6 | `IMPT` | import table | yes | no | same, Section 7 |
| 7 | `EXPT` | export table | yes | no | same, Section 8 |
| 8 | `GLOB` | global variable declarations | yes | no | same, Section 9 |
| 9 | `FUNC` | function declarations (type, attributes) | yes | when `BODY` present | same, Section 10 |
| 10 | `BODY` | function bodies, one per `FUNC` entry | yes | when `FUNC` present | [`5-function-bodies-ssa-and-control-flow.md`](5-function-bodies-ssa-and-control-flow.md) |
| 11 | `TREQ` | target predicates for variants and module target requirements | yes | when variants exist | [`7-target-independence-and-layout.md`](7-target-independence-and-layout.md) Section 6 |
| 12 | `PROF` | profile-guided hints (counters from `.vprof`) | yes | no (OPTIONAL) | [`8-debug-and-optional-sections.md`](8-debug-and-optional-sections.md) Section 5 |
| 13 to 31 | reserved core | assigned by later minors; unknown kind in this range without `OPTIONAL` is a refusal | yes | no | [`12-versioning-and-compatibility.md`](12-versioning-and-compatibility.md) |
| 32 | `DBGL` | line table | no | no | [`8-debug-and-optional-sections.md`](8-debug-and-optional-sections.md) Section 2 |
| 33 | `DBGN` | value, block and symbol names | no | no | same, Section 3 |
| 34 | `DBGS` | scopes and variable descriptors | no | no | same, Section 4 |
| 35 | `SRCH` | source file identities (logical name and content hash) | no | no | same, Section 2.3 |
| 36 to 47 | reserved non-core | assigned by later minors | no | no | |
| 48 to 63 | reserved for **DCVBF** (the recoverable variant, [`../dcvbf/1-overview-and-goals.md`](../dcvbf/1-overview-and-goals.md)) | extra sections that carry what back-conversion needs; defined by the DCVBF set, never by this one (kinds 48 to 57 are assigned in [`../dcvbf/2-relation-to-vbf-and-extension-mechanism.md`](../dcvbf/2-relation-to-vbf-and-extension-mechanism.md) Section 3: `DCVM`, `DCVW`, `RSRC`, `RMAP`, `RNAM`, `RTRV`, `RLIT`, `RAST`, `RIMP`, `RRES`; 58 to 63 stay reserved); a plain VBF reader refuses them unless `OPTIONAL` | no | no | [`2-relation-to-vir-vmar-and-conversions.md`](2-relation-to-vir-vmar-and-conversions.md) Section 10 |
| 64 to 32767 | reserved | rejected unless `OPTIONAL` | no | no | |
| 32768 to 65535 | vendor | always `OPTIONAL`; ignored by readers that do not know the vendor; hashed in the full hash | no | no | [`12-versioning-and-compatibility.md`](12-versioning-and-compatibility.md) Section 5 |

A module must contain `META`. The canonical writer omits every empty optional section and writes the others in ascending kind order.

# 6. Alignment and Padding

| Item | Rule |
| :--- | :--- |
| header | starts at offset 0; 112 bytes |
| section table | starts at 112 (16-byte aligned) |
| payloads | **byte-aligned, no padding** |

Rationale: VBF payloads are byte streams of variable-length integers; every fixed-width field inside a payload is read byte by byte, so alignment buys nothing and each alignment byte costs size. Contrast `.vmar`, whose sections are 16-byte aligned because the interpreter indexes them in place. A VBF reader always parses into its own structures, so in-place access is not a goal. A module that a tool wants to memory-map for in-place access can be copied to an aligned buffer; the format does not forbid it.

# 7. Header Flags and Feature Bits

## 7.1 `flags`

| Bit | Name | Meaning | In core hash |
| :-: | :--- | :--- | :-: |
| 0 | `HAS_DEBUG` | at least one non-core section is present | no |
| 1 | `LIBRARY` | the module has no entry function (`META.entry` is 0) | yes |
| 2 to 31 | reserved | zero | |

`HAS_DEBUG` must equal "some non-core section present" (check `container`).

## 7.2 `required_features` and `optional_features`

A feature bit is **required** when a module that uses it cannot be correctly lowered by a reader that ignores it. A module must set a required bit for **every** capability it uses (the verifier checks "used implies declared" and "declared implies used" is **not** required, so a writer may over-declare).

| Bit | Name | Capability | Gate |
| :-: | :--- | :--- | :--- |
| 0 | `WIDEINT` | integer types wider than 128 bits | type table |
| 1 | `SVEC` | scalable vector types and operations | type table, operations |
| 2 | `EH` | `invoke`, `invoke.ind`, `resume`, landing-pad blocks | operations |
| 3 | `ASYNC` | `async.*`, `intr.*`, `routine.*`, `chan.*`, `tc.*`, `stmac.step` | operations |
| 4 | `VMEM` | `vmem.*` operations and `ptr` tiers 1 to 5 | operations, types |
| 5 | `CT` | `ct.select`, `mem.wipe` | operations |
| 6 | `FLOATX` | `f80`, `f128` | type table |
| 7 | `TCOND` | `TREQ` variant sets | sections |
| 8 | `ZSTD` | a section with `compression` 1 | section table |
| 9 | `ATOMIC` | atomic operations and fences | operations |
| 10 | `VECTOR` | fixed vector types and operations | type table, operations |
| 11 | `SPEC` | `META` records a pointer-width or endianness assumption | `META` |
| 12 | `DCV` | reserved for DCVBF: the module carries recovery sections (kinds 48 to 63) and must be handled by a DCVBF-aware reader; **never set by plain VBF**; `vbf strip` refuses a module with this bit ([`19-tooling-and-cli-commands.md`](19-tooling-and-cli-commands.md)); a DCVBF-aware lowering reader accepts it ([`../dcvbf/2-relation-to-vbf-and-extension-mechanism.md`](../dcvbf/2-relation-to-vbf-and-extension-mechanism.md) Section 5) | DCVBF sections |
| 13 to 31 | reserved | zero | |

`optional_features` is for hints a reader may ignore: bit 0 `HINT_COLD_SPLIT` (the writer has marked cold blocks), bit 1 `HINT_LOOP` (loop-hint operations are present). Both are informational; bits 2 to 31 are reserved.

# 8. Global Limits

Design defaults; a stricter policy may lower them (VRE policy, [`../vre/6-memory-limits-security-policy-and-diagnostics.md`](../vre/6-memory-limits-security-policy-and-diagnostics.md)), a verifier may never raise them above these values in version 1.

| Quantity | Limit |
| :--- | :--- |
| file size | `2^32 - 1` bytes (design default policy: 1 GiB) |
| sections | 64 |
| `raw_size` of one section | `2^31 - 1` bytes |
| total of all `raw_size` values | 2 GiB |
| decompression ratio (`raw_size / stored_size`) | at most 1024 for any section |
| names | `2^24`; one name at most 255 symbols; a path at most 64 segments |
| types | `2^22`; nesting depth of a type at most 64 |
| functions, imports, exports, globals | `2^22` each |
| constants | `2^24` |
| blocks per function | `2^20` |
| instructions per function | `2^22` |
| values per function | `2^22` |
| call arguments, edge arguments, switch cases | 65535 |
| integer width | 16384 bits |
| static stack frame (sum of `alloca` bytes of constant size) | policy value; default 16 MiB |

The `.vmar` limits (for example 1,048,576 words per function and 255 registers without `WIDE`) are VM lowering limits, not VBF limits ([`2-relation-to-vir-vmar-and-conversions.md`](2-relation-to-vir-vmar-and-conversions.md) Section 4).

# 9. Reading Algorithm

1. Read 112 bytes; check magic, `major`, `header_size`, reserved bytes, flags, features.
2. Read the section table; apply the table rules of Section 3.
3. For each section in table order: bound-check, decompress under the ratio cap, compute the leaf hash.
4. Recompute `core_hash` and `full_hash`; compare with the header.
5. Parse the sections in the order `META`, `NAMS`, `TYPS`, `CNST`, `DATA`, `IMPT`, `EXPT`, `GLOB`, `FUNC`, `TREQ`, `BODY` (dependencies run forward; `BODY` is parsed last).
6. Run the remaining checks of [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md).

Nothing in steps 1 to 4 allocates memory proportional to an unchecked field.

# 10. Cross-Links

[`1-overview-and-goals.md`](1-overview-and-goals.md) · [`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) · [`9-canonical-form-and-determinism.md`](9-canonical-form-and-determinism.md) · [`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md) · [`12-versioning-and-compatibility.md`](12-versioning-and-compatibility.md) · [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) · [`18-worked-example.md`](18-worked-example.md) · [`../vvm/2-bytecode-and-vmar-image-format.md`](../vvm/2-bytecode-and-vmar-image-format.md)
