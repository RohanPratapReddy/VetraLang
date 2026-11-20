# VDK: CROSS-COMPILATION & TARGET MATRICES (TRIPLES, CPUS, SYSROOTS, DEVICE BACK ENDS, BYTECODE PORTABILITY)

- **NOTE**: This file describes how the VDK builds for a platform other than the one it runs on: the target matrix, the triple grammar, CPU baselines and features, sysroots and linkers, host and device split compilation, per-target containers and page sizes, what a target needs in order to be a *host* for the toolchain, and how the bytecode path (`.vmar`) relates to native targets. The normative documents are [`../../vetra/targets.md`](../../vetra/targets.md) (the 10-target matrix; **read-only here**), [`../../conventions/directives-and-build-profiles.md`](../../conventions/directives-and-build-profiles.md) Section 4, the architecture documents of `docs/vetra/`, and Section 4.6 of [`../../vetra/vetra-codebase-scaffolding.md`](../../vetra/vetra-codebase-scaffolding.md). This file **cross-references them and does not restate** the architecture details.
- **NOTE (status marks)**: **IMPLEMENTED** = built under `vetra/` (x86-64 Linux only); **DOCUMENTED** = specified in the documents above, not built; **PLATFORM** = defined by this set; **PENDING CONVENTION (R6-VDK-nn)** = see [`15-versioning-compatibility-and-conformance.md`](15-versioning-compatibility-and-conformance.md) Section 9.
- **NOTE (what a target is)**: there are three notions of target in the platform: the **native target** (a triple the back ends emit machine code for), the **VM target** (the VVM, which executes a portable image on any host that has a VVM) and the **device target** (an accelerator reached from a host). They are kept apart below.
- **NOTE (JDK mapping)**: the JDK has one target (the JVM) and cross-platform means "run the same class files anywhere". The VDK has that (bytecode, Section 9) and, unlike the JDK, also cross-compiles native binaries, like `rustc --target` or `clang --target`.

## Table of Contents

1. [Three Kinds of Target](#1-three-kinds-of-target)
2. [The Ten-Target Matrix](#2-the-ten-target-matrix)
3. [Triples, Architecture Names and Aliases](#3-triples-architecture-names-and-aliases)
4. [Target Classes and the Stage-0 Seed](#4-target-classes-and-the-stage-0-seed)
5. [CPU Baselines, Features and Tuning](#5-cpu-baselines-features-and-tuning)
6. [Cross-Compilation Mechanics](#6-cross-compilation-mechanics)
7. [Host and Device Split Compilation](#7-host-and-device-split-compilation)
8. [Containers, Page Sizes and ABIs](#8-containers-page-sizes-and-abis)
9. [The Bytecode Path as a Portable Target](#9-the-bytecode-path-as-a-portable-target)
10. [`@cfg` and Target-Conditional Code](#10-cfg-and-target-conditional-code)
11. [Toolchain Hosts Versus Run Hosts](#11-toolchain-hosts-versus-run-hosts)
12. [Testing Across Targets](#12-testing-across-targets)
13. [Conflicts and Gaps](#13-conflicts-and-gaps)
14. [Implemented Versus Design](#14-implemented-versus-design)
15. [Pending Conventions](#15-pending-conventions)
16. [Cross-Links](#16-cross-links)

---

# 1. Three Kinds of Target

| Kind | What it is | Selected by | Produces | Runs on |
| :--- | :--- | :--- | :--- | :--- |
| native target | CPU architecture, vendor, OS, environment | `--target=<triple>`, `--mcpu` | ELF64, PE32+, Mach-O executables and libraries | that platform, no runtime needed |
| VM target | the VVM (ISA revision 1 and a profile mask) | not selectable today; R6-VDK-06 | `.vmar` image | any host with a VVM at the same or higher ISA revision |
| device target | accelerator architecture reached from a host | `--target=<device triple>` | PTX, cubin, HSACO, SPIR-V, TPU-Bin, NEFF, Hexagon `.so`, metallib | the device, driven by a host runtime |

---

# 2. The Ten-Target Matrix

`targets.md` Section 1 is normative; the table is a view with the VDK-relevant columns. **Offload** targets never run Stage 0 (`E9301`); `HostSeedCpu` and `HeterogeneousSoc` targets can host the toolchain.

| # | Target id | Canonical triples | Role | Container | Class |
| :-: | :--- | :--- | :--- | :--- | :-: |
| 1 | `x86_64` | `x86_64-unknown-linux-gnu`, `x86_64-pc-windows-msvc` | Stage-0 host seed, Stage 1/2/3, host runtime | ELF64, PE32+ | HostSeedCpu |
| 2 | `ARM_64` | `aarch64-unknown-linux-gnu` | Stage-0 host seed, Stage 1/2/3, server and edge runtime | ELF64 | HostSeedCpu |
| 3 | `NVIDIA_GPU` | `nvptx64-nvidia-cuda` | Stage 2+ cross-compiled offload | PTX, cubin, fatbin | OffloadMpuGpu |
| 4 | `AMD_GPU` | `amdgcn-amd-amdhsa` | Stage 2+ offload | HSACO | OffloadMpuGpu |
| 5 | `INTEL_GPU` | `spirv64-unknown-levelzero`, `spirv64-unknown-vulkan` | Stage 2+ offload | SPIR-V, Level Zero native | OffloadMpuGpu |
| 6 | `GOOGLE_TPU` | `tpu64-google-tpu_v4`, `tpu64-google-tpu_v5p`, `tpu64-google-tpu_v6` | Stage 2+ systolic and ICI offload | TPU-Bin, LLO | OffloadMpuGpu |
| 7 | `AWS_TRAINIUM_INFERENTIA` | `neuron64-aws-trn1`, `neuron64-aws-trn2`, `neuron64-aws-inf2` | Stage 2+ NeuronCore offload | NEFF | OffloadMpuGpu |
| 8 | `QUALCOMM_SNAPDRAGON` | `aarch64-qualcomm-snapdragon`, `hexagon64-qualcomm-hvx` | Stage 1/2+ heterogeneous SoC | ELF64, Hexagon `.so`, SPIR-V | HeterogeneousSoc |
| 9 | `INTEL_APPLE_CHIP` | `x86_64-apple-darwin` | Stage 0/1/2+ legacy Mac host | Mach-O, metallib | HeterogeneousSoc |
| 10 | `APPLE_SILICON` | `aarch64-apple-darwin` | Stage 0/1/2+ M-series host with AMX, ANE, AGX | Mach-O, ANE package, metallib | HeterogeneousSoc |

Per-target data the compiler driver holds (`TargetDescriptor`, `compiler/driver/src/targets.vtra`, DOCUMENTED): the target id (`BootstrapTarget` `0x0001`..`0x000A`, the only values `--target` accepts), the class, the triple, `page_bytes` (4096, 16384 on `APPLE_SILICON`), the binary format, whether it supports a Stage-0 seed, and a `sync_gate_ns_budget`:

| Class | `sync_gate_ns_budget` |
| :--- | :-: |
| host CPUs (targets 1, 2) | 50 ns |
| SoCs (8, 9) | 80 ns (Apple Silicon 60 ns) |
| offload (3, 4, 5) | 150 ns |
| offload (6, 7) | 200 ns |

## 2.1 ISA, matrix units and backend gates per target (summary of `targets.md` Section 2)

| # | ISA and matrix or vector units | ABI and registers named | Backend-necessary synchronous gates | Asynchronous work |
| :-: | :--- | :--- | :--- | :--- |
| 1 | x86-64 CISC, AVX2, AVX-512, Intel AMX (`tmul`) | System V (`RDI`, `RSI`, `RDX`, `RCX`, `R8`, `R9`) and Win64 (`RCX`, `RDX`, `R8`, `R9`, 32-byte shadow space); `ZMM0`..`ZMM31`, `TMM0`..`TMM7` | Stage 0/1 seed execution, top-half interrupt acknowledgment (under 50 ns), `lock cmpxchg16b` Ring-0 waitlist slot commit, TLB shootdown, `mfence` MMIO or FFI barrier, `DR0`..`DR7` arming | bottom-half `$intr` work stealing, AMX and AVX-512 kernel streams, `$vmem` DMA tiering, speculative lookahead |
| 2 | ARMv8 and v9-A RISC, NEON, SVE2, SME | AAPCS64 (`X0`..`X7`, `X19`..`X28` callee-saved, `X29` frame, `X30` link); `Z0`..`Z31`, `ZA` tile | Stage 0/1 seed, `SVC #0` trap entry, `ldaxp`/`stlxp` or `casal` waitlist commit, `dsb sy; isb`, `tlbi` shootdown | `$intr` dispatch, SVE2 and SME compute, DMA, worker pool scaling |
| 3 | PTX ISA (`sm_80`..`sm_100`), Tensor Cores (`mma.sync`, `wgmma`), Hopper TMA | warps of 32 threads | kernel launch descriptor and shared-memory bounds validation, `PinGuard[T]` ownership lock, GPU timeout CPU-fallback switch | CUDA streams, TMA bulk copies, warp-group MMA, completion `$intr` |
| 4 | CDNA 2 and 3, RDNA 3 GCN ISA (`gfx90a`, `gfx942`, `gfx1100`), `v_mfma`, async LDS | wavefronts of 64 (CDNA) or wave32 (RDNA 3) | AQL packet queue doorbell commit, `s_waitcnt` before host readback, `PinGuard[T]` HBM or GTT lock | AQL packet streams, SDMA transfers, HSA signal completion |
| 5 | Intel Xe ISA or SPIR-V, XMX `dpas`, shared local memory | Level Zero, Vulkan | command-list seal and USM `PinGuard` validation | command-queue submission, XMX tiles, USM page migration, event-pool completion |
| 6 | TPU MXU (128x128 or 256x256 systolic), VPU, ICI ring all-reduce DMA | HLO and LLO programs | program checksum and HBM descriptor validation, ICI topology epoch barrier | systolic tile contractions, `dma.allreduce.async`, host completion |
| 7 | NeuronCore-v2 and v3 tensor, vector, scalar and GPSIMD engines, SBUF (24 to 28 MiB per core) and PSUM (2 MiB), NeuronLink collectives | NEFF | NEFF signature and `SBUF`/`PSUM` partition bounds check (`E9501`), NeuronLink epoch barrier | double-buffered HBM to SBUF prefetch, overlapped engines, collective completion |
| 8 | ARM64 Oryon or Kryo host, Hexagon V73 and V75 HVX (1024-bit) and HMX, Adreno GPU | ELF64, Hexagon `.so`, SPIR-V | FastRPC SMMU buffer map and `PinGuard`, VTCM lock acquire, `dsb sy` cache maintenance | Hexagon inference, Adreno compute shaders, FastRPC completion |
| 9 | x86-64 (Haswell to Comet Lake) AVX2, FMA, AES-NI, Apple T2 SEP, Metal | Mach-O (`LC_SEGMENT_64`, `LC_MAIN`, `LC_LOAD_DYLINKER`) | `W^X` toggle (`pthread_jit_write_protect_np`) or `mprotect` plus `sys_icache_invalidate`, T2 key zeroization, `kqueue` registration | `kqueue` and GCD-bridged `$intr` pools, Metal command buffers |
| 10 | ARMv8.5 and v8.6-A P and E cores, AMX tiles (64-byte X, Y, Z registers), ANE (16 or 32 cores), AGX GPU | Mach-O arm64, 16 KiB pages | 16 KiB aligned `mmap` and `MAP_JIT` toggle, `dsb sy; isb`, AMX thread-affinity lock, Mach-O code-signature verification | ANE graph submission, AGX Metal dispatch, `$intr` callbacks, core-class QoS scaling |

`$vmem` tier mapping differs per target (for example DDR5 and AMX tiles on x86-64, coherent LPDDR5 and the streaming tile scratchpad on ARM64, Hexagon VTCM on Snapdragon, unified memory aliasing `$tier2_dram` and `$tier1_vram` on Apple Silicon); the mapping is the owner document's and is used by the compiler's tier assignment (file 3, Section 5).

The engines read the budget when they arm a gate. The per-architecture specifications: [`../../vetra/vetra-bootstrap-arch-x86-64.md`](../../vetra/vetra-bootstrap-arch-x86-64.md), [`../../vetra/vetra-bootstrap-arch-aarch64.md`](../../vetra/vetra-bootstrap-arch-aarch64.md), [`../../vetra/vetra-bootstrap-arch-gpu-ptx-cdna-xe.md`](../../vetra/vetra-bootstrap-arch-gpu-ptx-cdna-xe.md), [`../../vetra/vetra-bootstrap-arch-tpu-soc.md`](../../vetra/vetra-bootstrap-arch-tpu-soc.md); target 7 has no architecture specification yet (`targets.md` Section 2.7 only).

---

# 3. Triples, Architecture Names and Aliases

## 3.1 Grammar

A triple is `<arch>-<vendor>-<os>[-<env>]`; accelerator and microarchitecture targets use the shorter `<arch>-<runtime>` forms (`spirv64-vulkan`, `vetra-mpu-v1`).

| Component | Values | `@cfg` predicate |
| :--- | :--- | :--- |
| `<arch>` | `x86_64`, `aarch64`, `riscv64`, `nvptx64`, `spirv64`, `vetra-mpu-v1` (also 32-bit forms for embedded) | `target_arch`, `target_pointer_width`, `target_endian` |
| `<vendor>` | `unknown`, `pc`, `apple`, `nvidia` | `target_vendor` (PENDING `R2-A4-06`) |
| `<os>` | `linux`, `windows`, `darwin`, `none`, `cuda` | `target_os` |
| `<env>` | `gnu`, `musl`, `msvc` | `target_env` |

`vetrac print target-list`, `target-cpus`, `target-features`, `sysroot`, `cfg` enumerate what the installed toolchain supports; an unknown triple is `ERR_CLI_BAD_TARGET_TRIPLE` (`E9239`) or, for a global flag, `ERR_CLI_BAD_FLAG` (`E9230`) with a suggestion; a target no back end handles is `ERR_COMP_UNSUPPORTED_TARGET` (`E9223`).

## 3.2 The manifest list

The scaffolding manifest `$targets` lists the ten targets' triples first in `targets.md` order, then three extras that have **no row** in the ten-target matrix:

| Extra triple | Back end | Container | Stage-0 seed | Spec |
| :--- | :--- | :--- | :-: | :--- |
| `aarch64-pc-windows-msvc` | `compiler/backends/aarch64` | PE32+ | no (cross) | same as `ARM_64` |
| `riscv64-unknown-none` | `compiler/backends/riscv64` | ELF64 | no (cross) | none: "lowering spec is a GAP" |
| `vetra-mpu-v1` | `compiler/backends/npu_mpu` | MPU image | no | [`../../engines/tensor-engine.md`](../../engines/tensor-engine.md) |

## 3.3 Aliases and the `--target` spelling

The CLI global flag lists short architecture names (`x86_64`, `aarch64`, `riscv64`, `nvptx64`, `spirv64`, `vetra-mpu-v1`); `targets.md` lists ten target ids and canonical triples; the directives document lists five triples (`x86_64-unknown-linux-gnu`, `x86_64-pc-windows-msvc`, `aarch64-unknown-linux-gnu`, `aarch64-apple-darwin`, `nvptx64-nvidia-cuda`). The union is accepted: a short name selects the default triple of that architecture; the ten ids and triples of `targets.md` are the canonical forms. The deprecated aliases `AWS_TRANIUM` and `AWS_INFERIUM` normalize to `AWS_TRAINIUM_INFERENTIA` with `WARN_CLI_014`. The `--cross-arch=x86_64,aarch64` flag of `vetra bootstrap` additionally requires both architectures' digests to agree (`ERR_BOOT_014`).

---

# 4. Target Classes and the Stage-0 Seed

| Class | Meaning | Can host Stage 0 | Examples |
| :--- | :--- | :-: | :--- |
| `HostSeedCpu` | CPU target with an assembly seed compiler | yes | 1, 2 |
| `HeterogeneousSoc` | host CPU plus on-die NPU, DSP or GPU | yes (host CPU) | 8, 9, 10 |
| `OffloadMpuGpu` | host-driven discrete or cloud accelerator | no (`E9301`) | 3, 4, 5, 6, 7 |

Seeds: `primitive_x86_64.asm` (BUILT, Linux ELF64; Win64 and Mach-O output not built), `primitive_aarch64.s` (specified; AAPCS64, Linux ELF and Darwin Mach-O flavours via `.ifdef DARWIN`; not built). A request for Stage 0 on an offload target is rejected with `E9301`; the page-alignment check for `APPLE_SILICON` (16384) is `E9302`, enforced in the Mach-O writer and in `$vmem` segment emission.

---

# 5. CPU Baselines, Features and Tuning

| x86-64 level | Required features | AArch64 level | Required features |
| :--- | :--- | :--- | :--- |
| `x86-64` (v1) | SSE2 | `armv8.0-a` | NEON, FP |
| `x86-64-v2` | SSE4.2, POPCNT | `armv8.2-a` | FP16, DotProd |
| `x86-64-v3` | AVX2, BMI2, FMA | `armv8.5-a` | MTE, BTI, PAC |
| `x86-64-v4` | AVX-512 F, BW, CD, DQ, VL | `armv9-a` | SVE2 |
| `native` | whatever the build host reports | `native` | same |

| Flag | Effect |
| :--- | :--- |
| `--mcpu=<cpu>` / `-C target-cpu` | scheduling and ISA baseline: `native`, `znver4`, `sapphirerapids`, `neoverse-v2`, `apple-m3`, `sm_90`, ... validated against the selected target's CPU table |
| `-C target-feature=+avx512f,-sse4a,+sve2,+sme` (alias `--mattr`) | explicit features; unknown names are `ERR_CLI_BAD_CODEGEN_OPTION` (`E9234`) |
| `--mcpu=native` | probes the host (`CPUID`, `ID_AA64*`); **forbidden in `$bootstrap` and `--deterministic` builds**; not reproducible across hosts |
| `-C relocation-model`, `-C code-model` | `pic`, `pie`, `static`, `dynamic-no-pic`; `small`, `medium`, `large`, `kernel` |
| `-C soft-float`, `float-abi` | FPU use |

An instruction a feature level lacks is never emitted; runtime dispatch is the way to use newer instructions in a baseline binary. Requesting AVX-512 lowering on a target without the feature bit falls back to the widest supported width with a warning, never an illegal instruction.

---

# 6. Cross-Compilation Mechanics

Rules (directives document Section 4.2):

1. `vetra build --target=<triple> --profile=<name>`; the **host** triple is used for `$build_dependencies`, Phase-0 scripts, `$comptime` evaluation of user code and `$@derive` plug-ins; the **target** triple for everything that ends up in the artifact. Constants computed at compile time use target sizes.
2. A sysroot (`--sysroot <dir>`) supplies the target C library headers and libraries for `@link(...)` FFI; a sysroot lacking the target libc or runtime stubs is `ERR_CLI_SYSROOT_INVALID` (`E9247`); without a sysroot, FFI to libc fails at link time with a toolchain diagnostic. Bundled sysroots are **not** provided ("Zig-style bundled sysroots are not provided"), R6-VDK-18.
3. Linker selection follows the triple (`ld.lld` for ELF, `link.exe` or `lld-link` for PE, `ld64.lld` for Mach-O) and is overridable with `-C linker=...`; the built-in `vlink` is the default of the compilation engine (R6-VDK-08).
4. `@cfg(target_*)` is evaluated against the **target**; code that must run at build time on the host uses the host-only `$build` override profile.
5. Accelerator triples compile only device-side items (kernels and `$pico_routine` bodies).
6. Cross compilation uses the host's own `vetrac` (a Stage-2 compiler), never the target's; one build graph per `$targets` entry.

Reproducibility of a cross build is the same as a native one: sorted inputs, hash-derived identity, no timestamps (file 3, Section 10). A cross target is described by `registrar.pkg.yml` `$targets` and `__mk_cross_target_toolchain_matrix_map__` in a `.vtramk` ([`5-build-system-and-vtramk-makefiles.md`](5-build-system-and-vtramk-makefiles.md) Section 3).

## 6.1 Example command lines

```text
vetrac build main.vtra --target=aarch64-unknown-linux-gnu -O3 -o my_app_arm64
vetrac build main.vtra --target=aarch64-apple-darwin -O3 -o my_app_mac
vetra build --target=aarch64-unknown-linux-gnu --profile=$release --sysroot /opt/sysroots/aarch64
vetra bootstrap --verify-sha256 --cross-arch=x86_64,aarch64
```

---

# 7. Host and Device Split Compilation

| Step | Rule |
| :--- | :--- |
| partition | host code and device kernels are compiled separately; a `$pl` stage with `SIME` on a GPU `$pu` is outlined into a kernel function |
| embedding | the device image is embedded in the host object (a `fatbin` section) and registered at load time |
| launch configuration | chosen from the target's occupancy model (registers per thread, shared memory per block, warp size 32 on NVIDIA, wave32 or wave64 on AMD) |
| memory spaces | `global` (`$tier1_vram`), `shared`/LDS/SLM (`$tier0_cache`), `local`, `const`, `texture` |
| barriers | `$warp`, `$block`, `$cluster`, `$global` scopes lower to the instruction forms of the compilation engine Section 8.3 |
| shared-memory layout | bank-conflict-free padding and swizzles |
| device libraries | PTX (`sm_80`..`sm_100`), HSACO (`gfx90a`, `gfx942`, `gfx1100`), SPIR-V, TPU-Bin, NEFF, Hexagon HVX or HMX, metallib; delivered to hosts as VRE **device add-ons** (`lib/devices` in the kit, `lib/native/<device-target>` in the VRE) |
| no device present | `vetra check` and `vetra build` work without hardware; `vetra test` marks device tests `ignored`; the build graph exercises device back ends only through emit-and-verify tests (container structure, instruction text); a missing device marks the test `SKIP`, never `PASS` |
| `--target` validation | a non-native `--target` for `vetra run` without an emulation backend is `ERR_CLI_TARGET_NO_EMULATION` (`E9265`); `--profile=$baremetal` cannot run on a hosted OS (`E9264`) |

---

# 8. Containers, Page Sizes and ABIs

| Target family | Container | ABI | Page |
| :--- | :--- | :--- | :-: |
| x86-64 Linux, macOS (Intel) | ELF64, Mach-O | System V AMD64 | 4096 |
| x86-64 Windows | PE32+ | Microsoft x64 (32-byte shadow space) | 4096 |
| AArch64 Linux, Snapdragon host | ELF64 | AAPCS64 | 4096 (`p_align` 0x10000 safe for 4, 16, 64 KiB) |
| Apple Silicon | Mach-O arm64 | AAPCS64 with Apple differences (`x18` reserved, variadics on the stack) | **16384** |
| NVIDIA | PTX, cubin, fatbin | PTX ISA | 4096 |
| AMD | HSACO | HSA | 4096 |
| Intel | SPIR-V, Level Zero | | 4096 |
| TPU | TPU-Bin, LLO | | 4096 |
| Neuron | NEFF | | 4096 |

The container writers and their rules are in [`4-assembler-linker-and-image-tools.md`](4-assembler-linker-and-image-tools.md) Section 8.

---

# 9. The Bytecode Path as a Portable Target

A `.vmar` image is architecture-neutral: registers are 64-bit, the instruction words are fixed 32-bit, the checks are host-independent, and the same image runs on every host with a VVM of the same or higher ISA revision with the same profile bits. It therefore *replaces* cross-compilation for programs that can run on the VM: build once, run on x86-64, AArch64 and any future host.

| Question | Answer |
| :--- | :--- |
| How is a VM target chosen at build time? | not defined (R6-VDK-06): the driver documents have no `vmar` emit kind. Implemented path: `vmtool compile` |
| Which language level? | level 0 only (the integer profile), with the primitive compiler's front end |
| Is the image deterministic across hosts? | yes: no path, time or host address enters it; two builds are byte identical |
| What does the VM add to cross builds? | a **differential oracle**: a program compiled natively and the same program on the VM must agree; the repository's `differential` layers use it |
| What about checkpoint portability? | a task checkpoint is ISA-neutral (OSR map plus register snapshot) and may migrate between `x86_64` and `aarch64` (`--target-arch`); see file 7 |
| Native performance | the VM is `33x`..`118x` slower than native on the four measured programs (VVM set); production uses native or the JIT |

## 9.1 VBF as the Second Portable Path (DESIGN)

A `.vmar` is portable only for programs inside the VM profile mask (the integer profile today). The platform design adds a **second portable path** for everything else: the VBF module ([`../vbf/1-overview-and-goals.md`](../vbf/1-overview-and-goals.md)), a canonical, target-independent form of MIR-level VIR that is **lowered per target** later, by `vetra vbf lower --target <triple>` on a build host or by the VRE's rematerialization of a sealed binary. The two paths do not exclude each other: the `.vmar` is itself one of the lowering targets of a VBF module ([`../vbf/14-lowering-to-backends.md`](../vbf/14-lowering-to-backends.md)).

| Question | `.vmar` path (this Section) | VBF path |
| :--- | :--- | :--- |
| what is shipped | an executable image for the VVM | a target-erased module (plus, for sharing, a sealed container) |
| what runs it | the VVM on any host | a native binary lowered for the host, or a `.vmar` when the module fits the profile mask |
| target selection | none at build time (R6-VDK-06) | at lowering: `--target <triple>` with the grammar and aliases of Section 3, `--mcpu` per Section 5; `--mcpu native` is refused with `--deterministic` |
| covered targets | every VVM host | the targets that have a back end and a lowering specification; **RISC-V has none yet** (R8-VBF-23), so a VBF module cannot be lowered to `riscv64-unknown-none` until it exists |
| determinism | byte-identical images | byte-identical modules and, given identical lowering build id and library set, byte-identical lowered output ([`../vbf/14-lowering-to-backends.md`](../vbf/14-lowering-to-backends.md) Section 8) |
| when to choose | programs on the VM profile, differential testing | programs that need native speed on a machine that was not a build target, libraries shipped compactly, sealed redistribution across OS and CPU |

Cross-compilation proper (Section 6) is unchanged: building natively for another target from source remains the primary route; the VBF path moves the **target decision** from build time to lowering time. Exit statuses and the full option tables of `vetra vbf lower` are in [`../vbf/19-tooling-and-cli-commands.md`](../vbf/19-tooling-and-cli-commands.md) Section 7.

---

# 10. `@cfg` and Target-Conditional Code

| Mechanism | Form |
| :--- | :--- |
| predicates | `@cfg(target_arch = "aarch64")`, `@cfg(all(target_arch = "aarch64", target_os = "darwin"))`, `@cfg(layer = "core")` (proposed), `--cfg name[=value]`, `--check-cfg` |
| dependencies | `target: '@cfg(target_os = "windows")'` in a manifest dependency |
| symbol existence | `$iffn`, `$ifcls`, `$ifstruct`, `$elif`, `$else`, `$endif` directives |
| evaluation | at compile time against the target; branches that do not apply are pruned before type checking (but are parsed) |
| examples | `cache_line_bytes()`: 64 on x86-64 and Linux AArch64, 128 on Apple Silicon |

---

# 11. Toolchain Hosts Versus Run Hosts

| Host kind | Needs | Examples |
| :--- | :--- | :--- |
| build host | the VDK for that host triple (Stage-0 or Stage-2 `vetrac` for it) | x86-64 Linux, Windows; AArch64 Linux; Apple hosts |
| run host (native binary) | nothing, or the optional shared native bindings | any target the binary was built for |
| run host (bytecode) | a VRE or VVM | any host |
| device host | a host runtime plus device add-ons | GPU, TPU, Neuron hosts |
| CI host without devices | emit-and-verify only | |

The implemented toolchain is a **Linux x86-64 host toolchain with a Linux x86-64 target**: `primitive_x86_64` and the bootstrap compiler both emit static Linux ELF64 only, and need only GNU `as` and `ld` (the primitive build) plus `sh`, coreutils, `awk`. Emulation for other architectures in tests is observer-level (`qemu-aarch64` user mode on x86-64, Intel SDE for AVX-512 and AMX, `wine` for PE), per the bootstrap document Section 19.

---

# 12. Testing Across Targets

| Layer | Rule |
| :--- | :--- |
| per-target suites | `tests/backends/` one suite per target and per container (ELF64, PE32+, Mach-O, HSACO, SPIR-V, NEFF) |
| differential | x86-64 versus AArch64 (QEMU user mode) results compared; `-O0` versus `-O3` equivalence under random programs; tier 0 versus JIT tier 3 |
| memory-model litmus tests | MP, SB, LB, IRIW, 2+2W on both ISAs |
| ABI conformance | an aggregate-passing corpus checked against the platform C compiler for System V, Win64, AAPCS64 |
| bootstrap | `vetra bootstrap --verify-sha256 --cross-arch=x86_64,aarch64` per release |
| device | emit-and-verify without hardware; execution only where the device exists, otherwise `SKIP` |

None of the target suites exists yet; the implemented ones test the x86-64 seed (file 12).

---

# 13. Conflicts and Gaps

| Id | Item | Resolution |
| :-: | :--- | :--- |
| X-1 | CLI `--target` short names versus `targets.md` ids and triples versus directives' five triples | the union, Section 3.3 |
| X-2 | `riscv64`, `vetra-mpu-v1`, `aarch64-pc-windows-msvc` are in the manifest and the CLI list but not in `targets.md` | PLATFORM: accepted as extras with no Stage-0 seed; `targets.md` is not edited |
| X-3 | `targets.md` lists no BSD target; the compilation engine mentions ELF for BSD | BSD layouts PENDING (R6-VRE-07) |
| X-4 | bundled sysroots not provided; C libc for FFI comes from the user | R6-VDK-18 |
| X-5 | linker: built-in `vlink` versus external `ld.lld`, `link.exe`, `ld64.lld` | R6-VDK-08 |
| X-6 | no `vmar` target in the driver | R6-VDK-06 |
| X-7 | Neuron has no architecture specification | `targets.md` 2.7 only |
| X-8 | `vetra run --target=<non-native>` requires an emulation backend that is not specified | `ERR_CLI_TARGET_NO_EMULATION` |
| X-9 | the VBF lowering has no RISC-V specification and no `targets.md` entry for `riscv64-unknown-none` | R8-VBF-23 (owned by the VBF set); `vetra vbf lower` refuses the target with `ERR_COMP_UNSUPPORTED_TARGET` |

---

# 14. Implemented Versus Design

| Item | State |
| :--- | :--- |
| Linux x86-64 ELF64 emission for levels 0 to 1b (and parts of 1c) | IMPLEMENTED |
| AArch64 seed, PE32+, Mach-O output | not built |
| any optimizing back end, any device back end | not built |
| target registry (`targets.vtra`) | not built |
| VM images | IMPLEMENTED for level 0 |
| cross-architecture bootstrap check | DESIGN |

---

# 15. Pending Conventions

| Id | Subject |
| :--- | :--- |
| R6-VDK-06 | a VM target and `--emit=vmar` |
| R6-VDK-08 | linker selection |
| R6-VDK-18 | sysroot policy for cross-compilation |
| R6-VDK-09 | profile names used per target |

Owned elsewhere and used in Section 9.1: `R8-VBF-23` (RISC-V lowering), `R8-VBF-26` (the `vetra vbf` commands).

---

# 16. Cross-Links

[`3-compiler-pipeline-and-bytecode-generation.md`](3-compiler-pipeline-and-bytecode-generation.md) · [`4-assembler-linker-and-image-tools.md`](4-assembler-linker-and-image-tools.md) · [`12-bootstrap-and-reproducible-builds.md`](12-bootstrap-and-reproducible-builds.md) · [`../vre/1-runtime-contents-and-installed-layout.md`](../vre/1-runtime-contents-and-installed-layout.md) · [`../../vetra/targets.md`](../../vetra/targets.md) · [`../../vetra/vetra-codebase-scaffolding.md`](../../vetra/vetra-codebase-scaffolding.md) · [`../../conventions/directives-and-build-profiles.md`](../../conventions/directives-and-build-profiles.md)


---

## ADDENDUM (add-only): UNIFIED COMPUTE AND MEMORY

The ten-target matrix is refined into per-OS and per-ISA backend target ids (`x86_64_linux` ... `aarch64_ios`, `apple_silicon_*`, `nvidia_ptx`, `nvidia_sass`, `amd_gcn`, `amd_rdna`, `amd_cdna`, `google_tpu_xla`, `aws_neuron`, `intel_gpu_spirv`) with capability descriptors, lowering tables, object formats (ELF64, PE32+, Mach-O, `vfat`, `vdev`) and the VBF fallback (doc 30). New facades `platform/vdk/backends/{x86_64,aarch64,apple_silicon,nvidia,amd,tpu,aws_neuron,intel_gpu}`.

Set: [`30`](../vvm/30-unified-compute-and-memory-backend-targets.md) targets · [`31`](../vvm/31-unified-compute-and-memory-model.md) memory · [`32`](../vvm/32-unified-compute-and-memory-scheduler.md) scheduler · [`33`](../vvm/33-unified-compute-and-memory-command-routing.md) commands, state machines, errors `E9900..E9979` (PENDING owner confirmation) · [`34`](../vvm/34-unified-compute-and-memory-worked-example.md) example · [`35`](../vvm/35-unified-compute-and-memory-gaps.md) gaps. Status: DESIGN.
