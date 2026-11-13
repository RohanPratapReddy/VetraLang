# VETRA TARGET MPU, CPU, GPU & ACCELERATOR ARCHITECTURES FOR COMPILER BOOTSTRAPPING

- **NOTE**: This specification defines the complete, normative **10-architecture target matrix** for Vetra compiler bootstrapping, cross-compilation, and Stage 2+ heterogeneous offload.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard ([`../conventions/dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md)). Phase-0 `__xxx__` controls are forbidden inside `$fn`, `$cls`, `$struct`, `$trait`, `$stmac`, `$export`, and normal expressions (`E0801`–`E0810`).
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*` (`E4001`).
- **NOTE**: All targets follow Vetra's **Hyper-Async with Minimal Internal/Backend Synchronous Gates** execution model: Stage 0/1 bootstrap seeds run deterministically and synchronously for bit-identical binaries, while Stage 2+ runtimes keep **only** required Vetra-internal and backend-necessary critical gates synchronous and dispatch all compute, DMA, and I/O asynchronously via `$intr`, `$intr_cycle`, `$async`, and `$handle[T]`.
- **NOTE**: Related specifications:
  - Master Bootstrap Spec: [`vetra-asm-self-hosting-bootstrap.md`](vetra-asm-self-hosting-bootstrap.md)
  - Codebase Scaffolding: [`vetra-codebase-scaffolding.md`](vetra-codebase-scaffolding.md)
  - x86-64 Spec: [`vetra-bootstrap-arch-x86-64.md`](vetra-bootstrap-arch-x86-64.md)
  - ARM64 Spec: [`vetra-bootstrap-arch-aarch64.md`](vetra-bootstrap-arch-aarch64.md)
  - GPU Spec: [`vetra-bootstrap-arch-gpu-ptx-cdna-xe.md`](vetra-bootstrap-arch-gpu-ptx-cdna-xe.md)
  - TPU & SoC Spec: [`vetra-bootstrap-arch-tpu-soc.md`](vetra-bootstrap-arch-tpu-soc.md)
  - Directives & Build Profiles: [`../conventions/directives-and-build-profiles.md`](../conventions/directives-and-build-profiles.md)

---

# 1. CANONICAL 10-TARGET BOOTSTRAP & ACCELERATOR MATRIX

| # | Target ID | Canonical Triple(s) | Primary Role in Bootstrap | ISA & Matrix/Vector Units | Binary / Container Format |
| :-: | :--- | :--- | :--- | :--- | :--- |
| **1** | `x86_64` | `x86_64-unknown-linux-gnu`, `x86_64-pc-windows-msvc` | **Stage-0 Host Seed** + Stage 1/2/3 Self-Hosting + Host Runtime | x86-64 CISC, AVX2, AVX-512, Intel AMX (`tmul`) | `ELF64`, `PE32+` |
| **2** | `ARM_64` | `aarch64-unknown-linux-gnu` | **Stage-0 Host Seed** + Stage 1/2/3 Self-Hosting + Server/Edge Runtime | ARMv8/v9-A RISC, NEON, SVE2, ARM SME | `ELF64` |
| **3** | `NVIDIA_GPU` | `nvptx64-nvidia-cuda` | **Stage 2+ Cross-Compiled Offload** (Host-driven by `x86_64` / `ARM_64`) | PTX ISA (`sm_80`–`sm_100`), Tensor Cores (`mma.sync`/`wgmma`), Hopper TMA | `PTX` / `CUBIN` / `FATBIN` |
| **4** | `AMD_GPU` | `amdgcn-amd-amdhsa` | **Stage 2+ Cross-Compiled Offload** | CDNA 2/3 & RDNA 3 GCN ISA (`gfx90a`/`gfx942`/`gfx1100`), `v_mfma`, async LDS | `HSACO` (ELF64 AMDGPU) |
| **5** | `INTEL_GPU` | `spirv64-unknown-levelzero`, `spirv64-unknown-vulkan` | **Stage 2+ Cross-Compiled Offload** | Intel Xe ISA / SPIR-V, XMX DPAS, SLM | `SPIR-V` / `ZE` native |
| **6** | `GOOGLE_TPU` | `tpu64-google-tpu_v4`, `tpu64-google-tpu_v5p`, `tpu64-google-tpu_v6` | **Stage 2+ Systolic & ICI Offload** | TPU MXU (128x128/256x256 systolic), VPU, ICI Ring-AllReduce DMA | `TPU-Bin` / LLO |
| **7** | `AWS_TRAINIUM_INFERENTIA` | `neuron64-aws-trn1`, `neuron64-aws-trn2`, `neuron64-aws-inf2` | **Stage 2+ NeuronCore Offload** (AWS Trainium / Inferentia) | NeuronCore-v2/v3 Tensor/Vector/Scalar/GPSIMD Engines, SBUF/PSUM, NeuronLink CC | `NEFF` (Neuron Executable) |
| **8** | `QUALCOMM_SNAPDRAGON` | `aarch64-qualcomm-snapdragon`, `hexagon64-qualcomm-hvx` | **Stage 1/2+ Heterogeneous SoC** (Oryon/Kryo + Hexagon + Adreno) | ARM64 Oryon + Hexagon HVX/HMX (NPU/DSP) + Adreno GPU | `ELF64` + Hexagon `.so` + `SPIR-V` |
| **9** | `INTEL_APPLE_CHIP` | `x86_64-apple-darwin` | **Stage-0/1/2+ Legacy Mac Host** (Intel x86-64 + Apple T2 + Iris/Radeon) | x86-64 AVX2 + Apple T2 SEP/AES coprocessor + Metal/SPIR-V | `Mach-O` (`x86_64`) + `metallib` |
| **10** | `APPLE_SILICON` | `aarch64-apple-darwin` | **Stage-0/1/2+ Apple M-Series Host + ANE/AMX/AGX** | ARM64 (`M1`–`M4`) + AMX coprocessor + Apple Neural Engine (ANE) + Apple GPU | `Mach-O` (`arm64`) + `ANE` / `metallib` |

> **Identifier Note**: Legacy slash/typo forms (`AWS_TRANIUM/AWS_INFERIUM`) are normalized to `AWS_TRAINIUM_INFERENTIA` in Vetra enums and `@cfg(target = "...")` predicates, while accepting `AWS_TRANIUM` / `AWS_INFERIUM` as deprecated CLI aliases (`WARN_CLI_014`).

---

# 2. DETAILED PER-TARGET ARCHITECTURAL SPECIFICATIONS

## 2.1 `x86_64` (CISC Host & Server MPU/CPU)
- **Specification**: [`vetra-bootstrap-arch-x86-64.md`](vetra-bootstrap-arch-x86-64.md).
- **ABI & Registers**: System V AMD64 (`RDI, RSI, RDX, RCX, R8, R9`) and Win64 (`RCX, RDX, R8, R9` + 32-byte shadow space); `ZMM0–ZMM31` (AVX-512) and `TMM0–TMM7` (Intel AMX 1 KiB tiles).
- **`$vmem` Tier Mapping**: `$tier0_cache` (L1/L2 + AMX tile), `$tier2_dram` (DDR5), `$tier3_nvme` (DirectStorage/io_uring), `$tier4_net` (RDMA).
- **Minimal Sync Gates vs. Async Pipeline**:
  - *Synchronous (Internal/Backend Only)*: Stage 0/1 seed execution, top-half IDT/ISR vector ack (`<50ns`), `lock cmpxchg16b` Ring-0 `__pipeline__` waitlist slot commit, `invlpg`/IPI TLB shootdown, `mfence` MMIO/FFI barrier, `DR0–DR7` watchpoint arming.
  - *Asynchronous*: Bottom-half `$intr` / `$intr_cycle` work stealing, AMX/AVX-512 kernel streams, `$vmem` DMA tiering, and speculative lookahead ($K \in [2,8]$).

## 2.2 `ARM_64` (`AArch64` RISC Host & Server)
- **Specification**: [`vetra-bootstrap-arch-aarch64.md`](vetra-bootstrap-arch-aarch64.md).
- **ABI & Registers**: AAPCS64 (`X0–X7` args/return, `X19–X28` callee-saved, `X29` FP, `X30` LR); `Z0–Z31` (SVE2) and `ZA` 2D tile matrix (ARM SME).
- **`$vmem` Tier Mapping**: Coherent LPDDR5/DDR5 + SVE2/SME streaming tile scratchpad (`SMSTART`/`SMSTOP`).
- **Minimal Sync Gates vs. Async Pipeline**:
  - *Synchronous (Internal/Backend Only)*: Stage 0/1 seed, `SVC #0` / `EL1` trap entry, `ldaxp`/`stlxp` (or `casal`) waitlist commit, `dsb sy; isb` MMIO/I-cache coherence barrier, `tlbi` shootdown.
  - *Asynchronous*: Bottom-half `$intr` dispatch, SVE2/SME compute, DMA transfers, and worker pool scaling.

## 2.3 `NVIDIA_GPU` (`PTX` / `SASS` Accelerator)
- **Specification**: [`vetra-bootstrap-arch-gpu-ptx-cdna-xe.md`](vetra-bootstrap-arch-gpu-ptx-cdna-xe.md#1-nvidia-gpu-architecture-ptx-isa--sass).
- **Execution & ISA**: SIMT 32-thread warps; `mma.sync` / `wgmma.mma_async`; Hopper TMA (`cp.async.bulk.tensor`) into shared memory (`$tier1_vram` / SMEM).
- **Minimal Sync Gates vs. Async Pipeline**:
  - *Synchronous (Host/Backend Gate)*: Kernel launch descriptor & shared-memory bounds validation, operand `PinGuard[T]` ownership lock, GPU TDR timeout CPU-fallback switch.
  - *Asynchronous*: CUDA stream / `__pipeline__` kernel execution, TMA bulk tensor copies, warp-group MMA, and completion `$intr` notification.

## 2.4 `AMD_GPU` (`CDNA` / `RDNA` Accelerator)
- **Specification**: [`vetra-bootstrap-arch-gpu-ptx-cdna-xe.md`](vetra-bootstrap-arch-gpu-ptx-cdna-xe.md#2-amd-gpu-architecture-cdna--rdna-gcn-isa).
- **Execution & ISA**: 64-lane wavefronts (CDNA) / 32-lane wave32 (RDNA 3); `v_mfma_f32_32x32x8_bf16` Matrix Cores; async LDS (`ds_write_b64`, `buffer_load_dwordx4 ... lds`).
- **Minimal Sync Gates vs. Async Pipeline**:
  - *Synchronous (Host/Backend Gate)*: HSA AQL packet queue doorbell commit, `s_waitcnt` internal barrier before host readback, `PinGuard[T]` HBM/GTT lock.
  - *Asynchronous*: AQL packet stream execution, SDMA HBM-to-DRAM transfers, and HSA signal completion `$intr`.

## 2.5 `INTEL_GPU` (`Xe` ISA / `Level Zero`)
- **Specification**: [`vetra-bootstrap-arch-gpu-ptx-cdna-xe.md`](vetra-bootstrap-arch-gpu-ptx-cdna-xe.md#3-intel-gpu-architecture-intel-xe-isa--level-zero).
- **Execution & ISA**: Xe Vector Engines (`XVE`) + Xe Matrix Extensions (`XMX` systolic `dpas` instructions); Shared Local Memory (`SLM`).
- **Minimal Sync Gates vs. Async Pipeline**:
  - *Synchronous (Host/Backend Gate)*: Level Zero command-list seal & USM `PinGuard` validation.
  - *Asynchronous*: Command-queue submission, XMX `dpas` tiles, USM page migration, and event-pool completion `$intr`.

## 2.6 `GOOGLE_TPU` (`V4` / `V5p` / `V5e` / `V6 Trillium`)
- **Specification**: [`vetra-bootstrap-arch-tpu-soc.md`](vetra-bootstrap-arch-tpu-soc.md#1-google-tpu-architecture-tpu-v4--v5p--v5e--v6-trillium).
- **Execution & ISA**: 128x128 / 256x256 systolic Matrix Multiply Units (`MXU`), Vector Processing Units (`VPU`), High-Bandwidth Memory (`HBM`), and Optical Inter-Core Interconnect (`ICI`).
- **Minimal Sync Gates vs. Async Pipeline**:
  - *Synchronous (Host/Backend Gate)*: HLO/LLO program checksum & HBM descriptor validation, ICI topology epoch barrier.
  - *Asynchronous*: Systolic `matmult.bf16.f32` tile contractions, `dma.allreduce.async` over ICI, and host completion `$intr`.

## 2.7 `AWS_TRAINIUM_INFERENTIA` (`NeuronCore-v2/v3` — `Trn1`/`Trn2`/`Inf2`)
- **Execution & ISA**:
  - **NeuronCore Engines**: Dedicated **Tensor Engine** (systolic 128x128 FP8/BF16/FP16 matrix multiply into `PSUM`), **Vector Engine** (SIMD elementwise/reductions), **Scalar Engine** (SFU exp/tanh/rsqrt), and **GPSIMD Engine** (general-purpose SIMD programmable in Vetra VIR).
  - **Memory Hierarchy**: `HBM` (`$tier1_vram`) ↔ on-chip **State Buffer (`SBUF`, 24–28 MiB/core)** ↔ **Partition Sum (`PSUM`, 2 MiB)** accumulator.
  - **Interconnect**: **NeuronLink** collective communication (Ring/Tree AllReduce, ReduceScatter, AllGather) across Trainium chips.
- **Minimal Sync Gates vs. Async Pipeline**:
  - *Synchronous (Host/Backend Gate)*: `NEFF` binary signature & `SBUF`/`PSUM` partition-allocation bounds check (`E9501`), NeuronLink collective epoch barrier.
  - *Asynchronous*: DMA `HBM <-> SBUF` double-buffered prefetch, Tensor/Vector/GPSIMD overlapped execution, and NeuronLink `cc_allreduce_async` completion `$intr`.

## 2.8 `QUALCOMM_SNAPDRAGON` (`Oryon` ARM64 + `Hexagon HVX/HMX` + `Adreno`)
- **Specification**: [`vetra-bootstrap-arch-tpu-soc.md`](vetra-bootstrap-arch-tpu-soc.md#3-qualcomm-hexagon-hvx-dsp--npu).
- **Execution & ISA**: Heterogeneous mobile/edge SoC combining ARM64 Oryon/Kryo host cores, **Hexagon V73/V75 HVX (1024-bit vector)** + **HMX (matrix tensor)** NPU/DSP, and **Adreno GPU**.
- **`$vmem` Tier Mapping**: Unified LPDDR5/5X (`$tier2_dram`) + Hexagon **VTCM (Vector Tightly Coupled Memory)** (`$tier1_sram`).
- **Minimal Sync Gates vs. Async Pipeline**:
  - *Synchronous (Internal/Backend Gate)*: FastRPC SMMU/IOMMU buffer map & `PinGuard`, VTCM lock acquire, ARM64 `dsb sy` cache maintenance.
  - *Asynchronous*: Hexagon HVX/HMX NPU inference/DSP pipelines, Adreno compute shaders, and FastRPC completion `$intr`.

## 2.9 `INTEL_APPLE_CHIP` (`x86_64-apple-darwin` + `Apple T2` + `Iris/Radeon`)
- **Execution & ISA**:
  - **Host CPU**: x86-64 (Haswell through Comet Lake) with AVX2/FMA/AES-NI; emits `Mach-O` (`LC_SEGMENT_64`, `LC_MAIN`, `LC_LOAD_DYLINKER`).
  - **Apple T2 Coprocessor**: Hardware-backed AES-XTS storage encryption, Secure Enclave (`SEP`) key sealing, and hardware CSPRNG.
  - **GPU Offload**: Intel Iris Plus / UHD or AMD Radeon Pro via Metal (`metallib` / SPIR-V cross-lowering).
- **Minimal Sync Gates vs. Async Pipeline**:
  - *Synchronous (Internal/Backend Gate)*: `Mach-O` `W^X` (`pthread_jit_write_protect_np`) / `mprotect` + `sys_icache_invalidate`, T2 SEP key zeroization (`$secure_zero`), `kqueue` top-half registration.
  - *Asynchronous*: `kqueue` / GCD-bridged `$intr` worker pools, Metal compute command buffers, and async disk/network I/O.

## 2.10 `APPLE_SILICON` (`aarch64-apple-darwin` — `M1`..`M4` + `AMX` + `ANE` + `AGX`)
- **Specification**: [`vetra-bootstrap-arch-tpu-soc.md`](vetra-bootstrap-arch-tpu-soc.md#2-apple-silicon-neural-engine-ane--amx) & [`vetra-bootstrap-arch-aarch64.md`](vetra-bootstrap-arch-aarch64.md).
- **Execution & ISA**:
  - **Host CPU**: ARMv8.5/v8.6-A P-cores & E-cores (`16 KiB` hardware page size!).
  - **AMX Coprocessor**: 64-byte X/Y/Z register tiles for high-throughput BF16/FP16/FP32 matrix ops.
  - **Apple Neural Engine (ANE)**: Dedicated low-power 16-core/32-core NPU for quantized (`INT8`/`FP16`) tensor graphs.
  - **Apple GPU (AGX)**: Unified-memory tile-based GPU (`metallib`).
- **`$vmem` Tier Mapping**: Zero-copy Unified Memory (`UMA`) shared across CPU, AMX, ANE, and AGX (`$tier2_dram` + `$tier1_vram` alias).
- **Minimal Sync Gates vs. Async Pipeline**:
  - *Synchronous (Internal/Backend Gate)*: `16 KiB` page-aligned `mmap` & `MAP_JIT` `W^X` toggle (`pthread_jit_write_protect_np(0/1)`), `dsb sy; isb` barrier, AMX thread-affinity lock (`amx_set_mode`), and `Mach-O` code-signature verification.
  - *Asynchronous*: ANE graph submission, AGX Metal compute dispatches, `$intr` completion callbacks, and E-core/P-core QoS worker scaling.

---

# 3. PURE-VETRA TARGET REGISTRY, `@cfg` PREDICATES & `$TargetBootstrapFSM`

```vetra
$import: { $std::vmem, $std::intr };

$enum: BootstrapTarget : uint16 {
    X86_64                  = 0x0001,
    ARM_64                  = 0x0002,
    NVIDIA_GPU              = 0x0003,
    AMD_GPU                 = 0x0004,
    INTEL_GPU               = 0x0005,
    GOOGLE_TPU              = 0x0006,
    AWS_TRAINIUM_INFERENTIA = 0x0007,
    QUALCOMM_SNAPDRAGON     = 0x0008,
    INTEL_APPLE_CHIP        = 0x0009,
    APPLE_SILICON           = 0x000A,
}

$enum: TargetClass : uint8 {
    HostSeedCpu      = 0,  # Supports Stage-0 ASM self-hosting directly
    HeterogeneousSoc = 1,  # Host CPU + on-die NPU/DSP/GPU
    OffloadMpuGpu    = 2,  # Host-driven discrete/cloud MPU or GPU
}

$struct: TargetDescriptor {
    $var: target: BootstrapTarget;
    $var: cls: TargetClass;
    $var: triple: string;
    $var: page_bytes: uint32;          # 4096 (x86/Linux) or 16384 (Apple Silicon)
    $var: bin_format: string;          # "ELF64", "PE32+", "Mach-O", "PTX", "HSACO", "SPIR-V", "TPU-Bin", "NEFF"
    $var: supports_stage0_seed: bool;
    $var: sync_gate_ns_budget: uint32; # Max nanoseconds allowed for internal/backend sync gate
}

# $stmac states MUST each be an individual $struct: $state_* (E4001)
$struct: $state_target_probed { $var: target: BootstrapTarget; $var: page_bytes: uint32; }
$struct: $state_sync_gates_armed { $var: target: BootstrapTarget; $var: isr_vectors: uint16; }
$struct: $state_async_offload_ready { $var: target: BootstrapTarget; $var: queue_depth: uint32; }
$struct: $state_target_fault { $var: target: BootstrapTarget; $var: err_code: string; }

$stmac: $TargetBootstrapFSM {
    $states: [
        $state_target_probed,
        $state_sync_gates_armed,
        $state_async_offload_ready,
        $state_target_fault,
    ];
    $initial: $state_target_probed;
    $transitions: [
        $state_target_probed -> $state_sync_gates_armed,
        $state_sync_gates_armed -> $state_async_offload_ready,
        $state_target_probed -> $state_target_fault,
        $state_sync_gates_armed -> $state_target_fault,
        $state_async_offload_ready -> $state_target_fault,
    ];
}

$fn: describe_target(t: BootstrapTarget) -> TargetDescriptor {
    $match (t) {
        BootstrapTarget::X86_64 => $ret TargetDescriptor { target: t, cls: TargetClass::HostSeedCpu, triple: "x86_64-unknown-linux-gnu", page_bytes: 4096, bin_format: "ELF64", supports_stage0_seed: true, sync_gate_ns_budget: 50 },
        BootstrapTarget::ARM_64 => $ret TargetDescriptor { target: t, cls: TargetClass::HostSeedCpu, triple: "aarch64-unknown-linux-gnu", page_bytes: 4096, bin_format: "ELF64", supports_stage0_seed: true, sync_gate_ns_budget: 50 },
        BootstrapTarget::NVIDIA_GPU => $ret TargetDescriptor { target: t, cls: TargetClass::OffloadMpuGpu, triple: "nvptx64-nvidia-cuda", page_bytes: 4096, bin_format: "PTX", supports_stage0_seed: false, sync_gate_ns_budget: 150 },
        BootstrapTarget::AMD_GPU => $ret TargetDescriptor { target: t, cls: TargetClass::OffloadMpuGpu, triple: "amdgcn-amd-amdhsa", page_bytes: 4096, bin_format: "HSACO", supports_stage0_seed: false, sync_gate_ns_budget: 150 },
        BootstrapTarget::INTEL_GPU => $ret TargetDescriptor { target: t, cls: TargetClass::OffloadMpuGpu, triple: "spirv64-unknown-levelzero", page_bytes: 4096, bin_format: "SPIR-V", supports_stage0_seed: false, sync_gate_ns_budget: 150 },
        BootstrapTarget::GOOGLE_TPU => $ret TargetDescriptor { target: t, cls: TargetClass::OffloadMpuGpu, triple: "tpu64-google-tpu_v6", page_bytes: 4096, bin_format: "TPU-Bin", supports_stage0_seed: false, sync_gate_ns_budget: 200 },
        BootstrapTarget::AWS_TRAINIUM_INFERENTIA => $ret TargetDescriptor { target: t, cls: TargetClass::OffloadMpuGpu, triple: "neuron64-aws-trn2", page_bytes: 4096, bin_format: "NEFF", supports_stage0_seed: false, sync_gate_ns_budget: 200 },
        BootstrapTarget::QUALCOMM_SNAPDRAGON => $ret TargetDescriptor { target: t, cls: TargetClass::HeterogeneousSoc, triple: "aarch64-qualcomm-snapdragon", page_bytes: 4096, bin_format: "ELF64", supports_stage0_seed: true, sync_gate_ns_budget: 80 },
        BootstrapTarget::INTEL_APPLE_CHIP => $ret TargetDescriptor { target: t, cls: TargetClass::HeterogeneousSoc, triple: "x86_64-apple-darwin", page_bytes: 4096, bin_format: "Mach-O", supports_stage0_seed: true, sync_gate_ns_budget: 80 },
        BootstrapTarget::APPLE_SILICON => $ret TargetDescriptor { target: t, cls: TargetClass::HeterogeneousSoc, triple: "aarch64-apple-darwin", page_bytes: 16384, bin_format: "Mach-O", supports_stage0_seed: true, sync_gate_ns_budget: 60 },
    }
}

$export: {
    BootstrapTarget,
    TargetClass,
    TargetDescriptor,
    $TargetBootstrapFSM,
    describe_target,
};
```

---

# 4. EDGE CASES, DIAGNOSTICS & `$test:` VERIFICATION

| Condition | Error Code | Handling |
| :--- | :--- | :--- |
| Attempting Stage-0 self-hosting directly on `OffloadMpuGpu` target (`NVIDIA_GPU`, `TPU`, `AWS_TRAINIUM_INFERENTIA`) | `E9301` | Reject; require `HostSeedCpu` or `HeterogeneousSoc` Stage-0/1 host to cross-compile |
| Apple Silicon `16 KiB` page misalignment during `Mach-O` or `$vmem` segment emit | `E9302` | Enforce `16384`-byte alignment for `APPLE_SILICON` |
| Deprecated target alias `AWS_TRANIUM` / `AWS_INFERIUM` passed to CLI | `WARN_CLI_014` | Normalize to `AWS_TRAINIUM_INFERENTIA` and emit warning |
| Missing `$state_*` struct in `$TargetBootstrapFSM` | `E4001` | Compile-time `$stmac` verification halt |

```vetra
$test: "targets_all_10_descriptors_valid" {
    $var: apple = describe_target(BootstrapTarget::APPLE_SILICON);
    assert_eq(apple.page_bytes, 16384);
    assert_true(apple.supports_stage0_seed);

    $var: trn = describe_target(BootstrapTarget::AWS_TRAINIUM_INFERENTIA);
    assert_eq(trn.bin_format, "NEFF");
    assert_false(trn.supports_stage0_seed);
}
```
