# VC: TEST VECTORS AND A COMPLETE WORKED EXAMPLE

- **NOTE**: Known-answer vectors for the VC format of [`12-vc-binary-format-and-pem-armor.md`](12-vc-binary-format-and-pem-armor.md): a three-level chain (root, organization CA, recovery officer), the PEM-like armor, a certificate request, a revocation list and a dual-control approval object, byte by byte, with signatures computed with independent implementations. An implementation must reproduce every value. The same keys and the module of the DCVBF worked example are used ([`../dcvbf/16-test-vectors-and-worked-example.md`](../dcvbf/16-test-vectors-and-worked-example.md)).
- **NOTE (how the values were verified)**: the values were **computed**, not copied from memory, by private scripts kept outside the repository. Implementation A: Python with the `cryptography` package (Ed25519 signing and verification, SHA-256). Implementation B: a Go program using the standard library (`crypto/ed25519`, `crypto/sha256`), which **re-signed** every certificate body and compared the signatures, and verified the CSR, `VRL` and approval signatures. Implementation C: the OpenSSL 3.5.5 command line (`openssl pkeyutl -sign -rawin` with Ed25519, `sha256sum`), which re-signed all certificates, the CSR, the `VRL` and the approval. Ed25519 is deterministic, so equal outputs from three implementations are expected and were observed. The Python package links OpenSSL, so A and C are not fully independent; **B is independent of both**. The byte assembly of the files (headers, TLV, armor) was built by A only; B and C check signatures and hashes over those bytes, not the assembly rules.
- **NOTE (what is placeholder)**: the keys are the public RFC 8032 Section 7.1 TEST 1, TEST 3 and TEST 2 secret keys and must never be used for anything real; names and times are invented test values; the module name `demo_sum` is the module of the VBF worked example. All numbers are hexadecimal bytes in transmission order unless stated.
- **NOTE (status)**: DESIGN.

## Table of Contents

1. [Keys and Times](#1-keys-and-times)
2. [The Root VC](#2-the-root-vc)
3. [The Organization CA VC](#3-the-organization-ca-vc)
4. [The Recovery Officer VC](#4-the-recovery-officer-vc)
5. [PEM-Like Armor](#5-pem-like-armor)
6. [Validation Walk-Through](#6-validation-walk-through)
7. [The Certificate Request](#7-the-certificate-request)
8. [The Revocation List](#8-the-revocation-list)
9. [The Approval Object](#9-the-approval-object)
10. [Negative Vectors](#10-negative-vectors)
11. [Verification Status](#11-verification-status)
12. [Cross-Links](#12-cross-links)

---

# 1. Keys and Times

| Name | Role | Seed (RFC 8032 secret key) | Public key | `key_id` |
| :--- | :--- | :--- | :--- | :--- |
| `root` | release or organization root anchor | TEST 1: `9d61b19deffd5a60ba844af492ec2cc44449c5697b326919703bac031cae7f60` | `d75a980182b10ab7d54bfed3c964073a0ee172f3daa62325af021a68f707511a` | `e087db5504a0f9e8767a92df774635cf` |
| `org` | organization CA (`recovery_authority`) | TEST 3: `c5aa8df43f9f837bedb7442f31dcb7b166d38535076f094b85ce3a2e0b4458f7` | `fc51cd8e6218a1a38da47ed00230f0580816ed13ba3303ac5deb911548908025` | `d5b55f45b90a7b2195b79877dd2c3fbe` |
| `holder` | recovery officer | TEST 2: `4ccd089b28ff96da9db6c346ec114e0f5b8a319f35aba624da8cf6ed4fb8a6fb` | `3d4017c3e843895a92b70aa74d1b7ebc9c982ccf2ec4968cc0cd55f12af4660c` | `ab70650468b2236b6b12b35d7a4e1905` |

`key_id(P) = SHA-256("vetra-seal/v1/keyid\0" || P)[0..16]`. Times (Unix seconds): `not_before` 1767225600 (2026-01-01T00:00:00Z); `not_after` of `org` and `holder` 1830297600 (2028-01-01T00:00:00Z); `not_after` of `root` 1861833600 (2028-12-31T00:00:00Z); validation time `t` 1790000000 (2026-09-21T14:13:20Z). Serials are the first 16 bytes of `SHA-256("dcvbf test serial root" | "... org" | "... holder")`.

Signing rule for every certificate: `signature = Ed25519(issuer_seed, "vetra-seal/v1/keycert\0" || body)`.

# 2. The Root VC

Self-issued (issuer key equals subject key); all eight scopes; `path_len` 1. Body fields:

| Tag | Field | Length | Value |
| :-: | :--- | :-: | :--- |
| `0001` | `version` | 2 | 1 |
| `0002` | `serial` | 16 | `a27d06670aa96ff4afd83b49012a577a` |
| `0003` | `subject_key` | 32 | `d75a980182b10ab7d54bfed3c964073a0ee172f3daa62325af021a68f707511a` |
| `0004` | `subject_name` | 15 | `Vetra Test Root` |
| `0005` | `issuer_key` | 32 | `d75a980182b10ab7d54bfed3c964073a0ee172f3daa62325af021a68f707511a` |
| `0006` | `issuer_name` | 15 | `Vetra Test Root` |
| `0007` | `not_before` | 8 | 1767225600 |
| `0008` | `not_after` | 8 | 1861833600 |
| `0009` | `scopes` | 4 | `000000ff` (little-endian `ff000000`) |
| `000a` | `path_len` | 1 | 1 |

Scopes `ff`: `seal-sign`, `seal-recipient`, `native`, `image`, `seal-debug`, `seal-export`, `source-recovery`, `org-ca`.

| Item | Value |
| :--- | :--- |
| body | `0100020000000100020010000000a27d06670aa96ff4afd83b49012a577a030020000000d75a980182b10ab7d54bfed3c964073a0ee172f3daa62325af021a68f707511a04000f0000005665747261205465737420526f6f74050020000000d75a980182b10ab7d54bfed3c964073a0ee172f3daa62325af021a68f707511a06000f0000005665747261205465737420526f6f7407000800000000b95569000000000800080000008053f96e00000000090004000000ff0000000a000100000001` |
| signature (by `root`) | `acbfac5bfa435d668315d67a021d579314454217a2ec8fef9d10273e8ac08a8a1f3dc8d594bf2aec050210ebd6130571fa948f18d795d8de22ed39075e8a8d08` |
| complete file (header `56434552540d0a1a`, `vc_major` 1, `vc_minor` 0, `body_len`, body, `sig_alg` 1, `sig_len` 64, signature) | `56434552540d0a1a01000000c10000000100020000000100020010000000a27d06670aa96ff4afd83b49012a577a030020000000d75a980182b10ab7d54bfed3c964073a0ee172f3daa62325af021a68f707511a04000f0000005665747261205465737420526f6f74050020000000d75a980182b10ab7d54bfed3c964073a0ee172f3daa62325af021a68f707511a06000f0000005665747261205465737420526f6f7407000800000000b95569000000000800080000008053f96e00000000090004000000ff0000000a00010000000101004000acbfac5bfa435d668315d67a021d579314454217a2ec8fef9d10273e8ac08a8a1f3dc8d594bf2aec050210ebd6130571fa948f18d795d8de22ed39075e8a8d08` |
| `cert_id` = SHA-256 of the file | `c012e24596eda5682b38a7fe54435f2f944bde3dd46ce96972b4857dcb43c31d` |

# 3. The Organization CA VC

Issued by `root`; scopes `seal-sign`, `seal-recipient`, `source-recovery`, `org-ca` (`c3`); `path_len` 0.

| Tag | Field | Length | Value |
| :-: | :--- | :-: | :--- |
| `0001` | `version` | 2 | 1 |
| `0002` | `serial` | 16 | `89dc07fb5d14b123637e7d8c867939ed` |
| `0003` | `subject_key` | 32 | `fc51cd8e6218a1a38da47ed00230f0580816ed13ba3303ac5deb911548908025` |
| `0004` | `subject_name` | 11 | `Acme Org CA` |
| `0005` | `issuer_key` | 32 | `d75a980182b10ab7d54bfed3c964073a0ee172f3daa62325af021a68f707511a` |
| `0006` | `issuer_name` | 15 | `Vetra Test Root` |
| `0007` | `not_before` | 8 | 1767225600 |
| `0008` | `not_after` | 8 | 1830297600 |
| `0009` | `scopes` | 4 | `000000c3` (little-endian `c3000000`) |
| `000a` | `path_len` | 1 | 0 |

| Item | Value |
| :--- | :--- |
| body | `010002000000010002001000000089dc07fb5d14b123637e7d8c867939ed030020000000fc51cd8e6218a1a38da47ed00230f0580816ed13ba3303ac5deb91154890802504000b00000041636d65204f7267204341050020000000d75a980182b10ab7d54bfed3c964073a0ee172f3daa62325af021a68f707511a06000f0000005665747261205465737420526f6f7407000800000000b95569000000000800080000000020186d00000000090004000000c30000000a000100000000` |
| signature (by `root`) | `525b1062f26ee19eea35ca93aaccb490a8dc52b5fe4e08d09d276d35fbfbec69ddfbec2f396f4f48ef1890caa46dae81169d822f41ecc415846855c97d990e0a` |
| complete file | `56434552540d0a1a01000000bd000000010002000000010002001000000089dc07fb5d14b123637e7d8c867939ed030020000000fc51cd8e6218a1a38da47ed00230f0580816ed13ba3303ac5deb91154890802504000b00000041636d65204f7267204341050020000000d75a980182b10ab7d54bfed3c964073a0ee172f3daa62325af021a68f707511a06000f0000005665747261205465737420526f6f7407000800000000b95569000000000800080000000020186d00000000090004000000c30000000a00010000000001004000525b1062f26ee19eea35ca93aaccb490a8dc52b5fe4e08d09d276d35fbfbec69ddfbec2f396f4f48ef1890caa46dae81169d822f41ecc415846855c97d990e0a` |
| `cert_id` | `2c7e57146198aacf84df363d817230a28a1b335c60b9e0fbac1d261823f8664e` |

# 4. The Recovery Officer VC

Issued by `org`; scopes `seal-recipient`, `source-recovery` (`42`); constraints: `recovery_modules` = [`demo_sum`] (entry `03`, length `000b`: `0100` count, `08` length, the name) and `recovery_max_tier` 2 (entry `06`, length `0001`, value `02`). Constraints value (18 bytes): `030b0001000864656d6f5f73756d06010002`.

| Tag | Field | Length | Value |
| :-: | :--- | :-: | :--- |
| `0001` | `version` | 2 | 1 |
| `0002` | `serial` | 16 | `59fe540bdd30885049529523762a84b6` |
| `0003` | `subject_key` | 32 | `3d4017c3e843895a92b70aa74d1b7ebc9c982ccf2ec4968cc0cd55f12af4660c` |
| `0004` | `subject_name` | 21 | `Acme Recovery Officer` |
| `0005` | `issuer_key` | 32 | `fc51cd8e6218a1a38da47ed00230f0580816ed13ba3303ac5deb911548908025` |
| `0006` | `issuer_name` | 11 | `Acme Org CA` |
| `0007` | `not_before` | 8 | 1767225600 |
| `0008` | `not_after` | 8 | 1830297600 |
| `0009` | `scopes` | 4 | `00000042` (little-endian `42000000`) |
| `000b` | `constraints` | 18 | `030b0001000864656d6f5f73756d06010002` |

| Item | Value |
| :--- | :--- |
| body | `010002000000010002001000000059fe540bdd30885049529523762a84b60300200000003d4017c3e843895a92b70aa74d1b7ebc9c982ccf2ec4968cc0cd55f12af4660c04001500000041636d65205265636f76657279204f666669636572050020000000fc51cd8e6218a1a38da47ed00230f0580816ed13ba3303ac5deb91154890802506000b00000041636d65204f726720434107000800000000b95569000000000800080000000020186d00000000090004000000420000000b0012000000030b0001000864656d6f5f73756d06010002` |
| signature (by `org`) | `8260b8f45065071f8ec4fb66e8e1a3d7702d8764a1ee78f70538e61aa3264b37efbbe16dfcd40b37b3a4fe7569c1a39682f4f074a23e7b47dc94321713244d02` |
| complete file | `56434552540d0a1a01000000d4000000010002000000010002001000000059fe540bdd30885049529523762a84b60300200000003d4017c3e843895a92b70aa74d1b7ebc9c982ccf2ec4968cc0cd55f12af4660c04001500000041636d65205265636f76657279204f666669636572050020000000fc51cd8e6218a1a38da47ed00230f0580816ed13ba3303ac5deb91154890802506000b00000041636d65204f726720434107000800000000b95569000000000800080000000020186d00000000090004000000420000000b0012000000030b0001000864656d6f5f73756d06010002010040008260b8f45065071f8ec4fb66e8e1a3d7702d8764a1ee78f70538e61aa3264b37efbbe16dfcd40b37b3a4fe7569c1a39682f4f074a23e7b47dc94321713244d02` |
| `cert_id` | `3d2193a25e425c17fe87022bf2707cb670122fbea94b78861b252223cbb728fd` |

# 5. PEM-Like Armor

The recovery officer VC in the text armor of [`12-vc-binary-format-and-pem-armor.md`](12-vc-binary-format-and-pem-armor.md) Section 7 (base64 of the complete file, 64 characters per line):

```text
-----BEGIN VETRA CERTIFICATE-----
VkNFUlQNChoBAAAA1AAAAAEAAgAAAAEAAgAQAAAAWf5UC90wiFBJUpUjdiqEtgMA
IAAAAD1AF8PoQ4lakrcKp00bfrycmCzPLsSWjMDNVfEq9GYMBAAVAAAAQWNtZSBS
ZWNvdmVyeSBPZmZpY2VyBQAgAAAA/FHNjmIYoaONpH7QAjDwWAgW7RO6MwOsXeuR
FUiQgCUGAAsAAABBY21lIE9yZyBDQQcACAAAAAC5VWkAAAAACAAIAAAAACAYbQAA
AAAJAAQAAABCAAAACwASAAAAAwsAAQAIZGVtb19zdW0GAQACAQBAAIJguPRQZQcf
jsT7Zujho9dwLYdkoe549wU45hqjJks377vhbfzUCzezpP51acGjloL08HSiPntH
3JQyFxMkTQI=
-----END VETRA CERTIFICATE-----
```

# 6. Validation Walk-Through

Purpose: `source-recovery` for the module `demo_sum` of the DCVBF example, requester key `holder`, `recovery_authority` = `org`, tier 2, time `t` = 1790000000, store: anchor `root` with `may_certify` containing `source-recovery`, `seal-recipient`.

| Step | Result |
| :-: | :--- |
| 1 parse | three files well formed, tags ascending, `version` 1, `sig_alg` 1 |
| 2 keys | all public keys valid (canonical, on curve, not small order) |
| 3 chain | holder VC `issuer_key` = `org_pub`; the org VC has `subject_key` = `org_pub` (org is a CA candidate); the org VC `issuer_key` = `root_pub`, an anchor: chain length 2, anchor `root` |
| 4 signatures | holder VC verifies under `org_pub`; org VC under `root_pub` (strict, domain tag `vetra-seal/v1/keycert\0`) |
| 5 validity | all intervals contain `t`; holder interval equals org's, org's is inside root's |
| 6 CA properties | `org` has `org-ca` and `path_len` 0: no further CA below it, and none is present (the holder is an end entity); the anchor `root` has `path_len` 1: one CA (`org`) below it, allowed; the anchor `may_certify` covers `org`'s delegated scopes |
| 7 scopes | holder scopes `{seal-recipient, source-recovery}` subset of org's; effective scopes `{seal-recipient, source-recovery}` |
| 8 constraints | holder states `recovery_modules` and `recovery_max_tier`; org states none: effective as the holder's |
| 9 revocation | no `VRL` entry for the holder serial at this time (before Section 8's list is imported) |
| 10 purpose | `source-recovery` in effective scopes |
| 11 subject | the key that opens the wrap, `holder`, equals `subject_key` |
| 12 constraints match | module name `demo_sum` matches `recovery_modules`; tier 2 at most `recovery_max_tier` 2 |
| 13 authority | `org_pub` equals the module `recovery_authority` (`fc51cd8e6218a1a38da47ed00230f0580816ed13ba3303ac5deb911548908025`) |
| 14 dual control | no `recovery_approvals` constraint: not applicable |
| 15 result | valid; effective scopes as above; `valid_until` 1830297600 |

After importing the `VRL` of Section 8, step 9 fails with `ERR_VC_REVOKED` for the holder VC.

# 7. The Certificate Request

CSR of the recovery officer, signed by the **subject key** (`holder`) with the domain tag `vetra-vc/v1/csr\0` (not the certificate tag). Body: `version` 1, `subject_key`, `subject_name` `Acme Recovery Officer`, `scopes` `42`, `constraints` as in Section 4.

| Item | Value |
| :--- | :--- |
| body | `01000200000001000300200000003d4017c3e843895a92b70aa74d1b7ebc9c982ccf2ec4968cc0cd55f12af4660c04001500000041636d65205265636f76657279204f666669636572090004000000420000000b0012000000030b0001000864656d6f5f73756d06010002` |
| signature (by `holder`) | `e55939b3424902c7b2d273cda028dea521c22df783a0135f85f419e7228e0c8287a5bbaf72437c36cf3aafce1c2be4fd7f18d3d997eca8b4f4ceb720e0bd100c` |
| complete file (magic `564353520d0a1a0a`: `VCSR`, CR, LF, Ctrl-Z, LF) | `564353520d0a1a0a010000006b00000001000200000001000300200000003d4017c3e843895a92b70aa74d1b7ebc9c982ccf2ec4968cc0cd55f12af4660c04001500000041636d65205265636f76657279204f666669636572090004000000420000000b0012000000030b0001000864656d6f5f73756d0601000201004000e55939b3424902c7b2d273cda028dea521c22df783a0135f85f419e7228e0c8287a5bbaf72437c36cf3aafce1c2be4fd7f18d3d997eca8b4f4ceb720e0bd100c` |
| SHA-256 of the file | `35486c0ddfbf569335d7681f602972782ad48ea1f0752cc656e464da1d2a2041` |

The issuer decides serial, validity and issuer fields; the issued VC of Section 4 grants exactly the requested scopes and constraints.

# 8. The Revocation List

A `VRL` signed by `org` (tag `vetra-seal/v1/revoke\0`): `epoch` 1, `issued_at` 1790000100, `next_update` 1790086500, one entry: kind 1 (serial), `revoked_at` 1790000000, reason 1 (key compromise), value `issuer_key_id(org) || serial(holder VC)`.

| Item | Value |
| :--- | :--- |
| entry (42 bytes) | `01803bb16a0000000001d5b55f45b90a7b2195b79877dd2c3fbe59fe540bdd30885049529523762a84b6` |
| body | `0100080000000100000000000000020008000000e43bb16a00000000030008000000648db26a00000000040020000000fc51cd8e6218a1a38da47ed00230f0580816ed13ba3303ac5deb91154890802505002e0000000100000001803bb16a0000000001d5b55f45b90a7b2195b79877dd2c3fbe59fe540bdd30885049529523762a84b6` |
| signature (by `org`) | `9a2db828c03024c085d490b0abf0352bf4ecf81b2831bf113616a5a264045a8fd569ad0ae2f5bbba2751f2d9ba7a5659035e2c337a8779c7782c56763a575008` |
| complete file (magic `56524c4953540d0a`) | `56524c4953540d0a01000000840000000100080000000100000000000000020008000000e43bb16a00000000030008000000648db26a00000000040020000000fc51cd8e6218a1a38da47ed00230f0580816ed13ba3303ac5deb91154890802505002e0000000100000001803bb16a0000000001d5b55f45b90a7b2195b79877dd2c3fbe59fe540bdd30885049529523762a84b6010040009a2db828c03024c085d490b0abf0352bf4ecf81b2831bf113616a5a264045a8fd569ad0ae2f5bbba2751f2d9ba7a5659035e2c337a8779c7782c56763a575008` |
| SHA-256 of the file | `ac8640e0f3265a8c9b371f33d26bcbc025593ae359ea6150d1d1eddffa1fb629` |

Effect: the holder VC (issuer `org`, serial `59fe540bdd30885049529523762a84b6`) is revoked; any new recovery with it fails at validation step 9.

# 9. The Approval Object

Dual control ([`18-vc-recovery-authorization-workflow-and-audit-log.md`](18-vc-recovery-authorization-workflow-and-audit-log.md) Section 5): approver `org` (its key stands in as an approver for the example) approves recovery of the DCVBF example module (the 156-byte VBF 2.0 `demo_sum`, [`../dcvbf/16-test-vectors-and-worked-example.md`](../dcvbf/16-test-vectors-and-worked-example.md)) by `holder`: `rec_id` `96fcae777dedf63e06261b690052cec7` (a test constant, `SHA-256("dcvbf test rec_id")[0..16]`), `plain_core_hash` `fe299cd4fc32ee46594931a2c0535b509cffd9b0b605ebafc91c972af04068c3` (the `core_hash` of the plain 156-byte module; it replaces the value `bfff8e0c...` of the first-draft 297-byte module), requester key id `ab70650468b2236b6b12b35d7a4e1905`, `approved_at` 1790000000, `expires_at` 1790003600.

| Item | Value |
| :--- | :--- |
| body (114 bytes after the 8-byte magic: version through `expires_at`) | `010096fcae777dedf63e06261b690052cec7fe299cd4fc32ee46594931a2c0535b509cffd9b0b605ebafc91c972af04068c3ab70650468b2236b6b12b35d7a4e1905fc51cd8e6218a1a38da47ed00230f0580816ed13ba3303ac5deb911548908025803bb16a000000009049b16a00000000` |
| signature (by `org`, over `vetra-dcvbf/v1/approval\0` followed by the body) | `fa7dee2c5545ff71107bcc130ab6d3a7085bdeab5f218c75860e3ab566bb254597e6c5db24710bf64804e24adb8f0a72b55cdd0f5e88041d068011e80284c60e` |
| complete file (186 bytes) | `56444150520d0a1a010096fcae777dedf63e06261b690052cec7fe299cd4fc32ee46594931a2c0535b509cffd9b0b605ebafc91c972af04068c3ab70650468b2236b6b12b35d7a4e1905fc51cd8e6218a1a38da47ed00230f0580816ed13ba3303ac5deb911548908025803bb16a000000009049b16a00000000fa7dee2c5545ff71107bcc130ab6d3a7085bdeab5f218c75860e3ab566bb254597e6c5db24710bf64804e24adb8f0a72b55cdd0f5e88041d068011e80284c60e` |
| SHA-256 of the file | `9903cbe860de82b3c496f9941b6458a7d01dc1b56521227b0075bf6260bf308e` |

Recomputed for the 156-byte module (OpenSSL 3.5.5): the Ed25519 signature was produced with `openssl pkeyutl -sign -rawin` from the `org` seed (RFC 8032 TEST 3, loaded as a PKCS#8 key with the 16-byte Ed25519 prefix `302e020100300506032b657004220420`) over the domain tag, a NUL and the 114-byte body, verified with `openssl pkeyutl -verify` under the `org` public key, and the file hash is `sha256sum` of the 186 bytes. The same procedure applied to the first-draft body (with `plain_core_hash` `bfff8e0c...`) reproduces the earlier signature `b949faf6...` and file hash `6065b943...` exactly, which checks the method. Ed25519 is deterministic, so no second signature can differ.

# 10. Negative Vectors

| # | Input | Expected | Computed |
| :-: | :--- | :--- | :-: |
| V1 | the holder VC with the last signature byte flipped | `ERR_VC_SIGNATURE_INVALID` | yes (A: rejected) |
| V2 | the holder VC with the last body byte flipped, original signature | `ERR_VC_SIGNATURE_INVALID` | yes (A: rejected) |
| V3 | the holder VC verified under the `root` key instead of `org` | `ERR_VC_SIGNATURE_INVALID` (or `ERR_VC_ISSUER_UNKNOWN` in chain building) | yes (A: rejected) |
| V4 | the holder signature verified over the body **without** the domain tag | `ERR_VC_SIGNATURE_INVALID` | yes (A: rejected) |
| V5 | validation at `t` = 1830297601 | `ERR_VC_EXPIRED` (holder and org) | logical |
| V6 | validation at `t` = 1767225599 with skew 0 | `ERR_VC_NOT_YET_VALID` | logical |
| V7 | after importing the `VRL` of Section 8 | `ERR_VC_REVOKED` | logical |
| V8 | purpose `seal-sign` for the holder VC | `ERR_VC_USAGE_DENIED` | logical |
| V9 | module name `other_mod` with the holder VC | `ERR_VC_SCOPE_MISMATCH` | logical |
| V10 | `recovery_authority` = `root` while the chain reaches `org` first | accepted: the authority may be any key **in the chain** (the anchor `root` is in the chain) | logical |
| V11 | `recovery_authority` = `holder_pub` | `ERR_VC_ISSUER_UNKNOWN` (cause authority) | logical |
| V12 | tier 3 (invalid) | refused at wrap creation | logical |
| V13 | a VC with `not_after` 0 | `ERR_VC_MALFORMED` | logical |
| V14 | CSR signed by another key than `subject_key` | `ERR_VC_CSR_INVALID` | logical |
| V15 | `VRL` with a lower `epoch` than the stored one | refused (rollback) | logical |

Rows marked "logical" have no byte vector; their expected results follow from the algorithm.

# 11. Verification Status

| Group | Implementation A | Implementation B | Implementation C |
| :--- | :-: | :-: | :-: |
| public keys, key ids from seeds | yes | yes | no |
| three certificate signatures | yes | yes (re-signed, equal) | yes (re-signed, equal) |
| `cert_id` hashes | yes | yes | no |
| CSR signature | yes | yes (verified) | yes (re-signed, equal) |
| `VRL` signature | yes | yes (verified) | yes (re-signed, equal) |
| approval signature (recomputed for the 156-byte module) | not rerun | not rerun | yes (signed and verified with OpenSSL; the method reproduces the first-draft value) |
| file assembly (headers, TLV, armor) | yes (built) | no | no |
| negative vectors V1 to V4 | yes | no | no |

Values with only "A" entries are design-level until a second implementation reproduces the **assembly** of the bytes.

# 12. Cross-Links

[`12-vc-binary-format-and-pem-armor.md`](12-vc-binary-format-and-pem-armor.md) · [`14-vc-chains-trust-stores-and-validation.md`](14-vc-chains-trust-stores-and-validation.md) · [`15-vc-issuance-enrollment-and-csr.md`](15-vc-issuance-enrollment-and-csr.md) · [`16-vc-revocation-rotation-and-expiry.md`](16-vc-revocation-rotation-and-expiry.md) · [`../dcvbf/16-test-vectors-and-worked-example.md`](../dcvbf/16-test-vectors-and-worked-example.md) · [`9-test-vectors-and-worked-example.md`](9-test-vectors-and-worked-example.md)
