# UNIFIED COMPUTE AND MEMORY: BACKEND TARGET MATRIX AND VBF LOWERING

- **NOTE**: Part one of six. Defines the exact backend target ids, capability descriptors, the lowering of VBF per target, and the object formats per OS. Companions: [`20-unified-compute-and-memory-model.md`](31-unified-compute-and-memory-model.md) (memory), [`21-unified-compute-and-memory-scheduler.md`](32-unified-compute-and-memory-scheduler.md) (placement), [`22-unified-compute-and-memory-command-routing.md`](33-unified-compute-and-memory-command-routing.md) (packets, queues, state machines, security, errors), [`23-unified-compute-and-memory-worked-example.md`](34-unified-compute-and-memory-worked-example.md), [`24-unified-compute-and-memory-gaps.md`](35-unified-compute-and-memory-gaps.md).
- **NOTE (controller)**: which target a work item runs on is decided by the Ring-0 dunder `__vctrl__` (see doc 32); this document lists only what each target can do.
- **NOTE (status marks)**: **DESIGN** everywhere in this set; nothing here is built except what the cited documents mark BUILT. **PENDING** = needs owner confirmation.
- **NOTE (thesis)**: Vetra does software-level unified memory and unified CPU/GPU compute. After source is converted to VBF/DCVBF (platform/vbf, platform/dcvbf revision 2.2; no syntax tree is kept, see compilation-engine Section 0) and compiled, a decision layer (`__vetragot__` decides, `__pipeline__` executes, both Ring-0) chooses where every unit of work runs and where every byte lives. **Everything is asynchronous**: compile, transfer, launch, completion, error and cancellation are all work items with ids, futures and fences. No call in this set blocks a Ring-0 thread.
- **NOTE (paths)**: new paths only: `platform/vdk/{seed,compiler,tools,gate,lib,compilation,translational}`, `platform/vvm/{interpreter,executor,debugger}`.

## Table of Contents

1. [Target Id Grammar](#1-target-id-grammar)
2. [CPU Targets](#2-cpu-targets)
3. [Apple Silicon Specifics](#3-apple-silicon-specifics)
4. [Accelerator Targets](#4-accelerator-targets)
5. [Capability Descriptor](#5-capability-descriptor)
6. [VBF Lowering Tables](#6-vbf-lowering-tables)
7. [Object and Executable Formats](#7-object-and-executable-formats)
8. [Platform-Neutral Fallback](#8-platform-neutral-fallback)
9. [Module Layout](#9-module-layout)

---

# 1. Target Id Grammar

A **backend target id** is `<family>_<os>` for CPUs and `<vendor>_<isa>` for accelerators; lowercase snake_case; the only digit-bearing tokens are the exemption-table tokens `x86_64` and `aarch64`. It refines the ten `BootstrapTarget` ids of [`../../vetra/targets.md`](../../vetra/targets.md) (which stay normative for the toolchain) into per-OS and per-ISA-generation rows; `BackendTargetId` is a `u16`: `0x0100..0x01FF` CPU, `0x0200..0x02FF` accelerators, `0x0300..0x03FF` reserved extension rows (**PENDING** numeric values, owner to confirm). One host runs one CPU row and any number of accelerator rows (a **device set**, Section 5).

| Rule | Text |
| :--- | :--- |
| selection | `vetra build --target <id>[,<id>...]` (VDK) and `__pipeline__` device discovery at VVM start; a missing device never fails a build (emit-and-verify only, [`../vdk/10-cross-compilation-and-target-matrices.md`](../vdk/10-cross-compilation-and-target-matrices.md) Section 7) |
| extensible rows | a new accelerator adds one row, one `backends/<target>` folder and one lowering table (`*.tbl`) and nothing else; the scheduler reads only the capability descriptor |
| unknown id | `E9900` |

# 2. CPU Targets

Memory model column: `host` = one coherent physical RAM, the CPU is the only agent. Calling convention names are those of [`../vdk/10-cross-compilation-and-target-matrices.md`](../vdk/10-cross-compilation-and-target-matrices.md) Section 8.

| Target id | Bootstrap id | OS | ISA emitted | Calling convention | Container | Page | Min feature set | Vector (bits) / tile |
| :--- | :--- | :--- | :--- | :--- | :--- | :-: | :--- | :--- |
| `x86_64_linux` | `x86_64` | Linux | x86-64 | System V AMD64 | ELF64 | 4096 | SSE2 baseline; `x86_64_v3` (AVX2, FMA, BMI2) for the fast tier | 128, 256, 512 (AVX-512); AMX tile 16x64 B where present |
| `x86_64_windows` | `x86_64` | Windows | x86-64 | Microsoft x64, 32 B shadow space | PE32+ | 4096 | same | same |
| `x86_64_freebsd` | `x86_64` | FreeBSD | x86-64 | System V AMD64 | ELF64 (FreeBSD ABI note) | 4096 | same | same |
| `x86_64_openbsd` | `x86_64` | OpenBSD | x86-64 | System V AMD64, W^X: no RWX pages | ELF64 | 4096 | same; JIT uses two-mapping W^X | same |
| `x86_64_netbsd` | `x86_64` | NetBSD | x86-64 | System V AMD64 | ELF64 | 4096 | same | same |
| `x86_64_macos` | `INTEL_APPLE_CHIP` | macOS | x86-64 | System V AMD64 | Mach-O | 4096 | AVX2 | 128, 256 |
| `aarch64_linux` | `ARM_64` | Linux | AArch64 | AAPCS64 | ELF64 | 4096 (p_align 0x10000) | NEON baseline; SVE2 optional (VL 128..2048, agnostic) | 128 NEON; SVE VL; SME tile ZA optional |
| `aarch64_windows` | `ARM_64` | Windows | AArch64 | AAPCS64 with Windows x18 TEB, variadics in registers | PE32+ (ARM64) | 4096 | NEON | 128 |
| `aarch64_freebsd` | `ARM_64` | FreeBSD | AArch64 | AAPCS64 | ELF64 | 4096 | NEON | 128 |
| `aarch64_openbsd` | `ARM_64` | OpenBSD | AArch64 | AAPCS64, W^X | ELF64 | 4096 | NEON | 128 |
| `aarch64_netbsd` | `ARM_64` | NetBSD | AArch64 | AAPCS64 | ELF64 | 4096 | NEON | 128 |
| `aarch64_macos` | `APPLE_SILICON` | macOS | AArch64 | AAPCS64 Apple variant (x18 reserved, variadics on stack) | Mach-O | 16384 | NEON | 128 |
| `aarch64_android` | `ARM_64` | Android (Bionic) | AArch64 | AAPCS64 | ELF64 (PIE, `p_align` 16 KiB safe) | 4096 or 16384 | NEON; SVE2 optional | 128 |
| `aarch64_ios` | `APPLE_SILICON` | iOS | AArch64 | AAPCS64 Apple variant | Mach-O; no JIT without entitlement, so VBF is ahead-of-time lowered at install | 16384 | NEON | 128 |

Memory model for all CPU rows: `host`, coherent, NUMA aware where the OS exposes it. A CPU row is also a **worker pool** for the scheduler (Section 3 of the scheduler doc).

OS combos not offered: `x86_64` and `aarch64` on iOS (only `aarch64_ios`), Windows on BSD, 32-bit hosts. A request for them is `E9901`.

# 3. Apple Silicon Specifics

`apple_silicon_macos` and `apple_silicon_ios` are **device-set rows** that sit on top of `aarch64_macos` / `aarch64_ios`; the CPU row and its accelerators share one physical memory.

| Property | Value |
| :--- | :--- |
| memory model | **unified** (one DRAM, CPU, GPU, ANE, AMX see the same physical pages); coherence is hardware-managed for CPU and GPU; ANE reads and writes through IOSurface-class shared buffers |
| `$vmem` consequence | tiers `$tier1_vram` and `$tier2_dram` **alias** (one tier, two names); residency never changes for host/GPU moves, only *ownership* and *cache maintenance* do (zero-copy view, [`31-...`](31-unified-compute-and-memory-model.md) Section 6) |
| page size | 16384; tile granularity is a multiple of it |
| AMX | CPU-side matrix coprocessor, issued from the CPU instruction stream (undocumented encodings, accessed only through the Accelerate-class system library or the AMX emitter of `tpu_soc/apple`): treated as an **in-core accelerator** (no queue; the work item stays on a CPU worker and is lowered to AMX tile ops) |
| Neural Engine (ANE) | graph-granular accelerator: whole fused subgraphs are compiled (async) to an ANE package; fixed op set, fp16/int8 first; launch API class = graph submit; no arbitrary kernels |
| GPU (AGX, Metal) | kernel accelerator: VBF device functions lowered to **metallib** (Metal Shading Language IR or AIR); launch class = command-buffer / compute-encoder |
| accelerators as rows | `apple_amx` (in-core), `apple_ane` (graph), `apple_agx_metal` (kernel); each has its own capability descriptor |
| iOS limits | background GPU use limited, no JIT, thermal limits severe: the scheduler reads `thermal_headroom` per decision (scheduler doc Section 8) |
| Unified memory 16 KiB | 16 KiB page mismatch gate `E9302` applies to a build, not to placement |

# 4. Accelerator Targets

| Target id | Bootstrap id | ISA / IR emitted from VBF | Calling convention | Memory model | Launch API class | Min feature set | OS combos (host) | Module container |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `nvidia_ptx` | `NVIDIA_GPU` | PTX ISA text, JIT-finalized by the driver to SASS for the installed arch (portable across generations) | kernel params in param space (by value, 4 KB window; larger by pointer) | discrete (VRAM) or unified-managed or pinned host; HBM on data-center parts | CUDA-class driver API: module load, stream, event, graph | PTX ISA matched to `sm_80` or newer for tensor cores; `sm_70` degraded | Linux x86_64, Linux aarch64, Windows x86_64 | PTX, cubin, fatbin |
| `nvidia_sass` | `NVIDIA_GPU` | SASS machine code, emitted ahead of time for one `sm_*` (no IR round trip); falls back to `nvidia_ptx` | same | same | same | exact `sm_*` named in the module | same | cubin in fatbin |
| `amd_gcn` | `AMD_GPU` | GCN machine code (`gfx9*`, wave64) | HSA kernarg segment | discrete or APU unified | ROCm-class: HSA queue + AQL packets | `gfx900` | Linux x86_64 | HSACO |
| `amd_rdna` | `AMD_GPU` | RDNA machine code (`gfx10*`, `gfx11*`, wave32 or wave64) | HSA kernarg | discrete or APU unified | ROCm-class, or Vulkan SPIR-V on Windows | `gfx1030` | Linux x86_64, Windows x86_64 (SPIR-V path) | HSACO, SPIR-V |
| `amd_cdna` | `AMD_GPU` | CDNA machine code (`gfx90a`, `gfx942`) with matrix cores (MFMA) | HSA kernarg | discrete HBM; MI300-class APU unified | ROCm-class | `gfx90a` | Linux x86_64 | HSACO |
| `google_tpu_xla` | `GOOGLE_TPU` | HLO text lowered by the XLA-class compiler to LLO / TPU-Bin | whole-program executable, argument buffers | device HBM, host transfer over infeed/outfeed or PCIe DMA; no pointer sharing | executable load, async execute, collectives over ICI | tpu_v4 or newer | Linux x86_64 host (TPU VM) | TPU-Bin |
| `aws_neuron` | `AWS_TRAINIUM_INFERENTIA` | Neuron graph compiled to NEFF (tensor, vector, scalar, GPSIMD engines; SBUF, PSUM) | NEFF input/output tensor slots | device HBM, host DMA rings | Neuron runtime: model load, async execute, NeuronLink collectives | trn1, trn2, inf2 | Linux x86_64 (EC2) | NEFF |
| `intel_gpu_spirv` | `INTEL_GPU` | SPIR-V | Level Zero kernel args | discrete or integrated unified (shared virtual memory) | Level Zero command list / Vulkan | Xe-class | Linux x86_64, Windows x86_64 | SPIR-V, native zebin |
| `qualcomm_hexagon` | `QUALCOMM_SNAPDRAGON` | Hexagon HVX/HMX code | FastRPC stub args | SoC unified | FastRPC | HVX | Android aarch64, Windows aarch64 | Hexagon `.so` |
| `apple_agx_metal`, `apple_ane`, `apple_amx` | `APPLE_SILICON` | see Section 3 | | unified | | | macOS, iOS | metallib, ANE package, in-core |
| `riscv_vector` (extensible) | none | RV64GCV | psABI | host | in-core | V 1.0 | Linux | ELF64 |
| extension template | | | | | | | | one row, one `.tbl` |

Memory model vocabulary: `discrete` = device owns separate memory, copies required; `unified` = one coherent address space; `unified_managed` = hardware/driver page migration available but costly; `pinned` = host memory page-locked and device-mapped, usable for DMA and (on PCIe) zero-copy reads at link speed.

# 5. Capability Descriptor

One descriptor per device, produced by `__pipeline__` discovery (async) and consumed read-only by `__vetragot__`. Layout (little-endian, 128-byte, `$struct` form; fields are what the scheduler reads and nothing else):

```vetra
$struct: BackendCaps {
    target_id: u16;            # BackendTargetId
    device_ordinal: u16;       # per target, 0-based
    class: u8;                 # 0 cpu_pool, 1 gpu_kernel, 2 graph_accel, 3 in_core_accel
    mem_model: u8;             # 0 host, 1 discrete, 2 unified, 3 unified_managed
    flags: u32;                # bit0 async_copy_engine, bit1 peer_access, bit2 fp16, bit3 bf16, bit4 fp8, bit5 int8,
                               # bit6 tensor_cores, bit7 sparse, bit8 atomics64, bit9 virtual_memory, bit10 jit_ok,
                               # bit11 preempt, bit12 ecc
    compute_units: u32;        # cores (cpu), SMs / CUs / NeuronCores / TPU cores
    lanes_per_unit: u16;       # SIMD lanes or warp/wave width
    max_inflight: u16;         # queue depth hint
    peak_gflops_f32: f32;  peak_gflops_bf16: f32;  peak_gops_i8: f32;
    mem_bytes: u64;  mem_bw_gbps: f32;  link_bw_gbps: f32;  link_latency_ns: u32;
    launch_overhead_ns: u32;   # measured at discovery
    page_bytes: u32;  tile_bytes: u32;
    tdp_watts: f32;  thermal_headroom: f32;   # 0..1, updated by telemetry
    isa_level: u32;            # target specific (sm number, gfx number, neuron gen, cpu level)
}
```

Capability descriptor is also stored in the VRE/`vmar` header of a deployed image as `required_caps` / `preferred_caps` bit masks so a loader can reject or degrade early (`E9902`).

# 6. VBF Lowering Tables

Lowering is table-driven: every target owns one `<target>.sel.tbl` (instruction selection) and one `<target>.shape.tbl` (vector width and tile shapes). Reading order is the standard of [`../vbf/14-lowering-to-backends.md`](../vbf/14-lowering-to-backends.md); this section adds the data-parallel rows. Operation families are those of [`../vbf/6-operation-set.md`](../vbf/6-operation-set.md).

| VBF op family | x86_64 | aarch64 | Apple Silicon | nvidia_ptx | amd_* | google_tpu_xla | aws_neuron |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| scalar integer, bit ops | native 1:1 | native 1:1 | native | PTX integer 1:1 | scalar/vector ALU | HLO elementwise | vector engine |
| fp add, mul, fma | SSE/AVX `vfmadd` | `fmla` | `fmla` | `fma.rn` | `v_fma` | `fusion` | tensor/vector |
| reduction | horizontal shuffle tree | `faddp`/`addv`; SVE `faddv` | same | warp shuffle then shared tree | DPP/LDS tree | `reduce` | GPSIMD |
| matmul tile | AMX `tdpbf16ps` else AVX-512 `vdpbf16ps` else AVX2 FMA panel | SME outer product else NEON `bfmmla`/`fmla` | AMX tile ops (in-core) | `mma.sync`/wgmma tile | MFMA / WMMA | `dot` on MXU | tensor engine (128x128 systolic) |
| gather/scatter | AVX-512 `vgather`; else scalar loop | SVE gather; else scalar | scalar loop | native `ld.global` per lane | native | `gather` (slow) | DMA descriptor |
| atomics | `lock` prefix, `cmpxchg16b` | `ldaxp`/`stlxp`, LSE | LSE | `atom` | `global_atomic` | none (functional) | none |
| barrier `$warp/$block/$cluster/$global` | n/a (`$block` = join) | n/a | n/a | `bar.warp.sync`/`bar.sync`/cluster/ kernel boundary | `s_barrier` / kernel boundary | program boundary | engine semaphore |
| memory space map | one space | one space | one space | `global`=`$tier1_vram`, `shared`=`$tier0_cache`, `local`, `const` | `global`, LDS, scratch | HBM, VMEM | HBM, SBUF, PSUM |

**Vector width selection** (CPU): `vec_bits = min(row.max_vector, annotation.vec_hint, runtime_cpuid)`; the VBF `vec<T,N>` type is split or fused to `vec_bits` by legalization; the portable fallback is a scalar loop with `N` unrolled to 4.

**Tile shapes** (`shape.tbl`, M x N x K in elements for the accumulate type):

| Target row | f32 | bf16/f16 | int8 | notes |
| :--- | :--- | :--- | :--- | :--- |
| x86_64 AVX2 | 6x16x* (micro-kernel register block) | 6x16 | 6x16 | cache blocking from `$tier0_cache` size |
| x86_64 AVX-512 | 8x32x* | 8x32 | 8x64 | |
| x86_64 AMX | n/a | 16x16x32 | 16x16x64 | tile registers 8 x 1 KiB |
| aarch64 NEON | 8x12x* | 8x12 | 8x12 | |
| aarch64 SME | VL-agnostic ZA | VL-agnostic | VL-agnostic | |
| apple AMX | 32x32 | 32x32 | 32x32 | |
| nvidia_ptx | 16x8x8 (tf32) | 16x8x16 | 16x8x32 | thread-block tile 128x128x32 default; cluster tile where `sm_90` |
| amd_cdna | 16x16x4 | 32x32x8, 16x16x16 | 16x16x32 | wave64 |
| amd_rdna | 16x16x16 WMMA | 16x16x16 | 16x16x16 | wave32 |
| google_tpu_xla | n/a | 128x128 MXU | 128x128 | XLA owns tiling |
| aws_neuron | 128x128 systolic | 128x128 | 128x128 | PSUM accumulate; compiler owns tiling |

The tile shape of a kernel is a **VBF annotation outcome** (`tile_m`, `tile_n`, `tile_k`) written by the compiler per target; autotuning may override at run time within the descriptor (scheduler doc Section 6).

Cross-target contract: a VBF function record carries one **portable body**; each target adds one **lowered body** keyed by `(function_hash, target_id, isa_level)`. DCVBF recovery sections hold the portable body only, so any target can be re-materialized later ([`../vbf/15-cross-platform-recompilation-procedure.md`](../vbf/15-cross-platform-recompilation-procedure.md)).

# 7. Object and Executable Formats

| OS | Host object / executable | Device module container | Notes |
| :--- | :--- | :--- | :--- |
| Linux, BSD, Android | ELF64 (`ET_DYN` PIE, `PT_NOTE` carries `vetra_caps` note) | PTX / cubin / HSACO / NEFF embedded in section `.vetra_dev` | BSD: OS ABI byte per OS |
| Windows | PE32+ (`.vdev` section) | same blobs | |
| macOS, iOS | Mach-O (`__VETRA,__dev` section), ad-hoc code signature | metallib, ANE package | iOS: AOT only |
| fat binary (Vetra) | `vfat` container: header + table of `(target_id, isa_level, offset, size, sha256)` + blobs; one host object per CPU row, device blobs deduplicated | | selection at load by capability descriptor |
| GPU module container | `vdev`: `magic "VDEV"`, `target_id`, `isa_level`, kernel table (name hash, entry, params layout, shared bytes, regs), payload, **sealing trailer** (Ed25519 signature, [`../seal`](../seal) binding) | | verified before load (command routing doc Section 8) |
| platform-neutral | `.vmar` and VBF itself ([`2-bytecode-and-vmar-image-format.md`](2-bytecode-and-vmar-image-format.md)) | | the always-present fallback |

# 8. Platform-Neutral Fallback

1. Every deployable image contains the VBF portable body (or its `.vmar` bytecode): it runs on any host with a VVM.
2. If no lowered body matches a device, the compile request goes to the **async compile queue** (`COMPILE` command): the VBF body is lowered and finalized in the background by the translational/compilation engine while the first invocations run on the next-best row (interpreter or baseline JIT, [`5-execution-engine-interpreter-and-tiered-jit.md`](5-execution-engine-interpreter-and-tiered-jit.md)); a later work item swaps in the lowered body at a safe point (tier-up).
3. Device order of fallback: preferred accelerator, secondary accelerator, CPU SIMD native, CPU baseline JIT, interpreter. The fallback taken is reported as warning `E9926`, never silently.

# 9. Module Layout

New modules (names without digits except exemption tokens): `platform/vdk/backends/{x86_64,aarch64,apple_silicon,nvidia,amd,tpu,aws_neuron,intel_gpu}/` (each: `src/`, `<target>.sel.tbl`, `<target>.shape.tbl`, `caps.tbl`, `spec/`), `platform/vdk/backends/fat/` (the `vfat` and `vdev` writers). Existing folders `x86_64/src`, `aarch64/src`, `gpu_ptx_spirv`, `gpu_amdgcn`, `tpu_soc`, `neuron` of the scaffolding are the code parts these facades re-export (**PENDING** owner: rename or re-export).

Errors of this document: `E9900` unknown target, `E9901` OS combo unsupported, `E9902` capability missing, `E9928` calling-convention or ABI mismatch; full enum in the command routing doc Section 10.

---

# Cross-Links

[`20-unified-compute-and-memory-model.md`](31-unified-compute-and-memory-model.md) · [`../vdk/10-cross-compilation-and-target-matrices.md`](../vdk/10-cross-compilation-and-target-matrices.md) · [`../vbf/14-lowering-to-backends.md`](../vbf/14-lowering-to-backends.md) · [`../dcvbf/1-overview-and-goals.md`](../dcvbf/1-overview-and-goals.md) · [`../../vetra/targets.md`](../../vetra/targets.md) · [`../../engines/compilation-engine.md`](../../engines/compilation-engine.md)
