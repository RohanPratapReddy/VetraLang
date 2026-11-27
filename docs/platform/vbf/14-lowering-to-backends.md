# VBF LOWERING TO BACK ENDS

- **NOTE**: This file defines how a verified VBF module is lowered to each kind of target: the common pipeline, the legalization rules, what each back end needs from the module, the offload split, the handling of unsupported features, and the determinism requirements of lowering. The back ends themselves are specified by the compilation engine and the architecture documents; this file only states what VBF requires of them. Status: **DESIGN** (the implemented compiler has no VIR and no VBF).
- **NOTE (version 2)**: the module lowered here is a VBF **2.0** module: nameless, with an entity table and a flow table, uids assigned by a canonical traversal, and the compact and immediate operation forms of [`6-operation-set.md`](6-operation-set.md). Normative source: `.dmp/.oth/round4/vbf-v2-format-contract.md` Sections 2 and 3.4. Ids and uids are **assigned**, never chosen by the back end.
- **NOTE (sources)**: [`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Sections 5 (x86-64), 6 (AArch64), 7 (cross-architectural mapping), 8 (accelerators), 9 (objects and linker); the target list [`../../vetra/targets.md`](../../vetra/targets.md); per-architecture documents under [`../../vetra/`](../../vetra/vetra-bootstrap-arch-x86-64.md); the VDK back-end summary [`../vdk/3-compiler-pipeline-and-bytecode-generation.md`](../vdk/3-compiler-pipeline-and-bytecode-generation.md) Section 6 and the target matrix [`../vdk/10-cross-compilation-and-target-matrices.md`](../vdk/10-cross-compilation-and-target-matrices.md).

## Table of Contents

1. [The Lowering Pipeline](#1-the-lowering-pipeline)
2. [Target Resolution](#2-target-resolution)
3. [Per-Target Requirements](#3-per-target-requirements)
4. [Legalization Rules](#4-legalization-rules)
5. [Host and Device Split](#5-host-and-device-split)
6. [Unsupported Features and Refusal](#6-unsupported-features-and-refusal)
7. [Linking and Containers](#7-linking-and-containers)
8. [Determinism of Lowering](#8-determinism-of-lowering)
9. [Unified 64-Bit Domains, UVCF, and `adv-math-calc` Lowering (Additive)](#9-unified-64-bit-domains-uvcf-and-adv-math-calc-lowering-additive)
10. [Cross-Links](#10-cross-links)

---

# 1. The Lowering Pipeline

| Step | Input | Output | Notes |
| :-: | :--- | :--- | :--- |
| 1 | VBF module (safe-verified) | VIR (MIR level) in memory | deserialization: VLZ decode of compressed sections, resolution of `IMPI` (import entries to the imported entities by `core_hash`), `ENTY` before `FLOW` (the flow table needs the type of every callee), block parameters derived from the first incoming edge; no re-optimization required |
| 2 | VIR, target description | VIR with variants selected, `layout.*` and `target.query` folded, dead alternatives removed | the target-dependent cleanup; may run bounded constant folding |
| 3 | VIR | LIR | target resolved: pointer width, layout, calling convention lowered, vector widths legalized, `gep` folded into addressing-mode candidates (compilation engine Section 3.7) |
| 4 | LIR | machine IR | instruction selection, scheduling, register allocation per target |
| 5 | machine IR | object bytes | emission and relocation |
| 6 | objects (and the local standard library) | executable or shared object | the linker (`vlink`) with the deterministic rules of Section 9.4 of the compilation engine |

Steps 3 to 6 are the compilation engine's phases 9 to 11 (Section 1.4), unchanged. Step 1 replaces phases 1 to 7 ([`2-relation-to-vir-vmar-and-conversions.md`](2-relation-to-vir-vmar-and-conversions.md) Section 5). Target-dependent optimizations (auto-vectorization, tile selection, cache-topology aware scheduling) run after step 2 in the usual target-aware pass schedule.

# 2. Target Resolution

| Input | Source |
| :--- | :--- |
| triple (`<arch>-<vendor>-<os>[-<env>]`) | the local machine, or `--target` for cross-lowering |
| CPU baseline and features | `--mcpu`, `-C target-feature`; **`native` probing is forbidden when determinism is required** (`--deterministic`, [`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Section 10.2); the VRE rematerialization uses a **declared baseline** from the seal policy or the installation record, never a live probe, unless the policy allows it |
| ABI | from the triple (SysV AMD64 for Linux x86-64, Win64 for Windows, AAPCS64, Apple's AArch64 variant) |
| container | from the triple (ELF64, PE32+, Mach-O) |
| `$vmem` tier mapping | `targets.md` Section 2 per target |
| page size and cache line | from the triple and CPU (for example 16 KiB pages and 128-byte lines on Apple Silicon) |

# 3. Per-Target Requirements

| Target id (`targets.md`) | Triple (examples) | Container | What the lowering needs from the module | Back-end document | Lowering spec status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `x86_64` | `x86_64-unknown-linux-gnu`, `x86_64-pc-windows-msvc` | ELF64, PE32+ | portable operations; atomics via x86 TSO mapping; vector legalization to SSE/AVX2/AVX-512; AMX only through matrix `vec`/`array` forms of the tensor engine; SysV or Win64 ABI | [`../../vetra/vetra-bootstrap-arch-x86-64.md`](../../vetra/vetra-bootstrap-arch-x86-64.md); compilation engine Section 5 | DOCUMENTED |
| `ARM_64` | `aarch64-unknown-linux-gnu` | ELF64 | atomics via the ARMv8 weak model with `ldaxp`/`casal` families as the compilation engine states; NEON/SVE2/SME legalization; AAPCS64 | [`../../vetra/vetra-bootstrap-arch-aarch64.md`](../../vetra/vetra-bootstrap-arch-aarch64.md); Section 6 | DOCUMENTED |
| `NVIDIA_GPU` | `nvptx64-nvidia-cuda` | PTX, CUBIN, FATBIN | device functions only: no `EH`, no recursion beyond the device limit, shared-memory tiers; `$pl` stages as kernels | [`../../vetra/vetra-bootstrap-arch-gpu-ptx-cdna-xe.md`](../../vetra/vetra-bootstrap-arch-gpu-ptx-cdna-xe.md); Section 8 | DOCUMENTED |
| `AMD_GPU` | `amdgcn-amd-amdhsa` | HSACO | as above, wavefront legalization of vectors | same | DOCUMENTED |
| `INTEL_GPU` | `spirv64-unknown-levelzero`, `spirv64-unknown-vulkan` | SPIR-V, Level Zero | as above; SPIR-V structured control flow requires the lowering to structurize the CFG (VBF allows irreducible graphs, so a node-splitting or loop-restructuring step is part of this back end) | same | DOCUMENTED |
| `GOOGLE_TPU` | `tpu64-google-tpu_v4`..`v6` | TPU-Bin, LLO | tensor-shaped computation only; host-side functions lowered for the host target | [`../../vetra/vetra-bootstrap-arch-tpu-soc.md`](../../vetra/vetra-bootstrap-arch-tpu-soc.md) | scaffolding |
| `AWS_TRAINIUM_INFERENTIA` | `neuron64-aws-trn1`, `trn2`, `inf2` | NEFF | as TPU; SBUF and PSUM tier mapping | same, `targets.md` Section 2.7 | scaffolding |
| `QUALCOMM_SNAPDRAGON` | `aarch64-qualcomm-snapdragon`, `hexagon64-qualcomm-hvx` | ELF64, Hexagon `.so`, SPIR-V | host on ARM64; device split to Hexagon and Adreno | same | scaffolding |
| `INTEL_APPLE_CHIP` | `x86_64-apple-darwin` | Mach-O | x86-64 requirements; Mach-O `W^X` and code-signature rules at link | `targets.md` Section 2.9 | DOCUMENTED (x86-64) |
| `APPLE_SILICON` | `aarch64-apple-darwin` | Mach-O (arm64) | AArch64 requirements; 16 KiB pages; mandatory ad-hoc code signature applied by the linker | `targets.md` Section 2.10 | DOCUMENTED (AArch64) |
| RISC-V (`riscv64-unknown-none`, not in the ten-target matrix) | `riscv64-unknown-none` | ELF64 | portable operations; RVV for `svec`; weak memory model with the `fence` family | none: the VDK document records the lowering spec as a GAP ([`../vdk/10-cross-compilation-and-target-matrices.md`](../vdk/10-cross-compilation-and-target-matrices.md) Section 3.2) | **GAP**: **PENDING CONVENTION (R8-VBF-23)** |
| `.vmar` (VM lowering) | n/a | `.vmar` | integer profile only in revision 1; see the table in file 2 | [`../vvm/2-bytecode-and-vmar-image-format.md`](../vvm/2-bytecode-and-vmar-image-format.md) | IMPLEMENTED target, lowering DESIGN |
| WebAssembly | `wasm32-wasip2` (named by the compilation engine as an output container) | `wasm` | structurization like SPIR-V; 32-bit pointers force a **specialized** module (`ptr_width` 32) | compilation engine Section 9.1 | listed only |

# 4. Legalization Rules

| Construct | Lowering rule |
| :--- | :--- |
| integer `iN`, `N` not a machine width | promote to the next machine width and normalize (extension) after operations that can disturb the high bits; compare and shift operations are width-aware |
| integer wider than the machine | multi-limb expansion (`adc`/`sbb`/`mulx`/`umulh` chains per target); `udiv` of wide integers by a library routine |
| `mul.wide`, `mulhi`, `add.carry`, `sub.borrow` | direct instruction where present, otherwise expansion with the same result |
| `.ovf` arithmetic | add or multiply with overflow flag test and a branch to a `trap` block |
| `.sat` arithmetic | native saturating instruction where present, otherwise compare and select |
| `.def` shifts | mask or compare-select so count at least `N` gives the defined result |
| `sdiv`/`srem` | truncating hardware division with an explicit check for divisor 0 and minimum divided by `-1` (traps `div0` and `overflow`) |
| `sdiv.fl`, `srem.fl` | floor division and floor remainder (sign of the divisor): the truncating division plus the one-step correction when the remainder is non-zero and its sign differs from the divisor's; the same traps `div0` and `overflow`; targets with no hardware form use the same sequence |
| immediates (`add.i` family, `store.i`, `ret.i`, `iconst.8` to `iconst.ptr`) | the constant becomes an immediate operand when the target encoding allows it, otherwise it is materialized in a register; no difference in result. `iconst.ptr` is resolved to the pointer width of the target |
| `brcmp.<pred>`, `brcmp.<pred>.i` | one fused compare-and-branch where the target has it (RISC-V, some AArch64 forms) or compare plus conditional branch (x86-64 `cmp`/`jcc`, AArch64 `cmp`/`b.cond`, `cbz`/`tbz` for compare with zero); predicate order `eq ne ult ule ugt uge slt sle sgt sge` |
| `bounds`, `trap.if` | non-terminating checks: a compare and a conditional branch to the target's shared trap stub with the reason (`oob` 6, or the reason byte of `trap.if`) in a register or immediate, no block split in the VBF; a target may fold several checks of one block into one stub. A device back end that cannot trap lowers the check to its abort sequence |
| `gep.elem.ps`, `gep.elem.pu`, `gep.elem.u` | `ptr + index * sizeof(pointee)` with the index sign-extended (`.ps`) or zero-extended (`.pu`, `.u`) to the pointer width, or truncated modulo `2^pointer width` on a narrower target; the stride is the resolved layout |
| `load.n`, `store.n`, `gep.field.p`, `ptrcast`, `extract`, `insert` | the pointee-derived forms use the pointee type of the operand as the general forms use their explicit type operand; `ptrcast` emits no code; `extract` and `insert` are register-pair or stack-slot operations for aggregates |
| float `f16`, `bf16` | native where present, otherwise convert to `f32` and back, with round-to-nearest-even at each operation boundary |
| `f80`, `f128` | native `f80` on x86 SysV only (feature `FLOATX`); `f128` by software; a target without them refuses (Section 6) |
| `fma` | hardware fused instruction or exact software emulation |
| `vec` wider than a register | split into register-sized pieces; lanes not a power of two are padded and masked; unsupported lane operations are scalarized |
| `svec` | SVE2 or RVV vector-length-agnostic code, or a fixed width chosen by the target |
| atomics | map orders per the memory model; widths above the lock-free maximum use a lock or a library call with the same result |
| `fence.load/store/full` | the target's barrier family (`mfence`, `dsb`/`dmb`, device fences) |
| `layout.*`, `target.query` | folded to constants |
| `gep.elem` | `ptr + index * stride` with the stride from the resolved layout; any integer index of width at most 64 or `intptr`, sign-extended |
| `switch` | jump table when dense, binary search otherwise; same results |
| `invoke`/`PAD` | the target's unwinding tables (`.eh_frame`, SEH) generated from the CFG |
| `tailcall` | a real tail call or refusal |
| `ct.select`, `mem.wipe` | never converted to a branch / never removed; count preserved |
| memory flags | `volatile` honoured; `nontemporal` becomes a streaming store where present; `align` 15 uses the resolved natural alignment |
| `async.*`, `routine.*`, `chan.*`, `tc.*` | lowered by the execution engine's runtime interface and the `$stmac`/`$pl` lowerings of the compilation engine Sections 12 and 13 |
| `vmem.*` | page-table and tier operations of the memory engine; `pin`/`unpin` are the SYNC-GATE commits |

All rules produce the **same observable results** on every target (floating-point results bit-identical for the operations that IEEE defines; traps at the same operations); only timing and code size differ.

# 5. Host and Device Split

A module that targets an accelerator splits at function granularity: functions that `async.spawn` or launch a device function across a host and device boundary follow the host/device compilation of the VDK ([`../vdk/10-cross-compilation-and-target-matrices.md`](../vdk/10-cross-compilation-and-target-matrices.md) Section 7). The marker for a device entry function is the reserved `KERNEL` bit (bit 7 of the `ext` word of a `FUNC` row of `ENTY`; **PENDING CONVENTION (R14-VBF2-13, was R8-VBF-10)**); until it is assigned a module may only describe device work through `$pl` pipeline operations that the accelerator back end lowers to kernels as in compilation engine Section 8.1. A device back end must refuse a function that uses operations the device cannot express (exceptions, unbounded recursion, indirect calls to host functions) with `ERR_COMP_UNSUPPORTED_TARGET`.

# 6. Unsupported Features and Refusal

| Situation | Behaviour |
| :--- | :--- |
| required feature the back end does not implement | refuse the module (`ERR_COMP_UNSUPPORTED_TARGET`), naming the feature |
| no alternative of a variant set matches | refuse, naming the set |
| `TREQ` requirement unmet | refuse |
| specialization mismatch (`ptr_width`, `endian`) | refuse |
| a floating-point NaN payload that the target cannot preserve | refuse; never alter |
| a module with required bit 12 `DCV` (DCVBF) | **lower it**: step 1 verifies the container and the core, ignores the content of kinds 48 to 63 (including the text sections 58 and 59) and needs no key; a reader that does not know bit 12 refuses it instead (unknown required feature); see [`../dcvbf/2-relation-to-vbf-and-extension-mechanism.md`](../dcvbf/2-relation-to-vbf-and-extension-mechanism.md) Section 5 |
| a tier the target cannot honour | map to the nearest tier if the `targets.md` mapping allows, otherwise refuse |
| an unsupported vector or atomic width | legalize per Section 4; refuse only if no legalization preserves results |

Silent degradation (dropping an operation, weakening an order, replacing a constant-time operation) is never allowed. A back end may emit a warning (`W_`-level) for a legalization that is expensive, never for one that changes semantics.

# 7. Linking and Containers

| Item | Rule |
| :--- | :--- |
| imports | an `IMPI` entry is resolved by the **`core_hash` of the imported module** against the installed libraries lowered for the target (`$std`) ([`../vre/3-module-discovery-resolution-and-versioning.md`](../vre/3-module-discovery-resolution-and-versioning.md)); the import rows of `ENTY` then name the used exports by **ordinal** in the imported module's export list, so the lowering needs no symbol name for the match. A missing module is `ERR_COMP_LINK_UNDEFINED_SYMBOL` ([`16-libraries-modules-and-linking.md`](16-libraries-modules-and-linking.md) Section 4) |
| exports | **a plain module carries no export names**: the exported uids (the runs of `EXPT`) are the interface. The object's exported symbols get names from the **linking environment**, not from the module: a symbol table supplied by the build (for a DCVBF module the `RNAM` rows of the exported uids give the source names) or, with none, a deterministic synthetic symbol derived from the `core_hash` prefix and the export ordinal, produced by the target's symbol rules. An entity with the `ABI_C` flag that must have a C name needs the name from the build's symbol table (the front end supplies it; the module does not hold it) |
| uids | uids are closure-relative (Section 2.10 of the contract): the lowering keeps one map `uid -> symbol` per module and renumbers nothing; for a link of several modules the `vbf link` renumbering applies first ([`19-tooling-and-cli-commands.md`](19-tooling-and-cli-commands.md)) |
| pins | the `core_hash` identity of every `IMPI` entry is the pin: there is no separate `PINNED` flag |
| `$typeid` and RTTI | the module holds no type names, so a back end never derives a `$typeid` hash from a name: the front end computes the value at compile time and the module carries it as ordinary constant data ([`16-libraries-modules-and-linking.md`](16-libraries-modules-and-linking.md) Section 7); the back end emits the `.rodata.rtti` record from that constant like any other data |
| container | ELF64, PE32+, Mach-O, or the device container, from the triple; section layout by the stable sort key of the linker |
| signing of the result | Mach-O ad-hoc signature and any OS signature are applied at link; the Vetra seal is separate ([`../seal/1-overview-goals-and-threat-model.md`](../seal/1-overview-goals-and-threat-model.md)) |
| build id | the SHA-256 of the output content (`--build-id=sha256`), not of the module |

# 8. Determinism of Lowering

Given identical VBF bytes, identical target triple and CPU baseline, identical lowering build id, identical pass bit vector and identical library set, the lowered object and executable bytes are identical (compilation engine Section 1.5, Section 9.4 item 8). The lowering must therefore: (1) use sorted or insertion-ordered maps keyed by stable keys (module path, symbol, generic-argument hash); (2) break register allocation ties by virtual-register number, which for VBF is the value number; (3) iterate functions in uid order (the order of the local `FUNC` rows of `ENTY`, which is the order of the bodies in `FLOW`) and blocks in layout order; (4) commit parallel results in sorted order; (5) never use the module's section sizes, compression choice (VLZ or raw, stored bytes) or debug presence as input (the full hash differs, the core hash does not; lowering depends only on core content and on debug content only when debug emission is requested). The VRE records `core_hash`, target triple, baseline, lowering build id and pass vector with every installed result ([`15-cross-platform-recompilation-procedure.md`](15-cross-platform-recompilation-procedure.md) Section 6).

# 9. Unified 64-Bit Domains, UVCF, and `adv-math-calc` Lowering (Additive)

| Domain / Artifact | Lowering Behaviour |
| :--- | :--- |
| **`0x01` Fast-Ctrl & `0x80` User IRQs** | `0x01` (3B ~1–10 cycle Ring-0<->3 Fast-Ctrl for `__pipeline__`/`__vetragot__`/`__vctrl__` governing `n >> 10,000` serial/parallel async tasks + 4B bands/wave desc) and `0x80` (`R3<->R3` + `0x80->0x01` chaining) lower to target runtime task-wave and IRQ dispatch primitives. |
| **`0x02` `$vmem`, `0x03` Dunders & Kernels, `0x04` Translational Engine** | `0x02` maps to target `$vmem` tiers (`targets.md` Section 2); `0x03` lowers to kernel/dunder ABI stubs; `0x04` drives **Forward** (`Foreign -> VBF/DCVBF -> Machine Code`) lowering into target LIR/MC. |
| **`0x20–0x24` Consolidated System Domains** | `0x20` Core/ALU/Control/Containers, `0x21` `D_32` Dtypes, `0x22` IO/Formatting, `0x23` Math/Science/Automata/Engines, and `0x24` Fixed Constants (`0x0000–0x00CF`) lower uniformly per target legalization rules. |
| **`0x84` Containers & `adv-math-calc` DAGs** | `$fn`, `$cls`/`$struct`, `$piecewise`, `$pl`/`$ppl`, `$stmac`, `$tensor`/`$poly` (`0x84`) use `SEMH(43)` (`canonical_dataflow` `h7`/`h3`/`h1`, `D_32` domain/codomain, differentiability, piecewise breakpoints) and `GRAD(42)`/`GRPH(8)`/`INOD(16)`/`ELNK(41)` UVCF DAGs to select fused calculus, transform, discrete/logic, and tensor/poly kernels. |
| **UVCF Bulk Unpacking** | Large homogeneous `CNST`/`DATA`, tensors, `INOD`/`ELNK` DAG arrays, and `Domain 26` subtype `3` (`N=64`) word streams unpack from `[Count:32 \| Value:32]` + `K*N` payload (`compressed=1` `[codec:16][raw_length:64][frame]`, `1024×` cap) prior to LIR instruction selection. |

# 10. Cross-Links

[`2-relation-to-vir-vmar-and-conversions.md`](2-relation-to-vir-vmar-and-conversions.md) · [`6-operation-set.md`](6-operation-set.md) · [`7-target-independence-and-layout.md`](7-target-independence-and-layout.md) · [`15-cross-platform-recompilation-procedure.md`](15-cross-platform-recompilation-procedure.md) · [`../vdk/10-cross-compilation-and-target-matrices.md`](../vdk/10-cross-compilation-and-target-matrices.md) · [`../../vetra/targets.md`](../../vetra/targets.md) · [`../../engines/compilation-engine.md`](../../engines/compilation-engine.md)


---

## ADDENDUM (add-only): UNIFIED COMPUTE AND MEMORY

Data-parallel lowering rows, vector width selection, tile shape tables and per-target object formats are in doc 30 Sections 6 and 7; DCVBF keeps the portable body only.

Set: [`30`](../vvm/30-unified-compute-and-memory-backend-targets.md) targets · [`31`](../vvm/31-unified-compute-and-memory-model.md) memory · [`32`](../vvm/32-unified-compute-and-memory-scheduler.md) scheduler · [`33`](../vvm/33-unified-compute-and-memory-command-routing.md) commands, state machines, errors `E9900..E9979` (PENDING owner confirmation) · [`34`](../vvm/34-unified-compute-and-memory-worked-example.md) example · [`35`](../vvm/35-unified-compute-and-memory-gaps.md) gaps. Status: DESIGN.
