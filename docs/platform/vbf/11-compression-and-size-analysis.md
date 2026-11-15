# VBF COMPRESSION AND SIZE ANALYSIS

- **NOTE**: This file defines the compression options of a VBF module and how compression interacts with identity and determinism, gives the size model (what makes a module small), states the **methodology** for measuring size, and lists the **design targets**. Every number labelled "design target" is a target to be checked against a corpus, never a measurement; numbers labelled "computed" are exact results for a stated tiny example.
- **NOTE (status)**: **DESIGN**. No corpus has been measured because no writer exists ([`23-implementation-status-and-pending-conventions.md`](23-implementation-status-and-pending-conventions.md)).

## Table of Contents

1. [Where the Bytes Go](#1-where-the-bytes-go)
2. [Size Techniques in the Format](#2-size-techniques-in-the-format)
3. [Fixed Overhead and the Break-Even Point](#3-fixed-overhead-and-the-break-even-point)
4. [Section Compression](#4-section-compression)
5. [Compression and Determinism](#5-compression-and-determinism)
6. [Methodology](#6-methodology)
7. [Design Targets](#7-design-targets)
8. [Computed Example](#8-computed-example)
9. [Cross-Links](#9-cross-links)

---

# 1. Where the Bytes Go

| Part | Share in a typical module (expectation, not a measurement) | Lever |
| :--- | :--- | :--- |
| `BODY` (instructions, block headers, edges) | dominant | relative operands, implicit result types, opcode-encoded modes (Section 2) |
| `TYPS` | small | structural uniqueness, post-order ids |
| `NAMS`, `EXPT`, `IMPT` | proportional to the number of exported and imported symbols | 6-bit names, sorted pool, only exports and imports named |
| `CNST`, `DATA` | program dependent (tables, strings) | dedup; compression |
| debug sections | large when present (often larger than the code) | strippable; not shipped in sealed payloads by default |
| header and section table | fixed 112 bytes plus 16 per section | Section 3 |

# 2. Size Techniques in the Format

| Technique | Where | Effect |
| :--- | :--- | :--- |
| canonical `ULEB`/`SLEB` | everywhere | small integers cost one byte |
| relative operand distances | instruction operands | most operands are one byte ([`5-function-bodies-ssa-and-control-flow.md`](5-function-bodies-ssa-and-control-flow.md) Section 4) |
| implicit result types | all instructions except `iconst`, casts, `load`, `alloca` | no type id per instruction |
| mode in the opcode | `add.wrap`, `shl.def`, ... | no flag byte on the common arithmetic |
| block parameters | merges | no phi operand lists with predecessor labels; arguments are distances |
| structurally unique, post-order type table | `TYPS` | each type once, ids small for early types |
| 6-bit name alphabet, NULL-delimited, sorted | `NAMS` | exactly three quarters of the 8-bit delimited form before byte rounding ([`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) Section 3.8) |
| name erasure | internal functions, locals, blocks, fields | only exports and imports keep names |
| dead-entity removal | canonical form | no unreachable block, unreferenced function, type, constant, blob, name |
| no padding, no alignment | container | zero padding bytes |
| shared constants | `CNST` and `DATA` | aggregates and blobs once |
| no per-section CRC, no table hashes | table | 16-byte table entries; integrity from recomputed SHA-256 |
| inline small constants | `iconst` | a constant of 1 to 63 magnitude costs 3 bytes with its type id; no pool lookup |

Size cost accepted for lowering speed: SSA operand fields (versus implicit stack operands) and one byte of block header information per block (`bflags`, `nparams`, `ninsn` = 3 bytes with no parameters).

# 3. Fixed Overhead and the Break-Even Point

| Item | Bytes |
| :--- | :-: |
| header | 112 |
| section table, per section | 16 |
| smallest practical module (`META`, `NAMS`, `TYPS`, `EXPT`, `FUNC`, `BODY`: six sections) | 208 |

For a module with `P` bytes of core payload and `S` bytes of source, the file is `208 + P` bytes against `S` source bytes. The module of Section 8 has `P = 89` and `S = 201`: **the file (297 bytes) is larger than the source (201 bytes)** because the fixed overhead is larger than the saving. If `P` stays proportional to source size (estimate `P / S = 0.44` from this one example, which is not a corpus), the break-even is near `S = 208 / (1 - 0.44)`, about 370 source bytes. VBF is meant for **libraries and programs** (kilobytes to megabytes of source), not for one-function modules; the fixed overhead is therefore negligible there, and small modules should be linked into a larger module before shipping ([`16-libraries-modules-and-linking.md`](16-libraries-modules-and-linking.md) Section 6).

# 4. Section Compression

| Property | Rule |
| :--- | :--- |
| unit | per section: `compression` bits of the section table flags |
| methods | `0` none, `1` zstd (RFC 8878 frame, no dictionary), `2` and `3` reserved |
| feature | `ZSTD` (required bit 8) |
| decision | a producer compresses a section when the compressed size is smaller; typical candidates: `BODY`, `DATA`, `CNST`, debug sections |
| identity | hashes use the raw payload ([`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md)) |
| order with sealing | **compress before encrypt**: ciphertext is incompressible; the seal applies after VBF (plaintext VBF, possibly with compressed sections, is then encrypted) |
| name pool | the 6-bit pool is not byte-aligned per name, so general compression gains little on it; the format does not compress `NAMS` by default (a producer may) |
| limits | `raw_size` at most `2^31 - 1`; ratio at most 1024 (`raw_size / stored_size`); decompression is streaming into a buffer limited by `raw_size`; output beyond `raw_size` aborts ([`21-security-considerations.md`](21-security-considerations.md) Section 4) |

Why zstd: a frame format with a known content size, fast decompression, good ratio on structured byte streams, no dictionary needed, a published specification. Why not DEFLATE: lower ratio and no content size field. Why no custom compressor: it would be a second format to specify and harden; the format's own techniques (Section 2) do the structural work.

Not defined in version 1 (**PENDING CONVENTION (R8-VBF-20)**): a **shared dictionary** for standard library symbol sets, a **whole-file** compression wrapper, and a **delta against a previous release** (patch) form.

# 5. Compression and Determinism

| Question | Answer |
| :--- | :--- |
| does compression change the module hash? | no: leaf hashes use raw bytes |
| is the compressed file byte-reproducible? | only if the encoder is pinned: same library version, level, window size, no dictionary, content-size field present, checksum disabled; the producer records the encoder identity **outside** the module (build metadata or seal manifest); VBF itself never records a version string |
| is decompression deterministic? | yes: the format is a specification; every decoder produces the same bytes |
| what if two producers compress differently? | the same logical module with different stored bytes: equal `core_hash` and `full_hash`, different file hash; the seal binds the VBF hashes, not the file hash, so both verify |
| zip-bomb limits | per-section ratio cap, per-section and total raw caps, streaming decode with an output bound |

# 6. Methodology

| Step | Rule |
| :-: | :--- |
| 1 | **corpus**: the repository's own programs and libraries, fixed by commit: the standard library sources, the bootstrap compiler, the CLI, the test programs; plus a synthetic set generated by seeded generators for arithmetic, control-flow and data-heavy shapes |
| 2 | **baselines per module**: `S_src` source bytes (as is) and `S_nc` source bytes with comments and blank lines removed; `S_vbf` core payload bytes (sections of kinds below 32, uncompressed); `S_dbg` debug bytes; `S_vbfz` core payload with zstd at the pinned level; machine code bytes `S_x64` and `S_a64` (`.text` of the same module lowered for x86-64 and AArch64) |
| 3 | **ratios**: `S_vbf / S_nc`, `S_vbfz / S_nc`, `S_vbf / S_x64`, `S_vbf / S_a64`, `S_dbg / S_vbf` |
| 4 | **per-section breakdown**: bytes per section kind and bytes per opcode family in `BODY` (opcode bytes, operand bytes, block header bytes, edge bytes) |
| 5 | **per-instruction average**: `BODY` bytes divided by instruction count; also bytes per source line |
| 6 | **overhead accounting**: fixed bytes (Section 3) reported separately; ratios are also reported with fixed overhead removed for modules under 4 KiB |
| 7 | **measure at both ends of the opt range**: `-O0` and `-O2` producers, since optimization changes the instruction count |
| 8 | **report distributions**, not only means (median and 90th percentile per ratio) |
| 9 | **regression gate**: a stored baseline per module; a change that grows `S_vbf` by more than a threshold fails the size regression test ([`20-conformance-and-test-plan.md`](20-conformance-and-test-plan.md)) |
| 10 | **never** report a design target as a result: reports state corpus commit, producer build id, and compressor version |

# 7. Design Targets

All are **targets**, to be confirmed or revised by the first measurement run.

| Quantity | Target |
| :--- | :--- |
| `S_vbf / S_nc` at `-O1` for modules of at least 16 KiB source | at most 0.6 |
| `S_vbfz / S_nc` at `-O1` for the same modules | at most 0.35 |
| `S_vbf / S_x64` | at most 1.0 (VBF no larger than the x86-64 machine code of the same module) |
| bytes per instruction in `BODY` | at most 3.5 on average |
| name pool | at most 0.75 of the 8-bit delimited form (the format guarantees this before rounding) |
| fixed overhead share for modules of at least 8 KiB payload | below 3 percent |
| `core_hash` verification plus parse plus safe verification | at most 5 percent of the time of lowering the same module at `-O1` |
| `S_dbg` | no target (strippable) |

# 8. Computed Example

The module of [`18-worked-example.md`](18-worked-example.md), computed exactly:

| Quantity | Bytes |
| :--- | :-: |
| source file (`demo_sum.vtra`, as written in the example) | 201 |
| source, runs of spaces and newlines collapsed to one space | 163 |
| core payload (six sections: 10 + 14 + 7 + 5 + 3 + 50) | 89 |
| header plus section table | 208 |
| whole file | 297 |
| whole file compressed (gzip -9, only to illustrate that tiny inputs do not compress) | 229 |
| `NAMS` payload (count byte plus 13-byte stream) | 14 |
| the same names as 8-bit NULL-delimited text plus count byte | 18 |
| the same names as 8-bit text with one length byte per name plus count byte | 17 |
| `BODY` | 50 for 9 instructions in 4 blocks (33 instruction bytes, 14 block header bytes including the two parameter type bytes, 3 bytes of function count, body size and block count) |

A zstd or gzip pass on 297 bytes of mostly hash bytes gains almost nothing: the two 32-byte hashes (64 bytes) are incompressible by construction.

# 9. Cross-Links

[`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) · [`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) · [`5-function-bodies-ssa-and-control-flow.md`](5-function-bodies-ssa-and-control-flow.md) · [`9-canonical-form-and-determinism.md`](9-canonical-form-and-determinism.md) · [`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md) · [`18-worked-example.md`](18-worked-example.md) · [`20-conformance-and-test-plan.md`](20-conformance-and-test-plan.md) · [`21-security-considerations.md`](21-security-considerations.md)
