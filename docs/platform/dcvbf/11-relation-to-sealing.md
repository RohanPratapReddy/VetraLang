# DCVBF: RELATION TO SEALING

- **NOTE**: How a DCVBF module travels in a sealed container. The seal set already defines the hooks (`payload_kind` 3, manifest tag `0017`, section kind 9, release rule): [`../seal/3-container-format.md`](../seal/3-container-format.md) Sections 4.3, 4.4 and 7.1, [`../seal/6-verification-pipeline-and-error-codes.md`](../seal/6-verification-pipeline-and-error-codes.md) Section 7.5, [`../seal/5-cli-commands-and-toggles.md`](../seal/5-cli-commands-and-toggles.md). They are **not redefined**; this file states what the DCVBF side contributes and the **one new container-level record** DCVBF needs (Section 4).
- **NOTE (status)**: DESIGN.

## Table of Contents

1. [Payload Kinds](#1-payload-kinds)
2. [What the Manifest Carries](#2-what-the-manifest-carries)
3. [Binding and Verification](#3-binding-and-verification)
4. [Container-Level Recovery-Wrap Records](#4-container-level-recovery-wrap-records)
5. [Sealed Form and Unsealed Form](#5-sealed-form-and-unsealed-form)
6. [Two Layers of Encryption](#6-two-layers-of-encryption)
7. [Release Rule](#7-release-rule)
8. [Requests to the Seal Set](#8-requests-to-the-seal-set)
9. [Cross-Links](#9-cross-links)

---

# 1. Payload Kinds

| `--seal-payload` | `payload_kind` | Container section | Source recovery |
| :--- | :-: | :--- | :--- |
| `vbf` | 1 | kind 1 `VBF_MODULE` | none |
| `source` | 2 | source bundle | the source itself, encrypted for the recipients |
| `dcvbf` | 3 | kind 9 `DCVBF_MODULE` | only through the recovery layer of this set, with a VC |
| `none` | 0 | none | none |

A sealed `dcvbf` payload can be lowered by any recipient that can decrypt the container (the VBF part), exactly as `vbf`; recovering source needs the recovery layer on top (Section 6).

# 2. What the Manifest Carries

| Manifest field | Value for a DCVBF payload |
| :--- | :--- |
| tag `0011` `portable` (118 bytes, layout unchanged) | the facts of the module as stored (sealed form): `vbf_major` 2, `vbf_minor` 0, `vbf_core_hash` = header `core_hash` of the DCVBF module (bit 12 included; the v2 hash includes the import closure), `vbf_full_hash` (stable in sealed form, Section 5), `vbf_required_features` (includes bit 12, possibly bits 13 to 15), the v2 interface hash (uid-ordered, nameless), `payload_kind` 3 |
| tag `0017` `source_recovery` (74 bytes, layout unchanged) | `recovery_policy` = `DCVM.recovery_policy`; `dcvbf_major` 2, `dcvbf_minor` 0 = `DCVM.dcv_major`, `dcv_minor`; field at offset 6 = the module header `required_features` word (the seal text calls it `dcvbf_required_features` and requires it to agree with the header; it may now carry bits 13 to 15 as well; it is **not** the `DCVM.recovery_features` word, which is internal to `DCVM`); `dcvbf_extra_hash` = [`5-recovery-manifest-and-wrap-sections.md`](5-recovery-manifest-and-wrap-sections.md) Section 6, which now covers the two text sections `RTX1` and `RTX2` (kinds 58 and 59); `recovery_authority` = `DCVM.recovery_authority` |
| everything else | as for plain VBF payloads |

The two copies of `recovery_policy`, version and `recovery_authority` must agree (`ERR_DCV_BIND_MISMATCH`).

# 3. Binding and Verification

| Step | Check |
| :-: | :--- |
| 1 | the seal signature covers tag `0011` and tag `0017`, hence `vbf_core_hash`, `vbf_full_hash` and `dcvbf_extra_hash` |
| 2 | after decryption of the payload, the three agreeing values of the VBF chain ([`../vbf/10-integrity-hashes-and-seal-binding.md`](../vbf/10-integrity-hashes-and-seal-binding.md) Section 4.2) hold for `core_hash` and `full_hash` |
| 3 | `dcvbf_extra_hash` is recomputed from `DCVM` and kinds 50 to 63 (including 58 and 59, and `64..71` such as `RLNK(64)`, `RALT(65)`, `RDER(66)` when present) and compared with tag `0017` (UVCF `sealed=1` binds VSEAL manifest tag `0017`) |
| 4 | `DCVM` fields agree with tag `0017` (Section 2) |

The extra hash is the data hashed by tag `0017`: **the recovery sections are the content that `dcvbf_extra_hash` covers**, and no byte of them is outside either that hash or the (sealed-form) `full_hash`.

# 4. Container-Level Recovery-Wrap Records

Decision (option A of the seal agent's question): **recovery wraps live outside the signed bytes, at container level**, in the same position and style as the seal key-wrap records ([`../seal/3-container-format.md`](../seal/3-container-format.md) Section 6). The encrypted recovery sections stay inside the module and are covered by `dcvbf_extra_hash`. A holder of the recovery key can add a VC holder as recovery recipient (`vetra dcvbf rewrap`) by editing only the unsigned records; the publisher key is not needed and the signed module does not change.

**The record DCVBF needs** (fixed 128 bytes, the 100 bytes of a `DCVW` record at the same inner offsets as the seal key-wrap record, plus the module's `rec_id`):

| Offset | Size | Field | Rule |
| --: | --: | :--- | :--- |
| 0 | 2 | `rec_len` | `128` |
| 2 | 1 | `wrap_alg` | `1` = X25519-HKDF-SHA256-XChaCha20-Poly1305 (suite 1), as in the seal record |
| 3 | 1 | `flags` | bit 0 `GROUP_KEY` (recipient is an organization or group key), as in the seal record |
| 4 | 1 | `tier` | `1` or `2` |
| 5 | 1 | `wrap_kind` | `0` direct, `1` share, `2` service |
| 6 | 1 | `share_index` | `0` unless `wrap_kind` is 1 |
| 7 | 1 | `threshold` | `0` unless `wrap_kind` is 1 |
| 8 | 16 | `recipient_key_id` | `key_id(P)` (same offset as the seal key-wrap record) |
| 24 | 32 | `ephemeral_public` | `E` (same offset) |
| 56 | 48 | `wrapped` | 32-byte ciphertext plus tag (same offset) |
| 104 | 16 | `rec_id` | the module's `DCVM.rec_id`: which recovery set the record belongs to |
| 120 | 8 | reserved | zero |

| Rule | Statement |
| :--- | :--- |
| placement | a table of `rwrap_count` records directly after the key-wrap table inside the metadata block, outside the signed bytes; its count and presence are announced in the fixed header (Section 8) |
| meaning of a record | identical to a `DCVW` record: the wrap derivation binds the `DCVM` SHA-256, so a record is valid only for the module whose `DCVM` it was made for |
| authenticity | none by itself, as for key wraps; the key commitment in `DCVM` (inside the signed extra hash) decides whether an unwrapped key is the right one |
| integrity risk | an attacker who can edit the container can delete records (denial) or add junk records (ignored after failed AEAD); it cannot make a wrong key accepted and cannot add a wrap without holding the key material |
| limit | at most 1024 records |
| `encrypted` flag | present only when the container is `ENCRYPTED` and `payload_kind` is 3 |

Example: no byte vector of a container-level record exists yet for the 156-byte example module (the prototype builds the recovery plaintext layer only, [`16-test-vectors-and-worked-example.md`](16-test-vectors-and-worked-example.md) Section 11); the first vector is produced when the encryption layer is built.

# 5. Sealed Form and Unsealed Form

| Form | `DCVW` | Wraps live in | `full_hash` stable under rewrap |
| :--- | :--- | :--- | :-: |
| unsealed (file on disk, registry, developer machine) | wrap records | the module | no |
| **sealed form** (the module inside `DCVBF_MODULE`) | count 0 (payload `00`) | container recovery-wrap records | yes |

`vetra seal` of a DCVBF module moves the wraps: it empties `DCVW`, recomputes `full_hash` and the section hashes, and writes the records at container level. `vetra seal export --what=payload` on a DCVBF container moves the records back into `DCVW` of the exported module (when the grant allows). `core_hash`, `dcvbf_extra_hash` and every encrypted section are identical in both forms.

# 6. Two Layers of Encryption

| Layer | Key | Opened by | Protects |
| :--- | :--- | :--- | :--- |
| container | seal content key `K_seal` (wrapped to installation or group keys) | the recipient installation | the whole module, including the lowering input |
| recovery | recovery key `K` (wrapped to VC subject keys) | a VC holder | the recovery sections only |

**Compression and encryption order.** Both layers follow the platform order: canonical bytes, then compress, then encrypt; identity hashes stay over the uncompressed canonical content. Recovery layer: the text streams are VLZ-compressed (`inner_comp 2`, dictionaries 1 and 2) **before** the recovery AEAD, so the ciphertext of `RTX1` and `RTX2` is incompressible and the outer section compression of kinds 48 to 63 is 0. Where UVCF ([`../../conventions/unified-value-container-format.md`](../../conventions/unified-value-container-format.md)) `Domain 26` subtype `3` (`N=64`) bulk arrays are used (`RAST`/`RTRV`/`RLIT`/`RTX1`/`RTX2`), `compressed=1` (`[codec:16][raw_length:64][frame]`), `encrypted=1` (Tier 1/2 segment AEAD), and `sealed=1` (tag `0017`) preserve this exact order. Container layer: a plain VBF section may be VLZ-compressed (method 2) before the container encryption; with the normative reference encoder the plaintext frame bytes are reproducible, which replaces the pinned-encoder rule of the seal text ([`../seal/2-cryptographic-design.md`](../seal/2-cryptographic-design.md) Section 5.4).

An installation that can **run** the program (opens the container, lowers the core) obtains the DCVBF module in plaintext **with the recovery sections still encrypted**: the agent's policy is therefore not the only barrier; the second layer holds even if the agent's release rule were bypassed. The two key sets are independent; the subject key of the VC may be the installation key or a group key (the seal rule), in which case one key opens both layers.

# 7. Release Rule

The seal agent releases recovery material only under the rule of [`../seal/6-verification-pipeline-and-error-codes.md`](../seal/6-verification-pipeline-and-error-codes.md) Section 7.5; refusal is `ERR_SEAL_GRANT_REQUIRED` outwardly (seal error) with the `DcvbfError` or `VcError` as cause, or `ERR_DCV_RECOVERY_DENIED` from the standalone tool. Both must hold: the seal rule (V1 to V8, `seal.allow_source_recovery`, subject key, chain to `recovery_authority`, not revoked) and the DCVBF rules of [`10-recovery-authorization-rules.md`](10-recovery-authorization-rules.md).

# 8. Requests to the Seal Set

| # | Item | Request |
| :-: | :--- | :--- |
| 1 | recovery-wrap record table | add the 128-byte record of Section 4 to the container format; announce it in the fixed header by using the two reserved bytes at offset 58 as `rwrap_count` (zero when absent), with flag bit 6 `RECOVERY_WRAPS` in `flags` (repeated in the signed manifest `flags`); table at `wrap_off + wrap_len`, length `rwrap_count * 128`, before `sect_off` |
| 2 | tag `0017` | field at offset 6 is the module header `required_features`; `dcvbf_extra_hash` is the value of [`5-recovery-manifest-and-wrap-sections.md`](5-recovery-manifest-and-wrap-sections.md) Section 6 (it excludes `DCVW` and is therefore consistent with `vbf_full_hash` of the sealed form) |
| 3 | `vetra seal rewrap` | extend with `--recovery` to add or replace recovery-wrap records |
| 4 | VC field names | the VC set keeps the field names of [`../seal/4-keys-trust-and-distribution.md`](../seal/4-keys-trust-and-distribution.md) Section 5.1; scope names `source-recovery` and others unchanged |
| 5 | audit | seal audit event kind `recovery` carries the fields of [`../seal/18-vc-recovery-authorization-workflow-and-audit-log.md`](../seal/18-vc-recovery-authorization-workflow-and-audit-log.md) |

# 9. Cross-Links

[`2-relation-to-vbf-and-extension-mechanism.md`](2-relation-to-vbf-and-extension-mechanism.md) · [`5-recovery-manifest-and-wrap-sections.md`](5-recovery-manifest-and-wrap-sections.md) · [`10-recovery-authorization-rules.md`](10-recovery-authorization-rules.md) · [`../seal/3-container-format.md`](../seal/3-container-format.md) · [`../seal/1-overview-goals-and-threat-model.md`](../seal/1-overview-goals-and-threat-model.md)
