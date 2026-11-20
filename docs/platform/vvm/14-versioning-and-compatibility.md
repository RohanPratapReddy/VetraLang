# VVM VERSIONING & COMPATIBILITY

- **NOTE**: This file defines how the VVM, its image format, its instruction set and its native table evolve, and what compatibility each change class promises. It also hosts the **consolidated list of PENDING CONVENTION ids (R6-VVM-nn)** raised by the VVM set. Sources: the header fields of the image (`isa_rev`, `profile_mask`, flags), the engine documents, the container and instruction-set specifications of `vetra/platform/vvm/interpreter/spec`.
- **NOTE (status marks)**: **IMPLEMENTED**: `isa_rev = 1`, loader refusal of a higher revision, profile mask, flags; **PLATFORM**: the release and compatibility policy below (all of it is **PENDING CONVENTION R6-VVM-05** as a whole, with the specific ids in Section 9).
- **NOTE**: the Java analogue is the class-file major/minor version plus the JVM specification editions and the deprecation policy.

## Table of Contents

1. [What Is Versioned](#1-what-is-versioned)
2. [Version Identifiers](#2-version-identifiers)
3. [ISA Revisions](#3-isa-revisions)
4. [Profiles as the Extension Mechanism](#4-profiles-as-the-extension-mechanism)
5. [Image Format Evolution](#5-image-format-evolution)
6. [Native Table and Library Interfaces](#6-native-table-and-library-interfaces)
7. [Compatibility Rules](#7-compatibility-rules)
8. [Deprecation and Removal](#8-deprecation-and-removal)
9. [Consolidated PENDING CONVENTION List](#9-consolidated-pending-convention-list)
10. [Release Alignment With VRE and VDK](#10-release-alignment-with-vre-and-vdk)
11. [Migration of Images](#11-migration-of-images)
12. [Java Versioning Comparison](#12-java-versioning-comparison)
13. [Worked Examples](#13-worked-examples)
14. [Cross-Links](#14-cross-links)

---

# 1. What Is Versioned

| Artifact | Identifier | Where recorded |
| :--- | :--- | :--- |
| instruction set | ISA revision (integer) | `isa_rev` in the image header |
| image layout | implied by `isa_rev` today | header, section kinds |
| profiles | bits of `profile_mask` | image header |
| native table | native table revision | proposed in `META` (R6-VVM-07) |
| VVM release | product version (semantic version) | `vvm version`, launcher |
| conformance level | C0..C5 | product statement |
| design documents | engine document edition | document dates |

---

# 2. Version Identifiers

## 2.1 Implemented

`isa_rev = 1` (header bytes 8 to 9). A loader refuses a higher revision and rejects `0`.

## 2.2 Proposed product version

The VVM release version follows the `vetra --version` form: `vvm <semver> (<git-sha> <date>) <host-triple>`. Semantic version rules:

| Change | Bump |
| :--- | :--- |
| incompatible change of verifier acceptance or machine semantics for existing images, new `isa_rev` that old images cannot use | major |
| new profile, new native, new capability class, new launcher option, new section kind that older loaders may ignore | minor |
| bug fixes, performance work, JIT improvements without observable change | patch |

The product version and `isa_rev` are independent: many releases share one `isa_rev`.

---

# 3. ISA Revisions

## 3.1 Revision 1

Revision 1 is the table `isa.tbl` (133 rows). Of those, 95 rows carry the byte and mnemonic assigned by the engine document (`D`) and 38 were assigned by the implementation inside slots the document leaves open (`P`) and are pending ratification as revision 1 (R6-VVM-03). Until ratified, a change to a `P` row is permitted only together with an explicit note; after ratification any change to an assigned row is a revision change.

## 3.2 Rules for revisions

| Rule | Statement |
| :--- | :--- |
| assignment stability | an opcode byte, once assigned in a released revision, keeps its mnemonic, format and semantics forever |
| additions | a new revision may assign bytes that were reserved; it may not reuse a byte |
| reserved bytes | stay reserved and rejected until assigned; this is how old loaders refuse new images safely (the `isa_rev` check precedes the opcode check) |
| semantics fixes | a semantics change of an existing opcode is a new revision with a new byte for the new behaviour; the old byte keeps its behaviour |
| internal opcodes | the `0xD0..0xD7` quickened forms and `BKPT` are not part of any revision's container contract and may change freely |
| profile coverage | revision `N` defines which opcodes belong to which profile; a profile row may move from "design" to "implemented" without changing the revision |

---

# 4. Profiles as the Extension Mechanism

Profiles let a VVM implement a subset and let an image declare what it needs.

| Profile | Bit | State |
| :-: | :-: | :--- |
| P0 integer | 0 | built (55 opcodes) |
| P1 object | 1 | design (27 rows) |
| P2 runtime | 2 | design (28 rows) |
| PF floating point | 3 | design (14 rows) |

Rules: the mask must be non-empty; an image whose mask names a profile the VVM did not build is rejected at the `profile` check; an opcode of a profile absent from the mask is rejected even if the profile is built; P1 includes P0 semantically, so a P1 image sets bits 0 and 1. Future profiles take the next bits (4 to 15); bit assignments are never reused.

---

# 5. Image Format Evolution

| Aspect | Rule |
| :--- | :--- |
| header size | fixed at 128; the verifier rejects another `header_size`, so a larger header is a new `isa_rev` |
| flags | bits 5 and above are undefined and must be zero; a new flag needs a minor version of the VVM and is defined to be ignorable only if the spec says so; otherwise the image sets the flag and older loaders reject it by the undefined-bits rule |
| section kinds | kinds 1 to 16 are defined; a section table with more than 16 entries is rejected, so adding kinds requires a new `isa_rev` or a header extension |
| section content | opaque sections (`TYPES`, `ICHINTS`, `DBGSCOPE`, `SRC`) are defined by later revisions; until then writers must emit them only in the documented empty or absent form |
| reserved fields | zero; the verifier enforces so that a later assignment is unambiguous |
| hash definition | `content_sha256` definition is part of revision 1 and may not change |
| profile data | `HAS_PROFILE_DATA` images carry an optimization hint section; ignoring it never changes behaviour |

A dedicated container version field does not exist; the container layout is tied to `isa_rev`. Whether a separate container minor version is needed is part of R6-VVM-05.

---

# 6. Native Table and Library Interfaces

| Interface | Rule |
| :--- | :--- |
| native ids | stable, never reused (R6-VVM-07) |
| descriptor | `(id, class, argc, nret)` is interface; a change needs a new id |
| native table revision | carried in `META`, compared like `isa_rev` (R6-VVM-07) |
| library modules | the VRE versions standard modules (`vre/`); an image's dependency count and names resolve against the module path (R6-VVM-04) |
| agent interface | versioned through the `negotiate(ClientCaps)` handshake of the debug API; capabilities are additive |

---

# 7. Compatibility Rules

| Direction | Promise |
| :--- | :--- |
| backward: new VVM, old image | a VVM implementing `isa_rev = N` runs every valid image of revisions `1..N` that its built profiles cover, with identical behaviour |
| forward: old VVM, new image | refused cleanly by the header check (`isa_rev` newer than the verifier, or undefined flags, or an unbuilt profile); never partially executed |
| tool: old tool, new image | tools that parse images (`dis`, `canon`, `rehash`) refuse unknown revisions with the same rule |
| source | source-level compatibility is a VDK matter; the VVM promises only image-level compatibility |
| JIT | tier behaviour is not part of compatibility: tiers may change freely as long as results stay bit-identical |
| diagnostics | verifier payload texts are stable within a release line (tests compare them exactly); they may change only in a major version |
| exit statuses | 0..255 program statuses, 1 for trap, 65 to 67 for tool failures are stable |

Not promised: guest pointer values across arena-size changes, trace line format beyond the documented fields, timing, tier placement.

---

# 8. Deprecation and Removal

| Stage | Meaning |
| :--- | :--- |
| deprecated | still accepted; the verifier or tools may warn; documented with a replacement |
| frozen | accepted, no further changes |
| removed | a new `isa_rev` stops assigning and the byte stays reserved forever (never reused); old images remain readable only by VVMs implementing the older revision |

Removal of a profile bit or section kind follows the same rule. A removal is announced at least one minor release ahead (policy proposal, R6-VVM-05).

---

# 9. Consolidated PENDING CONVENTION List

Ids raised by the VVM set. Each is a convention that does not exist in `docs/conventions` and that this documentation set uses or proposes.

| Id | Subject | Raised in | Proposal summary |
| :--- | :--- | :--- | :--- |
| R6-VVM-01 | launcher name `vvm` and its option set | launcher file | the options of Sections 3 to 8 of the launcher file |
| R6-VVM-02 | `VVM_*` environment variables | launcher file | `VVM_OPTS`, `VVM_CAPS`, memory, tiering, module path, home |
| R6-VVM-03 | ratification of the 38 implementation-assigned opcode rows as ISA revision 1 | instruction-set file | rows marked `P` in `isa.tbl` |
| R6-VVM-04 | multi-module packaging, module path, loader delegation, run-time image | image format, loading | manifest container, resolution owned by the VRE |
| R6-VVM-05 | VVM release versioning, conformance levels, conformance suite name and terms, deprecation policy, optional container minor version | versioning, conformance | Sections 2, 7, 8 of this file; Sections 2, 13 of the conformance file |
| R6-VVM-06 | signature chain format for `SIGNED` images | image format, security | algorithm, certificate encoding, trust anchors, revocation; mandatory verification |
| R6-VVM-07 | open native table: id ranges, descriptors, class additions, table revision in `META`, replay declaration | native interface | Section 8 of the native file |
| R6-VVM-08 | numeric meaning of the three `EXC` entry kinds | exceptions file | to be fixed with the object profile |
| R6-VVM-09 | unification of launcher exit statuses (`vmtool` 65..67, trap 1) with the `vetra` CLI table | launcher, exceptions | proposed mapping table in the exceptions file |
| R6-VVM-10 | agent interface: event set, payload shapes, agent handle naming | debugging file | requirement table of the debugging file |
| R6-VVM-11 | image profile data persistence: contents of `ICHINTS` and profile-derived `OSRMAP` hints, invalidation rules | image format | to be defined with inline caches |
| R6-VVM-12 | module initializer function convention (analogue of class initialization) for the object profile | loading file | an optional initializer function named in `META`, run once in dependency order |

`R6-VVM-06` has a design in the code sealing set ([`../seal/3-container-format.md`](../seal/3-container-format.md) Section 8.1 and [`../seal/2-cryptographic-design.md`](../seal/2-cryptographic-design.md)): the `SIG` payload, algorithms (Ed25519, SHA-256), trust anchors, revocation and mandatory verification. The seal set keeps its own id series (`R7-SEAL-01` to `R7-SEAL-21`) (`R7-SEAL-07` is resolved by the VBF set); the image format needs no new `isa_rev` for it.

Existing pendings referenced but owned elsewhere (not renumbered): R2-B5-04 (interpreter directive family), R2-B1-04 (`$gc` block), R2-AFIX-03 (`allow_foreign`), the `seal_blob_max` pending of the interpreter document.

---

# 10. Release Alignment With VRE and VDK

| Product | Versioned by | Relation |
| :--- | :--- | :--- |
| VVM | VVM semantic version and `isa_rev` | independent of the other two |
| VRE | VRE version | names the VVM version range it ships; contains library versions |
| VDK | VDK version | names the `isa_rev` range its code generator emits and the VRE it targets |

Rule: a VDK release must not emit an `isa_rev` or profile that the VVM of its paired VRE does not implement; a VRE release must not ship a VVM older than the libraries require. The detailed release and support policy is in `0-index.md` and the VRE and VDK sets.

---

# 11. Migration of Images

| Situation | Procedure |
| :--- | :--- |
| image built for an older revision | runs unchanged on newer VVMs of the same major version |
| image uses an unbuilt profile | rebuild with the VDK for a supported profile mask, or run on a VVM that builds the profile |
| hand-edited image | `rehash` recomputes checksums; `canon` normalizes; `verify` confirms |
| deterministic rebuild check | rebuild from source; images must be byte identical |
| cache invalidation | verification caches key on content hash plus `isa_rev` plus verifier build |

---

# 12. Java Versioning Comparison

| Topic | Java | VVM |
| :--- | :--- | :--- |
| format version | class-file major and minor | `isa_rev` (single integer) plus `profile_mask` |
| spec editions | JVMS per Java release | the VVM set plus engine documents |
| backward compatibility | very strong: old classes run on new JVMs | same promise for valid images |
| forward refusal | `UnsupportedClassVersionError` | header-check rejection (`ERR_INTERP_BYTECODE_VERIFY`, payload `isa_rev` newer) |
| feature gating | class-file attributes | profiles and flags |
| deprecation | `@Deprecated(forRemoval)` with release timeline | staged deprecation, frozen, removed by revision |
| preview features | `--enable-preview` | profile bits marked design until built |

---

# 13. Worked Examples

## 13.1 Refusing a newer image

An image with `isa_rev = 2` on a VVM that implements revision 1 fails the `header` check with payload `header: fn=- pc=0 isa_rev is newer than this verifier 2`; no later check runs and no instruction executes.

## 13.2 Profile mismatch

An image with `profile_mask = 0x0003` (integer and object) on the current implemented machine fails the `profile` check ("profile_mask needs a profile this build does not implement"); rebuilding the program with the integer profile only makes it runnable.

---

# 14. Cross-Links

[`2-bytecode-and-vmar-image-format.md`](2-bytecode-and-vmar-image-format.md) · [`3-instruction-set-reference.md`](3-instruction-set-reference.md) · [`13-conformance-and-testing.md`](13-conformance-and-testing.md) · [`8-native-interface-and-system-call-bridge.md`](8-native-interface-and-system-call-bridge.md) · [`../engines/interpreter-engine.md`](../../engines/interpreter-engine.md)
