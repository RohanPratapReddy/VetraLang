# VETRA CODE SEALING: TEST VECTORS AND A COMPLETE WORKED EXAMPLE

- **NOTE**: This file gives known-answer vectors for the primitives of suite 1 and one complete sealed container, byte by byte, from keys to the final file. An implementation (the std crypto library, the seal library, the VRE) must reproduce every value here exactly. The container is the one defined in [`3-container-format.md`](3-container-format.md); the cryptography is that of [`2-cryptographic-design.md`](2-cryptographic-design.md).
- **NOTE (how the values were verified)**: the values were **computed**, not copied from memory. Tools used for the private verification (kept outside the repository): OpenSSL 3.5.5 (Ed25519 public key, the manifest signature, HKDF-SHA256 output, SHA-256 of the file) and a second independent cryptographic library (every value in this file, including X25519, XChaCha20-Poly1305, the container assembly and CRC-32C). Two values could be produced by only one of them and are marked: the RFC 8032 TEST 1 signature of the **empty** message (the OpenSSL command-line signer rejects an empty input) and every XChaCha20-Poly1305 output (OpenSSL has no XChaCha20; the construction `HChaCha20` plus ChaCha20-Poly1305 was checked against the published `draft-irtf-cfrg-xchacha` vectors, shown in Section 4).
- **NOTE (inputs from RFC 8032)**: the two seeds below are the secret keys of **RFC 8032 Section 7.1 TEST 1 and TEST 2** (inputs); the public keys and signatures are computed outputs, and the computed TEST 1 and TEST 2 public keys and signatures agree with the published RFC 8032 values.
- **NOTE (the payload)**: the payload of the worked example is the **156-byte VBF 2.0 module `demo_sum`** of [`../vbf/18-worked-example.md`](../vbf/18-worked-example.md) (its bytes, `core_hash` and `full_hash` are defined by the VBF set, contract Section 12.2, and were recomputed here from the 156 bytes). The VBF **interface hash** in the manifest is the real value of the version 2 definition (R8-VBF-19 is closed, [`../vbf/10-integrity-hashes-and-seal-binding.md`](../vbf/10-integrity-hashes-and-seal-binding.md) Section 5), computed here from the exported uid and the structure of its type. The example demonstrates the container; the VBF format belongs to the VBF set. **Every value derived from the payload was recomputed for VBF 2.0** (the section ciphertext, `pt_sha256`, `ct_sha256`, the manifest, its hash, the signature, the key wrap, the section table, the file layout, the trailer and the file hash); the values that do not depend on the payload (keys, `container_id`, `K`, `section_key`, `key_commit`, `E`, the shared secret, `PRK`, the header and its CRC) are unchanged.
- **NOTE (status)**: DESIGN; keys here are public test keys and must never be used for anything real. All numbers are hexadecimal bytes in transmission order unless stated.

## Table of Contents

1. [Test Keys](#1-test-keys)
2. [Ed25519 Vectors (RFC 8032 Section 7.1)](#2-ed25519-vectors-rfc-8032-section-71)
3. [Ed25519 to X25519 Conversion Vectors](#3-ed25519-to-x25519-conversion-vectors)
4. [AEAD and Hash Known Answers](#4-aead-and-hash-known-answers)
5. [Worked Example: Inputs and Derivations](#5-worked-example-inputs-and-derivations)
6. [Worked Example: The Manifest](#6-worked-example-the-manifest)
7. [Worked Example: Signature, Wrap, Section](#7-worked-example-signature-wrap-section)
8. [Worked Example: The Assembled File](#8-worked-example-the-assembled-file)
9. [Recipient Walk-Through](#9-recipient-walk-through)
10. [Negative Vectors](#10-negative-vectors)
11. [Cross-Links](#11-cross-links)

---

# 1. Test Keys

| Name | Role | Seed (32 bytes) |
| :--- | :--- | :--- |
| `P1` | publisher (RFC 8032 TEST 1 secret key) | `9d61b19deffd5a60ba844af492ec2cc44449c5697b326919703bac031cae7f60` |
| `P2` | recipient (RFC 8032 TEST 2 secret key) | `4ccd089b28ff96da9db6c346ec114e0f5b8a319f35aba624da8cf6ed4fb8a6fb` |

| Name | Public key (computed) | `key_id` (16 bytes) |
| :--- | :--- | :--- |
| `P1` | `d75a980182b10ab7d54bfed3c964073a0ee172f3daa62325af021a68f707511a` | `e087db5504a0f9e8767a92df774635cf` |
| `P2` | `3d4017c3e843895a92b70aa74d1b7ebc9c982ccf2ec4968cc0cd55f12af4660c` | `ab70650468b2236b6b12b35d7a4e1905` |

`key_id(P) = SHA-256("vetra-seal/v1/keyid\0" || P)[0..16]`. The 64-byte secret form of `P1` is `seed || public` = `9d61b19d...7f60` followed by `d75a9801...511a`.

---

# 2. Ed25519 Vectors (RFC 8032 Section 7.1)

| Vector | Seed | Message | Signature (64 bytes, computed) |
| :--- | :--- | :--- | :--- |
| TEST 1 | `P1` seed | empty | `e5564300c360ac729086e2cc806e828a84877f1eb8e5d974d873e065224901555fb8821590a33bacc61e39701cf9b46bd25bf5f0595bbe24655141438e7a100b` |
| TEST 2 | `P2` seed | `72` | `92a009a9f0d4cab8720e820b5f642540a2b27b5416503f8fb3762223ebdb69da085ac1e43e15996e458f3613d0f11d8c387b2eaeb4302aeeb00d291612bb0c00` |

(TEST 1 signature: computed by the second library only, see the notes. The TEST 1 and TEST 2 public keys are in Section 1; the TEST 1 public key was also computed with OpenSSL.)

---

# 3. Ed25519 to X25519 Conversion Vectors

Rule ([`2-cryptographic-design.md`](2-cryptographic-design.md) Section 4): `u = (1+y)/(1-y) mod 2^255-19` for the public key; `clamp(SHA-512(seed)[0..32])` for the scalar.

| Key | Clamped scalar `sk` (from `SHA-512(seed)[0..32]`) | `u(A)` from the public key by the birational map | `X25519(sk, 9)` computed from the scalar | Agree |
| :--- | :--- | :--- | :--- | :-: |
| `P1` | `307c83864f2833cb427a2ef1c00a013cfdff2768d980c0a3a520f006904de94f` | `d85e07ec22b0ad881537c2f44d662d1a143cf830c57aca4305d85c7a90f6b62e` | `d85e07ec22b0ad881537c2f44d662d1a143cf830c57aca4305d85c7a90f6b62e` | yes |
| `P2` | `68bd9ed75882d52815a97585caf4790a7f6c6b3b7f821c5e259a24b02e502e51` | `25c704c594b88afc00a76b69d1ed2b984d7e22550f3ed0802d04fbcd07d38d47` | `25c704c594b88afc00a76b69d1ed2b984d7e22550f3ed0802d04fbcd07d38d47` | yes |

Both rows confirm that the map and the clamping agree. A conforming implementation must also reject `y = 1`, `y = -1` (`u = 0`), non-canonical `y >= p`, and all-zero shared secrets.

---

# 4. AEAD and Hash Known Answers

| Test | Input | Output |
| :--- | :--- | :--- |
| `HChaCha20` (draft-irtf-cfrg-xchacha) | key `000102...1f`, nonce `000000090000004a0000000031415927` | `82413b4227b27bfed30e42508a877d73a0f9e4d58a74a853c12ec41326d3ecdc` (computed, equals the published value) |
| `XChaCha20-Poly1305` (draft-irtf-cfrg-xchacha, AEAD example) | key `808182...9f`, nonce `404142...57`, aad `50515253c0c1c2c3c4c5c6c7`, plaintext "Ladies and Gentlemen of the class of '99: If I could offer you only one tip for the future, sunscreen would be it." | ciphertext begins `bd6d179d3e83d43b9576579493c0e939`, tag `c0875924c1c7987947deafd8780acf49` (computed, equal the published values) |
| CRC-32C | ASCII `123456789` | `0xe3069283` (reflected polynomial `0x82F63B78`, the standard check value) |

`XChaCha20-Poly1305(key, nonce24, aad, pt)` = `ChaCha20-Poly1305(HChaCha20(key, nonce24[0..16]), 0000 0000 || nonce24[16..24], aad, pt)`.

---

# 5. Worked Example: Inputs and Derivations

| Input | Value |
| :--- | :--- |
| publisher | `P1` (seed in Section 1) |
| recipient | `P2` (public key in Section 1) |
| `container_id` | `000102030405060708090a0b0c0d0e0f` |
| content key `K` | `202122232425262728292a2b2c2d2e2f303132333435363738393a3b3c3d3e3f` |
| ephemeral secret `e` | `a0a1a2a3a4a5a6a7a8a9aaabacadaeafb0b1b2b3b4b5b6b7b8b9babbbcbdbebf` |
| section nonce prefix | `909192939495969798999a9b9c9d9e9f` |
| payload | the **156-byte VBF 2.0 module `demo_sum`** of [`../vbf/18-worked-example.md`](../vbf/18-worked-example.md) (a library with one exported function), file SHA-256 `80a892b952e73a15c2ade04813654db6958f3e8b4572e893e8ee5c2bca1b5a99`; its bytes are listed in that file, the first 16 are `89564246 0d0a1a0a 02000000 60000200` (magic, `major 2`, `minor 0`, `header_size 96`, `flags` `LIBRARY`) |
| section | `section_id 1`, `kind 1` (`VBF_MODULE`), no target (`0xFFFF`), one segment |
| segment size | `2^16`; the 156-byte module fits one segment |
| compression | none: the module's five sections (`META`, `TYPS`, `ENTY`, `EXPT`, `FLOW`) are stored uncompressed (`comp` 0; the 25-byte `FLOW` would be 26 bytes with VLZ), see [`2-cryptographic-design.md`](2-cryptographic-design.md) Section 5.4 |
| toolchain id (manifest tag `000d`) | `vetrac/0.1.0+demo` (a stand-in compiler build id: VBF carries no producer string) |

VBF facts of the module (from the VBF worked example, COMPUTED there; **re-verified here** by recomputing the five leaf hashes, the core hash and the full hash from the 156 bytes with `printf`, `xxd` and `sha256sum` and the rules of [`../vbf/10-integrity-hashes-and-seal-binding.md`](../vbf/10-integrity-hashes-and-seal-binding.md) Section 2; they equal the values of the format contract):

| VBF value | Result |
| :--- | :--- |
| `core_hash` | `fe299cd4fc32ee46594931a2c0535b509cffd9b0b605ebafc91c972af04068c3` |
| `full_hash` | `c1e03789c134cd7ae26b82292e5e237e8173e3208cde2bcbf9d66e2d30d5b5d4` |
| `required_features` | `0` |
| `ptr_width`, `endian` (in `META`: `ptr_width` byte `00`, endian bits 5 to 6 of `pof` `0x45`) | `0` (erased) and `2` (not specialized) |
| raw size | 156 |
| `typehash` of the exported type `fn(i32) -> i32` | SHA-256 of `0b 01 01 20 01 20` = `d3dd570d1e4381a8182726d39738ea3c790f41f915b3de4e6ca4fffd3c305a02` |
| interface hash | SHA-256 of `"VBFifce" 00 \|\| 00 \|\| typehash` (one exported uid, entity kind `FUNC` 0) = `34290b25be8f02f977984f00529342680ebcf69c4bd95eb43b1c9a0d8adc8774` (computed here from the definition of Section 5 of the VBF integrity file; the VBF worked example must give the same value) |

Derived values:

| Value | Derivation | Result |
| :--- | :--- | :--- |
| `section_key` | `HKDF-SHA256(salt = container_id, ikm = K, info = "vetra-seal/v1/section" \|\| 0100 \|\| 0100, L = 32)` | `38ee299345bdcb57b772d3c65eac7cdc02108754814b1da36c33324d3cdba0d8` |
| segment nonce (24 bytes) | `nonce_prefix \|\| u64le(0)` | `909192939495969798999a9b9c9d9e9f0000000000000000` |
| segment AAD | `"vetra-seal/v1/seg\0" \|\| container_id \|\| 0100 \|\| 0000000000000000 \|\| 01 \|\| 9c00000000000000` | `76657472612d7365616c2f76312f73656700000102030405060708090a0b0c0d0e0f01000000000000000000019c00000000000000` |
| section ciphertext (156 + 16 tag = 172 bytes) | XChaCha20-Poly1305 with the section key | listed below |
| `pt_sha256` | SHA-256 of the 156 module bytes | `80a892b952e73a15c2ade04813654db6958f3e8b4572e893e8ee5c2bca1b5a99` |
| `ct_sha256` | SHA-256 of the 172 stored bytes | `104e3b364a0ebf3aef31a3693609774c68fb5f61cbaf45989db472adcd20feff` |
| `key_commit` | `HKDF-SHA256(salt = container_id, ikm = K, info = "vetra-seal/v1/commit", L = 32)` | `cc3dd6f928eeb967e6e61b6ad7e2feadce9dbf0f1ac896fed52496c8b5193b26` |

Section ciphertext (172 bytes: 156 ciphertext bytes followed by the 16-byte tag):

```text
9e34ed3485ba0c5dc9d3c6741f312a1551466fe337204057c6c961de727bcf15
374d07304fae601326f6c13b5b72eace19cd275a3a92807eacf70b89e5c82889
6d88842e05d1bebca3cdd4bbbf6b70d0c2115cba923c2882bc9e9c7d679ea0d0
89bb08d355c86c5d18adc16eb5309d8a94512c149f418538219d8964be606010
0ce24a86ba53c3900c55ebb5054a02f3dd62e1615b49ced30dc05c041b828c48
ae74ee23ae8cca2d73d90bd2
```

The `ct_sha256` value appears in the manifest `sections` entry directly after `pt_sha256` and before the nonce prefix.

---

# 6. Worked Example: The Manifest

The manifest has 484 bytes: 15 TLV entries in ascending tag order.

| Tag | Name | Length | Value (hex) |
| --: | :--- | --: | :--- |
| `0001` | `container_id` | 16 | `000102030405060708090a0b0c0d0e0f` |
| `0002` | `suite` | 2 | `0100` |
| `0003` | `flags` | 2 | `0100` (`ENCRYPTED`) |
| `0004` | `product_id` | 16 | `6f72672e6578616d706c652e64656d6f` (`org.example.demo`) |
| `0005` | `version` | 5 | `312e302e30` (`1.0.0`) |
| `0006` | `release_counter` | 8 | `0100000000000000` (1) |
| `0007` | `signed_at` | 8 | `00d2496b00000000` (1800000000) |
| `0008` | `not_after` | 8 | `0000000000000000` (none) |
| `0009` | `intended_scopes` | 1 | `02` (`share`) |
| `000a` | `algs` | 5 | `0101020101` (SHA-256, HKDF-SHA256, XChaCha20-Poly1305, Ed25519, wrap 1) |
| `000b` | `seg_size_log2` | 1 | `10` (16) |
| `000c` | `key_commit` | 32 | `cc3dd6f9...3b26` (Section 5) |
| `000d` | `toolchain_id` | 17 | `7665747261632f302e312e302b64656d6f` (`vetrac/0.1.0+demo`) |
| `000f` | `targets` | 43 | count `0100`; entry: idx `0000`, os `01` (Windows), arch `01` (x86_64), kind `01` (PE), abi `01`, isa `0300`, reserved `0000`, cpu `0000000000000000`, triple length `16`, `x86_64-pc-windows-msvc` |
| `0010` | `sections` | 106 | count `0100`; entry (104 bytes): `0100` id, `0100` kind, `ffff` target, `0000` flags, `9c00000000000000` pt_len 156, `ac00000000000000` ct_len 172, `pt_sha256`, `ct_sha256`, nonce prefix |
| `0011` | `portable` | 118 | `0200` vbf_major (2), `0000` vbf_minor, `00000000` required features, `0100` section id, `01` payload kind (VBF), `00` ptr width (not specialized), `02` endian (not specialized), `01` flags (full hash present), `9c00000000000000` raw size 156, `vbf_core_hash`, `vbf_full_hash`, `vbf_interface_hash` (the real version 2 value) |

In the `sections` entry the bytes are, in order: `pt_sha256` = `80a892b9...5a99`, `ct_sha256` = `104e3b36...feff`, nonce prefix `909192939495969798999a9b9c9d9e9f`. In the `portable` entry the two VBF hashes are the real `core_hash` `fe299cd4...68c3` and `full_hash` `c1e03789...b5d4` of Section 5, and the interface hash is `34290b25...8774`.

The `portable` entry follows the manifest fields that the VBF set requires ([`../vbf/10-integrity-hashes-and-seal-binding.md`](../vbf/10-integrity-hashes-and-seal-binding.md) Section 4.1) with the final VBF encodings (`endian`: 0 little, 1 big, 2 not specialized). The manifest length stays 484 bytes: only values changed, no field was added or removed.

Full manifest bytes (484 bytes, continuous hex):

```text
010010000000000102030405060708090a0b0c0d0e0f020002000000010003000200000001000400100000006f72672e6578616d706c652e64656d6f050005000000312e302e30060008000000010000000000000007000800000000d2496b000000000800080000000000000000000000090001000000020a000500000001010201010b0001000000100c0020000000cc3dd6f928eeb967e6e61b6ad7e2feadce9dbf0f1ac896fed52496c8b5193b260d00110000007665747261632f302e312e302b64656d6f0f002b0000000100000001010101030000000000000000000000167838365f36342d70632d77696e646f77732d6d73766310006a000000010001000100ffff00009c00000000000000ac0000000000000080a892b952e73a15c2ade04813654db6958f3e8b4572e893e8ee5c2bca1b5a99104e3b364a0ebf3aef31a3693609774c68fb5f61cbaf45989db472adcd20feff909192939495969798999a9b9c9d9e9f11007600000002000000000000000100010002019c00000000000000fe299cd4fc32ee46594931a2c0535b509cffd9b0b605ebafc91c972af04068c3c1e03789c134cd7ae26b82292e5e237e8173e3208cde2bcbf9d66e2d30d5b5d434290b25be8f02f977984f00529342680ebcf69c4bd95eb43b1c9a0d8adc8774
```

`SHA-256(manifest)` = `ff7316b7447692a2697d92cb7b2ab8f96a24d2443922aa0c7798938a3a17a4c4` (the manifest bytes were rebuilt from the previous revision by changing only the values named above; its length is 484 bytes, and the hash was computed with `sha256sum` and with `openssl dgst` over the 484 bytes read back from the assembled file).

---

# 7. Worked Example: Signature, Wrap, Section

## 7.1 Signature

```text
message   = "vetra-seal/v1/manifest\0" || manifest (484 bytes)           (507 bytes total)
signature = Ed25519-Pure-Sign(P1 seed, message)
          = 8d468032888b2e8acf3bb6d7298404ba38fdb309f51a7676b28c27c98d3c3984
            c8fb85e0b499aadba2f710e7d281af766db1617904d7611142c8ae4dcdd14709
```

(Computed with OpenSSL (`pkeyutl -sign -rawin` from the seed wrapped in a PKCS#8 header) and verified with `pkeyutl -verify` against the public key of `P1` over the message read back from the assembled file. Ed25519 signatures are deterministic, so the 64 bytes are reproducible.)

## 7.2 Key wrap to `P2`

| Value | Derivation | Result |
| :--- | :--- | :--- |
| `R = u(P2)` | Section 3 | `25c704c594b88afc00a76b69d1ed2b984d7e22550f3ed0802d04fbcd07d38d47` |
| `E = X25519(e, 9)` | ephemeral public | `605a725d2a4adfeeb1a29e17edd621c1b7593ee8cdbc44ac6c4ab6e2f805d23c` |
| `shared = X25519(e, R)` | | `d5fd28ee65c90cda7389c405e709ca8da30cfc830428055f31a6998b2820d046` |
| HKDF salt | `E \|\| R` | `605a725d...d23c` followed by `25c704c5...8d47` |
| HKDF info | `"vetra-seal/v1/wrap\0" \|\| 0100 \|\| container_id \|\| SHA-256(manifest)` | `76657472612d7365616c2f76312f77726170000100000102030405060708090a0b0c0d0e0fff7316b7447692a2697d92cb7b2ab8f96a24d2443922aa0c7798938a3a17a4c4` |
| `PRK` | `HKDF-Extract(salt, shared)` | `dba0b1e9812b7496976ee1f472104eef5f87c9da024b8da922b24f61bfb8d3c0` |
| `OKM` (56 bytes) | `HKDF-Expand(PRK, info, 56)` (OpenSSL agrees) | `f6672509716fec6a03d833c00b89c8f30c3a80132876175adc0794166d3611d9` then `f9fce05800104b64c41be8047bfb3e52ff8eff30c66299f7` |
| `wrap_key` | `OKM[0..32]` | `f6672509716fec6a03d833c00b89c8f30c3a80132876175adc0794166d3611d9` |
| `wrap_nonce` | `OKM[32..56]` | `f9fce05800104b64c41be8047bfb3e52ff8eff30c66299f7` |
| wrap AAD | `"vetra-seal/v1/wrapaad\0" \|\| key_id(P2)` | text prefix then `ab70650468b2236b6b12b35d7a4e1905` |
| `wrapped_key` (32 + 16) | XChaCha20-Poly1305 of `K` | `b6a845b2ad038209c4343eba4e1db36723f72961002005515917d0128d969d7835a137dab831777043220c2e8bcd9ac6` |

## 7.3 Records

| Record | Bytes (hex) |
| :--- | :--- |
| signature record (112 bytes) | `7000` rec_len 112, `01` publisher, `01` Ed25519, `00000000`, public key `d75a9801...511a`, signature (Section 7.1), `0000` cert_len, six zero bytes |
| wrap record (104 bytes) | `6800` rec_len 104, `01` wrap alg, `00` flags, `00000000`, `ab70650468b2236b6b12b35d7a4e1905`, `E`, `wrapped_key` |
| section table entry (32 bytes) | `01000100ffff0000 8003000000000000 ac00000000000000 0100000000000000` (id 1, kind 1, target none, flags 0, offset `0x380` = 896, stored length 172, segment count 1, reserved 0) |

Full signature record: `7000010100000000d75a980182b10ab7d54bfed3c964073a0ee172f3daa62325af021a68f707511a8d468032888b2e8acf3bb6d7298404ba38fdb309f51a7676b28c27c98d3c3984c8fb85e0b499aadba2f710e7d281af766db1617904d7611142c8ae4dcdd147090000000000000000`

Full wrap record: `6800010000000000ab70650468b2236b6b12b35d7a4e1905605a725d2a4adfeeb1a29e17edd621c1b7593ee8cdbc44ac6c4ab6e2f805d23cb6a845b2ad038209c4343eba4e1db36723f72961002005515917d0128d969d7835a137dab831777043220c2e8bcd9ac6`

---

# 8. Worked Example: The Assembled File

| Region | Offset | Length | Content |
| :--- | --: | --: | :--- |
| Fixed header | 0 | 64 | below |
| Manifest | 64 | 484 (+28 zero padding to 512) | Section 6 |
| Signature table | 576 | 112 (+16 zero padding) | Section 7.3 |
| Wrap table | 704 | 104 (+24 zero padding) | Section 7.3 |
| Section table | 832 | 32 (+32 zero padding) | Section 7.3 |
| **Metadata block ends** (`meta_len` = 896 = `0x380`) | 896 | | |
| Section 1 (stored) | 896 | 172 | the ciphertext listed in Section 5 |
| padding to 16 | 1068 | 4 | zero |
| Trailer | 1072 | 32 | below |
| **File length** | | 1104 | |

Fixed header (64 bytes; the last four bytes are `hdr_crc32c`, the CRC-32C of the first 60 bytes):

```text
565345414c0d0a1a 0100 0000 0100 0100       magic, major 1, minor 0, suite 1, flags 1 (ENCRYPTED)
80030000 40000000 e4010000                 meta_len 896, manifest_off 64, manifest_len 484
40020000 70000000 c0020000 68000000        sig_off 576, sig_len 112, wrap_off 704, wrap_len 104
40030000 20000000                          sect_off 832, sect_len 32
0100 0100 0100 0000                        sig_count 1, wrap_count 1, section_count 1, reserved
842ce6be                                   hdr_crc32c = 0xbee62c84
```

Continuous header hex: `565345414c0d0a1a01000000010001008003000040000000e40100004002000070000000c00200006800000040030000200000000100010001000000842ce6be`

**Recovery-wrap field in this example (unchanged bytes).** The recovery-wrap records of [`3-container-format.md`](3-container-format.md) Section 6.1 use the two bytes at header offset 58, which are `0000` here (shown as `reserved` above), and flag bit 6 `RECOVERY_WRAPS` of `flags`. This container carries a plain VBF payload (`payload_kind` 1), so `rwrap_count` is 0 and bit 6 is clear (`flags` = `0100` in the header and in the manifest tag `0003`). **Nothing in this worked example changes**: the header bytes (bytes 58 and 59 stay `0000`), `hdr_crc32c` `0xbee62c84`, the 484-byte manifest and its SHA-256 `ff7316b7...a4c4`, the signature, the wrap table, the section table, the metadata length 896, the 1104-byte file length and the file SHA-256 `c41310fa...110d` are all as listed (the values of the previous revision, which carried the 297-byte first-draft module, are superseded). Re-verified for this revision: the CRC-32C was recomputed over the 60 header bytes with two independent routines (bitwise and table driven; `0xbee62c84`, stored little-endian `842ce6be`, bytes 58 and 59 equal `0000`) and the manifest SHA-256 and length were recomputed with OpenSSL from the continuous hex above. A DCVBF container with recovery-wrap records has its own vector: the 128-byte record of the tier 2 wrap is in [`../dcvbf/16-test-vectors-and-worked-example.md`](../dcvbf/16-test-vectors-and-worked-example.md) Section 7, and a container that carries it sets `rwrap_count` to the number of records and flag bit 6 in `flags` (`4100` in the header, which changes the manifest and every value derived from it, so that example is not part of this file).

Trailer (32 bytes): `565345414c54524c000000000000000030040000000000006001a75a00000000` (`VSEALTRL`, container offset 0, container length 1072 = `0x430`, `trailer_crc32c` `0x5aa70160` stored little-endian `6001a75a`, reserved 0; the CRC covers the first 24 bytes).

**SHA-256 of the complete 1104-byte file**: `c41310faf4b628fa41abc4403aa3dd2b7e030274a62afdcb0b2ad8c62029110d` (`sha256sum` and `openssl dgst` agree).

**Which values were verified by which tool (revision for VBF 2.0).** Verified by OpenSSL 3.5.5 and `sha256sum`/`xxd`/`printf`: the five VBF leaf hashes, `core_hash`, `full_hash`, the `typehash` and the interface hash (shell recomputation from the 156 bytes); the file SHA-256 of the module, `pt_sha256`, `ct_sha256`, the manifest SHA-256 (also over the 484 bytes read back from the assembled file), the SHA-256 of the whole file; the Ed25519 manifest signature (signed with `pkeyutl -sign -rawin`, verified with `pkeyutl -verify` over the message read back from the file); `section_key` and the 56-byte `OKM` of the wrap (`openssl kdf HKDF`), `PRK` (HMAC-SHA256), and the X25519 shared secret (`pkeyutl -derive`). **Produced by the second library only** (a private script on the Python `cryptography` package, with a private HChaCha20; OpenSSL has no XChaCha20): the section ciphertext (172 bytes) and the `wrapped_key`, and the CRC-32C values (computed by two independent routines inside that script, bitwise and table driven, which also reproduce the previous revision's header CRC `0xbee62c84`, trailer CRC `0xfdd0301b` and check value `0xe3069283`). Before computing the new values the script was **self-tested against the previous revision**: it decrypted the previous 313-byte ciphertext to the 297-byte module (`pt_sha256` `4e0452df...1719`) and re-encrypted it to identical bytes, and it reproduced the previous `OKM` and `wrapped_key` from the previous manifest hash. The byte assembly of the container (offsets, lengths, padding) was cross-checked by reading the regions back from the assembled file with `dd` and hashing them with OpenSSL. The RFC 8032 and X25519 conversion vectors of Sections 2 and 3 and the AEAD known answers of Section 4 do not depend on the payload and are unchanged from the previous revision (their tool attribution is as stated in the notes at the top of this file).

---

# 9. Recipient Walk-Through

| Step | Check | Outcome in this example |
| :-: | :--- | :--- |
| V1 | magic, header CRC `0xbee62c84`, table bounds, trailer CRC | pass |
| V2 | suite 1, algorithm ids `01 01 02 01 01` | pass |
| V3 | manifest canonical, mirrors equal (suite 1, flags 1) | pass |
| V4 | `intended_scopes = 02` (share); scope `share` on | pass |
| V5 | `Ed25519-Strict-Verify(P1, signature, "vetra-seal/v1/manifest\0" || manifest)` | pass |
| V6 | `P1` in the trust store with scope `seal-sign` | assumed trusted |
| V7 and V8 | not revoked; counter 1 not below the stored mark | pass |
| V10 | `SHA-256(section bytes)` equals `ct_sha256` `104e3b36...feff` | pass |
| V11 | wrap with `recipient_key_id = ab706504...1905` found: the key of `P2` | pass |
| V12 | `shared = X25519(clamp(SHA-512(P2 seed)[0..32]), E)` equals Section 7.2; `OKM` as above; the AEAD opens `wrapped_key` to `K`; `key_commit` recomputed equals the signed value | pass |
| V13 | segment 0 opens with the section key and the AAD of Section 5; plaintext is the 156-byte `demo_sum` module; `SHA-256` equals `pt_sha256` `80a892b9...5a99` | pass |
| V14 | recomputed `core_hash` `fe299cd4...68c3` equals the manifest `vbf_core_hash` equals the module header value; recomputed `full_hash` `c1e03789...b5d4` equals the manifest value (flag bit 0 set); then the VBF verifier at the safe level on the module | pass (the hash recomputation was performed for this file) |

---

# 10. Negative Vectors

Each row starts from the file of Section 8 and applies one change; the **first failing check** and the outward error are given. Rows 1, 3, 4, 5 were exercised with the second library (the verification outcomes are computed, not assumed).

| # | Change | First failing check | Error |
| :-: | :--- | :--- | :--- |
| 1 | flip one bit of the manifest (for example bit 0 of byte 100) | V5 (signature) | `ERR_SEAL_SIGNATURE_INVALID` |
| 2 | flip one bit of the header flags field without fixing the CRC | V1 | `ERR_SEAL_CONTAINER_INVALID` |
| 3 | flip one bit of the stored section | V10 (`ct_sha256` mismatch); with `ct_sha256` also changed by an attacker, the signature (V5) fails first | `ERR_SEAL_MANIFEST_MISMATCH` or `ERR_SEAL_SIGNATURE_INVALID`; AEAD would also reject (cause `CipherError::TagMismatch`) |
| 4 | try to open the wrap with the key of `P1` | V12 | `ERR_SEAL_DECRYPT_FAILED` (AEAD tag fails: uniform) |
| 5 | decrypt the segment with `is_last = 0` in the AAD (truncation or extension model) | V13 | `ERR_SEAL_DECRYPT_FAILED` |
| 6 | remove the wrap record (`wrap_count = 0`, `ENCRYPTED` still set) | V3 | `ERR_SEAL_CONTAINER_INVALID` |
| 7 | change the suite id in the header to 2 | V2 | `ERR_SEAL_UNSUPPORTED_SUITE` |
| 8 | remove `P1` from the trust store | V6 | `ERR_SEAL_UNTRUSTED_SIGNER` |
| 9 | wrap `K'` (a different key) for `P2` and replace the wrap record | V12 (`key_commit` mismatch) | `ERR_SEAL_DECRYPT_FAILED` |
| 10 | present the container with the scope `share` off | V4 | `ERR_SEAL_SCOPE_DENIED` |
| 11 | seal a module whose header `core_hash` differs from the `vbf_core_hash` written in the manifest (producer bug or substitution before sealing) | V14 (three-value comparison) | `ERR_SEAL_MANIFEST_MISMATCH` (planned row, not exercised here) |

---

# 11. Cross-Links

[`2-cryptographic-design.md`](2-cryptographic-design.md) · [`3-container-format.md`](3-container-format.md) · [`10-conformance-failure-modes-and-pending.md`](10-conformance-failure-modes-and-pending.md) · [`../../std/crypto/std-crypto-primitives-library.md`](../../std/crypto/std-crypto-primitives-library.md) · [`../../std/crypto/std-crypto-primitives-library.md`](../../std/crypto/std-crypto-primitives-library.md)
