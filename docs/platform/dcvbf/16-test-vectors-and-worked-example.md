# DCVBF: TEST VECTORS AND A COMPLETE WORKED EXAMPLE

- **NOTE**: One complete DCVBF module, byte by byte, from source to the final file: the core is the **real, verified VBF module of the VBF worked example** ([`../vbf/18-worked-example.md`](../vbf/18-worked-example.md), `demo_sum`, 297 bytes), extended with five recovery sections for its source. An implementation must reproduce every value here exactly. The certificate side of the example (VC bytes, signatures, chain, CSR, revocation list) is in [`../seal/20-vc-test-vectors-and-worked-example.md`](../seal/20-vc-test-vectors-and-worked-example.md); the same keys are used.
- **NOTE (how the values were verified)**: all values were **computed** by private scripts kept outside the repository (never in the repo). Implementation A: a Python script with the `cryptography` package (Ed25519, X25519, ChaCha20-Poly1305 primitives) plus a hand-written HKDF and a hand-written HChaCha20 for XChaCha20-Poly1305 (checked against the `draft-irtf-cfrg-xchacha` Appendix A.3.1 vector, which it reproduces). Implementation B: a Go program using the Go standard library (`crypto/ed25519`, `crypto/ecdh`, `crypto/hkdf`, `crypto/sha256`) and `golang.org/x/crypto/chacha20poly1305` (`NewX`). Implementation C (partial): the OpenSSL 3.5.5 command line (`pkeyutl` Ed25519 sign and X25519 derive, `kdf` HKDF, `sha256sum`). The Python package links OpenSSL, so A and C are not fully independent of each other; **B is independent of both**. Agreement is marked per row in Section 11.
- **NOTE (what is placeholder)**: the **canonical formatter** used for the level 1 and 2 data is a **stand-in** (`example-fmt/0`): it differs from the original only in writing `$fn: "sum_to"` with a space after the colon. It is **not** the behaviour of `vetra fmt` (R10-DCV-02). The **source tree node kinds** of `RAST` use the test schema `0x7F` (R10-DCV-01) and are not normative. The keys are public test keys (RFC 8032 Section 7.1 TEST 1, TEST 2, TEST 3 secret keys) and must never be used for anything real. All numbers are hexadecimal bytes in transmission order unless stated.
- **NOTE (status)**: DESIGN.

## Table of Contents

1. [Inputs: Source and Core](#1-inputs-source-and-core)
2. [Keys](#2-keys)
3. [Recovery Plaintexts](#3-recovery-plaintexts)
4. [Recovery Key Material](#4-recovery-key-material)
5. [Encrypted Sections](#5-encrypted-sections)
6. [`DCVM`](#6-dcvm)
7. [`DCVW` and the Wraps](#7-dcvw-and-the-wraps)
8. [The Assembled Module](#8-the-assembled-module)
9. [Seal Binding Values](#9-seal-binding-values)
10. [Walk-Throughs](#10-walk-throughs)
11. [Verification Status](#11-verification-status)
12. [Cross-Links](#12-cross-links)

---

# 1. Inputs: Source and Core

The source file `demo/sum.vtra` (logical name), 201 bytes, LF line endings, final newline, exactly the source of [`../vbf/18-worked-example.md`](../vbf/18-worked-example.md) Section 1:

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

| Quantity | Value |
| :--- | :--- |
| original source SHA-256 | `7239516857f45446dab38bc9bc6df1005191f6d32b079b63b3c4fa9d2c5a7bb0` |
| stand-in canonical text | the original with `$fn:"sum_to"` replaced by `$fn: "sum_to"` (202 bytes) |
| canonical text SHA-256 | `aefa51ccf244bffc3e891378d451a7ef2c16b557877f93304859fea316db3b31` |
| layout delta (canonical to original) | `6006c405` = copy 24, skip 1, copy 177: `ULEB` values `0x60` (copy 24: `24 << 2`), `0x06` (skip 1: `1 << 2 \| 2`), `0xC4 0x05` (copy 177: `177 << 2 = 708`); applying it to the canonical text gives the original (checked) |

Core sections (verbatim from the VBF example): `META` (10 bytes), `NAMS` (14), `TYPS` (7), `EXPT` (5), `FUNC` (3), `BODY` (50). The plain VBF module is 297 bytes with

| Hash | Value |
| :--- | :--- |
| plain `core_hash` (= `plain_core_hash`) | `bfff8e0c2ad144b4e38952188127a99aee3b3c697a6c47f86abe7c99a54d1588` |
| plain `full_hash` | `818a01c1ef2f9ab4fbf424f1f03f4538a8ebee0b548f5c64e7e8d5be8d4a16a8` |

which equal the values in the VBF example (the script reproduced the 297-byte file and both hashes before building anything else).

# 2. Keys

| Name | Role | Seed (RFC 8032 secret key) | Public key | `key_id` |
| :--- | :--- | :--- | :--- | :--- |
| `root` | VC root | TEST 1: `9d61b19deffd5a60ba844af492ec2cc44449c5697b326919703bac031cae7f60` | `d75a980182b10ab7d54bfed3c964073a0ee172f3daa62325af021a68f707511a` | `e087db5504a0f9e8767a92df774635cf` |
| `org` | organization CA, `recovery_authority` | TEST 3: `c5aa8df43f9f837bedb7442f31dcb7b166d38535076f094b85ce3a2e0b4458f7` | `fc51cd8e6218a1a38da47ed00230f0580816ed13ba3303ac5deb911548908025` | `d5b55f45b90a7b2195b79877dd2c3fbe` |
| `holder` | recovery officer, wrap recipient | TEST 2: `4ccd089b28ff96da9db6c346ec114e0f5b8a319f35aba624da8cf6ed4fb8a6fb` | `3d4017c3e843895a92b70aa74d1b7ebc9c982ccf2ec4968cc0cd55f12af4660c` | `ab70650468b2236b6b12b35d7a4e1905` |

`key_id(P) = SHA-256("vetra-seal/v1/keyid\0" || P)[0..16]`. Wrap recipient conversion for `holder`: scalar `68bd9ed75882d52815a97585caf4790a7f6c6b3b7f821c5e259a24b02e502e51`, `u(P)` by the birational map `25c704c594b88afc00a76b69d1ed2b984d7e22550f3ed0802d04fbcd07d38d47` (the X25519 public key computed from the scalar is the same value). The VC of `holder` (scope `source-recovery`, constraint `recovery_modules` = `demo_sum`) is in the VC example file; the `recovery_authority` of this module is the `org` key.

# 3. Recovery Plaintexts

Sections are shown **before** encryption, no inner compression, in the layouts of [`6-recovery-payload-sections.md`](6-recovery-payload-sections.md). `RIMP`, `RTRV` and `RRES` are omitted because the source has no imports, comments or dead code (empty sections are omitted).

## 3.1 `RSRC` (102 bytes, kind 50)

```text
010d64656d6f2f73756d2e76747261c9017239516857f45446dab38bc9bc6df1005191f6d32b079b63b3c4fa9d2c5a7bb00002aefa51ccf244bffc3e891378d451a7ef2c16b557877f93304859fea316db3b310d6578616d706c652d666d742f30046006c405
```

| Bytes | Field |
| :--- | :--- |
| `01` | `file_count` 1 |
| `0d 64656d6f2f73756d2e767472 61` | `name` `demo/sum.vtra` (13 bytes) |
| `c9 01` | `size` 201 |
| 32 bytes | `sha256` of the original: `7239516857f45446dab38bc9bc6df1005191f6d32b079b63b3c4fa9d2c5a7bb0` |
| `00` | `eol` LF |
| `02` | `flags`: final newline |
| 32 bytes | `canon_sha256`: `aefa51ccf244bffc3e891378d451a7ef2c16b557877f93304859fea316db3b31` |
| `0d 6578616d706c652d666d742f30` | `fmt_ident` `example-fmt/0` |
| `04 6006c405` | `layout_delta` (4 bytes) |

## 3.2 `RNAM` (33 bytes, kind 52)

```text
050010c300414d3ff4d53402403804d537f50f0003020000030200020002000302
```

Pool of five names sorted by symbol code (`acc`, `demo_sum`, `i`, `n`, `sum_to`; indices 0 to 4): `05` then the 6-bit stream `00 10 c3 00 41 4d 3f f4 d5 34 02 40 38 04 d5 37 f5 0f 00`; then `03` entries `(kind 2, owner 0, index, name)`: value 0 is `n` (3), value 2 is `acc` (0), value 3 is `i` (2): `02 00 00 03 | 02 00 02 00 | 02 00 03 02`.

## 3.3 `RLIT` (9 bytes, kind 54)

```text
020000013001000131
```

Two literals: id 0 integer `0`, id 1 integer `1`.

## 3.4 `RMAP` (62 bytes, kind 51)

```text
010009000000c60001060001001d370901000007050a010100790d0902000018080e0201001701130202007b0611020300560d090300003c091401000002
```

Function 0 with nine rows (absolute values shown; the bytes store `start_delta`):

| block | insn | start byte | len | node |
| :-: | :-: | :-: | :-: | :-: |
| 0 | 0 | 70 | 1 | 6 |
| 0 | 1 | 99 | 55 | 9 |
| 1 | 0 | 106 | 5 | 10 |
| 1 | 1 | 99 | 13 | 9 |
| 2 | 0 | 123 | 8 | 14 |
| 2 | 1 | 146 | 1 | 19 |
| 2 | 2 | 141 | 6 | 17 |
| 2 | 3 | 99 | 13 | 9 |
| 3 | 0 | 159 | 9 | 20 |

Then one entity: `(kind 0 function, index 0, node 2)`. Spans index the original source bytes: for example row `(0, 0)` is byte 70, length 1: the `0` of `$var: i32 acc <- 0;`.

## 3.5 `RAST` (159 bytes, kind 55)

```text
7f0100170103000200010102010302020102040207036933320400020102030207036933320504000601020102000207036933320a00010303000601020102020207036933320a00010303000702000802010407013c0900010102020900010102030502000b02010407022b3d0900010102000900010102020b02010407022b3d0900010102020a00010303010c01000900010102000d0002010204050000
```

Header `7f 01 00 17` (schema `0x7F`, one file, root node 0, 23 nodes). Nodes in preorder (kinds are those of the **test schema**; attribute tags: 1 name, 2 type text, 3 literal, 4 operator text, 5 export kind):

| Id | Kind | Children | Attributes | Source form |
| :-: | :--- | :-: | :--- | :--- |
| 0 | file (1) | 3 | | the file |
| 1 | module declaration (2) | 0 | name `demo_sum` | `$module: demo_sum;` |
| 2 | function declaration (3) | 2 | name `sum_to`, type `i32` | `$fn:"sum_to"(...) -> i32 {...}` |
| 3 | parameter (4) | 0 | name `n`, type `i32` | `i32 n` |
| 4 | block (5) | 4 | | the function body |
| 5 | variable declaration (6) | 1 | name `acc`, type `i32` | `$var: i32 acc <- 0;` |
| 6 | integer literal (10) | 0 | literal 0 | `0` |
| 7 | variable declaration (6) | 1 | name `i`, type `i32` | `$var: i32 i <- 0;` |
| 8 | integer literal (10) | 0 | literal 0 | `0` |
| 9 | while (7) | 2 | | `while (i < n) {...}` |
| 10 | binary (8) | 2 | operator `<` | `i < n` |
| 11 | name use (9) | 0 | name `i` | `i` |
| 12 | name use (9) | 0 | name `n` | `n` |
| 13 | block (5) | 2 | | loop body |
| 14 | compound assignment (11) | 2 | operator `+=` | `acc += i;` |
| 15 | name use (9) | 0 | name `acc` | `acc` |
| 16 | name use (9) | 0 | name `i` | `i` |
| 17 | compound assignment (11) | 2 | operator `+=` | `i += 1;` |
| 18 | name use (9) | 0 | name `i` | `i` |
| 19 | integer literal (10) | 0 | literal 1 | `1` |
| 20 | return (12) | 1 | | `$ret acc;` |
| 21 | name use (9) | 0 | name `acc` | `acc` |
| 22 | export declaration (13) | 0 | name `sum_to`, export kind 0 (function) | `$export: { $fn: { sum_to } }` |

This is exactly the information plain VBF lost for this module: the `while` loop (a CFG with block parameters in the core), `+=` (an `add.wrap`), the names `n`, `acc`, `i`, and the original text of every construct.

# 4. Recovery Key Material

| Quantity | Value |
| :--- | :--- |
| `rec_id` | `96fcae777dedf63e06261b690052cec7` (first 16 bytes of `SHA-256("dcvbf test rec_id")`) |
| master key `K` | `00da656dab31133538032c294e99562a73e323c4941c067c6b2a406f40e08c09` (`SHA-256("dcvbf test recovery key")`) |
| tier 1 key `K1` = `HKDF-SHA256(salt = rec_id, ikm = K, info = "vetra-dcvbf/v1/tier\0" \|\| 01, L = 32)` | `6576832c6bbceac2ab60590560bcf7c80426209a4e85159441fd59787b15c151` |
| `commit_t1` | `203a23eae60bc1a50f3f553ceb10c3cd03db34faaa57aace0654654e905375c4` |
| `commit_t2` | `17756a9f36bae8a21a0b28002ba2bf95c1de1af80d52c9eaad1b0dedb7be75cc` |
| DCVBF `core_hash` (bit 12 and `LIBRARY` in the input) | `f8ec2df98bd427d5a3de66f5056c1f05d9231b991c990b0f002989af13088e2f` |

These fixed values replace the random draws of a real emission; a conforming writer uses `OsCsprng`. Nonce prefixes are the first 16 bytes of `SHA-256("dcvbf test nonce prefix <kind>")`.

# 5. Encrypted Sections

Section key `= HKDF-SHA256(salt = rec_id, ikm = Kt, info = "vetra-dcvbf/v1/section\0" || u16le(kind), L = 32)` with `Kt = K1` for kinds 50, 51, 52 and `K` for 54, 55. Single segment each (`seg_size_log2` 16). Nonce = prefix `||` `0000000000000000`. AAD = `"vetra-dcvbf/v1/seg\0" || rec_id || core_hash || u16le(kind) || 0000000000000000 || 01 || u64le(enc_len)`.

Example AAD for `RSRC`: `76657472612d64637662662f76312f7365670096fcae777dedf63e06261b690052cec7f8ec2df98bd427d5a3de66f5056c1f05d9231b991c990b0f002989af13088e2f32000000000000000000016600000000000000`

| Section | Section key | Nonce prefix | Ciphertext with tag |
| :--- | :--- | :--- | :--- |
| 50 `RSRC` | `ac68c7baedde259850e5c2643a2814a93d6414e004a7bc9712064bb75c69abcc` | `eb1502acd332fbc67e402a01f53dc012` | `1779e77ab878656fb2f605b9f5a96f34728f26cd54475f42b3e6888d7318564faf3479dba69c1ba1191812b737ace20d7b507aec8938d3329bfa0d3a44f350a936a26f523062357889835d670ba402991ce7d1f79f636c281f326d3952679e3256f4f89cf9a37f5c4768fd2425d96c665421cc34838b` |
| 51 `RMAP` | `773aa48f59c9343cc6b0e5ffca2efd03e1ce6657c6abf8098a1f8c63f0adf3d2` | `d3a720448e1dd29d2b2a18e24d6bf753` | `26378084a04a336aa17db0b46f4ba87d2b579246ae2285a5af3df6ca0fd6ae7c6d22e451c28b1a57f93cc3cf954cbf78c981ccb6f49c719dfdd18f159952adb585f9cd9859b5698723bbe5ab1460` |
| 52 `RNAM` | `02afd380051fdd0ec510e42fd9b14e34913fbeb6fd5ab911d1f5c2cb76e2eb6e` | `8faf8699d2c6ba56d9c600a76226de5e` | `1ec1fe631989c440a697c7ef19deb07ad7b2ec68dc4ea0ee3cac5773b95f6d6bfe01287c548c61aa6d5826b7f6f7e296fb` |
| 54 `RLIT` | `96e3901ff804fd7abdc6a520727c5e1c410c906c2c5aba6d69512dc9afa80f54` | `22a02a273eea5e9de7d5b0f1e52ef78b` | `39ad6d6f9e8d903b7be6dfa3d72dff27f39404a38fd357a815` |
| 55 `RAST` | `257b4f64d2c089b1776c5f24eee17a17f6e5a4008866437f36fc13939a59b1a1` | `4a89e79a85b28d7a47c35b5510287fd4` | `6593ddf55b758594b2a638fd743dc8ff96d12d15d75c2fc69a74d4f8fcdcbde9469f39bc67050a3787bdbb9cf2a8d9f729b81340c84efda9bd0a39386eb977450576c259df472f590752b920a6486648e6220937bacf32293206cfaa95350d134463931560ff47da17cf1cd491e18bd28c4cfc7cc60ff71c587c910df59146f53201026f3e5e3aad4d3cb876aa2a22d3164e1c64360fc6e3eb79b3f09649e86e8f8897ff126e0e0ac0d58013cc7ef6` |

# 6. `DCVM`

`DCVM` payload, 433 bytes:

```text
01000000010001020000000000001003 96fcae777dedf63e06261b690052cec7 bfff8e0c2ad144b4e38952188127a99a ee3b3c697a6c47f86abe7c99a54d1588 fc51cd8e6218a1a38da47ed00230f058 0816ed13ba3303ac5deb911548908025 203a23eae60bc1a50f3f553ceb10c3cd 03db34faaa57aace0654654e905375c4 17756a9f36bae8a21a0b28002ba2bf95 c1de1af80d52c9eaad1b0dedb7be75cc 05320001006666eb1502acd332fbc67e 402a01f53dc012a84046b3988fe96301 00c00c74feea4d72a5b97aded39b1767 b9308757ce61dd330001003e3ed3a720 448e1dd29d2b2a18e24d6bf753017c25 f5a9d6fe4f655fb9a16626837a34a6f9 0603c691530effa39d7f0ecced340001 0021218faf8699d2c6ba56d9c600a762 26de5e92b04177e082ed52c3b227c8c8 0b4f94fdf2db85da3d9b54621b86db4c bd331236000200090922a02a273eea5e 9de7d5b0f1e52ef78b8c9446b2e4b4b6 4c02867a49b452d25288533b45af66fe 9c87c86d7f50adcc21370002009f019f 014a89e79a85b28d7a47c35b5510287f d4b81b5810e9a7abdc8de58ac3a50ae0 8fe49d3a1078afcd4deac63a28a4daee 43
```

| Offset | Bytes | Field |
| --: | :--- | :--- |
| 0 | `0100 0000` | `dcv_major` 1, `dcv_minor` 0 |
| 4 | `0100` | `suite_id` 1 |
| 6 | `01` | `recovery_policy` 1 |
| 7 | `02` | `fidelity` 2 (`byte_identical`, with the stand-in formatter) |
| 8 | `00000000` | `recovery_features` none |
| 12 | `0000` | `flags` |
| 14 | `10` | `seg_size_log2` 16 |
| 15 | `03` | `tiers_present` both |
| 16 | `96fcae777dedf63e06261b690052cec7` | `rec_id` |
| 32 | `bfff8e0c2ad144b4e38952188127a99aee3b3c697a6c47f86abe7c99a54d1588` | `plain_core_hash` |
| 64 | `fc51cd8e6218a1a38da47ed00230f0580816ed13ba3303ac5deb911548908025` | `recovery_authority` (`org` key) |
| 96 | `203a23eae60bc1a50f3f553ceb10c3cd03db34faaa57aace0654654e905375c4` | `commit_t1` |
| 128 | `17756a9f36bae8a21a0b28002ba2bf95c1de1af80d52c9eaad1b0dedb7be75cc` | `commit_t2` |
| 160 | `05` | `section_count` |

Entries (`kind`, `tier`, `inner_comp`, `enc_len`, `raw_len`, nonce prefix, `pt_sha256`):

| Kind | Name | Tier | `inner_comp` | `enc_len` | `raw_len` | Nonce prefix | `pt_sha256` |
| :-: | :--- | :-: | :-: | :-: | :-: | :--- | :--- |
| 50 | RSRC | 1 | 0 | 102 | 102 | `eb1502acd332fbc67e402a01f53dc012` | `a84046b3988fe9630100c00c74feea4d72a5b97aded39b1767b9308757ce61dd` |
| 51 | RMAP | 1 | 0 | 62 | 62 | `d3a720448e1dd29d2b2a18e24d6bf753` | `017c25f5a9d6fe4f655fb9a16626837a34a6f90603c691530effa39d7f0ecced` |
| 52 | RNAM | 1 | 0 | 33 | 33 | `8faf8699d2c6ba56d9c600a76226de5e` | `92b04177e082ed52c3b227c8c80b4f94fdf2db85da3d9b54621b86db4cbd3312` |
| 54 | RLIT | 2 | 0 | 9 | 9 | `22a02a273eea5e9de7d5b0f1e52ef78b` | `8c9446b2e4b4b64c02867a49b452d25288533b45af66fe9c87c86d7f50adcc21` |
| 55 | RAST | 2 | 0 | 159 | 159 | `4a89e79a85b28d7a47c35b5510287fd4` | `b81b5810e9a7abdc8de58ac3a50ae08fe49d3a1078afcd4deac63a28a4daee43` |

`SHA-256(DCVM)` = `dcad744307e26dc85747e7ad06a88fc90fe8a205a7a7ac6c5d21d6fb1e8e85ea` (an input of every wrap).

# 7. `DCVW` and the Wraps

Both wraps are to `holder`. Ephemeral secrets: first the tier 1 value `86c68c75c8aa168efc3cf8ea40617f0ed1826a2642d8b1e568669c4f8a2db803`, then tier 2 `24925d3d2e5e9dc45a0819757cf6c565f53693032d36ab86146bc0db5f9f62e2` (`SHA-256("dcvbf test ephemeral tier1")`, `...tier2`).

| Quantity | Tier 2 wrap (`K`) | Tier 1 wrap (`K1`) |
| :--- | :--- | :--- |
| `E = X25519(e, 9)` | `33a3a16dc0dd31693506a03e460e7b21c900cb7a2584988dc2b5c2b35df0c834` | `545f8e22959736ae4c85eabdba638758a021d707317e1ac9ead4cf413e828a58` |
| shared `X25519(e, u(holder))` | `fa627e4280b5e8b20b0833a4431a55700a749c5f6d6449c2752c89c0ce24a70e` | `5df87245c8e80158ea6e3b451e233b3dd2caaa9d5a538cd7f4455afe426c6001` |
| `info` | `76657472612d64637662662f76312f7772617000010096fcae777dedf63e06261b690052cec7dcad744307e26dc85747e7ad06a88fc90fe8a205a7a7ac6c5d21d6fb1e8e85ea02` | `76657472612d64637662662f76312f7772617000010096fcae777dedf63e06261b690052cec7dcad744307e26dc85747e7ad06a88fc90fe8a205a7a7ac6c5d21d6fb1e8e85ea01` |
| `okm` (56 bytes) | `7fffc00991a9116c4841ff708915051ef2a7535b2612c1191985edf25752c04c038672f043433ecaf8d6cb777ae41c05df77d66fbcea98cf` | `66dead7d8598b4eb9eae9356ecc08a04c0827b369cc7b42dcbe8935e513f1d0afb930bfe39f89e63922de72b50ca1ec003acaf0ce68c5e98` |
| wrap AAD | `76657472612d64637662662f76312f7772617061616400ab70650468b2236b6b12b35d7a4e190502` | `76657472612d64637662662f76312f7772617061616400ab70650468b2236b6b12b35d7a4e190501` |
| `wrapped` (48 bytes) | `0fd277f500e320b07b73c2ee6b7e49c694c5a0300093c6755d4ac46d3289eb328813c2f1fd81d226b665d9f2e96035cd` | `cb463d9cec73570e5e00ef1decc03d3eaccb354f17c47692c33a5b69c49d13322e057f49b00c58cd38b04a47d1fa59fc` |
| 100-byte record | `ab70650468b2236b6b12b35d7a4e19050200000033a3a16dc0dd31693506a03e460e7b21c900cb7a2584988dc2b5c2b35df0c8340fd277f500e320b07b73c2ee6b7e49c694c5a0300093c6755d4ac46d3289eb328813c2f1fd81d226b665d9f2e96035cd` | `ab70650468b2236b6b12b35d7a4e190501000000545f8e22959736ae4c85eabdba638758a021d707317e1ac9ead4cf413e828a58cb463d9cec73570e5e00ef1decc03d3eaccb354f17c47692c33a5b69c49d13322e057f49b00c58cd38b04a47d1fa59fc` |

HKDF `salt = E || u(holder)`. `DCVW` payload (count 2, tier 1 record first because records sort by `(key_id, tier)`):

```text
02ab70650468b2236b6b12b35d7a4e19 0501000000545f8e22959736ae4c85ea bdba638758a021d707317e1ac9ead4cf 413e828a58cb463d9cec73570e5e00ef 1decc03d3eaccb354f17c47692c33a5b 69c49d13322e057f49b00c58cd38b04a 47d1fa59fcab70650468b2236b6b12b3 5d7a4e19050200000033a3a16dc0dd31 693506a03e460e7b21c900cb7a258498 8dc2b5c2b35df0c8340fd277f500e320 b07b73c2ee6b7e49c694c5a0300093c6 755d4ac46d3289eb328813c2f1fd81d2 26b665d9f2e96035cd
```

Container-level recovery-wrap record of the tier 2 wrap (128 bytes, [`11-relation-to-sealing.md`](11-relation-to-sealing.md) Section 4):

```text
8000010002000000ab70650468b2236b6b12b35d7a4e190533a3a16dc0dd31693506a03e460e7b21c900cb7a2584988dc2b5c2b35df0c8340fd277f500e320b07b73c2ee6b7e49c694c5a0300093c6755d4ac46d3289eb328813c2f1fd81d226b665d9f2e96035cd96fcae777dedf63e06261b690052cec70000000000000000
```

# 8. The Assembled Module

`1488` bytes, SHA-256 of the file `6c837520b182d081acd7cf6b6c3551222838e89208224dea9f56cb3060baf5b2`.

Header (112 bytes): `major` 1, `minor` 0, `header_size` 112, `flags` `00000003` (`HAS_DEBUG`, `LIBRARY`), `required_features` `00100000` (little-endian `0x1000`, bit 12 `DCV`), `optional_features` 0, `section_count` 13.

```text
895642460d0a1a0a01000000700000000300000000100000000000000d000000d005000000000000f8ec2df98bd427d5a3de66f5056c1f05d9231b991c990b0f002989af13088e2fb8ea7a7001ed190eb1b563ed41e8da125f1c20833576528f55bfbfb8e9e103480000000000000000
```

| Header hash | Value |
| :--- | :--- |
| `core_hash` | `f8ec2df98bd427d5a3de66f5056c1f05d9231b991c990b0f002989af13088e2f` |
| `full_hash` | `b8ea7a7001ed190eb1b563ed41e8da125f1c20833576528f55bfbfb8e9e10348` |

Section table (13 entries, offsets of the payloads, all sizes stored = raw):

| Kind | Name | Offset | Size |
| :-: | :--- | :-: | :-: |
| 1 | `META` | 320 (0x140) | 10 |
| 2 | `NAMS` | 330 (0x14a) | 14 |
| 3 | `TYPS` | 344 (0x158) | 7 |
| 7 | `EXPT` | 351 (0x15f) | 5 |
| 9 | `FUNC` | 356 (0x164) | 3 |
| 10 | `BODY` | 359 (0x167) | 50 |
| 48 | `DCVM` | 409 (0x199) | 433 |
| 49 | `DCVW` | 842 (0x34a) | 201 |
| 50 | `RSRC` | 1043 (0x413) | 118 |
| 51 | `RMAP` | 1161 (0x489) | 78 |
| 52 | `RNAM` | 1239 (0x4d7) | 49 |
| 54 | `RLIT` | 1288 (0x508) | 25 |
| 55 | `RAST` | 1313 (0x521) | 175 |

Table bytes: `01000000400100000a0000000a000000 020000004a0100000e0000000e000000 03000000580100000700000007000000 070000005f0100000500000005000000 09000000640100000300000003000000 0a000000670100003200000032000000 3000000099010000b1010000b1010000 310000004a030000c9000000c9000000 32000000130400007600000076000000 33000000890400004e0000004e000000 34000000d70400003100000031000000 36000000080500001900000019000000 3700000021050000af000000af000000`

Complete file:

```text
0000  89 56 42 46 0d 0a 1a 0a 01 00 00 00 70 00 00 00
0010  03 00 00 00 00 10 00 00 00 00 00 00 0d 00 00 00
0020  d0 05 00 00 00 00 00 00 f8 ec 2d f9 8b d4 27 d5
0030  a3 de 66 f5 05 6c 1f 05 d9 23 1b 99 1c 99 0b 0f
0040  00 29 89 af 13 08 8e 2f b8 ea 7a 70 01 ed 19 0e
0050  b1 b5 63 ed 41 e8 da 12 5f 1c 20 83 35 76 52 8f
0060  55 bf bf b8 e9 e1 03 48 00 00 00 00 00 00 00 00
0070  01 00 00 00 40 01 00 00 0a 00 00 00 0a 00 00 00
0080  02 00 00 00 4a 01 00 00 0e 00 00 00 0e 00 00 00
0090  03 00 00 00 58 01 00 00 07 00 00 00 07 00 00 00
00a0  07 00 00 00 5f 01 00 00 05 00 00 00 05 00 00 00
00b0  09 00 00 00 64 01 00 00 03 00 00 00 03 00 00 00
00c0  0a 00 00 00 67 01 00 00 32 00 00 00 32 00 00 00
00d0  30 00 00 00 99 01 00 00 b1 01 00 00 b1 01 00 00
00e0  31 00 00 00 4a 03 00 00 c9 00 00 00 c9 00 00 00
00f0  32 00 00 00 13 04 00 00 76 00 00 00 76 00 00 00
0100  33 00 00 00 89 04 00 00 4e 00 00 00 4e 00 00 00
0110  34 00 00 00 d7 04 00 00 31 00 00 00 31 00 00 00
0120  36 00 00 00 08 05 00 00 19 00 00 00 19 00 00 00
0130  37 00 00 00 21 05 00 00 af 00 00 00 af 00 00 00
0140  02 00 00 00 00 01 01 00 02 00 02 00 41 4d 3f f4
0150  d5 34 04 d5 37 f5 0f 00 02 01 20 0b 01 00 00 01
0160  02 01 00 00 01 01 00 01 30 04 00 00 02 10 00 00
0170  01 01 02 01 01 00 02 00 00 02 5e 01 04 02 01 02
0180  00 03 00 00 00 04 20 03 02 10 00 01 20 04 01 01
0190  01 02 03 01 00 00 01 00 06 01 00 00 00 01 00 01
01a0  02 00 00 00 00 00 00 10 03 96 fc ae 77 7d ed f6
01b0  3e 06 26 1b 69 00 52 ce c7 bf ff 8e 0c 2a d1 44
01c0  b4 e3 89 52 18 81 27 a9 9a ee 3b 3c 69 7a 6c 47
01d0  f8 6a be 7c 99 a5 4d 15 88 fc 51 cd 8e 62 18 a1
01e0  a3 8d a4 7e d0 02 30 f0 58 08 16 ed 13 ba 33 03
01f0  ac 5d eb 91 15 48 90 80 25 20 3a 23 ea e6 0b c1
0200  a5 0f 3f 55 3c eb 10 c3 cd 03 db 34 fa aa 57 aa
0210  ce 06 54 65 4e 90 53 75 c4 17 75 6a 9f 36 ba e8
0220  a2 1a 0b 28 00 2b a2 bf 95 c1 de 1a f8 0d 52 c9
0230  ea ad 1b 0d ed b7 be 75 cc 05 32 00 01 00 66 66
0240  eb 15 02 ac d3 32 fb c6 7e 40 2a 01 f5 3d c0 12
0250  a8 40 46 b3 98 8f e9 63 01 00 c0 0c 74 fe ea 4d
0260  72 a5 b9 7a de d3 9b 17 67 b9 30 87 57 ce 61 dd
0270  33 00 01 00 3e 3e d3 a7 20 44 8e 1d d2 9d 2b 2a
0280  18 e2 4d 6b f7 53 01 7c 25 f5 a9 d6 fe 4f 65 5f
0290  b9 a1 66 26 83 7a 34 a6 f9 06 03 c6 91 53 0e ff
02a0  a3 9d 7f 0e cc ed 34 00 01 00 21 21 8f af 86 99
02b0  d2 c6 ba 56 d9 c6 00 a7 62 26 de 5e 92 b0 41 77
02c0  e0 82 ed 52 c3 b2 27 c8 c8 0b 4f 94 fd f2 db 85
02d0  da 3d 9b 54 62 1b 86 db 4c bd 33 12 36 00 02 00
02e0  09 09 22 a0 2a 27 3e ea 5e 9d e7 d5 b0 f1 e5 2e
02f0  f7 8b 8c 94 46 b2 e4 b4 b6 4c 02 86 7a 49 b4 52
0300  d2 52 88 53 3b 45 af 66 fe 9c 87 c8 6d 7f 50 ad
0310  cc 21 37 00 02 00 9f 01 9f 01 4a 89 e7 9a 85 b2
0320  8d 7a 47 c3 5b 55 10 28 7f d4 b8 1b 58 10 e9 a7
0330  ab dc 8d e5 8a c3 a5 0a e0 8f e4 9d 3a 10 78 af
0340  cd 4d ea c6 3a 28 a4 da ee 43 02 ab 70 65 04 68
0350  b2 23 6b 6b 12 b3 5d 7a 4e 19 05 01 00 00 00 54
0360  5f 8e 22 95 97 36 ae 4c 85 ea bd ba 63 87 58 a0
0370  21 d7 07 31 7e 1a c9 ea d4 cf 41 3e 82 8a 58 cb
0380  46 3d 9c ec 73 57 0e 5e 00 ef 1d ec c0 3d 3e ac
0390  cb 35 4f 17 c4 76 92 c3 3a 5b 69 c4 9d 13 32 2e
03a0  05 7f 49 b0 0c 58 cd 38 b0 4a 47 d1 fa 59 fc ab
03b0  70 65 04 68 b2 23 6b 6b 12 b3 5d 7a 4e 19 05 02
03c0  00 00 00 33 a3 a1 6d c0 dd 31 69 35 06 a0 3e 46
03d0  0e 7b 21 c9 00 cb 7a 25 84 98 8d c2 b5 c2 b3 5d
03e0  f0 c8 34 0f d2 77 f5 00 e3 20 b0 7b 73 c2 ee 6b
03f0  7e 49 c6 94 c5 a0 30 00 93 c6 75 5d 4a c4 6d 32
0400  89 eb 32 88 13 c2 f1 fd 81 d2 26 b6 65 d9 f2 e9
0410  60 35 cd 17 79 e7 7a b8 78 65 6f b2 f6 05 b9 f5
0420  a9 6f 34 72 8f 26 cd 54 47 5f 42 b3 e6 88 8d 73
0430  18 56 4f af 34 79 db a6 9c 1b a1 19 18 12 b7 37
0440  ac e2 0d 7b 50 7a ec 89 38 d3 32 9b fa 0d 3a 44
0450  f3 50 a9 36 a2 6f 52 30 62 35 78 89 83 5d 67 0b
0460  a4 02 99 1c e7 d1 f7 9f 63 6c 28 1f 32 6d 39 52
0470  67 9e 32 56 f4 f8 9c f9 a3 7f 5c 47 68 fd 24 25
0480  d9 6c 66 54 21 cc 34 83 8b 26 37 80 84 a0 4a 33
0490  6a a1 7d b0 b4 6f 4b a8 7d 2b 57 92 46 ae 22 85
04a0  a5 af 3d f6 ca 0f d6 ae 7c 6d 22 e4 51 c2 8b 1a
04b0  57 f9 3c c3 cf 95 4c bf 78 c9 81 cc b6 f4 9c 71
04c0  9d fd d1 8f 15 99 52 ad b5 85 f9 cd 98 59 b5 69
04d0  87 23 bb e5 ab 14 60 1e c1 fe 63 19 89 c4 40 a6
04e0  97 c7 ef 19 de b0 7a d7 b2 ec 68 dc 4e a0 ee 3c
04f0  ac 57 73 b9 5f 6d 6b fe 01 28 7c 54 8c 61 aa 6d
0500  58 26 b7 f6 f7 e2 96 fb 39 ad 6d 6f 9e 8d 90 3b
0510  7b e6 df a3 d7 2d ff 27 f3 94 04 a3 8f d3 57 a8
0520  15 65 93 dd f5 5b 75 85 94 b2 a6 38 fd 74 3d c8
0530  ff 96 d1 2d 15 d7 5c 2f c6 9a 74 d4 f8 fc dc bd
0540  e9 46 9f 39 bc 67 05 0a 37 87 bd bb 9c f2 a8 d9
0550  f7 29 b8 13 40 c8 4e fd a9 bd 0a 39 38 6e b9 77
0560  45 05 76 c2 59 df 47 2f 59 07 52 b9 20 a6 48 66
0570  48 e6 22 09 37 ba cf 32 29 32 06 cf aa 95 35 0d
0580  13 44 63 93 15 60 ff 47 da 17 cf 1c d4 91 e1 8b
0590  d2 8c 4c fc 7c c6 0f f7 1c 58 7c 91 0d f5 91 46
05a0  f5 32 01 02 6f 3e 5e 3a ad 4d 3c b8 76 aa 2a 22
05b0  d3 16 4e 1c 64 36 0f c6 e3 eb 79 b3 f0 96 49 e8
05c0  6e 8f 88 97 ff 12 6e 0e 0a c0 d5 80 13 cc 7e f6
```

# 9. Seal Binding Values

| Quantity | Value |
| :--- | :--- |
| `dcvbf_extra_hash` = `SHA-256("DCVxtra\0" \|\| leaf(DCVM) \|\| leaf(50) \|\| leaf(51) \|\| leaf(52) \|\| leaf(54) \|\| leaf(55))` (no `DCVW`) | `1ac69920e40feb3e027602cc2d506a1fd8eb02080dbd2c2b4627cc766bc1ca3f` |
| manifest tag `0017` value (74 bytes): `recovery_policy` 1, reserved 0, `dcvbf_major` 1, `dcvbf_minor` 0, header `required_features` `0x1000`, extra hash, `recovery_authority` | `010001000000001000001ac69920e40feb3e027602cc2d506a1fd8eb02080dbd2c2b4627cc766bc1ca3ffc51cd8e6218a1a38da47ed00230f0580816ed13ba3303ac5deb911548908025` |

# 10. Walk-Throughs

## 10.1 Lowering without a key

Read the header, table and leaf hashes; recompute `core_hash` over `META`, `NAMS`, `TYPS`, `EXPT`, `FUNC`, `BODY`, major 1, `required_features` `0x1000`, content flags `00000002`: it equals `f8ec2df98bd427d5a3de66f5056c1f05d9231b991c990b0f002989af13088e2f`; recompute `full_hash`; run checks 1 to 17; lower. The six core payloads are those of the VBF example, so the machine code is the one the VBF example describes.

## 10.2 Strip

Remove kinds 48 to 55, clear bit 12 and `HAS_DEBUG`: the result is the 297-byte plain module whose `core_hash` is `bfff8e0c2ad144b4e38952188127a99aee3b3c697a6c47f86abe7c99a54d1588`, equal to `plain_core_hash` in `DCVM` (checked; the stripped bytes equal the VBF example file byte for byte).

## 10.3 Recovery by `holder`

1. Validate the VC chain `root` to `org` to `holder` ([`../seal/20-vc-test-vectors-and-worked-example.md`](../seal/20-vc-test-vectors-and-worked-example.md)); the `org` key equals `recovery_authority`; module name `demo_sum` is in the VC constraint.
2. Find the tier 2 record with `recipient_key_id` `ab70650468b2236b6b12b35d7a4e1905`; compute `shared = X25519(clamp(SHA-512(holder_seed)[0..32]), E)`; derive `okm` with the `info` above; open `wrapped` to get `K`.
3. Recompute `commit_t2`; it matches.
4. Derive section keys; decrypt the five sections (each opens); each plaintext SHA-256 equals its `pt_sha256`.
5. Rebuild the tree, names, literals; print with the formatter; the SHA-256 of the canonical text equals `canon_sha256`; apply the delta; the result has `size` 201 and SHA-256 `7239516857f45446dab38bc9bc6df1005191f6d32b079b63b3c4fa9d2c5a7bb0`. The recovered bytes are the source of Section 1.

# 11. Verification Status

| Group | Values | Implementation A | Implementation B | Implementation C |
| :--- | :--- | :-: | :-: | :-: |
| plain core and full hash, 297-byte module | Section 1 | yes (reproduces the 297-byte file) | partly: recomputes the plain `core_hash` from the six payloads | `sha256sum` of files only |
| key ids, `u(P)`, clamped scalars | Section 2 | yes | yes | no |
| `K1`, commitments, section keys | Sections 4, 5 | yes | yes | no |
| section ciphertexts (XChaCha20-Poly1305) | Section 5 | yes | yes | no (OpenSSL has no XChaCha20) |
| X25519 shared values | Section 7 | yes | yes | yes |
| HKDF `okm` of the wrap | Section 7 | yes | yes | yes (tier 2) |
| `wrapped` values and records | Section 7 | yes | yes | no |
| `DCVM`, `DCVW`, header, table, assembled module | Sections 6, 8 | yes (built) | partly: B recomputes `core_hash`, section hashes, `dcvm_sha256` and `dcvbf_extra_hash` from the hex of the parts; the byte assembly of the container itself was built by A only | no |
| seal tag `0017` value, container record | Sections 7, 9 | A only | no | no |
| decryption and unwrap round trip | Section 10 | yes | no | no |
| negative vectors (tests N1, N2, N9, N10 of the test plan: tampered ciphertext, wrong key, modified `DCVM`, wrong core hash in the AAD, each fails) | [`15-conformance-tests.md`](15-conformance-tests.md) | yes | no | no |
| XChaCha20-Poly1305 implementation check | `draft-irtf-cfrg-xchacha` A.3.1 | yes (own HChaCha20 reproduces the vector) | yes (library) | no |

Values marked "A only" were produced by one implementation; they should be treated as design-level until a second implementation reproduces them.

# 12. Cross-Links

[`5-recovery-manifest-and-wrap-sections.md`](5-recovery-manifest-and-wrap-sections.md) · [`6-recovery-payload-sections.md`](6-recovery-payload-sections.md) · [`7-recovery-encryption-and-key-wrapping.md`](7-recovery-encryption-and-key-wrapping.md) · [`15-conformance-tests.md`](15-conformance-tests.md) · [`../vbf/18-worked-example.md`](../vbf/18-worked-example.md) · [`../seal/9-test-vectors-and-worked-example.md`](../seal/9-test-vectors-and-worked-example.md)
