# VBF: OVERVIEW, GOALS, NON-GOALS AND THE DOCUMENT SET

- **NOTE**: **VBF** (Vetra Bytecode Format) is the compact, platform-independent, portable intermediate representation that Vetra ships **instead of full source code**. A sealed (signed and encrypted) binary carries a VBF module next to its machine code; the VRE on a different operating system or CPU decrypts the module, verifies it, lowers it to the local machine's binary form and installs the result, without the vendor having to store or ship the entire source tree. VBF is also the compact shareable form of libraries and the input of cross-compilation. This file states the purpose, the goals and non-goals, the core design decisions in one table and the map of the set.
- **NOTE (status)**: **nothing in this set is implemented**. Every statement about VBF is **DESIGN** (specified here, not built) unless a row says **IMPLEMENTED** about a neighbouring component (the `.vmar` ISA of `vetra/engines/interpreter`). Numbers marked "design target" are targets, never measurements.
- **NOTE (rules)**: `vetra` fences contain pure Vetra with `$xxx` syntax; VBF text dumps and byte layouts are `text` fences or tables; assembly appears only in `docs/vetra/` architecture documents; foreign-language material is tables or prose. Undefined conventions are marked **PENDING CONVENTION** with ids `R8-VBF-nn`, all listed in [`23-implementation-status-and-pending-conventions.md`](23-implementation-status-and-pending-conventions.md) Section 3. No error code is invented: registry entries are reused (see [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) Section 7).
- **NOTE (neighbours)**: the sealing layer that encrypts and signs a VBF module is specified in [`../seal/1-overview-goals-and-threat-model.md`](../seal/1-overview-goals-and-threat-model.md); the runnable image it must not be confused with is the `.vmar` of [`../vvm/2-bytecode-and-vmar-image-format.md`](../vvm/2-bytecode-and-vmar-image-format.md); the compiler representation it serializes is VIR of [`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Section 3.

## Table of Contents

1. [Purpose](#1-purpose)
2. [Goals](#2-goals)
3. [Non-Goals](#3-non-goals)
4. [Decisions at a Glance](#4-decisions-at-a-glance)
5. [Where VBF Sits in the Platform](#5-where-vbf-sits-in-the-platform)
6. [Document Set Map](#6-document-set-map)
7. [Terms](#7-terms)
8. [Cross-Links](#8-cross-links)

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
| G1 | **smaller than source** | binary encoding with variable-length integers, names in a 6-bit alphabet, interned names and types, no comments, no formatting, no local names ([`11-compression-and-size-analysis.md`](11-compression-and-size-analysis.md)) |
| G2 | **not trivially readable as source** | names erased from the core (kept only for exports and imports), control constructs lowered to a control-flow graph, generics instantiated, macros expanded; this is obscurity, **not** secrecy: confidentiality comes from sealing ([`21-security-considerations.md`](21-security-considerations.md)) |
| G3 | **deterministic to lower** | VBF has no undefined behaviour and no unspecified operation; a fixed lowering pass list yields byte-identical machine code ([`9-canonical-form-and-determinism.md`](9-canonical-form-and-determinism.md), [`14-lowering-to-backends.md`](14-lowering-to-backends.md)) |
| G4 | **platform independent** | pointer size, endianness, struct layout, ABI, calling convention, system calls and target intrinsics are erased or parameterized ([`7-target-independence-and-layout.md`](7-target-independence-and-layout.md)) |
| G5 | **canonical** | one logical module has exactly one byte encoding; the hash of a module is its identity ([`9-canonical-form-and-determinism.md`](9-canonical-form-and-determinism.md), [`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md)) |
| G6 | **cheap to verify** | linear-time structural, type and dominance checks that reuse the VVM verifier's check families ([`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md)) |
| G7 | **cheap to lower** | the in-memory form after parsing is the compiler's own SSA VIR (MIR level), so the existing back ends consume it directly ([`5-function-bodies-ssa-and-control-flow.md`](5-function-bodies-ssa-and-control-flow.md)) |
| G8 | **evolvable** | major and minor versions, required and optional features, skippable optional sections ([`12-versioning-and-compatibility.md`](12-versioning-and-compatibility.md)) |
| G9 | **hostile-input safe** | every length is bounded, every offset range-checked, decompression is capped ([`21-security-considerations.md`](21-security-considerations.md)) |

# 3. Non-Goals

| Non-goal | Reason |
| :--- | :--- |
| being a source-recoverable form | decompilation to readable Vetra is not a goal; debug sections are optional and strippable |
| being executed directly by the VVM | the VVM runs `.vmar`; a VBF module reaches the VM only through the VM lowering of [`2-relation-to-vir-vmar-and-conversions.md`](2-relation-to-vir-vmar-and-conversions.md) Section 4 |
| being an optimizer interchange for foreign tools | LLVM bitcode export remains `--emit=llvm-ir` of the compilation engine |
| carrying target-specific optimizations | machine-dependent passes (vector width choice, register allocation, scheduling) run after lowering |
| hiding secrets | a module is plaintext structure; sealing protects it |
| replacing `.vlib` interface metadata | consumers read export surfaces from `.vlib` and `.vdep`; VBF carries code ([`16-libraries-modules-and-linking.md`](16-libraries-modules-and-linking.md)) |
| carrying generic (uninstantiated) code in version 1 | monomorphic only; see **PENDING CONVENTION (R8-VBF-02)** in [`23-implementation-status-and-pending-conventions.md`](23-implementation-status-and-pending-conventions.md) |
| per-OS system call tables | system services are imports resolved at lowering ([`7-target-independence-and-layout.md`](7-target-independence-and-layout.md) Section 7) |

# 4. Decisions at a Glance

| Decision | Choice | Where justified |
| :--- | :--- | :--- |
| relation to VIR | VBF is a **canonical, target-erased serialization profile of MIR-level VIR** with its own container; `.virb` stays the compiler's private cache format | [`2-relation-to-vir-vmar-and-conversions.md`](2-relation-to-vir-vmar-and-conversions.md) Section 2 |
| relation to `.vmar` | **not** a superset and not derived from it; `.vmar` is produced from VBF by an optional VM lowering | same file, Section 3 |
| code model | **SSA with block parameters**, dense value numbering, operands as relative distances | [`5-function-bodies-ssa-and-control-flow.md`](5-function-bodies-ssa-and-control-flow.md) Section 2 |
| container | little-endian fixed header (112 bytes) plus a section table of 16-byte entries; payloads byte-aligned, in ascending kind order | [`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) |
| integers | canonical (minimal) LEB128 | same file, Section 4 |
| names | 6-bit alphabet name pool (64 symbols, NULL-delimited, sorted), referenced by index; qualified paths are segment lists; only exports and imports keep names in the core | [`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) |
| layout | struct layout is **abstract** (kind, alignment, declaration order); offsets and sizes are resolved at lowering | [`7-target-independence-and-layout.md`](7-target-independence-and-layout.md) Section 4 |
| target conditionals | function-level and global-level variant sets guarded by `@cfg(target_*)` predicates | same file, Section 6 |
| integrity | per-section leaf hashes, a **core hash** (code-bearing sections) and a **full hash** (core plus debug), SHA-256 | [`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md) |
| signature | **none inside VBF**; the seal manifest signs the core hash | same file, Section 4 |
| text form | `.vbfs`, lossless one-to-one with the bytes of a canonical module | [`17-textual-form-vbfs.md`](17-textual-form-vbfs.md) |
| debug info | separate optional sections, non-core, strippable without changing the core hash | [`8-debug-and-optional-sections.md`](8-debug-and-optional-sections.md) |

# 5. Where VBF Sits in the Platform

```text
 source (.vtra)
    |  front end, monomorphization, drop elaboration, target-independent optimizer
    v
 VIR (MIR level, in memory)  --------------------------+
    |  VBF writer (canonicalize, intern, encode)       |  .virb (private cache, LTO)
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
| VRE | reads, verifies and lowers VBF during cross-platform rematerialization; needs the lowering subset of the back ends ([`15-cross-platform-recompilation-procedure.md`](15-cross-platform-recompilation-procedure.md) Section 2) |
| VVM | unchanged: executes `.vmar` only |
| seal | encrypts, signs and carries the module ([`../seal/1-overview-goals-and-threat-model.md`](../seal/1-overview-goals-and-threat-model.md)) |

# 6. Document Set Map

| File | Topic |
| :-: | :--- |
| 1 | this file: purpose, goals, decisions |
| 2 | [`2-relation-to-vir-vmar-and-conversions.md`](2-relation-to-vir-vmar-and-conversions.md): VIR, `.vmar`, machine code, source; conversion table |
| 3 | [`3-container-header-and-section-table.md`](3-container-header-and-section-table.md): magic, header, section table, alignment, LEB128 |
| 4 | [`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md): names (6-bit alphabet), constants, data, types, imports, exports, declarations |
| 5 | [`5-function-bodies-ssa-and-control-flow.md`](5-function-bodies-ssa-and-control-flow.md): SSA choice, body encoding, blocks, exceptions |
| 6 | [`6-operation-set.md`](6-operation-set.md): every operation, opcode, operands, result type |
| 7 | [`7-target-independence-and-layout.md`](7-target-independence-and-layout.md): what is erased or parameterized |
| 8 | [`8-debug-and-optional-sections.md`](8-debug-and-optional-sections.md): debug, profile and vendor sections |
| 9 | [`9-canonical-form-and-determinism.md`](9-canonical-form-and-determinism.md): canonical ordering and reproducibility |
| 10 | [`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md): hashes and the seal signature |
| 11 | [`11-compression-and-size-analysis.md`](11-compression-and-size-analysis.md): compression, size methodology, targets |
| 12 | [`12-versioning-and-compatibility.md`](12-versioning-and-compatibility.md): versions, features, unknown sections |
| 13 | [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md): checks, limits, error reporting |
| 14 | [`14-lowering-to-backends.md`](14-lowering-to-backends.md): per-target lowering needs |
| 15 | [`15-cross-platform-recompilation-procedure.md`](15-cross-platform-recompilation-procedure.md): the VRE procedure |
| 16 | [`16-libraries-modules-and-linking.md`](16-libraries-modules-and-linking.md): modules, versions, hashes, VBF link |
| 17 | [`17-textual-form-vbfs.md`](17-textual-form-vbfs.md): the `.vbfs` syntax |
| 18 | [`18-worked-example.md`](18-worked-example.md): source, `.vbfs`, annotated hex |
| 19 | [`19-tooling-and-cli-commands.md`](19-tooling-and-cli-commands.md): proposed commands |
| 20 | [`20-conformance-and-test-plan.md`](20-conformance-and-test-plan.md): conformance and tests |
| 21 | [`21-security-considerations.md`](21-security-considerations.md): threats and limits |
| 22 | [`22-comparison-with-other-formats.md`](22-comparison-with-other-formats.md): WebAssembly, JVM, LLVM, CIL, SPIR-V |
| 23 | [`23-implementation-status-and-pending-conventions.md`](23-implementation-status-and-pending-conventions.md): status, conflicts, pending ids, integration list |

Reading order: 1, 2, 3, 4, 5, 6, 7 define the format; 9, 10, 12, 13 define its guarantees; 14, 15, 16 define its use; 17 to 20 are tooling and tests; 21 to 23 are review material.

# 7. Terms

| Term | Meaning |
| :--- | :--- |
| module | the content of one `.vbf` file: declarations, pools, bodies |
| core | the sections that determine generated code (kinds below 32) |
| debug | the strippable sections (kinds 32 and above) |
| value | an SSA value: a function parameter, a block parameter or an instruction result |
| distance | operand encoding: current value number minus the operand's value number |
| lowering | translation from VBF (after reading it into MIR-level VIR) to a target form: LIR, machine IR, object, or `.vmar` |
| erased | a target property that VBF does not state at all |
| parameterized | a target property that VBF states symbolically and lowering resolves |
| specialized | a module that records a target assumption (pointer width or endianness) in `META` because a type or constant depends on it |
| `.vbfs` | the textual form of VBF |
| rematerialization | the seal term for rebuilding a local binary from the portable payload |

# 8. Cross-Links

[`2-relation-to-vir-vmar-and-conversions.md`](2-relation-to-vir-vmar-and-conversions.md) · [`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) · [`../seal/1-overview-goals-and-threat-model.md`](../seal/1-overview-goals-and-threat-model.md) · [`../vvm/2-bytecode-and-vmar-image-format.md`](../vvm/2-bytecode-and-vmar-image-format.md) · [`../vre/7-installation-upgrade-and-distribution.md`](../vre/7-installation-upgrade-and-distribution.md) · [`../vdk/3-compiler-pipeline-and-bytecode-generation.md`](../vdk/3-compiler-pipeline-and-bytecode-generation.md) · [`../../engines/compilation-engine.md`](../../engines/compilation-engine.md)
