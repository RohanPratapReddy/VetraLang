# VBF WORKED EXAMPLE: SOURCE, `.vbfs`, ANNOTATED BYTES AND THE REAL `convert.vtra` MODULE

- **NOTE**: Two complete examples of VBF 2.0. (1) The small module `demo_sum` as the **156-byte file**: source, lowered text (`.vbfs`, SDO form), every byte annotated by field, every hash with its input. (2) A second function, `clib_digit_value` (10 blocks, 15 instructions, 61 `FLOW` bytes), annotated byte by byte, and the summary of the real module `convert.vtra` (22 functions, 1725 bytes): section sizes, a per-function table, the measured sizes against the first-draft numbers (3649 bytes to 1725 bytes) and the ablation table.
- **NOTE (where the values come from)**: the file bytes and the text come from the **prototype toolchain** `tools_v2` (encoder, an independent decoder that reads bytes only, assembler, VLZ codec, interpreter check); its results file is `.dmp/.oth/round4/v2/results.md` (77 proofs, 0 failures). The prototype reproduced the `demo_sum` file of the format contract byte for byte. The hashes of Section 5 were **recomputed for this file** with `printf`, `xxd` and `sha256sum` (the shell method of [`../seal/9-test-vectors-and-worked-example.md`](../seal/9-test-vectors-and-worked-example.md) Section 8) and agree with the prototype; Section 9 states which value was checked by which tool. The tools are private host-only scratch outside the repository; nothing in this file is produced by a compiler under `vetra/`.
- **NOTE (labels)**: **COMPUTED** is a byte string or number produced by the prototype encoder from the specification; **MEASURED** is a number produced by the prototype toolchain on the real module `convert.vtra`; **CONTRACT** is a number stated in the format contract that the prototype reproduced. No number in this file is an ESTIMATE any more. The two VLZ sizes of the contract (684 and 1003 bytes) were **not** reproduced and are replaced by the measured 808 and 1127 bytes (Section 8.3).
- **NOTE (assumptions)**: the module is produced at `-O1` in the `$release` profile: wrapping arithmetic, no debug data, no names anywhere (plain VBF holds none), uids ASSIGNED by the canonical traversal.

## Table of Contents

1. [The Source](#1-the-source)
2. [The Module in `.vbfs`](#2-the-module-in-vbfs)
3. [Derivation of the Sections](#3-derivation-of-the-sections)
4. [The File, Byte by Byte](#4-the-file-byte-by-byte)
5. [The Hashes](#5-the-hashes)
6. [What the Verifier Checks on This Module](#6-what-the-verifier-checks-on-this-module)
7. [A Second Worked Function: `clib_digit_value`](#7-a-second-worked-function-clib_digit_value)
8. [The Real Module `convert.vtra`](#8-the-real-module-convertvtra)
9. [Verification Status](#9-verification-status)
10. [Lowering Sketch](#10-lowering-sketch)
11. [Unified 64-Bit Word Framing and UVCF Mapping](#11-unified-64-bit-word-framing-and-uvcf-mapping)
12. [Cross-Links](#12-cross-links)

---

# 1. The Source

```vetra
$module: demo_sum;

$fn:"sum_to"(i32 n) -> i32 {
    $var: i32 acc <- 0;
    $var: i32 i <- 0;
    while (i < n) {
        acc += i;
        i += 1;
    }
    $ret acc;
}

$export: { $fn: { sum_to } }
```

The file is 201 bytes (SHA-256 `7239516857f45446dab38bc9bc6df1005191f6d32b079b63b3c4fa9d2c5a7bb0`). The source uses the alias spellings `i32` and `while`; the canonical text of the recovery sections writes `int32` and `$while` ([`../dcvbf/16-test-vectors-and-worked-example.md`](../dcvbf/16-test-vectors-and-worked-example.md)). The control flow is one loop; the front end has already turned it into a CFG. The module name `demo_sum` and the export name `sum_to` appear **nowhere** in the VBF file: they are facts of the recovery sections.

# 2. The Module in `.vbfs`

The lowered module (COMPUTED; the text printed by the disassembler, 24 lines, the grammar of [`17-textual-form-vbfs.md`](17-textual-form-vbfs.md)). Every instruction is in the SDO form `(sources) -> dest : op`:

```text
vbf 2.0
flags library
features
module version 0.0.0 profile release opt 1 ptr-width erased endian erased lang 0

type %t0 = i32
type %t1 = fn(%t0) -> %t0

entity @e0 : fn %t1
export @e0

fn @e0 {
bb0(%v0: %t0):
  (#0) -> %v1 : iconst.32
  (bb1(%v1, %v1)) -> ctl : br
bb1(%v2: %t0, %v3: %t0):
  (%v3, %v0, bb2(), bb3()) -> ctl : brcmp.slt
bb2():
  (%v2, %v3) -> %v4 : add.wrap
  (%v3, #1) -> %v5 : add.i
  (bb1(%v4, %v5)) -> ctl : br
bb3():
  (%v2) -> ctl : ret
}
```

Reading it: `bb1` is the loop head with the **derived** parameters `acc` (`%v2`) and `i` (`%v3`): block headers are not in the binary, the parameters are the arguments of the first edge into the block (`bb1(%v1, %v1)`), so `%v2` and `%v3` take their types from `%v1`. `bb2` is the body and passes the updated pair back; `bb3` returns the accumulator, which `bb1` dominates, so it needs no parameter. The compare `i < n` and the branch are **one** instruction, `brcmp.slt`; the constant `1` of `i += 1` is folded into `add.i`. The block order `bb0, bb1, bb2, bb3` is the canonical reverse postorder ([`9-canonical-form-and-determinism.md`](9-canonical-form-and-determinism.md)). The entity `@e0` is the uid 0 ASSIGNED to `sum_to`; the type `%t1` is the function type; `i1` of the compare is derived and not entered in `TYPS`.

Against the first draft: 9 instructions become 7, the name pool of 14 bytes is gone, `icmp` plus `brif` are one `brcmp`, and the constant `1` is an immediate.

# 3. Derivation of the Sections

The five sections, in kind order (no `IMPI`: nothing is imported or folded; no `GRPH`, no debug). Payloads in hex (COMPUTED):

| Kind | Section | Bytes | Payload |
| :-: | :--- | :-: | :--- |
| 1 | `META` | 7 | `00 00 00 45 00 00 00` |
| 3 | `TYPS` | 7 | `02 01 20 0b 01 00 00` |
| 6 | `ENTY` | 3 | `01 00 01` |
| 7 | `EXPT` | 3 | `01 00 01` |
| 10 | `FLOW` | 25 | `18 1a 00 01 01 02 01 01 ee 01 04 00 04 20 02 01 c3 02 01 01 06 02 01 00 04` |

## 3.1 `META` (kind 1)

| Bytes | Field | Value |
| :--- | :--- | :--- |
| `00 00 00` | `ver_major`, `ver_minor`, `ver_patch` | 0.0.0 (no `$version` in the source) |
| `45` | `pof` | `0100 0101`: bits 0 to 1 `01` profile `$release`; bits 2 to 4 `001` optimization level 1; bits 5 to 6 `10` endian 2 (not specialized); bit 7 zero |
| `00` | `ptr_width` | 0, erased |
| `00` | `lang` | 0, not declared |
| `00` | `entry` | 0, no entry function (a library: header flag `LIBRARY`) |

There is no module name field.

## 3.2 `TYPS` (kind 3)

Post-order traversal from the entity `@e0`: its type `fn(i32) -> i32` needs `i32` first (id 0), then the function type (id 1). `i1` is derived and not entered. Bytes: `02` (two entries), `01 20` (`int`, width 32), `0b 01 00 00` (`fn`, one parameter of type 0, result type 0).

## 3.3 `ENTY` (kind 6) and `EXPT` (kind 7)

| Bytes | Meaning |
| :--- | :--- |
| `01` | one entity row; the row index is the uid (0): no uid is stored |
| `00 01` | the row: first byte `0x00` (entity kind `FUNC` 0, no `KEEP`, no `EXT`), type id 1 |
| `01` | `EXPT`: one run |
| `00 01` | the run: gap 0 from the first uid, length 1: uid 0 is exported (3 bytes where the first draft needed 5 plus the name pool) |

## 3.4 `FLOW` (kind 10): the annotated body

Value numbers: `%v0` is the parameter `n`; `bb0`: `%v1`; `bb1`: derived parameters `%v2`, `%v3`; `bb2`: `%v4`, `%v5`. Operands are **distances** `cur - id`, where `cur` is the next value number. `brcmp.slt` is `0xE8 + 6` (the predicate order `eq ne ult ule ugt uge slt` of [`6-operation-set.md`](6-operation-set.md)). An edge byte is `ULEB(zz(target - (cur_block + 1)) << 1 | A)`; the argument count follows only when `A = 1` (the first edge to a block that has parameters).

| Offset | Bytes | Instruction (SDO text) | Meaning |
| --: | :--- | :--- | :--- |
| 0 | `18` | | `body_size` 24 (the bytes that follow) |
| 1 | `1a 00` | `(#0) -> %v1 : iconst.32` | opcode `1A`, immediate `SLEB 0` |
| 3 | `01 01 02 01 01` | `(bb1(%v1, %v1)) -> ctl : br` | opcode `01`; edge `01` (`zz 0`: the next block; `A 1`: first edge to `bb1`); `nargs 02`; both arguments at distance 1 |
| 8 | `ee 01 04 00 04` | `(%v3, %v0, bb2(), bb3()) -> ctl : brcmp.slt` | opcode `EE`; `%v3` at distance 1 and `%v0` at distance 4 (`cur` is 4); edge `00` to `bb2` (`zz 0`, no parameters, no `A`); edge `04` to `bb3` (`04 = 2 << 1`: `zz 2`, target `bb1 + 1 + 1`) |
| 13 | `20 02 01` | `(%v2, %v3) -> %v4 : add.wrap` | distances 2 and 1 (`cur` is 4) |
| 16 | `c3 02 01` | `(%v3, #1) -> %v5 : add.i` | opcode `C3`; `%v3` at distance 2 (`cur` is 5); immediate `SLEB 1` |
| 19 | `01 06 02 01` | `(bb1(%v4, %v5)) -> ctl : br` | the back edge `06`: `zz 3` is `d = -2`, so the target is `bb2 + 1 - 2 = bb1`; not the first edge, so no `A` bit; the arguments follow because `bb1` has two parameters: `%v4` at distance 2, `%v5` at distance 1 (`cur` is 6) |
| 23 | `00 04` | `(%v2) -> ctl : ret` | opcode `00`; `%v2` at distance 4 (`cur` is 6) |

Body: 24 bytes plus the `body_size` byte: **25 bytes**. The first draft needed 50 bytes for the same function (block headers, `nblocks`, `ninsn`, a separate `icmp`, a separate `iconst`).

# 4. The File, Byte by Byte

Layout: header `0x00` to `0x5f` (96 bytes); section table `0x60` to `0x6e` (15 bytes); payloads from `0x6f` (111). File size `0x9c` = 156.

## 4.1 Header (offsets 0 to 95)

| Offset | Bytes | Field | Value |
| --: | :--- | :--- | :--- |
| `0x00` | `89 56 42 46 0d 0a 1a 0a` | `magic` | |
| `0x08` | `02 00` | `major` | 2 |
| `0x0a` | `00 00` | `minor` | 0 |
| `0x0c` | `60 00` | `header_size` | 96 |
| `0x0e` | `02 00` | `flags` | `LIBRARY` (bit 1) |
| `0x10` | `00 00 00 00` | `required_features` | none |
| `0x14` | `00 00 00 00` | `optional_features` | none |
| `0x18` | `9c 00 00 00` | `file_size` | 156 |
| `0x1c` | `05 00` | `section_count` | 5 |
| `0x1e` | `00 00` | reserved | zero |
| `0x20` | `fe 29 9c d4 fc 32 ee 46 59 49 31 a2 c0 53 5b 50 9c ff d9 b0 b6 05 eb af c9 1c 97 2a f0 40 68 c3` | `core_hash` | Section 5.2 |
| `0x40` | `c1 e0 37 89 c1 34 cd 7a e2 6b 82 29 2e 5e 23 7e 81 73 e3 20 8c de 2b cb f9 d6 6e 2d 30 d5 b5 d4` | `full_hash` | Section 5.3 |

## 4.2 Section table (offsets 96 to 110)

Entries are `kind` (`ULEB`), `flags` (`u8`: all zero here, not optional, not compressed), `stored_size` (`ULEB`); `raw_size` is absent because no section is compressed. There is no offset field: the payload offsets are computed from the sizes.

| Offset | Bytes | Kind | Stored size | Payload offset (computed) |
| --: | :--- | :--- | :-: | :-: |
| `0x60` | `01 00 07` | 1 `META` | 7 | 111 |
| `0x63` | `03 00 07` | 3 `TYPS` | 7 | 118 |
| `0x66` | `06 00 03` | 6 `ENTY` | 3 | 125 |
| `0x69` | `07 00 03` | 7 `EXPT` | 3 | 128 |
| `0x6c` | `0a 00 19` | 10 `FLOW` | 25 | 131 |

Check of the arithmetic: `96 + 15 + (7 + 7 + 3 + 3 + 25) = 156 = file_size` (rule `V1.14`).

## 4.3 The complete file

The complete 156-byte file as sixteen-byte rows (COMPUTED; SHA-256 of the file `80a892b952e73a15c2ade04813654db6958f3e8b4572e893e8ee5c2bca1b5a99`):

```text
0000  89 56 42 46 0d 0a 1a 0a 02 00 00 00 60 00 02 00
0010  00 00 00 00 00 00 00 00 9c 00 00 00 05 00 00 00
0020  fe 29 9c d4 fc 32 ee 46 59 49 31 a2 c0 53 5b 50
0030  9c ff d9 b0 b6 05 eb af c9 1c 97 2a f0 40 68 c3
0040  c1 e0 37 89 c1 34 cd 7a e2 6b 82 29 2e 5e 23 7e
0050  81 73 e3 20 8c de 2b cb f9 d6 6e 2d 30 d5 b5 d4
0060  01 00 07 03 00 07 06 00 03 07 00 03 0a 00 19 00
0070  00 00 45 00 00 00 02 01 20 0b 01 00 00 01 00 01
0080  01 00 01 18 1a 00 01 01 02 01 01 ee 01 04 00 04
0090  20 02 01 c3 02 01 01 06 02 01 00 04
```

Against the first draft (297 bytes): the file is 156 bytes (-47.5 percent), the header 96 bytes instead of 112, the section table 15 bytes instead of 96, no name pool (14 bytes in the first draft), `FLOW` 25 bytes instead of the 50-byte `BODY`. Header and table are 111 of the 156 bytes, and 64 of those are the two hashes.

# 5. The Hashes

## 5.1 Leaf hashes

`leaf = SHA-256(0x00 || kind:u16le || logical_flags:u16le || raw_size:u32le || payload)`. Example, the `META` section: input bytes `00 | 01 00 | 00 00 | 07 00 00 00 | 00 00 00 45 00 00 00`; `printf` of these 16 bytes into `sha256sum` gives the value in the table (CONTRACT, recomputed).

| Section | Kind | Leaf hash (SHA-256, hex) |
| :--- | :-: | :--- |
| `META` | 1 | `338e4e673f54c386ff784e4d5393283bf3fd9cf563f2b231136bb9f8692ace79` |
| `TYPS` | 3 | `959b3f3c89f4ee3bdfd74a8e056ffe517ffccfdeb1719628bcb88ed46324d609` |
| `ENTY` | 6 | `a4213058606b67781c26cbbe88ab6fd9af81d9be3961db2af1575e8175c01f5f` |
| `EXPT` | 7 | `c41b8a99a46fbf0e3bca33ca3c97533997c75b837f1fe22147eea68cb2d7abd3` |
| `FLOW` | 10 | `2c8160548cb367686b404c79594b1197f1fb4930062190563929db4b8259579c` |

## 5.2 Core hash

Input (178 bytes): `56 42 46 63 6f 72 65 00` (`VBFcore` and NUL), `02 00` (`major`), `00 00 00 00` (`required_features`), `02 00 00 00` (`flags & 0x2`), then the five 32-byte leaf hashes in table order.

`core_hash = fe299cd4fc32ee46594931a2c0535b509cffd9b0b605ebafc91c972af04068c3`

## 5.3 Full hash

Input (56 bytes): `56 42 46 66 75 6c 6c 00` (`VBFfull` and NUL), `02 00 00 00` (`major`, `minor`), `02 00 00 00` (`flags`), `00 00 00 00` (`required_features`), `00 00 00 00` (`optional_features`), the 32 bytes of `core_hash`. There are no non-core sections.

`full_hash = c1e03789c134cd7ae26b82292e5e237e8173e3208cde2bcbf9d66e2d30d5b5d4`

Both values equal those stored in the header at `0x20` and `0x40`. The module has **no name and no import**, so these two hashes are the whole identity: any file that lowers to the same code has them, whatever it is called.

## 5.4 The interface hash

The module exports one function (uid 0, entity kind `FUNC` 0). The type of the export is `fn(i32) -> i32`, whose canonical structural serialization `S(t)` ([`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md) Section 5) is `0b 01 01 20 01 20` (`fn`, one parameter, `int` of width 32, result `int` of width 32).

| Step | Input bytes | Result |
| :-: | :--- | :--- |
| `typehash` | `0b 01 01 20 01 20` | `d3dd570d1e4381a8182726d39738ea3c790f41f915b3de4e6ca4fffd3c305a02` |
| `interface_hash` | `56 42 46 69 66 63 65 00` (`VBFifce` and NUL) `00` (kind `FUNC`) and the 32 bytes of the `typehash` | `34290b25be8f02f977984f00529342680ebcf69c4bd95eb43b1c9a0d8adc8774` |

The interface hash is not stored in the file; the seal manifest carries it (`vbf_interface_hash`, [`../seal/9-test-vectors-and-worked-example.md`](../seal/9-test-vectors-and-worked-example.md) Section 5, same value). It contains no name: two modules that export an `i32 -> i32` function at uid 0 have the same interface hash.

# 6. What the Verifier Checks on This Module

| Check | Result |
| :--- | :--- |
| 1 `container` | magic, `major` 2, `header_size` 96, flags `LIBRARY`, no feature, five sections ascending (1, 3, 6, 7, 10), `96 + 15 + 45 = 156 = file_size`, leaf hashes, `core_hash`, `full_hash` match |
| 2 `features` | no feature used and none declared |
| 3 `encoding` | all `ULEB` minimal; `body_size` 24 matches; no trailing bytes |
| 4 `ident` | no `IMPI` and none needed; the uid numbering equals the canonical traversal (roots first: the export is uid 0) |
| 5 `types` | `i32`; `fn(i32) -> i32`; entries distinct; the table equals the post-order traversal of the entities and the `FLOW` operands |
| 7 `decl` | one `ENTY` row of kind `FUNC` with a function type; one body; `EXPT` run maximal and inside the local uids; the roots are the first uid; `LIBRARY` equals `entry == 0` |
| 9 `opcode` | `1A`, `01`, `EE`, `20`, `C3`, `00` assigned; the immediate of `iconst.32` is representable |
| 10 `cfg` | `bb0` has no incoming edge; the first edge into each block fixes its parameters (`bb1`: two, `bb2` and `bb3`: none); the canonical parameter order; reverse postorder layout; every block ends with exactly one terminator |
| 11 `ssa` | every distance in range; `%v2` and `%v3` (derived parameters of `bb1`) dominate `bb2` and `bb3`; `%v0` dominates all |
| 12 `typing` | `brcmp.slt` operands both `i32`; `add.wrap` and `add.i` on `i32`; `ret` returns `i32` as `fn` says |
| 16 `limits` | well inside every limit |

# 7. A Second Worked Function: `clib_digit_value`

The function with uid 21 of `convert.vtra` ([`../../../vetra/std/core/clib/convert.vtra`](../../../vetra/std/core/clib/convert.vtra)), 10 blocks, 15 instructions, 61 `FLOW` bytes (the v1 `BODY` needed 153 bytes for 33 instructions). It shows the fused immediate compare-and-branch, an edge to a block that was reached before, and the shared `ret`:

```vetra
$fn:"clib_digit_value"(uint64 c) -> uint64 {
    $if (c >= '0' && c <= '9') { $ret c - '0'; }
    $if (c >= 'a' && c <= 'z') { $ret c - 'a' + 10; }
    $if (c >= 'A' && c <= 'Z') { $ret c - 'A' + 10; }
    $ret 99;
}
```

The lowered text (MEASURED, from `convert_vtra_v2.vbfs`; the type `%t2` is `i64`, the entity `@e21` has type `fn(%t2) -> %t2`):

```text
fn @e21 {
bb0(%v0: %t2):
  (%v0, #48, bb1(), bb3()) -> ctl : brcmp.uge.i
bb1():
  (%v0, #57, bb2(), bb3()) -> ctl : brcmp.ule.i
bb2():
  (%v0, #48) -> %v1 : sub.i
  (%v1) -> ctl : ret
bb3():
  (%v0, #97, bb4(), bb6()) -> ctl : brcmp.uge.i
bb4():
  (%v0, #122, bb5(), bb6()) -> ctl : brcmp.ule.i
bb5():
  (%v0, #97) -> %v2 : sub.i
  (%v2, #10) -> %v3 : add.i
  (%v3) -> ctl : ret
bb6():
  (%v0, #65, bb7(), bb9()) -> ctl : brcmp.uge.i
bb7():
  (%v0, #90, bb8(), bb9()) -> ctl : brcmp.ule.i
bb8():
  (%v0, #65) -> %v4 : sub.i
  (%v4, #10) -> %v5 : add.i
  (%v5) -> ctl : ret
bb9():
  (#99) -> ctl : ret.i
}
```

The annotated `FLOW` bytes (offsets inside the 61-byte payload; each `&&` of the source is two fused compare-and-branch instructions, each comparison with a constant is the immediate form `.i`):

| Offset | Bytes | Instruction | Meaning |
| --: | :--- | :--- | :--- |
| 0 | `3c` | | `body_size` 60 |
| 1 | `f7 01 30 00 08` | `(%v0, #48, bb1(), bb3()) -> ctl : brcmp.uge.i` | opcode `F7` (`F2 + 5`); `%v0` at distance 1; immediate `SLEB 48` (`30`); edge `00` to `bb1`; edge `08` (`4 << 1`) to `bb3` |
| 6 | `f5 01 39 00 04` | `(%v0, #57, bb2(), bb3()) -> ctl : brcmp.ule.i` | opcode `F5`; immediate 57 (`39`); edge `00` to `bb2`; edge `04` (`zz 2`) to `bb3`, which was already reached from `bb0`, so no argument count |
| 11 | `c4 01 30` | `(%v0, #48) -> %v1 : sub.i` | opcode `C4`; immediate 48 |
| 14 | `00 01` | `(%v1) -> ctl : ret` | `%v1` at distance 1 |
| 16 | `f7 02 e1 00 00 08` | `(%v0, #97, bb4(), bb6()) -> ctl : brcmp.uge.i` | the immediate 97 is `e1 00` as `SLEB` (97 needs two bytes because bit 6 is set); `%v0` at distance 2 (`cur` is 2) |
| 22 | `f5 02 fa 00 00 04` | `(%v0, #122, bb5(), bb6()) -> ctl : brcmp.ule.i` | immediate 122 is `fa 00` |
| 28 | `c4 02 e1 00` | `(%v0, #97) -> %v2 : sub.i` | |
| 32 | `c3 01 0a` | `(%v2, #10) -> %v3 : add.i` | immediate 10 |
| 35 | `00 01` | `(%v3) -> ctl : ret` | |
| 37 | `f7 04 c1 00 00 08` | `(%v0, #65, bb7(), bb9()) -> ctl : brcmp.uge.i` | immediate 65 is `c1 00`; `%v0` at distance 4 |
| 43 | `f5 04 da 00 00 04` | `(%v0, #90, bb8(), bb9()) -> ctl : brcmp.ule.i` | immediate 90 is `da 00` |
| 49 | `c4 04 c1 00` | `(%v0, #65) -> %v4 : sub.i` | |
| 53 | `c3 01 0a` | `(%v4, #10) -> %v5 : add.i` | |
| 56 | `00 01` | `(%v5) -> ctl : ret` | |
| 58 | `0c e3 00` | `(#99) -> ctl : ret.i` | opcode `0C`; immediate 99 is `e3 00` |

The source has 6 comparisons, 5 subtractions or additions and 4 returns; the lowered function has 6 fused branches, 5 immediate arithmetic instructions and 4 returns: 15 instructions in 10 blocks, with no `icmp` and no constant instruction left. The first draft had 33 instructions in the same 10 blocks (a separate `icmp`, `brif` and `iconst` for every comparison).

# 8. The Real Module `convert.vtra`

The source is `vetra/std/core/clib/convert.vtra`: 22 functions, 5 `$const`, 2 `$struct`, `$import: ./status`, 9468 bytes. It was lowered by the prototype encoder to a v2 module; the first-draft module of the same program was 3649 bytes. Files: `convert_vtra_v2.vbf` (1725 bytes), `convert_vtra_v2.vbf.hex`, `convert_vtra_v2.vbfs` (648 lines), `convert_vtra_v2_vlz.vbf` (`FLOW` compressed with VLZ, 1127 bytes), `convert_vtra_v2.names.json` (a host-side sidecar that maps uid to source name: names are **not** in VBF).

## 8.1 Sections and header

| Section | Kind | Bytes (MEASURED) | Content |
| :--- | :-: | -: | :--- |
| `META` | 1 | 7 | `00 00 00 41 00 01 00`: `$release`, opt 0, endian erased, `lang` 1, no entry |
| `IMPI` | 2 | 35 | one dependency-only entry (`$import: ./status` folded into constants): payload `01 02 86795471...df0acf 00` |
| `TYPS` | 3 | 112 | 23 entries (no `intptr`, no struct names) |
| `ENTY` | 6 | 45 | 22 rows of 2 bytes plus the count (19 exported rows, 3 helper rows, none `KEEP`, none `EXT`) |
| `EXPT` | 7 | 3 | `01 00 13`: one run of 19 exports at uids 0 to 18 |
| `FLOW` | 10 | 1408 | 22 bodies, 399 instructions, 129 blocks |
| header and section table | | 96 + 19 = 115 | table `01 00 07 02 00 23 03 00 70 06 00 2d 07 00 03 0a 00 80 0b` |
| **file** | | **1725** | |

The identity in the `IMPI` entry is a **STAND-IN** (**PENDING CONVENTION (R14-VBF2-04)**): the SHA-256 of `status.vtra`, `86795471a65a60f825e57e6ac5801def75da4ee085777a25fad6a19919df0acf`, because no v2 module of `status.vtra` exists; the real value is the `core_hash` of that module. The hashes below depend on the stand-in.

| Item | SHA-256 (MEASURED) |
| :--- | :--- |
| `core_hash` of the uncompressed file | `6ca76ac17dbf4e23c5404ceac0809be5a264077d574a5d4a04e40ff7872183a2` |
| `full_hash` | `4b9d9b2b0bdad4b98b6588ca5cb5ead439fe6bebe70febfb948823200225693e` |
| `interface_hash` (Section 5.4 rules, 19 exports) | `d4932e9c7fceada895264be1d9e74afc6d82007643573a341b73501af931b676` |
| leaf `META` (1) | `0d16104e16bb2603371c5a5db2c1e23a3bc409b943c854ebeb94a44de5aa246c` |
| leaf `IMPI` (2) | `6a7e6b50737c891c97f6477cec06d3a075b39db99f41b8bd46d5a0f1c515fb66` |
| leaf `TYPS` (3) | `f1f02fc9f25f17a528b7f2d9223a7f9a9a40f23a2eaeaebb3612270b5093a341` |
| leaf `ENTY` (6) | `88b86384f1a7960a911fdecbbd1e4f45ecf701a485d4c2528aa7da7eca86672c` |
| leaf `EXPT` (7) | `3b37e4efd5d4d1e39625c519810e00e3b486bccad13a4d00104824cb697eff69` |
| leaf `FLOW` (10) | `d9bd214827c84c31961d57bbac3acd776e394aff6318b1c2f79eb941f53d0edd` |
| `core_hash` of the file with `FLOW` compressed | `215e4cef4ffd1438963a8df34588f1b42b44af68b00f6fa21ed0a8bd9a69a2c1` |
| `full_hash` of that file | `32a7d0498cc07fdb00e1c44d6f78cb35fe9c14c069cd9cd162bfeea2d798c1c1` |

The two `core_hash` values differ because the feature bit `VLZ` (14) is part of `required_features` and the compressed file declares it; the leaf hashes are the same (they cover raw bytes). The table of the compressed file is 21 bytes: `01 00 07 02 00 23 03 00 70 06 00 2d 07 00 03 0a 04 a8 06 80 0b` (the `FLOW` entry is `0a 04 a8 06 80 0b`: kind 10, `flags` `04` = method 2, stored 808, raw 1408). The `interface_hash` uses `tier` as a `u8` in `S(ptr)` and `kind` as the entity kind byte: the contract left both widths open (prototype decision, stated in [`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md) Section 5).

## 8.2 uids and the export set

The 22 entities carry the uids ASSIGNED by the canonical traversal (the roots first, in producer order, then the entities discovered from the code); the uid to name map is the sidecar, not part of the module:

| uid | Entities |
| :-: | :--- |
| 0 to 18 | the 19 exports in source order: `c_strtoll`, `c_strtol`, `c_strtoimax`, `c_strtoull`, `c_strtoul`, `c_strtoumax`, `c_strtol_checked`, `strtol_checked`, `c_strtol_exact`, `c_atoll`, `c_atol`, `c_atoi`, `c_abs`, `c_llabs`, `c_labs`, `c_imaxabs`, `c_div`, `c_lldiv`, `c_ldiv` |
| 19 | `clib_strto_scan` (a helper, discovered) |
| 20 | `clib_tdiv` (a helper, discovered) |
| 21 | `clib_digit_value` (a helper, discovered) |

**PENDING CONVENTION (R14-VBF2-18): the export set of a source without `$export`.** The contract does not say how the export set is chosen when a source has no `$export` statement (the facade rule `$export: $all;` would export all 22 functions, but the checklist has 19 exports and 3 helpers). **Default applied (the prototype's choice):** every function whose source name does not start with `clib_` is exported, in source order. The owner must state the final rule (an explicit `$export` in the source, the facade rule, or a naming rule); until then the 19-export module above is the reference.

## 8.3 Measured against the first estimates and the first draft

| Quantity | First draft (v1, measured) | Contract (ESTIMATE) | v2 (MEASURED) | Change against v1 |
| :--- | -: | -: | -: | -: |
| flow table (`BODY` / `FLOW`) | 3002 B | 1408 B | **1408 B** | -53.1 % |
| instructions | 652 | 399 | **399** | -38.8 % |
| blocks | 145 | 129 | **129** | |
| bytes per instruction | 4.60 | 3.53 | 3.53 | |
| name pool | 179 B | 0 B | 0 B | -100 % |
| header plus section table | 208 B | 115 B | **115 B** | |
| **file, no compression** | **3649 B** | 1725 B | **1725 B** | **-52.7 %** |
| `FLOW` stored with VLZ | | 684 B | **808 B** (+124) | |
| **file with `FLOW` compressed by VLZ** | | 1003 B | **1127 B** (+124) | **about -69 percent** (-69.1 %) |

Every uncompressed number of the contract was reproduced to the byte (`META` 7, `IMPI` 35, `TYPS` 112, `ENTY` 45, `EXPT` 3, `FLOW` 1408, header plus table 115, file 1725, 399 instructions, 129 blocks, and the counts below). The two VLZ numbers were **not**: the VLZ implementation is the contract one (all seven vectors, `convert.vtra` source 9468 to 2498 bytes), so the private `FLOW` behind the figure of 684 bytes had other byte content than the real lowering, with the same length 1408 (the comparators agree with the correction: real `FLOW` with `zlib -9` 812 bytes, `xz` raw 782 bytes). The compressed `FLOW` is 808 bytes (`A8 06`), a saving of 69.1 percent of the first-draft file; the earlier text said 72.5 percent.

Counts after fusion (all equal to the contract): `brcmp` 64 (53 in the immediate form), `store.i` 42, `ret.i` 15, `bounds` 15, immediate arithmetic (`add.i` and the like) 20, `neg.wrap` 4, remaining `iconst.*` 11, dead pure instructions removed 6. The most frequent operations of the 399 instructions: `load.n` 44, `store.i` 42, `gep.field.p` 38, `brcmp.eq.i` 34, `store.n` 22, `call` 20, `br` 19, `add.i` 17, `alloca` 17, `ret.void` 17, `bounds` 15, `gep.elem.pu` 15, `ret.i` 15, `ret` 14, `iconst.64` 10.

## 8.4 Per-function table (v1 against v2)

The `FLOW` bytes include the `body_size` byte (1 or 2 bytes); the v1 column is the `BODY` payload of the first draft including its length byte. Rows are in uid order.

| uid | Function | Blocks v2 | Blocks v1 | Instr. v2 | Instr. v1 | `FLOW` bytes v2 | `BODY` bytes v1 | `body_size` |
| :-: | :--- | -: | -: | -: | -: | -: | -: | -: |
| 0 | `c_strtoll` | 13 | 13 | 59 | 88 | 215 | 398 | 213 |
| 1 | `c_strtol` | 1 | 1 | 2 | 2 | 9 | 13 | 8 |
| 2 | `c_strtoimax` | 1 | 1 | 2 | 2 | 9 | 13 | 8 |
| 3 | `c_strtoull` | 9 | 9 | 48 | 69 | 145 | 279 | 143 |
| 4 | `c_strtoul` | 1 | 1 | 2 | 2 | 9 | 13 | 8 |
| 5 | `c_strtoumax` | 1 | 1 | 2 | 2 | 9 | 13 | 8 |
| 6 | `c_strtol_checked` | 7 | 7 | 23 | 33 | 76 | 150 | 75 |
| 7 | `strtol_checked` | 1 | 1 | 2 | 2 | 11 | 15 | 10 |
| 8 | `c_strtol_exact` | 4 | 4 | 8 | 13 | 33 | 66 | 32 |
| 9 | `c_atoll` | 1 | 1 | 8 | 8 | 25 | 34 | 24 |
| 10 | `c_atol` | 1 | 1 | 2 | 2 | 8 | 12 | 7 |
| 11 | `c_atoi` | 1 | 1 | 3 | 3 | 11 | 15 | 10 |
| 12 | `c_abs` | 3 | 3 | 6 | 9 | 18 | 39 | 17 |
| 13 | `c_llabs` | 3 | 3 | 4 | 7 | 12 | 33 | 11 |
| 14 | `c_labs` | 1 | 1 | 2 | 2 | 7 | 11 | 6 |
| 15 | `c_imaxabs` | 1 | 1 | 2 | 2 | 7 | 11 | 6 |
| 16 | `c_div` | 3 | 3 | 18 | 24 | 57 | 96 | 56 |
| 17 | `c_lldiv` | 3 | 3 | 14 | 20 | 45 | 84 | 44 |
| 18 | `c_ldiv` | 3 | 3 | 14 | 20 | 45 | 84 | 44 |
| 19 | `clib_strto_scan` | 54 | 70 | 144 | 260 | 512 | 1258 | 510 |
| 20 | `clib_tdiv` | 7 | 7 | 19 | 49 | 84 | 211 | 83 |
| 21 | `clib_digit_value` | 10 | 10 | 15 | 33 | 61 | 153 | 60 |
| | **total** | **129** | **145** | **399** | **652** | **1408** | **3001** | |

The v1 total of this table is 3001 bytes (the sum of the per-function payloads); the 3002 bytes of the other tables count the function-count byte of the first-draft section as well. The functions with the largest saving are the ones with the most comparisons and memory traffic (`clib_strto_scan`: 1258 to 512 bytes, 54 blocks instead of 70 because the `bounds` checks no longer split blocks); the one-line wrappers (`c_strtol`) shrink by the `nblocks` and block header bytes only.

## 8.5 Ablation: where the savings come from

The lowering run with the changes switched on one by one, **cumulative**, in the order of application (MEASURED: every variant was decoded by the independent decoder and run against the C-semantics model on a reduced input set, 7432 checks, 0 mismatches).

| Step | Change | `FLOW` bytes | Delta | Instr. | Blocks | File bytes |
| :-: | :--- | -: | -: | -: | -: | -: |
| 0 | first-draft `BODY` of `convert_vtra.vbf` (measured from the v1 file) | 3002 | | 652 | 145 | 3649 |
| 1 | no block header, no `nblocks`, derived parameters, edge repacking (all v1 operation forms) | 2366 | -636 | 652 | 145 | 2684 |
| 2 | `iconst.<w>` | 2210 | -156 | 652 | 145 | 2528 |
| 3 | `load.n`, `store.n`, `gep.field.p` | 2020 | -190 | 652 | 145 | 2338 |
| 4 | `gep.elem.pu`, `zext` before `gep.elem` removed | 1958 | -62 | 637 | 145 | 2275 |
| 5 | `bounds` (no block split) | 1886 | -72 | 621 | 129 | 2203 |
| 6 | dead pure instructions removed | 1874 | -12 | 615 | 129 | 2191 |
| 7 | fused `brcmp`, register form | 1733 | -141 | 551 | 129 | 2050 |
| 8 | immediate `brcmp` | 1626 | -107 | 498 | 129 | 1943 |
| 9 | immediate arithmetic and `neg` | 1572 | -54 | 473 | 129 | 1889 |
| 10 | `store.i` and `ret.i` | 1458 | -114 | 416 | 129 | 1775 |
| 11 | `sdiv.fl`, `srem.fl` | 1408 | -50 | 399 | 129 | 1725 |

Step 3 differs from the contract table by +15 bytes (2020 against 2005) and step 4 by -15 bytes (-62 against -47): they compensate, so step 4 and the end result equal the contract exactly. The contract step 3 evidently also dropped the explicit type operand of the general `gep.elem` (15 sites, 1 byte each). The biggest single gain is the absence of block headers (-636 bytes, 21 percent of the first-draft `FLOW`), then the fused compare-and-branch (-248 bytes in two steps).

## 8.6 Meaning preserved

| Proof | Result |
| :--- | :--- |
| interpreter over the decoded v2 module against the C-semantics model (the cases of the first draft) | 35,757 checks, 3,126,713 steps, 0 mismatches |
| the same run on the module with `FLOW` compressed by VLZ | 35,757 checks, 0 mismatches |
| the 307 generated cases of the x86-64 differential on the decoded v2 module | 0 mismatches |
| x86-64 bootstrap compile of the same source (unchanged check; the source is unchanged) | 307 generated cases agree with the model, the poisoned control fails |
| decoder text equals the encoder listing; `assemble(disassemble(m)) == m` for the plain and the compressed file | equal, 1725 and 1127 bytes |
| encoder determinism (a second run) and the `sha256sum` recomputation of `core_hash` and `full_hash` | equal |
| negative tests: 51 corrupted copies | each rejected by the expected rule id (`V1.02`, `V1.11`, `V1.13`, `V1.14`, `V3.02`, `V4.01`, `V5.09`, `V7.05`, `V9.02`, `V10.10`, `V11.02`, `V12.17`, `V2-01` to `V2-07` and others) |

## 8.7 Decisions of the prototype that the contract left open

| Item | Prototype decision |
| :--- | :--- |
| export set without `$export` | **PENDING CONVENTION (R14-VBF2-18)**: Section 8.2 |
| derived block-parameter type not in `TYPS` | a derived type of a block parameter is not stored and not part of the traversal, so `bbN(%vK: %tT)` cannot name it; the listing prints the structural spelling (for example `i1`); no such case occurs in `convert` |
| a compressed section in the text | the grammar has no marker, so `assemble(print(m)) == m` could not hold for a VLZ module; the prototype listing adds the header line `compress FLOW vlz` (and `features vlz`); this line is not in the grammar of [`17-textual-form-vbfs.md`](17-textual-form-vbfs.md) and needs the owner's decision |
| call spelling in the listing | the prototype prints `(args) -> %v8 : call @e19`; the canonical form of [`17-textual-form-vbfs.md`](17-textual-form-vbfs.md) Section 4 is `(@e19, [args]) -> %v8 : call`; they denote the same bytes, and the printer is aligned to the grammar when the tool is built |
| `typehash` widths | `tier` is a `u8` in `S(ptr)`; `kind` in the interface hash is the entity kind byte |
| new `alloca` placement rule | entry block, before every other instruction; reported as `V9.06` |
| `IMPI` identity | stand-in (Section 8.1, R14-VBF2-04) |

Not covered by the prototype (gaps, not errors): `CNST`, `DATA`, `GRPH`, `TREQ`, `PROF`, the debug sections, `switch`, `invoke`, atomics, vector and floating-point and domain operations (their assigned opcodes are recognized and refused as unsupported), recursive types, `UID64`, zstd sections, and the resolution of imports (rule `V4.05` is skipped because there is no imported module to load).

# 9. Verification Status

| Group | Values | Method |
| :--- | :--- | :--- |
| the 156-byte file, its section payloads, the `.vbfs` text, the annotated `FLOW` | Sections 2 to 4 | prototype encoder `tools_v2`; the independent decoder reproduced the text from the bytes; `assemble(contract text)` equals the 156 bytes |
| five leaf hashes, `core_hash`, `full_hash` | Section 5.1 to 5.3 | **recomputed here with `printf`, `xxd` and `sha256sum`** and equal to the prototype and to the contract |
| `typehash` and `interface_hash` | Section 5.4 | **recomputed here with `printf`, `xxd` and `sha256sum`**; equal to [`../seal/9-test-vectors-and-worked-example.md`](../seal/9-test-vectors-and-worked-example.md) |
| file SHA-256 of the 156 bytes | Section 4.3 | `sha256sum` |
| the 1725-byte file, the 1127-byte file, sizes, counts, per-function table, ablation | Section 8 | prototype toolchain (MEASURED); `core_hash` and `full_hash` of `convert` also recomputed by the prototype with `sha256sum` |
| the semantic checks of Section 8.6 | Section 8.6 | prototype interpreter, C model and x86-64 differential |

No second independent implementation of the encoder exists (the decoder is independent of the encoder, the hashes are checked by `sha256sum`); the file bytes are therefore design-level until a compiler under `vetra/` reproduces them.

# 10. Lowering Sketch

For `x86_64-unknown-linux-gnu`: variant selection finds none; LIR for one function with four blocks; the two derived parameters of `bb1` become two virtual registers with parallel copies on the edges from `bb0` and `bb2`; `brcmp.slt` selects a compare-and-branch directly (no flag-producing `icmp` to match); `add.wrap` and `add.i` select 32-bit adds (the immediate form maps to an add with an immediate); the return places the value in the ABI return register. For `aarch64-apple-darwin` the same VBF yields the AArch64 equivalent under AAPCS64. Assembly listings belong to the architecture documents.

# 11. Unified 64-Bit Word Framing and UVCF Mapping

While the 156-byte `demo_sum` and 1725-byte `convert.vtra` modules above remain the exact legacy v2.0 compact byte-stream baselines, the **Unified 64-Bit (8-Byte) Word Framing** (`operational-bytecodes-v14.xlsx` `Header Classifier` & `VBF & DCVBF Spec` Tables 1 & 4–12) frames each instruction as `[Byte 7 Classifier:8 | Bytes 6..4 Header:24 | Bytes 3..0 Payload/IDs:32]` (`0xCC_HHHHHH_PPPPPPPP` in [`17-textual-form-vbfs.md`](17-textual-form-vbfs.md)):

- **`demo_sum` in 64-bit words**: All 7 instructions of `@e0` (`iconst.32`, `br`, `brcmp.slt`, `add.wrap`, `add.i`, `br`, `ret`) map into Consolidated System Domain `0x20` (Core/ALU/Control/Containers), with `%t0` (`i32`) typed in `0x21` (`D_32` Dtypes) and constant `#0`/`#1` references in `0x24` (Fixed Constants `0x0000–0x00CF`).
- **UVCF bulk storage**: When `demo_sum`'s 7-word `FLOW` body (or `convert.vtra`'s 399-instruction `FLOW`, `CNST`/`DATA`, or `INOD`/`ELNK` DAG arrays) is stored in a **UVCF** segment ([`../../conventions/unified-value-container-format.md`](../../conventions/unified-value-container-format.md)), it uses **Domain 26 subtype 3 (`N=64`)** with 8-byte header factoring (`[Count:32 | Value:32]` + `K*N` payload, e.g. `K=7` words = `56` payload bytes + `8`-byte header + `B`-bit count). Compressed bulk segments set `compressed=1` (`[codec:16][raw_length:64][frame]`, subject to the `1024×` ratio cap).

# 12. Cross-Links

[`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) · [`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) · [`5-function-bodies-ssa-and-control-flow.md`](5-function-bodies-ssa-and-control-flow.md) · [`6-operation-set.md`](6-operation-set.md) · [`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md) · [`11-compression-and-size-analysis.md`](11-compression-and-size-analysis.md) · [`17-textual-form-vbfs.md`](17-textual-form-vbfs.md) · [`20-conformance-and-test-plan.md`](20-conformance-and-test-plan.md) · [`../dcvbf/16-test-vectors-and-worked-example.md`](../dcvbf/16-test-vectors-and-worked-example.md) · [`../seal/9-test-vectors-and-worked-example.md`](../seal/9-test-vectors-and-worked-example.md)
