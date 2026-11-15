# VC: ISSUANCE, ENROLLMENT AND THE CERTIFICATE REQUEST (CSR)

- **NOTE**: How a VC comes to exist: the request format (CSR) with proof of possession, who may issue which scopes (in particular `source-recovery`), the enrollment procedures, and the issuer's records. Encodings follow [`12-vc-binary-format-and-pem-armor.md`](12-vc-binary-format-and-pem-armor.md). Enrollment of installations and group members is the administrator action `vetra keys enroll` of [`4-keys-trust-and-distribution.md`](4-keys-trust-and-distribution.md) Section 6.4; this file defines the VC side of it.
- **NOTE (status)**: DESIGN; the CSR bytes of the worked example were computed and signature-checked ([`20-vc-test-vectors-and-worked-example.md`](20-vc-test-vectors-and-worked-example.md)).

## Table of Contents

1. [Roles](#1-roles)
2. [The CSR Format](#2-the-csr-format)
3. [Proof of Possession](#3-proof-of-possession)
4. [Who May Issue What](#4-who-may-issue-what)
5. [Issuance Procedure](#5-issuance-procedure)
6. [Enrollment Procedures](#6-enrollment-procedures)
7. [Issuer Records](#7-issuer-records)
8. [Policies and Defaults](#8-policies-and-defaults)
9. [Cross-Links](#9-cross-links)

---

# 1. Roles

| Role | Does |
| :--- | :--- |
| subject (requester) | generates the key pair in its key store, creates the CSR, receives and installs the VC |
| registration authority (human or process) | verifies identity and entitlement out of band; may be the same person as the issuer in small setups |
| issuer (organization CA) | validates the CSR and the request, signs the VC, records it |
| approver (optional) | second person approving issuance of sensitive scopes (four-eyes issuance, Section 4) |

# 2. The CSR Format

A CSR is a VC-shaped structure signed by the **subject's own key**: same layout idea as the VC with a different magic, so it cannot be mistaken for a certificate.

| Offset | Size | Field | Rule |
| --: | --: | :--- | :--- |
| 0 | 8 | `magic` | `56 43 53 52 0D 0A 1A 0A` (`VCSR`, CR, LF, Ctrl-Z, LF) |
| 8 | 2 | `csr_major` | `1` |
| 10 | 2 | `csr_minor` | `0` |
| 12 | 4 | `body_len` | |
| 16 | `body_len` | `body` | canonical TLV |
| 16 + `body_len` | 2 | `sig_alg` | `1` Ed25519 |
| +2 | 2 | `sig_len` | `64` |
| +4 | 64 | `signature` | Ed25519 by the **subject key** over `"vetra-vc/v1/csr\0" || body` |

Body tags (same numbers, encodings and rules as the VC body where a tag is shared; ascending, unique, critical below `0x8000`):

| Tag | Field | Required | Rule |
| --: | :--- | :-: | :--- |
| `0001` | `version` | yes | `u16` 1 |
| `0003` | `subject_key` | yes | the key to certify; must validate |
| `0004` | `subject_name` | yes | requested display name (the issuer may override) |
| `0009` | `scopes` | yes | requested scopes (the issuer may grant less, never more) |
| `000A` | `path_len` | with `org-ca` | requested |
| `000B` | `constraints` | no | requested constraints (including `enc_key` when the subject wants the separate-key profile) |
| `8002` | `contact` | no | ignorable |

The CSR carries **no** serial, issuer, validity or signature of an issuer: those are the issuer's decisions. The domain tag `vetra-vc/v1/csr\0` is new (no seal tag exists for requests) and shares nothing with `vetra-seal/v1/keycert\0`, so a CSR signature can never be replayed as a certificate signature or the reverse.

# 3. Proof of Possession

| Key | Proof |
| :--- | :--- |
| Ed25519 `subject_key` | the CSR signature itself (the subject signs its own request) |
| X25519 `enc_key` (separate-key profile) | the CSR signature proves only the Ed25519 key. For `enc_key` the issuer sends a **challenge wrap** (a random 32-byte value wrapped to `enc_key` with the recovery wrap construction of [`../dcvbf/7-recovery-encryption-and-key-wrapping.md`](../dcvbf/7-recovery-encryption-and-key-wrapping.md) Section 4) and requires the subject to return the value **signed with the Ed25519 key**; this shows that the holder of the signing key can open wraps made to `enc_key`. The exchange is a step of `vetra vc issue` and its byte form is **PENDING CONVENTION (R10-DCV-15)**; no CSR tag is reserved for it |

| Rule | Statement |
| :--- | :--- |
| why proof of possession matters | without it an attacker could request a VC for someone else's public key and then present it to claim that key's authority (the signature shows the **requester** holds the key) |
| replay | a CSR is bound to its own body; an issuer must reject a second CSR with the same `subject_key` and scopes while a valid VC exists unless renewal is intended |

# 4. Who May Issue What

| Scope to be granted | Issuer requirements |
| :--- | :--- |
| `seal-sign`, `seal-recipient`, `native`, `image` | issuer chain valid with `org-ca` holding that scope |
| `seal-debug`, `seal-export` | as above, plus policy `vc.issue.sensitive: approve` (second approver) |
| **`source-recovery`** | the issuer's VC holds `source-recovery` **and** `org-ca`; the issuance policy `vc.issue.recovery` is `approve` by default (**two persons**: the registration authority and a second approver, recorded); the subject's recovery constraints must not be empty (a `source-recovery` VC with no constraint at all is refused unless the issuer policy `vc.issue.recovery_unconstrained` is true); `recovery_max_tier` is explicit |
| `org-ca` | the issuer's `path_len` is at least 1 (or the issuer is an anchor allowed to delegate); `path_len` of the new CA is strictly smaller; `name_permit` set |

Additional rules: an issuer never issues scopes it does not hold; never outside its own validity; never a validity beyond its own `not_after`; never to a key already certified with the same serial; never for a key that fails public-key validation.

# 5. Issuance Procedure

| Step | Action |
| :-: | :--- |
| 1 | parse and verify the CSR (magic, canonical, signature by the subject key; `ERR_VC_CSR_INVALID`) |
| 2 | verify the requester identity and entitlement out of band; record who verified |
| 3 | decide scopes, constraints, `path_len` (narrowing of the request is allowed, widening is not) |
| 4 | for `source-recovery` or sensitive scopes: obtain the second approval (the approver's identity and time are recorded; the approval is a signed statement by the approver's VC with scope `org-ca` or the issuer's `recovery_approver` constraint) |
| 5 | choose `serial`: 16 random bytes from `OsCsprng`, checked unique in the issuer's ledger |
| 6 | choose validity: `not_before` now (or later), `not_after` per Section 8, inside the issuer's interval |
| 7 | fill `issuer_key`, `issuer_name`; encode the body canonically |
| 8 | sign with the issuer key (in its key store or HSM, [`17-vc-key-storage.md`](17-vc-key-storage.md)): `Ed25519(issuer_sk, "vetra-seal/v1/keycert\0" || body)` |
| 9 | validate the issued VC with the algorithm of [`14-vc-chains-trust-stores-and-validation.md`](14-vc-chains-trust-stores-and-validation.md) against the issuer's own store (a self-test) |
| 10 | append to the issuer ledger and the audit log; deliver the VC (file or armor) to the subject |

Failure of steps 1 to 8 yields `ERR_VC_CSR_INVALID`, `ERR_VC_ISSUANCE_DENIED`, `ERR_VC_APPROVAL_REQUIRED`, `ERR_VC_KEY_UNAVAILABLE`.

# 6. Enrollment Procedures

| Case | Procedure |
| :--- | :--- |
| developer or publisher | `vetra vc csr` on the developer machine (key from the key store), CSR to the organization, identity check by the RA, `vetra vc issue`, `vetra vc import` |
| installation key | at install the IK is generated ([`4-keys-trust-and-distribution.md`](4-keys-trust-and-distribution.md) Section 3); the administrator runs `vetra keys enroll` with the member's public bundle (a self-issued VC), which triggers issuance of a `seal-recipient` VC |
| group key | the administrator creates the group key pair, issues a `seal-recipient` VC with the `GROUP_KEY` purpose and distributes the secret by membership records ([`4-keys-trust-and-distribution.md`](4-keys-trust-and-distribution.md) Section 6.4) |
| recovery officer or auditor | CSR with `source-recovery` and the requested constraints; two-person issuance (Section 4); the key should be hardware-resident ([`17-vc-key-storage.md`](17-vc-key-storage.md)) |
| organization CA | generated offline; issued by the release root or another CA with sufficient `path_len`; the new CA key is added to relying parties' `organizations` |
| the author's own recovery VC | an organization may issue the author a `source-recovery` VC constrained to `recovery_publishers` = the author's signer `key_id`, so the DCVBF writer's "author recipient" has a VC to validate |
| first trust of a root | out-of-band fingerprint comparison, as for keys ([`4-keys-trust-and-distribution.md`](4-keys-trust-and-distribution.md) Section 5) |

# 7. Issuer Records

| Record | Content | Use |
| :--- | :--- | :--- |
| ledger | `(serial, subject_key, scopes, constraints digest, not_before, not_after, cert_id, RA identity, approver identity, issued_at)` | uniqueness of serials, revocation by serial, audit |
| revocation state | which serials were revoked, `VRL` epochs issued | [`16-vc-revocation-rotation-and-expiry.md`](16-vc-revocation-rotation-and-expiry.md) |
| audit | one entry per issuance and per refusal ([`18-vc-recovery-authorization-workflow-and-audit-log.md`](18-vc-recovery-authorization-workflow-and-audit-log.md) Section 6) | accountability |

The ledger contains no private keys and no CSR secrets; it is itself integrity-protected like the audit log (hash chain, signed head).

# 8. Policies and Defaults

| Policy key | Default | Meaning |
| :--- | :-: | :--- |
| `vc.default_validity.publisher` | 1 year | `seal-sign` VCs |
| `vc.default_validity.installation` | 2 years | `seal-recipient` VCs |
| `vc.default_validity.ca` | 5 years | `org-ca` VCs |
| `vc.default_validity.recovery` | 30 days | `source-recovery` VCs; short lifetime shrinks the window of a stolen key's **tool-visible** validity (it does not help against modified tools, [`../dcvbf/14-threat-model-and-limits.md`](../dcvbf/14-threat-model-and-limits.md)) |
| `vc.issue.recovery` | `approve` | two-person issuance of `source-recovery` |
| `vc.issue.sensitive` | `approve` | for `seal-debug`, `seal-export` |
| `vc.issue.recovery_unconstrained` | `false` | allow `source-recovery` with no constraint |
| `vc.require_enc_key` | `false` | require the separate-key profile for wrap recipients |
| `vc.clock_skew` | 300 s | validity tolerance |

Defaults are proposals (**R7-SEAL-04** policy mechanism).

# 9. Cross-Links

[`12-vc-binary-format-and-pem-armor.md`](12-vc-binary-format-and-pem-armor.md) · [`13-vc-scopes-constraints-and-extensions.md`](13-vc-scopes-constraints-and-extensions.md) · [`14-vc-chains-trust-stores-and-validation.md`](14-vc-chains-trust-stores-and-validation.md) · [`16-vc-revocation-rotation-and-expiry.md`](16-vc-revocation-rotation-and-expiry.md) · [`4-keys-trust-and-distribution.md`](4-keys-trust-and-distribution.md)
