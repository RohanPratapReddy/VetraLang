# DCVBF: OVERVIEW, GOALS, NON-GOALS AND THE DOCUMENT SET

- **NOTE**: **DCVBF** (Dual Conversion Vetra Bytecode Format) is a **VBF module plus recovery sections**. The core of a DCVBF module is exactly a plain VBF module (same header, section table, 6-bit name tables, canonical rules and verifier), so it lowers to machine code like any VBF module. The recovery sections carry what plain VBF discards, so that the module can also be **converted back to Vetra source**. Back-conversion is possible **only** with a **VC** (Vetra Certificate): the recovery sections are encrypted under a recovery key that is wrapped to the public key of the VC holder. Status: **DESIGN**, nothing in this set is implemented.
- **NOTE (rules)**: `vetra` fences hold pure Vetra with `$xxx` syntax (snake_case identifiers); byte layouts and dumps are tables or `text` fences; no assembly; LF line endings. Conventions that do not exist elsewhere are **PENDING CONVENTION** with ids `R10-DCV-nn` ([`19-status-licensing-and-pending-conventions.md`](19-status-licensing-and-pending-conventions.md)).
- **NOTE (what is normative where)**: the container, names, hashes and verifier belong to the VBF set ([`../vbf/1-overview-and-goals.md`](../vbf/1-overview-and-goals.md)) and are **not** redefined here. The cryptographic constructions are those of the seal set ([`../seal/2-cryptographic-design.md`](../seal/2-cryptographic-design.md)). The sealing hooks (`payload_kind` 3, manifest tag `0017`, container section kind 9, release rule) belong to the seal set ([`../seal/3-container-format.md`](../seal/3-container-format.md) Section 4.4, [`../seal/6-verification-pipeline-and-error-codes.md`](../seal/6-verification-pipeline-and-error-codes.md) Section 7.5). This set defines the **recovery sections** and the **procedures**. The **VC** (Vetra Certificate) is specified in the seal set, files [`../seal/11-vc-overview-and-relation-to-x509.md`](../seal/11-vc-overview-and-relation-to-x509.md) to [`../seal/22-vc-cli-commands.md`](../seal/22-vc-cli-commands.md), the normative byte-level format that [`../seal/4-keys-trust-and-distribution.md`](../seal/4-keys-trust-and-distribution.md) Section 5.1 refers to (R7-SEAL-10); this set only links to it.
- **NOTE (honesty)**: three statements are made once here and repeated where they matter. (1) The cryptography protects **source-level information** (names, structure, comments, spellings, layout, dead code), not behaviour: anyone holding the file can still analyze the machine-level behaviour and the CFG-level core. (2) Only the **possession of a private key** whose public half was wrapped is enforced by cryptography; validity, revocation and scope of the VC are enforced by compliant tools or by an online release service, not by mathematics ([`14-threat-model-and-limits.md`](14-threat-model-and-limits.md)). (3) Anyone with a valid VC private key can recover, and a leaked VC key defeats the protection for every module wrapped to it.

## Table of Contents

1. [Purpose](#1-purpose)
2. [Goals](#2-goals)
3. [Non-Goals](#3-non-goals)
4. [Decisions at a Glance](#4-decisions-at-a-glance)
5. [Where DCVBF Sits](#5-where-dcvbf-sits)
6. [Document Set Map](#6-document-set-map)
7. [Terms](#7-terms)
8. [Cross-Links](#8-cross-links)

---

# 1. Purpose

Plain VBF is deliberately **not** source-recoverable ([`../vbf/1-overview-and-goals.md`](../vbf/1-overview-and-goals.md) goal G2 and non-goal "source-recoverable form"; conversion table in [`../vbf/2-relation-to-vir-vmar-and-conversions.md`](../vbf/2-relation-to-vir-vmar-and-conversions.md) Section 6). Some owners nevertheless need a **controlled** way back: an author who lost the source, an organization that archives builds instead of repositories, an escrowed auditor, a customer under a source-escrow agreement.

| Need | Plain VBF | DCVBF |
| :--- | :--- | :--- |
| ship one artifact that runs on every platform | yes | yes, identical core |
| prevent casual source reading by recipients | yes (obscurity plus sealing) | yes: recovery sections are encrypted separately |
| let an authorized party rebuild source | no | yes, with a VC |
| let a party that holds the file but no VC rebuild source | not designed, not possible beyond decompilation of the CFG | not possible at the source level; same CFG-level limit |

# 2. Goals

| # | Goal | Consequence |
| :-: | :--- | :--- |
| D1 | a DCVBF module **is** a VBF module | same header, section table, `ULEB`/`SLEB`, name pool, hashes, canonical form, verifier; extension only through the mechanism VBF documents ([`2-relation-to-vbf-and-extension-mechanism.md`](2-relation-to-vbf-and-extension-mechanism.md)) |
| D2 | **lowering never needs a VC** | the lowering and the verifier ignore the recovery sections (they check their hashes only); running code never touches a key |
| D3 | back-conversion is **cryptographically gated** | recovery sections are AEAD-encrypted under a recovery key wrapped to VC subject keys ([`7-recovery-encryption-and-key-wrapping.md`](7-recovery-encryption-and-key-wrapping.md)) |
| D4 | recovery is **exact at a stated fidelity** | three round-trip levels: semantic, canonical formatted source, byte-identical source ([`4-round-trip-fidelity-levels.md`](4-round-trip-fidelity-levels.md)) |
| D5 | **no silent downgrade** | stripping recovery data is a defined, irreversible, detectable operation ([`9-strip-recovery-and-downgrade-resistance.md`](9-strip-recovery-and-downgrade-resistance.md)) |
| D6 | the VC is a **Vetra** certificate | compact canonical TLV, Ed25519, chains, trust stores shared with the seal set ([`../seal/11-vc-overview-and-relation-to-x509.md`](../seal/11-vc-overview-and-relation-to-x509.md)) |
| D7 | every back-conversion is **audited** | tamper-evident log ([`../seal/18-vc-recovery-authorization-workflow-and-audit-log.md`](../seal/18-vc-recovery-authorization-workflow-and-audit-log.md)) |
| D8 | strict snake_case | every recovered identifier is in the VBF 6-bit alphabet; the language rule guarantees it ([`../vbf/4-pools-types-and-symbol-tables.md`](../vbf/4-pools-types-and-symbol-tables.md) Section 3) |

# 3. Non-Goals

| Non-goal | Reason |
| :--- | :--- |
| hiding behaviour | the core is plain; the CFG and machine code are analyzable ([`14-threat-model-and-limits.md`](14-threat-model-and-limits.md)) |
| digital rights management or licence enforcement | a VC holder with the private key can recover; the VC is an authorization record, not a technical licence barrier ([`19-status-licensing-and-pending-conventions.md`](19-status-licensing-and-pending-conventions.md) Section 4) |
| source recovery from machine code or from plain VBF | not defined |
| replacing the seal | DCVBF can be sealed or not; sealing adds signature and container encryption ([`11-relation-to-sealing.md`](11-relation-to-sealing.md)) |
| TLS or web PKI interoperability | the VC is a Vetra profile; an X.509 mapping is reserved by the seal set (R7-SEAL-21) |
| post-quantum recovery wraps | reserved with the seal's R7-SEAL-09 |

# 4. Decisions at a Glance

| Decision | Choice | Where justified |
| :--- | :--- | :--- |
| container | VBF container unchanged; required feature bit 12 `DCV`; section kinds 48 to 63 | [`2-relation-to-vbf-and-extension-mechanism.md`](2-relation-to-vbf-and-extension-mechanism.md) |
| recovery sections | cleartext manifest `DCVM` (48) and wraps `DCVW` (49); encrypted `RSRC` (50), `RMAP` (51), `RNAM` (52), `RTRV` (53), `RLIT` (54), `RAST` (55), `RIMP` (56), `RRES` (57) | [`5-recovery-manifest-and-wrap-sections.md`](5-recovery-manifest-and-wrap-sections.md), [`6-recovery-payload-sections.md`](6-recovery-payload-sections.md) |
| what carries the source structure | a complete **source tree** (`RAST`), not heuristics over the CFG | [`3-inventory-of-recovered-information.md`](3-inventory-of-recovered-information.md) |
| crypto | suite 1 of the seal set: Ed25519, X25519 (birational map), HKDF-SHA256, XChaCha20-Poly1305, key commitment, segments | [`7-recovery-encryption-and-key-wrapping.md`](7-recovery-encryption-and-key-wrapping.md) |
| key tiers | tier 1 (names and map) and tier 2 (everything else) with separate keys | same |
| certificate | VC: canonical TLV, fields and scope names identical to the seal set, Ed25519 signature over `vetra-seal/v1/keycert\0 || body` | [`../seal/12-vc-binary-format-and-pem-armor.md`](../seal/12-vc-binary-format-and-pem-armor.md) |
| scope of recovery | `source-recovery` scope plus constraints on modules, publishers, hashes, tier | [`../seal/13-vc-scopes-constraints-and-extensions.md`](../seal/13-vc-scopes-constraints-and-extensions.md) |
| time-of-use enforcement | online release service or dual control (shares); direct wraps enforce key possession only | [`../seal/18-vc-recovery-authorization-workflow-and-audit-log.md`](../seal/18-vc-recovery-authorization-workflow-and-audit-log.md) |
| errors | `VcError` `E7660..E7679`, `DcvbfError` `E7680..E7699` | [`12-dcvbf-error-enum.md`](12-dcvbf-error-enum.md) |

# 5. Where DCVBF Sits

```text
 source (.vtra) --front end--> source tree (AST) + VIR (MIR level)
                                   |                  |
                                   |                  +--> plain VBF writer --> core sections (kinds 1..12)
                                   |
                                   +--> DCVBF writer: serialize AST, names, literals, trivia, map, residue
                                          -> encrypt under recovery key K -> wrap K to VC subject keys
 DCVBF module = core sections + DCVM + DCVW + encrypted recovery sections

 lowering (any machine)         : core only            -> machine code        (no VC)
 strip-recovery                 : drop 48..63, clear bit 12 -> plain VBF       (irreversible)
 decompile (VC holder)          : unwrap K -> decrypt -> rebuild source -> verify against core
```

| Product | Role |
| :--- | :--- |
| VDK | writes DCVBF (`vetrac emit-dcvbf` through `vetra dcvbf emit`), strips, inspects ([`13-cli-commands.md`](13-cli-commands.md)) |
| VRE | lowers DCVBF exactly like VBF; never decrypts recovery sections for lowering |
| seal agent | releases recovery sections only under the rule of [`../seal/6-verification-pipeline-and-error-codes.md`](../seal/6-verification-pipeline-and-error-codes.md) Section 7.5 |
| VC authority (organization CA) | issues and revokes VCs ([`../seal/15-vc-issuance-enrollment-and-csr.md`](../seal/15-vc-issuance-enrollment-and-csr.md), [`../seal/16-vc-revocation-rotation-and-expiry.md`](../seal/16-vc-revocation-rotation-and-expiry.md)) |

# 6. Document Set Map

| File | Topic |
| :-: | :--- |
| 1 | this file (also the index of the folder) |
| 2 | [`2-relation-to-vbf-and-extension-mechanism.md`](2-relation-to-vbf-and-extension-mechanism.md): the VBF extension points DCVBF uses, hashes, plain projection |
| 3 | [`3-inventory-of-recovered-information.md`](3-inventory-of-recovered-information.md): what plain VBF discards and which section restores it |
| 4 | [`4-round-trip-fidelity-levels.md`](4-round-trip-fidelity-levels.md): semantic, canonical, byte-identical |
| 5 | [`5-recovery-manifest-and-wrap-sections.md`](5-recovery-manifest-and-wrap-sections.md): `DCVM`, `DCVW`, the extra hash |
| 6 | [`6-recovery-payload-sections.md`](6-recovery-payload-sections.md): the encrypted sections |
| 7 | [`7-recovery-encryption-and-key-wrapping.md`](7-recovery-encryption-and-key-wrapping.md): keys, AEAD, wraps, tiers |
| 8 | [`8-emission-and-back-conversion-procedures.md`](8-emission-and-back-conversion-procedures.md): emit, verify, decompile |
| 9 | [`9-strip-recovery-and-downgrade-resistance.md`](9-strip-recovery-and-downgrade-resistance.md) |
| 10 | [`10-recovery-authorization-rules.md`](10-recovery-authorization-rules.md): who may back-convert (links to the VC set) |
| 11 | [`11-relation-to-sealing.md`](11-relation-to-sealing.md): payload kinds, manifest tag `0017`, release rule |
| 12 | [`12-dcvbf-error-enum.md`](12-dcvbf-error-enum.md): `DcvbfError` |
| 13 | [`13-cli-commands.md`](13-cli-commands.md): `vetra dcvbf ...` for the CLI owner |
| 14 | [`14-threat-model-and-limits.md`](14-threat-model-and-limits.md) |
| 15 | [`15-conformance-tests.md`](15-conformance-tests.md) |
| 16 | [`16-test-vectors-and-worked-example.md`](16-test-vectors-and-worked-example.md): a real module, verified |
| 17 | [`17-versioning-and-compatibility.md`](17-versioning-and-compatibility.md) |
| 18 | [`18-comparison-with-other-formats.md`](18-comparison-with-other-formats.md): source maps, ProGuard mappings, .NET PDBs, WASM name sections |
| 19 | [`19-status-licensing-and-pending-conventions.md`](19-status-licensing-and-pending-conventions.md) |

The VC set (certificate format, chains, validation, issuance, revocation, key storage, authorization workflow, `VcError`, vectors, CLI) is in [`../seal/11-vc-overview-and-relation-to-x509.md`](../seal/11-vc-overview-and-relation-to-x509.md) to [`../seal/22-vc-cli-commands.md`](../seal/22-vc-cli-commands.md).

Reading order: 1 to 9 define DCVBF; 10 and 11 integrate the VC and the seal; 12, 13 are the error and CLI surfaces; 14 and 15 state limits and tests; 16 is the executable evidence; 17 to 19 are review material.

# 7. Terms

| Term | Meaning |
| :--- | :--- |
| DCVBF module | a VBF module with feature bit `DCV` set and recovery sections present |
| plain projection | the plain VBF module obtained by removing the recovery sections and clearing `DCV` (`strip-recovery`) |
| core | the VBF sections of kinds 1 to 12 (code-bearing); unchanged by DCVBF |
| recovery sections | the kinds 48 to 63 that DCVBF defines (`DCVM`, `DCVW`, `RSRC` ... `RRES`) |
| recovery key `K` | 256-bit random key per emission; never stored in clear |
| tier | a key class: tier 1 (`RSRC`, `RMAP`, `RNAM`), tier 2 (all others) |
| wrap | `K` (or a tier key, or a share) encrypted to one recipient public key |
| VC | Vetra Certificate: the identity and authorization certificate |
| holder | the party that controls the private key of a VC subject key |
| authority | the organization key whose chain must authorize recovery (`recovery_authority`) |
| fidelity | the round-trip level a module claims: `semantic`, `canonical`, `byte_identical` |

# 8. Cross-Links

[`2-relation-to-vbf-and-extension-mechanism.md`](2-relation-to-vbf-and-extension-mechanism.md) · [`../vbf/1-overview-and-goals.md`](../vbf/1-overview-and-goals.md) · [`../seal/1-overview-goals-and-threat-model.md`](../seal/1-overview-goals-and-threat-model.md) · [`../0-index.md`](../0-index.md)
