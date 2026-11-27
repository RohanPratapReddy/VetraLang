# VBF: RELATION TO VIR, `.vmar`, MACHINE CODE AND SOURCE

- **NOTE**: This file decides **precisely** what VBF is relative to the other representations of a Vetra program: the compiler's VIR (and its private binary form `.virb`), the VVM's `.vmar` image and instruction set, native machine code and source. It justifies the decision and gives the conversion table with what is kept and what is lost at each step.
- **NOTE (version 2)**: this file describes VBF **2.0**: a lowered IR with **no names**, an entity table and a flow table, ids ASSIGNED as uids, and import identity in the module identity. Nothing from version 1 survives except where a row says so; no v1 module exists. Numbers are ESTIMATE, MEASURED or COMPUTED as labelled.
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
11. [Unified 64-Bit Framing, UVCF Storage, and Analytical DAGs (Additive)](#11-unified-64-bit-framing-uvcf-storage-and-analytical-dags-additive)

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
| names | local names optional | **none**: no local, private, export, import, struct or module name exists in the module; every entity is a uid ([`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md)); names live only in DCVBF |
| entities | symbols with names, linkage by name | **entity table**: functions, globals, variant sets and imports are rows of one dense array; the row index is the uid; an entity carries a 4-bit VBF-owned entity kind, never a source construct code (many source constructs lower to one entity: `$fn`, methods, lambdas, closures and `$stmac` state handlers all become a function) |
| imports and linking | resolved by name | resolved by an **import identity table**: the imported module's `core_hash` plus the ordinals of the used exports; the import closure is part of the module identity |
| control flow rows | instructions with block headers | **flow table**: no block headers, no instruction counts; a block ends at its terminator; block parameters are derived from the first incoming edge |
| operation ids | VIR instruction catalog | VBF's own operation id space (223 assigned operations) with compact and immediate forms; source construct codes are used only by DCVBF |
| metadata `!loc !noalias !range !nonnull !align !tier` | per instruction | semantic assertions kept as operand flags or `assume.range`; `!loc` moves to the debug sections; `!tier` is part of the pointer type |
| `dbg.value`, `dbg.declare` | instructions | removed from bodies; represented in the debug sections ([`8-debug-and-optional-sections.md`](8-debug-and-optional-sections.md)) |
| byte form | `.virb` (LEB128, content hashed, `virb_version`) | the VBF container ([`3-container-header-and-section-table.md`](3-container-header-and-section-table.md)) |

**Justification.**

1. *One representation of meaning.* The compilation engine states that "the IR is the single hub for all translations" and that every back end consumes it. A second hub would need a second verifier, a second optimizer interface and a proof of equivalence. A profile needs none of those: the VBF reader is a deserializer plus the existing VIR verifier (compilation engine 3.6) plus the VBF-specific checks of [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md).
2. *Lowering cost.* LIR construction from MIR is a pass that already exists; with VBF it runs on the receiving machine with the receiving target resolved.
3. *Determinism.* The compilation engine's determinism contract (Section 1.5: sorted maps, stable tie-breaks, committed-in-sorted-order results) applies unchanged from VBF onwards, so identical VBF plus identical lowering configuration gives identical objects.
4. *Size.* MIR carries no register allocation, no scheduling and no addressing-mode choices; these are the target-dependent expansions that make machine code and `.vmar` larger than the mid-level form for the same program.
5. *Non-readability.* MIR has lost loops, `$match`, `?`, `$await`, generics and decorators (the HIR desugarings) and all local names; VBF v2 additionally stores no export, import or type name, so even the interface of a module is a list of anonymous uids with structural types.
6. *Lowered IR, not source constructs (owner choice A).* The owner weighed a VBF that carries source constructs (`$while`, `$match`, `$pipeline`) against a lowered IR with its own operation id space. Source constructs would force the VRE to host a full middle end, would make verification check source-level semantics, and would leave a nameless but structure-preserving tree that is far easier to recover as code, weakening the intellectual-property goal. The lowered IR keeps target independence and the existing verifier; the 16-bit construct codes of the code tables appear only in DCVBF.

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
| `ret`, `ret.void`, `ret.i`, `call` | `RET`, `CALL_DIRECT`; a `call` whose callee is an `IMP_NATIVE` entity becomes `CALL_NATIVE` with the capability class of that entity (v2 has no separate `call.imp`; an imported function is an entity called with `call`) |
| compact and immediate forms (`iconst.w`, `.i` arithmetic, `brcmp`, `bounds`, `trap.if`, `load.n`, `store.n`, `store.i`, `gep.*.p*`, `extract`, `insert`, `ptrcast`, `sdiv.fl`, `srem.fl`) | expanded by the lowering into the register sequences the target needs: the fused compare-and-branch splits into compare plus branch, `bounds` and `trap.if` into compare plus conditional `TRAP` with the reason byte, immediates into constant loads or immediate forms, floor division into the truncating sequence plus adjustment; whether `vvm/3` lists tables for removed v1 forms (`iaddr`, `call.imp`) is **PENDING CONVENTION (R14-VBF2-06)** |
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
| source to VBF | semantics of the program; the exported interface as unnamed uids with structural types; the imported interface as identity plus used ordinals; types (structurally merged unless `NOMINAL`); control-flow structure as a CFG; ownership decisions as explicit drops; target conditionals as variants; abstract layout; explicit memory orders and arithmetic modes | **every name** (local, private, export, import, struct, module), comments, formatting, source construct kinds, original loop and `$match` constructs, macros and decorators (expanded), generic definitions (instantiated), `$comptime` code (evaluated), nominal distinctness of equal-structure types, borrow-checker facts, dead code | no |
| VBF to VIR (MIR, in memory) | everything in VBF | nothing (a total, lossless deserialization; block parameters are derived while reading) | yes: VIR to VBF to VIR is the identity on the VBF profile (test layer of [`20-conformance-and-test-plan.md`](20-conformance-and-test-plan.md)) |
| VIR (MIR) to VBF | all of the profile; metadata assertions as flags | `LIR` data if present (rejected, not erased silently); `dbg.*` moved to debug sections (no names); local value names dropped | yes for profile-conformant VIR |
| VBF to `.virb` | everything (a re-encoding into the private cache schema) | nothing | yes |
| `.virb` to VBF | the profile subset | LIR/MC levels, non-canonical ordering (re-canonicalized), unhardened fields | partial: only MIR-level `.virb` content converts |
| VBF to LIR | all; target properties resolved here (pointer width, layout, ABI, vector legalization, memory orders mapped) | abstract layout and variants not selected | no (information about unselected variants is dropped) |
| LIR to machine code | per target | virtual registers, SSA, types | no |
| VBF to `.vmar` | the behaviour of the integer profile subset | types, layout, SSA, names; unsupported features reject | no |
| `.vmar` to VBF | n/a | n/a | not defined |
| machine code to VBF | n/a | n/a | not defined |
| VBF to source | n/a | n/a | not defined: **plain VBF is not designed for source recovery** and has no names at all (non-goal G2); see also [`../dcvbf/1-overview-and-goals.md`](../dcvbf/1-overview-and-goals.md) (Section 10) |
| DCVBF to source | see the DCVBF set | see the DCVBF set | the recoverable-with-certificate variant: [`../dcvbf/1-overview-and-goals.md`](../dcvbf/1-overview-and-goals.md) |
| VBF to VBF (`strip`) | the core | debug sections (full hash changes, core hash does not) | no |
| VBF to VBF (`link`) | linked closure of several modules; the resolved `IMPI` entries are dropped, uids are renumbered by the canonical traversal over the merged set | the module identities of merged modules (the result has a new `core_hash`) | no |

# 7. What VBF Adds Over `.virb`

| Aspect | `.virb` (compilation engine 3.7) | VBF |
| :--- | :--- | :--- |
| purpose | compiler cache and LTO input on one machine | shipped artifact between machines and OSes |
| determinism | cache entries must not change output bytes | one canonical encoding, hash is identity |
| target data | may include LIR | forbidden |
| trust | produced and consumed by the same compiler build | hostile input: strict verifier, resource limits |
| versioning | `virb_version`; newer major rejected with `ERR_COMP_CACHE_CORRUPT` | major, minor, required and optional features, skippable sections |
| integrity | content hash | leaf, core and full hashes bound by the seal |
| identity | content hash of one cache entry | `core_hash` over the code **and the import closure** (the `IMPI` leaf carries the `core_hash` of every import); no module name, so equal code and equal imports give equal identity whatever the file is called |
| names | local names optional | none: nameless by rule, recoverable only through DCVBF |
| ids | compiler-internal | uids ASSIGNED by the canonical traversal, reproducible from the code and its imports |
| schema | not specified in the documents | specified in this set |

The two may converge: **PENDING CONVENTION (R8-VBF-01)** proposes that the private `.virb` become "VBF container, internal profile" so one reader serves both. Until accepted, `.virb` stays private and is not an interchange format.

# 8. Open Points

| Id | Point | Where |
| :--- | :--- | :--- |
| R8-VBF-01 | `.virb` schema relation to VBF | this file, Section 7 |
| R8-VBF-02 | generic (uninstantiated) code export | [`23-implementation-status-and-pending-conventions.md`](23-implementation-status-and-pending-conventions.md) |
| R14-VBF2-06 | whether the removal of `iaddr` and `call.imp` also changes the `.vmar` lowering tables of the VVM set | Section 4 above; default: removed, `vvm/3` to be updated |

# 9. Cross-Links

[`1-overview-and-goals.md`](1-overview-and-goals.md) · [`5-function-bodies-ssa-and-control-flow.md`](5-function-bodies-ssa-and-control-flow.md) · [`6-operation-set.md`](6-operation-set.md) · [`14-lowering-to-backends.md`](14-lowering-to-backends.md) · [`../vvm/2-bytecode-and-vmar-image-format.md`](../vvm/2-bytecode-and-vmar-image-format.md) · [`../vvm/3-instruction-set-reference.md`](../vvm/3-instruction-set-reference.md) · [`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) · [`../../engines/interpreter-engine.md`](../../engines/interpreter-engine.md)

---

# 10. DCVBF: The Recoverable Variant

Plain VBF is **not** designed for source recovery: it holds no names at all, loops and `$match` are CFGs, generics are instantiated, macros are expanded, struct layout is abstract and debug sections are strippable and nameless (Section 6, [`1-overview-and-goals.md`](1-overview-and-goals.md) goal G2 and non-goal "source-recoverable form"). The sibling set **DCVBF** (Dual Conversion Vetra Bytecode Format, folder [`../dcvbf/1-overview-and-goals.md`](../dcvbf/1-overview-and-goals.md)), version 2, is **VBF v2 plus recovery sections**: the **recoverable-with-certificate variant**. It uses the same container and core as VBF and additionally carries what is needed to convert back to Vetra code: a **name table keyed by uid** (names stored once, in uid order), a source tree whose node kinds are 16-bit construct codes, trivia, literal spellings, import statements, residue, a source map and two VLZ-compressed text streams. Back-conversion is allowed only with a VC (a Vetra Certificate in an X.509-like format). The design contract between the two sets:

| Aspect | Rule |
| :--- | :--- |
| container | DCVBF **reuses** the VBF v2 header (96 bytes), variable section table, `ULEB`/`SLEB` encodings, hashes and canonical-form rules unchanged; `dcv_major 2`, `dcv_minor 0` inside `DCVM`; DCVBF v2 requires VBF v2 |
| uids | the DCVBF tables are **keyed by the core uids** (entities, types, fields, values, blocks) enumerated reproducibly from the decoded core ([`../dcvbf/6-recovery-payload-sections.md`](../dcvbf/6-recovery-payload-sections.md)); a name is never written at its use site |
| names | the 6-bit alphabet is only the **validated symbol set** of a name (`[A-Za-z0-9_]+`, at most 255 bytes); names are plain NUL-terminated strings in the canonical text layout, stored in uid order, compressed with VLZ; there is no name pool in plain VBF ([`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md)) |
| verifier | DCVBF reuses the VBF verifier ([`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md)); its extra check 18 `recovery` adds rules, it does not weaken the VBF checks |
| extension mechanism | (1) required feature bit **12** `DCV` (the inner VLZ compression of the encrypted recovery sections is declared inside `DCVM` by `recovery_features` bit 3 `INNER_VLZ`, not by the header bit `VLZ`, because the outer section compression of kinds 48 to 63 is always 0; `UID64` bit 15 is set when the uid space needs it); (2) section kinds **48 to 63** (non-core, hashed in `full_hash`): 48 `DCVM`, 49 `DCVW`, 50 `RSRC`, 51 `RMAP`, 52 `RNAM`, 53 `RTRV`, 54 `RLIT`, 55 `RAST`, 56 `RIMP`, 57 `RRES`, **58 `RTX1`**, **59 `RTX2`** (new in v2: the tier 1 and tier 2 text streams), 60 to 63 reserved; (3) the format `major.minor` of this set stays the base; DCVBF versions itself inside `DCVM`; (4) vendor kinds 32768 and above remain available to DCVBF if it needs `OPTIONAL` payloads |
| identity | `required_features` is part of the core hash, so a DCVBF module (bit 12 set) has a different `core_hash` from its plain projection; the plain projection obtained by removing the DCVBF sections and clearing bit 12 is a separate plain VBF module with its own hashes (the `strip` form is defined by the DCVBF set). Both hashes include the import closure through the `IMPI` leaf |
| plain readers | a plain VBF reader refuses a module with `DCV` set (unknown required feature) and a module with sections 48 to 63 that are not `OPTIONAL`; it never silently drops recovery data |
| trust | recovery requires the VC; the format of the certificate and the checks belong to the DCVBF set |

This set keeps its section ids, feature bits and version rules stable so DCVBF can extend them ([`12-versioning-and-compatibility.md`](12-versioning-and-compatibility.md)).

---

# 11. Unified 64-Bit Framing, UVCF Storage, and Analytical DAGs (Additive)

The v2.0 profile above is extended additively by the **Unified 64-Bit (8-Byte) Word Framing**, **UVCF** bulk storage, and the **`adv-math-calc`** analytical signature & DAG pipeline (preserving all v2.0 semantics, `.vmar` lowering, and DCVBF recovery contracts):

| Layer | Specification | Relation to VIR / `.vmar` / Source |
| :--- | :--- | :--- |
| **Unified 64-Bit Word Framing** | `[Byte 7 MSB Classifier:8 (bits[63:56]) \| Bytes 6..4 Header:24 (bits[55:32]) \| Bytes 3..0 Payload/IDs:32 (bits[31:0])]` (UVCF `Domain 26` subtype `3`, `N=64`) | `0x00`: 56-bit Error Band (`[0x00:8 \| ns:24 \| local:32]`, `err.vrg`, `ns` `0..16777215`); `0x01`: Signals/Syscalls/`SIGTERM`/IRQs (3B ~1–10 cycle Ring-0<->3 Fast-Ctrl for `__pipeline__`/`__vetragot__`/`__vctrl__` governing `n >> 10,000` serial/parallel async tasks + 4B bands/wave desc); `0x02`: `$vmem` Control; `0x03`: Dunders & Kernels; `0x04`: Translational Engine (**Forward**: Foreign -> VBF/DCVBF -> Machine Code; **Reverse**: Vetra/VBF/DCVBF -> Target Source -> Compile & Exec); `0x05–0x1F`: Reserved (`27`); `0x20–0x24`: 5 Consolidated System Domains (`0x20` Core/ALU/Control/Containers, `0x21` `D_32` Dtypes, `0x22` IO/Formatting, `0x23` Math/Science/Automata/Engines, `0x24` Fixed Constants `0x0000–0x00CF`); `0x25–0x7F`: Free Sys (`91`); `0x80`: User Custom IRQs (`R3<->R3` + `0x80->0x01` chaining); `0x81`: DCVBF Comments/Docstrings/Trivia; `0x82`: Dynamic Packages; `0x83`: Dynamic Imports (`IMPI`/`FRIT`/`RIMP`); `0x84`: Dynamic Modules & Containers (`$mod`/`$struct`/`$cls`/`$fn`/`$trait`/`$enum`/`$stmac`/`$pl`/`$ppl`/Foreign `PGLM`/`GPUM`); `0x85–0xFF`: Dynamic Workspace/3rd-Party/FFI/JIT |
| **UVCF Bulk Storage & Compression** | [`../../conventions/unified-value-container-format.md`](../../conventions/unified-value-container-format.md): 8-byte header factoring (`[Count:32 \| Value:32]` + `K*N` payload) | Used for large homogeneous values (`CNST`/`DATA`, tensors, `INOD`/`ELNK` DAG arrays) and `Domain 26` subtype `3` (`N=64`) word streams; supports `compressed=1` (`[codec:16][raw_length:64][frame]`, `1024×` cap), `encrypted=1`, and `sealed=1` |
| **`adv-math-calc` Analytical Signatures & DAGs** | `$fn`, `$cls`/`$struct`, `$piecewise`, `$pl`/`$ppl`, `$stmac`, `$tensor`/`$poly` emit `0x84` container words | Linked to `SEMH(43)` (`canonical_dataflow` `h7`/`h3`/`h1` + domain/codomain `D_32`, differentiability, piecewise breakpoints) and `GRPH(8)`/`INOD(16)`/`ELNK(41)`/`GRAD(42)` UVCF DAGs for calculus (gradients, integrals, limits, residues, ODE/PDE), transforms, discrete/logic/proofs, and math/series |
