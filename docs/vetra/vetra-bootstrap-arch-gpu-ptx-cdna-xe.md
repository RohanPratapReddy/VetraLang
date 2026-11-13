# VETRA BOOTSTRAP ARCHITECTURE: GPU (NVIDIA PTX, AMD CDNA/RDNA, INTEL Xe) SPECIFICATION

- **NOTE**: This specification defines the complete, concrete **GPU coprocessor assembly architectures** for bootstrapping and executing Vetra's asynchronous runtime across NVIDIA (PTX/SASS), AMD (CDNA/RDNA GCN), and Intel (Xe ISA / Level Zero).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard ([`../conventions/dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md)). The `__pipeline__` symbol is privileged strictly to internal Ring-0 supervisor execution.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*` (`E4001`).
- **NOTE**: Related specifications:
  - Master Bootstrap Spec: [`vetra-asm-self-hosting-bootstrap.md`](vetra-asm-self-hosting-bootstrap.md)
  - x86-64 Architecture: [`vetra-bootstrap-arch-x86-64.md`](vetra-bootstrap-arch-x86-64.md)
  - ARM64 Architecture: [`vetra-bootstrap-arch-aarch64.md`](vetra-bootstrap-arch-aarch64.md)
  - TPU & SoC Architecture: [`vetra-bootstrap-arch-tpu-soc.md`](vetra-bootstrap-arch-tpu-soc.md)

---

# 1. NVIDIA GPU ARCHITECTURE (PTX ISA & SASS)

NVIDIA GPU compilation emits target-independent **PTX ISA** (version 8.0+, compute capabilities `sm_80`, `sm_90`, `sm_100`) which the internal JIT driver translates into streaming assembly (SASS).

## 1.1 Non-Blocking Asynchronous Tensor Memory Accelerator (TMA) & `cp.async`
```ptx
// =============================================================================
// Vetra Asynchronous Memory Staging Kernel: Hopper TMA Bulk Copy
// Copies a 2D matrix tile asynchronously from Global Memory into Shared Memory
// =============================================================================
.version 8.2
.target sm_90
.address_size 64

.visible .entry vetra_async_tma_stage_tile(
    .param .u64 tma_desc_ptr,
    .param .u32 coord_x,
    .param .u32 coord_y
)
{
    .reg .u64 %desc;
    .reg .u32 %cx, %cy;
    .shared .align 1024 .b8 smem_tile[16384]; // 16 KiB Shared Memory Tile Buffer
    .reg .b64 %smem_addr;

    ld.param.u64 %desc, [tma_desc_ptr];
    ld.param.u32 %cx, [coord_x];
    ld.param.u32 %cy, [coord_y];

    // Convert shared memory symbol to generic 64-bit pointer
    cvta.to.shared.u64 %smem_addr, smem_tile;

    // Asynchronous non-blocking TMA bulk copy: zero CPU/Warp stalls
    cp.async.bulk.tensor.2d.shared::cluster.global.mbarrier::complete_tx::bytes
        [%smem_addr], [%desc, {%cx, %cy}], [mbarrier_addr];

    ret;
}
```

## 1.2 Warp-Level Fused Tensor Core Matrix Multiply (`mma.sync`)
```ptx
// -----------------------------------------------------------------------------
// Warp Matrix Multiply-and-Accumulate (m16n8k16 BF16 to FP32)
// Computes D[16x8] = A[16x16] * B[16x8] + C[16x8]
// -----------------------------------------------------------------------------
.visible .func vetra_warp_mma_bf16(
    .reg .b32 %a0, %a1, %a2, %a3,
    .reg .b32 %b0, %b1,
    .reg .f32 %c0, %c1, %c2, %c3
)
{
    .reg .f32 %d0, %d1, %d2, %d3;

    // Systolic matrix multiply instruction on Tensor Cores
    mma.sync.aligned.m16n8k16.row.col.f32.bf16.bf16.f32
        {%d0, %d1, %d2, %d3},
        {%a0, %a1, %a2, %a3},
        {%b0, %b1},
        {%c0, %c1, %c2, %c3};

    ret;
}
```

---

# 2. AMD GPU ARCHITECTURE (CDNA & RDNA GCN ISA)

AMD GPU compilation targets **CDNA 2/3** (`gfx90a`, `gfx940`) and **RDNA 3** (`gfx1100`) via ROCm HSA runtime dispatch.

## 2.1 Wavefront Matrix Cores (`v_mfma`)
```gcn
; ==============================================================================
; AMD CDNA Matrix Core Fused Multiply-Add (MFMA) Kernel (gfx90a/gfx940)
; Computes 32x32x8 matrix contraction in BF16 precision with FP32 accumulator
; Inputs: V[0:3] = Matrix A, V[4:7] = Matrix B, Acc[0:15] = Accumulator
; ==============================================================================
.text
.globl vetra_mfma_bf16_32x32
.p2align 8
vetra_mfma_bf16_32x32:
    ; Issue asynchronous global memory read into Vector GPRs
    global_load_dwordx4 v[0:3], v[16:17], off glc slc
    global_load_dwordx4 v[4:7], v[18:19], off glc slc

    ; Non-blocking wait for memory loads
    s_waitcnt vmcnt(0)

    ; Matrix Core Fused Multiply-Accumulate 32x32x8 (BF16 to FP32)
    v_mfma_f32_32x32x8_bf16 a[0:15], v[0:3], v[4:7], a[0:15]

    ; Store accumulated matrix tile to Local Data Share (LDS) asynchronously
    ds_write_b64 v[20], a[0:1]
    s_waitcnt lgkmcnt(0)
    s_endpgm
```

---

# 3. INTEL GPU ARCHITECTURE (INTEL Xe ISA & LEVEL ZERO)

Intel GPU compilation targets **Xe-HP**, **Xe-HPC** (Ponte Vecchio), and **Xe2** (Battlemage) via SPIR-V Level Zero execution.

## 3.1 Xe Matrix Extension (XMX) Dot Product Accumulate Systolic (`dpas`)
```intel-xe
// =============================================================================
// Intel Xe XMX Systolic Matrix Multiply Kernel (dpas.8x8)
// Computes r[0:7] += dpas(8, 8, r[8:15], r[16:19]) in BF16
// =============================================================================
.decl A_tiles v_type=GPR type=bf16 length=32
.decl B_tiles v_type=GPR type=bf16 length=32
.decl C_accum v_type=GPR type=f32  length=64

vetra_intel_xe_dpas_kernel:
    // Asynchronous load from Shared Local Memory (SLM) into GPR registers
    send.slm (M1, 16) A_tiles, null, 0x04, 0x02100000

    // Systolic dot product accumulate instruction (Depth 8, Repeat Count 8)
    dpas.8.8 (M1, 8) C_accum, C_accum, B_tiles, A_tiles

    // Non-blocking barrier sync across sub-slice EU threads
    sync.bar null
    ret
```

---

# 4. `$GpuBootstrapFSM` (`$stmac`)

```vetra
$struct: $state_gpu_seed_init { $var: target_gpu_vendor: string; $var: vram_arena_size: uint64; }
$struct: $state_gpu_ptx_lowered { $var: ptx_instructions: uint64; $var: tma_enabled: bool; }
$struct: $state_gpu_cdna_lowered { $var: mfma_tiles_allocated: uint32; $var: lds_offset: uint32; }
$struct: $state_gpu_xe_lowered { $var: dpas_pipeline_ready: bool; $var: slm_bytes: uint32; }
$struct: $state_gpu_stage2_active { $var: kernel_launch_ready: bool; $var: streams_active: uint32; }
$struct: $state_gpu_boot_failure { $var: err_code: string; $var: device_id: uint32; }

$stmac: $GpuBootstrapFSM {
    $states: [
        $state_gpu_seed_init, $state_gpu_ptx_lowered, $state_gpu_cdna_lowered,
        $state_gpu_xe_lowered, $state_gpu_stage2_active, $state_gpu_boot_failure
    ];
    $initial: $state_gpu_seed_init;
    $transitions: [
        $state_gpu_seed_init -> $state_gpu_ptx_lowered,
        $state_gpu_seed_init -> $state_gpu_cdna_lowered,
        $state_gpu_seed_init -> $state_gpu_xe_lowered,
        $state_gpu_ptx_lowered -> $state_gpu_stage2_active,
        $state_gpu_cdna_lowered -> $state_gpu_stage2_active,
        $state_gpu_xe_lowered -> $state_gpu_stage2_active,
        $state_gpu_seed_init -> $state_gpu_boot_failure,
        $state_gpu_ptx_lowered -> $state_gpu_boot_failure,
        $state_gpu_cdna_lowered -> $state_gpu_boot_failure
    ];
}
```

---

# 5. REFERENCE SUPPLEMENT: GPU KERNEL ABI CONTRACTS, SHARED MEMORY BANKING, EDGE CASES & VERIFICATION

## 1. Cross-Vendor GPU Target Contract

| Target | ISA / IR | Matrix Unit | Shared Memory | Barrier / Fence |
| :--- | :--- | :--- | :--- | :--- |
| NVIDIA (`sm_80`–`sm_100`) | PTX 8.x / SASS | `mma.sync` / `wgmma` | `.shared` (32 banks, 4B stride) | `bar.warp.sync` / `bar.sync 0` / `membar.gl` |
| AMD CDNA (`gfx90a`/`gfx942`) | AMDGPU LLVM IR / GCN | `v_mfma_f32_*` | LDS (`ds_write_b64`) | `s_waitcnt vmcnt(0)` / `lgkmcnt(0)` / `s_barrier` |
| Intel Xe (`Xe-HPC`/`Xe2`) | SPIR-V / Xe ISA | `dpas.8.8` (XMX) | SLM (`send.slm`) | `sync.bar null` |

## 2. Edge Cases & Failure Modes

1. **Shared-memory bank conflicts**: Padding 2D tiles by `+4` bytes (`[32][32 + 4]`) eliminates 32-way bank conflicts on `.shared`/LDS loads.
2. **Warp / wavefront divergence**: Predicated `$pico_routine` lanes MUST NOT execute `bar.sync` inside divergent branches (deadlocks GPU SIMT scheduler); compiler enforces uniform barrier reachability.
3. **Register spilling to local VRAM**: Exceeding 255 VGPRs/registers per thread triggers severe occupancy drop; compiler warns and tiles `$l1_shared` accordingly.
4. **Driver JIT / TDR timeout**: Kernels exceeding OS TDR (`2 s` default on desktop) trip `gpu_tdr_trip` and fall back cleanly to CPU AVX-512/AMX via `AsyncTensorCoreLifecycleFSM`.

## 3. Pure-Vetra GPU Target Dispatch Example

```vetra
$fn:"select_gpu_backend"(uint32 vendor_id) -> Result[str, str] {
    if (vendor_id == 0x10DE) { $ret Ok("nvptx64"); }
    if (vendor_id == 0x1002) { $ret Ok("amdgcn_cdna"); }
    if (vendor_id == 0x8086) { $ret Ok("spirv64_xe"); }
    $ret Err("unsupported_gpu_vendor");
}
```

## 4. Performance, Platform & Test Guidance

- **Performance notes**: Overlap TMA/LDS async copies with `mma`/`mfma`/`dpas` compute; target `>= 50%` SM/CU occupancy and zero bank conflicts.
- **Test & verification**: Validate PTX with `ptxas --warn-on-spills`, AMDGPU via `hsa_code_object_deserialize`, and SPIR-V via `spirv-val`, plus numerical parity against CPU reference `$test`s.

## 4.1 Hyper-Async vs. Minimal GPU Synchronous Gates

Only required, necessary, and important Vetra-internal and GPU backend-necessary primitives execute synchronously; everything else executes asynchronously via streams, hardware DMA, and completion `$intr` interrupts:

| Execution Mode | GPU (PTX / CDNA / Xe) Operations |
| :--- | :--- |
| **Minimal Synchronous Gates (Internal & Backend-Necessary Only)** | Host-side kernel launch descriptor & capability validation, Ring-0 `__pipeline__` command-ring slot commit, and intra-kernel SIMT synchronization fences (`bar.sync 0`/`membar.gl`, `s_waitcnt`/`s_barrier`, `sync.bar`) |
| **Asynchronous Execution (`$intr`/`$intr_cycle` & `$async`)** | Non-blocking kernel stream dispatch, Hopper TMA (`cp.async.bulk.tensor`), CDNA async LDS (`ds_write_b64`), Xe SLM streaming, tensor/WUBE compute, and GPU-to-host completion `$intr` callbacks |

## 5. Cross-Links
[`vetra-asm-self-hosting-bootstrap.md`](vetra-asm-self-hosting-bootstrap.md) · [`../engines/tensor-engine.md`](../engines/tensor-engine.md) · [`../engines/compilation-engine.md`](../engines/compilation-engine.md)


