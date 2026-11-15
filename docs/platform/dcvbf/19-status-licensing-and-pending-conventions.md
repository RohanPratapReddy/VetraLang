# DCVBF: IMPLEMENTATION STATUS, LICENSING NOTE, PENDING CONVENTIONS AND INTEGRATION LIST

- **NOTE**: Everything in the DCVBF set and in the VC files ([`../seal/11-vc-overview-and-relation-to-x509.md`](../seal/11-vc-overview-and-relation-to-x509.md) to [`../seal/22-vc-cli-commands.md`](../seal/22-vc-cli-commands.md)) is **design**: nothing is implemented. The only evidence outside the documents is the set of verified byte vectors ([`16-test-vectors-and-worked-example.md`](16-test-vectors-and-worked-example.md)) produced by private scripts.
- **NOTE (rules)**: undefined conventions carry ids `R10-DCV-nn`; the list below is the **single master list** for DCVBF and VC; the VC subset is repeated in [`../seal/21-vc-conformance-and-pending.md`](../seal/21-vc-conformance-and-pending.md).

## Table of Contents

1. [Implementation Status](#1-implementation-status)
2. [Pending Conventions](#2-pending-conventions)
3. [Conflicts and Alignments With Other Sets](#3-conflicts-and-alignments-with-other-sets)
4. [Licensing Note (Not Legal Advice)](#4-licensing-note-not-legal-advice)
5. [Integration List for Other Sets](#5-integration-list-for-other-sets)
6. [Cross-Links](#6-cross-links)

---

# 1. Implementation Status

| Component | Status |
| :--- | :--- |
| DCVBF writer (`vetra dcvbf emit`, `vetrac emit-dcvbf`) | design; needs the front end to retain the source tree, trivia, literal tokens, import statements, removed items and the source map |
| DCVBF-aware reader and lowering | design; trivial extension of the VBF reader (ignore kinds 48 to 63) |
| decompiler, printer | design; needs the formatter identity (R10-DCV-02) |
| strip tool | design |
| VC tooling | design ([`../seal/22-vc-cli-commands.md`](../seal/22-vc-cli-commands.md)) |
| release service (service wraps) | not designed beyond the interface (R10-DCV-05) |
| std crypto primitives used | exist as std API names in the std crypto documents (documentation level); the Vetra code of the crypto library is a separate matter |
| test vectors | computed and verified (see the verification table of the vectors file) |

# 2. Pending Conventions

| Id | Subject | Raised in | Proposal summary |
| :--- | :--- | :--- | :--- |
| R10-DCV-01 | source tree node-kind registry, attribute tags, import `form` codes, `ast_schema` ids | [`6-recovery-payload-sections.md`](6-recovery-payload-sections.md) | owned by the compiler front end; framing is fixed here; `0x7F` is reserved for test schemas |
| R10-DCV-02 | canonical formatter identity (`fmt_ident`) and frozen output rules; relation to `vetra fmt` | [`4-round-trip-fidelity-levels.md`](4-round-trip-fidelity-levels.md) | a version string plus a conformance suite for `vetra fmt`; until then no level 1 or 2 claim outside tests |
| R10-DCV-03 | `temp_origin` codes of compiler temporaries in `RNAM` kind 6 | [`6-recovery-payload-sections.md`](6-recovery-payload-sections.md) | registry owned by the front end |
| R10-DCV-04 | share wraps: share encoding, parameters of `ShamirSecretShare`, the approval file of `vetra dcvbf approve`, test vectors | [`7-recovery-encryption-and-key-wrapping.md`](7-recovery-encryption-and-key-wrapping.md) | use the std `ShamirSecretShare`; fix the byte form with the first implementation |
| R10-DCV-05 | service wraps: protocol of an online release service (request, VC presentation, approvals, audit, response) | [`7-recovery-encryption-and-key-wrapping.md`](7-recovery-encryption-and-key-wrapping.md), [`../seal/18-vc-recovery-authorization-workflow-and-audit-log.md`](../seal/18-vc-recovery-authorization-workflow-and-audit-log.md) | interface only in version 1 |
| R10-DCV-06 | carrying intermediate macro and template expansion trees for debugging | [`6-recovery-payload-sections.md`](6-recovery-payload-sections.md) | not in version 1 |
| R10-DCV-07 | file extensions and media types (`.dcvbf`, `.vc`, `.vcsr`, `.vrl`), PEM labels | [`13-cli-commands.md`](13-cli-commands.md), [`../seal/12-vc-binary-format-and-pem-armor.md`](../seal/12-vc-binary-format-and-pem-armor.md) | as proposed in those files |
| R10-DCV-08 | optional online revocation query (OCSP-like) | [`../seal/16-vc-revocation-rotation-and-expiry.md`](../seal/16-vc-revocation-rotation-and-expiry.md) | optional, never required offline |
| R10-DCV-09 | trusted time for VC validity (notary countersignature), extends R7-SEAL-16 | [`../seal/14-vc-chains-trust-stores-and-validation.md`](../seal/14-vc-chains-trust-stores-and-validation.md) | reuse the seal notary role |
| R10-DCV-10 | transparency log for VC issuance and recovery audit anchoring, extends R7-SEAL-19 | [`../seal/18-vc-recovery-authorization-workflow-and-audit-log.md`](../seal/18-vc-recovery-authorization-workflow-and-audit-log.md) | optional |
| R10-DCV-11 | hardware token profiles for VC subject keys (PKCS#11 attributes, TPM policies) | [`../seal/17-vc-key-storage.md`](../seal/17-vc-key-storage.md) | with the seal hardening file |
| R10-DCV-12 | registration of `VcError` `E7660..E7679` and `DcvbfError` `E7680..E7699` in the registry tables | [`12-dcvbf-error-enum.md`](12-dcvbf-error-enum.md), [`../seal/19-vc-error-enum.md`](../seal/19-vc-error-enum.md) | bands declared; tables to be regenerated (as for R7-SEAL-05) |
| R10-DCV-13 | CLI transcription of `vetra dcvbf ...` and `vetra vc ...` into the CLI documentation | [`13-cli-commands.md`](13-cli-commands.md), [`../seal/22-vc-cli-commands.md`](../seal/22-vc-cli-commands.md) | CLI owner |
| R10-DCV-14 | salted or keyed plaintext hashes in `DCVM` to avoid confirming guessed section contents | [`14-threat-model-and-limits.md`](14-threat-model-and-limits.md) | candidate for a later minor |
| R10-DCV-15 | byte form of the `enc_key` possession challenge exchange of `vetra vc issue` | [`../seal/15-vc-issuance-enrollment-and-csr.md`](../seal/15-vc-issuance-enrollment-and-csr.md) | challenge wrap plus signed response; no CSR tag |

# 3. Conflicts and Alignments With Other Sets

| # | Set | Item | Resolution in this set |
| :-: | :--- | :--- | :--- |
| 1 | seal 3 Section 4.4 | tag `0017` field `dcvbf_extra_hash` "consistent with `vbf_full_hash`" | consistent in **sealed form** (`DCVW` empty, wraps in container records); an unsealed module's `full_hash` changes on rewrap ([`2-relation-to-vbf-and-extension-mechanism.md`](2-relation-to-vbf-and-extension-mechanism.md) Section 4) |
| 2 | seal 3 Section 4.4 | field at offset 6 "dcvbf_required_features" | defined as the module header `required_features` word including bit 12; the `DCVM` word is named `recovery_features` to avoid confusion |
| 3 | seal 3 Section 6 and 4.4 | recovery wraps outside the signed bytes | needs one new container record table (128-byte record, [`11-relation-to-sealing.md`](11-relation-to-sealing.md) Section 4 and 8) |
| 4 | seal 4 Section 5.1 | VC fields and scope names | kept identical; bytes now defined in [`../seal/12-vc-binary-format-and-pem-armor.md`](../seal/12-vc-binary-format-and-pem-armor.md); `code_recovery`, `code_signing`, `seal_recipient` of the owner's wording are the scopes `source-recovery`, `seal-sign`, `seal-recipient` |
| 5 | seal 4 Section 8.1 | `VRL` | byte layout defined in [`../seal/16-vc-revocation-rotation-and-expiry.md`](../seal/16-vc-revocation-rotation-and-expiry.md) with the existing tag `vetra-seal/v1/revoke\0` |
| 6 | vbf 2 Section 10, vbf 3 | bit 12 `DCV`, kinds 48 to 63, folder links `../dcvbf/` | used exactly; the folder index is [`1-overview-and-goals.md`](1-overview-and-goals.md) |
| 7 | vbf 13 | check list ends at 17 | one added check 18 `recovery` ([`2-relation-to-vbf-and-extension-mechanism.md`](2-relation-to-vbf-and-extension-mechanism.md) Section 6) |
| 8 | vbf 19 | `vbf strip` | must refuse modules with bit 12; `vbf lower` and `vbf verify` must accept DCVBF modules |
| 9 | seal 2 Section 8.1 | domain tags `vetra-seal/v1/` | reused for VC signatures and revocation; DCVBF-only tags use `vetra-dcvbf/v1/` |
| 10 | `trust.yml` v2 | organizations, signers, revoked | VC roots and organization CAs are `organizations` entries; no new file |

# 4. Licensing Note (Not Legal Advice)

This is not legal advice. Technical statements only:

| Topic | Note |
| :--- | :--- |
| what the VC records | an authorization decision of an issuer for a key and a set of constraints; it is not a licence grant and has no legal effect by itself |
| source escrow | a DCVBF module with an escrowed auditor wrap is a technical mechanism commonly used to implement source escrow agreements; whether it satisfies a given agreement or regulation is a legal question |
| recovery by a licensee | a recipient who obtains a wrap holds the means to recover source; the terms under which they may do so are contractual, not enforced by cryptography |
| open source or copyleft code in the module | recovery sections contain the source of everything compiled in; distribution obligations of the licences of that code apply to the **source** they contain even if encrypted; consult counsel |
| personal data | comments and names in source may contain personal data; the audit log records key ids and peer identity; the log may be personal data by policy ([`../seal/8-hardening-and-key-stores.md`](../seal/8-hardening-and-key-stores.md) Section 7) |
| export controls | cryptography in the recovery layer is the same suite as the seal; export rules for the seal apply |

# 5. Integration List for Other Sets

| Set | What must reflect DCVBF |
| :--- | :--- |
| VBF (`docs/platform/vbf/`, finished) | repoint the folder links `../dcvbf/` (vbf 2 Sections 6 and 10, vbf 10) to [`1-overview-and-goals.md`](1-overview-and-goals.md); list verifier check 18 `recovery` in vbf 13; `vbf strip` must refuse bit 12; `vbf lower` and `vbf verify` must accept DCVBF; vbf 3 Section 5 may link kinds 48 to 57 to [`2-relation-to-vbf-and-extension-mechanism.md`](2-relation-to-vbf-and-extension-mechanism.md); vbf 23 pending list may cite R10-DCV ids |
| seal (`docs/platform/seal/`) | VC files 11 to 22 are new; seal 4 Section 5.1 points to them as normative (R7-SEAL-10 resolved for VC, VRL and CSR; the `.vkey` bundle becomes a VC); seal 3: recovery-wrap record table, tag `0017` clarification, header bit; seal 5: `rewrap --recovery`; seal 6: the new `VcError` and `DcvbfError` as causes of `ERR_SEAL_GRANT_REQUIRED`; seal 10: pending list |
| CLI (`docs/cli`) | transcribe [`13-cli-commands.md`](13-cli-commands.md) and [`../seal/22-vc-cli-commands.md`](../seal/22-vc-cli-commands.md) (R10-DCV-13) |
| VDK (`docs/platform/vdk/`) | add `vetra dcvbf` and `vetra vc` to the tool list; the compiler front end must retain the source tree, trivia, literal tokens, import statements, removed items and the source map when emission is requested; `vetra fmt` needs a formatter identity (R10-DCV-02) |
| VRE | lowering accepts bit 12; trust store gains no new file; policy keys `dcvbf.*` |
| registry (conventions) | register `E7660..E7679`, `E7680..E7699` in the CRYPTO_LIBS table (R10-DCV-12) |
| index and overview | `dcvbf/` section added to [`../0-index.md`](../0-index.md) and [`../1-platform-overview-and-layering.md`](../1-platform-overview-and-layering.md) |

# 6. Cross-Links

[`1-overview-and-goals.md`](1-overview-and-goals.md) · [`16-test-vectors-and-worked-example.md`](16-test-vectors-and-worked-example.md) · [`../seal/21-vc-conformance-and-pending.md`](../seal/21-vc-conformance-and-pending.md) · [`../seal/10-conformance-failure-modes-and-pending.md`](../seal/10-conformance-failure-modes-and-pending.md) · [`../vbf/23-implementation-status-and-pending-conventions.md`](../vbf/23-implementation-status-and-pending-conventions.md)
