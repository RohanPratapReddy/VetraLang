# VBF: OVERVIEW, GOALS, NON-GOALS AND THE DOCUMENT SET

- **NOTE**: **VBF** (Vetra Bytecode Format), version **2.1** (revision of 2.0, see Section 9), is the compact, platform-independent, portable intermediate representation that Vetra ships **instead of full source code**. A sealed (signed and encrypted) binary carries a VBF module next to its machine code; the VRE on a different operating system or CPU decrypts the module, verifies it, lowers it to the local machine's binary form and installs the result, without the vendor having to store or ship the entire source tree. VBF is also the compact shareable form of libraries and the input of cross-compilation. VBF v2 is a **lowered IR with no names at all**: every entity is identified by a **uid** (an id ASSIGNED by a canonical traversal of the code and its imports), the module is an **entity table** plus a **flow table**, and text (names, comments, spellings) exists only in the recoverable sibling format DCVBF. This file states the purpose, the goals and non-goals, the core design decisions in one table and the map of the set.
- **NOTE (status)**: **nothing in this set is implemented**. Every statement about VBF is **DESIGN** (specified here, not built) unless a row says **IMPLEMENTED** about a neighbouring component (the `.vmar` ISA of `vetra/platform/vvm/interpreter`). No VBF module exists in the wild, so version 2 replaces version 1 outright (no migration, no v1 reader). Numbers are labelled **ESTIMATE** (a private experiment re-encoded the decoded `convert.vtra` module with the v2 rules; the prototype encoder must confirm or replace it), **MEASURED** (a private script on real data) or **COMPUTED** (a private script that implements the specification) wherever they appear; unlabelled "design target" numbers are never measurements.
- **NOTE (rules)**: `vetra` fences contain pure Vetra with `$xxx` syntax; VBF text dumps and byte layouts are `text` fences or tables; assembly appears only in `docs/vetra/` architecture documents; foreign-language material is tables or prose. Undefined conventions are marked **PENDING CONVENTION** with ids `R14-VBF2-nn` (version 2) or the surviving `R8-VBF-nn` (version 1 series), all listed in [`23-implementation-status-and-pending-conventions.md`](23-implementation-status-and-pending-conventions.md) Section 3. No error code is invented: registry entries are reused (see [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) Section 7). The word for an id is always **ASSIGNED**.
- **NOTE (neighbours)**: the sealing layer that encrypts and signs a VBF module is specified in [`../seal/1-overview-goals-and-threat-model.md`](../seal/1-overview-goals-and-threat-model.md); the runnable image it must not be confused with is the `.vmar` of [`../vvm/2-bytecode-and-vmar-image-format.md`](../vvm/2-bytecode-and-vmar-image-format.md); the compiler representation it serializes is VIR of [`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Section 3; the recoverable sibling that adds names and source structure on top of the same core is [`../dcvbf/1-overview-and-goals.md`](../dcvbf/1-overview-and-goals.md).

## Table of Contents

1. [Purpose](#1-purpose)
2. [Goals](#2-goals)
3. [Non-Goals](#3-non-goals)
4. [Decisions at a Glance](#4-decisions-at-a-glance)
5. [Where VBF Sits in the Platform](#5-where-vbf-sits-in-the-platform)
6. [Document Set Map](#6-document-set-map)
7. [Terms](#7-terms)
8. [Cross-Links](#8-cross-links)
9. [Revision Notes](#9-revision-notes-20-to-21-and-22)
10. [Unified 64-Bit (8-Byte) Word Framing, UVCF & Analytical DAG Pipeline](#10-unified-64-bit-8-byte-word-framing-uvcf--analytical-dag-pipeline)

---

# 1. Purpose

Machine code cannot be turned back into Vetra source reliably, and a vendor who wants a binary to run on another OS or CPU has two options: ship the full source (large, readable, intellectual-property exposure) or ship a form from which the target machine can regenerate its own binary. VBF is the second form.

| Situation | What travels | What the receiver does |
| :--- | :--- | :--- |
| sealed binary moved to another OS or CPU | machine slices for known targets plus an encrypted VBF module | decrypt, verify, lower VBF for the local target, assemble, link, install ([`15-cross-platform-recompilation-procedure.md`](15-cross-platform-recompilation-procedure.md)) |
| library published to a registry | VBF modules (and `.vlib` interface metadata) | consumers lower or link them for their own target ([`16-libraries-modules-and-linking.md`](16-libraries-modules-and-linking.md)) |
| cross-compilation | VBF produced once on the build host | the target toolchain lowers it; no source is needed on the target |
| compact exchange of compiler output | one canonical byte string per module | cache, diff, hash, attest |

# 2. Goals

| # | Goal | Consequence in the design |
| :-: | :--- | :--- |
| G1 | **smaller than source** | binary encoding with variable-length integers, implicit row order, relative operand distances, compact and immediate operation forms, no names and no formatting, optional VLZ section compression ([`11-compression-and-size-analysis.md`](11-compression-and-size-analysis.md)); MEASURED by the prototype toolchain for `convert.vtra`: the module shrinks from 3649 to 1725 bytes without compression (-52.7 percent) and to 1127 bytes with `FLOW` compressed by VLZ (-69.1 percent) |
| G2 | **not trivially readable as source** | **no names anywhere in plain VBF** (not even exports and imports), control constructs lowered to a control-flow graph, generics instantiated, macros expanded, source construct codes absent (an entity carries only a 4-bit VBF-owned kind); this is obscurity, **not** secrecy: confidentiality comes from sealing ([`21-security-considerations.md`](21-security-considerations.md)) |
| G3 | **deterministic to lower** | VBF has no undefined behaviour and no unspecified operation; a fixed lowering pass list yields byte-identical machine code ([`9-canonical-form-and-determinism.md`](9-canonical-form-and-determinism.md), [`14-lowering-to-backends.md`](14-lowering-to-backends.md)) |
| G4 | **platform independent** | pointer size, endianness, struct layout, ABI, calling convention, system calls and target intrinsics are erased or parameterized ([`7-target-independence-and-layout.md`](7-target-independence-and-layout.md)) |
| G5 | **canonical** | one logical module has exactly one byte encoding; the hash of a module is its identity, and that identity **includes the import closure** (the `core_hash` of every imported module enters through the import identity table) and no module name ([`9-canonical-form-and-determinism.md`](9-canonical-form-and-determinism.md), [`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md)) |
| G6 | **cheap to verify** | linear-time structural, type and dominance checks that reuse the VVM verifier's check families; the uid numbering is checked by recomputing the canonical traversal ([`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md)) |
| G7 | **cheap to lower** | the in-memory form after parsing is the compiler's own SSA VIR (MIR level), so the existing back ends consume it directly; block parameters are derived while reading ([`5-function-bodies-ssa-and-control-flow.md`](5-function-bodies-ssa-and-control-flow.md)) |
| G8 | **evolvable** | major and minor versions, required and optional features, skippable optional sections ([`12-versioning-and-compatibility.md`](12-versioning-and-compatibility.md)) |
| G9 | **hostile-input safe** | every length is bounded, every section size is range-checked (the section table has no offsets, so a gap or overlap cannot be written), decompression is capped ([`21-security-considerations.md`](21-security-considerations.md)) |

# 3. Non-Goals

| Non-goal | Reason |
| :--- | :--- |
| being a source-recoverable form | decompilation to readable Vetra is not a goal of plain VBF; names exist only in DCVBF, debug sections are optional and strippable and carry no names |
| carrying source construct codes | VBF stays a lowered IR with its own operation id space; the 16-bit construct codes of the owner's code tables are used only by DCVBF (node kinds of its source tree) |
| being executed directly by the VVM | the VVM runs `.vmar`; a VBF module reaches the VM only through the VM lowering of [`2-relation-to-vir-vmar-and-conversions.md`](2-relation-to-vir-vmar-and-conversions.md) Section 4 |
| being an optimizer interchange for foreign tools | LLVM bitcode export remains `--emit=llvm-ir` of the compilation engine |
| carrying target-specific optimizations | machine-dependent passes (vector width choice, register allocation, scheduling) run after lowering |
| hiding secrets | a module is plaintext structure; sealing protects it |
| replacing `.vlib` interface metadata | consumers read export surfaces from `.vlib` and `.vdep`; VBF carries code and unnamed exported uids ([`16-libraries-modules-and-linking.md`](16-libraries-modules-and-linking.md)) |
| stable ids across separately built modules | uids are meaningful only inside one link closure (the module plus the imports named by its identity table); a rebuilt dependency has a new `core_hash`, so the importer is rebuilt |
| carrying generic (uninstantiated) code | monomorphic only; see **PENDING CONVENTION (R8-VBF-02)** in [`23-implementation-status-and-pending-conventions.md`](23-implementation-status-and-pending-conventions.md) |
| per-OS system call tables | system services are imports resolved at lowering ([`7-target-independence-and-layout.md`](7-target-independence-and-layout.md) Section 7) |

# 4. Decisions at a Glance

| Decision | Choice | Where justified |
| :--- | :--- | :--- |
| architecture | `.vtra source -> VBF/DCVBF -> machine code -> execution`; VBF is the only tree-free representation between front end and back ends; the front end streams one function record at a time (working set = one function plus the symbol table) | [`24-replacing-the-syntax-tree.md`](24-replacing-the-syntax-tree.md) |
| streaming | stream form with chunks, append-only declaration index (`DIDX`), function records (`FREC`), per-function hashes, async protocol, incremental merge | [`25-streaming-merge-and-async-pipeline.md`](25-streaming-merge-and-async-pipeline.md) |
| version | `2.1` (minor bump, additive; header `minor 1`); ids below kept stable; magic unchanged (`89 56 42 46 0D 0A 1A 0A`); a v2 reader rejects major 1 and a v1 reader rejects major 2; no v1 module exists | [`12-versioning-and-compatibility.md`](12-versioning-and-compatibility.md) |
| relation to VIR | VBF is a **canonical, target-erased serialization profile of MIR-level VIR** (a **lowered IR**, owner choice A) with its own container and its own operation id space; `.virb` stays the compiler's private cache format | [`2-relation-to-vir-vmar-and-conversions.md`](2-relation-to-vir-vmar-and-conversions.md) Section 2 |
| relation to `.vmar` | **not** a superset and not derived from it; `.vmar` is produced from VBF by an optional VM lowering | same file, Section 3 |
| ids | a **32-bit uid** per entity, ASSIGNED by a canonical traversal (imports first, then roots, then discovery); an entity row stores no uid (the row index is the uid); the upper 32 bits exist only when the enumeration overflows `2^32 - 1` (feature `UID64`) | [`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md), [`9-canonical-form-and-determinism.md`](9-canonical-form-and-determinism.md) |
| entities and imports | an **entity table** (`ENTY`): functions, globals, variant sets and imports as one dense array with a 4-bit entity kind; an **import identity table** (`IMPI`): per imported module its `core_hash` and the sorted ordinals of the used exports; exports are runs of local uids | [`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) |
| names | **none in plain VBF**: no name pool, no export or import names, no struct names, no module name; target predicates use registry numbers; vendor sections use a `u32` vendor id | same file; DCVBF holds names once, keyed by uid |
| code model | **SSA with block parameters**, dense value numbering, operands as relative distances; the **flow table** (`FLOW`) has no block headers: a block ends at its terminator and block parameters are derived from the first incoming edge | [`5-function-bodies-ssa-and-control-flow.md`](5-function-bodies-ssa-and-control-flow.md) |
| operations | compact and immediate forms (`iconst.w`, immediate arithmetic, fused compare-and-branch `brcmp`, `load.n`, `store.i`, `gep.field.p`, `bounds`, `trap.if`, `sdiv.fl`, `extract`, `insert`); 223 assigned operations | [`6-operation-set.md`](6-operation-set.md) |
| container | little-endian fixed header of **96 bytes**, then a **variable-length section table** (`kind` ULEB, `flags` u8, sizes ULEB, offsets implicit); payloads byte-aligned, in ascending kind order | [`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) |
| integers | canonical (minimal) LEB128 | same file |
| stored tables | canonical **sorted or dense arrays**; no hash table is ever stored, the loader builds its own indexes | [`9-canonical-form-and-determinism.md`](9-canonical-form-and-determinism.md) |
| layout | struct layout is **abstract** (kind, alignment, declaration order); offsets and sizes are resolved at lowering; structural uniqueness merges equal structures unless `NOMINAL` is set | [`7-target-independence-and-layout.md`](7-target-independence-and-layout.md) Section 4 |
| target conditionals | function-level and global-level variant sets (entity kind `VARSET`) guarded by registry-numbered target predicates | same file, Section 6 |
| compression | section compression method 2, the codec **VLZ** (LZ77 plus adaptive range coder, normative greedy reference encoder), one stream per section; zstd stays method 1 | [`11-compression-and-size-analysis.md`](11-compression-and-size-analysis.md) |
| integrity | per-section leaf hashes over the raw payload, a **core hash** (code-bearing sections, import closure included) and a **full hash** (core plus non-core), SHA-256 | [`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md) |
| signature | **none inside VBF**; the seal manifest signs the core hash | same file, Section 4 |
| text form | `.vbfs`, lossless one-to-one with the bytes of a canonical module, in the SDO form `(sources) -> dest : op` | [`17-textual-form-vbfs.md`](17-textual-form-vbfs.md) |
| debug info | separate optional sections keyed by function uid, no names, non-core, strippable without changing the core hash | [`8-debug-and-optional-sections.md`](8-debug-and-optional-sections.md) |
| recovery | DCVBF v2 = VBF v2 plus recovery sections (kinds 48 to 63); a plain VBF reader refuses it | [`2-relation-to-vir-vmar-and-conversions.md`](2-relation-to-vir-vmar-and-conversions.md) Section 10 |

## 4.1 Size Effect (MEASURED by the prototype)

The real `convert.vtra` module (22 functions) lowered by the v2 prototype toolchain `tools_v2` (results file `.dmp/.oth/round4/v2/results.md`; checklist in [`20-conformance-and-test-plan.md`](20-conformance-and-test-plan.md)). The uncompressed numbers equal the first estimate to the byte; the two VLZ numbers were corrected by the prototype (the first estimate of 684 B and 1003 B was not reproduced).

| Quantity | v1 (measured) | v2 (MEASURED) | Change |
| :--- | -: | -: | -: |
| flow table (`BODY` / `FLOW`) | 3002 B | 1408 B | -53.1 % |
| instructions / blocks | 652 / 145 | 399 / 129 | |
| bytes per instruction | 4.60 | 3.53 | |
| name pool | 179 B | 0 B | -100 % |
| header plus section table | 208 B | 115 B | |
| file, no compression | 3649 B | 1725 B | -52.7 % |
| `FLOW` stored with VLZ | | 808 B | |
| file with `FLOW` compressed by VLZ | | 1127 B | -69.1 % |
| `demo_sum` (COMPUTED) | 297 B | 156 B | -47.5 % |

# 5. Where VBF Sits in the Platform

```text
 source (.vtra)
    |  front end, monomorphization, drop elaboration, target-independent optimizer
    v
 VIR (MIR level, in memory)  --------------------------+
    |  VBF writer (assign uids, canonicalize, encode)  |  .virb (private cache, LTO)
    v                                                  |
 VBF module (.vbf)  <-- shipped, hashed, sealed        |
    |                                                  |
    +--> VBF reader + verifier --> VIR (MIR level) <---+
    |        |  LIR construction (target resolved)
    |        v
    |     LIR -> machine IR -> object -> link -> native binary (x86-64, AArch64, ...)
    |
    +--> VM lowering --> .vmar image (VVM executes it)
```

| Product | Role |
| :--- | :--- |
| VDK | writes VBF (`vetrac emit-vbf`, proposed), inspects, verifies, diffs, links and lowers it ([`19-tooling-and-cli-commands.md`](19-tooling-and-cli-commands.md)); owns the compiler that produces it |
| VRE | reads, verifies and lowers VBF during cross-platform rematerialization; needs the lowering subset of the back ends and the VLZ decoder ([`15-cross-platform-recompilation-procedure.md`](15-cross-platform-recompilation-procedure.md) Section 2) |
| VVM | unchanged: executes `.vmar` only |
| seal | encrypts, signs and carries the module ([`../seal/1-overview-goals-and-threat-model.md`](../seal/1-overview-goals-and-threat-model.md)) |

# 6. Document Set Map

The file names of the set are unchanged by version 2.

| File | Topic |
| :-: | :--- |
| 1 | this file: purpose, goals, decisions |
| 2 | [`2-relation-to-vir-vmar-and-conversions.md`](2-relation-to-vir-vmar-and-conversions.md): VIR, `.vmar`, machine code, source; conversion table; DCVBF contract |
| 3 | [`3-container-header-and-section-table.md`](3-container-header-and-section-table.md): magic, 96-byte header, variable section table, features, LEB128 |
| 4 | [`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md): `META`, `IMPI`, types, constants, data, entity table, exports, graph rows |
| 5 | [`5-function-bodies-ssa-and-control-flow.md`](5-function-bodies-ssa-and-control-flow.md): SSA choice, flow table, blocks, edges, derived parameters, exceptions |
| 6 | [`6-operation-set.md`](6-operation-set.md): every operation, opcode, operands, result type |
| 7 | [`7-target-independence-and-layout.md`](7-target-independence-and-layout.md): what is erased or parameterized |
| 8 | [`8-debug-and-optional-sections.md`](8-debug-and-optional-sections.md): debug (no names), profile and vendor sections |
| 9 | [`9-canonical-form-and-determinism.md`](9-canonical-form-and-determinism.md): uid assignment, canonical ordering and reproducibility |
| 10 | [`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md): hashes and the seal signature |
| 11 | [`11-compression-and-size-analysis.md`](11-compression-and-size-analysis.md): compression (VLZ), size methodology, numbers |
| 12 | [`12-versioning-and-compatibility.md`](12-versioning-and-compatibility.md): versions, features, unknown sections |
| 13 | [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md): checks, limits, error reporting |
| 14 | [`14-lowering-to-backends.md`](14-lowering-to-backends.md): per-target lowering needs |
| 15 | [`15-cross-platform-recompilation-procedure.md`](15-cross-platform-recompilation-procedure.md): the VRE procedure |
| 16 | [`16-libraries-modules-and-linking.md`](16-libraries-modules-and-linking.md): modules, identity, import binding, VBF link |
| 17 | [`17-textual-form-vbfs.md`](17-textual-form-vbfs.md): the `.vbfs` syntax |
| 18 | [`18-worked-example.md`](18-worked-example.md): source, `.vbfs`, annotated hex of `demo_sum` |
| 19 | [`19-tooling-and-cli-commands.md`](19-tooling-and-cli-commands.md): proposed commands |
| 20 | [`20-conformance-and-test-plan.md`](20-conformance-and-test-plan.md): conformance and tests |
| 21 | [`21-security-considerations.md`](21-security-considerations.md): threats and limits |
| 22 | [`22-comparison-with-other-formats.md`](22-comparison-with-other-formats.md): WebAssembly, JVM, LLVM, CIL, SPIR-V |
| 23 | [`23-implementation-status-and-pending-conventions.md`](23-implementation-status-and-pending-conventions.md): status, conflicts, pending ids, integration list |
| 24 | [`24-replacing-the-syntax-tree.md`](24-replacing-the-syntax-tree.md): no whole-program tree; caveat table; new sections; size budget |
| 25 | [`25-streaming-merge-and-async-pipeline.md`](25-streaming-merge-and-async-pipeline.md): stream form, declaration index, hashes, merge, async protocol |
| 26 | [`26-inode-linked-structure.md`](26-inode-linked-structure.md): `INOD` and `ELNK` sections, inode kinds and links |
| 27 | [`27-atomic-and-vector-operations.md`](27-atomic-and-vector-operations.md): atomic operations, fences, vector types, masks and the vector operation set |
| 28 | [`28-transport-over-the-value-container.md`](28-transport-over-the-value-container.md): VBF modules, stream chunks and code segments over the network in the unified value container; threat model, message formats |

Reading order: 1, 2, 3, 4, 5, 6, 7 define the format; 9, 10, 12, 13 define its guarantees; 14, 15, 16 define its use; 17 to 20 are tooling and tests; 21 to 23 are review material. The recoverable sibling set is [`../dcvbf/1-overview-and-goals.md`](../dcvbf/1-overview-and-goals.md).

# 7. Terms

| Term | Meaning |
| :--- | :--- |
| module | the content of one `.vbf` file: entity table, pools, flow table |
| core | the sections that determine generated code (kinds below 32) |
| non-core | the strippable sections (kinds 32 and above): debug, DCVBF, vendor |
| uid | the 32-bit id of a thing, ASSIGNED as its position in the canonical enumeration of the module and its imports; in an entity table the row index is the uid and is not stored |
| `UID64` | required feature set iff the enumeration reaches `2^32`; uids are then stored as a ULEB of the 64-bit value (the upper 32 bits exist only then and are not a scope) |
| entity | a function, global, variant set or imported thing that has an entity row; carries a 4-bit VBF-owned entity kind |
| root | an entity that is kept alive on its own: the entry, every export and every `KEEP` entity; roots take the first local uids |
| import identity table (`IMPI`) | per imported module its `core_hash` (or a native namespace id) and the sorted ordinals of the used exports; lets a loader reproduce the uid assignment; a `DEP_ONLY` entry records a compile-time dependency with no entity rows |
| flow table (`FLOW`) | the section holding one body per local function entity, with no block headers; blocks end at terminators |
| derived block parameters | the parameters of a block, taken from the first incoming edge instead of being stored |
| value | an SSA value: a function parameter, a block parameter or an instruction result |
| distance | operand encoding: current value number minus the operand's value number |
| VLZ | the single codec of the platform (LZ77 plus adaptive binary range coder), section compression method 2 |
| lowering | translation from VBF (after reading it into MIR-level VIR) to a target form: LIR, machine IR, object, or `.vmar` |
| erased | a target property that VBF does not state at all |
| parameterized | a target property that VBF states symbolically and lowering resolves |
| specialized | a module that records a target assumption (pointer width or endianness) in `META` because a type or constant depends on it |
| `.vbfs` | the textual form of VBF |
| DCVBF | VBF v2 plus recovery sections (names once keyed by uid, source tree, trivia) that make back-conversion to source possible with a certificate |
| rematerialization | the seal term for rebuilding a local binary from the portable payload |

# 8. Cross-Links

[`2-relation-to-vir-vmar-and-conversions.md`](2-relation-to-vir-vmar-and-conversions.md) · [`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) · [`../dcvbf/1-overview-and-goals.md`](../dcvbf/1-overview-and-goals.md) · [`../seal/1-overview-goals-and-threat-model.md`](../seal/1-overview-goals-and-threat-model.md) · [`../vvm/2-bytecode-and-vmar-image-format.md`](../vvm/2-bytecode-and-vmar-image-format.md) · [`../vre/7-installation-upgrade-and-distribution.md`](../vre/7-installation-upgrade-and-distribution.md) · [`../vdk/3-compiler-pipeline-and-bytecode-generation.md`](../vdk/3-compiler-pipeline-and-bytecode-generation.md) · [`../../engines/compilation-engine.md`](../../engines/compilation-engine.md)

# 9. Revision Notes (2.0 to 2.1 and 2.2)

| Area | Change in 2.2 |
| :--- | :--- |
| structure | inode-linked flat arrays replace the need for any tree: new core kind 16 `INOD`, new non-core kind 41 `ELNK`; additive, no id of 2.1 changes; defined in [`26-inode-linked-structure.md`](26-inode-linked-structure.md) |

2.1 changes:

| Area | Change |
| :--- | :--- |
| architecture | no whole-program AST; streaming function-at-a-time front end; VBF is the tree-free interchange |
| container | header `minor 1`; flag bit 2 `STREAM`; features bit 16 `STRM`, bit 17 `GENI`; chunk framing for the stream form |
| sections | new core kinds 13 `DIDX`, 14 `FREC`, 15 `INST`, 31 `TRLR`; new non-core 36 `DIAG`, 37 `PERR`, 39 `DBGI`, 40 `MACX`; every existing kind and id unchanged |
| hashes | per-function `lhash` and `chash`; `core_hash` and `full_hash` rules unchanged, computed on the canonical form only |
| link | incremental merge, link-time inliner, dce, icf |
| runtime | async protocol (await by uid or hash, cancel, error propagation) |
| compatibility | a 2.0 reader accepts a canonical 2.1 module that sets no new bit; stream form and `GENI` require a 2.1 reader (unknown required feature refuses) |

# 10. Unified 64-Bit (8-Byte) Word Framing, UVCF & Analytical DAG Pipeline

Additive architectural alignment across VBF/DCVBF, the Unified Value Container Format (`UVCF`, [`../../conventions/unified-value-container-format.md`](../../conventions/unified-value-container-format.md)), and the `adv-math-calc` analytical pipeline (canonical table in `.dmp/.vbf/operational-bytecodes-v14.xlsx` `Header Classifier` & `VBF & DCVBF Spec` Tables 1 & 4–12):

1. **Unified 64-Bit (8-Byte) Word Framing**: Every unified VBF/DCVBF instruction or control word uses `[Byte 7 MSB Classifier:8 (bits[63:56]) | Bytes 6..4 Header:24 (bits[55:32]) | Bytes 3..0 Payload/IDs:32 (bits[31:0])]`:
   - **System & Control (`0x00`–`0x04`)**: `0x00` 56-bit Error Band & Diagnostics (`[0x00:8 | ns:24 | local:32]`, `err.vrg`, `ns` `0..16777215`); `0x01` Signals, Syscalls, `SIGTERM` & Interrupts (3B ~1–10 cycle Ring-0<->3 Fast-Ctrl for `__pipeline__`/`__vetragot__`/`__vctrl__` governing `n >> 10,000` serial/parallel async tasks + 4B bands/wave desc); `0x02` `$vmem` Control (`TIER_ID`, `VMEM_OP`, `SYNC_GATE`, `RESIDENCY_STATE`, `POLICY_FLAGS`, `ADDR_MODE`, `PKEY_DOMAIN`, `GOT_EPOCH_LOW4` + `[tenant:12 | extent:20]`); `0x03` Dunder Objects & Kernels Registry (70 Phase-0 `__xxx__` + CPU/GPU/TPU/VSEAL kernels); `0x04` Translational Engine (Forward Foreign->VBF/DCVBF->Machine Code, Reverse Vetra/VBF/DCVBF->Target Source->Compile & Exec).
   - **Reserved & Consolidated System Domains (`0x05`–`0x7F`)**: `0x05–0x1F` System Reserved (`27` slots); `0x20–0x24` 5 Consolidated System Domains (`0x20` Core/ALU/Control/Containers, `0x21` `D_32` Dtypes, `0x22` IO/Formatting, `0x23` Math/Science/Automata/Engines, `0x24` Fixed Constants `0x0000–0x00CF`); `0x25–0x7F` Free System Expansion (`91` slots).
   - **Dynamic & Recovery (`0x80`–`0xFF`)**: `0x80` Custom User-Defined Interrupts (`Ring-3 <-> Ring-3` + mandatory `0x80 -> 0x01` dependency chaining for `Ring-0 <-> Ring-3`); `0x81` DCVBF Comments, Docstrings, Trivia & Source-Recovery Annotations (`RTRV`/`RLIT`/`RSRC`/`RTX2`, `O(1)` strippable); `0x82` Dynamic Packages, Package Imports & Management (per-code/task; Pure Vetra, Mixed, Pure Foreign); `0x83` Dynamic Imports & Symbol Bindings (`IMPI`/`FRIT`/`RIMP`, dead-import eliminated); `0x84` Dynamic Modules & Containers (`$mod`/`$struct`/`$cls`/`$fn`/`$trait`/`$enum`/`$stmac`/`$pl`/`$ppl`/Foreign `PGLM`/`GPUM`); `0x85–0xFF` Dynamic Workspace (`27`), 3rd-Party Packages, FFI/Plugins & JIT/Ephemeral Extensions.
2. **UVCF Bulk Storage & Compression**: Large homogeneous sections (`CNST`/`DATA` bulk pools, tensors, weights, images, audio, `INOD`/`ELNK` flat DAG arrays, `RTX1`/`RTX2` text runs, `FPAY` blobs) use UVCF 8-byte header factoring (`[Count Header:32 (run_meta:16 | B:16) | Value Header:32 (mode, domain, subtype, flags, N)] + K + K * N` payload bits) with zero per-element header, `run_meta` wrappers (bit 5 `compressed=1` `[codec:16][raw_length:64][frame]` over the VVM codec catalog: Zstd, VLZ `dict_id=0/1/2`, LZ4, neural codecs with pre-allocation `raw_length` bound & `1024×` cap; bit 6 `encrypted=1`; bit 7 `sealed=1`), and `Domain 26` subtype `3` (`N = 64`) for 64-bit VBF/DCVBF word runs.
3. **`adv-math-calc` Analytical Signature & Direct DAG Pipeline**: Functions (`$fn`/`$mtd`/`$lambda`), classes/structs (`$cls`/`$struct`), `$piecewise` (domain-partition predicates + per-piece sub-expressions), `$pl`/`$ppl` (differentiable pipelines + parametric vs static tags `E6001..E6005`), `$stmac`, and `$tensor`/`$poly`/`$vec`/`$mat` emit `0x84` container words keyed to `SEMH` (`VBFsem1` `canonical_dataflow` `h7`/`h3`/`h1` + analytical signature: `D_32` domain/codomain, arity, purity, differentiability, piecewise breakpoints, algebraic properties). `GRPH(8)` + `INOD(16)` + `ELNK(41)` + `GRAD(42)` store flat pointer-free preorder DAGs and CSR adjacency as UVCF homogeneous segments so all 4 `adv-math-calc` domains build computation/rule DAGs directly from VBF/DCVBF without an AST.
