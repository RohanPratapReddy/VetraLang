# VBF: RELATION TO VIR, `.vmar`, MACHINE CODE AND SOURCE

- **NOTE**: This file decides **precisely** what VBF is relative to the other representations of a Vetra program: the compiler's VIR (and its private binary form `.virb`), the VVM's `.vmar` image and instruction set, native machine code and source. It justifies the decision and gives the conversion table with what is kept and what is lost at each step.
- **NOTE (sources)**: VIR levels and file kinds: [`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Sections 3.1 to 3.7 and the VDK summary [`../vdk/3-compiler-pipeline-and-bytecode-generation.md`](../vdk/3-compiler-pipeline-and-bytecode-generation.md) Section 4. `.vmar`: [`../vvm/2-bytecode-and-vmar-image-format.md`](../vvm/2-bytecode-and-vmar-image-format.md) and [`../vvm/3-instruction-set-reference.md`](../vvm/3-instruction-set-reference.md). Status: **DESIGN** for VBF; `.vmar` P0 is **IMPLEMENTED**; VIR is DOCUMENTED but the implemented compiler has no VIR (VDK 3 Section 4.4).

## Table of Contents

1. [The Candidates](#1-the-candidates)
2. [Decision: VBF Is a Profile of VIR](#2-decision-vbf-is-a-profile-of-vir)
3. [Why VBF Is Not a Superset or Source of `.vmar`](#3-why-vbf-is-not-a-superset-or-source-of-vmar)
4. [VM Lowering: VBF to `.vmar`](#4-vm-lowering-vbf-to-vmar)
5. [Position in the Pass Pipeline](#5-position-in-the-pass-pipeline)
6. [Conversion Table](#6-conversion-table)
7. [What VBF Adds Over `.virb`](#7-what-vbf-adds-over-virb)
8. [Open Points](#8-open-points)
9. [Cross-Links](#9-cross-links)
10. [DCVBF: The Recoverable Variant](#10-dcvbf-the-recoverable-variant)

---

# 1. The Candidates

| Candidate | Form | Why it was considered | Verdict |
| :--- | :--- | :--- | :--- |
| serialize VIR | SSA CFG, typed, block parameters, target-aware only at LIR | already the hub of all back ends; the lowering input already exists | **chosen** (as a profile, Section 2) |
| superset or lowering source of `.vmar` | 32-bit register words, 64-bit registers | already specified and implemented (P0) | rejected (Section 3) |
| a new stack machine | compact, easy to verify | WebAssembly and the JVM do it | rejected: costs a stack-to-SSA reconstruction in every lowering and a second verifier ([`5-function-bodies-ssa-and-control-flow.md`](5-function-bodies-ssa-and-control-flow.md) Section 3) |
| compressed source | AST or token stream | smallest to implement | rejected: re-runs the entire front end on the target, readable as source, needs the whole library source for generics and macros |
| machine code per target only | fat binary | no lowering | rejected: cannot serve an unforeseen OS or CPU |

# 2. Decision: VBF Is a Profile of VIR

**Statement.** VBF is a **canonical, target-erased, hardened serialization profile of MIR-level VIR**. "Profile" means: a defined subset of the VIR instruction catalog and type system, with additional canonical-form and erasure rules, written in a dedicated container. Reading a VBF module yields a VIR module that the compiler pipeline accepts at phase 8 (optimization) or phase 9 (instruction selection) without any further front-end work.

| Property | VIR in memory | VBF profile |
| :--- | :--- | :--- |
| level | HIR, MIR, LIR, MC | **MIR only**: monomorphic, drop elaboration explicit, unwind edges explicit, no borrow-checker facts |
| SSA form | block parameters | identical (no phi nodes) |
| instruction catalog | compilation engine 3.4 | the same names; flags that depend on the build profile are resolved into distinct operations (`add.wrap`, `add.ovf.s`, ...) ([`6-operation-set.md`](6-operation-set.md)) |
| types | `i1`..`i128`, wider multi-limb, `f16`..`f128`, `ptr<T,tierK>`, `vec`, `svec`, `struct`, `array`, `handle`, `void`, `never` | the same; no `LIR`-resolved widths; pointer size and struct layout stay abstract ([`7-target-independence-and-layout.md`](7-target-independence-and-layout.md)) |
| target data | may appear at LIR | **forbidden**: no ABI lowering, no vector width chosen for a target, no resolved `sizeof` |
| names | local names optional | erased from the core; only exports and imports keep names |
| metadata `!loc !noalias !range !nonnull !align !tier` | per instruction | semantic assertions kept as operand flags or `assume.range`; `!loc` moves to the debug sections; `!tier` is part of the pointer type |
| `dbg.value`, `dbg.declare` | instructions | removed from bodies; represented in the debug sections ([`8-debug-and-optional-sections.md`](8-debug-and-optional-sections.md)) |
| byte form | `.virb` (LEB128, content hashed, `virb_version`) | the VBF container ([`3-container-header-and-section-table.md`](3-container-header-and-section-table.md)) |

**Justification.**

1. *One representation of meaning.* The compilation engine states that "the IR is the single hub for all translations" and that every back end consumes it. A second hub would need a second verifier, a second optimizer interface and a proof of equivalence. A profile needs none of those: the VBF reader is a deserializer plus the existing VIR verifier (compilation engine 3.6) plus the VBF-specific checks of [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md).
2. *Lowering cost.* LIR construction from MIR is a pass that already exists; with VBF it runs on the receiving machine with the receiving target resolved.
3. *Determinism.* The compilation engine's determinism contract (Section 1.5: sorted maps, stable tie-breaks, committed-in-sorted-order results) applies unchanged from VBF onwards, so identical VBF plus identical lowering configuration gives identical objects.
4. *Size.* MIR carries no register allocation, no scheduling and no addressing-mode choices; these are the target-dependent expansions that make machine code and `.vmar` larger than the mid-level form for the same program.
5. *Non-readability.* MIR has lost loops, `$match`, `?`, `$await`, generics and decorators (the HIR desugarings) and all local names.

**Why MIR and not HIR or LIR.** HIR still contains generics instantiated lazily and desugarings the target would have to repeat; LIR is target-aware and cannot be shipped to another target.

# 3. Why VBF Is Not a Superset or Source of `.vmar`

| Property | `.vmar` (revision 1) | Consequence for VBF |
| :--- | :--- | :--- |
| registers | 64-bit, frame of at most 255 or 65535 registers | register allocation has been done for a virtual machine, not for the target; lowering to AArch64 (31 registers) or x86-64 (16) would have to undo it |
| word size | fixed 32-bit instruction words | operand limits (8-bit register fields) force spill-like `WIDE` forms; larger than SSA for big functions |
| types | untyped 64-bit values; kinds `I64`, `F64`, `REF`, `HANDLE`, `UNIT` derived by the verifier | struct layout, vector types, integer widths other than 64, tiers are gone; native lowering needs them |
| profiles | P0 integer implemented; P1, P2, PF design | the operations VBF must carry (vectors, atomics, `$vmem`, `$async`) mostly have no implemented opcode |
| semantics | pointers are guest arena offsets plus `0x1000` ([`../vvm/6-memory-model-vmem-heap-stacks-and-safety.md`](../vvm/6-memory-model-vmem-heap-stacks-and-safety.md)) | a native binary needs real addresses and the target pointer width |
| compactness goal | speed of interpretation | the goal of VBF is size and lowering cost |

A `.vmar` is therefore a **lowering target** of VBF, like machine code, not a source of it. A lifter `.vmar` to VBF is not defined and not planned; it would produce a *different* module than the original (all type and layout information absent) and would never reproduce a hash.

# 4. VM Lowering: VBF to `.vmar`

An optional lowering turns a VBF module into a `.vmar` image so a program can run on a VVM when no native back end exists for the host, or as the differential oracle of [`20-conformance-and-test-plan.md`](20-conformance-and-test-plan.md). It is a back end in the compilation engine's sense (it replaces instruction selection and register allocation), implemented by the bytecode generator of [`../vdk/3-compiler-pipeline-and-bytecode-generation.md`](../vdk/3-compiler-pipeline-and-bytecode-generation.md) Section 7.

| VBF concept | `.vmar` mapping |
| :--- | :--- |
| integer `iN`, `N <= 64` | one 64-bit register; narrow results are normalized with the extension opcode after operations that can leave the high bits unspecified |
| integer `iN`, `N > 64` | not lowerable in revision 1 (reject: feature `WIDEINT` unsupported by the profile mask) |
| `add.wrap`, `sub.wrap`, `mul.wrap`, bitwise, shifts, compares | the P0 opcodes of block 1, 2 and 8 (`ADD_I64`, `SUB_I64`, `MUL_I64`, `AND_I64`, `SHL`, `CMP_*`) |
| `add.ovf.*`, `*.sat.*` | P1 checked opcodes (`ADD_I64_CHK` and relatives) or open-coded compare sequences; `.sat` is open-coded |
| `udiv`, `sdiv`, `urem`, `srem` | `UDIV_I64`, `UREM_I64`, `FLOORDIV_I64`-based sequences adjusted to truncating semantics; division by zero traps (`div0`) |
| `brif`, `br`, `switch` | `JMP_COND`, `JMP`, `CMP_*_JMP`, `SWITCH_TABLE` (P1); block parameters become register moves on edges (parallel-copy elimination) |
| `ret`, `call`, `call.imp` | `RET`, `CALL_DIRECT`, `CALL_NATIVE` with the capability class of the import |
| `trap` | `TRAP` with the same reason numbers (the VBF reason byte uses the VVM trap table of [`../vvm/9-exceptions-traps-and-error-enums.md`](../vvm/9-exceptions-traps-and-error-enums.md) Section 2.1) |
| `load`, `store`, `gep` | `LOAD_MEM`, `STORE_MEM`, `LOAD_X`, `STORE_X` over the arena; abstract layout is resolved with the VVM's fixed 64-bit pointer model |
| floating point, vectors, atomics, `$async`, `$vmem` | need profiles PF, P2; not lowerable until those exist ([`../vvm/14-versioning-and-compatibility.md`](../vvm/14-versioning-and-compatibility.md) Section 4) |
| back edges | each back-edge target gets `OSR_ENTRY`; `SAFEPOINT` at calls and back edges, as the bytecode generator already does |

The VM lowering rejects a module whose required features exceed the target `profile_mask` with `ERR_COMP_UNSUPPORTED_TARGET` (`E9223`); it never silently drops an operation. The pointer-width assumption of the VM is 64 bits, so a module specialized to a 32-bit pointer width is rejected.

# 5. Position in the Pass Pipeline

Phases of [`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Section 1.4:

| Phase | Producer side (VDK) | Consumer side (VRE or VDK) |
| :-: | :--- | :--- |
| 1 to 6 | lex, parse, resolve, infer, borrow-check, expand and monomorphize | skipped entirely |
| 7 | VIR construction (HIR to MIR) | skipped (VBF reader replaces it) |
| 8 | target-independent optimization; **VBF is written after this** (at the producer's `-O` level) | optional: the consumer may run a bounded target-independent cleanup (for example constant folding of resolved layout queries) |
| 9 | not run for a VBF-only build | LIR construction with the target resolved, instruction selection, scheduling, register allocation |
| 10, 11 | not run | emission, relocation, link-edit |

Auto-vectorization is a target-width decision and belongs to the consumer; a module is written with scalar loops plus a vectorization hint ([`7-target-independence-and-layout.md`](7-target-independence-and-layout.md) Section 5).

# 6. Conversion Table

Arrows read "from the left form to the right form". **Kept** and **lost** list what information survives.

| Conversion | Kept | Lost | Reversible? |
| :--- | :--- | :--- | :--- |
| source to VBF | semantics of the program; exported and imported interface; types; control-flow structure as a CFG; ownership decisions as explicit drops; target conditionals as variants; abstract layout; explicit memory orders and arithmetic modes | comments, formatting, local and private names (unless debug sections are kept), original loop and `$match` constructs, macros and decorators (expanded), generic definitions (instantiated), `$comptime` code (evaluated), borrow-checker facts, dead code | no |
| VBF to VIR (MIR, in memory) | everything in VBF | nothing (a total, lossless deserialization) | yes: VIR to VBF to VIR is the identity on the VBF profile (test layer of [`20-conformance-and-test-plan.md`](20-conformance-and-test-plan.md)) |
| VIR (MIR) to VBF | all of the profile; metadata assertions as flags | `LIR` data if present (rejected, not erased silently); `dbg.*` moved to debug sections; local value names moved to debug sections | yes for profile-conformant VIR |
| VBF to `.virb` | everything (a re-encoding into the private cache schema) | nothing | yes |
| `.virb` to VBF | the profile subset | LIR/MC levels, non-canonical ordering (re-canonicalized), unhardened fields | partial: only MIR-level `.virb` content converts |
| VBF to LIR | all; target properties resolved here (pointer width, layout, ABI, vector legalization, memory orders mapped) | abstract layout and variants not selected | no (information about unselected variants is dropped) |
| LIR to machine code | per target | virtual registers, SSA, types | no |
| VBF to `.vmar` | the behaviour of the integer profile subset | types, layout, SSA, names; unsupported features reject | no |
| `.vmar` to VBF | n/a | n/a | not defined |
| machine code to VBF | n/a | n/a | not defined |
| VBF to source | n/a | n/a | not defined: **plain VBF is not designed for source recovery** (non-goal G2); see also [`../dcvbf/1-overview-and-goals.md`](../dcvbf/1-overview-and-goals.md) (Section 10) |
| DCVBF to source | see the DCVBF set | see the DCVBF set | the recoverable-with-certificate variant: [`../dcvbf/1-overview-and-goals.md`](../dcvbf/1-overview-and-goals.md) |
| VBF to VBF (`strip`) | the core | debug sections (full hash changes, core hash does not) | no |
| VBF to VBF (`link`) | linked closure of several modules | internal names of merged modules | no |

# 7. What VBF Adds Over `.virb`

| Aspect | `.virb` (compilation engine 3.7) | VBF |
| :--- | :--- | :--- |
| purpose | compiler cache and LTO input on one machine | shipped artifact between machines and OSes |
| determinism | cache entries must not change output bytes | one canonical encoding, hash is identity |
| target data | may include LIR | forbidden |
| trust | produced and consumed by the same compiler build | hostile input: strict verifier, resource limits |
| versioning | `virb_version`; newer major rejected with `ERR_COMP_CACHE_CORRUPT` | major, minor, required and optional features, skippable sections |
| integrity | content hash | leaf, core and full hashes bound by the seal |
| schema | not specified in the documents | specified in this set |

The two may converge: **PENDING CONVENTION (R8-VBF-01)** proposes that the private `.virb` become "VBF container, internal profile" so one reader serves both. Until accepted, `.virb` stays private and is not an interchange format.

# 8. Open Points

| Id | Point | Where |
| :--- | :--- | :--- |
| R8-VBF-01 | `.virb` schema relation to VBF | this file, Section 7 |
| R8-VBF-02 | generic (uninstantiated) code export | [`23-implementation-status-and-pending-conventions.md`](23-implementation-status-and-pending-conventions.md) |

# 9. Cross-Links

[`1-overview-and-goals.md`](1-overview-and-goals.md) · [`5-function-bodies-ssa-and-control-flow.md`](5-function-bodies-ssa-and-control-flow.md) · [`6-operation-set.md`](6-operation-set.md) · [`14-lowering-to-backends.md`](14-lowering-to-backends.md) · [`../vvm/2-bytecode-and-vmar-image-format.md`](../vvm/2-bytecode-and-vmar-image-format.md) · [`../vvm/3-instruction-set-reference.md`](../vvm/3-instruction-set-reference.md) · [`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) · [`../../engines/interpreter-engine.md`](../../engines/interpreter-engine.md)

---

# 10. DCVBF: The Recoverable Variant

Plain VBF is **not** designed for source recovery: names are erased except exports and imports, loops and `$match` are CFGs, generics are instantiated, macros are expanded, struct layout is abstract and debug sections are strippable (Section 6, [`1-overview-and-goals.md`](1-overview-and-goals.md) goal G2 and non-goal "source-recoverable form"). The sibling set **DCVBF** (Dual Conversion Vetra Bytecode Format, folder [`../dcvbf/1-overview-and-goals.md`](../dcvbf/1-overview-and-goals.md)) is the **recoverable-with-certificate variant**: it uses the same conventions and format as VBF but additionally carries what is needed to convert back to Vetra code, and the back-conversion is allowed only with a VC (a Vetra Certificate in an X.509-like format). The design contract between the two sets:

| Aspect | Rule |
| :--- | :--- |
| container | DCVBF **reuses** the VBF header, section table, `ULEB`/`SLEB` encodings, hashes and canonical-form rules unchanged |
| names | DCVBF reuses the 6-bit name pool encoding of [`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) Section 3 for identifiers; non-identifier text stays in byte pools |
| verifier | DCVBF reuses the VBF verifier ([`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md)); its extra sections add checks, they do not weaken the VBF checks |
| extension mechanism | (1) required feature bit **12** `DCV`; (2) section kinds **48 to 63** (non-core, hashed in `full_hash`); (3) the format `major.minor` of this set stays the base; DCVBF versions itself inside its own sections; (4) vendor kinds 32768 and above remain available to DCVBF if it needs `OPTIONAL` payloads |
| identity | `required_features` is part of the core hash, so a DCVBF module (bit 12 set) has a different `core_hash` from its plain projection; the plain projection obtained by removing the DCVBF sections and clearing bit 12 is a separate plain VBF module with its own hashes (the `strip` form is defined by the DCVBF set) |
| plain readers | a plain VBF reader refuses a module with `DCV` set (unknown required feature) and a module with sections 48 to 63 that are not `OPTIONAL`; it never silently drops recovery data |
| trust | recovery requires the VC; the format of the certificate and the checks belong to the DCVBF set |

This set keeps its section ids, feature bits and version rules stable so DCVBF can extend them ([`12-versioning-and-compatibility.md`](12-versioning-and-compatibility.md)).
