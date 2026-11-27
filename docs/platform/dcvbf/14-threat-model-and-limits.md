# DCVBF: THREAT MODEL AND LIMITS

- **NOTE**: What the design defends, against whom, and what it **cannot** do. Stated plainly: this protects **source-level information**, not behaviour. Anyone holding a valid VC private key can recover; a leaked VC key defeats the protection for every module wrapped to it; running code can still be reverse engineered at machine level.
- **NOTE (status)**: DESIGN; no security review exists. DCVBF 2.0 on VBF 2.0: names live only in the recovery sections (keyed by uid), the recovery text is compressed with VLZ before encryption, and the encryption layer has no byte vectors yet ([`16-test-vectors-and-worked-example.md`](16-test-vectors-and-worked-example.md) Section 11); statements about that layer rest on the construction of the seal set, not on a built implementation.

## Table of Contents

1. [Assets](#1-assets)
2. [Adversaries](#2-adversaries)
3. [What the Design Defends](#3-what-the-design-defends)
4. [What Leaks by Design](#4-what-leaks-by-design)
5. [What Cannot Be Defended](#5-what-cannot-be-defended)
6. [Attack Table](#6-attack-table)
7. [Key Compromise Scenarios](#7-key-compromise-scenarios)
8. [Hardening Recommendations](#8-hardening-recommendations)
9. [Cross-Links](#9-cross-links)

---

# 1. Assets

| Asset | Where |
| :--- | :--- |
| source text, comments, structure, **every name** (plain VBF 2.0 holds none), literal spellings, layout, dead code | encrypted recovery sections (names in `RNAM` keyed by uid and in the text stream `RTX1`) |
| recovery key `K`, `K1` | only inside wraps; in memory of a recovering party |
| VC private keys | key stores of holders |
| the audit trail | seal audit log or local log |
| behaviour of the program | the core (not protected by DCVBF) |

# 2. Adversaries

| Adversary | Capability |
| :--- | :--- |
| A1 file holder | has the DCVBF module or container, no key |
| A2 recipient installation | can run the program (opens the container, lowers) but is not a recovery recipient |
| A3 holder of an expired or revoked VC with its key | the key still opens old wraps |
| A4 insider holding a valid VC key | authorized by design |
| A5 attacker who steals a VC private key | same as A4, unauthorized |
| A6 file writer (can modify the file, no keys) | can strip, delete wraps, corrupt |
| A7 reverse engineer of the running program | works on machine code and memory |

# 3. What the Design Defends

| Property | Against | How |
| :--- | :--- | :--- |
| confidentiality of source-level information | A1, A2 | AEAD under `K`; `K` only in wraps to VC keys; section key per section; key commitment |
| lowering without any key | n/a | recovery sections are never needed for lowering |
| authenticity binding of recovery data to the code | A6 | AAD binds `rec_id` and `core_hash`; `plain_core_hash` checked; extra hash signed when sealed |
| no silent downgrade | A6 | [`9-strip-recovery-and-downgrade-resistance.md`](9-strip-recovery-and-downgrade-resistance.md) |
| dual control | A4 alone | share wraps need `k` approver keys |
| detectable use | A4 with an honest tool | two-phase audit entries |
| plaintext tampering after decryption is detected | A6 | `pt_sha256`, recompilation check |

# 4. What Leaks by Design

| Leak | Why | Mitigation |
| :--- | :--- | :--- |
| that the module is recoverable, its fidelity level, the recovery authority key | `DCVM` is cleartext so tools and the seal can bind | none; in a sealed container this is inside the encrypted module for non-recipients |
| number, kinds and sizes of recovery sections | needed for structure checks | pad by choosing coarse `seg_size_log2`; size of comments and source correlates with `RTRV`/`RAST` length |
| plaintext hashes `pt_sha256` of each section | binding and verification | allows an attacker who **guesses** a whole section (for example a known library source) to confirm the guess; unguessable content is not affected; a salted variant is not defined (candidate for a later minor). The text streams are included: the `pt_sha256` of `RTX1` is a hash of the names, so a module whose names are a known set (a std module) can be recognized |
| the stored sizes of `RTX1`, `RTX2` and the structure sections | `DCVM` entries | the compressed length class of the names and of the text correlates with the amount of source text; the VLZ dictionary is **public** text (the construct spellings, the engine dunders and std names) and contains no secret, so priming with it adds no leak |
| tier 1 content | by design | a tier 1 holder reads all names, the file names (logical, remapped), the formatter identity and the source positions of the instructions, which is more than a stack trace shows; tier 2 (structure, comments, literals, layout) stays closed |
| recipient `key_id`s | wrap lookup | reveals which keys can recover; "hidden recipient" is out of scope as in the seal |
| `plain_core_hash` | check 18 | equals the hash of the plain module: links the DCVBF module to its plain projection |

# 5. What Cannot Be Defended

| Limit | Statement |
| :--- | :--- |
| anyone with a valid VC private key can recover | possession is the credential; cryptography does not know whether the holder is entitled |
| a leaked VC key defeats it | every module wrapped to that key (past and future wraps are readable by the thief; ciphertext already distributed cannot be recalled) |
| revocation and expiry are not cryptographic with direct wraps | an expired VC's key still opens old wraps; compliant tools refuse, a modified tool does not; use service or share wraps for time-of-use control |
| behaviour is not protected | lowering produces machine code from the plain core; A7 can analyze machine code, memory and I/O; the core is a CFG with **no name at all**: exports are uids, imports are module hashes, so the core already hides names from a reader without the tier 1 key ([`../vbf/21-security-considerations.md`](../vbf/21-security-considerations.md)) |
| CFG-level decompilation | anyone can lift the core to a high-level but name-less program; DCVBF adds nothing there and takes nothing away |
| side channels of the running program | outside scope |
| host compromise during recovery | recovered source exists in the recovering process memory; same limit as the seal's staging protections ([`../seal/8-hardening-and-key-stores.md`](../seal/8-hardening-and-key-stores.md)) |
| loss of all wrap keys | permanent loss; there is no backdoor |
| recovered source cannot be proven to be the *original* author's intent | the recompilation check proves it is a source for this code, not that it is the only one |
| formatter drift | level 1 and 2 depend on the formatter identity |
| compromise of the VC authority | it can issue VCs that new emissions will wrap to; it cannot open old wraps (it does not hold subject keys) |

# 6. Attack Table

| Attack | Result |
| :--- | :--- |
| A1 reads the file | sees core and `DCVM`; recovery sections are ciphertext |
| A1 brute-forces `K` | 256-bit key; infeasible |
| A1 guesses a section's plaintext | can confirm via `pt_sha256` (Section 4); cannot decrypt |
| A2 opens container, strips, resells as plain | allowed technically (the code is theirs to run); they never obtain source |
| A2 tries to re-wrap | needs `K` |
| A3 uses old key on old module | succeeds cryptographically; tools refuse by policy; audit shows it when used honestly |
| A5 steals a key | recovers; detection only by audit anomalies and key store protections |
| A6 deletes wraps | denial; no leak |
| A6 adds a junk wrap | ignored after AEAD failure |
| A6 swaps recovery sections between modules | AEAD AAD mismatch (`ERR_DCV_DECRYPT_FAILED`) |
| A6 edits `DCVM` | the extra hash changes (sealed: signature fails; unsealed: undetected except by AEAD/wrap info mismatch and check 18) |
| replay of an old valid DCVBF module | the seal's rollback protection applies (`release_counter`); DCVBF adds none |
| chosen-ciphertext against the recovery key | uniform failure; no partial plaintext |
| key-commitment attack (one ciphertext, two keys) | key commitment per tier |
| malicious source tree (crafted `RAST` after authentic decryption) | the plaintext is authentic only if the emitter was honest; the decompiler bounds all counts and never executes anything from the tree; printing is data-only |
| zip-bomb through inner compression | ratio cap 1024 (`raw_len / enc_len`), `raw_len` declared first and checked against the `DCVM` entry and `2^31 - 1`, matches beyond `raw_len` and distances beyond the history rejected; `ERR_DCV_RESOURCE_LIMIT` or `ERR_DCV_SOURCE_INVALID`, with `ERR_INTERP_BYTECODE_VERIFY` (`V1.13`) as the cause ([`../vbf/21-security-considerations.md`](../vbf/21-security-considerations.md) Section 4.2) |
| UVCF bulk pool / compressed wrapper abuse (`CNST`/`DATA`, `INOD`/`ELNK`, `RTX1`/`RTX2`) | UVCF `domain 26 subtype 3` (`N = 64`) and `compressed=1`/`encrypted=1`/`sealed=1` wrappers check `raw_length` and `K * N` against profile bounds before allocating (`ERR_VALUE_CONTAINER_LIMIT_EXCEEDED` / `ERR_DCV_RESOURCE_LIMIT`); ChaCha20-Poly1305 AAD covers header, `K`, key reference, and nonce |
| forged or cross-module `0x81`–`0x84` unified 64-bit words | `0x81` (`RTRV`/`RLIT`/`RSRC`/`RTX2`) and `0x84` (container signatures) remain inside AEAD-encrypted recovery segments bound to `rec_id` and `core_hash`; `0x82`/`0x83` package/import classifiers are verified against `RIMP` and `plain_core_hash` |
| VLZ stream cut by up to 5 bytes | the decoder reads zeros past the end and fails only beyond 5 virtual bytes, so such a cut is **not** detected by the decoder; it is detected by the AEAD tag (the ciphertext is cut too), by `pt_sha256` of the raw text and by the segment-count rule of the text layout (the segments must consume the text exactly) |
| wrong or substituted dictionary | dictionary 1 is frozen by its SHA-256; a different dictionary gives a distance beyond the history or text that fails `pt_sha256`; an unknown `dict_id` is `ERR_DCV_UNSUPPORTED_FEATURE` for decoding only, lowering is unaffected |
| uid-keyed tables that disagree with the core (an authentic but wrong `RNAM`, a shifted `core_uid_count`) | the uid space is rebuilt from the decoded core and `core_uid_count` is checked (`ERR_DCV_SOURCE_INVALID`); the recompilation check proves that the recovered tree is a source for this code and reproduces every uid, but it does **not** prove that a name belongs to the right value: names are an assertion of the emitter (level 0 promises no names) |
| a name made to mislead (a hostile emitter writes a harmless name for a dangerous function) | the recovered names are source-level labels, never identity: nothing in the platform binds a name to behaviour; a reviewer reads the structure and the core, and trust comes from the signer of the module |

# 7. Key Compromise Scenarios

| Compromised | Effect | Response |
| :--- | :--- | :--- |
| a VC subject key | thief can recover all modules wrapped to it | revoke the VC (stops compliant tools and new wraps); re-emit new releases without that recipient; old ciphertext stays readable by the thief |
| the VC authority key | can mint VCs; new emissions validating against it may wrap to attacker keys | revoke the authority in trust stores; re-issue under a new root; modules emitted in the interval must be re-emitted |
| the writer's trust store tampered | wraps to unauthorized keys | store integrity (signed digest of the store, [`../seal/4-keys-trust-and-distribution.md`](../seal/4-keys-trust-and-distribution.md) Section 4) |
| the seal installation key | opens the container layer, not the recovery layer (unless it is also the VC subject key, which the seal rule allows) | keep the VC subject key separate when this matters (separate-key profile, VC `enc_key`) |
| the audit log | an attacker may delete entries | hash chain and signed head ([`../seal/8-hardening-and-key-stores.md`](../seal/8-hardening-and-key-stores.md) Section 7) |

# 8. Hardening Recommendations

| # | Recommendation |
| :-: | :--- |
| 1 | store VC private keys in hardware (`Tpm2Context`, `Pkcs11Mechanism`), never exportable ([`../seal/17-vc-key-storage.md`](../seal/17-vc-key-storage.md)) |
| 2 | for high-value modules use share wraps (dual control) or a service wrap with online VC check |
| 3 | use short-lived VCs for recovery officers (days to weeks) and re-issue; expiry only helps with tools that check it, so combine with 2 |
| 4 | seal the DCVBF module so the recovery layer is behind both layers and the extra hash is signed |
| 5 | keep tier 1 wraps for debugging services separate from tier 2 |
| 6 | forward audit entries to a collector and alert on `recovery_requested` without `recovery_completed` |
| 7 | do not describe DCVBF as "unreadable without a certificate": it is "source-level information encrypted to certificate holders" |

# 9. Cross-Links

[`1-overview-and-goals.md`](1-overview-and-goals.md) · [`7-recovery-encryption-and-key-wrapping.md`](7-recovery-encryption-and-key-wrapping.md) · [`10-recovery-authorization-rules.md`](10-recovery-authorization-rules.md) · [`../seal/1-overview-goals-and-threat-model.md`](../seal/1-overview-goals-and-threat-model.md) · [`../vbf/21-security-considerations.md`](../vbf/21-security-considerations.md)
