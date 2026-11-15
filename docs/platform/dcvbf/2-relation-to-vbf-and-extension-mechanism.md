# DCVBF: RELATION TO VBF AND THE EXTENSION MECHANISM

- **NOTE**: This file states exactly which VBF facilities DCVBF uses, which it leaves unchanged, how the hashes behave, and what a plain VBF reader does with a DCVBF module. The extension mechanism is the one the VBF set documents for DCVBF ([`../vbf/2-relation-to-vir-vmar-and-conversions.md`](../vbf/2-relation-to-vir-vmar-and-conversions.md) Section 10, [`../vbf/3-container-header-and-section-table.md`](../vbf/3-container-header-and-section-table.md) Sections 5 and 7.2); nothing is invented here.
- **NOTE (status)**: DESIGN.

## Table of Contents

1. [Reused Unchanged](#1-reused-unchanged)
2. [The Extension Points Used](#2-the-extension-points-used)
3. [Section Kind Assignment](#3-section-kind-assignment)
4. [Hashes and Identity](#4-hashes-and-identity)
5. [Behaviour of Readers](#5-behaviour-of-readers)
6. [Verifier Additions](#6-verifier-additions)
7. [What DCVBF Needs From VBF](#7-what-dcvbf-needs-from-vbf)
8. [Cross-Links](#8-cross-links)

---

# 1. Reused Unchanged

| VBF facility | Source | DCVBF use |
| :--- | :--- | :--- |
| 112-byte header, magic, section table of 16-byte entries | [`../vbf/3-container-header-and-section-table.md`](../vbf/3-container-header-and-section-table.md) | identical; `major` 1, `minor` 0 |
| canonical `ULEB`, `SLEB`, little-endian fixed fields | same, Section 4 | every recovery section uses them |
| 6-bit name alphabet (0 NULL, 1 to 26 `a` to `z`, 27 to 52 `A` to `Z`, 53 to 62 `0` to `9`, 63 underscore), MSB-first packing, minimal padding | [`../vbf/4-pools-types-and-symbol-tables.md`](../vbf/4-pools-types-and-symbol-tables.md) Section 3 | `RNAM` pool, same layout |
| byte text pools for non-identifier text | [`../vbf/8-debug-and-optional-sections.md`](../vbf/8-debug-and-optional-sections.md) Section 1 | file names, comments, literal spellings |
| leaf, core and full hash | [`../vbf/10-integrity-hashes-and-seal-binding.md`](../vbf/10-integrity-hashes-and-seal-binding.md) Section 2 | unchanged formulas |
| canonical-form rules E1 to E15 | [`../vbf/9-canonical-form-and-determinism.md`](../vbf/9-canonical-form-and-determinism.md) | apply to every recovery section (minimal integers, sorted tables, no empty sections) |
| verifier, check list and error `ERR_INTERP_BYTECODE_VERIFY` | [`../vbf/13-verifier-rules-and-errors.md`](../vbf/13-verifier-rules-and-errors.md) | extended by one check (Section 6) |
| global limits | [`../vbf/3-container-header-and-section-table.md`](../vbf/3-container-header-and-section-table.md) Section 8 | recovery sections obey them (2^31 - 1 per section, ratio cap 1024) |

# 2. The Extension Points Used

| # | VBF extension point | DCVBF use |
| :-: | :--- | :--- |
| 1 | `required_features` bit 12 `DCV` | set in every DCVBF module; makes a plain VBF reader refuse the module |
| 2 | section kinds 48 to 63, non-core, hashed in `full_hash` | the recovery sections (Section 3) |
| 3 | format `major.minor` of VBF stays the base | DCVBF versions itself inside `DCVM` (`dcv_major`, `dcv_minor`) |
| 4 | vendor kinds 32768 and above | not used by this version; reserved for `OPTIONAL` DCVBF payloads of later versions |
| 5 | `optional_features` | not used |

Bit 12 is **never** set by plain VBF. The verifier rule "used implies declared" ([`../vbf/13-verifier-rules-and-errors.md`](../vbf/13-verifier-rules-and-errors.md) check `features`) applies: a module with a section of kind 48 to 63 must declare `DCV`; a module declaring `DCV` must contain `DCVM` (kind 48).

# 3. Section Kind Assignment

Kinds 48 to 63 are assigned by this set (VBF reserves them for it). All are non-core, so none enters `core_hash`; all enter `full_hash`.

| Kind | Name | Content | Encrypted | Tier | Required | Defined in |
| :-: | :--- | :--- | :-: | :-: | :-: | :--- |
| 48 | `DCVM` | recovery manifest | no | - | yes | [`5-recovery-manifest-and-wrap-sections.md`](5-recovery-manifest-and-wrap-sections.md) |
| 49 | `DCVW` | recovery key wraps | no | - | yes (count may be 0) | same |
| 50 | `RSRC` | source file table, formatter identity, layout delta | yes | 1 | when fidelity at least `canonical` or any file is recorded | [`6-recovery-payload-sections.md`](6-recovery-payload-sections.md) |
| 51 | `RMAP` | source map | yes | 1 | no | same |
| 52 | `RNAM` | recovered names | yes | 1 | when any name is recovered | same |
| 53 | `RTRV` | comments and documentation | yes | 2 | no | same |
| 54 | `RLIT` | original literal spellings | yes | 2 | when `RAST` has literal references | same |
| 55 | `RAST` | source tree | yes | 2 | when fidelity at least `semantic` through source | same |
| 56 | `RIMP` | import statements in original order | yes | 2 | no | same |
| 57 | `RRES` | residue: source items absent from the core | yes | 2 | no | same |
| 58 to 63 | reserved | assigned by later DCVBF minors | | | | [`17-versioning-and-compatibility.md`](17-versioning-and-compatibility.md) |

Table order is ascending by kind; empty sections are omitted (VBF rule E4). `DCVW` is never omitted because a module with `DCV` and no wraps is meaningful (recovery policy 0, see [`5-recovery-manifest-and-wrap-sections.md`](5-recovery-manifest-and-wrap-sections.md) Section 3), so `DCVW` with count 0 is the one-byte payload `00`.

# 4. Hashes and Identity

| Quantity | Behaviour |
| :--- | :--- |
| `core_hash` of the DCVBF module | computed by the VBF formula over core sections, `major`, `required_features` (bit 12 included) and the `LIBRARY` flag; **differs** from the plain projection because `required_features` differs |
| `plain_core_hash` | the `core_hash` of the plain projection (remove kinds 48 to 63, clear bit 12, clear `HAS_DEBUG` if no other non-core section remains); stored in `DCVM`; this is the identity of the **code** independent of recoverability |
| `full_hash` | VBF formula; includes every recovery section, including `DCVW` |
| `dcvbf_extra_hash` | SHA-256 over the leaf hashes of `DCVM` and kinds 50 to 63 (not `DCVW`); defined in [`5-recovery-manifest-and-wrap-sections.md`](5-recovery-manifest-and-wrap-sections.md) Section 6; the value the seal manifest tag `0017` signs |
| ciphertext sections | their stored bytes are the AEAD output; leaf hashes are over those stored bytes (raw size equals stored size, outer compression is 0) |

The reason `DCVW` is outside `dcvbf_extra_hash`: wraps may be added or replaced by a key holder without the publisher key (the seal set's rewrap principle, [`../seal/4-keys-trust-and-distribution.md`](../seal/4-keys-trust-and-distribution.md) Section 7); `DCVM` is bound into every wrap through the wrap `info`, so a wrap cannot be moved to a different manifest. In a **sealed** container the recovery wraps are not kept in `DCVW` at all: they are container-level recovery-wrap records outside the signed bytes ([`11-relation-to-sealing.md`](11-relation-to-sealing.md) Section 4), and the module inside the container (its **sealed form**) carries `DCVW` with count 0 (payload `00`). Adding a recovery recipient then touches neither the module nor any signed byte, and `full_hash` of the sealed form is stable, so a seal manifest may bind `vbf_full_hash`, `vbf_core_hash` and `dcvbf_extra_hash` together. For an **unsealed** module, rewrap changes `DCVW` and therefore `full_hash` (never `core_hash` or the extra hash).

# 5. Behaviour of Readers

| Reader | Behaviour on a DCVBF module |
| :--- | :--- |
| plain VBF reader (does not know bit 12) | refuses the whole module: unknown required feature ([`../vbf/12-versioning-and-compatibility.md`](../vbf/12-versioning-and-compatibility.md) Section 4); it never silently drops recovery data |
| DCVBF-aware lowering reader | verifies container, hashes (including the leaf hashes of 48 to 63), runs the VBF checks on the core, **ignores the content** of 48 to 63 and lowers; needs no key |
| DCVBF-aware decompiler | additionally runs the recovery checks of [`8-emission-and-back-conversion-procedures.md`](8-emission-and-back-conversion-procedures.md) |
| `strip-recovery` tool | produces the plain projection |

A module whose `DCVM` declares a `recovery_features` bit the reader does not know **still lowers** (those bits concern only back-conversion); the reader reports that back-conversion is unsupported ([`17-versioning-and-compatibility.md`](17-versioning-and-compatibility.md)).

# 6. Verifier Additions

One check is added after the VBF checks of [`../vbf/13-verifier-rules-and-errors.md`](../vbf/13-verifier-rules-and-errors.md) Section 3 and may be skipped on request exactly like check 17 `debug`:

| Check | Name | Content |
| :-: | :--- | :--- |
| 18 | `recovery` | `DCV` declared iff kind 48 present; `DCVM` and `DCVW` parse; section table entries for kinds 50 to 63 agree with the section list of `DCVM` (set, order, stored size equals plaintext length plus 16 per segment); `tiers_present` agrees with the sections; `plain_core_hash` equals the recomputed plain projection hash; `recovery_policy` and wrap count agree; no reserved field non-zero; unknown kinds 58 to 63 only with `OPTIONAL` |

Check 18 never requires a key. Failures map to `DcvbfError` ([`12-dcvbf-error-enum.md`](12-dcvbf-error-enum.md)) as the cause of `ERR_INTERP_BYTECODE_VERIFY` check name `recovery`.

# 7. What DCVBF Needs From VBF

| Item | Status in the VBF set read for this document | Request |
| :--- | :--- | :--- |
| bit 12 `DCV`, kinds 48 to 63 | defined and reserved | none |
| check numbering | checks 1 to 17 | the VBF verifier file should list check 18 `recovery` as defined by DCVBF |
| the strip form | VBF Section 10 says "defined by the DCVBF set" | defined in [`9-strip-recovery-and-downgrade-resistance.md`](9-strip-recovery-and-downgrade-resistance.md) |
| `vbf strip` on a DCVBF module | not stated | `vbf strip` must refuse a module with `DCV` (it would leave bit 12 without `DCVM`); the only strip is `vetra dcvbf strip-recovery` |
| vendor registry R8-VBF-21 | pending | not needed by this version |
| see-also pointers | VBF files already name `../dcvbf/` | none |

# 8. Cross-Links

[`1-overview-and-goals.md`](1-overview-and-goals.md) · [`5-recovery-manifest-and-wrap-sections.md`](5-recovery-manifest-and-wrap-sections.md) · [`../vbf/3-container-header-and-section-table.md`](../vbf/3-container-header-and-section-table.md) · [`../vbf/10-integrity-hashes-and-seal-binding.md`](../vbf/10-integrity-hashes-and-seal-binding.md) · [`../vbf/12-versioning-and-compatibility.md`](../vbf/12-versioning-and-compatibility.md)
