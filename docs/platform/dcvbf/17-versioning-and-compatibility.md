# DCVBF: VERSIONING AND COMPATIBILITY

- **NOTE**: DCVBF versions itself **inside its own sections**; the VBF `major.minor` stays the base ([`../vbf/2-relation-to-vir-vmar-and-conversions.md`](../vbf/2-relation-to-vir-vmar-and-conversions.md) Section 10, rule 3). The model follows the VBF rules ([`../vbf/12-versioning-and-compatibility.md`](../vbf/12-versioning-and-compatibility.md)) adapted to the fact that back-conversion is optional for every reader.
- **NOTE (status)**: DESIGN; current DCVBF version **2.0**. DCVBF 2.0 requires VBF 2.0 (names and structure keyed by uid); the first-draft DCVBF 1.0 (kinds 48 to 55, names in a name pool) **never existed as a module** and is replaced outright, so there is nothing to migrate (Section 7).

## Table of Contents

1. [What Is Versioned](#1-what-is-versioned)
2. [Major and Minor](#2-major-and-minor)
3. [Features](#3-features)
4. [Unknown Content](#4-unknown-content)
5. [Compatibility Promises](#5-compatibility-promises)
6. [Interaction With Other Versions](#6-interaction-with-other-versions)
7. [Migration](#7-migration)
8. [Cross-Links](#8-cross-links)

---

# 1. What Is Versioned

| Item | Where | Meaning |
| :--- | :--- | :--- |
| VBF format | header `major`, `minor` | the container ([`../vbf/12-versioning-and-compatibility.md`](../vbf/12-versioning-and-compatibility.md)); DCVBF 2.0 needs `major` 2 |
| `DCV` bit | `required_features` bit 12 | the module carries recovery sections; the one VBF-visible DCVBF flag |
| DCVBF format | `DCVM.dcv_major`, `dcv_minor` (2, 1) | layouts of kinds 48 to 63 (2.1 adds 60 to 63; see [`1-overview-and-goals.md`](1-overview-and-goals.md) Section 9) |
| recovery suite | `DCVM.suite_id` | crypto algorithm set (1 = seal suite 1) |
| recovery features | `DCVM.recovery_features` | capabilities needed for back-conversion only |
| source tree schema | `RAST.ast_schema` | node kinds and attribute tags (**PENDING CONVENTION (R14-DCV2-01)**; `0x7F` is reserved for test schemas) |
| formatter identity | the tool line of each file (a string of segment S3 of `RTX1`, indexed by `RSRC.fmt`) | canonical formatter and version (**PENDING CONVENTION (R14-DCV2-04)**) |
| VLZ dictionaries | `dict_id` of the VLZ stream header | dictionary 1 (public names) and 2 (dictionary 1 plus the `RTX1` plaintext); part of the format version, frozen by SHA-256 |
| wrap kinds | wrap record `wrap_kind` | direct, share, service |
| VC format | VC `vc_major.vc_minor` | [`../seal/12-vc-binary-format-and-pem-armor.md`](../seal/12-vc-binary-format-and-pem-armor.md) |

# 2. Major and Minor

| Change | Effect |
| :--- | :--- |
| change of `DCVM` or `DCVW` layout, of an existing section layout (kinds 50 to 59), of a derivation (key, tag, AAD, hash), of the extra-hash formula, of the uid enumeration that keys the recovery tables, of the text layout (segments S1 to S8), of the stream format or model of VLZ, of the content of a released dictionary | **major** |
| a new recovery section kind (60 to 63) with new content | minor, with a `recovery_features` bit when a decompiler's ignorance would give wrong output |
| a new `wrap_kind` | minor, with a feature bit |
| a new `inner_comp` value | minor, with a feature bit |
| a new VLZ `dict_id` (a new dictionary) | minor, with a feature bit; a released dictionary is never changed and decoders keep every old one forever |
| a new `suite_id` | new suite, not a version of suite 1 (fail closed, never "try the next suite", as in the seal set) |
| a new `ast_schema` | independent of the DCVBF version; schemas have their own registry |
| prose fixes | none |

Reader behaviour (back-conversion only; **lowering never depends on these**):

| Module | Decompiler behaviour |
| :--- | :--- |
| `dcv_major` higher than supported | `ERR_DCV_UNSUPPORTED_VERSION`; lowering still works |
| `dcv_major` 1 | refused as `ERR_DCV_UNSUPPORTED_VERSION` (no such module exists, and a version 2 reader does not implement the first draft) |
| same major, higher minor | accept if `recovery_features` has no unknown bit and no unknown kind (60 to 63) is present without `OPTIONAL`; otherwise `ERR_DCV_UNSUPPORTED_FEATURE` |
| unknown `ast_schema` | `ERR_DCV_SOURCE_INVALID` (cannot print) |
| unknown `suite_id` | `ERR_DCV_UNSUPPORTED_VERSION` |
| unknown VLZ `dict_id` in `RTX1` or `RTX2` | `ERR_DCV_UNSUPPORTED_FEATURE` (decoding only; lowering is unaffected) |

# 3. Features

`recovery_features` of version 2.0: bit 0 `INNER_ZSTD`, bit 1 `SHARE_WRAP`, bit 2 `SERVICE_WRAP`, **bit 3 `INNER_VLZ`** (some entry uses `inner_comp 2`; a writer sets it for every module with kinds 58 or 59); bits 4 to 31 reserved zero. A writer sets a bit for every capability it used (over-declaring is allowed, as in VBF). These bits are **not** VBF `required_features`: a reader that does not know them must still lower the module.

# 4. Unknown Content

| Content | Handling |
| :--- | :--- |
| kind 60 to 63 with `OPTIONAL` | skipped by the decompiler; leaf hash still in `full_hash` |
| kind 60 to 63 without `OPTIONAL` | plain VBF verification refuses (as for any reserved kind); a DCVBF-aware reader of this version also refuses the module **for lowering**, because VBF's rule for unknown non-core kinds without `OPTIONAL` is refusal ([`../vbf/12-versioning-and-compatibility.md`](../vbf/12-versioning-and-compatibility.md) Section 4); writers must therefore set `OPTIONAL` on new recovery kinds so old readers still lower |
| kinds 58 and 59 in a version 2.0 module | defined (`RTX1`, `RTX2`); a reader that predates them is a version 1 reader and does not exist |
| unknown tag inside a recovery section | refuse that section's use (`ERR_DCV_SOURCE_INVALID`); lowering unaffected |
| non-zero reserved field in `DCVM` | `ERR_DCV_MANIFEST_INVALID` (check 18) |
| vendor sections 32768 and above | not used in version 2.0 |

# 5. Compatibility Promises

| Direction | Promise |
| :--- | :--- |
| backward: new reader, old module | a reader implementing `dcv_major.minor` back-converts every valid module of that major with a lower or equal minor |
| forward: old reader, new module | lowering works; back-conversion refuses cleanly |
| hashes | `core_hash` of a DCVBF module changes only if the core or `required_features` changes; adding a recovery section changes `full_hash` and the extra hash only |
| derivations | stable for a major: a recovery key wrapped under major 2 opens with any major 2 reader |
| vectors | the vectors of [`16-test-vectors-and-worked-example.md`](16-test-vectors-and-worked-example.md) (the recovery plaintext layer of `demo_sum`) are stable within a major; a changed value is a major change; the encryption layer has no vectors yet |

Not promised: sizes, the stored form of an encrypted section (random keys and nonces), formatter output across formatter versions (that is what the formatter identity is for). The **plaintext VLZ stream** of a text section is reproducible, because the reference encoder is normative.

# 6. Interaction With Other Versions

| Other version | Relation |
| :--- | :--- |
| VBF major | a VBF major 2 module needs DCVBF major 2; `DCVM` does not repeat the VBF version |
| seal suite | the recovery suite and the container suite are independent; a manifest requires both when `payload_kind` is 3 |
| VC version | independent; a VC of a newer minor with ignorable tags validates |
| language and compiler | `META.pof` (profile and optimization level) and the toolchain id of the seal manifest tell whether a recompilation check is meaningful |
| dictionary content | the std snapshot behind dictionary 1 is frozen by its SHA-256, so a later growth of the standard library does not change the version; a regeneration on a newer tree produces another dictionary and is a new `dict_id` (**PENDING CONVENTION (R14-DCV2-02)**) |
| unified 64-bit word framing & UVCF | additive to DCVBF 2.x: 8-byte words `[Classifier:8 \| Header:24 \| Payload/IDs:32]` (`0x81` DCVBF `RTRV`/`RLIT`/`RSRC`/`RTX2`, `0x82`–`0x84` dynamic packages/imports/modules & containers) and UVCF bulk storage (`domain 26 subtype 3`, `N = 64`, `compressed=1`/`encrypted=1`/`sealed=1` wrappers) require no `dcv_major` bump and preserve legacy v2.0 sections |

# 7. Migration

| Case | Procedure |
| :--- | :--- |
| from the first draft (DCVBF 1.0, VBF 1.0) | none: no first-draft module exists in the wild, so version 2 replaces it outright; a `dcv_major` 1 or a VBF `major` 1 module is refused (`ERR_DCV_UNSUPPORTED_VERSION`, check 1 of the verifier) |
| upgrade of the recovery format | requires the source (re-emit) or a holder who decompiles and re-emits; there is no in-place upgrade because wraps bind `DCVM` |
| schema change of the source tree | an `ast_schema` conversion tool is out of scope for version 2.0 |
| algorithm migration (post-quantum) | a new `suite_id`; a module may carry wraps of both suites only if `DCVM` is re-issued (reserved with R7-SEAL-09) |
| a new dictionary | a new `dict_id` and a feature bit; old modules keep decoding with the old dictionary |

# 8. Cross-Links

[`5-recovery-manifest-and-wrap-sections.md`](5-recovery-manifest-and-wrap-sections.md) · [`6-recovery-payload-sections.md`](6-recovery-payload-sections.md) · [`19-status-licensing-and-pending-conventions.md`](19-status-licensing-and-pending-conventions.md) · [`../vbf/12-versioning-and-compatibility.md`](../vbf/12-versioning-and-compatibility.md) · [`../vbf/11-compression-and-size-analysis.md`](../vbf/11-compression-and-size-analysis.md) · [`../seal/2-cryptographic-design.md`](../seal/2-cryptographic-design.md)
