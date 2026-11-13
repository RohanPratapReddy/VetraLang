# VETRA BOOTSTRAP ARCHITECTURE: ARM64 / AArch64 RISC SPECIFICATION

- **NOTE**: This specification defines the complete, concrete **ARM64 / AArch64 RISC assembly architecture** for bootstrapping Vetra from raw machine code (`stage0_aarch64.s`) to self-hosting (`stage1_vetrac` $\to$ `stage2_vetrac`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard ([`../conventions/dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md)). The `__pipeline__` symbol is privileged strictly to internal Ring-0 supervisor execution.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*` (`E4001`).
- **NOTE**: Related specifications:
  - Master Bootstrap Spec: [`vetra-asm-self-hosting-bootstrap.md`](vetra-asm-self-hosting-bootstrap.md)
  - x86-64 Architecture: [`vetra-bootstrap-arch-x86-64.md`](vetra-bootstrap-arch-x86-64.md)
  - GPU Architecture: [`vetra-bootstrap-arch-gpu-ptx-cdna-xe.md`](vetra-bootstrap-arch-gpu-ptx-cdna-xe.md)
  - TPU & SoC Architecture: [`vetra-bootstrap-arch-tpu-soc.md`](vetra-bootstrap-arch-tpu-soc.md)

---

# 1. ARM64 REGISTER MAPPING & AAPCS64 CALLING CONVENTION

The Stage-0 ARM64 Host Compiler adheres strictly to the **ARM 64-bit Architecture Procedure Call Standard (AAPCS64)** on both Linux (`aarch64-linux-gnu`) and macOS (`aarch64-apple-darwin`).

## 1.1 Register Role Assignment Table
| Register | AAPCS64 Standard Role | Vetra-0 Bootstrap Allocation |
| :--- | :--- | :--- |
| `X0`–`X7` | Arguments / Return Values (`X0` primary ret, `X1` sec ret) | Primary scratch / function arguments / syscall params |
| `X8` | Indirect Result Location / Syscall Number (`NR` on Linux) | Linux syscall identifier register (`W8`/`X8`) |
| `X9`–`X15` | Caller-saved Temporary Registers | General expression evaluation & temporary math scratch |
| `X16`–`X17` | Intra-Procedure-call scratch (`IP0`, `IP1`) | Long branch veneers & relocation jump pads |
| `X18` | Platform Register (Reserved on Darwin/Windows) | Untouched (Reserved for OS thread-local pointer) |
| `X19` | Callee-saved Register | Source code cursor pointer (`src_ptr`) |
| `X20` | Callee-saved Register | Codegen output write pointer (`code_ptr`) |
| `X21` | Callee-saved Register | Symbol & struct registry base pointer (`sym_base`) |
| `X22` | Callee-saved Register | Relocation fixup table pointer (`reloc_base`) |
| `X23`–`X28` | Callee-saved Registers | General compiler state & loop nesting counters |
| `X29` (`FP`) | Frame Pointer | Call stack frame pointer (`[X29, #-offset]`) |
| `X30` (`LR`) | Link Register | Function return address storage |
| `SP` | Stack Pointer | Hardware call stack pointer (16-byte alignment mandatory) |
| `V0`–`V31` | SIMD / Floating-Point Registers (128-bit NEON) | Vector math, float conversions, tensor operations |

---

# 2. CORE BOOTSTRAP ASSEMBLY PRIMITIVES

## 2.1 Syscall Wrappers (Linux ELF64 vs. Darwin Mach-O)

```gas
// =============================================================================
// Vetra Stage-0 AArch64 Syscall Dispatcher (stage0_aarch64.s)
// =============================================================================
.global _start
.text
.align 4

_start:
    // Align frame and initialize base registers
    mov x29, #0                     // Clear frame pointer
    mov x30, #0                     // Clear link register
    ldr x0, [sp]                    // argc
    add x1, sp, #8                  // argv
    bl vetra_stage0_entry

    // Linux exit: sys_exit = 93 (0x5D)
    mov x8, #93
    svc #0

// -----------------------------------------------------------------------------
// sys_mmap Bump-Arena Allocator (16 MiB contiguous virtual region)
// -----------------------------------------------------------------------------
vetra_alloc_arenas_aarch64:
    // Linux mmap: x0=addr, x1=len, x2=prot, x3=flags, x4=fd, x5=offset
    mov x0, #0                      // addr = NULL
    mov x1, #0x1000000              // len = 16 MiB
    mov x2, #7                      // prot = PROT_READ | PROT_WRITE | PROT_EXEC
    mov x3, #0x22                   // flags = MAP_PRIVATE | MAP_ANONYMOUS
    mov x4, #-1                     // fd = -1
    mov x5, #0                      // offset = 0
    mov x8, #222                    // sys_mmap nr = 222 (Linux AArch64)
    svc #0
    mov x20, x0                     // X20 = codegen output write pointer
    ret
```

## 2.2 Fixed 32-bit Machine Code Instruction Emitters

Every ARM64 instruction is exactly 4 bytes (little-endian 32-bit word). Stage-0 emits machine instructions with zero variable-length decoding stalls:

```gas
// -----------------------------------------------------------------------------
// AArch64 32-bit Instruction Emitter Primitives
// Input: W0 = 32-bit encoded instruction, X20 = codegen write pointer
// -----------------------------------------------------------------------------
emit_insn32:
    str w0, [x20], #4               // Store 32-bit word and post-index X20 by +4
    ret

// Emit Function Prologue: stp x29, x30, [sp, #-16]!; mov x29, sp; sub sp, sp, #frame
emit_fn_prologue_aarch64:
    // 0xA9BF7BFD = stp x29, x30, [sp, #-16]!
    movz w0, #0x7BFD
    movk w0, #0xA9BF, lsl #16
    str w0, [x20], #4

    // 0x910003FD = mov x29, sp (add x29, sp, #0)
    movz w0, #0x03FD
    movk w0, #0x9100, lsl #16
    str w0, [x20], #4

    // sub sp, sp, #imm12 (encoded with frame size in W1)
    and w1, w1, #0xFFF
    lsl w1, w1, #10
    movz w0, #0x03FF
    movk w0, #0xD100, lsl #16
    orr w0, w0, w1
    str w0, [x20], #4
    ret

// Emit Function Epilogue: mov sp, x29; ldp x29, x30, [sp], #16; ret
emit_fn_epilogue_aarch64:
    // 0x910003BF = mov sp, x29
    movz w0, #0x03BF
    movk w0, #0x9100, lsl #16
    str w0, [x20], #4

    // 0xA8C17BFD = ldp x29, x30, [sp], #16
    movz w0, #0x7BFD
    movk w0, #0xA8C1, lsl #16
    str w0, [x20], #4

    // 0xD65F03C0 = ret
    movz w0, #0x03C0
    movk w0, #0xD65F, lsl #16
    str w0, [x20], #4
    ret
```

---

# 3. RING-0 `__pipeline__` ATOMIC DISPATCH (STAGE 2+)

In Stage 2+, ARM64 lowers the privileged Ring-0 supervisory waitlist queue using load-acquire (`ldaxp`) and store-release (`stlxp`) exclusives:

```gas
// -----------------------------------------------------------------------------
// Ring-0 __pipeline__ PB-FCFE Enqueue Primitive (AArch64)
// Inputs:
//   X0 = Pointer to Ring0SupervisoryPipeline
//   X1 = Pointer to PipelineInstructionRecord (64-byte payload)
// -----------------------------------------------------------------------------
ring0_pipeline_enqueue_aarch64:
    mov x2, x0                      // X2 = descriptor base
.retry_ldaxp:
    ldaxp x4, x5, [x2]              // X4 = head_idx, X5 = generation_counter
    add x6, x4, #1                  // X6 = next head
    add x7, x5, #1                  // X7 = next generation
    stlxp w8, x6, x7, [x2]          // Attempt store-release exclusive
    cbnz w8, .retry_ldaxp           // Retry if exclusive reservation lost

    // Slot acquired: compute ring buffer offset
    ldr x9, [x2, #16]              // Base of ring buffer
    and x10, x4, #0x000FFFFF        // Mask 1M entries
    lsl x10, x10, #6                // 64 bytes per record
    add x9, x9, x10

    // Fast 64-byte NEON copy into queue slot
    ldp q0, q1, [x1]
    ldp q2, q3, [x1, #32]
    stp q0, q1, [x9]
    stp q2, q3, [x9, #32]
    ret
```

---

# 4. SVE2 & ARM SME MATRIX ACCELERATION

Stage-2+ self-hosted tensor and vector execution utilizes ARM Scalable Vector Extension 2 (SVE2) and Scalable Matrix Extension (SME):

```gas
// -----------------------------------------------------------------------------
// SME Outer-Product Fused Matrix Accumulator Kernel (BF16 to FP32)
// Computes ZA0.S += Z0.H outer-product Z1.H (Systolic Tile Accumulate)
// -----------------------------------------------------------------------------
tile_matmul_sme_bf16:
    // Enable SME Streaming Mode (SSVE)
    smstart sm
    // Set predicate register P0 to all-true for 16-bit halfwords
    ptrue p0.h
    // Load vector slices into Z0 and Z1
    ld1h z0.h, p0/z, [x0]
    ld1h z1.h, p0/z, [x1]
    // SME outer-product accumulate into matrix tile ZA0
    bfmopa za0.s, p0/m, p0/m, z0.h, z1.h
    // Store matrix tile slice back to memory
    st1w {za0h.s[0]}, p0, [x2]
    // Exit SME Streaming Mode
    smstop sm
    ret
```

---

# 5. `$Aarch64BootstrapFSM` (`$stmac`)

```vetra
$struct: $state_arm_seed_init { $var: base_asm_assembled: bool; $var: mmap_arena_size: uint64; }
$struct: $state_arm_stage1_lex { $var: tokens_scanned: uint64; $var: reloc_slots: uint32; }
$struct: $state_arm_vir_codegen { $var: bytes_emitted: uint64; $var: sve2_enabled: bool; }
$struct: $state_arm_ring0_ready { $var: ldaxp_stlxp_verified: bool; $var: sme_configured: bool; }
$struct: $state_arm_stage2_active { $var: stage2_sha256: string; $var: async_enabled: bool; }
$struct: $state_arm_boot_failure { $var: err_code: string; $var: svc_nr: uint32; }

$stmac: $Aarch64BootstrapFSM {
    $states: [
        $state_arm_seed_init, $state_arm_stage1_lex, $state_arm_vir_codegen,
        $state_arm_ring0_ready, $state_arm_stage2_active, $state_arm_boot_failure
    ];
    $initial: $state_arm_seed_init;
    $transitions: [
        $state_arm_seed_init -> $state_arm_stage1_lex,
        $state_arm_stage1_lex -> $state_arm_vir_codegen,
        $state_arm_vir_codegen -> $state_arm_ring0_ready,
        $state_arm_ring0_ready -> $state_arm_stage2_active,
        $state_arm_seed_init -> $state_arm_boot_failure,
        $state_arm_stage1_lex -> $state_arm_boot_failure,
        $state_arm_vir_codegen -> $state_arm_boot_failure
    ];
}
```

---

# 6. REFERENCE SUPPLEMENT: AAPCS64 ABI CONTRACTS, MEMORY ORDERING, EDGE CASES & VERIFICATION

## 1. AAPCS64 Register, Alignment & Memory-Ordering Contract

| Property | Specification |
| :--- | :--- |
| Calling convention | `X0..X7` integer/pointer args, `V0..V7` float/vector args, `X8` indirect struct return, `X19..X28` callee-saved, `X29` FP, `X30` LR |
| Stack alignment | `SP` MUST remain 16-byte aligned at all `BL`/`BLR` and load/store boundaries (`E_ABI_MISALIGN`) |
| Memory ordering | Weakly ordered: Ring-0 `__pipeline__` uses `LDAXP`/`STLXP` load-acquire/store-release; explicit `DMB ISH` / `DMB ISHLD` / `DMB ISHST` + `ISB` |
| Feature probing | Runtime `MIDR_EL1` / `ID_AA64ISAR0_EL1` / `ID_AA64PFR0_EL1` (or `getauxval(AT_HWCAP2)`) gates NEON, SVE2, and SME `SMSTART SM` |
| Binary formats | ELF64 (`aarch64-unknown-linux-gnu`), Mach-O (`aarch64-apple-darwin`, `X18` platform-reserved) |

## 2. Edge Cases & Failure Modes

1. **`X18` reservation on Apple Silicon**: `vetrac` MUST never allocate `X18` on `aarch64-apple-darwin` or Windows-on-ARM64; violating this corrupts TLS/kernel state.
2. **SME `SMSTART SM` register clobbering**: Entering Streaming SVE mode zeros `Z0..Z31`, `P0..P15`, and `ZA`; caller-saved vector state MUST be spilled before `smstart sm`.
3. **Cache-line `LDAXP`/`STLXP` livelock**: Contended `__pipeline__` enqueues cap retry loops with `YIELD` backoff before escalating to `$state_arm_boot_failure`.
4. **Missing SVE2/SME silicon**: Stage-2 probes `HWCAP2_SVE2`/`HWCAP2_SME` and falls back to 128-bit NEON (`ASIMD`) transparently.

## 3. Pure-Vetra Target Feature Gate Example

```vetra
$fn:"select_arm64_matmul_isa"(uint64 hwcap2) -> str {
    if ((hwcap2 & 0x0080_0000) != 0) {
        $ret "sme_bfmopa";
    }
    if ((hwcap2 & 0x0000_0002) != 0) {
        $ret "sve2";
    }
    $ret "neon_asimd";
}
```

## 4. Performance, Platform & Test Guidance

- **Performance notes**: Align Ring-0 `__pipeline__` slots to 64 bytes (`stp q0..q3`) and use `DC ZVA` for zero-initializing large `$vmem` slabs.
- **Test & verification**: Verify Stage-0 `stage0_aarch64.s` -> Stage-1 -> Stage-2 == Stage-3 SHA-256 bit-identity on both Linux (`aarch64-linux-gnu`) and macOS (`aarch64-apple-darwin`), and test SME/SVE2 under QEMU user-mode (`qemu-aarch64 -cpu max`).

## 4.1 Hyper-Async vs. Minimal AArch64 Synchronous Gates

Only required, necessary, and important Vetra-internal and AArch64 backend-necessary primitives execute synchronously; everything else executes asynchronously via `$intr`, `$intr_cycle`, `$async`, and `$handle[T]`:

| Execution Mode | AArch64 Operations |
| :--- | :--- |
| **Minimal Synchronous Gates (Internal & Backend-Necessary Only)** | `SVC #0x2A` / `EL1` trap entry & top-half ISR ack (`<50ns`), `LDAXP`/`STLXP` Ring-0 `__pipeline__` slot commit, `DSB SY` / `DMB ISH` / `ISB` memory & MMIO barriers, `TLBI` shootdown commit, and catastrophic `$boot_hot_ckpt_zone` (`E8314`) flush |
| **Asynchronous Execution (`$intr`/`$intr_cycle` & `$async`)** | Bottom-half `$intr` deferral, PB-FCFE worker scheduling, SVE2/SME batch dispatch, `$vmem` DMA tier migrations, `$spec_predict` pre-arming, and all userland/stdlib I/O |

## 5. Cross-Links
[`vetra-asm-self-hosting-bootstrap.md`](vetra-asm-self-hosting-bootstrap.md) · [`vetra-bootstrap-arch-x86-64.md`](vetra-bootstrap-arch-x86-64.md) · [`../engines/compilation-engine.md`](../engines/compilation-engine.md)


