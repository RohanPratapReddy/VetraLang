# VBF COMPRESSION, THE CODEC VLZ AND SIZE ANALYSIS

- **NOTE**: This file defines the compression options of a VBF 2.0 module, the **codec VLZ** (stream format, range coder, model, dictionaries, the normative reference encoder, decoder limits, test vectors), how compression interacts with identity and determinism, the size model (what makes a module small), the **methodology** for measuring size and the design targets. Normative source: `.dmp/.oth/round4/vbf-v2-format-contract.md` Sections 0.2, 1.6, 3.5, 3.6 and 5 (the codec) and Appendix A (experiments).
- **NOTE (labels)**: **MEASURED** is a number produced by the prototype toolchain `tools_v2` on real data (the real `convert.vtra` module; results file `.dmp/.oth/round4/v2/results.md`) or by a private script on real text; **COMPUTED** is a byte string or number produced by a private script that implements this specification; the earlier label ESTIMATE (a private re-encoding experiment) no longer applies to any size of `convert.vtra`, because the prototype has confirmed the uncompressed numbers and corrected the two VLZ numbers; "design target" is a target to be checked against a corpus, never a measurement.
- **NOTE (status)**: **DESIGN**. No VBF module exists in the wild and no writer exists ([`23-implementation-status-and-pending-conventions.md`](23-implementation-status-and-pending-conventions.md)); every size below is MEASURED or COMPUTED as labelled, by the prototype toolchain, which met the checklist of the contract (Section 12) except for the two VLZ sizes, which it corrected.
- **NOTE (one codec)**: VLZ is the single codec of the platform: it compresses all DCVBF recovery text and is offered to plain VBF sections as **section compression method 2**. The first-draft rule "compression with a pinned zstd encoder" is replaced by "compression with the VLZ reference encoder", which fixes the stored bytes. Method 1 (zstd) stays legal for decoding.

## Table of Contents

1. [Where the Bytes Go](#1-where-the-bytes-go)
2. [Size Techniques in the Format](#2-size-techniques-in-the-format)
3. [Fixed Overhead and the Break-Even Point](#3-fixed-overhead-and-the-break-even-point)
4. [Section Compression](#4-section-compression)
5. [Compression and Determinism: the VLZ Reference Encoder](#5-compression-and-determinism-the-vlz-reference-encoder)
6. [Methodology](#6-methodology)
7. [Design Targets](#7-design-targets)
8. [Computed Example](#8-computed-example)
9. [The VLZ Codec (Normative)](#9-the-vlz-codec-normative)
10. [UVCF Bulk Compression & 64-Bit Word Stream Sizing](#10-uvcf-bulk-compression--64-bit-word-stream-sizing)
11. [Cross-Links](#11-cross-links)

---

# 1. Where the Bytes Go

| Part | Share in a typical module (expectation, not a measurement) | Lever |
| :--- | :--- | :--- |
| `FLOW` (instructions, edges) | dominant: 1408 of 1725 bytes in the `convert.vtra` module (MEASURED) | relative operands, implicit result types, no block headers, compact and immediate forms (Section 2) |
| `TYPS` | small (112 bytes in the same module) | structural uniqueness, post-order ids, no names |
| `IMPI`, `EXPT`, `ENTY` | proportional to the number of imported and exported entities | exports are runs of uids (3 bytes for 19 exports), imports are ordinals, nothing is named |
| `CNST`, `DATA` | program dependent (tables, strings) | dedup; compression |
| debug sections | large when present (often larger than the code) | strippable; not shipped in sealed payloads by default; they hold no names |
| header and section table | 96 bytes plus a variable table (about 3 bytes per section) | Section 3 |

# 2. Size Techniques in the Format

| Technique | Where | Effect |
| :--- | :--- | :--- |
| canonical `ULEB`/`SLEB` | everywhere | small integers cost one byte |
| relative operand distances | instruction operands | most operands are one byte ([`5-function-bodies-ssa-and-control-flow.md`](5-function-bodies-ssa-and-control-flow.md)) |
| implicit result types | all instructions except the general `iconst`, casts, `load`, `alloca` | no type id per instruction |
| mode in the opcode | `add.wrap`, `shl.def`, ... | no flag byte on the common arithmetic |
| compact and immediate forms | `iconst.8` to `iconst.64`, `add.i` family, `brcmp` (register and immediate), `store.i`, `ret.i`, `load.n`, `store.n`, `gep.field.p`, `gep.elem.p*`, `bounds`, `trap.if`, `sdiv.fl`, `srem.fl` | the ablation of Section 3.6 of the contract: `FLOW` from 3002 to 1408 bytes (MEASURED) |
| no block header | `FLOW` | no `nblocks`, `ninsn`, `bflags`, `nparams`; a block ends at its terminator; block parameters are derived from the first incoming edge: -636 bytes (MEASURED) |
| edge packing | terminators | `ULEB(zz(target - (cur + 1)) << 1 \| A)`, the argument count only on the first edge to a block |
| structurally unique, post-order type table | `TYPS` | each type once, ids small for early types |
| **no names at all** | whole module | the name pool (179 bytes in the first draft) and the export names (89 bytes, now 3) are gone; names are a DCVBF fact |
| implicit uids and sorted arrays | `ENTY`, `EXPT`, `IMPI` | an entity row stores no uid (its row index is its uid); sparse keys are delta coded as `key - previous - 1` |
| dead-entity removal | canonical form | no unreachable block, unreferenced entity, type, constant, blob, dead pure instruction, unused import |
| no padding, no alignment | container | zero padding bytes |
| shared constants | `CNST` and `DATA` | aggregates and blobs once |
| no per-section CRC, no table hashes, no offsets | table | table entries are `kind`, `flags`, sizes; offsets are implicit; integrity from recomputed SHA-256 |

Size cost accepted for lowering speed: SSA operand fields (versus implicit stack operands) and the first-edge rule for block parameters (the writer must sort parameters; residual risk R14-VBF2-03).

## 2.1 Effect on `convert.vtra` (MEASURED by the prototype toolchain)

The uncompressed numbers equal the first estimate to the byte; the two VLZ rows were corrected by the prototype (the first estimate of 684 B and 1003 B was not reproduced, [`18-worked-example.md`](18-worked-example.md) Section 8.3).

| Quantity | First draft (measured) | Version 2 (MEASURED) | Change |
| :--- | -: | -: | -: |
| `FLOW` (was `BODY`) | 3002 B | 1408 B | -53.1 % |
| instructions / blocks | 652 / 145 | 399 / 129 | |
| bytes per instruction (own count) | 4.60 | 3.53 | |
| name pool (was `NAMS`) | 179 B | 0 B | -100 % |
| `EXPT` | 89 B | 3 B | |
| `ENTY` (was `FUNC` plus `GLOB`) | 45 B | 45 B | |
| `TYPS` | 116 B | 112 B | |
| `META` | 10 B | 7 B | |
| `IMPI` (one dependency-only entry, placeholder identity) | 0 B | 35 B | +35 |
| header plus section table | 208 B | 96 + 19 = 115 B | |
| **file, no compression** | **3649 B** | **1725 B** | **-52.7 %** |
| `FLOW` stored with VLZ | | 808 B | |
| file with `FLOW` compressed by VLZ | | 1127 B | -69.1 % |
| `demo_sum` (COMPUTED) | 297 B | 156 B | -47.5 % |

Method limits to state whenever one of these numbers is quoted: the numbers are the output of the **prototype toolchain** (a host-side encoder, decoder and checker outside the repository, [`18-worked-example.md`](18-worked-example.md) Section 8), not of a compiler under `vetra/`, so (1) a real producer from the typed tree may differ in instruction selection (an optimizing producer may shrink the module further); (2) the `IMPI` identity is a stand-in (**PENDING CONVENTION (R14-VBF2-04)**); (3) the export set of the source without `$export` follows the prototype rule (**PENDING CONVENTION (R14-VBF2-18)**); (4) the DCVBF structure sections `RAST` and `RMAP` are measured in [`../dcvbf/16-test-vectors-and-worked-example.md`](../dcvbf/16-test-vectors-and-worked-example.md) Section 6 (this resolves R14-DCV2-08).

# 3. Fixed Overhead and the Break-Even Point

| Item | Bytes |
| :--- | :-: |
| header | 96 |
| section table, per section | about 3 (`kind` 1 to 2, `flags` 1, `stored_size` 1 to 3, plus `raw_size` when compressed) |
| smallest practical module (`META`, `TYPS`, `ENTY`, `EXPT`, `FLOW`: five sections, table 15) | 111 |

The module of Section 8 (`demo_sum`) is 156 bytes for 201 source bytes (COMPUTED): the fixed overhead is 111 of the 156, the two hashes alone are 64. The file is still smaller than the source here, where the first draft (297 bytes) was larger; the smallest module is nevertheless dominated by fixed bytes. VBF is meant for **libraries and programs** (kilobytes to megabytes of source), not for one-function modules; the fixed overhead is negligible there, and small modules should be linked into a larger module before shipping ([`16-libraries-modules-and-linking.md`](16-libraries-modules-and-linking.md) Section 6).

# 4. Section Compression

| Property | Rule |
| :--- | :--- |
| unit | per section: the `comp` bits (bits 1 to 3) of the section table `flags` byte |
| methods | `0` none; `1` zstd (RFC 8878 frame, no dictionary, content size present, checksum off; feature `ZSTD`, required bit 8); **`2` VLZ** (Section 9; feature `VLZ`, required bit 14; `dict_id` 0 only for plain VBF sections; one stream per section); `3` to `7` reserved and refused |
| decision | a producer compresses a section only when the stored size is smaller than the raw size; the VLZ stream has a 3-byte minimum header, so very small sections stay raw (the 25-byte `FLOW` of `demo_sum` becomes 26 bytes with VLZ, so it stays raw). Typical candidates: `FLOW`, `DATA`, `CNST`, `TYPS`, debug sections |
| identity | hashes use the raw payload ([`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md)) |
| order with sealing | **compress before encrypt**: ciphertext is incompressible; the seal applies after VBF (plaintext VBF, possibly with compressed sections, is then encrypted) |
| names | plain VBF holds none, so there is no name pool to compress; the recovery text of DCVBF is the part that benefits most from VLZ and its dictionaries (Section 9.5) |
| limits | `raw_size` at most `2^31 - 1`; total of all `raw_size` 2 GiB; ratio at most 1024 (`raw_size / stored_size`); decompression is streaming into a buffer limited by `raw_size`; output beyond `raw_size` aborts ([`21-security-considerations.md`](21-security-considerations.md) Section 4) |

Why VLZ replaces zstd as the codec of the platform: one codec for plain VBF and DCVBF; a specification small enough to implement byte-exactly in any language (a range coder and fixed models, no external library); a **normative greedy reference encoder**, so that the stored bytes of a sealed build are reproducible without pinning a third-party library; and frozen **dictionaries** for the public text of the recovery sections. The price is ratio: VLZ with the normative greedy parse is 4.9 percent larger than `xz -9e` (optimal parse) on the `convert.vtra` source (2498 against 2380 bytes, 9468 raw) and 3.3 percent larger than `xz` with raw lc 0 on the version 2 `FLOW` of `convert` (808 against 782 bytes; `zlib -9` gives 812; MEASURED by the prototype toolchain), the cost of a parse simple enough to be normative. A producer that wants the best ratio may use a better parse and give up byte reproducibility of the stored form.

Not defined in version 2.0 (**PENDING CONVENTION (R14-VBF2-07)**): a preset dictionary for the binary sections (types, entity rows, flow; `dict_id 0` is used), a **whole-file** compression wrapper and a **delta against a previous release** (patch) form (was R8-VBF-20).

# 5. Compression and Determinism: the VLZ Reference Encoder

| Question | Answer |
| :--- | :--- |
| does compression change the module hash? | no: leaf hashes use raw bytes |
| is the compressed file byte-reproducible? | **yes, with the reference encoder** (Section 9.7): the same input, parameters and dictionary give the same stream byte for byte, because the parse is greedy and defined semantically and the range coder finish is canonical (Section 9.3). No pinned third-party library and no encoder identity outside the module are needed (this replaces the pinned-library rule of [`../seal/2-cryptographic-design.md`](../seal/2-cryptographic-design.md) Section 5.4). Another encoder may write any valid stream; then the stored bytes are not reproducible, but the module is still the same module |
| is decompression deterministic? | yes: the format is a specification; every decoder produces the same bytes |
| what if two producers compress differently? | the same logical module with different stored bytes: equal `core_hash` and `full_hash`, different file hash; the seal binds the VBF hashes, not the file hash, so both verify |
| canonical check | a stored stream that ends in a `0x00` byte is rejected, and a section that would not shrink must be stored raw (canonical check row `V2-07`, [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md)) |
| zip-bomb limits | per-section ratio cap, per-section and total raw caps, streaming decode with an output bound, at most 5 virtual range-coder bytes (Section 9.8) |

# 6. Methodology

| Step | Rule |
| :-: | :--- |
| 1 | **corpus**: the repository's own programs and libraries, fixed by commit: the standard library sources, the bootstrap compiler, the CLI, the test programs; plus a synthetic set generated by seeded generators for arithmetic, control-flow and data-heavy shapes |
| 2 | **baselines per module**: `S_src` source bytes (as is) and `S_nc` source bytes with comments and blank lines removed; `S_vbf` core payload bytes (sections of kinds below 32, uncompressed); `S_dbg` debug bytes; `S_vbfz` core payload with VLZ and the reference encoder; machine code bytes `S_x64` and `S_a64` (`.text` of the same module lowered for x86-64 and AArch64) |
| 3 | **ratios**: `S_vbf / S_nc`, `S_vbfz / S_nc`, `S_vbf / S_x64`, `S_vbf / S_a64`, `S_dbg / S_vbf` |
| 4 | **per-section breakdown**: bytes per section kind and bytes per opcode family in `FLOW` (opcode bytes, operand bytes, edge bytes, `body_size` prefixes) |
| 5 | **per-instruction average**: `FLOW` bytes divided by instruction count; also bytes per source line |
| 6 | **overhead accounting**: fixed bytes (Section 3) reported separately; ratios are also reported with fixed overhead removed for modules under 4 KiB |
| 7 | **measure at both ends of the opt range**: `-O0` and `-O2` producers, since optimization changes the instruction count |
| 8 | **report distributions**, not only means (median and 90th percentile per ratio) |
| 9 | **regression gate**: a stored baseline per module; a change that grows `S_vbf` by more than a threshold fails the size regression test ([`20-conformance-and-test-plan.md`](20-conformance-and-test-plan.md)) |
| 10 | **never** report a design target as a result: reports state corpus commit, producer build id, and the label (ESTIMATE, MEASURED, COMPUTED) of every number |
| 11 | **ablation protocol**: to attribute a saving to a rule, apply the transformations cumulatively in a fixed order, re-encode after each step, and report the bytes after each step and the delta; every row keeps all earlier rows (the table of Section 6.1 is the reference run) |
| 12 | **compression protocol**: compress each section separately with the reference encoder (`props` 0x00 for binary sections, 0x03 for text), report stored and raw size, and compare against `xz -9e`, `zstd -19` and `zlib -9` on the same raw bytes as a bound, never as the format |

## 6.1 Reference ablation (MEASURED; cumulative, in the order of application)

Starting point: the real first-draft `BODY` of `convert_vtra.vbf`, 3002 bytes, decoded by an independent decoder and re-encoded with the version 2 rules (the findings F1 to F25 are those of the contract Section 3.5).

| Step | Change | `FLOW` bytes | Delta |
| :-: | :--- | -: | -: |
| 0 | first-draft `BODY` | 3002 | |
| 1 | no block header, no `nblocks`, derived parameters, edge repacking | 2366 | -636 |
| 2 | `iconst.w` (compact constants) | 2210 | -156 |
| 3 | `load.n`, `store.n`, `gep.field.p` | 2020 | -190 |
| 4 | `gep.elem.pu`/`.ps`, `zext` before `gep.elem` removed | 1958 | -62 |
| 5 | `bounds` (15 checks, 16 blocks gone) | 1886 | -72 |
| 6 | dead pure instructions removed (6) | 1874 | -12 |
| 7 | fused `brcmp`, register form (64 compare-and-branch sites) | 1733 | -141 |
| 8 | immediate `brcmp` (53 sites) | 1626 | -107 |
| 9 | immediate arithmetic (20) and `neg` (4) | 1572 | -54 |
| 10 | `store.i` (42) and `ret.i` (15) | 1458 | -114 |
| 11 | `sdiv.fl`, `srem.fl` (replace 20 instructions) | 1408 | -50 |

Result: 1408 bytes, 399 instructions, 129 blocks, 3.53 bytes per instruction (first draft 652, 145, 4.60). The `FLOW` bytes include the 22 `body_size` prefixes (25 bytes). With VLZ (`lc 0, lp 0, pb 0`) `FLOW` is 808 bytes (MEASURED by the prototype toolchain; the comparators on the same raw bytes: `xz` raw 782, `zlib -9` 812; the first estimate of 684 bytes was not reproduced).

# 7. Design Targets

All are **targets**, to be confirmed or revised by a measurement run over a corpus; the MEASURED module of Section 2.1 is the only data point so far.

| Quantity | Target |
| :--- | :--- |
| `S_vbf / S_nc` at `-O1` for modules of at least 16 KiB source | at most 0.5 (the measured `convert.vtra` is far below the first-draft target of 0.6, but it is one module) |
| `S_vbfz / S_nc` at `-O1` for the same modules | at most 0.3 |
| `S_vbf / S_x64` | at most 1.0 (VBF no larger than the x86-64 machine code of the same module) |
| bytes per instruction in `FLOW` | at most 3.6 on average (3.53 in the measured module) |
| fixed overhead share for modules of at least 8 KiB payload | below 3 percent |
| `core_hash` verification plus parse plus safe verification | at most 5 percent of the time of lowering the same module at `-O1` |
| VLZ decode speed | no target (a decoder of a single section is linear in `raw_size`) |
| `S_dbg` | no target (strippable) |

# 8. Computed Example

The module of [`18-worked-example.md`](18-worked-example.md) (`demo_sum`, COMPUTED by the private script that implements the contract Sections 1 to 3 and 9):

| Quantity | Bytes |
| :--- | :-: |
| source file (`demo_sum.vtra`, as written in the example) | 201 |
| core payload (five sections: 7 + 7 + 3 + 3 + 25) | 45 |
| header plus section table | 96 + 15 = 111 |
| whole file | 156 |
| first-draft file for the same program | 297 |
| `FLOW` | 25 for 7 instructions in 4 blocks (24 instruction bytes plus the `body_size` byte) |
| `FLOW` with VLZ (`props 0x00`) | 26 (larger than raw, so the section stays raw) |

The two 32-byte hashes (64 bytes) are incompressible by construction, so a compression pass on the whole 156-byte file gains nothing.

# 9. The VLZ Codec (Normative)

Order with encryption and hashing is unchanged: canonical bytes, then compress, then encrypt; identity hashes stay over the uncompressed canonical content. All errors of this codec map to the registry entry `ERR_INTERP_BYTECODE_VERIFY`, check `container`, rule `V1.13` ([`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md)); for a DCVBF section after successful decryption the cause is `ERR_DCV_SOURCE_INVALID` (text malformed) or `ERR_DCV_RESOURCE_LIMIT` (ratio, size); **no new error code is introduced**.

## 9.1 Purpose and shape

VLZ is LZMA proper: **LZ77 matching with an adaptive binary range coder**, with the LZMA length coder and distance coder as separate bit-tree models next to the literal coder (the "dual tree" structure, adaptive instead of static). It codes all DCVBF recovery text ([`../dcvbf/7-recovery-encryption-and-key-wrapping.md`](../dcvbf/7-recovery-encryption-and-key-wrapping.md)) and is section compression method 2 for plain VBF.

## 9.2 Stream format

| Offset | Size | Field | Encoding | Rule |
| --: | --: | :--- | :--- | :--- |
| 0 | 1 | `props` | `u8` | `(pb * 5 + lp) * 9 + lc`; the decoder accepts `lc <= 4`, `lp <= 4`, `lc + lp <= 4`, `pb <= 4`; the reference encoder writes `0x03` (`lc 3, lp 0, pb 0`) for text and `0x00` (`lc 0, lp 0, pb 0`) for binary sections |
| 1 | `n` | `dict_id` | `ULEB` | `0` none; `1` dictionary 1; `2` dictionary 1 followed by the tier 1 plaintext (Section 9.5) |
| next | `m` | `raw_len` | `ULEB` | number of output bytes; must equal the section `raw_size` (plain VBF) or `raw_len` of the `DCVM` entry (DCVBF) |
| next | to the end | `rc` | bytes | range coder bytes, Section 9.3; **the leading zero byte of LZMA is omitted** and **at most 5 trailing zero bytes are stripped** (the decoder reads `0x00` beyond the end) |

A stream of an empty input is the three bytes `props 00 00` and no `rc` bytes (COMPUTED: `03 00 00`).

## 9.3 The range coder (byte-exact)

| Constant | Value |
| :--- | :--- |
| probability width | 11 bits (`BIT_MODEL_TOTAL = 2048`); initial value `1024` |
| adaptation shift | 5 |
| top value | `2^24` |
| `range` | 32-bit unsigned, initial `0xFFFFFFFF` |
| `code` | 32-bit unsigned; initialised from the **first four `rc` bytes** (big-endian); the value must be below `0xFFFFFFFF` |

Decode one bit with probability `p`: `bound = (range >> 11) * p`; if `code < bound` then `range = bound; p += (2048 - p) >> 5; bit = 0` else `code -= bound; range -= bound; p -= p >> 5; bit = 1`; then while `range < 2^24`: `range <<= 8; code = (code << 8) | next_byte` (32-bit). `next_byte` returns the next stored byte, or `0x00` after the end; the decoder fails with `V1.13` if it reads more than **5** such virtual bytes (MEASURED maximum over 3000 random streams: 5). Direct bits (distances): `range >>= 1; if code >= range then code -= range, bit 1 else bit 0`, then normalise.

Encoder: standard carry-propagating `low` (33-bit), `cache`, `cache_size`, `shift_low`; after the last symbol the encoder picks the value `V` in `[low, low + range - 1]` with the **most trailing zero bits**, sets `low = V`, flushes 5 bytes, drops the first output byte (always `0x00`) and strips trailing `0x00` bytes, **at most 5** of them (the decoder's virtual-byte allowance; stripping all of them makes the decoder reject the encoder's own output for some inputs, for example the input `31 00 20 00` with `lc 2, lp 2, pb 2`). The result is canonical: a stored stream that is not empty and whose last byte is `0x00` is rejected by the canonical check unless the decoder reads exactly 5 virtual bytes on it (such a stream had more than 5 trailing zero bytes; with fewer virtual bytes one more zero byte could have been stripped). A conforming encoder **verifies its output by decoding it** (round-trip check) before emitting it.

## 9.4 Model

Parameters of the stream `(lc, lp, pb)`; `pos` is the index of the next output byte counted over **the dictionary followed by the output** (the dictionary counts as already decoded); `prev` is the last byte of that history (0 when empty); `state` starts at 0; `rep0` to `rep3` start at 0 (distance 1); all probabilities start at 1024.

| Model | Size | Index |
| :--- | :--- | :--- |
| `isMatch` | `12 << 4` | `(state << 4) \| (pos & ((1 << pb) - 1))` |
| `isRep`, `isRepG0`, `isRepG1`, `isRepG2` | 12 each | `state` |
| `isRep0Long` | `12 << 4` | `(state << 4) \| posState` |
| literal | `0x300 << (lc + lp)` | context `((pos & ((1 << lp) - 1)) << lc) + (prev >> (8 - lc))` times `0x300`; 8-bit bit tree (`m = 1; m = (m << 1) \| bit`); after a match (`state >= 7`) the **matched literal** mode with `matchByte = history[pos - rep0 - 1]` as in LZMA: while the coded bits equal the match byte's bits use the probabilities at `((1 + matchBit) << 8) + m`, after the first difference use the plain tree |
| length coder (two instances: match `len`, repeat `replen`) | choice 1, choice2 1, `low[16][8]`, `mid[16][8]`, `high[256]` | length symbol `l = len - 2` (2 to 273): `l < 8` choice 0 and a 3-bit tree in `low[posState]`; `8 <= l < 16` choice 1, choice2 0, 3-bit tree in `mid[posState]` (`l - 8`); else choice 1, choice2 1, an 8-bit tree in `high` (`l - 16`) |
| `posSlot` | `4 x 64` | `lenState = min(len - 2, 3)`; 6-bit bit tree |
| `posSpecial` | 115 | slots 4 to 13: reverse bit tree of `numDirectBits` bits at offset `base - slot - 1` |
| `align` | 16 | slots 14 and above: `numDirectBits - 4` direct bits (high part), then a 4-bit reverse bit tree |
| state transition | | literal: `s<4 -> 0`, `s<10 -> s-3`, else `s-6`; match `s<7 -> 7 else 10`; rep `s<7 -> 8 else 11`; short rep `s<7 -> 9 else 11` |

Distance coding: `dist` is stored as `distance - 1`; `posSlot` is `dist` if below 4, else `(2 * floor(log2 dist)) + second-highest bit`; `numDirectBits = (slot >> 1) - 1`, `base = (2 | (slot & 1)) << numDirectBits`. The symbol sequence per step: `isMatch`; `0` literal; `1` then `isRep`; `0` match (`len`, then distance; the reps shift `rep3 = rep2 = rep1 = rep0 = dist`); `1` rep: `isRepG0` `0` then `isRep0Long` (`0` short rep of length 1, `1` rep0 with `replen`), `1` then `isRepG1` (`0` rep1) or `isRepG2` (`0` rep2, `1` rep3), the chosen rep moves to the front, then `replen`. There is **no end marker**. Maximum match length 273.

Decoder checks (all errors are `V1.13`): a distance larger than the history; a match that would exceed `raw_len`; `props` outside the accepted set; more than 5 virtual bytes; `raw_len` above the limit or above the declared `raw_size`; leftover state is not checked (the stream ends when `raw_len` bytes are produced).

## 9.5 Dictionaries and `dict_id`

| `dict_id` | Content | Use |
| :-: | :--- | :--- |
| 0 | none | plain VBF sections; any stream |
| 1 | the frozen public-names dictionary (Section 9.6) | `RTX1` |
| 2 | dictionary 1 followed by the **plaintext** of `RTX1` | `RTX2` |
| 3 to 255 | reserved (new dictionaries get new ids; decoders keep the old ones forever) | |

Rules: a dictionary is part of the **format version** (2.0); it contains only **public** text; a released dictionary is never changed; a producer may always use `dict_id 0`; the dictionary seeds the match window and the position and previous-byte context as Section 9.4 states; `dict_id 2` is legal only in `RTX2` and requires `RTX1` in the same module; an unknown `dict_id` is refused for decoding (`V1.13`) and for DCVBF is `ERR_DCV_UNSUPPORTED_FEATURE`. A dictionary for binary sections is not defined (R14-VBF2-07). Plain VBF sections use `dict_id 0` only.

## 9.6 Dictionary 1: content rules, size, hash, generator

Content: four blocks, each entry followed by one `0x00` byte.

| Block | Entries | Order |
| :-: | :--- | :--- |
| A | the construct spellings of Appendix A.1 to A.14 of `vetra-types-and-constructs.md` (column 2 of the code tables) that match `[$@][a-z][a-z0-9_]*` and have length at least 3 (sigil kept) | ascending bytes, unique (540 entries, 5061 bytes) |
| B | the 70 engine dunders of `vetra-dunders.md` (`__[a-z0-9_]*__`, the placeholder `__xxx__` excluded) | ascending bytes, unique |
| C | declared names (`$fn:"name"`, `$const`/`$struct` names, `$var` names) of length at least 3 that occur in **at least 2** std source files | count ascending, name descending (the most frequent last, so it is nearest to the text) |
| D | name words: identifiers of the std sources split at `_`, lowercased, alphabetic only, length at least 4, occurring in at least 5 files | count ascending, word descending |

Size and identity (MEASURED on the repository state of 2026-11-15, GNU awk 5.3): **8780 bytes, 1020 entries**, SHA-256 `86fd2e4dd26ef3594722322aa7974fae0e948e66ed0b87e49feccc6711951ab0`. The hash is fixed by this specification: the dictionary **is the byte string with this hash**; the generator documents its provenance and a decoder verifies the hash of its embedded copy. Because the std sources keep growing, the generator input must be the frozen snapshot (a repository tag, **PENDING CONVENTION R14-DCV2-02**); the awk output must match the hash on that snapshot or the snapshot is wrong. The prototype toolchain confirmed both halves of this warning: on the std snapshot of the first run the generator gave 8780 bytes and the hash above under **both** GNU awk 5.3.2 and mawk 1.3.4 (byte-identical output, so the generator is portable across these two awks), and a later run on the live tree, after other work had added and changed `vetra/std` sources, gave a different dictionary (8928 bytes, SHA-256 `566e01c0402cf97f7aeaf43b410339b26e7d91172eeaa87cb61b9f5bafe5a26a`, again under both awks). The frozen file `dict1.bin` of the prototype has the hash of this section; a decoder given another dictionary fails with a VLZ error (distance beyond the history).

Generator (POSIX sh, awk, sort; `LC_ALL=C`; run on the snapshot; the script that produced the hash above):

```text
#!/bin/sh
# usage: mkdict1.sh REPO > dict1.bin
R=$1; export LC_ALL=C
FMT=$R/.dmp/.fmt
T=${TMPDIR:-/tmp}/vlzdict.$$; mkdir -p $T
awk -F'|' '/^### A\.([1-9]|1[0-4]) /{on=1;next} /^### A\.15 /{on=0} on && /^\| `0x/ {c=$3; gsub(/^ *`|` *$/,"",c); if (c ~ /^[$@][a-z][a-z0-9_]*$/ && length(c)>=3) print c}' $FMT/vetra-types-and-constructs.md | sort -u > $T/A
grep -o '__[a-z0-9_]*__' $FMT/vetra-dunders.md | grep -v '^__xxx__$' | sort -u > $T/B
find $R/vetra/std -name '*.vtra' | sort > $T/files
while read f; do awk -v F="$f" '
  { line=$0; sub(/#.*/,"",line);
    if (match(line,/\$fn:"[A-Za-z_][A-Za-z0-9_]*"/)) { n=substr(line,RSTART+5,RLENGTH-6); if (length(n)>=3 && !(("C" n) in s)) { s["C" n]=1; print "C\t" n } }
    if (match(line,/\$(const|struct):? *[A-Za-z_]*[ ]+[A-Za-z_][A-Za-z0-9_]*/)) { t=substr(line,RSTART,RLENGTH); k=split(t,a,/[ :]+/); n=a[k]; if (length(n)>=3 && !(("C" n) in s)) { s["C" n]=1; print "C\t" n } }
    if (match(line,/\$var: *&?[A-Za-z0-9_]+ +[A-Za-z_][A-Za-z0-9_]*/)) { t=substr(line,RSTART,RLENGTH); k=split(t,a,/[ :]+/); n=a[k]; if (length(n)>=3 && !(("C" n) in s)) { s["C" n]=1; print "C\t" n } }
    gsub(/"([^"\\]|\\.)*"/," ",line);
    while (match(line,/[A-Za-z_][A-Za-z0-9_]*/)) { id=substr(line,RSTART,RLENGTH); pre=(RSTART>1)?substr(line,RSTART-1,1):" "; line=substr(line,RSTART+RLENGTH);
      if (pre=="$"||pre=="@") continue;
      m=split(id,p,"_"); for (i=1;i<=m;i++) { w=tolower(p[i]); if (length(w)>=4 && w ~ /^[a-z]+$/ && !(("D" w) in s)) { s["D" w]=1; print "D\t" w } } }
  }' "$f"; done < $T/files | sort | uniq -c | awk '{c=$1; k=$2; n=$3; if (k=="C" && c>=2) printf "C\t%d\t%s\n", c, n; if (k=="D" && c>=5) printf "D\t%d\t%s\n", c, n}' > $T/CD
{ while read x; do printf '%s\0' "$x"; done < $T/A
  while read x; do printf '%s\0' "$x"; done < $T/B
  grep '^C' $T/CD | sort -k2,2n -k3,3r | while IFS='	' read k c n; do printf '%s\0' "$n"; done
  grep '^D' $T/CD | sort -k2,2n -k3,3r | while IFS='	' read k c n; do printf '%s\0' "$n"; done
}
rm -rf $T
```

Measured gain of dictionary 1 on the tier 1 text of `convert.vtra` (names in uid order, file name and tool line): 780 bytes raw to 308 bytes with dictionary 1, against 338 bytes without a dictionary (-8.9 percent; names of std modules that are not in the dictionary gain little). `RTX2` with `dict_id 2` gains a further 5.1 percent over priming with dictionary 1 alone (1228 to 1165 bytes; 1285 bytes without any dictionary). The recovery text of `convert.vtra` is 1473 bytes in all (MEASURED by the prototype toolchain with the reference VLZ): tier 1 text 780 B raw to 308 B, tier 2 text 2617 B raw to 1165 B ([`../dcvbf/16-test-vectors-and-worked-example.md`](../dcvbf/16-test-vectors-and-worked-example.md) Section 6).

## 9.7 Normative reference encoder

A conforming **reference encoder** produces exactly the bytes below for the same input, parameters and dictionary. Other encoders may write any valid stream, but a sealed build that needs reproducible stored bytes uses the reference encoder.

| Rule | Statement |
| :--- | :--- |
| parameters | text: `lc 3, lp 0, pb 0`; binary sections: `lc 0, lp 0, pb 0`; window: matches are searched up to distance `65536` (positions counted over dictionary plus output) |
| candidates | at position `i`, `avail = min(273, bytes left)`. **Repeat candidates**: for `k = 0..3`, distance `rep_k + 1` if it is at most `i`; the length is the common prefix length with the data at `i`; the best repeat is the longest, ties to the smallest `k`; a repeat of length below 2 is none. **Normal match**: over all earlier positions with the same first two bytes, the longest common prefix; ties to the **smaller distance**; a length-2 match is allowed only when its distance is at most 128; a match below length 2 is none |
| decision | if a repeat exists and (there is no normal match or `R + 1 >= M`, with `R` the repeat length and `M` the normal match length) emit the repeat; else if a normal match exists emit it; else if the byte at `i` equals the byte at distance `rep0 + 1` (and `rep0 + 1 <= i`) emit a **short rep**; else emit a literal. The parse is greedy: no lazy matching, no optimal parsing |
| order of effects | a match sets `rep3 = rep2; rep2 = rep1; rep1 = rep0; rep0 = distance - 1`; a repeat moves the chosen `rep_k` to the front; a short rep leaves the reps; literal and short rep emit one byte |
| termination | the range coder is finished as in Section 9.3 |

Any data structure may be used to find the same matches (the definition is semantic). The reference parse is about 5 percent larger than the optimal parse of `xz` on text.

## 9.8 Decoder limits

| Limit | Value | Error |
| :--- | :--- | :--- |
| output bound | `raw_len` must equal the declared section size and be at most `2^31 - 1` | `V1.13` |
| ratio bound | `raw_len / stored_len` at most 1024 (DCVBF: `raw_len / enc_len`) | `V1.13`; DCVBF `ERR_DCV_RESOURCE_LIMIT` |
| memory | the history buffer is the output plus the dictionary (at most `raw_len + 8780`); model state is at most `(0x300 << 4) + 12288` 16-bit probabilities (about 50 KiB for `lc 3`) | |
| input | virtual bytes at most 5; the encoded stream is not read twice | |

## 9.9 Test vectors (COMPUTED with the private reference implementation, decoded back)

All with `props 0x03` unless stated; `dict_id 0` unless stated.

| Input | Raw | Stream (hex) | Bytes |
| :--- | -: | :--- | -: |
| empty | 0 | `03 00 00` | 3 |
| `a` | 1 | `03 00 01 30 80` | 5 |
| `aaaa` | 4 | `03 00 04 30 e9 80` | 6 |
| `abcabcabc` | 9 | `03 00 09 30 99 4d da 66` | 8 |
| `sum_to NUL n NUL acc NUL i NUL demo_sum.vtra NUL` | 29 | `03 00 1d 39 9e 35 2e 19 09 40 16 a7 f3 d0 df cf a3 07 f9 e7 7b f4 67 ae 96 41 71 94 d2 a6 df a0` | 32 |
| the same with `dict_id 1` (dictionary 1, 8780 bytes) | 29 | `03 01 1d 89 9b db 0b 64 60 64 f2 b4 5e ac 9b c4 4f a7 62 30 c5 c7 e9 77 28 58 5d f0` | 28 |
| `31 00 20 00` with `props 0x6e` (`lc 2, lp 2, pb 2`) | 4 | `6e 00 04 18 80 00` (the last byte is kept: 6 trailing zero bytes of the coder output, 5 stripped) | 6 |
| `FLOW` of `demo_sum` (25 bytes, `props 0x00`) | 25 | `00 00 19 0c 07 44 23 fd b1 d5 7a 58 6a b6 59 06 9d ff fa c9 96 0f 38 27 a6 20` | 26 (larger than raw, so the section stays uncompressed) |

Hand check of the first symbol of the stream for `a`: state 0, `pos 0`, `posState 0`: `isMatch[0]` has probability 1024, `bound = (0xFFFFFFFF >> 11) * 1024 = 0x7FFFFC00`; the bit is 0 (literal), so `range = 0x7FFFFC00` and the probability becomes `1024 + (2048 - 1024 >> 5) = 1056`; the literal context is `prev >> 5 = 0`, probabilities at offset 0 of the literal array, eight bits of `0x61` are coded most significant first with the bit-tree index `m`. A decoder test must reproduce the table above.

## 9.10 The canonical text stream of DCVBF

The recovery text is one canonical layout of NUL-terminated strings, **split at the tier boundary into two VLZ streams** (`RTX1`, tier 1, `dict_id 1`; `RTX2`, tier 2, `dict_id 2`, primed with the `RTX1` plaintext); names are stored in uid order, plain, not sorted, not front coded (MEASURED over 127 std modules: 50,050 bytes in uid order against 64,641 sorted plus index and 60,468 sorted and front coded plus index). The segments and the decode order are in [`../dcvbf/6-recovery-payload-sections.md`](../dcvbf/6-recovery-payload-sections.md) and [`../dcvbf/7-recovery-encryption-and-key-wrapping.md`](../dcvbf/7-recovery-encryption-and-key-wrapping.md). Price of the tier boundary for `convert.vtra`: 1473 bytes for two primed streams (308 + 1165) against 1448 for one single stream with dictionary 1 (+1.7 percent; MEASURED by the prototype toolchain; one stream without any dictionary: 1510 bytes).

# 10. UVCF Bulk Compression & 64-Bit Word Stream Sizing

1. **8-Byte Header Factoring (`../../conventions/unified-value-container-format.md`)**: Large homogeneous payloads—`CNST(4)`/`DATA(5)` bulk pools, tensors, weights, images, audio, `INOD(16)`/`ELNK(41)` flat DAG arrays, `RTX1(58)`/`RTX2(59)` text runs, and `FPAY(20)` blobs—are stored as UVCF homogeneous runs `[Count Header:32 (run_meta:16 | B:16) | Value Header:32 (mode, domain, subtype, flags, N)] + K` in `B` bits `+ K * N` payload bits. This eliminates per-element headers completely (0 bytes per element beyond the 8-byte run header + `K` count).
2. **`run_meta` Compression, Encryption & Seal Wrappers**:
   - Bit 5 `compressed=1`: payload is wrapped as `[codec:16][raw_length:64][frame]` using the VVM codec catalog: Zstd, VLZ (`dict_id=0/1/2`, Section 9), LZ4, and neural codecs. Decoders enforce the `raw_length` pre-allocation bound and the `1024×` decompression ratio cap (`V1.13` / `ERR_DCV_RESOURCE_LIMIT`).
   - Bit 6 `encrypted=1` and bit 7 `sealed=1`: compose with compression in the canonical order (compress before encrypt, Section 4).
3. **64-Bit Bytecode Runs**: Unified 64-bit VBF/DCVBF word streams (`[Byte 7 Classifier:8 | Bytes 6..4 Header:24 | Bytes 3..0 Payload/IDs:32]`) are framed as UVCF `Domain 26` subtype `3` (`N = 64`), factoring the container header once per run instead of per 8-byte word.

# 11. Cross-Links

[`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) · [`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) · [`5-function-bodies-ssa-and-control-flow.md`](5-function-bodies-ssa-and-control-flow.md) · [`9-canonical-form-and-determinism.md`](9-canonical-form-and-determinism.md) · [`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md) · [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) · [`18-worked-example.md`](18-worked-example.md) · [`20-conformance-and-test-plan.md`](20-conformance-and-test-plan.md) · [`21-security-considerations.md`](21-security-considerations.md) · [`../dcvbf/7-recovery-encryption-and-key-wrapping.md`](../dcvbf/7-recovery-encryption-and-key-wrapping.md) · [`../seal/2-cryptographic-design.md`](../seal/2-cryptographic-design.md)
