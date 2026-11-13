# VETRA BOOTSTRAP ARCHITECTURE: GOOGLE TPU & HETEROGENEOUS SoC SPECIFICATION

- **NOTE**: This specification defines the **Google TPU and Heterogeneous System-on-Chip (SoC) coprocessor targets** for Vetra: Google TPU (v4/v5e/v5p/v6e Trillium), AWS Trainium/Inferentia NeuronCores, Apple Silicon (AMX / SME / Neural Engine / AGX GPU), Qualcomm Hexagon (HVX/HMX NPU/DSP) and ARM DynamIQ hosts. Target IDs and triples are defined in [`targets.md`](targets.md) (rows 6-8, 10).
- **NOTE**: **Public-documentation honesty rule.** Of these accelerators only Qualcomm Hexagon (Hexagon V6x Programmer's Reference, HVX extension manuals) and ARM SME (Arm ARM) have publicly documented instruction encodings. Google TPU, AWS NeuronCore and Apple ANE/AGX have **no public ISA**; Apple AMX is undocumented (reverse-engineered by third parties) and unsupported by the vendor. For those targets this document specifies (a) the vendor's *public* compilation contract (XLA/HLO/PJRT, Neuron NEFF/NKI, Core ML MIL, Metal), (b) the Vetra-defined *abstract* assembly used in specs and tests, and (c) which parts are `PENDING` until a vendor interface exists. Mnemonics shown in `tpu-asm` fences are **Vetra-defined documentation mnemonics**, not vendor encodings; real code generation goes through the vendor driver/runtime JIT, exactly like NVIDIA PTX goes through the CUDA driver ([`vetra-bootstrap-arch-gpu-ptx-cdna-xe.md`](vetra-bootstrap-arch-gpu-ptx-cdna-xe.md)).
- **NOTE**: The bootstrap lineage stays **assembly-rooted and LLVM-free**: accelerator back ends are *outputs* of Stage 2+ (offload artifacts), never inputs of the Stage 0 -> Stage 3 fixed point, and no accelerator toolchain (XLA, `neuronx-cc`, `metal`, Hexagon SDK `hexagon-clang`) is part of the self-hosting path. Where a vendor toolchain is LLVM-based (Metal AIR, Hexagon SDK), Vetra emits the toolchain's *textual source/IR boundary that the runtime compiles* (MSL source via `newLibraryWithSource`, Hexagon assembly through the DSP-side loader) or marks the offline path "outside the lineage".
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard ([`../conventions/dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md)). The `__pipeline__` symbol is privileged strictly to internal Ring-0 supervisor execution.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*` (`E4001`).
- **NOTE**: Related specifications:
  - Master Bootstrap Spec: [`vetra-asm-self-hosting-bootstrap.md`](vetra-asm-self-hosting-bootstrap.md)
  - x86-64 Architecture: [`vetra-bootstrap-arch-x86-64.md`](vetra-bootstrap-arch-x86-64.md)
  - ARM64 Architecture: [`vetra-bootstrap-arch-aarch64.md`](vetra-bootstrap-arch-aarch64.md)
  - GPU Architecture: [`vetra-bootstrap-arch-gpu-ptx-cdna-xe.md`](vetra-bootstrap-arch-gpu-ptx-cdna-xe.md)
  - Tensor engine: [`../engines/tensor-engine.md`](../engines/tensor-engine.md)

## Table of Contents
1. Google TPU (v4 / v5e / v5p / v6e)
2. AWS Trainium / Inferentia NeuronCore
3. Apple Silicon: AMX, SME, ANE, AGX
4. Qualcomm Hexagon (HVX / HMX)
5. `$TpuSocBootstrapFSM` (`$stmac`)
6. Reference supplement: contracts, DMA alignment, memory-tier mapping, numerics, edge cases, verification

---

# 1. GOOGLE TPU ARCHITECTURE (TPU V4 / V5p / V5e / V6e TRILLIUM)

Vetra compiles tensor operations targeting Google TPU Matrix Multiply Units (MXU), Vector Processing Units (VPU) and collective DMA over the Inter-Core Interconnect (ICI).

## 1.1 Generation table (public Google Cloud documentation, per chip unless noted)

| Generation | TensorCores/chip | MXU (size x count per TC) | HBM | Peak BF16 | Interconnect | Notes |
| :--- | :-: | :--- | :--- | :--- | :--- | :--- |
| v4 | 2 | 128x128 x 4 | 32 GiB HBM2, ~1.2 TB/s | ~275 TFLOP/s | 3D torus, optical circuit switches (OCS) | 4 SparseCores/chip for embeddings |
| v5e | 1 | 128x128 x 4 | 16 GiB, ~0.82 TB/s | ~197 TFLOP/s (INT8 ~393 TOP/s) | 2D torus, up to 256 chips/slice | inference/efficiency tier |
| v5p | 2 | 128x128 x 4 | 95 GiB HBM2e, ~2.77 TB/s | ~459 TFLOP/s | 3D torus, up to 8,960 chips | training tier |
| v6e (Trillium) | 1 | **256x256** x 2 | 32 GiB, ~1.6 TB/s | ~918 TFLOP/s | 2D torus, 256-chip pods | doubled MXU edge |

(Numbers are as published at the time of writing; the target descriptor in the build system carries them as data, not as hard-coded constants, so a new generation is a descriptor change. v4/v5p use OCS; v5e/v6e do **not** - "optical ICI" applies only to v4/v5p.)

## 1.2 Programming contract (what is public)

The only supported way to run code on a TPU is to hand the **XLA TPU compiler** a program in **HLO/StableHLO** through **PJRT** (`libtpu.so` plugin: `PJRT_Client_Compile`, `PJRT_LoadedExecutable_Execute`). XLA lowers HLO -> LLO (low-level ops, `TPU-Bin` in [`targets.md`](targets.md)) -> a device binary whose encoding is not published. The Vetra TPU backend therefore:

1. Lowers the Vetra tensor IR (VIR tensor ops from [`../engines/tensor-engine.md`](../engines/tensor-engine.md)) to **StableHLO** (emitted as text or VHLO-versioned bytecode directly by Vetra; no MLIR/LLVM libraries linked).
2. Embeds the module in the offload section of the Vetra executable (same offload-container scheme as PTX/fatbinary; container formats in [`../engines/compilation-engine.md`](../engines/compilation-engine.md) Section 9).
3. At run time `$std::engine` loads the PJRT plugin (`dlopen`-equivalent through the host OS loader) and compiles on first use; the compiled executable is cached keyed by `sha256(module) + topology`.

HLO op -> TPU unit mapping used by the cost model:

| HLO op (StableHLO) | TPU unit | Vetra source |
| :--- | :--- | :--- |
| `dot_general`, `convolution` | MXU (weights stationary, activations streamed) | `A @ B`, `$einsum`, `$diagconv` |
| `add/mul/exp/tanh/select/compare`, elementwise fusion | VPU (8 sublanes x 128 lanes x 32-bit per vreg) | scalar/elementwise ops on `$tensor` |
| `reduce`, `transpose`, cross-lane permute | VPU + cross-lane unit (XLU) | `.sum()`, `.transpose()` |
| `dynamic-slice`, `gather`, `scatter` | scalar core + DMA | indexing |
| `all-reduce`, `all-gather`, `reduce-scatter`, `all-to-all`, `collective-permute` | ICI DMA engines | `$pshard` `AllReduce` etc. |
| `*-start` / `*-done` async pairs (e.g. `all-reduce-start`/`all-reduce-done`) | ICI, overlapped with compute | maps 1:1 to a Vetra `$handle[T]` created at `-start` and awaited at `-done` |
| `infeed`/`outfeed`, host transfer | PCIe DMA | `$stream` / `$handle` transfers |

**Layout and padding.** The vector register is `(8, 128)` x 32 bit = 4 KiB; the native memory tile is `(8,128)` for 32-bit types, `(16,128)` for 16-bit, `(32,128)` for 8-bit (packed). XLA pads the minor two dimensions to the tile; MXU efficiency drops sharply when matmul dimensions are not multiples of 128 (256 on v6e). Shapes are **static**: dynamic shapes are bucketed (compile one executable per shape bucket) - consistent with the conventions rule that data-dependent shapes are rejected on device (`E5000` range, `conditional,control-and-loops.md`). `float32` matmuls use `bf16` MXU passes: XLA precision `DEFAULT` = 1 pass, `HIGH` = 3 passes (bf16x3), `HIGHEST` = 6 passes (~fp32); Vetra's `$deterministic`/`float32` strict mode requests `HIGHEST`.

## 1.3 Memory hierarchy and Vetra `$vmem` tiers

| TPU level | Capacity (order) | Vetra tier mapping |
| :--- | :--- | :--- |
| Vector registers (vregs) | 32-64 x 4 KiB | register-allocated by the TPU compiler |
| VMEM (on-chip vector scratchpad, software managed) | tens of MiB (generation dependent) | `$tier0_cache` (explicitly managed scratchpad semantics; a `$pin_cache` hint) |
| SMEM (scalar memory) | KiB range | compiler internal |
| CMEM (v4 only, on-chip cache) | 128 MiB | `$tier0_cache`-class |
| HBM | 16-95 GiB | `$tier1_vram` (alias `$tier1_hbm`) |
| Host DRAM over PCIe | host | `$tier2_dram` (spill target; paging through async DMA) |

## 1.4 Vetra TPU abstract assembly (documentation mnemonics)

> **PENDING CONVENTION (R2-I2-03)**: the `tpu-asm` fence language and the `vta_*`/`mxu.*`/`dma.*`/`ici.*` mnemonics are a Vetra-defined documentation notation; no vendor encoding or convention document defines them. Proposed: register `tpu-asm` as a documentation fence language owned by this folder and emit it only via `--emit=tpu-asm`.

The block below illustrates the *intended unit-level lowering* of one MXU tile contraction and an overlapped collective, using a Vetra-defined mnemonic set (VTA: Vetra TPU Assembly). It is the textual form used by the Vetra compiler's `--emit=tpu-asm` debug dump and by spec tests; it is **not** the encoding XLA/libtpu consumes (Section 1.2). Semantics follow the public MXU description: the weights tile is latched into the systolic array, activation rows are streamed through (one row vector per cycle after a fill latency of one array edge), results leave the array into accumulators (`MRB`, matrix result buffer) in `fp32`.

```tpu-asm
// =============================================================================
// VTA (Vetra TPU Assembly) - documentation form; NOT a vendor encoding.
// One 128x128 MXU tile contraction (BF16 inputs, FP32 accumulate):
//     Acc[8x128] += Act[8x128] * W[128x128]       (one vreg of activation rows)
// =============================================================================
.text
.globl vta_mxu_contract_bf16
vta_mxu_contract_bf16:
    // HBM -> VMEM staging is performed by async DMA descriptors (not by loads)
    dma.start   d0, hbm[r1 + 0x0000], vmem[0x0000], 32768   // weights tile 128x128 bf16 = 32 KiB
    dma.start   d1, hbm[r2 + 0x0000], vmem[0x8000], 2048    // activation rows 8x128 bf16 = 2 KiB
    dma.wait    d0                                           // consumer-side wait (completion semaphore)
    dma.wait    d1

    // VMEM -> vregs (sublane x lane tile load, (16,128) bf16 native tile)
    vld.tile    v0, vmem[0x8000]
    // Latch weights into the MXU systolic array (weight-stationary dataflow)
    mxu.latch   mxu0, vmem[0x0000]
    // Stream activation rows through the array; results accumulate in fp32
    mxu.push    mxu0, v0, bf16
    mxu.pop     v8, mxu0, f32                                // MRB -> vreg (8x128 fp32)

    // Elementwise epilogue on the VPU, then start an overlapped ring all-reduce
    vadd.f32    v8, v8, v9
    ici.allreduce.start h0, ring0, v8, add                   // -> maps to HLO all-reduce-start
    ret
```

Execution class: DMA issue and MXU push are `ASYNC` (completion via semaphores surfaced as `$handle[T]`/`$intr` events); `dma.wait`/`ici` fences are consumer-side waits inside the device program, never host stalls.

---

# 2. AWS TRAINIUM / INFERENTIA NEURONCORE (targets.md row 7)

Public contract only: models are compiled by the Neuron compiler to a **NEFF** (Neuron Executable File Format) container executed by the Neuron runtime (`libnrt`); custom kernels are written in **NKI** (Neuron Kernel Interface, a Python-embedded tile DSL). NeuronCore-v2 (Trainium1/Inferentia2) contains four engines: **Tensor** (systolic 128x128, BF16/FP16/FP8/INT8), **Vector**, **Scalar**, **GpSimd** (general-purpose SIMD cores programmable in C); on-chip memories are **SBUF** (~24 MiB per core, software-managed, 128 partitions) and **PSUM** (~2 MiB, matmul accumulation); off-chip HBM (trn1: 32 GiB per chip, 2 NeuronCores/chip). Collectives (all-reduce, all-gather, reduce-scatter) run over **NeuronLink** with DMA queues. Vetra's backend emits the same StableHLO-level module as Section 1.2 and relies on `neuronx-cc` at deploy time (outside the bootstrap lineage); native NKI emission is `PENDING` (see `gaps/I2.md`, **R2-I2-05**: NKI is a Python-embedded DSL with no stable textual/binary interchange for a non-Python front end). Memory-tier mapping: SBUF/PSUM -> `$tier0_cache` (scratchpad), HBM -> `$tier1_vram`.

---

# 3. APPLE SILICON: AMX, SME, NEURAL ENGINE, AGX

On Apple Silicon (M1-M4) Vetra distinguishes four execution resources:

| Resource | Public status | Vetra route |
| :--- | :--- | :--- |
| ARM cores (Firestorm.. / M4 P/E) | ISA public (Arm ARM) | AArch64 back end ([`vetra-bootstrap-arch-aarch64.md`](vetra-bootstrap-arch-aarch64.md)) |
| **SME / SME2** (Streaming SVE + `ZA` tile array) | public Arm architecture; present from M4 | preferred matrix path on M4+: `smstart`, `fmopa za0.s, p0/m, p1/m, z0.s, z1.s`, `smstop` |
| **AMX** coprocessor (M1-M3) | **undocumented**, vendor-unsupported; only reachable via `Accelerate`/`BNNS` officially | `PENDING (R2-I2-04)`: direct-encoding path allowed only behind `target_feature = "apple_amx_unsupported"`; default is `Accelerate` calls |
| **ANE** (Neural Engine) | no public ISA; programmed via Core ML (`.mlmodelc`, MIL `mlprogram`) | Vetra emits a Core ML `mlprogram` package (protobuf MIL ops) and loads it with `MLModel` |
| **AGX** GPU | public API (Metal); AIR bitcode is LLVM-based | Vetra emits **Metal Shading Language source** compiled at run time (`newLibraryWithSource`); offline `.metallib` needs Apple's LLVM-based `metal` tool and is outside the lineage |

## 3.1 AMX micro-assembly (reverse-engineered, unsupported)

> **PENDING CONVENTION (R2-I2-04)**: Apple AMX has no vendor documentation or support; the encodings below come from community reverse engineering of M1-M3 and may change. Direct emission is gated behind `target_feature = "apple_amx_unsupported"`; the supported matrix path is SME (M4+) or `Accelerate`.

AMX instructions are `.word`-encoded in the reserved `0x00201000` space: `word = 0x201000 | (op << 5) | Xn`, where `Xn` (low 5 bits) names the general register that carries the 64-bit **operand word** and `op` selects the operation. Opcodes used here: `ldx = 0`, `ldy = 1`, `stx = 2`, `sty = 3`, `ldz = 4`, `stz = 5`, `fma32 = 12`, and `set/clr = 17` (`set` encoded with operand field `0`, `clr` with `1`: `0x00201220` / `0x00201221`). The state is `X` (8 x 64 B), `Y` (8 x 64 B), `Z` (64 rows x 64 B). `fma32` adds the outer product `x[i]*y[j]` (16 x 16 fp32 lanes) into 16 rows of `Z` at stride 4. Operand-word bit fields for `ldx/ldy`: address in bits `0-55`, register index in bits `56-58`, "load two registers" in bit `62`; for `fma32`: X byte offset bits `0-8`, Y byte offset bits `10-18`, Z row bits `20-25`. All AMX code MUST be bracketed by `set` ... `clr`; AMX instructions outside that window raise `SIGILL`. (Source: community reverse engineering of M1; no Apple guarantee - hence the `PENDING` status above.)

```gas
// =============================================================================
// Apple Silicon AMX fp32 outer-product accumulate (M1-M3).  UNSUPPORTED by Apple.
// Computes Z[16x16 fp32] += X[16] (x) Y[16]   one rank-1 update, then stores Z row 0
// x0 = operand: ldx, x1 = operand: ldy, x2 = operand: fma32, x3 = operand: stz
// =============================================================================
.macro AMX_OP op, gpr
    .word (0x00201000 + (\op << 5) + \gpr)
.endm
.text
.globl vetra_apple_amx_fma32_step
vetra_apple_amx_fma32_step:
    AMX_OP 17, 0                    // set   (0x00201220): enable AMX for this thread
    AMX_OP 0, 0                     // ldx   x0 : load 64 B into X[idx(x0)]
    AMX_OP 1, 1                     // ldy   x1 : load 64 B into Y[idx(x1)]
    AMX_OP 12, 2                    // fma32 x2 : Z += X (x) Y
    AMX_OP 5, 3                     // stz   x3 : store one Z row (64 B) to address in x3
    AMX_OP 17, 1                    // clr   (0x00201221): disable AMX
    ret
```

## 3.2 SME streaming kernel (public, M4+)

```gas
// ARM SME (Arm ARM, FEAT_SME): one 16x16 fp32 outer-product accumulate into ZA0.S.
// Requires streaming mode; SVL = 512 bits on Apple M4 (16 x 32-bit lanes).
.text
.globl vetra_sme_fmopa_step
vetra_sme_fmopa_step:
    smstart                          // enter streaming mode + enable ZA (SMSTART = SM and ZA)
    ptrue   p0.s                     // all lanes active
    ld1w    {z0.s}, p0/z, [x0]       // x vector (16 fp32)
    ld1w    {z1.s}, p0/z, [x1]       // y vector (16 fp32)
    zero    {za}                     // clear accumulator
    fmopa   za0.s, p0/m, p0/m, z0.s, z1.s   // ZA0 += z0 (x) z1
    mov     w12, #0                  // ZA slice index register (w12..w15)
    st1w    {za0h.s[w12, 0]}, p0, [x2]      // store horizontal slice 0
    smstop
    ret
```

Caller-saved rule: `smstart/smstop` change the SVE/FP register view; the AAPCS64 SME extension requires lazy-save handling (`TPIDR2_EL0`) around calls that use ZA. Details in [`vetra-bootstrap-arch-aarch64.md`](vetra-bootstrap-arch-aarch64.md).

## 3.3 Mach-O arm64 notes for this target

Mach-O `arm64` executables must be **code-signed** (an ad-hoc signature with a `CodeDirectory` over 16 KiB pages, SHA-256) or the kernel refuses to run them on Apple Silicon; the Vetra Mach-O writer emits `LC_CODE_SIGNATURE` itself (it only needs SHA-256, already in the seed for `Stage 2 == Stage 3`). Page size is 16 KiB, so segment alignment is `0x4000`. Details: master doc Section 16.3.

---

# 4. QUALCOMM HEXAGON (HVX DSP / NPU)

Vetra targets Qualcomm Snapdragon Hexagon DSPs (public: *Hexagon V6x Programmer's Reference Manual*, *Hexagon HVX Programmer's Reference Manual*) utilizing 1024-bit Hexagon Vector eXtensions (HVX; versions v60..v79) and HMX matrix units (v68+).

| Property | Facts |
| :--- | :--- |
| Core | VLIW, up to **4 instructions per packet** (`{ ... }`), packet executes atomically; 6-thread barrel-style hardware threading on the scalar side |
| Scalar registers | `R0-R31` (`R29` = SP, `R30` = FP, `R31` = LR); predicates `P0-P3` |
| Scalar calling convention | args `R0-R5` (64-bit values in pairs `R1:0` ...), return `R0`/`R1:0`, callee-saved `R16-R27`, call = `call label`, return = `jumpr r31` |
| HVX | 32 vector registers `V0-V31` (128 bytes each in 1024-bit mode; 64 B in 512-bit mode), vector predicates `Q0-Q3`, register pairs `V1:0`; loads/stores `vmem`, unaligned `vmemu` |
| `vmem` alignment | the effective address is **silently aligned down** to the vector length (no fault) - an unaligned pointer yields *wrong data*, not a trap; use `vmemu` or an alignment peel |
| VTCM | tightly-coupled vector memory (several MiB on recent SoCs), the HVX/HMX scratchpad; DDR accessed through DMA (`dmstart`/`dmpoll` UDMA) |
| HMX (v68+) | matrix engine operating on 32x32 tiles in VTCM (INT8/FP16 -> accumulators) |
| ELF | `EM_QDSP6 = 164`; `e_flags` encodes the Hexagon ISA revision (`0x68` = V68, `0x73` = V73 ...) |
| Dispatch | host -> DSP through **FastRPC** (`libcdsprpc.so`): an IDL-generated stub/skel pair; the DSP side is a signed shared object loaded into a protection domain (unsigned PD for development) |

## 4.1 Hexagon HVX 1024-bit Vector Kernel

```hexagon
// =============================================================================
// Qualcomm Hexagon HVX 1024-bit elementwise int16 multiply (V66/V68/V73), n vectors
//   r0 = &a (128 B aligned), r1 = &b (128 B aligned), r2 = &out (int32 lanes, 128 B aligned),
//   r3 = number of 128-byte input vectors
//   vmpy(Vu.h, Vv.h) produces a vector PAIR of int32 (even/odd halfword products): v3:2.w
// =============================================================================
.text
.globl vetra_hexagon_hvx_kernel
.type  vetra_hexagon_hvx_kernel, @function
vetra_hexagon_hvx_kernel:
    {
        loop0(.Lhvx_body, r3)           // hardware loop, r3 iterations
    }
    .falign
.Lhvx_body:
    {
        v0 = vmem(r0++#1)               // post-increment by one vector (128 B)
    }
    {
        v1 = vmem(r1++#1)
    }
    {
        v3:2.w = vmpy(v0.h, v1.h)       // 16-bit x 16-bit -> 32-bit, widening into the pair v3:2
    }
    {
        vmem(r2++#1) = v2               // first output vector
    }
    {
        vmem(r2++#1) = v3:2.hi          // second output vector (hi register of the pair = v3)
    } :endloop0
    {
        jumpr r31                       // return to caller
    }
```

> Assembly note: the pair-high store spelling differs between Hexagon assembler versions (`v3` vs `v3:2.hi`); the Vetra emitter always writes the explicit single register `v3`. The kernel above is documentation-grade; encoded packets are produced by the Hexagon back end (parse bits and slot assignment per the Programmer's Reference).

---

# 5. `$TpuSocBootstrapFSM` (`$stmac`)

```vetra
$struct: $state_tpu_soc_init { $var: coprocessor_type: string; $var: hbm_base_addr: uint64; }
$struct: $state_tpu_mxu_ready { $var: systolic_tiles_primed: uint32; $var: dma_ring_online: bool; }
$struct: $state_ane_amx_ready { $var: amx_mode_active: bool; $var: ane_queue_depth: uint32; }
$struct: $state_hvx_npu_ready { $var: hvx_1024_allocated: bool; $var: q6_threads_active: uint16; }
$struct: $state_tpu_soc_active { $var: async_tensor_dispatched: bool; $var: telemetry_ok: bool; }
$struct: $state_tpu_soc_failure { $var: err_code: string; $var: hardware_subsystem: string; }

$stmac: $TpuSocBootstrapFSM {
    $states: [
        $state_tpu_soc_init, $state_tpu_mxu_ready, $state_ane_amx_ready,
        $state_hvx_npu_ready, $state_tpu_soc_active, $state_tpu_soc_failure
    ];
    $initial: $state_tpu_soc_init;
    $transitions: [
        $state_tpu_soc_init -> $state_tpu_mxu_ready,
        $state_tpu_soc_init -> $state_ane_amx_ready,
        $state_tpu_soc_init -> $state_hvx_npu_ready,
        $state_tpu_mxu_ready -> $state_tpu_soc_active,
        $state_ane_amx_ready -> $state_tpu_soc_active,
        $state_hvx_npu_ready -> $state_tpu_soc_active,
        $state_tpu_soc_init -> $state_tpu_soc_failure,
        $state_tpu_mxu_ready -> $state_tpu_soc_failure,
        $state_ane_amx_ready -> $state_tpu_soc_failure
    ];
}
```

---

# 6. REFERENCE SUPPLEMENT: TPU & SOC ACCELERATOR CONTRACTS, DMA ALIGNMENT, EDGE CASES & VERIFICATION

## 6.1 Accelerator Target Contract

| Target | Compute Unit | Memory Hierarchy | Alignment / Tile Mandate |
| :--- | :--- | :--- | :--- |
| Google TPU (`v4`/`v5e`/`v5p`/`v6e`) | 128x128 (v6e: 256x256) MXU + VPU | HBM <-> VMEM <-> vregs (+ CMEM on v4), ICI | `(8,128)` / `(16,128)` / `(32,128)` native tile by element width; async DMA descriptors |
| AWS NeuronCore-v2/v3 | Tensor/Vector/Scalar/GpSimd engines | HBM <-> SBUF <-> PSUM, NeuronLink | 128-partition SBUF layout; PSUM accumulation tiles |
| Apple Silicon (`M1`-`M4`) | AMX (M1-M3) / SME (M4) + ANE + AGX | Unified LPDDR5X / SLC | 64-byte cache-line; AMX row = 64 B; SME `SVL` = 512 b on M4; ANE tensors padded per Core ML |
| Qualcomm Snapdragon (`V66`-`V79`) | Hexagon HVX 1024-bit + HMX + NPU | VTCM <-> DDR | 128-byte (1024-bit) vector alignment (`vmem` aligns down silently) |

Memory-tier mapping across targets (canonical six-tier `$vmem`): accelerator scratchpads (VMEM, SBUF/PSUM, VTCM, SME `ZA`) are `$tier0_cache`-class software-managed regions; accelerator HBM is `$tier1_vram` (alias `$tier1_hbm`); Apple unified memory and SoC DDR are `$tier2_dram`; larger-than-HBM tensors spill to `$tier2_dram`/`$tier3_cxl` by async DMA; `$tier4_zram`/`$tier5_storage` are host-side only.

## 6.2 Edge Cases & Failure Modes

1. **Unaligned HVX access**: `vmem` on a non-128-byte aligned pointer does **not** fault - the hardware aligns the address down and silently reads/writes the wrong 128 bytes. The compiler enforces `align(128)` on `$vec`/`$mat` buffers headed for HVX, inserts peel loops using `vmemu`, and `$debug` builds add an explicit alignment assertion.
2. **MXU shape not a multiple of the tile edge**: compiler pads to `128` (v6e `256`), masks the padding in reductions, and reports the wasted-FLOP ratio under `--diag=tpu-padding`.
3. **Apple AMX availability**: AMX is not present on M4 (replaced by SME) and is never guaranteed by Apple; the target probe (`sysctl hw.optional.*`/`CPUID`-equivalent) selects SME, then `Accelerate`, then NEON; direct AMX encodings run only under the explicit unsupported feature flag. Executing AMX words outside a `set`/`clr` window is `SIGILL`.
4. **TPU HBM capacity overflow**: Large activations exceeding per-chip HBM are rejected at compile time (`E9xxx` accelerator band via the tensor engine) unless the program marks them `$offload`able, in which case they page to host `$vmem.$tier2_dram` through async PCIe DMA descriptors and the step becomes bandwidth-bound.
5. **Dynamic shapes on TPU/NeuronCore**: not supported; shape-bucket recompilation cost is paid once per bucket (cache keyed by shape).
6. **Hexagon unsigned PD / signing**: a DSP library not signed for the target is rejected by the DSP-side loader (`AEE_EUNSIGNED`-class failure); development uses the unsigned-PD path (`DSPRPC` `remote_session_control`), production requires the OEM signature.
7. **Numerical mismatch vs CPU**: TPU/AMX/Tensor-class units accumulate BF16 products in FP32 with their own rounding and denormal policy; reference tests compare with a documented ULP/relative tolerance rather than bit equality (`approx_eq`), and `$deterministic` requires the `HIGHEST`-precision path (TPU) or the scalar reference (Apple).

## 6.3 Pure-Vetra SoC Target Selection and Tile-Padding Example

```vetra
$fn:"select_soc_coprocessor"(bool has_tpu, bool has_sme, bool has_hvx) -> str {
    if (has_tpu) { $ret "tpu_mxu"; }
    if (has_sme) { $ret "apple_sme_m4"; }
    if (has_hvx) { $ret "hexagon_hvx_1024"; }
    $ret "cpu_neon_fallback";
}

$@derive(Clone, Default, PartialEq, Debug)
$struct: PaddedShape {
    uint64 rows;
    uint64 cols;
}

# Round a 2-D tensor shape up to the TPU native tile: (8,128) for 32-bit, (16,128) for 16-bit,
# (32,128) for 8-bit elements.
$fn:"tpu_padded_shape"(uint64 rows, uint64 cols, uint8 elem_bits) -> Result[PaddedShape, str] {
    $var: uint64 sublanes <- 0;
    if (elem_bits == 32) { sublanes <- 8; }
    if (elem_bits == 16) { sublanes <- 16; }
    if (elem_bits == 8)  { sublanes <- 32; }
    if (sublanes == 0)   { $ret Err("unsupported_element_width"); }
    $var: PaddedShape out <- PaddedShape::default();
    out.rows <- ((rows + sublanes - 1) // sublanes) * sublanes;
    out.cols <- ((cols + 127) // 128) * 128;
    $ret Ok(out);
}

$test: "tpu_padding_bf16" {
    $var: PaddedShape p <- tpu_padded_shape(100, 200, 16)?;
    assert_eq(p.rows, 112);
    assert_eq(p.cols, 256);
    $var: PaddedShape q <- tpu_padded_shape(8, 128, 32)?;
    assert_eq(q.rows, 8);
    assert_eq(q.cols, 128);
    assert(tpu_padded_shape(8, 128, 4).is_err());
}
```

> `//` is floor division per the operators doc ([`../conventions/constants,notations-and-operators.md`](../conventions/constants,notations-and-operators.md)); `$@derive` follows `struct,classes-and-functions.md` §2.5.

## 6.4 Performance, Platform & Test Guidance

- **Performance notes**: Double-buffer VTCM/VMEM/SBUF/SLC scratchpads so DMA fills overlap 100% with systolic `fmopa`/`vmpy`/MXU compute; on TPU overlap collectives with compute via `*-start`/`*-done` pairs; on v6e prefer dimensions that are multiples of 256.
- **Test & verification**: Verify tile boundary padding (non-multiple-of-16/128 dimensions) and numerical accuracy (`BF16` -> `FP32` accumulation) against host CPU `$test` suites; CI without hardware runs the StableHLO/MSL/Core ML emitters and validates the artifacts structurally (parseable text, shape/dtype checks) and marks execution tests `SKIP` when no device is present.

## 6.5 Hyper-Async vs. Minimal TPU & SoC Synchronous Gates

Only required, necessary, and important Vetra-internal and TPU/SoC backend-necessary primitives execute synchronously; everything else executes asynchronously via DMA descriptors and completion `$intr` interrupts:

| Execution Mode | TPU / Apple Silicon / Hexagon Operations |
| :--- | :--- |
| **Minimal Synchronous Gates (Internal & Backend-Necessary Only)** | HBM/MXU/VTCM DMA descriptor validation & alignment fence, Ring-0 `__pipeline__` slot commit, `dsb sy` MMIO barrier, AMX `set`/`clr` and SME `smstart`/`smstop` mode switches, and fatal ECC/alignment trap handling |
| **Asynchronous Execution (`$intr`/`$intr_cycle` & `$async`)** | ICI collective DMA (`*-start`/`*-done`), TPU MXU/VPU systolic execution via `PJRT` async execute, Apple ANE/AMX/SME & Hexagon HVX batch dispatch (FastRPC wrapped in a `$tc` worker so callers see `$handle[T]`), `$vmem` tier paging, and completion `$intr` callbacks |

## Cross-Links
[`vetra-asm-self-hosting-bootstrap.md`](vetra-asm-self-hosting-bootstrap.md) · [`vetra-bootstrap-arch-aarch64.md`](vetra-bootstrap-arch-aarch64.md) · [`vetra-bootstrap-arch-gpu-ptx-cdna-xe.md`](vetra-bootstrap-arch-gpu-ptx-cdna-xe.md) · [`targets.md`](targets.md) · [`../engines/tensor-engine.md`](../engines/tensor-engine.md)
