# VVM BYTECODE & `.vmar` IMAGE FORMAT

- **NOTE**: This file is the platform-level description of the executable image the VVM consumes: the `.vmar` container (the analogue of a `.class` file plus the `.jar` manifest, in one file), the 32-bit instruction word formats, the constants, the function and metadata tables, and the textual form `.vasm`. The instruction table itself is in [`3-instruction-set-reference.md`](3-instruction-set-reference.md); loading and verification are in [`4-loading-linking-verification-and-initialization.md`](4-loading-linking-verification-and-initialization.md).
- **NOTE (execution mode field, added)**: header offsets `100` (`exec_mode`) and `101` (`exec_profile`) are defined by [`37-vbf-executor-execution-modes-and-tiering.md`](37-vbf-executor-execution-modes-and-tiering.md) Section 2 (DESIGN, not yet written by any tool); absent (zero) means `auto`, so existing images stay valid. Until a loader implements the field the reserved bytes must stay zero.
- **NOTE (execution mode field, status)**: **IMPLEMENTED** in `vetra/platform/vvm/image/header.vtra` (`VvmHeader.exec_mode`, `exec_profile`; value above four and profile above three are refused with the reasons 12 and 13, bytes `102` and `103` stay zero with the reason 11) and in the VBF reader for the optional section kind `44` `XMOD` (`vbf_read` keeps the payload in `VbfModule.xmod_bytes`, the container name table knows `XMOD`, `vbf_ext_attach` writes it). A producer tool that sets the field (`vbf_pack --exec-mode=`) is open.
- **NOTE (alignment)**: the normative sources are `docs/.vetra/platform/vvm/interpreter/spec/container_format.md` and `spec/instruction_set.md` (implemented) and [`../engines/interpreter-engine.md`](../../engines/interpreter-engine.md) Sections 19 and 20 (design text). Where the implemented container deviates from the design text the implemented layout is given and the deviation marked. The serialization owner of the design text is [`../std/core/std-serialization-and-marshal-library.md`](../../std/core/std-serialization-and-marshal-library.md) (`$std::marshal`); until it exists the container code is self-contained.
- **NOTE (status marks)**: **IMPLEMENTED** = built and tested in `vetra/platform/vvm/interpreter`; **DESIGN** = specified elsewhere, not built; **PLATFORM** = defined by this documentation set.

## Table of Contents

1. [Image Model](#1-image-model)
2. [The Header (128 Bytes)](#2-the-header-128-bytes)
3. [Section Table](#3-section-table)
4. [Sections in Detail](#4-sections-in-detail)
5. [Instruction Words and Formats](#5-instruction-words-and-formats)
6. [Constants, Globals and Data](#6-constants-globals-and-data)
7. [Function Table and Per-Function Tables](#7-function-table-and-per-function-tables)
8. [Integrity: Checksums, Digests and Signatures](#8-integrity-checksums-digests-and-signatures)
9. [Profiles and Flags](#9-profiles-and-flags)
10. [Determinism of the Image](#10-determinism-of-the-image)
11. [The `.vasm` Text Form](#11-the-vasm-text-form)
12. [Packaging Beyond One Module](#12-packaging-beyond-one-module)
13. [Deviations from the Design Text](#13-deviations-from-the-design-text)
14. [Worked Example: Anatomy of a Small Image](#14-worked-example-anatomy-of-a-small-image)
15. [Cross-Links](#15-cross-links)

---

# 1. Image Model

## 1.1 One file, one module

A `.vmar` holds exactly one *module*: a set of functions, the constants and globals they use, a read-only data image, and the metadata tables the verifier, the tiers and the debugger need. The file is little-endian and self-describing; a loader needs nothing else to verify it.

| Aspect | `.vmar` | Java analogue |
| :--- | :--- | :--- |
| Unit | one module (functions, constants, globals, data) | one `.class` file |
| Entry point | `entry_fn_id` in the header | `Main-Class` in the manifest plus `main` |
| Dependencies | a count in `META` (names resolved by the VRE module path; multi-module linking is DESIGN) | constant-pool class references resolved by the class loader |
| Integrity | CRC-32C per section, SHA-256 of code, SHA-256 of content, optional signature chain | `.jar` signing, class-file checksum is absent |
| Profile data | optional sections (`ICHINTS`, `OSRMAP`) from a previous run | CDS/AppCDS archive |
| Debug data | `LINES`, `DBGSCOPE`, `SRC` | `LineNumberTable`, `SourceFile` |

## 1.2 Naming

| Name | Meaning |
| :--- | :--- |
| `.vmar` | the image file (magic `VMAR`) |
| `.vasm` | the text form of bytecode (assembler input, disassembler output) |
| module | the content of one `.vmar` |
| function id | index into the `FUNCS` table; also the target of `CALL_DIRECT` |
| word | one 32-bit little-endian instruction unit |

---

# 2. The Header (128 Bytes)

All multi-byte fields are little-endian.

| Offset | Size | Field | Rule |
| --: | --: | :--- | :--- |
| 0 | 8 | `magic` | `56 4D 41 52 0D 0A 1A 00` (`VMAR`, CR, LF, Ctrl-Z, NUL: detects text-mode corruption) |
| 8 | 2 | `isa_rev` | `1`; a loader refuses a higher revision; `0` is rejected |
| 10 | 2 | `profile_mask` | bit 0 integer (P0), bit 1 object (P1), bit 2 runtime (P2), bit 3 floating point (PF); must be non-empty |
| 12 | 4 | `flags` | bit 0 `HAS_PROFILE_DATA`, 1 `SIGNED`, 2 `HAS_DEBUG`, 3 `CHECKED_PROFILE`, 4 `USES_WIDE`; bits 5 and above undefined (must be zero) |
| 16 | 4 | `header_size` | `128` |
| 20 | 4 | `section_count` | at most `16` |
| 24 | 8 | `file_size` | must equal the file length |
| 32 | 32 | `code_sha256` | SHA-256 over the `CODE` payload |
| 64 | 32 | `content_sha256` | SHA-256 over header bytes `0..15`, header bytes `96..111`, then for every section except `SIG` in table order: `kind (u32)`, `size (u64)`, `payload` |
| 96 | 4 | `entry_fn_id` | function id of the entry point |
| 100 | 4 | reserved | zero |
| 104 | 8 | `arena_hint` | suggested guest arena size in bytes (a hint, never a limit) |
| 112 | 16 | reserved | zero |

Properties:

1. Header bytes `16..95` and `112..127` do not enter `content_sha256` directly (they hold sizes and the digests themselves); they are validated by the structural checks of the `header` verifier check, and the section table is covered through the per-section `kind` and `size` that enter the digest.
2. `content_sha256` excludes the `SIG` section so that a signature can be attached to an already hashed image.
3. Reserved bytes must be zero; the verifier rejects non-zero reserved bytes so that a future revision can assign them without ambiguity.

## 2.1 Flag semantics

| Flag | Bit | Meaning | Consumer |
| :--- | :-: | :--- | :--- |
| `HAS_PROFILE_DATA` | 0 | `ICHINTS` and profile-derived `OSRMAP` hints from an earlier run are present | tier policy (pre-seeding) |
| `SIGNED` | 1 | a `SIG` section follows the signature chain contract | verifier; the implemented build rejects it (no verifier for signatures) |
| `HAS_DEBUG` | 2 | `LINES` (and optionally `DBGSCOPE`, `SRC`) are present | debugger, trap diagnostics |
| `CHECKED_PROFILE` | 3 | functions default to the CHECKED variant (shift range, overflow checks per profile) | machine |
| `USES_WIDE` | 4 | some function uses `WIDE` | verifier (per-function flag must agree) |

---

# 3. Section Table

At offset `128`, `section_count` entries of 32 bytes:

| Offset | Size | Field |
| --: | --: | :--- |
| 0 | 4 | `kind` (u32) |
| 4 | 4 | `flags` (u32) |
| 8 | 8 | `offset` (u64) |
| 16 | 8 | `size` (u64) |
| 24 | 4 | `crc32c` (u32): CRC-32C (reflected polynomial `0x82F63B78`) of the payload |
| 28 | 2 | `align_log2` (u16): `4` in written files (16-byte alignment) |
| 30 | 2 | reserved |

Rules checked by the `header` check of the verifier:

| Rule | Failure family |
| :--- | :--- |
| kinds strictly ascending, each in `1..16` | order, kind |
| offsets 16-byte aligned | align |
| payloads lie inside the file, behind the table, and do not overlap | bounds |
| padding bytes are zero | structure |
| the file ends at the end of the last payload | file size |
| required sections present: `CODE`, `FUNCS` | no code, no functions |
| each section's `crc32c` matches | CRC |

---

# 4. Sections in Detail

| Kind | Name | Payload (as implemented) | Status |
| :-: | :--- | :--- | :-: |
| 1 | `CODE` | function bodies as 32-bit words; each function 16-byte aligned; padding words are `NOP` or `ILLEGAL`; size is a multiple of 4 | IMPLEMENTED |
| 2 | `CONSTS` | 16-byte entries (Section 6.1); size a multiple of 16 | IMPLEMENTED |
| 3 | `TYPES` | type descriptors; opaque to the integer profile | DESIGN |
| 4 | `FUNCS` | 48-byte function entries (Section 7.1); size a multiple of 48 | IMPLEMENTED |
| 5 | `EXC` | exception and defer tables (Section 7.2) | IMPLEMENTED (structure checked) |
| 6 | `REFMAP` | reference bitmaps at safepoints (Section 7.3) | IMPLEMENTED |
| 7 | `LINES` | bytecode offset to source span (Section 7.4) | IMPLEMENTED |
| 8 | `ICHINTS` | inline-cache hints from a previous run | DESIGN (opaque) |
| 9 | `OSRMAP` | per-loop live-register maps (Section 7.5) | IMPLEMENTED |
| 10 | `SIG` | signature chain | DESIGN (rejected) |
| 11 | `STRTAB` | length-prefixed strings referenced by byte offset | IMPLEMENTED |
| 12 | `DBGSCOPE` | scope descriptors for debug information and deoptimization | DESIGN (opaque) |
| 13 | `SRC` | embedded source text | DESIGN (opaque) |
| 14 | `DATA` | read-only image copied to arena offset `0` | IMPLEMENTED |
| 15 | `GLOBALS` | 32-byte global entries (Section 6.2) | IMPLEMENTED |
| 16 | `META` | module name, producer, dependency count | IMPLEMENTED |

The design text lists the logical sections as `code`, `consts`, `types`, `functions`, `exception tables`, `ref bitmaps`, `debug line table`, `inline-cache hints`, `osr map`, `signature`; the implemented container adds `STRTAB`, `DBGSCOPE`, `SRC`, `DATA`, `GLOBALS` and `META` as concrete kinds.

## 4.1 STRTAB

Entries are `len (u32)` followed by `len` bytes; they are referenced by *byte offset into the section*. A function name or global name that is not a valid `STRTAB` entry is a header or consts failure.

## 4.2 META

Holds the module name, the producer string (compiler identity, never a path or time) and the dependency count. The producer string is part of the deterministic image, so it is fixed text per compiler build, not per invocation.

## 4.3 DATA

The read-only image copied to arena offset `0` at load. String constants point into it (`payload` is the `DATA` offset, a NUL follows the bytes). Stores into this region trap (`oob`, message `memory`).

---

# 5. Instruction Words and Formats

## 5.1 Word layout

All words are 32-bit little-endian; bits `31..24` hold the opcode.

| Format | Fields | Notes |
| :--- | :--- | :--- |
| `ABC` | `A[23:16] B[15:8] C[7:0]` | registers or immediates |
| `ABx` | `A[23:16] Bx[15:0]` | `Bx` unsigned (constant index, trap reason, loop id) or signed (`LOAD_IMM`, short branches, in words) |
| `Ax` | `Ax[23:0]` | signed jump offset in words, or the function index of `CALL_DIRECT` |
| `NONE` | no operands | the low 24 bits must be zero |

## 5.2 Extension words

| Extension | Content | Used by |
| :--- | :--- | :--- |
| `X32` | raw 32 bits: signed byte offset of `LOAD_X`/`STORE_X`; branch offset of fused compare-and-branch; inline-cache index of `LOAD_GLOBAL` (`0xFFFFFFFF` = none) | `LOAD_X`, `STORE_X`, `CMP_*_JMP`, `LOAD_GLOBAL` |
| `XCALL` | `[31:16]` call window base `W`, `[15:8]` result count `nret` (0..2), `[7:0]` flags (zero in this profile) | `CALL_DIRECT`, `CALL_NATIVE`, `CALL_INDIR`, `CALL_METHOD`, `TAILCALL`, `SPAWN_RTN`, `NEW_CLS` |

Order: `X32` first, then `XCALL`. Branch offsets count words from the word after the *whole* instruction (extension and `WIDE` words included) and must land on an instruction start.

## 5.3 WIDE

The word `0xFF000000` prefixes a widenable (`ABC` or `ABx`) instruction: `[WIDE][instruction word][XHI][remaining extension words]` with `XHI = hiA | hiB<<8 | hiC<<16`, top byte zero. Register fields become 16 bits; a high byte is allowed only for a field that is a register (for `ABx` only `A`). The sequence is `W + 2` words long (`W` = length of the base instruction). A function that uses `WIDE` must carry the `USES_WIDE` function flag (and the header flag). In a `WIDE` function the last register (`nregs - 1`) is the scratch register and may not be written; without `WIDE` a frame has at most 255 registers (`v255` does not exist). The "no register" value of an optional operand is `0xFF`, or `0xFFFF` when widened.

| Limit | Value |
| :--- | :--- |
| registers per frame without `WIDE` | `255` |
| registers per frame with `WIDE` | `65535` |
| call window plus callee frame | `<= 65535` registers |
| words per function (verifier limit) | `1,048,576` |
| basic blocks per function (typestate) | `8192` |
| typestate budget | `blocks * nregs <= 8,388,608` |
| `CONSTS` entries (compiler limit) | `65,536` |
| `EXC` entries per function | `4096` |
| functions | limited by `fn_id` (u32) and the table size |

---

# 6. Constants, Globals and Data

## 6.1 CONSTS entries

16 bytes: `kind u8, cap_class u8, argc u8, nret u8, aux u32, payload u64`.

| Kind | Meaning | `aux` | `payload` |
| :-: | :--- | :--- | :--- |
| 0 | `i64` | 0 | value |
| 1 | `u64` | 0 | value |
| 2 | `f64` | 0 | bits |
| 3 | `f32` | 0 | bits in the low 32 |
| 4 | string | length in bytes | `DATA` offset; a NUL byte follows |
| 5 | binary | length | `DATA` offset |
| 6..10 | descriptors of other profiles (function descriptor, type descriptor, `$vmem` array coordinate, ...) | profile-defined | profile-defined |
| 11 | native | native id | `cap_class`, `argc`, `nret` in the fixed bytes of the entry |

The design text lists pool entries as `i64`, `u64`, `f64`, `f32`, string handle, `$bin`, function descriptor, type descriptor and `$vmem` array coordinate. The implemented layout fixes the record size to 16 bytes (DEVIATION: variable pool entries are not used).

Kind checking is part of the verifier: `LOAD_CONST` of a string constant into an operand expecting `i64` is rejected (`consts` check, "constant kind does not match the consuming opcode").

## 6.2 GLOBALS entries

32 bytes: `name u32 (STRTAB offset), kind u32 (0 zero, 1 initialised), size u64, init_off u64 (DATA offset), pad`.

`LOAD_GLOBAL` yields the guest address of the global. The bytecode compiler uses one global (`g0`) for the whole `$buf` segment, with offsets laid out as the primitive compiler lays them out.

## 6.3 Natives

A native constant (kind 11) names a host service by id and states its capability class, argument count and result count. The loader compares the descriptor with the host table; a disagreement is rejected before execution (`native descriptor argc, nret or capability class disagrees with the host table`). The six natives of the implemented host are in [`8-native-interface-and-system-call-bridge.md`](8-native-interface-and-system-call-bridge.md).

---

# 7. Function Table and Per-Function Tables

## 7.1 FUNCS (48 bytes per function)

| Offset | Size | Field | Notes |
| --: | --: | :--- | :--- |
| 0 | 4 | `fn_id` | must equal the position in the table |
| 4 | 4 | `name` | `STRTAB` offset |
| 8 | 4 | `code_off` | in words, inside `CODE` |
| 12 | 4 | `code_len` | in words, at least 1, at most `1,048,576` |
| 16 | 2 | `nregs` | frame size |
| 18 | 1 | `argc` | `<= nregs` |
| 19 | 1 | `nret` | `0..2` |
| 20 | 4 | `flags` | 1 `ASYNC`, 2 `CHECKED`, 4 `USES_WIDE`, 8 `HAS_DEFER`, 16 `LEAF`, 32 `ADDR_TAKEN_REGS`; other bits must be zero |
| 24 | 4 | `ic_count` | number of inline-cache slots the function owns |
| 28 | 4 | `exc` | byte offset into `EXC`, `0xFFFFFFFF` = none |
| 32 | 4 | `line` | byte offset into `LINES` |
| 36 | 4 | `refmap` | byte offset into `REFMAP` |
| 40 | 4 | `dbgscope` | byte offset into `DBGSCOPE` |
| 44 | 4 | `osr` | byte offset into `OSRMAP` |

Function starts are 16-byte aligned, functions are in ascending, non-overlapping code order.

| Function flag | Effect |
| :--- | :--- |
| `ASYNC` | the function may suspend (`AWAIT`, `YIELD`); compiled code is never inlined across it |
| `CHECKED` | shifts with a count outside `0..63` trap; checked arithmetic per profile |
| `USES_WIDE` | register fields may be 16 bits; last register is scratch |
| `HAS_DEFER` | the function pushes defer entries (P1) |
| `LEAF` | no calls (tier hint) |
| `ADDR_TAKEN_REGS` | the function uses `LEA_REG`; the registers whose address is taken are pinned `I64` by the verifier |

## 7.2 EXC

Per function: `count u32`, then 16-byte records `pc_lo u32, pc_hi u32, handler_pc u32, kind u8, depth u8, pad`. Entries are sorted by start, then by end descending (so inner ranges follow outer ones), properly nested, handlers outside their own range, kinds `0..2`, at most `4096` entries, and the `depth` field equals the nesting depth. Pc values are word indexes inside the function.

## 7.3 REFMAP

Per function: `count u32`, then per safepoint `pc_delta` (unsigned LEB128) and `ceil(nregs/8)` bitmap bytes. Bit set means the register holds kind `REF` *before* the instruction. The verifier recomputes the bitmaps from the typestate and requires equality. The bytecode compiler emits a record at every call, native call, `SAFEPOINT`, `OSR_ENTRY` and back edge, with all-zero bitmaps (the integer profile has no references).

## 7.4 LINES

Per function: `count u32`, rows `pc_delta` (uleb), `file_delta` (sleb), `line_delta` (sleb), `col` (uleb), `flags u8`. Deltas keep the table small and deterministic. The bytecode compiler records statement lines when `HAS_DEBUG` is set; `--no-debug` leaves them out.

## 7.5 OSRMAP

Per function: `count u32`, records `loop_id u32, header_pc u32, nlive u32`, then `nlive` live entries `vreg u16, kind u8 (0 i64, 1 f64, 2 ref, 3 unit), ref u8` (the ref flag equals "kind is 2"). Each `OSR_ENTRY` has exactly one record; header pc and loop id must match; ids are unique; live registers are in range and have the kind the typestate has at that point.

---

# 8. Integrity: Checksums, Digests and Signatures

| Mechanism | Covers | Detects | Status |
| :--- | :--- | :--- | :-: |
| `crc32c` per section | the payload bytes | storage and transfer corruption | IMPLEMENTED |
| `code_sha256` | the `CODE` payload | tampering with instructions | IMPLEMENTED |
| `content_sha256` | header parts plus all sections except `SIG` | tampering with any content | IMPLEMENTED |
| `SIG` signature chain | `content_sha256` | origin and tampering | DESIGN; `SIGNED` images are rejected by the implemented build |

The tool `vmtool rehash in out` recomputes checksums of an edited image, which makes hand-edited images testable; the `.vasm` assembler can emit deliberate corruptions to build reject cases (Section 11). The two digests are computed with an independent oracle (`sha256sum`) in the awk assembler so that agreement with the Vetra implementation is a real cross-check.

A signature chain is a PLATFORM-level need that the interpreter document only mentions; its format (algorithm, certificate encoding, revocation) is **PENDING CONVENTION (R6-VVM-06)** and belongs to the security design in [`10-security-sandboxing-and-capabilities.md`](10-security-sandboxing-and-capabilities.md).


**Design resolution of R6-VVM-06 (code sealing set)**: the `SIG` section (kind 10) payload is a complete **seal metadata block** (suite, canonical manifest, signature records) in `sign` mode whose single `EXTERNAL_REF` section carries this image's `content_sha256` (which excludes `SIG`); `SIGNED` set implies `SIG` present and vice versa; Ed25519 pure signatures verified strictly; trust comes from the trust store, never from the key inside the image. No `isa_rev` change is needed. Byte layout: [`../seal/3-container-format.md`](../seal/3-container-format.md) Section 8.1; algorithms: [`../seal/2-cryptographic-design.md`](../seal/2-cryptographic-design.md). The implemented build still rejects `SIGNED` images. A fully encrypted image is a sealed container (magic `VSEAL`) that wraps the `.vmar`, not a `.vmar` with a flag.
---

# 9. Profiles and Flags

| Profile | Bit | Content | Status |
| :-: | :-: | :--- | :-: |
| P0 | 0 | integer: moves, integer arithmetic and bitwise, branches, direct and native calls, safepoints, OSR markers, traps; 55 opcodes | IMPLEMENTED |
| P1 | 1 | objects, closures, defer, panic, checked arithmetic, `DIV`/`REM`, switch table, indirect calls, guards, inline caches; 27 rows | DESIGN |
| P2 | 2 | state machines, `$tc`, channels, pipelines, `$vmem` ops, vectors, tensors, atomics; 28 rows | DESIGN |
| PF | 3 | floating point; 14 rows (gated on float support in the toolchain) | DESIGN |
| INT | none | quickened and fused opcodes; never legal in a container; 9 rows | internal |

A loader refuses a module that needs a profile it did not build in (`profile` check). The implemented machine builds the integer profile only; a `profile_mask` with any other bit is rejected as "needs a profile this build does not implement". An opcode of a profile missing from the mask is rejected even if the profile is built.

---

# 10. Determinism of the Image

| Property | How it is ensured |
| :--- | :--- |
| Byte-identical builds | no clock, path, host name, address or random value enters the image; the writer is canonical (sorted sections, zero padding) |
| Canonical form | `vmtool canon in out` reads and rewrites; a canonical container comes out byte identical |
| Independent writers | the Vetra writer and the awk assembler must agree byte for byte (layer `container`) |
| Far-branch mode | conditional branches whose 16-bit offset does not reach make the function compile again in far mode, deterministically |
| Producer string | fixed per compiler build |

---

# 11. The `.vasm` Text Form

`.vasm` is the assembler input and the disassembler output; it is a *tool* format, not part of the image. It is described here in prose only.

## 11.1 Syntax rules

| Rule | Detail |
| :--- | :--- |
| Comments | `#` to end of line |
| Includes | `.include "file"` is expanded first |
| Mnemonics | those of the instruction table; a `.W` suffix selects the `WIDE` form (`ADD_I64.W v300, v1, v2`) |
| Operands | separated by commas or spaces; `->` before a branch target is optional |
| Registers | `vN` |
| Branch targets | labels `Name:` or absolute word indexes |

## 11.2 Directives

| Directive | Purpose |
| :--- | :--- |
| `.module "name" [isa N] [profile P0,P1 or mask=N]` | module header |
| `.flags profile_data, signed, debug, checked, wide, raw=N` | header flags |
| `.entry fn` | entry function |
| `.arena N` | `arena_hint` |
| `.padding illegal` | fill code padding with `ILLEGAL` instead of `NOP` |
| `.global name bytes N` or `.global name data "text"` | global entries |
| `.const name i64, u64, f64, f32 V` or `str, bin "text"` or `native name [cap N]` or `raw KIND AUX PAYLOAD` | constants |
| `.fn id or auto "name" nregs N argc N nret N [flags ...]` ... `.end` | function definition with optional overrides (`ic`, `exc`, `refmap`, `osr`, `codeoff`, `codelen`, `nameoff`, `rawflags`) |
| `.exc lo hi handler kind depth` | exception range |
| `.osrmap` with `.osr loop N header LABEL [live vN[:kind]...]` | manual OSR map |
| `.refmap` with `.ref LABEL or pc HEX` | manual reference map |
| `.line file line col` | line row |
| `.word HEX` | raw word |
| `.section KIND HEX` | replace a whole section |
| `.header field value` | override a header field |
| `.corrupt crc KIND, codesha, contentsha` | deliberate corruption for reject tests |

## 11.3 Operands by role

Registers `vN`; `LOAD_CONST v, =name or index`; `LOAD_GLOBAL v, name [, ic]`; `LOAD_X`/`STORE_X base, other, u8 or i8 or u16 or i16 or u32 or i32 or i64 or f32 or f64, offset`; `CALL_DIRECT fn, window W, nret N [, flags F]`; `CALL_NATIVE open or read or write or close or mmap or exit, window W, nret N` (the descriptor constant is created automatically); `OSR_ENTRY loop N [live ...]`; `RET [v [, v]]`.

## 11.4 What the assembler generates

Unless a manual directive is given, the assembler produces one `REFMAP` record (all-zero bitmap) per safepoint and one `OSRMAP` record per `OSR_ENTRY` (live list as written), sets `USES_WIDE` and `ADDR_TAKEN_REGS` from the code and always emits `META`. The attribute overrides and corruptions exist to build reject cases for the verifier tests.

---

# 12. Packaging Beyond One Module

A program of several modules needs a *container of containers* and a module path. The interpreter documents define neither; the following is the platform requirement and is deliberately minimal.

| Need | Java analogue | Status |
| :--- | :--- | :-: |
| group several `.vmar` files with a manifest (entry module, version, dependencies) | `.jar` with `META-INF/MANIFEST.MF` | **PENDING CONVENTION (R6-VVM-04)** |
| dependency resolution order | class path, module path | **PENDING CONVENTION (R6-VVM-04)**; the VRE owns resolution (`vre/`) |
| run-time image (all libraries pre-linked and pre-verified) | `jlink` runtime image, CDS archive | **PENDING CONVENTION (R6-VVM-04)** |
| profile-seeded restart | AppCDS, ReadyToRun | DESIGN: `HAS_PROFILE_DATA` plus `ICHINTS`/`OSRMAP` hints |

The package manager of the language (`registrar.pkg.yml`, [`../conventions/modules-and-package-manager.md`](../../conventions/modules-and-package-manager.md)) defines source-level packages; mapping a package to one or more `.vmar` files is a VRE and VDK concern.

**See also (VBF)**: a `.vmar` is a runnable, register-allocated image for one VVM, not a portable payload. The portable form that is lowered to native code on another OS or CPU, and from which a `.vmar` can be produced for the integer profile, is VBF: [`../vbf/2-relation-to-vir-vmar-and-conversions.md`](../vbf/2-relation-to-vir-vmar-and-conversions.md) (conversion table) and [`../vbf/3-container-header-and-section-table.md`](../vbf/3-container-header-and-section-table.md). VBF 2.0 is nameless (functions and globals are entity-table rows identified by uid, imports by the `core_hash` of the imported module and ordinals), so the `.vmar` `STRTAB` names of a lowered image come from the build's symbol table or from DCVBF, never from the VBF module; `call.imp` and `iaddr` no longer exist in VBF (an imported function is called with `call`, R14-VBF2-06).

---

# 13. Deviations from the Design Text

| # | Design text (interpreter engine Sections 19, 20) | Implemented container |
| :-: | :--- | :--- |
| 1 | pool entries listed by kind | fixed 16-byte `CONSTS` records |
| 2 | per-function table layouts not fixed | layouts of Section 7 |
| 3 | `content_sha256` input not defined | header bytes `0..15` and `96..111`, then all sections except `SIG` in table order with `kind` and `size` |
| 4 | frames of `64 KiB` heap segments, `v255` scratch | one register stack, `v255` does not exist without `WIDE` (see [`1-architecture-and-goals.md`](1-architecture-and-goals.md) Section 10) |
| 5 | `SIG` verified | `SIGNED` images rejected |
| 6 | profile data persisted | `ICHINTS`, `DBGSCOPE`, `SRC` opaque |
| 7 | 95 opcode rows assigned by the document | 95 rows `D` plus 38 rows `P` (assigned by the implementation inside slots the document leaves open, pending ratification as revision 1) |

---

# 14. Worked Example: Anatomy of a Small Image

A program whose `main` returns 42 compiles to a module with one function. The layout (offsets in bytes; sizes depend on the compiler build and are shown symbolically):

```text
0x000  header (128 bytes): magic, isa_rev=1, profile_mask=0x0001, flags=HAS_DEBUG,
                           header_size=128, section_count=N, file_size, code_sha256, content_sha256,
                           entry_fn_id=0, arena_hint
0x080  section table: N entries of 32 bytes (kinds ascending)
       CODE      one function: SAFEPOINT; LOAD_IMM v0, 42; RET v0
       CONSTS    empty or shared i64 constants
       FUNCS     one 48-byte entry: fn_id 0, name -> STRTAB, nregs, argc, nret=1
       REFMAP    one record per safepoint (all-zero bitmaps)
       LINES     statement lines of the source
       STRTAB    "main"
       DATA      string literals (possibly empty)
       GLOBALS   the buffer segment entry g0
       META      module name, producer, dependency count 0
```

Reading it back:

| Step | Check | Result |
| :-: | :--- | :--- |
| 1 | magic and `file_size` | accepted |
| 2 | section kinds ascending, 16-byte aligned, CRCs | accepted |
| 3 | `FUNCS` entry 0: code range inside `CODE`, aligned | accepted |
| 4 | opcode check: `SAFEPOINT`, `LOAD_IMM`, `RET` defined in P0 | accepted |
| 5 | `RET` operands match `nret = 1` | accepted |
| 6 | `REFMAP` has exactly one record for the one safepoint | accepted |
| 7 | typestate: `v0` is `I64` at `RET` | accepted |

The entry returns 42; the process exit status is 42. Running the same image under `vmtool run --diag` prints nothing extra; under a poisoned instruction (`--poison fn:pc`) the machine traps with reason `illegal` and exit status 1.

---

# 15. Cross-Links

[`1-architecture-and-goals.md`](1-architecture-and-goals.md) · [`3-instruction-set-reference.md`](3-instruction-set-reference.md) · [`4-loading-linking-verification-and-initialization.md`](4-loading-linking-verification-and-initialization.md) · [`14-versioning-and-compatibility.md`](14-versioning-and-compatibility.md) · [`../engines/interpreter-engine.md`](../../engines/interpreter-engine.md) · [`../std/core/std-serialization-and-marshal-library.md`](../../std/core/std-serialization-and-marshal-library.md)
