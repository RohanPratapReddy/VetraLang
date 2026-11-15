# VBF VERSIONING AND COMPATIBILITY

- **NOTE**: This file defines the version fields of the VBF container, the rules for major and minor revisions, required and optional features, how unknown sections, opcodes and fields are handled, and the forward and backward compatibility promises. The model follows the `.vmar` revision rules ([`../vvm/14-versioning-and-compatibility.md`](../vvm/14-versioning-and-compatibility.md) Sections 3, 5 and 7) adapted to a format that travels between machines of different ages. Status: **DESIGN**.

## Table of Contents

1. [What Is Versioned](#1-what-is-versioned)
2. [Major and Minor](#2-major-and-minor)
3. [Features](#3-features)
4. [Unknown Content](#4-unknown-content)
5. [Vendor Extensions](#5-vendor-extensions)
6. [Compatibility Promises](#6-compatibility-promises)
7. [Migration](#7-migration)
8. [Interaction With Other Versions](#8-interaction-with-other-versions)
9. [Cross-Links](#9-cross-links)

---

# 1. What Is Versioned

| Item | Where | Meaning |
| :--- | :--- | :--- |
| format major | header `major` | incompatible changes |
| format minor | header `minor` | compatible additions |
| required features | header `required_features` | capabilities a reader must understand |
| optional features | header `optional_features` | hints a reader may ignore |
| module version | `META` (`ver_major`, `ver_minor`, `ver_patch`) | the program or library version (semantic), unrelated to the format version |
| operation set | opcode assignments | stable forever once released (Section 3.2) |
| `.virb` | `virb_version` | private cache schema, not governed here |

The current format is **major 1, minor 0**.

# 2. Major and Minor

| Change | Version effect |
| :--- | :--- |
| change of the header layout, hash function, section table layout, LEB128 rules, meaning of an existing opcode, template or field, removal of anything | **major** |
| new optional section kind that older readers may skip | minor |
| new required feature bit with new operations, types or sections | minor (older readers refuse through the feature bit) |
| new optional feature bit | minor |
| new target query byte, new memory or order bytes, new reduction byte | minor, gated by a required feature bit when the operation semantics matter for correctness |
| new reserved bit assigned in `flags` or `bflags` | minor, with a feature bit when a reader's ignorance would change behaviour |
| bug fix to prose, no change of the encoding | none |

A reader of major `M` and minor `m`:

| Module | Reader behaviour |
| :--- | :--- |
| major greater than `M` | refuse before reading further (`ERR_COMP_CACHE_CORRUPT` for a cache read, `ERR_INTERP_BYTECODE_VERIFY` check `container` otherwise, see [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) Section 7) |
| major less than `M` | accepted only if the reader still implements that major (a reader must keep every major it ever claimed to support, or state the lowest supported major) |
| major `M`, minor at most `m` | accept |
| major `M`, minor greater than `m` | accept **if** `required_features` contains no unknown bit, no unknown required section kind is present (an unknown kind must carry `OPTIONAL`), and no unassigned opcode byte occurs; otherwise refuse |

# 3. Features

## 3.1 Required versus optional

| Kind | Reader that does not know the bit |
| :--- | :--- |
| required | refuses the module (cleanly, before parsing sections) |
| optional | ignores the bit; the module must remain correct without the reader's knowledge of it |

The feature bits of version 1.0 are in [`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) Section 7.2. A producer sets a bit for every capability it uses. A verifier checks "used implies declared" ([`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) Section 3, check `features`). A bit declared but unused is allowed (a producer may over-declare to keep old readers away).

## 3.2 Operation stability

| Rule | Detail |
| :--- | :--- |
| assignment stability | an opcode byte once released keeps its mnemonic, template and semantics (the `.vmar` rule) |
| addition | a new operation takes an unassigned byte and a required feature bit, or the extension space (`FE` prefix then `ULEB` opcode of at least `0x100`) |
| removal | an operation is never removed; it may be deprecated (still accepted, no longer produced) |
| reader check | an unassigned opcode byte is rejected by every reader; an assigned byte whose feature is unknown is rejected too (the feature check runs first and refuses the module) |

## 3.3 Types, constants, targets

New type tags, constant kinds, predicate keys, target query bytes and `IMPT`/`FUNC`/`GLOB` flag bits follow the same rule: assigned once, stable, introduced with a feature bit when a reader's ignorance would change meaning. Reserved flag bits must be zero in version 1; a reader rejects a non-zero reserved flag unless a feature bit the reader knows assigns it.

# 4. Unknown Content

| Content | Handling |
| :--- | :--- |
| unknown section, `OPTIONAL` set | skip; its raw bytes still count in the hash that covers it |
| unknown section, `OPTIONAL` clear, kind below 32 | refuse |
| unknown section, `OPTIONAL` clear, kind 32 or above | refuse |
| vendor section (32768 and above) | skip (always `OPTIONAL`) |
| unknown required feature bit | refuse |
| unknown optional feature bit | ignore |
| unknown tag in `TYPS`, kind in `CNST`, key in `TREQ`, flag bit | refuse (reserved values are not skippable because the byte stream cannot be resynchronized) |
| unknown opcode | refuse |
| non-zero reserved header field | refuse |
| `header_size` other than 112 in version 1 | refuse |

The asymmetry (sections can be skipped, table entries cannot) follows from the container: sections have explicit sizes, table entries do not.

# 5. Vendor Extensions

| Rule | Detail |
| :--- | :--- |
| range | kinds 32768 to 65535 |
| flags | always `OPTIONAL` |
| identification | the payload begins with the vendor's name in the 6-bit encoding preceded by its symbol count, so tools can list them |
| semantics | must not change the meaning of the module; a vendor section that would is a **feature** and needs a required bit in a future minor, not a vendor section |
| hashing | included in the full hash |
| registry | none in version 1 (**PENDING CONVENTION (R8-VBF-21)**: a registry of vendor identifiers) |

# 6. Compatibility Promises

| Direction | Promise |
| :--- | :--- |
| backward: new reader, old module | a reader implementing `major.minor` accepts every valid module of that major with a lower or equal minor and lowers it with identical behaviour |
| forward: old reader, new module | refused cleanly (feature bit, unknown required section, unassigned opcode); never partially lowered |
| hash stability | the `core_hash` of a canonical module does not change when a later minor re-encodes it with only optional additions removed; adding an optional **core** section changes it |
| lowering stability | the **meaning** of a module is fixed; the machine code may change between lowering builds (the lowering build id, not the module, is the variable) |
| diagnostics | verifier payload texts are stable within a release line ([`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) Section 6) |
| tooling | tools that parse modules (`inspect`, `strip`, `canon`, `diff`) apply the same rules and refuse unknown majors |

Not promised: the byte size of future modules, section sizes, the stored (compressed) form, performance.

# 7. Migration

| Case | Procedure |
| :--- | :--- |
| a producer upgrades from minor `m` to `m + 1` | new modules may use new features; old modules remain valid; no rewrite required |
| a major bump | a tool `vbf upgrade` (proposal, [`19-tooling-and-cli-commands.md`](19-tooling-and-cli-commands.md)) reads the old major with the old reader and writes the new major from the in-memory VIR; the hash changes and the seal must be redone |
| a module stored in a sealed archive with an old major | rematerialization uses the reader for that major; a VRE that dropped the major refuses with a message naming the major and the minimum VRE version that still supports it |

# 8. Interaction With Other Versions

| Other version | Relation |
| :--- | :--- |
| VVM ISA revision / profile mask | independent; the VM lowering maps required features to a profile mask and refuses what the target VVM lacks ([`2-relation-to-vir-vmar-and-conversions.md`](2-relation-to-vir-vmar-and-conversions.md) Section 4) |
| platform version (**R6-VVM-05**) | a platform release names a tested VBF major.minor in its triple; the mapping is part of that release process, not of the format |
| seal manifest | carries `vbf_major` and `vbf_minor` so a reader can refuse before decrypting ([`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md) Section 4.1) |
| lowering build | the VRE records the lowering build id with every installed result ([`15-cross-platform-recompilation-procedure.md`](15-cross-platform-recompilation-procedure.md) Section 6) |
| compilation engine `virb_version` | unrelated unless R8-VBF-01 is accepted |

# 9. Cross-Links

[`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) · [`6-operation-set.md`](6-operation-set.md) · [`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md) · [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) · [`23-implementation-status-and-pending-conventions.md`](23-implementation-status-and-pending-conventions.md) · [`../vvm/14-versioning-and-compatibility.md`](../vvm/14-versioning-and-compatibility.md)
