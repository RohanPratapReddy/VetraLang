# DCVBF: CONFORMANCE TESTS

- **NOTE**: The test plan for DCVBF writers, readers, the decompiler and the strip tool. VC and chain tests are in [`../seal/21-vc-conformance-and-pending.md`](../seal/21-vc-conformance-and-pending.md); this file lists the DCVBF tests and the **negative** tests required by the owner (wrong VC, expired, revoked, scope mismatch, tampered recovery section, downgrade by strip-then-claim). Nothing is implemented; the first positive vector is [`16-test-vectors-and-worked-example.md`](16-test-vectors-and-worked-example.md).
- **NOTE (status)**: DESIGN, DCVBF 2.0. Rows marked **V** have a verified vector in the worked example, which covers the **recovery plaintext layer** of the real 156-byte module and the measured sizes of `convert.vtra` (artifacts of the prototype toolchain; hashes recomputed with `sha256sum`); rows marked **PT** are the nine negative tests that the prototype ran (corrupted recovery sections, each rejected by the expected check, [`16-test-vectors-and-worked-example.md`](16-test-vectors-and-worked-example.md) Section 10); rows marked **L** are logical tests with the expected result defined here and no byte vector yet. The encryption layer (`DCVM`, `DCVW`, wraps, AEAD) is not built, so every test that needs a key is **L**.

## Table of Contents

1. [Layers](#1-layers)
2. [Positive Tests](#2-positive-tests)
3. [Negative Tests](#3-negative-tests)
4. [Property Tests](#4-property-tests)
5. [Interoperability and Regression](#5-interoperability-and-regression)
6. [Cross-Links](#6-cross-links)

---

# 1. Layers

| Layer | Tests |
| :-: | :--- |
| L1 | container: bit 12, kinds 48 to 63, hashes |
| L2 | recovery sections: layout, canonical form |
| L3 | cryptography: derivations, wraps, commitments |
| L4 | procedures: emit, lower, decompile, strip |
| L5 | authorization and audit (with the VC set) |

# 2. Positive Tests

| # | Test | Expected | Status |
| :-: | :--- | :--- | :-: |
| P1 | build the recovery sections of the worked example module (`demo_sum`, nine sections, 384 bytes of plaintext) | bytes equal the vectors of Section 4 | V (plaintext layer) |
| P2 | `core_hash` of the plain projection equals the plain VBF module's hash of the same core | equal (`fe299cd4...68c3`) | V |
| P3 | `core_hash` of the DCVBF module differs from the plain projection | different (`ff033997...`, bit 12 is hashed) | V |
| P4 | tier 2 holder unwraps `K`, derives `K1`, decrypts all nine sections, plaintext hashes match | success | L (encryption layer not built) |
| P5 | tier 1 holder unwraps `K1`, decrypts `RSRC`, `RMAP`, `RNAM`, `RTX1`, cannot derive the tier 2 keys | success for tier 1, refusal for tier 2 | L |
| P6 | lower the DCVBF module without any key | machine code identical to lowering the plain projection (both read the same five core sections) | L |
| P7 | `strip-recovery` output equals the plain VBF module byte for byte | equal (156 bytes, file SHA-256 `80a892b9...5a99`; also for `convert.vtra`) | V |
| P8 | decompile with the right VC and key, level 2 | source bytes equal the original (`sha256` match `7239516857f4...`); needs the 11-operation layout script because `demo_sum` uses alias spellings | V (hash level; the printer is the stand-in `proto-fmt/1`) |
| P16 | names-only vector: rebuild `RNAM` from the uid space of the decoded core | `04 0d 00 04 02 00` (`core_uid_count` 13) | V |
| P17 | the seven VLZ vectors, and `RTX1`, `RTX2` of `demo_sum` decoded with the frozen dictionary | the plaintexts of [`16-test-vectors-and-worked-example.md`](16-test-vectors-and-worked-example.md) Section 5; the dictionary SHA-256 equals `86fd2e4d...1ab0` | V |
| P18 | the uid space of `demo_sum`: entities, types, values, blocks, then source-only | 13 core uids, uid 13 the module segment | V |
| P19 | `convert.vtra`: recompile the recovered source | `core_hash` equals `plain_core_hash` (`6ca76ac1...`), canonical text equals the original text | V (MEASURED) |
| P20 | sizes of the recovery sections of `convert.vtra` | 12,566 B raw, 4299 B stored with inner VLZ; `RTX1` 308 B, `RTX2` 1165 B | V (MEASURED) |
| P9 | rewrap: add a recipient without changing the signed module | `core_hash`, `dcvbf_extra_hash` unchanged | L |
| P10 | sealed form: `DCVW` count 0, container records valid | decompile succeeds | L |
| P11 | inner zstd on | decrypt, decompress, hash matches | L |
| P12 | share wraps (2 of 3) | reconstruct `K`, commitment matches | L (R10-DCV-04) |
| P13 | canonical re-encoding of a DCVBF module | `canon(canon(x)) == canon(x)` over all sections | L |
| P14 | emit twice from the same source | equal `core_hash`, equal `pt_sha256`, different ciphertext | L |
| P15 | unknown `recovery_features` bit | lowering works, decompile fails `ERR_DCV_UNSUPPORTED_FEATURE` | L |
| P21 | unified 64-bit word framing round-trip (`[Classifier:8 \| Header:24 \| Payload/IDs:32]` for `0x81` `RTRV`/`RLIT`/`RSRC`/`RTX2`, `0x82`–`0x84`, and `0x00` 56-bit error band) | canonical encoding and classifier dispatch match | L |
| P22 | UVCF bulk storage (`domain 26 subtype 3`, `N = 64` for `INOD`/`ELNK` DAG arrays, `CNST`/`DATA`, `RTX1`/`RTX2`) inside `compressed=1`/`encrypted=1`/`sealed=1` wrappers | decrypt, decompress, and `pt_sha256` match | L |

# 3. Negative Tests

| # | Test | Expected error | Detected at | Status |
| :-: | :--- | :--- | :--- | :-: |
| N1 | flip one ciphertext bit of `RAST` | `ERR_DCV_DECRYPT_FAILED` | decompiler step 8 (and leaf hash / extra hash earlier when sealed) | L |
| N2 | wrong VC key (a key that was not wrapped) | `ERR_DCV_NO_WRAP` (key id) or `ERR_DCV_DECRYPT_FAILED` (forged id) | step 6 | L |
| N3 | **wrong VC**: right key, certificate chains to another authority than `recovery_authority` | `ERR_DCV_RECOVERY_DENIED`, cause `ERR_VC_CHAIN_INVALID` or `ERR_VC_ISSUER_UNKNOWN` | step 4 | L |
| N4 | **expired VC** | `ERR_DCV_RECOVERY_DENIED`, cause `ERR_VC_EXPIRED` | step 4 | L |
| N5 | **revoked VC** (serial in `VRL`) | cause `ERR_VC_REVOKED`; with `strict` and stale list `ERR_VC_REVOCATION_UNAVAILABLE` | step 4 | L |
| N6 | **scope mismatch**: VC lacks `source-recovery` | cause `ERR_VC_USAGE_DENIED` | step 4 | L |
| N7 | **constraint mismatch**: VC `recovery_modules` does not contain the module name | cause `ERR_VC_SCOPE_MISMATCH` | step 4 | L |
| N8 | VC `subject_key` differs from the key that unwraps | cause `ERR_VC_SUBJECT_MISMATCH` | step 4 | L |
| N9 | tampered `DCVM` (flip a byte of the policy) | sealed: signature or extra hash fails; unsealed: wrap AEAD fails (`info` hash) | step 3 / 6 | L |
| N10 | recovery section moved from another module | AEAD fails (AAD `rec_id`, `core_hash`) | step 8 | L |
| N11 | **downgrade**: strip, then present as DCVBF | `ERR_DCV_NOT_RECOVERABLE` | step 2 | L |
| N12 | **downgrade**: strip, keep old seal | seal verification fails (`vbf_core_hash` differs) | seal V-checks | L |
| N13 | strip, re-seal claiming `payload_kind` 3 with a copied tag `0017` | extra hash cannot match: `ERR_DCV_BIND_MISMATCH` | step 3 | L |
| N14 | `DCV` bit set without `DCVM` | `ERR_DCV_MANIFEST_INVALID` | check 18 | L |
| N15 | kind 48 present without `DCV` | feature check fails | check 2 | L |
| N16 | plain VBF reader on a DCVBF module | refused (unknown required feature) | VBF step 1 | L |
| N17 | `vbf strip` on a DCVBF module | refused | tool | L |
| N18 | wrong commitment (`K` of another emission) | `ERR_DCV_KEY_COMMIT_FAILED` | step 7 | L |
| N19 | plaintext hash mismatch after valid AEAD | `ERR_DCV_PLAINTEXT_MISMATCH` | step 9 | L |
| N20 | claimed `fidelity` 2 but delta wrong | `ERR_DCV_FIDELITY_UNMET` | step 11 | L |
| N21 | recompiled source gives a different core hash | `ERR_DCV_CORE_MISMATCH` | step 11 | L |
| N22 | audit sink unwritable | `ERR_DCV_AUDIT_FAILED`, no output | step 5 | L |
| N23 | non-canonical `ULEB` in a recovery section | `ERR_DCV_MANIFEST_INVALID` or `ERR_DCV_SOURCE_INVALID` | parse | L |
| N24 | decompression ratio above 1024 | `ERR_DCV_RESOURCE_LIMIT` | step 8 | L |
| N25 | file name with `..` in `RSRC` | refused before writing | step 11d | L |
| N26 | two sections with equal `nonce_prefix` | `ERR_DCV_MANIFEST_INVALID` | check 18 | L |
| N27 | share wraps with fewer than `threshold` approvals | `ERR_DCV_SHARE_INSUFFICIENT` | step 6 | L |
| N28 | `recovery_policy` 0 | `ERR_DCV_NOT_RECOVERABLE` | step 2 | L |
| N29 | dual-control VC without enough approvals | cause `ERR_VC_APPROVAL_REQUIRED` | step 4 | L |
| N30 | `RNAM` `core_uid_count` differs from the enumeration of the decoded core (452 against 451 for `convert.vtra`) | `ERR_DCV_SOURCE_INVALID` | consistency rule 1 | PT |
| N31 | `RNAM` row count disagrees with the text (trailing bytes) | `ERR_DCV_SOURCE_INVALID` | consistency rule 4 | PT |
| N32 | `RTX1` with a `dict_id` other than 1 | `ERR_DCV_UNSUPPORTED_FEATURE` | consistency rule 7 | PT |
| N33 | `RTX2` truncated: the segment counts do not consume the text | `ERR_DCV_SOURCE_INVALID` | consistency rule 4 | PT |
| N34 | `RAST` truncated | `ERR_DCV_SOURCE_INVALID` (rule `V3.01`) | consistency rule 6 | PT |
| N35 | `RAST` attribute `lit_ref` out of range | `ERR_DCV_SOURCE_INVALID` | consistency rule 8 | PT |
| N36 | `RSRC` hash of the original flipped | `ERR_DCV_FIDELITY_UNMET` | step 11 | PT |
| N37 | `RTX1` replaced by another text (a distance beyond the history) | `ERR_DCV_SOURCE_INVALID`, cause `ERR_INTERP_BYTECODE_VERIFY` (`V1.13`) | VLZ decode | PT |
| N38 | feature bit `DCV` cleared while the recovery kinds are present | `ERR_INTERP_BYTECODE_VERIFY` (`V2.03`, as N15) | check 2 | PT |
| N39 | `RTX1` stream cut by up to 5 bytes (the decoder reads zeros) | not detected by the decoder; `ERR_DCV_DECRYPT_FAILED` (tag) or `ERR_DCV_PLAINTEXT_MISMATCH` (`pt_sha256`) or `ERR_DCV_SOURCE_INVALID` (segment counts) | steps 8 and 9, consistency rule 4 | L |
| N40 | VLZ `dict_id 2` in `RTX2` without `RTX1` | `ERR_DCV_UNSUPPORTED_FEATURE` | consistency rule 7 | L |
| N41 | a VLZ text stream with ratio above 1024 or a match beyond `raw_len` | `ERR_DCV_RESOURCE_LIMIT` or `ERR_DCV_SOURCE_INVALID` | step 8 | L |
| N42 | two `RNAM` rows with equal or descending uid | `ERR_DCV_SOURCE_INVALID` | consistency rule 1 | L |
| N43 | UVCF `compressed=1` wrapper with `raw_length` exceeding profile limit or ratio > 1024 | `ERR_VALUE_CONTAINER_LIMIT_EXCEEDED` / `ERR_DCV_RESOURCE_LIMIT` | step 8 / UVCF pre-check | L |
| N44 | `0x81` (`RTRV`/`RLIT`/`RSRC`/`RTX2`) or `0x84` unified 64-bit word with invalid header/payload binding | `ERR_DCV_SOURCE_INVALID` | consistency rule / check 18 | L |

# 4. Property Tests

| Property | Test |
| :--- | :--- |
| round trip | for random valid source trees, emit then decompile at level 2 returns the original bytes |
| independence of lowering | removing or corrupting any recovery section ciphertext (with consistent hashes recomputed) does not change lowered output |
| stripping idempotence | `strip(strip(x))` refuses the second time (no `DCV`) |
| uniform errors | all decryption failure causes yield the same outward error and message |
| fuzzing | `DCVM`, `DCVW`, each recovery section parser under limits: no allocation proportional to an unchecked field |

# 5. Interoperability and Regression

| Item | Rule |
| :--- | :--- |
| two independent writers | same source, same inputs, equal plaintext sections (the plaintext layouts are canonical) |
| two independent readers | decrypt each other's modules |
| vectors | the vectors of [`16-test-vectors-and-worked-example.md`](16-test-vectors-and-worked-example.md) are regression tests; a changed value is a major version change of DCVBF |
| the pending choices | the recovery vectors depend on the defaults of **PENDING CONVENTION (R14-DCV2-11)** (variable-to-value mapping, source-only roles, registry codes, the meaning of an `RMAP` row); when the owner states the final rules the vectors are regenerated, and the change is made before release, not by a major version |
| frozen dictionary | a conforming decoder verifies the SHA-256 of its embedded dictionary 1 (`86fd2e4d...1ab0`); the generator (`mkdict1.sh`) must reproduce it on the frozen std snapshot under GNU awk and mawk (verified on the first snapshot; the live tree drifted, **R14-DCV2-02**) |

# 6. Cross-Links

[`16-test-vectors-and-worked-example.md`](16-test-vectors-and-worked-example.md) · [`8-emission-and-back-conversion-procedures.md`](8-emission-and-back-conversion-procedures.md) · [`../seal/21-vc-conformance-and-pending.md`](../seal/21-vc-conformance-and-pending.md) · [`../vbf/20-conformance-and-test-plan.md`](../vbf/20-conformance-and-test-plan.md)
