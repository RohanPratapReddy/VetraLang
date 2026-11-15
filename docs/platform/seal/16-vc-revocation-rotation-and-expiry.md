# VC: REVOCATION, ROTATION AND EXPIRY

- **NOTE**: How a VC stops being accepted: the revocation list (`VRL`, the CRL-like list of [`4-keys-trust-and-distribution.md`](4-keys-trust-and-distribution.md) Section 8.1, now with bytes), short-lived VCs, an optional online check, rotation and expiry. The honest limit stays the seal's: revocation reaches only verifiers that consult it, and it never recalls ciphertext already delivered.
- **NOTE (status)**: DESIGN; a `VRL` was computed and signature-checked ([`20-vc-test-vectors-and-worked-example.md`](20-vc-test-vectors-and-worked-example.md)).

## Table of Contents

1. [Mechanisms](#1-mechanisms)
2. [The `VRL` Format](#2-the-vrl-format)
3. [Using a `VRL`](#3-using-a-vrl)
4. [Short-Lived VCs](#4-short-lived-vcs)
5. [Optional Online Check](#5-optional-online-check)
6. [What Revocation Can and Cannot Do](#6-what-revocation-can-and-cannot-do)
7. [Rotation](#7-rotation)
8. [Expiry](#8-expiry)
9. [Emergency Procedures](#9-emergency-procedures)
10. [Cross-Links](#10-cross-links)

---

# 1. Mechanisms

| Mechanism | Needs network | Strength | Cost |
| :--- | :-: | :--- | :--- |
| `VRL` (CRL-like signed list), cached | only to refresh | complete for what the verifier has seen | staleness window |
| short-lived VCs | no | revocation by not renewing | issuance load, clock dependence |
| `trust.yml` `revoked[]` | no | local, immediate | per-installation administration |
| online check (OCSP-like) | **yes**, optional | fresh | availability; **never required offline** (R10-DCV-08) |

# 2. The `VRL` Format

Same envelope style as the VC and the CSR; signed with the **existing** seal tag `vetra-seal/v1/revoke\0`.

| Offset | Size | Field | Rule |
| --: | --: | :--- | :--- |
| 0 | 8 | `magic` | `56 52 4C 49 53 54 0D 0A` (`VRLIST`, CR, LF) |
| 8 | 2 | `vrl_major` | `1` |
| 10 | 2 | `vrl_minor` | `0` |
| 12 | 4 | `body_len` | |
| 16 | `body_len` | `body` | canonical TLV (below) |
| 16 + `body_len` | 2 | `sig_alg` | `1` Ed25519 |
| +2 | 2 | `sig_len` | `64` |
| +4 | 64 | `signature` | Ed25519 over `"vetra-seal/v1/revoke\0" || body` by `issuer_key` of the body |

Body tags (ascending, unique, critical below `0x8000`):

| Tag | Field | Encoding | Rule |
| --: | :--- | :--- | :--- |
| `0001` | `epoch` | `u64` | monotone per issuer; a verifier never accepts a lower epoch than the highest it has seen (rollback protection) |
| `0002` | `issued_at` | `u64` | Unix seconds |
| `0003` | `next_update` | `u64` | when the next list is due; after it the list is **stale** |
| `0004` | `issuer_key` | 32 bytes | the key that signs the list: an organization CA or anchor the store trusts for revocation (scope `org-ca`); it revokes VCs it issued, and may be authorized by the store to revoke more (`organizations[].may_revoke`, proposal) |
| `0005` | `entries` | `u32` count, then entries | at most 65535 per list |

Entry (variable):

| Offset | Size | Field | Rule |
| --: | --: | :--- | :--- |
| 0 | 1 | `kind` | `1` serial, `2` key |
| 1 | 8 | `revoked_at` | `u64` Unix seconds, as stated by the issuer |
| 9 | 1 | `reason` | `0` unspecified, `1` key compromise, `2` superseded or rotated, `3` cessation of operation, `4` privilege withdrawn |
| 10 | 32 | `value` | `kind` 1: `issuer_key_id(16) \|\| serial(16)`; `kind` 2: a 32-byte public key (revokes every VC for that subject key and the key as a recipient or signer) |

Entries are sorted by `(kind, value)`; no duplicates. These are the fields named in [`4-keys-trust-and-distribution.md`](4-keys-trust-and-distribution.md) Section 8.1 (`revoked_at`, `reason`, monotone `epoch`).

Text armor label: `VETRA REVOCATION LIST`.

# 3. Using a `VRL`

| Step | Rule |
| :-: | :--- |
| acquisition | from `revocation-feed` anchors in `trust.yml` (`max_age`), from files shipped with a release, or handed over; installed with `vetra vc vrl import` |
| authentication | signature verifies under `issuer_key`; `issuer_key` is an anchor or a CA chained to one with the right to revoke; epoch not lower than stored |
| application | at validation step 9 ([`14-vc-chains-trust-stores-and-validation.md`](14-vc-chains-trust-stores-and-validation.md) Section 6): a certificate is revoked if an entry of kind 1 equals `(key_id(issuer_key of the cert), serial)` or an entry of kind 2 equals its `subject_key` (or `enc_key`) |
| time semantics | `revoked_at` is the issuer's statement; with `seal.revoke_mode: since` or `all` ([`4-keys-trust-and-distribution.md`](4-keys-trust-and-distribution.md) Section 8.2) objects without a notary time older than `revoked_at` are treated as suspect; for source recovery the rule is simple: **a revoked VC authorizes no new recovery** regardless of `revoked_at` |
| staleness | `strict` policy: now > `next_update` + grace (default 0) fails with `ERR_VC_REVOCATION_UNAVAILABLE`; `soft` (default) warns and records the age |
| offline hosts | use the cached list and report its age; recovery on an offline host under `strict` is refused |
| size | a `VRL` is small; delta lists are not defined in version 1 |

# 4. Short-Lived VCs

| Aspect | Rule |
| :--- | :--- |
| idea | validity of days instead of years so that non-renewal revokes |
| recommended for | `source-recovery` VCs, debugging service VCs ([`15-vc-issuance-enrollment-and-csr.md`](15-vc-issuance-enrollment-and-csr.md) Section 8: default 30 days for recovery) |
| renewal | a new VC (new serial, same or rotated key) through a CSR or an automated renewal by the issuer for a holder who still passes policy |
| clock | depends on the verifier clock ([`14-vc-chains-trust-stores-and-validation.md`](14-vc-chains-trust-stores-and-validation.md) Section 5) |
| limit | helps only tools that check validity; a modified tool ignores expiry; with direct wraps the key opens old ciphertext regardless |

# 5. Optional Online Check

An OCSP-like query ("is serial S of issuer I revoked at your time T?") may be offered by the issuer and signed with `vetra-seal/v1/revoke\0`-domain responses. It is **optional**: verification must succeed (or fail by the `strict`/`soft` policy) without it; it is never a condition for offline operation. Message formats are **PENDING CONVENTION (R10-DCV-08)**. For recovery under a service wrap the service performs this check itself ([`../dcvbf/7-recovery-encryption-and-key-wrapping.md`](../dcvbf/7-recovery-encryption-and-key-wrapping.md) Section 7).

# 6. What Revocation Can and Cannot Do

| Can | Cannot |
| :--- | :--- |
| make compliant verifiers refuse the VC for signing, trust and **new** recovery | reach hosts that never fetch the list |
| stop new wraps being created to the key (writers validate recipients) | recall ciphertext and wraps already delivered: a holder of the revoked key still opens old recovery wraps with a modified tool |
| mark the key as untrustworthy in audit | undo recoveries already performed |
| with `seal.revoke_mode` treat unnotarized artifacts of the key as suspect | prove when a compromise began |

Use service or share wraps where revocation must be effective at time of use ([`../dcvbf/10-recovery-authorization-rules.md`](../dcvbf/10-recovery-authorization-rules.md) Section 2).

# 7. Rotation

| Subject | Procedure |
| :--- | :--- |
| a leaf VC, same key | issue a new VC (new serial, new validity); revoke the old serial with reason `2` after the overlap |
| a leaf key | new key pair, new CSR, new VC; sign a succession statement with the old key if available (`vetra keys rotate --sign-with`); existing recovery wraps to the old key stay valid for the old key only: **re-wrap** modules that must stay recoverable by the new key (`vetra dcvbf rewrap`, needs a holder of the recovery key material, [`../dcvbf/13-cli-commands.md`](../dcvbf/13-cli-commands.md)) |
| an organization CA | new CA key certified by the parent (or the anchor); both CAs active during the overlap; relying parties add the new key to `organizations`; the old CA is retired with reason `2`; VCs issued by the old CA remain valid until their `not_after` unless revoked |
| the release root | new root key distributed with a runtime release signed by the old root (trust succession through the release process, [`../vre/7-installation-upgrade-and-distribution.md`](../vre/7-installation-upgrade-and-distribution.md)) |
| `recovery_authority` | a new authority key requires **re-emission or a manifest re-signing** (the tag `0017` field is signed); a module whose authority retired remains recoverable only by tools that accept the retired anchor explicitly |

# 8. Expiry

| Rule | Statement |
| :--- | :--- |
| every VC expires | `not_after` is non-zero ([`12-vc-binary-format-and-pem-armor.md`](12-vc-binary-format-and-pem-armor.md)) |
| no grace | an expired VC is refused (`ERR_VC_EXPIRED`), apart from the clock skew tolerance |
| effect on signatures | an old signature remains verifiable as of its notarized time; without a notary time the verifier validates as of now (expired fails) |
| effect on wraps | none cryptographically |
| warning | tools warn at `vc.expiry_warning` before expiry (default 14 days; 3 days for recovery VCs) |
| the chain | expiry of any certificate in the chain makes the leaf invalid at that time |

# 9. Emergency Procedures

| Event | Actions |
| :--- | :--- |
| leaf key compromise | revoke serial and key (`VRL` kind 1 and 2); publish; re-emit and re-wrap affected modules without the key; investigate audit entries since the earliest plausible time |
| CA key compromise | revoke the CA key (kind 2) in a `VRL` signed by its parent or the root; relying parties remove it from `organizations`; re-issue all subtree VCs under a new CA; modules wrapped to keys validated under the compromised CA are re-examined |
| root compromise | out-of-band announcement; new runtime release with a new root; no cryptographic recovery inside the old trust domain |
| lost recovery key | no recovery for modules wrapped only to it ([`../dcvbf/10-recovery-authorization-rules.md`](../dcvbf/10-recovery-authorization-rules.md) Section 5) |

# 10. Cross-Links

[`14-vc-chains-trust-stores-and-validation.md`](14-vc-chains-trust-stores-and-validation.md) · [`15-vc-issuance-enrollment-and-csr.md`](15-vc-issuance-enrollment-and-csr.md) · [`18-vc-recovery-authorization-workflow-and-audit-log.md`](18-vc-recovery-authorization-workflow-and-audit-log.md) · [`4-keys-trust-and-distribution.md`](4-keys-trust-and-distribution.md) · [`20-vc-test-vectors-and-worked-example.md`](20-vc-test-vectors-and-worked-example.md)
