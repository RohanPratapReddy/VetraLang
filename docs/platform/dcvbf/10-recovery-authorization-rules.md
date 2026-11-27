# DCVBF: RECOVERY AUTHORIZATION RULES

- **NOTE**: Who may back-convert a DCVBF module, and what is checked, enforced by what. The certificate format, chains, validation algorithm, issuance, revocation and the operational workflow (author, organization, escrowed auditor, dual control, audit log) are in the VC set of the seal folder: [`../seal/18-vc-recovery-authorization-workflow-and-audit-log.md`](../seal/18-vc-recovery-authorization-workflow-and-audit-log.md) is the normative workflow; this file states the DCVBF-side rules and links, and does not duplicate it.
- **NOTE (status)**: DESIGN. The rules of DCVBF 1 carry over unchanged, except for the tier wording where the text streams are named (Section 3) and the matching of the module-path constraint (Section 4), which lost its clear source when plain VBF dropped all names.

## Table of Contents

1. [The Rule in One Statement](#1-the-rule-in-one-statement)
2. [What Is Checked and by What](#2-what-is-checked-and-by-what)
3. [Tiers and Scopes](#3-tiers-and-scopes)
4. [Matching a VC to a Module](#4-matching-a-vc-to-a-module)
5. [Who May Recover](#5-who-may-recover)
6. [Sealed Payloads](#6-sealed-payloads)
7. [Cross-Links](#7-cross-links)

---

# 1. The Rule in One Statement

Back-conversion of a DCVBF module is **permitted** exactly when (a) a wrap record opens with a private key the requester controls, **and** (b) the requester presents a VC chain that validates, whose leaf has scope `source-recovery` and whose `subject_key` is the key that opened the wrap, whose constraints match this module, which chains to the module's `recovery_authority`, and which is not revoked at the time of use, **and** (c) the dual-control and audit requirements of the VC constraints are met. Lowering is never subject to this rule.

# 2. What Is Checked and by What

| Requirement | Enforced by cryptography | Enforced by a compliant tool or service |
| :--- | :-: | :-: |
| the requester holds a private key matching a wrap | **yes** (AEAD) | |
| the key is the VC `subject_key` | no | yes (decompiler compares the unwrapping key id with the VC) |
| VC chain valid, in validity, scope present | no | yes ([`../seal/14-vc-chains-trust-stores-and-validation.md`](../seal/14-vc-chains-trust-stores-and-validation.md)) |
| not revoked | no | yes (strict or soft policy) |
| constraints match the module | no | yes (Section 4) |
| `recovery_authority` | no | yes (chain must reach it) |
| tier limit | **partly**: a tier 1 holder was given only `K1` | yes for the rest |
| dual control (k approvals) | **yes** with share wraps: fewer than `k` keys cannot reconstruct | yes for approver VC checks |
| time-of-use enforcement after emission | **yes only** with service wraps | yes |
| audit entry | no | yes (written before release) |

Honest reading: with **direct wraps** a holder of the private key can decrypt with a modified tool that skips every tool-enforced row. The tool-enforced rows protect against honest and accidental misuse and make authorized use auditable; the **emission-time VC validation** (writer step 9) ensures that only keys with a valid authorization are wrapped at all. Where time-of-use enforcement is required, use service wraps or share wraps ([`7-recovery-encryption-and-key-wrapping.md`](7-recovery-encryption-and-key-wrapping.md) Section 7).

# 3. Tiers and Scopes

| Holder | Wrap | Gets | Typical VC |
| :--- | :--- | :--- | :--- |
| debugger or crash symbolization service | tier 1 | the name table and its names (`RNAM`, `RTX1`), source map, file table, plus `RLNK(64)`, `RALT(65)`, `RDER(66)` (`adv-math-calc` / `SEMH` links) | `source-recovery` with `recovery_max_tier` 1 |
| author, organization recovery officer, escrowed auditor | tier 2 | everything (adds `RTX2`, `0x81`–`0x84` recovery payloads, UVCF `Domain 26` subtype `3` bulk arrays: comment, literal, AST and layout texts) | `source-recovery` with `recovery_max_tier` 2 |
| approver in dual control | tier 2 share | a share only | `source-recovery` with the `recovery_approver` constraint |

# 4. Matching a VC to a Module

The constraints of the VC ([`../seal/13-vc-scopes-constraints-and-extensions.md`](../seal/13-vc-scopes-constraints-and-extensions.md)) are matched against facts the decompiler can read without decrypting:

| Constraint | Module fact |
| :--- | :--- |
| `recovery_modules` | **no module name exists in the clear module any more**: VBF v2 `META` carries no name and there is no name pool, so the version 1 source (the module name path from `META` with segments from `NAMS`) is gone. The module path is therefore compared against a name the **seal manifest** records for the payload, when the manifest carries one; an unsealed module has no clear module name and a VC with this constraint then does not match, unless the tool opens tier 1 first and compares the module path segments of the name table (the check then runs after a tier 1 unwrap, which weakens its role as a gate). The constraint is kept unchanged in the VC set; how it is matched is **PENDING CONVENTION (R14-DCV2-10)**, an id proposed in this revision that is not yet in the format contract's register |
| `recovery_publishers` | `key_id` of the signer of the sealed container (seal manifest), or of the publisher recorded by the tool; unsealed modules have none and then a VC with this constraint does not match |
| `recovery_hashes` | `plain_core_hash` from `DCVM` (or the DCVBF `core_hash`); both are v2 core hashes and include the import closure, so a rebuilt dependency changes the hash a VC was issued for |
| `recovery_max_tier` | the tier of the wrap being opened |
| `product_prefixes` | the seal manifest `product_id` when sealed |

An absent constraint means "no restriction" for that dimension; a constraint present with an empty list matches nothing.

# 5. Who May Recover

| Party | How authorized | Notes |
| :--- | :--- | :--- |
| the author | the writer wraps `K` to the author's own VC key at emission (always recommended; same rule as the seal's "author is always a recipient") | lost author key and no other wrap: permanently unrecoverable |
| the organization | a wrap to an organization recovery officer or group key whose VC has `source-recovery` | rotating the group key does not revoke earlier wraps (the honest limit of key distribution) |
| an escrowed auditor | a wrap to an offline escrow key whose VC is issued under the organization with `recovery_approver` or a tier 2 scope | the auditor's use is audited like any other |
| two or more people (dual control) | share wraps with `threshold` k of n approvers | cryptographic; the decompiler needs `k` cooperating key holders |
| a service | service wrap | the service decides per request |

# 6. Sealed Payloads

For `payload_kind` 3 the seal agent additionally requires the conditions of [`../seal/6-verification-pipeline-and-error-codes.md`](../seal/6-verification-pipeline-and-error-codes.md) Section 7.5 (V1 to V8, `seal.allow_source_recovery` true, subject key is the installation or a group key it holds); this file's rules are the DCVBF-side counterpart and both must hold. Recovery wraps are container-level records in that case ([`11-relation-to-sealing.md`](11-relation-to-sealing.md) Section 4).

# 7. Cross-Links

- **Unified 64-bit (8-byte) & UVCF alignment**: Recovery authorization covers `RLNK(64)`/`RALT(65)`/`RDER(66)` and `0x81`–`0x84` 64-bit (8-byte) operational words (`[MSB Classifier:8 | Header:24 | Payload/IDs:32]`), wrapped in `UVCF` `Domain 26` subtype `3` (`N = 64`) encrypted/sealed segments ([`../../conventions/unified-value-container-format.md`](../../conventions/unified-value-container-format.md)).

[`8-emission-and-back-conversion-procedures.md`](8-emission-and-back-conversion-procedures.md) · [`11-relation-to-sealing.md`](11-relation-to-sealing.md) · [`../seal/11-vc-overview-and-relation-to-x509.md`](../seal/11-vc-overview-and-relation-to-x509.md) · [`../seal/4-keys-trust-and-distribution.md`](../seal/4-keys-trust-and-distribution.md)
