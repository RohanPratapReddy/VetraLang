# DCVBF: IMPLEMENTATION STATUS, LICENSING NOTE, PENDING CONVENTIONS AND INTEGRATION LIST

- **NOTE**: Everything in the DCVBF set and in the VC files ([`../seal/11-vc-overview-and-relation-to-x509.md`](../seal/11-vc-overview-and-relation-to-x509.md) to [`../seal/22-vc-cli-commands.md`](../seal/22-vc-cli-commands.md)) is **design**: nothing is implemented under `vetra/`. The evidence outside the documents is the artifact set of the **prototype toolchain** `tools_v2` (results file `.dmp/.oth/round4/v2/results.md`): the recovery plaintext layer of the real modules `demo_sum` and `convert.vtra` ([`16-test-vectors-and-worked-example.md`](16-test-vectors-and-worked-example.md)); the encryption layer is not built.
- **NOTE (rules)**: undefined conventions carry ids `R14-DCV2-nn` (version 2) or `R10-DCV-nn` (the surviving ids of the first draft); the lists below are the **single master list** for DCVBF and VC; the VC subset is repeated in [`../seal/21-vc-conformance-and-pending.md`](../seal/21-vc-conformance-and-pending.md). Ids are ASSIGNED; this file uses no other word for it.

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
| prototype toolchain `tools_v2` (host-side, outside the repository) | builds the recovery sections `RSRC`, `RMAP`, `RNAM`, `RTRV`, `RLIT`, `RAST`, `RIMP`, `RTX1`, `RTX2` for `demo_sum` and all of `convert.vtra`, in the clear; checks strip equality, canonical text, the layout script and nine negative cases; no `DCVM`, `DCVW`, wraps or encryption; no `RRES` |
| test vectors | the plaintext layer: real prototype artifacts, byte by byte; the encryption layer: no vectors (the values of the first draft are withdrawn with the old core) |

# 2. Pending Conventions

## 2.1 Version 2 Ids (`R14-DCV2-nn`)

Each id has a default that is applied until the owner decides. The prototype of the real modules answered or narrowed several of them; the **prototype's choices are the defaults**, and **the owner must state the final rule** wherever the table says so.

| Id | Subject | Default applied and the prototype's answer |
| :--- | :--- | :--- |
| R14-DCV2-01 | node-kind registry: the schema is the 16-bit codes of the owner's tables (Parts I to III); attribute value types final for 2.0 | as [`6-recovery-payload-sections.md`](6-recovery-payload-sections.md); the prototype ran with `ast_schema 0x7F` (test schema) and found three missing codes: compound assignment, the `imp_ref` attribute tag, the one-line block flag (see R14-DCV2-11) |
| R14-DCV2-02 | freezing dictionary 1: tag the std snapshot, publish `dict1.bin` with its SHA-256, confirm the generator under another awk | **answered in part**: on the std snapshot of the first run the generator gave 8780 bytes and SHA-256 `86fd2e4dd26ef3594722322aa7974fae0e948e66ed0b87e49feccc6711951ab0` under GNU awk 5.3.2 **and** mawk 1.3.4, byte-identical; a later run on the live tree (other work had added and changed `vetra/std` sources) gave a different dictionary (8928 bytes, `566e01c0402cf97f7aeaf43b410339b26e7d91172eeaa87cb61b9f5bafe5a26a`, under both awks). The frozen file `dict1.bin` has the specified hash. **Still to decide:** the tag of the std snapshot; until then the frozen file is the dictionary |
| R14-DCV2-03 | one stream or two (tier boundary); the owner may drop tier 1 for text | two streams with `dict_id 2`; measured price of the boundary on `convert.vtra`: 1473 bytes against 1448 for one stream with dictionary 1 (**1.7 percent**, 25 bytes) |
| R14-DCV2-04 | `fmt_ident` text and `temp_origin` registry (maps R10-DCV-02, R10-DCV-03) | **CLOSED 2026-12-01.** `fmt_ident` is `vfmt::0:0:0`, the identity of the rules of [`../vdk/21-vetra-fmt-formatter-specification.md`](../vdk/21-vetra-fmt-formatter-specification.md); the `temp_origin` registry is in [`6-recovery-payload-sections.md`](6-recovery-payload-sections.md) Section 4. Open consequences that are not part of this convention: the formatter is not built, so no module claims a level above `semantic` yet; the recovery layout script must learn inserted tokens and reordered import runs before `vfmt::0:0:0` can be the tool line of a recovered module |
| R14-DCV2-05 | NUL inside a source file: refused at emission | refused (`ERR_DCV_SOURCE_INVALID`) |
| R14-DCV2-06 | `RAST` size: a frequency-ordered construct code table | not applied; measured: `RAST` is 6.4 bytes per node raw, 2902 of the 9238 bytes of `convert.vtra` are `u16` kinds and counts |
| R14-DCV2-07 | `RIMP` and `RAST` texts of generic and macro expansions (maps R10-DCV-06) | not in 2.0 |
| R14-DCV2-08 | measured size of `RAST` and `RMAP` for `convert.vtra` | **answered by the prototype**: `RAST` 9238 B raw and 1600 B with inner VLZ (1451 nodes); `RMAP` 1475 B and 1033 B (188 rows; one row per instruction would be 399 rows, 3010 B and 1452 B); `RNAM` 151 B and 67 B; `RTRV` 118 B and 56 B; `RLIT` 33 B and 15 B; `RSRC` 74 B and 51 B; `RIMP` 4 B (VLZ would be 7); `RTX1` 308 B; `RTX2` 1165 B; **total 12,566 B raw and 4299 B stored** (the results file prints 5751, which adds the per-instruction `RMAP` variant of 1452 B a second time; [`16-test-vectors-and-worked-example.md`](16-test-vectors-and-worked-example.md) Section 7) |
| R14-DCV2-09 | `ast_schema` id registry beyond 1 and `0x7F` | none |
| R14-DCV2-10 | how the VC constraint `recovery_modules` is matched now that `META` carries no module name | the seal manifest name, or a tier 1 unwrap and the module path segment of `RNAM`; see [`10-recovery-authorization-rules.md`](10-recovery-authorization-rules.md) Section 4 |
| R14-DCV2-11 | **the rules the prototype had to choose** (errata ERR-9 to ERR-11): (a) which core value uid names a source variable that is lowered to several SSA values; (b) the source-only roles of nominal names of merged structs, folded constants and the module path segment; (c) the registry codes for compound assignment, the `imp_ref` attribute tag and the one-line block flag; (d) the meaning of an `RMAP` row | **default applied (the prototype's choice):** (a) the lowest numbered live core value that carries the variable, a variable whose value was removed as dead code gets a source-only uid of role 2; (b) role 5 for merged struct names (`CStrtol` and `CStrtoul` share one `TYPS` entry), role 1 for constants declared in the file, role 7 for constants declared in an import, role 8 for the module path segment; (c) an assignment node `0x8508` whose operator attribute holds the code of the arithmetic operator, the proposed attribute codes `0x8B11` (`imp_ref`) and `0x8B10` (one-line block) written through the `0xFF` escape, `ast_schema 0x7F`; (d) a row is written where the origin statement changes and applies until the next row. **The owner must state the final rule for each of (a) to (d).** Without the one-line block flag `convert.vtra` would need the layout script for level 1 (10 blocks) |

## 2.2 Surviving First-Draft Ids (`R10-DCV-nn`)

| Id | Subject | Raised in | Proposal summary |
| :--- | :--- | :--- | :--- |
| R10-DCV-01 | source tree node-kind registry, attribute tags, import `form` codes, `ast_schema` ids | [`6-recovery-payload-sections.md`](6-recovery-payload-sections.md) | owned by the compiler front end; framing is fixed here; `0x7F` is reserved for test schemas |
| R10-DCV-02 | canonical formatter identity (`fmt_ident`) and frozen output rules; relation to `vetra fmt` | [`4-round-trip-fidelity-levels.md`](4-round-trip-fidelity-levels.md) | a version string plus a conformance suite for `vetra fmt`; until then no level 1 or 2 claim outside tests |
| R10-DCV-03 | `temp_origin` codes of compiler temporaries in `RNAM` kind 6 | [`6-recovery-payload-sections.md`](6-recovery-payload-sections.md) | **decided 2026-12-01**: the registry of the reference front end is in Section 4 of that file (7 codes, add-only) |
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
| 11 | `operational-bytecodes-v14.xlsx` (`Header Classifier` & `VBF & DCVBF Spec` Tables 1 & 4–12) | Unified 64-Bit (8-Byte) Word Framing `[Byte 7 MSB Classifier:8 \| Bytes 6..4 Header:24 \| Bytes 3..0 Payload/IDs:32]` | aligned across bands: `0x00` 56-bit Error Band (`[0x00:8 \| ns:24 \| local:32]`), `0x01` Signals/Syscalls/`SIGTERM`/IRQs, `0x02` `$vmem` Control, `0x03` Dunders & Kernels, `0x04` Translational Engine, `0x05–0x1F` Reserved (`27`), `0x20–0x24` 5 System Domains, `0x25–0x7F` Free Sys (`91`), `0x80` User Custom IRQs (`R3<->R3` + `0x01` chaining), `0x81` DCVBF Comments/Docstrings/Trivia (`RTRV`/`RLIT`/`RSRC`/`RTX2`), `0x82` Dynamic Packages, `0x83` Dynamic Imports, `0x84` Dynamic Modules & Containers, `0x85–0xFF` Dynamic Workspace/3rd-Party/FFI/JIT |
| 12 | UVCF ([`../../conventions/unified-value-container-format.md`](../../conventions/unified-value-container-format.md)) | bulk pool & wrapper storage for VBF/DCVBF | Domain 26 subtype `3` (`unified 64-bit VBF/DCVBF word 64`, `N = 64`) carries `INOD`/`ELNK` DAG arrays and bulk `CNST`/`DATA`/`RTX1`/`RTX2` runs inside `compressed=1`/`encrypted=1`/`sealed=1` wrappers |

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
