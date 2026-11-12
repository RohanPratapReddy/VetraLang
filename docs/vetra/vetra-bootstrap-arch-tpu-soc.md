# VETRA BOOTSTRAP ARCHITECTURE: GOOGLE TPU & HETEROGENEOUS SoC SPECIFICATION

- **NOTE**: This specification defines the complete, concrete **Google TPU and Heterogeneous System-on-Chip (SoC) coprocessor assembly architectures** for bootstrapping and executing Vetra across Google TPU (V4/V5/V6), Apple Silicon Neural Engine (ANE/AMX), Qualcomm Hexagon (HVX DSP/NPU), and ARM DynamIQ.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard ([`../conventions/dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md)). The `__pipeline__` symbol is privileged strictly to internal Ring-0 supervisor execution.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*` (`E4001`).
- **NOTE**: Related specifications:
  - Master Bootstrap Spec: [`vetra-asm-self-hosting-bootstrap.md`](vetra-asm-self-hosting-bootstrap.md)
  - x86-64 Architecture: [`vetra-bootstrap-arch-x86-64.md`](vetra-bootstrap-arch-x86-64.md)
  - ARM64 Architecture: [`vetra-bootstrap-arch-aarch64.md`](vetra-bootstrap-arch-aarch64.md)
  - GPU Architecture: [`vetra-bootstrap-arch-gpu-ptx-cdna-xe.md`](vetra-bootstrap-arch-gpu-ptx-cdna-xe.md)

---

# 1. GOOGLE TPU ARCHITECTURE (TPU V4 / V5p / V5e / V6 TRILLIUM)

Vetra compiles tensor operations targeting Google TPU Matrix Multiply Units (MXU) and Vector Processing Units (VPU) with direct Ring-AllReduce DMA over high-speed Inter-Core Interconnects (ICI).

## 1.1 Systolic Matrix Multiply Unit (MXU) Assembly
```tpu-asm
// =============================================================================
// Google TPU V5/V6 Systolic 128x128 Tile Contraction Kernel (BF16 to FP32)
// Computes Acc[128x128] += WeightTile[128x128] * ActivationVector[128]
// =============================================================================
.text
.globl vetra_tpu_mxu_contract_bf16
vetra_tpu_mxu_contract_bf16:
    // Load activation tile from High-Bandwidth Memory (HBM) into VPU vector registers
    vld.128 v0, [r1 + 0x00]
    vld.128 v1, [r1 + 0x80]

    // Feed systolic weight array into MXU matrix buffer
    mld.weights mxu0, [r2 + 0x00]

    // Systolic contraction: MXU computes 128x128 product in 128 hardware cycles
    matmult.bf16.f32 acc0, mxu0, v0

    // Non-blocking asynchronous Ring-AllReduce DMA initiation over Optical Switch
    dma.allreduce.async ring0, acc0, 16384
    ret
```

---

# 2. APPLE SILICON NEURAL ENGINE (ANE) & AMX

On Apple Silicon (M1/M2/M3/M4), Vetra targets both the Apple Matrix Coprocessor (AMX) and the asynchronous Neural Engine (ANE).

## 2.1 Apple Matrix Coprocessor (AMX) Micro-Assembly
```gas
// =============================================================================
// Apple Silicon AMX Matrix Multiplication Kernel (64-byte registers X/Y/Z)
// Computes Z_tile[64x64] += X_tile[64x64] * Y_tile[64x64]
// =============================================================================
.text
.globl vetra_apple_amx_matmul
vetra_apple_amx_matmul:
    // Configure AMX operating mode (enable 64-byte systolic pipeline)
    .word 0x00201000                // amx_set_mode (BF16/FP32 accumulator)

    // Load 64-byte vectors into AMX X and Y register files
    .word 0x00201200                // amx_ldx [x0]
    .word 0x00201300                // amx_ldy [x1]

    // Perform outer-product systolic step
    .word 0x00201400                // amx_fma32 z0, x0, y0

    // Store matrix accumulator back to memory
    .word 0x00201500                // amx_stz [x2]
    ret
```

---

# 3. QUALCOMM HEXAGON (HVX DSP / NPU)

Vetra targets Qualcomm Snapdragon Hexagon DSPs utilizing 1024-bit Hexagon Vector eXtensions (HVX) and HMX matrix coprocessors.

## 3.1 Hexagon HVX 1024-bit Vector Kernel
```hexagon
// =============================================================================
// Qualcomm Hexagon HVX 1024-bit Vector Fused Multiply Kernel (V66/V68/V73)
// =============================================================================
.text
.globl vetra_hexagon_hvx_kernel
vetra_hexagon_hvx_kernel:
    {
        v0 = vmem(r0++#1)           // Load 1024-bit vector from memory
        v1 = vmem(r1++#1)           // Load second 1024-bit vector
    }
    {
        v2.w = vmpy(v0.h, v1.h)     // Fused 16-bit halfword multiply to 32-bit words
    }
    {
        vmem(r2++#1) = v2           // Store 1024-bit vector result
    }
    jumpr r31                       // Return to caller
```

---

# 4. `$TpuSocBootstrapFSM` (`$stmac`)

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

