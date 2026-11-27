# DCVBF: OVERVIEW, GOALS, NON-GOALS AND THE DOCUMENT SET

- **NOTE**: **DCVBF** (Dual Conversion Vetra Bytecode Format), version **2.0**, is a **VBF v2 module plus recovery sections**. The core of a DCVBF module is exactly a plain VBF v2 module (same 96-byte header, variable section table, entity and flow tables, canonical rules and verifier), so it lowers to machine code like any VBF module. Plain VBF v2 holds **no names**; the recovery sections build on the same **uid model** and carry what plain VBF discards: a **name table keyed by uid** (each name stored once), the source tree whose node kinds are **16-bit construct codes**, trivia, literal spellings, import statements, residue, a source map and two **VLZ-compressed text streams**. Back-conversion is possible **only** with a **VC** (Vetra Certificate): the recovery sections are encrypted under a recovery key that is wrapped to the public key of the VC holder. Status: **DESIGN**, nothing in this set is implemented; no DCVBF module exists, so version 2 replaces version 1 outright.
- **NOTE (rules)**: `vetra` fences hold pure Vetra with `$xxx` syntax (snake_case identifiers); byte layouts and dumps are tables or `text` fences; no assembly; LF line endings. Conventions that do not exist elsewhere are **PENDING CONVENTION** with ids `R14-DCV2-nn` (version 2) and the surviving `R10-DCV-nn` ([`19-status-licensing-and-pending-conventions.md`](19-status-licensing-and-pending-conventions.md)). Numbers are labelled ESTIMATE, MEASURED or COMPUTED. Ids are ASSIGNED; this set never uses another word for it.
- **NOTE (what is normative where)**: the container, uid space, entity and flow tables, hashes, the codec VLZ and the verifier belong to the VBF set ([`../vbf/1-overview-and-goals.md`](../vbf/1-overview-and-goals.md)) and are **not** redefined here. The cryptographic constructions are those of the seal set ([`../seal/2-cryptographic-design.md`](../seal/2-cryptographic-design.md)). The sealing hooks (`payload_kind` 3, manifest tag `0017`, container section kind 9, release rule) belong to the seal set ([`../seal/3-container-format.md`](../seal/3-container-format.md) Section 4.4, [`../seal/6-verification-pipeline-and-error-codes.md`](../seal/6-verification-pipeline-and-error-codes.md) Section 7.5). This set defines the **recovery sections** and the **procedures**. The **VC** (Vetra Certificate) is specified in the seal set, files [`../seal/11-vc-overview-and-relation-to-x509.md`](../seal/11-vc-overview-and-relation-to-x509.md) to [`../seal/22-vc-cli-commands.md`](../seal/22-vc-cli-commands.md), the normative byte-level format that [`../seal/4-keys-trust-and-distribution.md`](../seal/4-keys-trust-and-distribution.md) Section 5.1 refers to (R7-SEAL-10); this set only links to it.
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
9. [Revision Notes](#9-revision-notes-20-to-21)

---

# 1. Purpose

Plain VBF is deliberately **not** source-recoverable and, in version 2, holds no name of any kind ([`../vbf/1-overview-and-goals.md`](../vbf/1-overview-and-goals.md) goal G2 and non-goal "source-recoverable form"; conversion table in [`../vbf/2-relation-to-vir-vmar-and-conversions.md`](../vbf/2-relation-to-vir-vmar-and-conversions.md) Section 6). Some owners nevertheless need a **controlled** way back: an author who lost the source, an organization that archives builds instead of repositories, an escrowed auditor, a customer under a source-escrow agreement.

| Need | Plain VBF | DCVBF |
| :--- | :--- | :--- |
| ship one artifact that runs on every platform | yes | yes, identical core |
| prevent casual source reading by recipients | yes (no names, obscurity plus sealing) | yes: recovery sections are encrypted separately |
| let an authorized party rebuild source | no | yes, with a VC |
| let a party that holds the file but no VC rebuild source | not designed, not possible beyond decompilation of the CFG | not possible at the source level; same CFG-level limit |

# 2. Goals

| # | Goal | Consequence |
| :-: | :--- | :--- |
| D1 | a DCVBF module **is** a VBF v2 module | same header, section table, `ULEB`/`SLEB`, uid space, hashes, canonical form, verifier; extension only through the mechanism VBF documents ([`2-relation-to-vbf-and-extension-mechanism.md`](2-relation-to-vbf-and-extension-mechanism.md)); DCVBF v2 requires VBF v2 |
| D2 | **lowering never needs a VC** | the lowering and the verifier ignore the recovery sections (they check their hashes only); running code never touches a key |
| D3 | back-conversion is **cryptographically gated** | recovery sections are AEAD-encrypted under a recovery key wrapped to VC subject keys ([`7-recovery-encryption-and-key-wrapping.md`](7-recovery-encryption-and-key-wrapping.md)) |
| D4 | recovery is **exact at a stated fidelity** | three round-trip levels: semantic, canonical formatted source, byte-identical source ([`4-round-trip-fidelity-levels.md`](4-round-trip-fidelity-levels.md)) |
| D5 | **no silent downgrade** | stripping recovery data is a defined, irreversible, detectable operation ([`9-strip-recovery-and-downgrade-resistance.md`](9-strip-recovery-and-downgrade-resistance.md)) |
| D6 | the VC is a **Vetra** certificate | compact canonical TLV, Ed25519, chains, trust stores shared with the seal set ([`../seal/11-vc-overview-and-relation-to-x509.md`](../seal/11-vc-overview-and-relation-to-x509.md)) |
| D7 | every back-conversion is **audited** | tamper-evident log ([`../seal/18-vc-recovery-authorization-workflow-and-audit-log.md`](../seal/18-vc-recovery-authorization-workflow-and-audit-log.md)) |
| D8 | strict snake_case, validated symbol set | every recovered identifier is `[A-Za-z0-9_]+`, first symbol not a digit, at most 255 bytes; the 6-bit alphabet of version 1 survives only as this **validated symbol set**, names are stored one byte per symbol and compressed by VLZ ([`6-recovery-payload-sections.md`](6-recovery-payload-sections.md)) |
| D9 | **names are stored once, keyed by uid** | one name table keyed by the core uid, never a name at a use site; the recovery tables refer to core things by uid ([`6-recovery-payload-sections.md`](6-recovery-payload-sections.md)) |
| D10 | **one codec for all recovery text** | names, comments, literal spellings, file names and tool lines are written into one canonical text layout and compressed with VLZ (two streams split at the tier boundary) ([`6-recovery-payload-sections.md`](6-recovery-payload-sections.md) Section 10) |

# 3. Non-Goals

| Non-goal | Reason |
| :--- | :--- |
| hiding behaviour | the core is plain; the CFG and machine code are analyzable ([`14-threat-model-and-limits.md`](14-threat-model-and-limits.md)) |
| digital rights management or licence enforcement | a VC holder with the private key can recover; the VC is an authorization record, not a technical licence barrier ([`19-status-licensing-and-pending-conventions.md`](19-status-licensing-and-pending-conventions.md) Section 4) |
| source recovery from machine code or from plain VBF | not defined |
| replacing the seal | DCVBF can be sealed or not; sealing adds signature and container encryption ([`11-relation-to-sealing.md`](11-relation-to-sealing.md)) |
| carrying expansion or instantiation texts | generic and macro expansions are not stored as source (R14-DCV2-07) |
| TLS or web PKI interoperability | the VC is a Vetra profile; an X.509 mapping is reserved by the seal set (R7-SEAL-21) |
| post-quantum recovery wraps | reserved with the seal's R7-SEAL-09 |

# 4. Decisions at a Glance

| Decision | Choice | Where justified |
| :--- | :--- | :--- |
| version | DCVBF `2.0` (`dcv_major 2`, `dcv_minor 0` inside `DCVM`); requires VBF `2.0`; no v1 module exists | [`17-versioning-and-compatibility.md`](17-versioning-and-compatibility.md) |
| container | VBF v2 container unchanged; required feature bit 12 `DCV`; section kinds 48 to 63 | [`2-relation-to-vbf-and-extension-mechanism.md`](2-relation-to-vbf-and-extension-mechanism.md) |
| recovery sections | cleartext manifest `DCVM` (48) and wraps `DCVW` (49); encrypted `RSRC` (50), `RMAP` (51), `RNAM` (52), `RTRV` (53), `RLIT` (54), `RAST` (55), `RIMP` (56), `RRES` (57) and the text streams `RTX1` (58) and `RTX2` (59) | [`5-recovery-manifest-and-wrap-sections.md`](5-recovery-manifest-and-wrap-sections.md), [`6-recovery-payload-sections.md`](6-recovery-payload-sections.md) |
| keys of recovery rows | the **uid** of the core entity, type, field, value or block the row belongs to; the uid space is enumerated reproducibly from the decoded core | [`6-recovery-payload-sections.md`](6-recovery-payload-sections.md) |
| names | `RNAM`: rows sorted by uid, role implied by the uid range or stated by one byte (the identifier-role items of the owner's code tables); the strings are the first segment of `RTX1`, in uid order, plain, not sorted, not front coded (MEASURED 17 to 23 percent smaller than sorted layouts) | same |
| what carries the source structure | a complete **source tree** (`RAST`) whose node `kind` is a **16-bit construct code** (Parts I and II of the owner's tables, and the Part III syntax elements `0x8___`) and whose attribute tags are the category `0xB` items; the 8-bit dtype tag and container tag are attributes of the type-spelling nodes | [`3-inventory-of-recovered-information.md`](3-inventory-of-recovered-information.md) |
| text | two VLZ streams: `RTX1` (tier 1, dictionary 1, names, file names, tool lines) and `RTX2` (tier 2, dictionary 2 = dictionary 1 followed by the `RTX1` plaintext); positional NUL-terminated strings, no offset tables | [`6-recovery-payload-sections.md`](6-recovery-payload-sections.md) Section 10 |
| crypto | suite 1 of the seal set: Ed25519, X25519 (birational map), HKDF-SHA256, XChaCha20-Poly1305, key commitment, segments (unchanged) | [`7-recovery-encryption-and-key-wrapping.md`](7-recovery-encryption-and-key-wrapping.md) |
| key tiers | tier 1 (`RSRC`, `RMAP`, `RNAM`, `RTX1`) and tier 2 (everything else) with separate keys | same |
| certificate | VC: canonical TLV, fields and scope names identical to the seal set, Ed25519 signature over `vetra-seal/v1/keycert\0 || body` | [`../seal/12-vc-binary-format-and-pem-armor.md`](../seal/12-vc-binary-format-and-pem-armor.md) |
| scope of recovery | `source-recovery` scope plus constraints on modules, publishers, hashes, tier | [`../seal/13-vc-scopes-constraints-and-extensions.md`](../seal/13-vc-scopes-constraints-and-extensions.md) |
| time-of-use enforcement | online release service or dual control (shares); direct wraps enforce key possession only | [`../seal/18-vc-recovery-authorization-workflow-and-audit-log.md`](../seal/18-vc-recovery-authorization-workflow-and-audit-log.md) |
| errors | `VcError` `E7660..E7679`, `DcvbfError` `E7680..E7699` (complete, no new code in v2); mapped in the 56-bit `0x00` error band (`[0x00:8 \| ns:24 \| local:32]`, `err.vrg`) | [`12-dcvbf-error-enum.md`](12-dcvbf-error-enum.md) |
| 64-bit word framing | Unified 64-bit (8-byte) operational word `[CLS:8 (bits[63:56]) \| Header:24 (bits[55:32]) \| Payload/IDs:32 (bits[31:0])]`: `0x00` errors, `0x01`–`0x80` system/IRQs, `0x81` O(1)-strippable DCVBF trivia/recovery (`RTRV`/`RLIT`/`RSRC`/`RTX2`), `0x82` dynamic packages, `0x83` dynamic imports (`IMPI`/`FRIT`/`RIMP`), `0x84` dynamic modules & containers, `0x85–0xFF` workspace/FFI/JIT | [`2-relation-to-vbf-and-extension-mechanism.md`](2-relation-to-vbf-and-extension-mechanism.md), [`6-recovery-payload-sections.md`](6-recovery-payload-sections.md) |
| bulk storage (UVCF) | UVCF (`../../conventions/unified-value-container-format.md`) 8-byte header factoring (`[Count:32 \| Value:32]` + `K*N` payload) for large homogeneous recovery arrays (`RAST`/`RTRV`/`RLIT`/`RTX1`/`RTX2`), `Domain 26` subtype `3` (`N=64`), `compressed=1` (`[codec:16][raw_length:64][frame]`, VLZ `dict_id=1/2`), `encrypted=1`, `sealed=1` (tag `0017`) | [`6-recovery-payload-sections.md`](6-recovery-payload-sections.md), [`7-recovery-encryption-and-key-wrapping.md`](7-recovery-encryption-and-key-wrapping.md) |
| `adv-math-calc` DAG recovery | `RALT(65)`, `RDER(66)`, `RLNK(64)`, `RAST(55)`, `RTRV(53)` and `0x81`–`0x84` recover functions, `$cls`, `$struct`, `$piecewise`, `$pl`/`$ppl` pipelines, and symbolic derivative/integral/transform/discrete/logic rule DAGs without losing `SEMH` `canonical_dataflow` equivalence | [`3-inventory-of-recovered-information.md`](3-inventory-of-recovered-information.md), [`22-alternative-source-forms.md`](22-alternative-source-forms.md) |

# 5. Where DCVBF Sits

```text
 source (.vtra) --front end--> source tree (AST) + VIR (MIR level)
                                   |                  |
                                   |                  +--> plain VBF writer --> core sections (kinds 1..12), uids ASSIGNED
                                   |
                                   +--> DCVBF writer: names keyed by uid, AST (16-bit codes), literals, trivia, map, residue
                                          -> canonical text layout -> VLZ (RTX1, RTX2)
                                          -> encrypt under recovery key K -> wrap K to VC subject keys
 DCVBF module = core sections + DCVM + DCVW + encrypted recovery sections (kinds 50..59)

 lowering (any machine)         : core only            -> machine code        (no VC)
 strip-recovery                 : drop 48..63, clear bit 12 -> plain VBF       (irreversible)
 decompile (VC holder)          : unwrap K -> decrypt -> VLZ decode (RTX1, then RTX2) -> rebuild source -> verify against core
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
| 3 | [`3-inventory-of-recovered-information.md`](3-inventory-of-recovered-information.md): what plain VBF discards and which section and 16-bit code restores it |
| 4 | [`4-round-trip-fidelity-levels.md`](4-round-trip-fidelity-levels.md): semantic, canonical, byte-identical |
| 5 | [`5-recovery-manifest-and-wrap-sections.md`](5-recovery-manifest-and-wrap-sections.md): `DCVM`, `DCVW`, the extra hash |
| 6 | [`6-recovery-payload-sections.md`](6-recovery-payload-sections.md): the encrypted sections and the text streams |
| 7 | [`7-recovery-encryption-and-key-wrapping.md`](7-recovery-encryption-and-key-wrapping.md): keys, AEAD, wraps, tiers, VLZ inner compression |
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
| 20 | [`20-recovery-instead-of-syntax-tree.md`](20-recovery-instead-of-syntax-tree.md): per-function streamed recovery, kinds 60 to 63, query API |
| 19 | [`19-status-licensing-and-pending-conventions.md`](19-status-licensing-and-pending-conventions.md) |

The VC set (certificate format, chains, validation, issuance, revocation, key storage, authorization workflow, `VcError`, vectors, CLI) is in [`../seal/11-vc-overview-and-relation-to-x509.md`](../seal/11-vc-overview-and-relation-to-x509.md) to [`../seal/22-vc-cli-commands.md`](../seal/22-vc-cli-commands.md).

Reading order: 1 to 9 define DCVBF; 10 and 11 integrate the VC and the seal; 12, 13 are the error and CLI surfaces; 14 and 15 state limits and tests; 16 is the executable evidence; 17 to 19 are review material.

# 7. Terms

| Term | Meaning |
| :--- | :--- |
| DCVBF module | a VBF v2 module with feature bit `DCV` set and recovery sections present |
| plain projection | the plain VBF module obtained by removing the recovery sections and clearing `DCV` (`strip-recovery`) |
| core | the VBF sections of kinds 1 to 12 (code-bearing); unchanged by DCVBF |
| uid | the 32-bit id of a thing in the canonical enumeration of the core (upper 32 bits only when the enumeration overflows, feature `UID64`); the key of every recovery row |
| DCVBF uid space | the enumeration used only to key DCVBF tables: entities (imports first), types, fields, then per function its values and blocks, then residue and source-only items |
| name table | `RNAM`: rows sorted by uid; the k-th row owns the k-th name string of `RTX1` |
| construct code | a 16-bit code (`P + section + category + item`) of the owner's code tables: Parts I and II constructs, Part III syntax elements with the top nibble `0x8`; the `kind` of a `RAST` node |
| text stream | `RTX1` or `RTX2`: the canonical text layout compressed with VLZ |
| recovery sections | the kinds 48 to 63 that DCVBF defines (`DCVM`, `DCVW`, `RSRC` ... `RTX2`) |
| recovery key `K` | 256-bit random key per emission; never stored in clear |
| tier | a key class: tier 1 (`RSRC`, `RMAP`, `RNAM`, `RTX1`), tier 2 (all others) |
| wrap | `K` (or a tier key, or a share) encrypted to one recipient public key |
| VC | Vetra Certificate: the identity and authorization certificate |
| holder | the party that controls the private key of a VC subject key |
| authority | the organization key whose chain must authorize recovery (`recovery_authority`) |
| fidelity | the round-trip level a module claims: `semantic`, `canonical`, `byte_identical` |

# 8. Cross-Links

[`2-relation-to-vbf-and-extension-mechanism.md`](2-relation-to-vbf-and-extension-mechanism.md) · [`../vbf/1-overview-and-goals.md`](../vbf/1-overview-and-goals.md) · [`../seal/1-overview-goals-and-threat-model.md`](../seal/1-overview-goals-and-threat-model.md) · [`../0-index.md`](../0-index.md)

# 9. Revision Notes (2.0 to 2.1, 2.2, and Unified 64-Bit / UVCF / `adv-math-calc` Alignment)

| Area | Change in 2.2+ |
| :--- | :--- |
| structure | recovery rows keyed by VBF inode ids; new kind 64 `RLNK` (kind number PENDING CONVENTION, band 48 to 63 exhausted); `RAST` hangs off inodes; [`21-recovery-inode-links.md`](21-recovery-inode-links.md) |
| 64-bit word framing | Unified 8-byte operational framing `[Byte 7 MSB Classifier:8 \| Bytes 6..4 Header:24 \| Bytes 3..0 Payload/IDs:32]` (`operational-bytecodes-v14.xlsx`); `0x00` 56-bit error band (`DcvbfError` `E7680..E7699`), `0x81` O(1)-strippable DCVBF trivia/recovery (`RTRV`/`RLIT`/`RSRC`/`RTX2`) without altering `core_hash`, `0x82`–`0x84` dynamic packages/imports/modules & containers, `0x85–0xFF` dynamic workspace/3rd-party/FFI/JIT |
| UVCF bulk containers | Large homogeneous recovery arrays (`RAST`/`RTRV`/`RLIT`/`RTX1`/`RTX2`) adopt UVCF (`../../conventions/unified-value-container-format.md`) `Domain 26` subtype `3` (`N=64`) with `[Count:32 \| Value:32]` + `K*N` payload, `compressed=1`, `encrypted=1`, `sealed=1` (tag `0017`) |
| `adv-math-calc` DAGs | `RALT(65)`, `RDER(66)`, `RLNK(64)`, `RAST(55)`, `RTRV(53)`, `0x81`–`0x84` recover `$cls`, `$struct`, `$piecewise`, `$pl`/`$ppl` pipelines, and symbolic derivative/integral/transform/discrete/logic rule DAGs preserving `SEMH` `canonical_dataflow` equivalence |

2.1 changes:

| Area | Change |
| :--- | :--- |
| version | `dcv_minor 1`; needs VBF `2.1`; requires nothing new in the header |
| emission | recovery data is emitted per function as the front end streams (no whole-program source tree); `RAST` is a per-function subtree sequence |
| sections | new kinds 60 `RSYM`, 61 `RRNG`, 62 `RTOK`, 63 `RPAR`; kinds 48 to 59 unchanged |
| tools | query API (symbol at offset, hover, rename, references, pre-expansion tokens, diagnostics) |
| crypto | one AEAD segment per recovery chunk; tiers unchanged |
