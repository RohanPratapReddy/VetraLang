# DCVBF: TEST VECTORS AND A COMPLETE WORKED EXAMPLE

- **NOTE**: One module, byte by byte, from source to recovered source. The core is the **real 156-byte VBF 2.0 module** `demo_sum` of the VBF worked example ([`../vbf/18-worked-example.md`](../vbf/18-worked-example.md)); the recovery sections are the **real artifacts of the prototype toolchain** `tools_v2` (results file `.dmp/.oth/round4/v2/results.md`; files `demo_sum.dcv.vbf`, `demo_sum.canonical.vtra`, `demo_sum.T1.txt`, `demo_sum.T2.txt`, `dict1.bin`): `RSRC`, `RMAP`, `RNAM`, `RTRV`, `RLIT`, `RAST`, `RIMP` and the two VLZ text streams `RTX1` and `RTX2`, built from the real source and the real module. The real module `convert.vtra` (22 functions) supplies the **measured sizes** of the same sections (Section 7).
- **NOTE (scope of the prototype)**: the prototype builds the recovery **plaintext layer** only. The encryption layer (`DCVM`, `DCVW`, AEAD wraps, tiers, key commitments) is **not built**: the sections are written in the clear, `RRES` is omitted (no residue), and the file has no `DCVM`, so it is **not a conforming DCVBF module** (check 18 would refuse it, test N14 of [`15-conformance-tests.md`](15-conformance-tests.md)); it shows the layer that the encryption wraps. The plaintext sizes are the sizes the encryption layer needs (add 16 bytes per segment for the AEAD tag, [`7-recovery-encryption-and-key-wrapping.md`](7-recovery-encryption-and-key-wrapping.md)). The byte vectors of the first-draft example (keys, nonces, ciphertexts, `DCVM`, wraps for the 297-byte module) are **withdrawn**: they were computed over the removed core and over name pools that no longer exist, and they are recomputed when the encryption layer is built (Section 11).
- **NOTE (labels)**: **COMPUTED** is a byte string produced by the prototype from the specification; **MEASURED** is a size measured by the prototype on the real module; **CONTRACT** is a value of the format contract that the prototype reproduced. All numbers are hexadecimal bytes in transmission order unless stated. The formatter used for levels 1 and 2 is the stand-in `proto-fmt/1` (it prints what the tree says), **not** `vetra fmt` (**PENDING CONVENTION (R14-DCV2-04)**); the `RAST` node kinds are the 16-bit codes of the owner's code tables with `ast_schema` `0x7F` (test schema, **PENDING CONVENTION (R14-DCV2-01)**).
- **NOTE (status)**: DESIGN.

## Table of Contents

1. [Inputs: Source, Core and Canonical Text](#1-inputs-source-core-and-canonical-text)
2. [Keys and Test Constants](#2-keys-and-test-constants)
3. [The uid Space of the Example](#3-the-uid-space-of-the-example)
4. [The Recovery Sections Byte by Byte](#4-the-recovery-sections-byte-by-byte)
5. [The Text Streams and the Names-Only Vectors](#5-the-text-streams-and-the-names-only-vectors)
6. [The Prototype File](#6-the-prototype-file)
7. [Measured Sizes for `convert.vtra`](#7-measured-sizes-for-convertvtra)
8. [Strip-Recovery](#8-strip-recovery)
9. [Back-Conversion and Fidelity](#9-back-conversion-and-fidelity)
10. [Negative Tests of the Prototype](#10-negative-tests-of-the-prototype)
11. [The Encryption Layer and Verification Status](#11-the-encryption-layer-and-verification-status)
12. [Cross-Links](#12-cross-links)

---

# 1. Inputs: Source, Core and Canonical Text

The source file (logical name `demo_sum.vtra`), 201 bytes, LF line endings, final newline, the source of [`../vbf/18-worked-example.md`](../vbf/18-worked-example.md) Section 1:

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

The core is the plain module of 156 bytes (five sections `META`, `TYPS`, `ENTY`, `EXPT`, `FLOW`; no name anywhere). The canonical text that the formatter prints from the recovered tree is `demo_sum.canonical.vtra` (210 bytes): the formatter normalizes the alias spellings `i32` to `int32` and `while` to `$while`:

```vetra
$module: demo_sum;

$fn:"sum_to"(int32 n) -> int32 {
    $var: int32 acc <- 0;
    $var: int32 i <- 0;
    $while (i < n) {
        acc += i;
        i += 1;
    }
    $ret acc;
}

$export: { $fn: { sum_to } }
```

| Quantity | Value |
| :--- | :--- |
| original source SHA-256 | `7239516857f45446dab38bc9bc6df1005191f6d32b079b63b3c4fa9d2c5a7bb0` (201 bytes) |
| canonical text SHA-256 (`canon_sha256`) | `9c40bcae238524d72ee7af7b3fa6ea1a82cd6ee5ea5d1cb50a7996816aad8af1` (210 bytes) |
| plain `core_hash` (= `plain_core_hash`) | `fe299cd4fc32ee46594931a2c0535b509cffd9b0b605ebafc91c972af04068c3` |
| plain `full_hash` | `c1e03789c134cd7ae26b82292e5e237e8173e3208cde2bcbf9d66e2d30d5b5d4` |
| file SHA-256 of the plain module | `80a892b952e73a15c2ade04813654db6958f3e8b4572e893e8ee5c2bca1b5a99` |

The plain values are those of the VBF example (recomputed there with `sha256sum`).

# 2. Keys and Test Constants

The certificate vectors ([`../seal/20-vc-test-vectors-and-worked-example.md`](../seal/20-vc-test-vectors-and-worked-example.md)) and the approval object use these public test keys and one constant; they do not depend on the module and are unchanged. The keys are the RFC 8032 Section 7.1 secret keys TEST 1, TEST 3 and TEST 2 and must never be used for anything real.

| Name | Role | Seed (RFC 8032 secret key) | Public key | `key_id` |
| :--- | :--- | :--- | :--- | :--- |
| `root` | VC root | TEST 1: `9d61b19deffd5a60ba844af492ec2cc44449c5697b326919703bac031cae7f60` | `d75a980182b10ab7d54bfed3c964073a0ee172f3daa62325af021a68f707511a` | `e087db5504a0f9e8767a92df774635cf` |
| `org` | organization CA, `recovery_authority` | TEST 3: `c5aa8df43f9f837bedb7442f31dcb7b166d38535076f094b85ce3a2e0b4458f7` | `fc51cd8e6218a1a38da47ed00230f0580816ed13ba3303ac5deb911548908025` | `d5b55f45b90a7b2195b79877dd2c3fbe` |
| `holder` | recovery officer, wrap recipient | TEST 2: `4ccd089b28ff96da9db6c346ec114e0f5b8a319f35aba624da8cf6ed4fb8a6fb` | `3d4017c3e843895a92b70aa74d1b7ebc9c982ccf2ec4968cc0cd55f12af4660c` | `ab70650468b2236b6b12b35d7a4e1905` |

`key_id(P) = SHA-256("vetra-seal/v1/keyid\0" || P)[0..16]`. The test `rec_id` is the first 16 bytes of `SHA-256("dcvbf test rec_id")`: `96fcae777dedf63e06261b690052cec7` (recomputed with `sha256sum`; the prototype file has no `DCVM` and therefore no `rec_id` of its own).

# 3. The uid Space of the Example

The recovery tables are keyed by an enumeration that extends the core uids ([`6-recovery-payload-sections.md`](6-recovery-payload-sections.md) Section 1.1). It is reproducible from the decoded core alone: for `demo_sum` it is (all ASSIGNED, in this order):

| Order | Range | Content | In `demo_sum` |
| :-: | :--- | :--- | :--- |
| 1 | `[0, 1)` | entities | uid 0: the function (`sum_to`) |
| 2 | `[1, 3)` | types | uid 1: `i32`; uid 2: `fn(i32) -> i32` |
| 3 | `[3, 3)` | struct and union fields | none |
| 4 | `[3, 9)` | values of function 0 (`%v0` to `%v5`) | uid 3: `%v0` = `n`; uid 4: `%v1` = the constant 0; uid 5: `%v2` = `acc`; uid 6: `%v3` = `i`; uids 7, 8: `%v4`, `%v5` |
| 4 | `[9, 13)` | blocks of function 0 (`bb0` to `bb3`) | uids 9 to 12 |
| 5 | from 13 | source-only items | uid 13: the module path segment `demo_sum` (role 8) |

`core_uid_count` is 13. The value uid of a source variable is the **lowest numbered live core value that carries it** (`acc` is the loop-head parameter `%v2` = uid 5, `i` is `%v3` = uid 6); this rule is a decision of the prototype (**PENDING CONVENTION (R14-DCV2-11)**, Section 10).

# 4. The Recovery Sections Byte by Byte

All plaintext, before inner compression and encryption (COMPUTED by the prototype; the bytes are those of the file `demo_sum.dcv.vbf`, Section 6).

| Kind | Section | Tier | Bytes | Role in this module |
| :-: | :--- | :-: | -: | :--- |
| 50 | `RSRC` | 1 | 84 | one file: size, hashes, end of line, formatter identity, the layout script |
| 51 | `RMAP` | 1 | 13 | source map |
| 52 | `RNAM` | 1 | 8 | the name table keyed by uid |
| 53 | `RTRV` | 2 | 7 | two groups of blank lines |
| 54 | `RLIT` | 2 | 3 | two literal spellings |
| 55 | `RAST` | 2 | 217 | the source tree, 36 nodes |
| 56 | `RIMP` | 2 | 1 | no import statement |
| 58 | `RTX1` | 1 | 44 | tier 1 text stream (VLZ, 50 bytes raw) |
| 59 | `RTX2` | 2 | 7 | tier 2 text stream (VLZ, 4 bytes raw) |
| | total | | 384 | |

`RRES` (57) is omitted: no item was removed from the core.

## 4.1 `RSRC` (84 bytes, kind 50)

```text
01 c9 01 7239516857f45446dab38bc9bc6df1005191f6d32b079b63b3c4fa9d2c5a7bb0 00 02 9c40bcae238524d72ee7af7b3fa6ea1a82cd6ee5ea5d1cb50a7996816aad8af1 01 0b 88 01 0a 28 0a 40 0a 60 0a 3c 06 98 03
```

| Bytes | Field |
| :--- | :--- |
| `01` | `file_count` 1 (the file name is the first string of segment S2 of `RTX1`) |
| `c9 01` | `size` 201 |
| 32 bytes | `sha256` of the original: `7239516857f4...5a7bb0` |
| `00` | `eol` LF |
| `02` | `flags`: bit 1, final newline present |
| 32 bytes | `canon_sha256`: `9c40bcae...ad8af1` |
| `01` | `fmt`: the string at index 0 of segment S3 plus one (`proto-fmt/1`) |
| `0b` | `nops` 11 |
| `88 01 0a 28 0a 40 0a 60 0a 3c 06 98 03` | the layout script, 11 `ULEB` operations (Section 9.2) |

## 4.2 `RMAP` (13 bytes, kind 51)

```text
01 00 01  00 00 00 14 96 01 03  01 00 03
```

| Bytes | Field |
| :--- | :--- |
| `01` | `func_count` 1 |
| `00` | `uid_delta` 0: the function entity uid 0 |
| `01` | `nrows` 1 |
| `00 00` | row: `block` 0, `insn` 0 |
| `00` | `file_delta` 0 |
| `14` | `start_delta` 20: the span starts at byte 20 (the `$fn` after `$module: demo_sum;` and the blank line) |
| `96 01` | `len` 150: the span is the whole function declaration (bytes 20 to 169) |
| `03` | `node` 3: the `RAST` node of the function declaration (`$fn`) |
| `01 00 03` | `entity_count` 1; `uid_delta` 0; `node` 3 |

A row is written where the origin statement changes and applies until the next row (a decision of the prototype, **PENDING CONVENTION (R14-DCV2-11)**); all instructions of `demo_sum` have the function as origin, so one row suffices. One row per instruction would be 7 rows.

## 4.3 `RNAM` (8 bytes, kind 52)

```text
05 0d 00 04 02 00 0d 08
```

| Bytes | Row | uid | Role | Name (string of segment S1) |
| :--- | :-: | :-: | :--- | :--- |
| `05` | | | `n_rows` 5 | |
| `0d` | | | `core_uid_count` 13 | |
| `00` | 1 | 0 | `X` 0: implied, function | `sum_to` |
| `04` | 2 | 3 | `X` 0: implied, value (`uid_delta` 2) | `n` |
| `02` | 3 | 5 | `X` 0: implied, value (`uid_delta` 1) | `acc` |
| `00` | 4 | 6 | `X` 0: implied, value (`uid_delta` 0) | `i` |
| `0d 08` | 5 | 13 | `X` 1, `uid_delta` 6: role byte `08` = module path segment | `demo_sum` |

The four-row prefix `04 0d 00 04 02 00` is the **names-only vector** of the format contract (Section 5.1); the complete recovery of the module also needs the module path segment, a source-only uid 13 (erratum ERR-8: an incompleteness of the contract vector, not an error).

## 4.4 `RTRV` (7 bytes, kind 53)

```text
02 03 18 01 1f 18 01
```

`item_count 2`. Item 1: `node_delta 3` (node 3, the `$fn`), `pk 18` (`0x18`: position bits 0 to 2 are `0` leading, kind bits 3 to 5 are `3` blank lines), count `01`: one blank line before the function. Item 2: `node_delta 0x1f = 31` (node 34, the export statement), `pk 18`, count `01`: one blank line before the export. Blank lines carry no text, so segment S5 is empty.

## 4.5 `RLIT` (3 bytes, kind 54)

```text
02 00 00
```

`lit_count 2`, two entries of `kind 0` (integer); the spellings are the strings of segment S4 of `RTX2`: `0` and `1` (the `0` is used by two nodes, the `1` by one).

## 4.6 `RIMP` (1 byte, kind 56)

```text
00
```

`stmt_count 0`: the module has no import statement.

## 4.7 `RAST` (217 bytes, kind 55)

```text
7f0100240086030002b00100088300010f020d00900400008300010f02000a8601000b86020007870001090942028300010f02030787000109094202860400048604000010000007870001090942028300010f0205008200010e0300048604000010000007870001090942028300010f0206008200010e030003c1020007850201000a0772028300010f0206028300010f02030286020008850201000a0073028300010f0205028300010f020608850201000a0073028300010f0206008200010e030100300100028300010f020509860100008300010f0200
```

Header `7f 01 00 24`: `ast_schema` `0x7F` (test schema), `file_count 1`, root node 0, `node_count` 36 (`0x24`). Each node is `kind` (`u16` little-endian), `child_count`, `attr_count`, attributes `(tag u8, vtype u8, value)`. Attribute value types used: `uid_ref` (`vtype 2`, tag `0x0F` is `0x8B0F`), `lit_ref` (`vtype 3`, tag `0x0E`), `tag_byte` (`vtype 9`, tag `0x09`) and `code16` (`vtype 10`, tag `0x00` is `0x8B00`, the written operator spelling).

| Id | Bytes | Kind | Meaning | Attributes | Source |
| :-: | :--- | :--- | :--- | :--- | :--- |
| 0 | `00 86 03 00` | `0x8600` | file root, 3 children | | the file |
| 1 | `02 b0 01 00` | `0xB002` | `$module`, 1 child | | `$module: demo_sum;` |
| 2 | `08 83 00 01 0f 02 0d` | `0x8308` | module path segment | `uid_ref` 13 | `demo_sum` |
| 3 | `00 90 04 00` | `0x9000` | `$fn`, 4 children | | the function declaration |
| 4 | `00 83 00 01 0f 02 00` | `0x8300` | function name | `uid_ref` 0 | `sum_to` |
| 5 | `0a 86 01 00` | `0x860A` | parameter list, 1 child | | `(i32 n)` |
| 6 | `0b 86 02 00` | `0x860B` | parameter, 2 children | | `i32 n` |
| 7 | `07 87 00 01 09 09 42` | `0x8707` | dtype tag reference | `tag_byte` `0x42` (`int32`) | `i32` |
| 8 | `02 83 00 01 0f 02 03` | `0x8302` | value name | `uid_ref` 3 | `n` |
| 9 | `07 87 00 01 09 09 42` | `0x8707` | dtype tag reference (result type) | `tag_byte` `0x42` | `i32` |
| 10 | `02 86 04 00` | `0x8602` | block, 4 children | | the body |
| 11 | `04 86 04 00` | `0x8604` | binding statement, 4 children | | `$var: i32 acc <- 0;` |
| 12 | `00 10 00 00` | `0x1000` | `$var` | | `$var:` |
| 13 | `07 87 00 01 09 09 42` | `0x8707` | dtype tag reference | `tag_byte` `0x42` | `i32` |
| 14 | `02 83 00 01 0f 02 05` | `0x8302` | value name | `uid_ref` 5 | `acc` |
| 15 | `00 82 00 01 0e 03 00` | `0x8200` | integer literal | `lit_ref` 0 | `0` |
| 16 | `04 86 04 00` | `0x8604` | binding statement, 4 children | | `$var: i32 i <- 0;` |
| 17 | `00 10 00 00` | `0x1000` | `$var` | | `$var:` |
| 18 | `07 87 00 01 09 09 42` | `0x8707` | dtype tag reference | `tag_byte` `0x42` | `i32` |
| 19 | `02 83 00 01 0f 02 06` | `0x8302` | value name | `uid_ref` 6 | `i` |
| 20 | `00 82 00 01 0e 03 00` | `0x8200` | integer literal | `lit_ref` 0 | `0` |
| 21 | `03 c1 02 00` | `0xC103` | `$while`, 2 children | | `while (...) {...}` |
| 22 | `07 85 02 01 00 0a 07 72` | `0x8507` | binary expression, 2 children | `code16` `0x7207` (`<`) | `i < n` |
| 23 | `02 83 00 01 0f 02 06` | `0x8302` | value name | `uid_ref` 6 | `i` |
| 24 | `02 83 00 01 0f 02 03` | `0x8302` | value name | `uid_ref` 3 | `n` |
| 25 | `02 86 02 00` | `0x8602` | block, 2 children | | the loop body |
| 26 | `08 85 02 01 00 0a 00 73` | `0x8508` | assignment expression, 2 children | `code16` `0x7300` (`+`) | `acc += i;` |
| 27 | `02 83 00 01 0f 02 05` | `0x8302` | value name | `uid_ref` 5 | `acc` |
| 28 | `02 83 00 01 0f 02 06` | `0x8302` | value name | `uid_ref` 6 | `i` |
| 29 | `08 85 02 01 00 0a 00 73` | `0x8508` | assignment expression, 2 children | `code16` `0x7300` (`+`) | `i += 1;` |
| 30 | `02 83 00 01 0f 02 06` | `0x8302` | value name | `uid_ref` 6 | `i` |
| 31 | `00 82 00 01 0e 03 01` | `0x8200` | integer literal | `lit_ref` 1 | `1` |
| 32 | `00 30 01 00` | `0x3000` | `$ret`, 1 child | | `$ret acc;` |
| 33 | `02 83 00 01 0f 02 05` | `0x8302` | value name | `uid_ref` 5 | `acc` |
| 34 | `09 86 01 00` | `0x8609` | export statement, 1 child | | `$export: { $fn: { sum_to } }` |
| 35 | `00 83 00 01 0f 02 00` | `0x8300` | function name | `uid_ref` 0 | `sum_to` |

Total: 4 header bytes plus 213 node bytes = 217. Compound assignment `+=` is **not** a distinct construct code: it is an assignment node whose operator attribute holds the arithmetic operator (`+`); this is a decision of the prototype because the registry has no code for the compound spellings (**PENDING CONVENTION (R14-DCV2-11)**). Every `uid_ref` is below `core_uid_count` 13 except node 2 (the source-only module segment, uid 13).

# 5. The Text Streams and the Names-Only Vectors

## 5.1 The names-only vectors (CONTRACT, reproduced)

The vectors of the format contract cover the names of the core only (no module path segment):

| Vector | Bytes | Meaning |
| :--- | :--- | :--- |
| `RNAM`, names only | `04 0d 00 04 02 00` | 4 rows, `core_uid_count` 13; uids 0, 3, 5, 6 (rebuilt by the prototype from the uid space) |
| tier 1 text, names only | `sum_to NUL n NUL acc NUL i NUL demo_sum.vtra NUL` (29 bytes) | four names (S1), one file name (S2) |
| its VLZ stream, `dict_id 0` | `03 00 1d 39 9e 35 2e 19 09 40 16 a7 f3 d0 df cf a3 07 f9 e7 7b f4 67 ae 96 41 71 94 d2 a6 df a0` | 32 bytes |
| its VLZ stream, `dict_id 1` | `03 01 1d 89 9b db 0b 64 60 64 f2 b4 5e ac 9b c4 4f a7 62 30 c5 c7 e9 77 28 58 5d f0` | 28 bytes (decoded and re-encoded by the prototype, equal) |

## 5.2 The complete streams of the example

The complete recovery text of `demo_sum` is one string layout, split at the tier boundary ([`6-recovery-payload-sections.md`](6-recovery-payload-sections.md) Section 10):

| Stream | Plaintext (segments) | Raw bytes | VLZ stream | Stored bytes |
| :--- | :--- | -: | :--- | -: |
| `RTX1` (`dict_id 1`) | S1 `sum_to NUL n NUL acc NUL i NUL demo_sum NUL`; S2 `demo_sum.vtra NUL`; S3 `proto-fmt/1 NUL` | 50 | `03 01 32 89 9b db 0b 64 60 64 f2 b4 5e ac 9b c4 4f a7 62 30 c5 c7 fc ed ba e8 77 c9 f9 d6 78 58 8b bd f7 04 f7 47 e8 f2 76 88 61 80` | 44 |
| `RTX2` (`dict_id 2`) | S4 `0 NUL 1 NUL` (S5, S6, S7, S8 empty) | 4 | `03 02 04 18 00 1f 14` | 7 |

`RTX1`: `props 03` (`lc 3, lp 0, pb 0`), `dict_id 01`, `raw_len 0x32` = 50, then 41 range coder bytes. `RTX2`: `props 03`, `dict_id 02` (dictionary 1 followed by the 50-byte `RTX1` plaintext), `raw_len 04`, 4 range coder bytes. Both streams were **decoded with the frozen dictionary** (`dict1.bin`, 8780 bytes, SHA-256 `86fd2e4dd26ef3594722322aa7974fae0e948e66ed0b87e49feccc6711951ab0`, equal to the specification) and produced exactly the plaintexts above (rechecked here). `RTX2` is larger than its raw text (7 against 4 bytes): the rule that a compressed section must be smaller applies to plain VBF sections, while kinds 58 and 59 always carry `inner_comp 2`.

# 6. The Prototype File

`demo_sum.dcv.vbf`: **568 bytes**, SHA-256 `e0ba664f3b394de59ec04c005d82bc35c5ff80cdf48266189d61d1df2d1a2a3d`. The module is the plain core plus the nine recovery sections above, all with the `OPTIONAL` section flag, in clear, with the feature bit `DCV` (12) set.

| Header field | Bytes | Value |
| :--- | :--- | :--- |
| `major`, `minor` | `02 00 00 00` | 2.0 |
| `header_size` | `60 00` | 96 |
| `flags` | `03 00` | `HAS_DEBUG` (a non-core section is present) and `LIBRARY` |
| `required_features` | `00 10 00 00` | `0x1000`: bit 12 `DCV` |
| `optional_features` | `00 00 00 00` | none |
| `file_size` | `38 02 00 00` | 568 |
| `section_count` | `0e 00` | 14 |
| `core_hash` | `ff033997d06fce5b205948822e4fc96ad82405e0d658f4d065cb79b962f54054` | DCV `core_hash` (differs from the plain value: `required_features` is hashed) |
| `full_hash` | `80be032a1cd88d47c5477d902a6f27790a0f851aa2ec1397bbb0266093223299` | covers the nine recovery leaves |

Section table (43 bytes; the plain table is 15 bytes plus 28 bytes for the nine new entries; `flags` `01` is `OPTIONAL`):

| Bytes | Kind | Stored size | Payload offset |
| :--- | :--- | -: | -: |
| `01 00 07` | 1 `META` | 7 | 139 |
| `03 00 07` | 3 `TYPS` | 7 | 146 |
| `06 00 03` | 6 `ENTY` | 3 | 153 |
| `07 00 03` | 7 `EXPT` | 3 | 156 |
| `0a 00 19` | 10 `FLOW` | 25 | 159 |
| `32 01 54` | 50 `RSRC` | 84 | 184 |
| `33 01 0d` | 51 `RMAP` | 13 | 268 |
| `34 01 08` | 52 `RNAM` | 8 | 281 |
| `35 01 07` | 53 `RTRV` | 7 | 289 |
| `36 01 03` | 54 `RLIT` | 3 | 296 |
| `37 01 d9 01` | 55 `RAST` | 217 | 299 |
| `38 01 01` | 56 `RIMP` | 1 | 516 |
| `3a 01 2c` | 58 `RTX1` | 44 | 517 |
| `3b 01 07` | 59 `RTX2` | 7 | 561 |

Check of the arithmetic: `96 + 43 + (7 + 7 + 3 + 3 + 25) + (84 + 13 + 8 + 7 + 3 + 217 + 1 + 44 + 7) = 139 + 45 + 384 = 568`.

Leaf hashes of the recovery sections (`logical_flags` 1 = `OPTIONAL`; recomputed with `printf`, `xxd` and `sha256sum`; the five core leaves are those of [`../vbf/18-worked-example.md`](../vbf/18-worked-example.md) Section 5.1):

| Kind | Section | Leaf (SHA-256) |
| :-: | :--- | :--- |
| 50 | `RSRC` | `139a825a8e1666a1567ddb3fd9cab6aa82f341b5808cbddc0c94facbea44d827` |
| 51 | `RMAP` | `c5e5b42fd9b51e2ac94391be20c6a62e0a8122d5cbe6fbc506a5fa5d19d3b5ef` |
| 52 | `RNAM` | `98530c8f5126880670a95b28e235d5a2f2a5ddc99cec8fd627c3e8dfef135535` |
| 53 | `RTRV` | `9471f9f0277e531dfe1098521ca2ac62daf0fb3ec69bb2711e289d305cc799d3` |
| 54 | `RLIT` | `24e6584244e178ce10f1457d0be935f6c52c02bcaba4c35fa22c95b4889a8d31` |
| 55 | `RAST` | `e802c29a284bb60e821662c43a535c376342f1889da56e16ee40da9ce309d31b` |
| 56 | `RIMP` | `4efade41427430ec0140fbb0daad187ed3be4b793bb4ad53ede598039565651a` |
| 58 | `RTX1` | `2f84343b75592a4e617b860040a4cea4f20f488e0c933bc67ab6234f24e3fa10` |
| 59 | `RTX2` | `dfc2375794aebf022d65b5197b61416502cbdebfd32efc3c94da070a19c8076d` |

The DCV `core_hash` input is `"VBFcore" 00 || 02 00 || 00 10 00 00 || 02 00 00 00 ||` the five core leaves; the DCV `full_hash` input is `"VBFfull" 00 || 02 00 00 00 || 03 00 00 00 || 00 10 00 00 || 00 00 00 00 ||` the DCV `core_hash` and the nine leaves above in table order. Both values were recomputed here and equal the header.

# 7. Measured Sizes for `convert.vtra`

The same sections for the real module (source 9468 bytes, 1451 `RAST` nodes, 130 `RNAM` rows of which 16 are source-only, 32 literals, 10 one-line block flags). MEASURED by the prototype; inner VLZ is `props 0x00` without a dictionary for the structure sections; the last column is what is stored when the compressed form is smaller. This **answers R14-DCV2-08**.

| Section | Raw bytes | Inner VLZ | Stored with inner VLZ when smaller |
| :--- | -: | -: | -: |
| `RAST` | 9238 | 1600 | 1600 |
| `RMAP` | 1475 | 1033 | 1033 |
| `RNAM` | 151 | 67 | 67 |
| `RTRV` | 118 | 56 | 56 |
| `RLIT` | 33 | 15 | 15 |
| `RSRC` | 74 | 51 | 51 |
| `RIMP` | 4 | 7 | 4 |
| `RTX1` (VLZ, `dict_id 1`) | 308 | already VLZ | 308 |
| `RTX2` (VLZ, `dict_id 2`) | 1165 | already VLZ | 1165 |
| **total** | **12,566** | | **4299** |

**Correction of the results file.** The prototype results file prints the stored total as 5751 bytes. That figure is a summation error of the report script: it adds the 1452-byte inner VLZ size of the per-instruction `RMAP` alternative (a variant that is not written) to the nine stored sections. The nine stored sizes of the column above add up to 4299 bytes (1600 + 1033 + 67 + 56 + 15 + 51 + 4 + 308 + 1165), which is the value used throughout these documents; the raw total 12,566 is unaffected.

`RAST` is 6.4 bytes per node raw (1451 nodes; 2902 bytes of it are the `u16` kinds and the counts, the structure that a frequency-ordered code table could shrink, **PENDING CONVENTION (R14-DCV2-06)**). `RMAP` has 188 rows (a row only where the origin statement changes); one row per instruction would be 399 rows, 3010 bytes raw and 1452 bytes with VLZ. The tier 1 sections (`RSRC`, `RMAP`, `RNAM`, `RTX1`) are 51 + 1033 + 67 + 308 = 1459 stored bytes; the tier 2 sections are 4 + 56 + 15 + 1600 + 1165 = 2840 bytes. Encrypted, each section grows by 16 bytes per segment (nine sections, one segment each: 144 bytes); the whole recovery payload of `convert.vtra` is therefore about 4.4 KB (4299 + 144 = 4443 bytes) for a 1.7 KB core (and 9.5 KB of source), before `DCVM` and `DCVW`.

| Text stream | Raw | VLZ result | Comparison |
| :--- | -: | -: | :--- |
| `RTX1` (names in uid order, file name, tool line) | 780 | 308 | no dictionary: 338 |
| `RTX2` (literals, comments, inserts, imports) | 2617 | 1165 | dictionary 1 only: 1228; no dictionary: 1285 |
| both as one single stream, dictionary 1 | 3397 | 1448 | two streams total 1473: the price of the tier boundary is **1.7 percent** |
| both as one single stream, no dictionary | 3397 | 1510 | |

The format contract estimated tier 1 text 713 bytes to 253 bytes and tier 2 text 2608 bytes to 1162 bytes for names, literals and comments only; the real streams are larger on the tier 1 side because they also hold the 16 source-only names (constants and struct names) and the file and tool lines (erratum ERR-15). For `demo_sum` (source 201 bytes): `RNAM` 8, `RLIT` 3, `RTRV` 7, `RAST` 217, `RMAP` 13, `RSRC` 84, `RIMP` 1, `RTX1` 44, `RTX2` 7.

# 8. Strip-Recovery

Removing the kinds 50 to 59, clearing the feature bit `DCV` and the flag `HAS_DEBUG` (no other non-core section remains), rewriting the table and recomputing the sizes and both hashes ([`9-strip-recovery-and-downgrade-resistance.md`](9-strip-recovery-and-downgrade-resistance.md)) gives:

| Quantity | DCV module (568 bytes) | After strip-recovery |
| :--- | :--- | :--- |
| bytes | the file of Section 6 | **equal, byte for byte, to the plain 156-byte module** (file SHA-256 `80a892b9...5a99`) |
| `core_hash` | `ff033997d06fce5b...f54054` | `fe299cd4fc32ee46...4068c3` = `plain_core_hash` |
| `full_hash` | `80be032a1cd88d47...223299` | `c1e03789c134cd7a...d5b5d4` |
| `required_features` | `0x1000` | `0` |
| `flags` | `HAS_DEBUG`, `LIBRARY` | `LIBRARY` |

The prototype checked the equality of the output with the plain module and of `plain_core_hash` for both `demo_sum` and `convert.vtra` (plain `core_hash` `6ca76ac17dbf4e23...`, DCV `core_hash` `0c0c389755bdf209...`). The lowering of the DCV module and of its plain projection reads the same five core sections and therefore produces the same machine code.

# 9. Back-Conversion and Fidelity

## 9.1 Printing the tree

A holder of the tier 2 key rebuilds the tree from `RAST`, the names from `RNAM` and `RTX1`, the literals from `RLIT` and `RTX2`, the comments and blank lines from `RTRV` and prints with the formatter named by `RSRC` (`proto-fmt/1`). The result for `demo_sum` is the canonical text of Section 1; its SHA-256 equals `canon_sha256` (`9c40bcae...ad8af1`), so **fidelity 1 is met**. The printed text is **not** the original: the canonical form says `int32` and `$while`, the author wrote `i32` and `while`.

## 9.2 The layout script (fidelity 2)

The 11 operations of `RSRC` (`ULEB` `v`, `n = v >> 2`, `kind = v & 3`; 0 copy, 2 skip; no kind 1 (insert) occurs, so segment S6 of `RTX2` is empty) turn the 210-byte canonical text into the 201-byte original:

| Op | `ULEB` | `kind` | `n` | Effect on the canonical text |
| :-: | :--- | :--- | -: | :--- |
| 1 | `88 01` | copy | 34 | `$module: demo_sum;`, the blank line, `$fn:"sum_to"(i` |
| 2 | `0a` | skip | 2 | `nt` (of `int32`: the parameter type becomes `i32`) |
| 3 | `28` | copy | 10 | `32 n) -> i` |
| 4 | `0a` | skip | 2 | `nt` (the result type) |
| 5 | `40` | copy | 16 | `32 {` and the next line up to `$var: i` |
| 6 | `0a` | skip | 2 | `nt` |
| 7 | `60` | copy | 24 | `32 acc <- 0;` and the next line up to `$var: i` |
| 8 | `0a` | skip | 2 | `nt` |
| 9 | `3c` | copy | 15 | `32 i <- 0;` and the indent of the loop line |
| 10 | `06` | skip | 1 | `$` of `$while` (the original wrote `while`) |
| 11 | `98 03` | copy | 102 | the rest of the file |

After the last operation the cursor equals 210, the canonical length (checked). The script has 9 deleted bytes and 0 inserted bytes (skips only); applying it gives 201 bytes whose SHA-256 is `7239516857f4...5a7bb0` (recomputed here from the decoded streams and the file): **fidelity 2 is met**. For `demo_sum` the claim must be `byte_identical` (`fidelity 2`) to restore the original text: `canonical` alone returns the normalized spelling.

## 9.3 Fidelity notes

| Note | Statement |
| :--- | :--- |
| alias spellings | the canonical formatter normalizes `i32` to `int32` and `while` to `$while`; a module whose source uses aliases needs the layout script for level 2 (`demo_sum`: 11 operations, 0 inserted bytes); a source written in the canonical spellings has an empty script |
| `convert.vtra` | a fixed point of the formatter: a single copy operation, 0 inserted bytes; the canonical text equals the original text **provided the 10 one-line block flags are present** (attribute `0x8B10`, a proposed code written through the `0xFF` escape), because the author of `convert.vtra` writes identical statements in both layouts and the formatter cannot derive the layout from the tree; without the flag level 1 would need the layout script |
| level 0 check | recompiling the recovered `convert.vtra` gives `core_hash` `6ca76ac17dbf4e23c5404ceac0809be5a264077d574a5d4a04e40ff7872183a2`, equal to `plain_core_hash` |
| function texts | the source text of `clib_digit_value`, `c_abs`, `c_atoi` and `c_div` is reproduced inside the recovered canonical text |
| the formatter | `proto-fmt/1` prints what the tree says (blank lines and comments from `RTRV`, one-line blocks from the flag); it is a stand-in; a real `vetra fmt` has no identity yet (**PENDING CONVENTION (R14-DCV2-04)**) |

# 10. Negative Tests of the Prototype

Nine corrupted copies of the recovery sections, each rejected by the expected check:

| # | Corruption | Reported by | Maps to |
| :-: | :--- | :--- | :--- |
| 1 | `RNAM` `core_uid_count` wrong (452 against 451 in the enumeration of the core) | `core_uid_count` check | `ERR_DCV_SOURCE_INVALID` |
| 2 | `RNAM` row count disagrees with the text | trailing bytes in `RNAM` | `ERR_DCV_SOURCE_INVALID` |
| 3 | `RTX1` with `dict_id 2` | unknown `dict_id` | `ERR_DCV_UNSUPPORTED_FEATURE` |
| 4 | `RTX2` truncated | segment counts do not consume the text | `ERR_DCV_SOURCE_INVALID` |
| 5 | `RAST` truncated | `V3.01` | `ERR_DCV_SOURCE_INVALID` |
| 6 | `RAST` `lit_ref` out of range | `lit_ref` out of range | `ERR_DCV_SOURCE_INVALID` |
| 7 | `RSRC` original hash flipped | fidelity check | `ERR_DCV_FIDELITY_UNMET` |
| 8 | `RTX1` replaced by another text | VLZ distance beyond the history | `ERR_DCV_SOURCE_INVALID` (cause `ERR_INTERP_BYTECODE_VERIFY`, `V1.13`) |
| 9 | feature bit `DCV` cleared while kinds 50 to 59 are present | `V2.03` (check 2 `features`) | `ERR_INTERP_BYTECODE_VERIFY` (the plain VBF verifier refuses; test N15) |

The mapping of the prototype's messages onto registry entries is that of [`12-dcvbf-error-enum.md`](12-dcvbf-error-enum.md); no new code exists.

## 10.1 Decisions of the prototype that the contract left open (**PENDING CONVENTION (R14-DCV2-11)**)

These are the **defaults applied** until the owner states the final rules (erratum ERR-9 to ERR-11); every vector of this file depends on them.

| Item | Default applied (the prototype's choice) | The owner must state |
| :--- | :--- | :--- |
| nominal struct names of merged types | `CStrtol` and `CStrtoul` share one `TYPS` entry, so they cannot be keyed by one core uid: they are two source-only names of role 5 | the final rule for names of merged types |
| constants folded into the code | `CSTRTO_*`, `C_EINVAL`, `INT64_MIN` and the like are source-only names: role 1 when declared in this file, role 7 when declared in an import | the roles |
| the module path segment | a source-only uid (role 8): uid 13 for `demo_sum` | confirmation |
| which core value names a source variable | the **lowest numbered live core value** that carries it (a parameter, a loop block parameter, an `alloca`); a variable whose value was removed as dead code gets a source-only uid (role 2) | the variable-to-value mapping |
| registry codes | compound assignment is an assignment node (`0x8508`) whose operator attribute holds the code of the arithmetic operator; `imp_ref` attribute tag `0x8B11` and the one-line block flag `0x8B10` are **proposed** codes written through the `0xFF` escape, `ast_schema 0x7F` | the codes in the registry (the registry has none for `+=`, `-=`, `*=`, for the `imp_ref` tag and for the one-line block) |
| meaning of an `RMAP` row | a row is written where the origin statement changes and applies until the next row (188 rows for `convert.vtra`, 1475 bytes raw, 1033 bytes with VLZ); the alternative, one row per instruction, is 399 rows and 3010 bytes raw, 1452 with VLZ | the meaning of a row |

# 11. The Encryption Layer and Verification Status

**Not built.** The prototype has no `DCVM`, `DCVW`, key derivation, AEAD or key commitment. A conforming module needs, in addition to the sections of Section 4: `DCVM` with `dcv_major 2`, the section list (kind, tier, `inner_comp`, `enc_len`, `raw_len`, nonce prefix, `pt_sha256`) and the two key commitments; `DCVW` with at least one wrap (or the container records of a sealed payload); and each section replaced by its ciphertext, `enc_len + 16` bytes per segment ([`5-recovery-manifest-and-wrap-sections.md`](5-recovery-manifest-and-wrap-sections.md), [`7-recovery-encryption-and-key-wrapping.md`](7-recovery-encryption-and-key-wrapping.md)). The `DCVM` section list for `demo_sum` would have nine entries; `raw_len` of each is the plaintext size of Section 4 (84, 13, 8, 7, 3, 217, 1, 50, 4: for the text streams `raw_len` is the VLZ `raw_len`, and the stored plaintext is the stream of 44 and 7 bytes). The first byte vectors of this layer for the 156-byte module are produced when the layer is built; the values of the first draft are withdrawn.

| Group | Values | Method |
| :--- | :--- | :--- |
| the 156-byte core, its hashes, the plain file SHA-256 | Section 1 | prototype encoder; hashes also recomputed with `sha256sum` (see [`../vbf/18-worked-example.md`](../vbf/18-worked-example.md) Section 9) |
| the nine recovery sections and their hex | Section 4 | prototype (`tools_v2`); `RSRC`, `RMAP`, `RNAM`, `RTRV`, `RLIT`, `RIMP` fields and the 36 nodes of `RAST` re-decoded here from the bytes of the file |
| the two VLZ streams, the dictionary hash | Section 5 | prototype VLZ; both streams decoded again with the frozen dictionary here (private script, host only) and equal to the plaintexts; dictionary SHA-256 recomputed |
| the layout script and canonical hash | Section 9 | applied here to `demo_sum.canonical.vtra` (private script): the result equals the original and the SHA-256 values match |
| leaf hashes of the recovery sections, DCV `core_hash`, DCV `full_hash`, file SHA-256 | Section 6 | **recomputed here with `printf`, `xxd` and `sha256sum`**; equal to the file header |
| strip-recovery output equals the plain module | Section 8 | prototype proof, plus the two recomputed `core_hash` values |
| sizes of `convert.vtra` | Section 7 | prototype (MEASURED) |
| test keys and `rec_id` | Section 2 | the keys are the RFC 8032 vectors; `rec_id` recomputed with `sha256sum` |
| encryption layer | | not built, no vector |

No second independent implementation of the recovery writer exists; the values are design-level until a compiler under `vetra/` reproduces them.

## 11.1 Unified 64-Bit Word Framing and UVCF Mapping (Additive)

When the v2.0 `demo_sum` recovery sections above are transported or stored under the **Unified 64-Bit (8-Byte) Word Framing** (`[Byte 7 MSB Classifier:8 (bits[63:56]) | Bytes 6..4 Header:24 (bits[55:32]) | Bytes 3..0 Payload/IDs:32 (bits[31:0])]`), each recovery record carries its MSB classifier (`0x81` for `RTRV`/`RLIT`/`RSRC`/`RTX2`, `0x83` for `RIMP` dynamic imports, `0x84` for dynamic module/container signatures, with `0x00` reserved for the 56-bit error band `[0x00:8 | ns:24 | local:32]`). Bulk pools (`CNST`/`DATA`, `INOD`/`ELNK` DAG arrays, and the `RTX1`/`RTX2` text runs) map to UVCF `domain 26 subtype 3` (`N = 64`) segments and `compressed=1`/`encrypted=1`/`sealed=1` wrappers ([`../../conventions/unified-value-container-format.md`](../../conventions/unified-value-container-format.md)), preserving all v2.0 plaintext byte vectors and hashes above unchanged.

# 12. Cross-Links

[`5-recovery-manifest-and-wrap-sections.md`](5-recovery-manifest-and-wrap-sections.md) · [`6-recovery-payload-sections.md`](6-recovery-payload-sections.md) · [`7-recovery-encryption-and-key-wrapping.md`](7-recovery-encryption-and-key-wrapping.md) · [`9-strip-recovery-and-downgrade-resistance.md`](9-strip-recovery-and-downgrade-resistance.md) · [`15-conformance-tests.md`](15-conformance-tests.md) · [`19-status-licensing-and-pending-conventions.md`](19-status-licensing-and-pending-conventions.md) · [`../vbf/18-worked-example.md`](../vbf/18-worked-example.md) · [`../vbf/11-compression-and-size-analysis.md`](../vbf/11-compression-and-size-analysis.md) · [`../seal/9-test-vectors-and-worked-example.md`](../seal/9-test-vectors-and-worked-example.md) · [`../seal/20-vc-test-vectors-and-worked-example.md`](../seal/20-vc-test-vectors-and-worked-example.md)
