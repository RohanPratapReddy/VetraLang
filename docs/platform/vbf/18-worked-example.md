# VBF WORKED EXAMPLE: SOURCE, `.vbfs` AND ANNOTATED BYTES

- **NOTE**: A complete small module, shown three ways: Vetra source, `.vbfs` text and the annotated bytes of the canonical `.vbf` file (297 bytes). Every byte was computed by hand from the rules of files 3 to 9, then **checked** with independent tools: the 6-bit name pool with an `awk` encoder, and the section leaf hashes, the core hash and the full hash with `printf`/`xxd`/`sha256sum` (the same values were also obtained from a separate throwaway program). Nothing in this file is a measurement of a real compiler: no VBF writer exists; the module is hand-constructed from the specification.
- **NOTE (assumptions)**: the module is produced at `-O1` in the `$release` profile: arithmetic is wrapping (`add.wrap`), shifts are not used, the redundant second zero constant has been merged, no debug data is shipped, `$rtti` is off (no struct names).

## Table of Contents

1. [The Source](#1-the-source)
2. [The Module in `.vbfs`](#2-the-module-in-vbfs)
3. [Derivation of the Sections](#3-derivation-of-the-sections)
4. [The File, Byte by Byte](#4-the-file-byte-by-byte)
5. [The Hashes](#5-the-hashes)
6. [What the Verifier Checks on This Module](#6-what-the-verifier-checks-on-this-module)
7. [Lowering Sketch](#7-lowering-sketch)
8. [Cross-Links](#8-cross-links)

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

The file is 201 bytes. Its control flow is one loop; the front end has already turned it into a CFG.

# 2. The Module in `.vbfs`

```text
vbf 1.0
flags library
features
module "demo_sum" version 0.0.0 profile release opt 1 ptr-width erased endian erased

type %t0 = i32
type %t1 = fn(%t0) -> %t0

fn @f0 : %t1 {
bb0(%v0: %t0):
  %v1 = iconst %t0, 0
  br bb1(%v1, %v1)
bb1(%v2: %t0, %v3: %t0):
  %v4 = icmp.slt %v3, %v0
  brif %v4, bb2(), bb3()
bb2():
  %v5 = add.wrap %v2, %v3
  %v6 = iconst %t0, 1
  %v7 = add.wrap %v3, %v6
  br bb1(%v5, %v7)
bb3():
  ret %v2
}

export fn "sum_to" = @f0
```

Reading it: block `bb1` is the loop header with parameters `acc` (`%v2`) and `i` (`%v3`); `bb2` is the body that passes the updated pair back; `bb3` returns the accumulator, which `bb1` dominates, so it needs no parameter. The block order `bb0, bb1, bb2, bb3` is the canonical reverse postorder: the depth-first search from `bb0` visits the successors of `brif` in reverse operand order (`bb3` before `bb2`), giving postorder `bb3, bb2, bb1, bb0`, reversed.

# 3. Derivation of the Sections

## 3.1 `NAMS` (kind 2)

Names used by the module: `demo_sum` (module) and `sum_to` (export). Sorted by symbol code: `d` (code 4) before `s` (code 19), so index 0 is `demo_sum` and index 1 is `sum_to`. Stream: `NULL demo_sum NULL sum_to NULL`, symbols (17):

```text
0, 4, 5, 13, 15, 63, 19, 21, 13, 0, 19, 21, 13, 63, 20, 15, 0
```

(`d`=4, `e`=5, `m`=13, `o`=15, `_`=63, `s`=19, `u`=21, `m`=13; `t`=20, `o`=15.) 17 symbols are 102 bits; two zero padding bits give 104 bits, 13 bytes. Grouped four symbols to three bytes: `00 41 4d` `3f f4 d5` `34 04 d5` `37 f5 0f` and the last symbol with its padding `00`. Payload: `count` byte `02` then the 13 stream bytes: **14 bytes**: `02 00 41 4d 3f f4 d5 34 04 d5 37 f5 0f 00`.

## 3.2 `META` (kind 1)

| Field | Bytes | Value |
| :--- | :--- | :--- |
| `name` (path) | `02 00` | head `(1 << 1) | 0 = 2`, one segment, name index 0 (`demo_sum`) |
| `ver_major`, `ver_minor`, `ver_patch` | `00 00 00` | 0.0.0 (no `$version` in the source) |
| `profile` | `01` | `$release` |
| `opt` | `01` | `-O1` |
| `ptr_width` | `00` | erased |
| `endian` | `02` | not specialized (erased) |
| `entry` | `00` | none (library) |

Payload **10 bytes**: `02 00 00 00 00 01 01 00 02 00`.

## 3.3 `TYPS` (kind 3)

Traversal order: `FUNC` entry 0 has type `fn(i32) -> i32`; post-order gives `i32` first (id 0), then the function type (id 1). `i1` (the result of `icmp`) is a derived type and is not entered. Entries: `01 20` (`int`, width 32) and `0B 01 00 00` (`fn`, one parameter, type 0; result type 0). Payload **7 bytes**: `02 01 20 0B 01 00 00`.

## 3.4 `EXPT` (kind 7)

One export: path `sum_to` (head 2, name index 1), kind 0 (function), index 0. Payload **5 bytes**: `01 02 01 00 00`.

## 3.5 `FUNC` (kind 9)

One entry: type 1, flags 0. Payload **3 bytes**: `01 01 00`.

## 3.6 `BODY` (kind 10)

Value numbers: `v0` parameter `n`; `bb0`: `v1`; `bb1`: parameters `v2`, `v3`, then `v4`; `bb2`: `v5`, `v6`, `v7`; `bb3`: none. Operands are distances `cur - id`:

| Block | Instruction | `cur` before | Operands as distances | Bytes |
| :-: | :--- | :-: | :--- | :--- |
| 0 | `iconst %t0, 0` | 1 | none | `10 00 00` |
| 0 | `br bb1(%v1, %v1)` | 2 | `v1`: 1, `v1`: 1 | `01 01 02 01 01` (opcode, block 1, 2 arguments, 1, 1) |
| 1 | `icmp.slt %v3, %v0` | 4 | `v3`: 1, `v0`: 4 | `5E 01 04` |
| 1 | `brif %v4, bb2(), bb3()` | 5 | `v4`: 1 | `02 01 02 00 03 00` (opcode, condition 1, block 2 with 0 arguments, block 3 with 0 arguments) |
| 2 | `add.wrap %v2, %v3` | 5 | 3, 2 | `20 03 02` |
| 2 | `iconst %t0, 1` | 6 | none | `10 00 01` |
| 2 | `add.wrap %v3, %v6` | 7 | 4, 1 | `20 04 01` |
| 2 | `br bb1(%v5, %v7)` | 8 | 3, 1 | `01 01 02 03 01` |
| 3 | `ret %v2` | 8 | 6 | `00 06` |

Block headers (`bflags`, `nparams`, parameter types, `ninsn`): `bb0`: `00 00 02`; `bb1`: `00 02 00 00 02`; `bb2`: `00 00 04`; `bb3`: `00 00 01`.

| Part | Bytes |
| :--- | :--- |
| function count | `01` |
| `body_size` | `30` (48 bytes follow) |
| `nblocks` | `04` |
| `bb0` (11 bytes) | `00 00 02 10 00 00 01 01 02 01 01` |
| `bb1` (14 bytes) | `00 02 00 00 02 5E 01 04 02 01 02 00 03 00` |
| `bb2` (17 bytes) | `00 00 04 20 03 02 10 00 01 20 04 01 01 01 02 03 01` |
| `bb3` (5 bytes) | `00 00 01 00 06` |

Body: 1 + 11 + 14 + 17 + 5 = 48 bytes (`0x30`); payload **50 bytes**.

# 4. The File, Byte by Byte

Layout: header `0x000`-`0x06F`; section table `0x070`-`0x0CF` (six entries of 16 bytes); payloads from `0x0D0`. File size `0x129` = 297.

## 4.1 Header (offsets 0 to 111)

| Offset | Bytes | Field |
| --: | :--- | :--- |
| `0x00` | `89 56 42 46 0D 0A 1A 0A` | magic |
| `0x08` | `01 00` | `major` 1 |
| `0x0A` | `00 00` | `minor` 0 |
| `0x0C` | `70 00 00 00` | `header_size` 112 |
| `0x10` | `02 00 00 00` | `flags`: `LIBRARY` |
| `0x14` | `00 00 00 00` | `required_features` none |
| `0x18` | `00 00 00 00` | `optional_features` none |
| `0x1C` | `06 00 00 00` | `section_count` 6 |
| `0x20` | `29 01 00 00 00 00 00 00` | `file_size` 297 |
| `0x28` | `BF FF 8E 0C 2A D1 44 B4 E3 89 52 18 81 27 A9 9A EE 3B 3C 69 7A 6C 47 F8 6A BE 7C 99 A5 4D 15 88` | `core_hash` |
| `0x48` | `81 8A 01 C1 EF 2F 9A B4 FB F4 24 F1 F0 3F 45 38 A8 EB EE 0B 54 8F 5C 64 E7 E8 D5 BE 8D 4A 16 A8` | `full_hash` |
| `0x68` | `00 00 00 00 00 00 00 00` | reserved |

## 4.2 Section table (offsets 112 to 207)

| Offset | Bytes | Kind | Offset of payload | Stored size | Raw size |
| --: | :--- | :--- | :-: | :-: | :-: |
| `0x70` | `01 00 00 00 D0 00 00 00 0A 00 00 00 0A 00 00 00` | 1 `META` | 208 | 10 | 10 |
| `0x80` | `02 00 00 00 DA 00 00 00 0E 00 00 00 0E 00 00 00` | 2 `NAMS` | 218 | 14 | 14 |
| `0x90` | `03 00 00 00 E8 00 00 00 07 00 00 00 07 00 00 00` | 3 `TYPS` | 232 | 7 | 7 |
| `0xA0` | `07 00 00 00 EF 00 00 00 05 00 00 00 05 00 00 00` | 7 `EXPT` | 239 | 5 | 5 |
| `0xB0` | `09 00 00 00 F4 00 00 00 03 00 00 00 03 00 00 00` | 9 `FUNC` | 244 | 3 | 3 |
| `0xC0` | `0A 00 00 00 F7 00 00 00 32 00 00 00 32 00 00 00` | 10 `BODY` | 247 | 50 | 50 |

Each entry is `kind u16`, `flags u16` (all zero: not optional, not compressed), `offset u32`, `stored_size u32`, `raw_size u32`.

## 4.3 Payloads (offsets 208 to 296)

| Offset | Bytes | Section |
| --: | :--- | :--- |
| `0x0D0` | `02 00 00 00 00 01 01 00 02 00` | `META` |
| `0x0DA` | `02 00 41 4D 3F F4 D5 34 04 D5 37 F5 0F 00` | `NAMS` |
| `0x0E8` | `02 01 20 0B 01 00 00` | `TYPS` |
| `0x0EF` | `01 02 01 00 00` | `EXPT` |
| `0x0F4` | `01 01 00` | `FUNC` |
| `0x0F7` | `01 30 04 00 00 02 10 00 00 01 01 02 01 01 00 02 00 00 02 5E 01 04 02 01 02 00 03 00 00 00 04 20 03 02 10 00 01 20 04 01 01 01 02 03 01 00 00 01 00 06` | `BODY` |

The complete file as sixteen-byte rows:

```text
0000  89 56 42 46 0d 0a 1a 0a 01 00 00 00 70 00 00 00
0010  02 00 00 00 00 00 00 00 00 00 00 00 06 00 00 00
0020  29 01 00 00 00 00 00 00 bf ff 8e 0c 2a d1 44 b4
0030  e3 89 52 18 81 27 a9 9a ee 3b 3c 69 7a 6c 47 f8
0040  6a be 7c 99 a5 4d 15 88 81 8a 01 c1 ef 2f 9a b4
0050  fb f4 24 f1 f0 3f 45 38 a8 eb ee 0b 54 8f 5c 64
0060  e7 e8 d5 be 8d 4a 16 a8 00 00 00 00 00 00 00 00
0070  01 00 00 00 d0 00 00 00 0a 00 00 00 0a 00 00 00
0080  02 00 00 00 da 00 00 00 0e 00 00 00 0e 00 00 00
0090  03 00 00 00 e8 00 00 00 07 00 00 00 07 00 00 00
00a0  07 00 00 00 ef 00 00 00 05 00 00 00 05 00 00 00
00b0  09 00 00 00 f4 00 00 00 03 00 00 00 03 00 00 00
00c0  0a 00 00 00 f7 00 00 00 32 00 00 00 32 00 00 00
00d0  02 00 00 00 00 01 01 00 02 00 02 00 41 4d 3f f4
00e0  d5 34 04 d5 37 f5 0f 00 02 01 20 0b 01 00 00 01
00f0  02 01 00 00 01 01 00 01 30 04 00 00 02 10 00 00
0100  01 01 02 01 01 00 02 00 00 02 5e 01 04 02 01 02
0110  00 03 00 00 00 04 20 03 02 10 00 01 20 04 01 01
0120  01 02 03 01 00 00 01 00 06
```

# 5. The Hashes

## 5.1 Leaf hashes

`leaf = SHA-256(0x00 || kind:u16le || logical_flags:u16le || raw_size:u32le || payload)`. Example, the `FUNC` section: input bytes `00 | 09 00 | 00 00 | 03 00 00 00 | 01 01 00`; `printf` of these 12 bytes into `sha256sum` gives the value in the table.

| Section | Leaf hash (SHA-256, hex) |
| :--- | :--- |
| `META` | `1554698c36ccc3804ea5279dc893f6ad9dd3e98d9f01c0fb23f67947fc1c2622` |
| `NAMS` | `4be379fcf485867e303c0cd948701b2744cfb665ac3251380eb169c7545372ea` |
| `TYPS` | `959b3f3c89f4ee3bdfd74a8e056ffe517ffccfdeb1719628bcb88ed46324d609` |
| `EXPT` | `e527935612ea2db45adb555879686d396e6f1221bd0e11fb62328e99f2acfb72` |
| `FUNC` | `3dba5fbb1c305ea9a54e2ae77d165fc2155f995107e1d16e65b4829bcc411b16` |
| `BODY` | `207709aed328f6ac9da8a3629325c325ca664820ccfd7eccda2ff64e347dd16f` |

## 5.2 Core hash

Input (210 bytes): `56 42 46 63 6F 72 65 00` (`VBFcore` and NUL), `01 00` (`major`), `00 00 00 00` (`required_features`), `02 00 00 00` (`flags & 0x2`), then the six 32-byte leaf hashes in table order.

`core_hash = bfff8e0c2ad144b4e38952188127a99aee3b3c697a6c47f86abe7c99a54d1588`

## 5.3 Full hash

Input (56 bytes): `56 42 46 66 75 6C 6C 00` (`VBFfull` and NUL), `01 00 00 00` (`major`, `minor`), `02 00 00 00` (`flags`), `00 00 00 00` (`required_features`), `00 00 00 00` (`optional_features`), the 32 bytes of `core_hash`. There are no non-core sections.

`full_hash = 818a01c1ef2f9ab4fbf424f1f03f4538a8ebee0b548f5c64e7e8d5be8d4a16a8`

Both values equal those stored in the header at `0x28` and `0x48`.

# 6. What the Verifier Checks on This Module

| Check | Result |
| :--- | :--- |
| 1 `container` | magic, `major` 1, `header_size` 112, flags `LIBRARY`, no features, six sections ascending (1, 2, 3, 7, 9, 10), payloads contiguous from 208, last ends at 297 = `file_size`, leaf hashes, `core_hash`, `full_hash` match |
| 2 `features` | no feature used (no wide integers, no vectors, no atomics, no `EH`) |
| 3 `encoding` | all `ULEB` minimal; `body_size` 48 matches |
| 4 `names` | `demo_sum`, `sum_to`: letters, underscore, no leading digit, sorted, unique, padding two zero bits |
| 5 `types` | `i32`; `fn(i32) -> i32`; entries distinct; ids in range |
| 7 `decl` | one `FUNC` with a function type; one body; export index 0 in range; export path `sum_to` resolves |
| 9 `opcode` | `10`, `01`, `5E`, `02`, `20`, `00` assigned; no feature required |
| 10 `cfg` | `bb0` has no parameters and no predecessor; each block ends with one terminator; edge argument counts match (`bb1` has 2 parameters, both edges from `bb0` and `bb2` pass 2); all blocks reachable; canonical order holds |
| 11 `ssa` | every distance valid; `v2`, `v3` (parameters of `bb1`) dominate `bb2` and `bb3`; `v0` dominates all |
| 12 `typing` | `icmp.slt` operands both `i32` giving `i1` for `brif`; `add.wrap` operands both `i32`; `ret` returns `i32` as `fn` says |
| 16 `limits` | well inside every limit |

# 7. Lowering Sketch

For `x86_64-unknown-linux-gnu`: variant selection finds none; `layout.*` absent; LIR for one function with four blocks; the block parameters of `bb1` become two virtual registers with parallel copies on the edges from `bb0` and `bb2`; `icmp.slt` plus `brif` select a compare-and-branch; the two `add.wrap` select 32-bit adds; the return places the value in the ABI return register. For `aarch64-apple-darwin` the same VBF yields the AArch64 equivalent under AAPCS64 with 16 KiB pages irrelevant to this function. Assembly listings are not shown here (they belong to the architecture documents).

# 8. Cross-Links

[`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) · [`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) · [`5-function-bodies-ssa-and-control-flow.md`](5-function-bodies-ssa-and-control-flow.md) · [`6-operation-set.md`](6-operation-set.md) · [`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md) · [`11-compression-and-size-analysis.md`](11-compression-and-size-analysis.md) · [`17-textual-form-vbfs.md`](17-textual-form-vbfs.md)
