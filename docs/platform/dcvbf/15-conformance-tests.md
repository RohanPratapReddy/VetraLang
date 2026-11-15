# DCVBF: CONFORMANCE TESTS

- **NOTE**: The test plan for DCVBF writers, readers, the decompiler and the strip tool. VC and chain tests are in [`../seal/21-vc-conformance-and-pending.md`](../seal/21-vc-conformance-and-pending.md); this file lists the DCVBF tests and the **negative** tests required by the owner (wrong VC, expired, revoked, scope mismatch, tampered recovery section, downgrade by strip-then-claim). Nothing is implemented; the first positive vector is [`16-test-vectors-and-worked-example.md`](16-test-vectors-and-worked-example.md).
- **NOTE (status)**: DESIGN. Rows marked **V** have a verified vector in the worked example (verified by the method stated there); rows marked **L** are logical tests with the expected result defined here and no byte vector yet.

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
| P1 | build the worked example module | bytes equal the vector | V |
| P2 | `core_hash` of the plain projection equals the plain VBF module's hash of the same core | equal (`bfff8e0c...`) | V |
| P3 | `core_hash` of the DCVBF module differs from the plain projection | different | V |
| P4 | tier 2 holder unwraps `K`, derives `K1`, decrypts all five sections, plaintext hashes match | success | V |
| P5 | tier 1 holder unwraps `K1`, decrypts `RSRC`, `RMAP`, `RNAM`, cannot derive the tier 2 keys | success for tier 1, refusal for tier 2 | V (tier 1 path) |
| P6 | lower the DCVBF module without any key | machine code identical to lowering the plain projection | L |
| P7 | `strip-recovery` output equals the plain VBF module byte for byte | equal | V |
| P8 | decompile with the right VC and key, level 2 | source bytes equal the original (`sha256` match) | V (hash level; the printer is not specified) |
| P9 | rewrap: add a recipient without changing the signed module | `core_hash`, `dcvbf_extra_hash` unchanged | L |
| P10 | sealed form: `DCVW` count 0, container records valid | decompile succeeds | L |
| P11 | inner zstd on | decrypt, decompress, hash matches | L |
| P12 | share wraps (2 of 3) | reconstruct `K`, commitment matches | L (R10-DCV-04) |
| P13 | canonical re-encoding of a DCVBF module | `canon(canon(x)) == canon(x)` over all sections | L |
| P14 | emit twice from the same source | equal `core_hash`, equal `pt_sha256`, different ciphertext | L |
| P15 | unknown `recovery_features` bit | lowering works, decompile fails `ERR_DCV_UNSUPPORTED_FEATURE` | L |

# 3. Negative Tests

| # | Test | Expected error | Detected at | Status |
| :-: | :--- | :--- | :--- | :-: |
| N1 | flip one ciphertext bit of `RAST` | `ERR_DCV_DECRYPT_FAILED` | decompiler step 8 (and leaf hash / extra hash earlier when sealed) | V (AEAD failure) |
| N2 | wrong VC key (a key that was not wrapped) | `ERR_DCV_NO_WRAP` (key id) or `ERR_DCV_DECRYPT_FAILED` (forged id) | step 6 | V (AEAD failure with another key) |
| N3 | **wrong VC**: right key, certificate chains to another authority than `recovery_authority` | `ERR_DCV_RECOVERY_DENIED`, cause `ERR_VC_CHAIN_INVALID` or `ERR_VC_ISSUER_UNKNOWN` | step 4 | L |
| N4 | **expired VC** | `ERR_DCV_RECOVERY_DENIED`, cause `ERR_VC_EXPIRED` | step 4 | L |
| N5 | **revoked VC** (serial in `VRL`) | cause `ERR_VC_REVOKED`; with `strict` and stale list `ERR_VC_REVOCATION_UNAVAILABLE` | step 4 | L |
| N6 | **scope mismatch**: VC lacks `source-recovery` | cause `ERR_VC_USAGE_DENIED` | step 4 | L |
| N7 | **constraint mismatch**: VC `recovery_modules` does not contain the module name | cause `ERR_VC_SCOPE_MISMATCH` | step 4 | L |
| N8 | VC `subject_key` differs from the key that unwraps | cause `ERR_VC_SUBJECT_MISMATCH` | step 4 | L |
| N9 | tampered `DCVM` (flip a byte of the policy) | sealed: signature or extra hash fails; unsealed: wrap AEAD fails (`info` hash) | step 3 / 6 | V (wrap failure) |
| N10 | recovery section moved from another module | AEAD fails (AAD `rec_id`, `core_hash`) | step 8 | V (AAD with another core hash fails) |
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

# 6. Cross-Links

[`16-test-vectors-and-worked-example.md`](16-test-vectors-and-worked-example.md) · [`8-emission-and-back-conversion-procedures.md`](8-emission-and-back-conversion-procedures.md) · [`../seal/21-vc-conformance-and-pending.md`](../seal/21-vc-conformance-and-pending.md) · [`../vbf/20-conformance-and-test-plan.md`](../vbf/20-conformance-and-test-plan.md)
