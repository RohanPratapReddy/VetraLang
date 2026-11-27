# VBF VERSIONING AND COMPATIBILITY

- **NOTE**: This file defines the version fields of the VBF container, the rules for major and minor revisions, required and optional features, how unknown sections, opcodes and fields are handled, the forward and backward compatibility promises, and the **break from the first draft (1.x) to version 2.0**. The model follows the `.vmar` revision rules ([`../vvm/14-versioning-and-compatibility.md`](../vvm/14-versioning-and-compatibility.md) Sections 3, 5 and 7) adapted to a format that travels between machines of different ages. Status: **DESIGN**.
- **NOTE (basis)**: normative source for version 2.0: `.dmp/.oth/round4/vbf-v2-format-contract.md` Sections 1.1, 1.5, 1.7 and 10.

## Table of Contents

1. [What Is Versioned](#1-what-is-versioned)
2. [Major and Minor](#2-major-and-minor)
3. [Features](#3-features)
4. [Unknown Content](#4-unknown-content)
5. [Vendor Extensions](#5-vendor-extensions)
6. [Compatibility Promises](#6-compatibility-promises)
7. [Migration and the Version 2 Break](#7-migration-and-the-version-2-break)
8. [Interaction With Other Versions](#8-interaction-with-other-versions)
9. [Unified 64-Bit Framing, UVCF, and `adv-math-calc` Compatibility (Additive)](#9-unified-64-bit-framing-uvcf-and-adv-math-calc-compatibility-additive)
10. [Cross-Links](#10-cross-links)

---

# 1. What Is Versioned

| Item | Where | Meaning |
| :--- | :--- | :--- |
| format major | header `major` (`u16`) | incompatible changes |
| format minor | header `minor` (`u16`) | compatible additions |
| required features | header `required_features` | capabilities a reader must understand |
| optional features | header `optional_features` | hints a reader may ignore (all reserved in 2.0) |
| module version | `META` (`ver_major`, `ver_minor`, `ver_patch`) | the program or library version (semantic), unrelated to the format version; the module has no name |
| operation set | opcode assignments | stable forever once released (Section 3.2) |
| DCVBF version | `DCVM` (`dcv_major`, `dcv_minor`) | `2.0`; DCVBF v2 requires VBF v2 ([`../dcvbf/17-versioning-and-compatibility.md`](../dcvbf/17-versioning-and-compatibility.md)) |
| `.virb` | `virb_version` | private cache schema, not governed here |

The current format is **major 2, minor 0**. The magic is unchanged (`89 56 42 46 0D 0A 1A 0A`); the `major` field is checked first and separates the versions.

# 2. Major and Minor

| Change | Version effect |
| :--- | :--- |
| change of the header layout, hash function, section table layout, LEB128 rules, meaning of an existing opcode, template or field, removal of anything | **major** |
| new optional section kind that older readers may skip | minor |
| new required feature bit with new operations, types or sections | minor (older readers refuse through the feature bit) |
| new optional feature bit | minor |
| new target registry number, new memory or order bytes, new reduction byte | minor, gated by a required feature bit when the operation semantics matter for correctness |
| new reserved bit assigned in `flags` or in an entity `ext` word | minor, with a feature bit when a reader's ignorance would change behaviour |
| a later minor enlarging the header | only in steps of 16 bytes with `header_size` growing, and covered by an optional feature; a 2.0 reader requires exactly 96 |
| bug fix to prose, no change of the encoding | none |

A reader of major `M` and minor `m`:

| Module | Reader behaviour |
| :--- | :--- |
| major greater than `M` | refuse before reading further (`ERR_COMP_CACHE_CORRUPT` for a cache read, `ERR_INTERP_BYTECODE_VERIFY` check `container` otherwise, see [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) Section 7); rule `V1.03` |
| major less than `M` | accepted only if the reader still implements that major (a reader must keep every major it ever claimed to support, or state the lowest supported major); **a 2.0 reader does not implement major 1 and refuses it** (Section 7); major `0` is always refused |
| major `M`, minor at most `m` | accept |
| major `M`, minor greater than `m` | accept **if** `required_features` contains no unknown bit, no unknown required section kind is present (an unknown kind must carry `OPTIONAL`), and no unassigned opcode byte occurs; otherwise refuse |

# 3. Features

## 3.1 Required versus optional

| Kind | Reader that does not know the bit |
| :--- | :--- |
| required | refuses the module (cleanly, before parsing sections) |
| optional | ignores the bit; the module must remain correct without the reader's knowledge of it |

The feature bits of version 2.0 are in [`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) Section 7.2: bits 0 to 12 as in the first draft, and **three new bits** assigned by 2.0:

| Bit | Name | Meaning |
| :-: | :--- | :--- |
| 13 | `GRAPH` | the module has a `GRPH` section or uses `stmac.step` |
| 14 | `VLZ` | a section is compressed with method 2 |
| 15 | `UID64` | some uid or enumeration count exceeds `2^32 - 1` (set exactly when needed) |

Bits 16 to 31 are reserved and zero. All 32 bits of `optional_features` are reserved and zero in 2.0 (the first-draft hints `HINT_COLD_SPLIT` and `HINT_LOOP` are retired).

A producer sets a bit for every capability it uses. A verifier checks "used implies declared" ([`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) Section 3, check `features`). A bit declared but unused is allowed (a producer may over-declare to keep old readers away), except `UID64`, which is set if and only if the enumeration needs it.

## 3.2 Operation stability

| Rule | Detail |
| :--- | :--- |
| assignment stability | an opcode byte once released keeps its mnemonic, template and semantics (the `.vmar` rule); the opcode map of 2.0 is the baseline ([`6-operation-set.md`](6-operation-set.md)) |
| addition | a new operation takes an unassigned byte and a required feature bit, or the extension space (`FE` prefix then `ULEB` opcode of at least `0x100`) |
| removal | an operation is never removed after 2.0 is released; it may be deprecated (still accepted, no longer produced) |
| reserved bytes | `0D` to `0F`, `1D` to `1F`, `3E`, `3F`, `FC`, `FD` stay reserved; `FF` is invalid |
| reader check | an unassigned opcode byte is rejected by every reader; an assigned byte whose feature is unknown is rejected too (the feature check runs first and refuses the module) |

## 3.3 Types, constants, targets

New type tags, constant kinds, entity kinds, `TREQ` registry numbers, target query bytes and entity `ext` bits follow the same rule: assigned once, stable, introduced with a feature bit when a reader's ignorance would change meaning. Reserved flag bits must be zero in version 2.0; a reader rejects a non-zero reserved flag unless a feature bit the reader knows assigns it. The reserved entity kinds (3 to 7 local, 11 to 15 import) are refused (**PENDING CONVENTION (R14-VBF2-16)**).

# 4. Unknown Content

| Content | Handling |
| :--- | :--- |
| unknown section, `OPTIONAL` set | skip; its raw bytes still count in the hash that covers it |
| unknown section, `OPTIONAL` clear, kind below 32 | refuse |
| unknown section, `OPTIONAL` clear, kind 32 or above | refuse |
| section kind 33 (the retired `DBGN`) | refuse |
| vendor section (32768 and above) | skip (always `OPTIONAL`) |
| unknown required feature bit | refuse |
| unknown optional feature bit | ignore |
| unknown `comp` value (3 to 7) | refuse |
| unknown tag in `TYPS`, kind in `CNST`, entity kind, registry number in `TREQ`, flag bit | refuse (reserved values are not skippable because the byte stream cannot be resynchronized) |
| unknown opcode | refuse |
| non-zero reserved header field (the `u16` at offset 30, reserved `flags` bits) | refuse |
| `header_size` other than 96 in version 2.0 | refuse |

The asymmetry (sections can be skipped, table entries cannot) follows from the container: sections have explicit sizes, table entries do not.

# 5. Vendor Extensions

| Rule | Detail |
| :--- | :--- |
| range | kinds 32768 to 65535 |
| flags | always `OPTIONAL` |
| identification | the payload begins with a **`u32` vendor id** (little-endian), so tools can list them; no name is stored |
| semantics | must not change the meaning of the module; a vendor section that would is a **feature** and needs a required bit in a future minor, not a vendor section |
| hashing | included in the full hash |
| registry | none in version 2.0 (**PENDING CONVENTION (R14-VBF2-12)**, formerly R8-VBF-21: a registry of vendor ids) |

# 6. Compatibility Promises

| Direction | Promise |
| :--- | :--- |
| backward: new reader, old module | a reader implementing `major.minor` accepts every valid module of that major with a lower or equal minor and lowers it with identical behaviour |
| forward: old reader, new module | refused cleanly (feature bit, unknown required section, unassigned opcode); never partially lowered |
| hash stability | the `core_hash` of a canonical module does not change when a later minor re-encodes it with only optional additions removed; adding an optional **core** section changes it; the `core_hash` of an importer changes whenever an imported module's `core_hash` changes (the import closure is in the identity) |
| lowering stability | the **meaning** of a module is fixed; the machine code may change between lowering builds (the lowering build id, not the module, is the variable) |
| diagnostics | verifier payload texts are stable within a release line ([`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) Section 6) |
| tooling | tools that parse modules (`inspect`, `strip`, `canon`, `diff`) apply the same rules and refuse unknown majors |

Not promised: the byte size of future modules, section sizes, the stored (compressed) form, performance.

# 7. Migration and the Version 2 Break

## 7.1 From the first draft (major 1) to 2.0

Version 2.0 **replaces** the first draft outright. The change is breaking in every layer:

| Layer | Change |
| :--- | :--- |
| header | 112 to 96 bytes; `header_size`, `flags` and `major` now `u16`; `file_size` `u32`; no reserved 8 bytes |
| section table | fixed 16-byte entries with offsets replaced by a variable-length table without offsets |
| section kinds | `NAMS`, `IMPT`, `GLOB`, `FUNC`, `BODY`, `DBGN` retired; `IMPI`, `ENTY`, `GRPH`, `FLOW` new; kinds 2, 6, 8, 10 reused with new meaning; DCVBF kinds 58 and 59 new |
| names | none in plain VBF; ids are uids assigned by a canonical traversal |
| entity model | one entity table with 4-bit entity kinds; imports are an identity table |
| operation set | new compact, immediate and fused forms; `iaddr` and `call.imp` removed; `ret` split; edges repacked; no block header |
| features | bits 13 to 15 new; optional bits retired |
| compression | method 2 (VLZ) new |

No field of the first draft survives unchanged except the opcode numbers marked unchanged in [`6-operation-set.md`](6-operation-set.md).

| Question | Answer |
| :--- | :--- |
| v1 readers on v2 files | refuse `major 2` ("major newer than the reader", rule `V1.03`) |
| v2 readers on v1 files | refuse `major 1` |
| why no migration tool is needed | **design-only**: no first-draft VBF module exists in the wild and no writer was ever built; the only artifacts (the 297-byte `demo_sum` of the worked example and the `convert_vtra.vbf` of an earlier round) are regenerated in version 2 (156 bytes for `demo_sum`, [`18-worked-example.md`](18-worked-example.md)) |
| a converter, if ever wanted | the round 4 decoder tool `vbfdis.py` (in the private `.dmp` tools) reads the first draft and is the reference for a one-off converter; none is built |
| minor policy for 2.x | a 2.x reader accepts any minor; new operations come with a required feature or in the `FE` extension space |

## 7.2 Revision 2.1

Additive minor bump (architecture without a whole-program tree): kinds 13 to 15, 31, 36, 37, 39, 40; flag `STREAM`; features `STRM`, `GENI`. Table in [`1-overview-and-goals.md`](1-overview-and-goals.md) Section 9. No id of 2.0 changes.

## 7.2a Revision 2.2

Additive: core kind 16 `INOD`, non-core kind 41 `ELNK`; a 2.1 reader skips `ELNK` and refuses `INOD` only when feature use is declared. Details in [`26-inode-linked-structure.md`](26-inode-linked-structure.md) Section 7.

## 7.3 Later changes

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
| seal manifest | carries `vbf_major` and `vbf_minor` (values `2` and `0`) and `vbf_required_features` (which may now carry bits 13 to 15) so a reader can refuse before decrypting ([`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md) Section 4.1) |
| DCVBF | `dcv_major 2` requires VBF major 2; a DCVBF v2 reader refuses a module of VBF major 1 ([`../dcvbf/17-versioning-and-compatibility.md`](../dcvbf/17-versioning-and-compatibility.md)) |
| lowering build | the VRE records the lowering build id with every installed result ([`15-cross-platform-recompilation-procedure.md`](15-cross-platform-recompilation-procedure.md) Section 6) |
| compilation engine `virb_version` | unrelated unless R8-VBF-01 is accepted |

# 9. Unified 64-Bit Framing, UVCF, and `adv-math-calc` Compatibility (Additive)

| Extension | Compatibility & Versioning Rule |
| :--- | :--- |
| **Unified 64-Bit Word Framing** (`Domain 26` subtype `3`, `N=64`) | `[Byte 7 MSB Classifier:8 (bits[63:56]) \| Bytes 6..4 Header:24 (bits[55:32]) \| Bytes 3..0 Payload/IDs:32 (bits[31:0])]`. Assigned bands: `0x00` (56-bit Error Band), `0x01` (Signals/Syscalls/IRQs Fast-Ctrl), `0x02` (`$vmem`), `0x03` (Dunders & Kernels), `0x04` (Translational Engine), `0x20–0x24` (5 Consolidated System Domains: `0x20` Core/ALU/Control/Containers, `0x21` `D_32` Dtypes, `0x22` IO/Formatting, `0x23` Math/Science/Automata/Engines, `0x24` Fixed Constants `0x0000–0x00CF`), `0x80` (User IRQs), `0x81` (DCVBF Trivia), `0x82–0x84` (Dynamic Packages/Imports/Modules & Containers), `0x85–0xFF` (Dynamic Workspace/3rd-Party/FFI/JIT). Reserved bands `0x05–0x1F` (`27`) and unassigned `0x25–0x7F` (`91`) are refused unless gated by a known minor feature bit. |
| **UVCF Bulk Storage & Compression** | [`../../conventions/unified-value-container-format.md`](../../conventions/unified-value-container-format.md) 8-byte header factoring (`[Count:32 \| Value:32]` + `K*N` payload), `compressed=1` (`[codec:16][raw_length:64][frame]`, `1024×` cap), `encrypted=1`, `sealed=1`. Unknown codecs or `raw_length` exceeding profile caps are refused cleanly before decompression. |
| **`adv-math-calc` Analytical Sections** | `GRAD(42)` and `SEMH(43)` are non-core `OPTIONAL` (revision 2.3); older 2.x readers skip them safely. `GRPH(8)`/`INOD(16)`/`ELNK(41)` DAGs and `0x84` container words (`$fn`, `$cls`/`$struct`, `$piecewise`, `$pl`/`$ppl`, `$stmac`, `$tensor`/`$poly`) remain backward-compatible within major 2. |

# 10. Cross-Links

[`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) · [`6-operation-set.md`](6-operation-set.md) · [`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md) · [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) · [`18-worked-example.md`](18-worked-example.md) · [`23-implementation-status-and-pending-conventions.md`](23-implementation-status-and-pending-conventions.md) · [`../vvm/14-versioning-and-compatibility.md`](../vvm/14-versioning-and-compatibility.md) · [`../dcvbf/17-versioning-and-compatibility.md`](../dcvbf/17-versioning-and-compatibility.md)
