# DCVBF: VERSIONING AND COMPATIBILITY

- **NOTE**: DCVBF versions itself **inside its own sections**; the VBF `major.minor` stays the base ([`../vbf/2-relation-to-vir-vmar-and-conversions.md`](../vbf/2-relation-to-vir-vmar-and-conversions.md) Section 10, rule 3). The model follows the VBF rules ([`../vbf/12-versioning-and-compatibility.md`](../vbf/12-versioning-and-compatibility.md)) adapted to the fact that back-conversion is optional for every reader.
- **NOTE (status)**: DESIGN; current DCVBF version **1.0**.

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
| VBF format | header `major`, `minor` | the container ([`../vbf/12-versioning-and-compatibility.md`](../vbf/12-versioning-and-compatibility.md)) |
| `DCV` bit | `required_features` bit 12 | the module carries recovery sections; the one VBF-visible DCVBF flag |
| DCVBF format | `DCVM.dcv_major`, `dcv_minor` | layouts of kinds 48 to 57 |
| recovery suite | `DCVM.suite_id` | crypto algorithm set (1 = seal suite 1) |
| recovery features | `DCVM.recovery_features` | capabilities needed for back-conversion only |
| source tree schema | `RAST.ast_schema` | node kinds and attribute tags (R10-DCV-01) |
| formatter identity | `RSRC.fmt_ident` per file | canonical formatter and version |
| wrap kinds | wrap record `wrap_kind` | direct, share, service |
| VC format | VC `vc_major.vc_minor` | [`../seal/12-vc-binary-format-and-pem-armor.md`](../seal/12-vc-binary-format-and-pem-armor.md) |

# 2. Major and Minor

| Change | Effect |
| :--- | :--- |
| change of `DCVM` or `DCVW` layout, of an existing section layout, of a derivation (key, tag, AAD, hash), of the extra-hash formula | **major** |
| a new recovery section kind (58 to 63) with new content | minor, with a `recovery_features` bit when a decompiler's ignorance would give wrong output |
| a new `wrap_kind` | minor, with a feature bit |
| a new `inner_comp` value | minor, with a feature bit |
| a new `suite_id` | new suite, not a version of suite 1 (fail closed, never "try the next suite", as in the seal set) |
| a new `ast_schema` | independent of the DCVBF version; schemas have their own registry |
| prose fixes | none |

Reader behaviour (back-conversion only; **lowering never depends on these**):

| Module | Decompiler behaviour |
| :--- | :--- |
| `dcv_major` higher than supported | `ERR_DCV_UNSUPPORTED_VERSION`; lowering still works |
| same major, higher minor | accept if `recovery_features` has no unknown bit and no unknown kind (58 to 63) is present without `OPTIONAL`; otherwise `ERR_DCV_UNSUPPORTED_FEATURE` |
| lower major | only if the reader still implements it |
| unknown `ast_schema` | `ERR_DCV_SOURCE_INVALID` (cannot print) |
| unknown `suite_id` | `ERR_DCV_UNSUPPORTED_VERSION` |

# 3. Features

`recovery_features` of version 1.0: bit 0 `INNER_ZSTD`, bit 1 `SHARE_WRAP`, bit 2 `SERVICE_WRAP`; bits 3 to 31 reserved zero. A writer sets a bit for every capability it used (over-declaring is allowed, as in VBF). These bits are **not** VBF `required_features`: a reader that does not know them must still lower the module.

# 4. Unknown Content

| Content | Handling |
| :--- | :--- |
| kind 58 to 63 with `OPTIONAL` | skipped by the decompiler; leaf hash still in `full_hash` |
| kind 58 to 63 without `OPTIONAL` | plain VBF verification refuses (as for any reserved kind); a DCVBF-aware reader of this version also refuses the module **for lowering**, because VBF's rule for unknown non-core kinds without `OPTIONAL` is refusal ([`../vbf/12-versioning-and-compatibility.md`](../vbf/12-versioning-and-compatibility.md) Section 4); writers must therefore set `OPTIONAL` on new recovery kinds so old readers still lower |
| unknown tag inside a recovery section | refuse that section's use (`ERR_DCV_SOURCE_INVALID`); lowering unaffected |
| non-zero reserved field in `DCVM` | `ERR_DCV_MANIFEST_INVALID` (check 18) |
| vendor sections 32768 and above | not used in version 1 |

# 5. Compatibility Promises

| Direction | Promise |
| :--- | :--- |
| backward: new reader, old module | a reader implementing `dcv_major.minor` back-converts every valid module of that major with a lower or equal minor |
| forward: old reader, new module | lowering works; back-conversion refuses cleanly |
| hashes | `core_hash` of a DCVBF module changes only if the core or `required_features` changes; adding a recovery section changes `full_hash` and the extra hash only |
| derivations | stable for a major: a recovery key wrapped under major 1 opens with any major 1 reader |
| vectors | the vectors of [`16-test-vectors-and-worked-example.md`](16-test-vectors-and-worked-example.md) are stable within a major |

Not promised: sizes, the stored form, formatter output across formatter versions (that is what `fmt_ident` is for).

# 6. Interaction With Other Versions

| Other version | Relation |
| :--- | :--- |
| VBF major | a VBF major 2 module needs a DCVBF major that names it; `DCVM` does not repeat the VBF version |
| seal suite | the recovery suite and the container suite are independent; a manifest requires both when `payload_kind` is 3 |
| VC version | independent; a VC of a newer minor with ignorable tags validates |
| language and compiler | `META.profile`, `opt` and the toolchain id of the seal manifest tell whether a recompilation check is meaningful |

# 7. Migration

| Case | Procedure |
| :--- | :--- |
| upgrade of the recovery format | requires the source (re-emit) or a holder who decompiles and re-emits; there is no in-place upgrade because wraps bind `DCVM` |
| schema change of the source tree | `ast_schema` conversion tool is out of scope for version 1 |
| algorithm migration (post-quantum) | a new `suite_id`; a module may carry wraps of both suites only if `DCVM` is re-issued (reserved with R7-SEAL-09) |

# 8. Cross-Links

[`5-recovery-manifest-and-wrap-sections.md`](5-recovery-manifest-and-wrap-sections.md) · [`../vbf/12-versioning-and-compatibility.md`](../vbf/12-versioning-and-compatibility.md) · [`../seal/2-cryptographic-design.md`](../seal/2-cryptographic-design.md)
