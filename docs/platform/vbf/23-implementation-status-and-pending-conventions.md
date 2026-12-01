# VBF IMPLEMENTATION STATUS, CONFLICTS, PENDING CONVENTIONS AND INTEGRATION LIST

- **NOTE**: This file records what exists and what does not, the conflicts between the VBF set and existing documents, the consolidated register of pending conventions (the version 2 ids `R14-VBF2-01` to `R14-VBF2-18`, the DCVBF v2 ids `R14-DCV2-01` to `R14-DCV2-11` that bear on this set, and the surviving or mapped ids of the older `R8-VBF-01` to `R8-VBF-26` series), the edits made to other documents, and what the seal and VDK document sets must reflect. Status marks: **IMPLEMENTED** (built and tested under `vetra/`), **DESIGN** (specified in `docs/`, not built), **PLATFORM** (defined by `docs/platform`). Numbers are labelled ESTIMATE, MEASURED or COMPUTED. Ids are ASSIGNED; this file never uses another word for it.
- **CORRECTION (2026-11-29)**: every row or note of this set that says **IMPLEMENTED** under `vetra/platform/...` refers to a tree that is not present in this repository; those entries now read **SPECIFIED, not built in this tree**. An audit of the code that does exist (`vetra/vdk/tools/vetrac`, `vetra/vdk/vre/vvm`) found no ULEB reader, no `VBFcore`/`VBFfull` hashes, no verifier checks of this specification and no DCVBF recovery sections; the seed compilers write their own `VBF1` containers (two incompatible generations). The first implementation of this specification is the main compiler.

## Table of Contents

1. [Implemented Versus Design](#1-implemented-versus-design)
2. [Conflicts With Existing Documents](#2-conflicts-with-existing-documents)
3. [Pending Conventions](#3-pending-conventions)
4. [Build Order Suggestion](#4-build-order-suggestion)
5. [Edits Made to Other Documents](#5-edits-made-to-other-documents)
6. [What the Seal Documents Must Reflect](#6-what-the-seal-documents-must-reflect)
7. [What the VDK Documents Must Cover](#7-what-the-vdk-documents-must-cover)
8. [Cross-Links](#8-cross-links)

---

# 1. Implemented Versus Design

| Component | Status | Evidence |
| :--- | :-: | :--- |
| VBF v2 format, `.vbfs`, tools, verifier, lowering driver | **DESIGN** | this set; nothing under `vetra/`; no VBF or DCVBF module exists in the wild, so version 2 replaces version 1 outright |
| the VBF writer in the compiler (uid traversal, entity and flow tables) | DESIGN | the implemented compiler has a typed tree and **no VIR** ([`../vdk/3-compiler-pipeline-and-bytecode-generation.md`](../vdk/3-compiler-pipeline-and-bytecode-generation.md) Section 4.4) |
| VLZ codec (decoder, reference encoder) and dictionary 1 | DESIGN | specified; a private reference implementation and a private dictionary generator exist outside the repository and produced the vectors of the set (COMPUTED); the generator reproduced the dictionary hash on the frozen snapshot under GNU awk and mawk and drifted on the live tree (**R14-DCV2-02**); no module under `vetra/` |
| prototype v2 toolchain (`tools_v2`: encoder, independent decoder, assembler, VLZ codec, interpreter check, DCVBF recovery sections without the encryption layer) | DESIGN (prototype outside the repository, host-only) | it reproduced the `demo_sum` file byte for byte, the seven VLZ vectors and the `convert.vtra` checklist of [`20-conformance-and-test-plan.md`](20-conformance-and-test-plan.md) (MEASURED: 1725 B, `FLOW` 1408 B, 399 instructions, 129 blocks; with VLZ `FLOW` 808 B and file 1127 B; 77 proofs, 0 failures); no module under `vetra/` |
| VIR (MIR level) | DESIGN (DOCUMENTED) | [`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Section 3 |
| `.virb` | DESIGN (DOCUMENTED) | same, Section 3.7 |
| x86-64 and AArch64 back ends as specified | DESIGN; the bootstrap primitive x86-64 and AArch64 compilers are implemented as separate assembly-rooted programs | [`../../vetra/vetra-asm-self-hosting-bootstrap.md`](../../vetra/vetra-asm-self-hosting-bootstrap.md) |
| VBF library: `GLOBAL` and `IMP_DATA` entities, `CNST`, `DATA`, `fconst`, `cref`, float operations (`fadd` to `fcvt`, `fcmp`), `fptoui` to `bitcast`, `ptrtoint`, `inttoptr` (f16, bf16, f32, f64 only) | **SPECIFIED** (not built in this tree) | `vetra/platform/vbf/{pools,operations,functions,text,verifier,link_passes}`, test `vetra/tests/platform/vbf/check_data_floats.vtra`; open: first-use order of constants and data (canonical), `f80` and `f128`, `wideint`, vectors, merge of modules with globals (V25.40) |
| VBF library: atomic operations and fences (`98` to `A9`), vector types (tag 4), vector operations (`B0` to `B9`, `100` to `157` through the `FE` prefix) with typing, text, canonical, hashes, link passes and lowering | **SPECIFIED** (not built in this tree) | `vetra/platform/vbf/functions/typing/extra.vtra`, `operations/table.vtra`, `vetra/platform/vdk/lowering/vector.vtra`, [`27-atomic-and-vector-operations.md`](27-atomic-and-vector-operations.md), tests `check_atomic_vector.vtra` and the vector layer of `vdk/lowering/run.sh` |
| VBF library: float math, number theory and complex operations (`160` to `1E8`), derivative rule table, `canonical_dataflow` and semantic hash, sections `GRAD` (42) and `SEMH` (43), hex cell reader (document 29) | implemented in `vetra/platform/vbf` (`functions/typing_math`, `operations/table`, `gradient_rules`, `link_passes/dataflow`, `grad_link`, `module_hex`) and the front end call mapping; tests `check_fmath`, `check_gradient_rules`, `check_dataflow`, `check_grad_link`, `check_module_hex`; open: lowering, loops and branches in the semantic hash, section storage in the module model (document 30 lists the domain coverage), and generalizing `SEMH`/`GRAD`/`VFIDX` analytical signature capture & DAG construction to `$cls`, `$struct`, `$piecewise`, `$pl`/`$ppl`, `$stmac`, `$tensor`/`$poly` across all 4 `adv-math-calc` domains |
| Unified 64-Bit (8-Byte) Word Framing & UVCF bulk storage | **DESIGN** | aligns VBF/DCVBF with `operational-bytecodes-v14.xlsx` (`[Classifier:8 \| Header:24 \| Payload:32]`: `0x00` 56-bit `err.vrg`, `0x01` Ring-0<->3 Fast-Ctrl, `0x02–0x04`, `0x20–0x24` 5 consolidated system domains, `0x80–0xFF` user/dynamic/DCVBF) and [`../../conventions/unified-value-container-format.md`](../../conventions/unified-value-container-format.md) (`Domain 26` subtype `3` `N=64`, 8-byte header factoring, `compressed=1` `1024×` cap) |
| `.vmar` format and the P0 integer ISA (the VM lowering target) | **SPECIFIED** (not built in this tree) | `vetra/platform/vvm/interpreter` (container, verifier, 55 P0 opcodes) |
| `.vmar` P1, P2, PF profiles | DESIGN | [`../vvm/3-instruction-set-reference.md`](../vvm/3-instruction-set-reference.md) |
| seal (signing, encryption, rematerialization) | DESIGN | [`../seal/1-overview-goals-and-threat-model.md`](../seal/1-overview-goals-and-threat-model.md) |
| `vetra` CLI | skeleton only | the scaffolding document |

Consequence: the first buildable slice is the **VM lowering of the integer subset** (VBF to `.vmar`), because its target exists; a native lowering needs the VIR-based back ends first.

# 2. Conflicts With Existing Documents

| # | Existing statement | Conflict with this set | Proposed resolution |
| :-: | :--- | :--- | :--- |
| 1 | VRE has no compiler ([`../1-platform-overview-and-layering.md`](../1-platform-overview-and-layering.md) capability matrix, [`../vre/1-runtime-contents-and-installed-layout.md`](../vre/1-runtime-contents-and-installed-layout.md)) | rematerialization needs a lowering subset in the VRE (and the VLZ decoder) | name a VRE `lowering` component (**R8-VBF-24**); the capability row "compile `.vtra` source: no" stays true |
| 2 | VDK document: a `.vmar` image "replaces cross-compilation" ([`../vdk/10-cross-compilation-and-target-matrices.md`](../vdk/10-cross-compilation-and-target-matrices.md) Section 9) | VBF is the portable form for programs the VM cannot run (full language, floats, vectors) | add VBF as the second portable path in that section |
| 3 | seal set text: "the bytecode target (`vmar`) is the universal fallback" ([`../seal/7-rematerialization-transaction.md`](../seal/7-rematerialization-transaction.md)) | `.vmar` revision 1 is the integer profile only; a module needing floats, vectors, atomics or `$async` cannot be lowered to it | state "universal fallback for modules within the VM's profile mask" |
| 4 | compilation engine: `sdiv` rounding not stated | VBF fixes truncation for `sdiv`/`srem` and adds `sdiv.fl`/`srem.fl` for floor division | **R8-VBF-11** (narrowed, Section 3.2) |
| 5 | conventions: struct auto layout "MAY reorder" and is not stable | VBF needs a fixed rule | **R8-VBF-07** |
| 6 | conventions: `UpperCamelCase` type names in examples (`InterpError`, `TargetDescriptor`) versus the owner statement that Vetra code identifiers follow strict snake case | plain VBF holds no names, so the conflict moved to the DCVBF name table, whose validated symbol set admits both; the owner default (open question Q4) is snake_case type names and `SCREAMING_SNAKE_CASE` constants | **R8-VBF-16** (mapped, Section 3.2) |
| 7 | targets list of ten has no RISC-V; the CLI `--target`, scaffolding manifest and compilation engine (`svec` to RVV) mention `riscv64` | lowering spec is a documented GAP | **R8-VBF-23** |
| 8 | `.virb` is described only as "LEB128, content-hashed" | no schema | **R8-VBF-01** |
| 9 | the compilation engine's auto-vectorization is listed among target-independent passes (Section 4.2) | VBF requires it to run after lowering | the pass is target-parameterized by `--mcpu`; the VBF producer skips it ([`7-target-independence-and-layout.md`](7-target-independence-and-layout.md) Section 5) |
| 10 | VVM image format: `SIGNED` images rejected; signature chain **R6-VVM-06** | VBF has no `SIG`; the seal manifest signs | none: consistent with the seal set |
| 11 | CLI exit table reserves `6` for checkpoint integrity | not used for VBF | **R8-VBF-22**, **R8-VBF-26** |
| 12 | compilation engine `$tier` aliases | VBF only has tiers 0 to 5 | none (aligned) |
| 13 | engines document `@pure`, `@used`, `@hot` spellings pending (**R2-B4-17**) | VBF stores semantic flags | none |
| 14 | `seal/2` Section 5.4: compression before encryption with a pinned encoder | VLZ has a normative reference encoder, so stored bytes are reproducible without a pinned library | seal text becomes "compression is VLZ with the reference encoder" (Section 6, row 8) |
| 15 | `vvm/3` and the VM lowering tables list `iaddr` and `call.imp` | both are removed in v2 (an import is an entity called with `call`) | **R14-VBF2-06** |
| 16 | `seal/9` worked example uses a placeholder payload | the real module is the 156-byte `demo_sum` of [`18-worked-example.md`](18-worked-example.md) | Section 6, row 5 |
| 17 | VC constraint `recovery_modules` matches "the module name path from `META`" ([`../dcvbf/10-recovery-authorization-rules.md`](../dcvbf/10-recovery-authorization-rules.md)) | `META` has no module name in v2 | **R14-DCV2-10** (proposed id, Section 3.3) |

# 3. Pending Conventions

The register of the version 2 redesign. Each id has a default that is applied until the owner decides; nothing is left silent.

## 3.1 Version 2 Ids (`R14-VBF2-nn`)

| Id | Question | Default applied | Where |
| :--- | :--- | :--- | :--- |
| R14-VBF2-01 | the order of roots inside the root block (producer order) is not canonical; should the canonical check also fix it (for example sort exports by first use in the source)? | producer order, membership checked only | [`9-canonical-form-and-determinism.md`](9-canonical-form-and-determinism.md) |
| R14-VBF2-02 | `str` and slices: scalarization is a producer contract; should VBF gain a `slice` type? | scalarization contract, no slice type | [`7-target-independence-and-layout.md`](7-target-independence-and-layout.md) |
| R14-VBF2-03 | congruent block parameters beyond equal key vectors (partition refinement) in the canonical check | equal key vectors only | [`5-function-bodies-ssa-and-control-flow.md`](5-function-bodies-ssa-and-control-flow.md) |
| R14-VBF2-04 | identity of a compile-time dependency (`DEP_ONLY`) when the imported source has no v2 module yet | the encoder prints a stand-in and flags it; the real value is the imported module's `core_hash` | [`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) |
| R14-VBF2-05 | stable plugin interface descriptor for dynamically loaded modules (host and plugin ids differ) | load-time map from `IMPI` and `EXPT` ordinals | [`16-libraries-modules-and-linking.md`](16-libraries-modules-and-linking.md) |
| R14-VBF2-06 | whether the removal of `iaddr` and `call.imp` also affects the `vvm` `.vmar` lowering tables | removed; `vvm/3` to be updated | [`2-relation-to-vir-vmar-and-conversions.md`](2-relation-to-vir-vmar-and-conversions.md) |
| R14-VBF2-07 | a preset dictionary for binary sections (types, entity rows, flow) | none; `dict_id 0` | [`11-compression-and-size-analysis.md`](11-compression-and-size-analysis.md) |
| R14-VBF2-08 | pointee-derived compact forms (`load.n`, `gep.field.p`, ...) change the "pointers are cast-free" rule (adds `ptrcast`); the owner may veto this item (cost if vetoed: the savings of steps 3 and 4 of the measured ablation, 190 + 62 = 252 bytes in `convert`, [`18-worked-example.md`](18-worked-example.md) Section 8.5, MEASURED; the contract estimate was about 200) | applied | [`6-operation-set.md`](6-operation-set.md) |
| R14-VBF2-09 | namespace ids of native tables (`NATIVE` identities) and the numbers of the design capability classes (maps R8-VBF-09) | `u32` namespace id, registry owned by the VVM native table owner | [`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) |
| R14-VBF2-10 | registries for `TREQ` (arch, os, env, vendor, feature ids) | proposed starting table (arch 1 `x86_64` .. 8 `s390x`, os 1 `linux` .. 5 `none`, env 1 `gnu` .. 4 `none`, vendor 1 `pc` .. 3 `unknown`) | [`7-target-independence-and-layout.md`](7-target-independence-and-layout.md) |
| R14-VBF2-11 | `DBGS` byte layout (maps R8-VBF-18) | unchanged pending; no names inside | [`8-debug-and-optional-sections.md`](8-debug-and-optional-sections.md) |
| R14-VBF2-12 | vendor id registry for kinds 32768 to 65535 (maps R8-VBF-21) | `u32` vendor id, registry pending | [`12-versioning-and-compatibility.md`](12-versioning-and-compatibility.md) |
| R14-VBF2-13 | retire or keep the `KERNEL` function flag (maps R8-VBF-10) | reserved bit | [`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) |
| R14-VBF2-14 | `stmac.step` and graph rows: operand details beyond `u v v`, state payload types (the remainder of R8-VBF-13) | `u v v`; the other domain operations keep their R8-VBF-13 status | [`6-operation-set.md`](6-operation-set.md) |
| R14-VBF2-15 | whether `bounds` should also exist with a signed index (a negative index is already out of bounds when converted unsigned) | unsigned only | [`6-operation-set.md`](6-operation-set.md) |
| R14-VBF2-16 | field naming of the `ENTY` flag byte for entity kinds 3 to 7 (reserved) | refused | [`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) |
| R14-VBF2-17 | engine-side consequence of nameless modules for `$typeid`: the compilation engine Section 9.3 must state that the `hash_id` of a type is computed by the front end and handed to the back end as constant data | the front end computes it and carries it as an 8-byte constant | [`16-libraries-modules-and-linking.md`](16-libraries-modules-and-linking.md) |
| R14-VBF2-18 | the export set of a source without `$export` (found by the prototype, erratum ERR-5; the facade rule would export all 22 functions of `convert.vtra`, the checklist has 19 exports and 3 helpers) | every function whose source name does not start with `clib_` is exported, in source order; **the owner must state the final rule** | [`18-worked-example.md`](18-worked-example.md) |

## 3.2 Older Ids: Surviving, Mapped, Resolved (`R8-VBF-nn`)

| Id | Subject | Status in version 2 | Where |
| :--- | :--- | :--- | :--- |
| R8-VBF-01 | relation of the private `.virb` schema to VBF (one reader for both?) | survives | [`2-relation-to-vir-vmar-and-conversions.md`](2-relation-to-vir-vmar-and-conversions.md) |
| R8-VBF-02 | export of generic (uninstantiated) code; a generic profile of MIR | survives | [`16-libraries-modules-and-linking.md`](16-libraries-modules-and-linking.md) |
| R8-VBF-03 | how the front end exposes target-dependent `$comptime` values to the emitter | survives | [`7-target-independence-and-layout.md`](7-target-independence-and-layout.md) |
| R8-VBF-04 | block-level target conditionals (v2 outlines to function variants) | survives | same |
| R8-VBF-05 | carrying move and drop facts so an independent re-check is possible | survives | [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) |
| R8-VBF-06 | a dedicated VBF error enum and band in the registry | survives | same |
| R8-VBF-07 | deterministic field order for `@repr(auto)` structs (descending alignment, ties by declaration) | survives | [`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) |
| R8-VBF-08 | typed data blobs (byte-order-neutral tables) | survives | same |
| R8-VBF-09 | numbers of the design capability classes (network, process, foreign, environment) | mapped to **R14-VBF2-09**; depends on **R6-VVM-07** | same |
| R8-VBF-10 | `KERNEL` function flag and launch contract for device entry functions | mapped to **R14-VBF2-13** | same; [`14-lowering-to-backends.md`](14-lowering-to-backends.md) |
| R8-VBF-11 | rounding of `sdiv` and `srem` in the compilation engine | narrowed: `sdiv.fl` and `srem.fl` add floor division (finding F19); the rounding of plain `sdiv`/`srem` stays to be stated in the compilation engine | [`6-operation-set.md`](6-operation-set.md) |
| R8-VBF-12 | misaligned atomic access behaviour | survives | same |
| R8-VBF-13 | operand typing of `buf.*`, `stmac.step`, `chan.*`, `routine.*` | `stmac.step` closed as `u v v` (graph index, state pointer, event); the rest mapped to **R14-VBF2-14** | same |
| R8-VBF-14 | rounding modes and `$fenv` environment operations | survives | same |
| R8-VBF-15 | `$const_time` regions and `secret` qualification | survives | same; [`21-security-considerations.md`](21-security-considerations.md) |
| R8-VBF-16 | exact casing categories and treatment of sigil-prefixed special names | mapped: plain VBF has no names; the casing rule concerns the DCVBF name table (validated symbol set `[A-Za-z0-9_]+`); partly resolved by [`naming-and-identifiers.md`](../../conventions/naming-and-identifiers.md); open: R11-NAME-01..03 | [`../dcvbf/6-recovery-payload-sections.md`](../dcvbf/6-recovery-payload-sections.md) |
| R8-VBF-17 | mangling of monomorphized instance names and the 255-symbol limit | resolved by removal: plain VBF stores no names; instantiations are not stored in DCVBF either (R14-DCV2-07 covers expansion texts); the 255-byte rule moved to the DCVBF name table | [`../dcvbf/3-inventory-of-recovered-information.md`](../dcvbf/3-inventory-of-recovered-information.md) |
| R8-VBF-18 | byte layout of `DBGS` | mapped to **R14-VBF2-11** | [`8-debug-and-optional-sections.md`](8-debug-and-optional-sections.md) |
| R8-VBF-19 | byte-level structural type serialization for `typehash` and the interface hash | **resolved**: `typehash` over the canonical structural serialization `S(t)` and the nameless uid-ordered interface hash are defined | [`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md) |
| R8-VBF-20 | shared compression dictionaries, whole-file wrapper, delta form | narrowed: dictionaries 1 and 2 exist for DCVBF text (VLZ `dict_id`); binary dictionary is **R14-VBF2-07**; whole-file wrapper and delta form survive | [`11-compression-and-size-analysis.md`](11-compression-and-size-analysis.md) |
| R8-VBF-21 | registry of vendor section identifiers | mapped to **R14-VBF2-12** | [`12-versioning-and-compatibility.md`](12-versioning-and-compatibility.md) |
| R8-VBF-22 | exit statuses `65` and `67` for a VBF-aware VM tool; `vvm vbf-verify` | survives | [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) |
| R8-VBF-23 | RISC-V lowering specification and target entry | survives | [`14-lowering-to-backends.md`](14-lowering-to-backends.md) |
| R8-VBF-24 | VRE `lowering` component in the installed layout and slim profiles | survives (the VLZ decoder joins the component) | [`15-cross-platform-recompilation-procedure.md`](15-cross-platform-recompilation-procedure.md) |
| R8-VBF-25 | `pkg.lock` hash for VBF-distributed dependencies | narrowed: the module identity is its `core_hash` including the import closure; the lock-file field remains | [`16-libraries-modules-and-linking.md`](16-libraries-modules-and-linking.md) |
| R8-VBF-26 | command names, options, JSON schema and exit mappings of the `vbf` tools | survives | [`19-tooling-and-cli-commands.md`](19-tooling-and-cli-commands.md) |

The pending ids of other sets that this set depends on: **R6-VVM-04** (multi-module packaging), **R6-VVM-05** (platform versioning), **R6-VVM-06** (signature chain, resolved by the seal set), **R6-VVM-07** (open native table), **R6-VVM-12** (module initializer), **R2-B4-17** (attribute spellings).

## 3.3 Ids of the DCVBF Set That Touch This Set

The recoverable sibling set [`../dcvbf/`](../dcvbf/1-overview-and-goals.md) keeps the series `R14-DCV2-nn` for version 2 and the surviving `R10-DCV-nn` ids ([`../dcvbf/19-status-licensing-and-pending-conventions.md`](../dcvbf/19-status-licensing-and-pending-conventions.md)). Those that bear on VBF are cited here; none changes a rule of the VBF core.

| Id | Subject | Effect on this set |
| :--- | :--- | :--- |
| R14-DCV2-01 | node-kind registry: the schema is the 16-bit codes of the owner's tables (Parts I to III); attribute value types final for 2.0 (narrows R10-DCV-01) | none (recovery sections only) |
| R14-DCV2-02 | freezing dictionary 1 (tag the std snapshot, publish `dict1.bin` with its SHA-256, confirm the generator under another awk) | the dictionary is part of the format version; VLZ `dict_id 1` and `2` are defined in [`11-compression-and-size-analysis.md`](11-compression-and-size-analysis.md); the prototype confirmed the generator under GNU awk 5.3.2 and mawk 1.3.4 (byte-identical output on the frozen snapshot) and showed the drift on the live tree, so the snapshot must still be tagged |
| R14-DCV2-03 | one text stream or two (tier boundary) | none for VBF; the default is two streams (`RTX1`, `RTX2` with `dict_id 2`) |
| R14-DCV2-04 | `fmt_ident` text and `temp_origin` registry (maps R10-DCV-02, R10-DCV-03) | **closed 2026-12-01** (`vfmt::0:0:0`; the registry is in `../dcvbf/6-recovery-payload-sections.md`); none for VBF; the `vetra fmt` identity is a VDK item ([`../vdk/9-documentation-formatting-and-lint-tools.md`](../vdk/9-documentation-formatting-and-lint-tools.md)) |
| R14-DCV2-05 | NUL inside a source file: refused at emission | none |
| R14-DCV2-06 | `RAST` size: a frequency-ordered construct code table | none |
| R14-DCV2-07 | `RIMP` and `RAST` texts of generic and macro expansions (maps R10-DCV-06) | none |
| R14-DCV2-08 | measured size of `RAST` and `RMAP` for `convert.vtra` | **answered by the prototype**: `RAST` 9238 B raw and 1600 B with inner VLZ, `RMAP` 1475 and 1033 B; all recovery sections 12,566 B raw and 4299 B with inner VLZ (the prototype results file prints 5751, which wrongly adds the 1452 B per-instruction `RMAP` variant; [`../dcvbf/16-test-vectors-and-worked-example.md`](../dcvbf/16-test-vectors-and-worked-example.md) Section 7) |
| R14-DCV2-09 | `ast_schema` id registry beyond 1 and `0x7F` | none |
| R14-DCV2-10 | **proposed here, not yet in the format contract**: how the VC constraint `recovery_modules` is matched now that `META` carries no module name | see [`../dcvbf/10-recovery-authorization-rules.md`](../dcvbf/10-recovery-authorization-rules.md) Section 4 |
| R14-DCV2-11 | the rules the prototype had to choose for the recovery tables (erratum ERR-9 to ERR-11): which core value uid names a source variable, the source-only roles of constants and merged struct names, the registry codes for compound assignment, `imp_ref` and the one-line block flag, and the meaning of an `RMAP` row | the prototype rules (lowest numbered live value; assignment node with an operator attribute; rows where the origin statement changes); **the owner must state the final rule** ([`../dcvbf/19-status-licensing-and-pending-conventions.md`](../dcvbf/19-status-licensing-and-pending-conventions.md) Section 2.1) |
| R10-DCV-07 | file extensions (`.dcvbf`, `.vc`, `.vcsr`, `.vrl`) | `.vbf` stays valid for a DCVBF module because the format identity is bit 12 |
| R10-DCV-12 | registration of `VcError` and `DcvbfError` bands | check 18 failures use `DcvbfError` ([`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) Section 7) |
| R10-DCV-13 | CLI transcription | `vbf strip` refuses bit 12; `vbf lower` and `vbf verify` accept DCVBF ([`19-tooling-and-cli-commands.md`](19-tooling-and-cli-commands.md)) |

# 4. Build Order Suggestion

| Step | Deliverable | Depends on |
| :-: | :--- | :--- |
| 1 | `ULEB`/`SLEB`, container reader (96-byte header, variable section table), VLZ decoder with the vector table, leaf, core and full hash checks, `vbf hash`/`inspect` | none |
| 2 | the uid traversal, `META`, `IMPI`, `TYPS`, `ENTY`, `EXPT`; verifier checks 1 to 8 (including `ident`); `.vbfs` for declarations; the `demo_sum` file of [`18-worked-example.md`](18-worked-example.md) byte for byte | step 1 |
| 3 | the flow table (derived block parameters, edges), checks 9 to 16, `dis`/`asm`, the golden worked example, the `convert.vtra` checklist | steps 1, 2 |
| 4 | canonical writer from a hand-built in-memory VIR (uid assignment, compact and immediate forms, VLZ reference encoder); `canon`, `strip`, `diff` | step 3 |
| 5 | VM lowering (VBF to `.vmar`, integer subset) and the differential layer against the interpreter | step 3, the implemented interpreter |
| 6 | VBF emission from the compiler once VIR exists | the compilation engine's VIR |
| 7 | native lowering for x86-64 and AArch64; `link`; the rematerialization hook of the seal agent | step 6, the back ends, the seal set |

# 5. Edits Made to Other Documents

| Document | Edit |
| :--- | :--- |
| [`../0-index.md`](../0-index.md) | added a `vbf` section (planned file list and reading note) |
| [`../1-platform-overview-and-layering.md`](../1-platform-overview-and-layering.md) | added a short `vbf` subsection to the source-to-execution flow and the containment note |
| [`../vvm/2-bytecode-and-vmar-image-format.md`](../vvm/2-bytecode-and-vmar-image-format.md), [`../vvm/4-loading-linking-verification-and-initialization.md`](../vvm/4-loading-linking-verification-and-initialization.md) | see-also lines |
| [`../vre/1-runtime-contents-and-installed-layout.md`](../vre/1-runtime-contents-and-installed-layout.md), [`../vre/2-launcher-command-line-and-environment.md`](../vre/2-launcher-command-line-and-environment.md), [`../vre/7-installation-upgrade-and-distribution.md`](../vre/7-installation-upgrade-and-distribution.md) | see-also lines |
| [`../../engines/compilation-engine.md`](../../engines/compilation-engine.md), [`../../engines/interpreter-engine.md`](../../engines/interpreter-engine.md) | see-also lines |
| [`2-relation-to-vir-vmar-and-conversions.md`](2-relation-to-vir-vmar-and-conversions.md), [`3-container-header-and-section-table.md`](3-container-header-and-section-table.md), [`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md), [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md), [`19-tooling-and-cli-commands.md`](19-tooling-and-cli-commands.md) | reconciliation with the DCVBF set: folder links point at the DCVBF entry file, check 18 `recovery`, strip refusal, DCVBF accepted by `lower` and `verify`, kinds 48 to 63 link (kinds 58 and 59 are new in v2) |

Version 2 touches the other platform documents that mention VBF structure (the platform index and layering text, `seal` 1 to 10 and the VC files where they cite VBF sections by name, `vre` 1, 2, 3, 5, 6, 7, 9, `vdk` 1 to 4, 8, 10, 12 to 15, `vvm` 2, 4, 14, the CLI documents, the engine documents, `conventions/naming-and-identifiers.md` and `error-handling-and-diagnostics.md`, and two std hash and lint libraries for `core_hash` naming). Those edits belong to the owners of those documents; this file lists none of them as done.

Not edited by this set: anything under `vetra/` or `.dmp`.

# 6. What the Seal Documents Must Reflect

| # | Seal document | Required change |
| :-: | :--- | :--- |
| 1 | `3-container-format.md` tag `0011`, field `vbf_endian` | use the final encoding: `0` little, `1` big, **`2` not specialized** (the seal currently uses `0` for "not specialized"); `vbf_ptr_width` keeps `0` = not specialized; both values are read from `META` (endian packed in `pof`, width in `ptr_width`) |
| 2 | `7-rematerialization-transaction.md` cache key | the key input named `vbf_sha256` is the module's **`core_hash`** (`vbf_core_hash`), which now includes the import closure |
| 3 | `7-rematerialization-transaction.md` T5 | "the bytecode target (`vmar`) is the universal fallback" holds only for modules within the VM profile mask (file 2 Section 4, file 14) |
| 4 | `6-verification-pipeline-and-error-codes.md` V9 and V14 | rename "VBF `feature_flags`" to `required_features` (and mention `optional_features`); V14 order: container check first (96-byte header, section table arithmetic), then recompute `core_hash` and `full_hash`, compare three values, then the VBF verifier at the **safe** level; VBF rule ids are `Vnn.nn` ([`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) Section 6) |
| 5 | `9-test-vectors-and-worked-example.md` | the placeholder payload becomes the **real 156-byte `demo_sum` v2 module** of [`18-worked-example.md`](18-worked-example.md) (COMPUTED) with `vbf_core_hash = fe299cd4fc32ee46594931a2c0535b509cffd9b0b605ebafc91c972af04068c3`, `vbf_full_hash = c1e03789c134cd7ae26b82292e5e237e8173e3208cde2bcbf9d66e2d30d5b5d4`, `vbf_raw_size = 156`, `vbf_required_features = 0`, `vbf_ptr_width = 0`, `vbf_endian = 2`; the interface hash is now defined (uid-ordered, nameless, R8-VBF-19 closed) and is computed by the prototype |
| 6 | `3-container-format.md` tag `0011` fields | `vbf_major`, `vbf_minor` are `2`, `0`; `vbf_required_features` gains bits 13 `GRAPH`, 14 `VLZ`, 15 `UID64` with the early refusal rule unchanged; `vbf_interface_hash` is the v2 definition; no `SIG` section is added to VBF; the seal never needs to read VBF internals except the header and `META` |
| 7 | `3-container-format.md` tag `0017` | layout (74 bytes) unchanged; `dcvbf_major` `2`, `dcvbf_minor` `0`; `dcvbf_required_features` copies the module header word; `dcvbf_extra_hash` covers the two new text sections `RTX1` and `RTX2` through kinds 58 and 59 ([`../dcvbf/11-relation-to-sealing.md`](../dcvbf/11-relation-to-sealing.md)) |
| 8 | `2-cryptographic-design.md` Section 5.4 and the compression order | compress VBF sections **before** encryption (ciphertext is incompressible); the codec is VLZ with the normative reference encoder, so the plaintext frame bytes are reproducible and the pinned-library dependency disappears |
| 9 | toolchain identity | VBF carries **no producer string** and **no module name**; the compiler build id belongs in the manifest only |
| 10 | debug payload | debug sections are in VBF kinds 32 and above (keyed by function uid, no names); the seal's `DEBUG_SYMBOLS` section can instead carry a separate debug-only module that the seal binds with `vbf_full_hash` |
| 11 | `10-conformance-failure-modes-and-pending.md` R7-SEAL-07 | resolved by this set: sections, verify and lower entry points ([`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md), [`14-lowering-to-backends.md`](14-lowering-to-backends.md)), feature flags ([`3-container-header-and-section-table.md`](3-container-header-and-section-table.md)), version rules ([`12-versioning-and-compatibility.md`](12-versioning-and-compatibility.md)) |
| 12 | file name of the VBF entry | `../vbf/1-overview-and-goals.md` (exists) |

# 7. What the VDK Documents Must Cover

| VDK file | Required content about VBF |
| :--- | :--- |
| `2-tool-catalog-and-command-line-reference.md` | the tools of [`19-tooling-and-cli-commands.md`](19-tooling-and-cli-commands.md): `vetrac emit-vbf`, `--emit=vbf`, `vetra vbf inspect|verify|dis|asm|canon|strip|hash|link|diff|patch|lower|upgrade`, the `--compress=vlz` option; mark them PENDING until the CLI owner accepts **R8-VBF-26** |
| `3-compiler-pipeline-and-bytecode-generation.md` | the VBF writer between phases 8 and 9 (uid assignment, entity and flow table construction); the MIR-level profile; the VM lowering as a back end beside the native ones; relation to `.virb` |
| `4-assembler-linker-and-image-tools.md` | artifact kinds `.vbf` and `.vbfs` in the artifact table; `canon`, `strip`, `link`, `hash` as image-class tools for VBF; fuzz and reject-corpus practice for the VBF reader |
| `1-contents-and-installed-layout.md` | the standard library installed **as VBF** for cross-lowering (VDK) in addition to lowered objects; the VBF lowering component |
| `10-cross-compilation-and-target-matrices.md` | VBF as the second portable path (Section 9 currently says `.vmar` replaces cross-compilation); `--target` for `vetra vbf lower`; the RISC-V GAP (**R8-VBF-23**) |
| `12-bootstrap-and-reproducible-builds.md` | VBF output in the determinism gate (Stage 2 and Stage 3 must emit identical VBF, including the uid numbering and, with the VLZ reference encoder, identical stored bytes); `core_hash` as an attestation input |
| `8-test-benchmark-and-fuzz-tools.md` | fuzz targets for the VBF reader, the VLZ decoder and the `.vbfs` parser; the layers of [`20-conformance-and-test-plan.md`](20-conformance-and-test-plan.md) |
| `13-implementation-status-and-build-plan-modules.md` | a module for the VBF library, verifier and tools, and the build order of Section 4 |
| `14-jdk-comparison.md` | `jlink`/`jmod`-like role of `vbf link`; `javap` role of `vbf dis` |

# 8. Cross-Links

[`1-overview-and-goals.md`](1-overview-and-goals.md) · [`2-relation-to-vir-vmar-and-conversions.md`](2-relation-to-vir-vmar-and-conversions.md) · [`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md) · [`15-cross-platform-recompilation-procedure.md`](15-cross-platform-recompilation-procedure.md) · [`19-tooling-and-cli-commands.md`](19-tooling-and-cli-commands.md) · [`../dcvbf/19-status-licensing-and-pending-conventions.md`](../dcvbf/19-status-licensing-and-pending-conventions.md) · [`../seal/1-overview-goals-and-threat-model.md`](../seal/1-overview-goals-and-threat-model.md) · [`../0-index.md`](../0-index.md)
