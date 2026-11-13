# VETRA BOOTSTRAP ARCHITECTURE: x86-64 CISC SPECIFICATION

- **NOTE**: This specification defines the complete, concrete **x86-64 CISC assembly architecture** for bootstrapping Vetra from raw machine code (`stage0_x86_64.asm`) to self-hosting (`stage1_vetrac` $\to$ `stage2_vetrac`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard ([`../conventions/dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md)). The `__pipeline__` symbol is privileged strictly to internal Ring-0 supervisor execution.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*` (`E4001`).
- **NOTE**: Related specifications:
  - Master Bootstrap Spec: [`vetra-asm-self-hosting-bootstrap.md`](vetra-asm-self-hosting-bootstrap.md)
  - ARM64 Architecture: [`vetra-bootstrap-arch-aarch64.md`](vetra-bootstrap-arch-aarch64.md)
  - GPU Architecture: [`vetra-bootstrap-arch-gpu-ptx-cdna-xe.md`](vetra-bootstrap-arch-gpu-ptx-cdna-xe.md)
  - TPU & SoC Architecture: [`vetra-bootstrap-arch-tpu-soc.md`](vetra-bootstrap-arch-tpu-soc.md)

---

# 1. x86-64 REGISTER MAPPING & DUAL-ABI CONVENTIONS

The Stage-0 Assembly Host Compiler supports both **System V AMD64 ABI** (Linux, BSD, macOS) and **Microsoft x64 ABI** (Windows) within a single unified codebase via compile-time condition `%ifdef WIN64`.

## 1.1 Register Role Assignment Table
| Register | System V AMD64 Role | Microsoft x64 Role | Vetra-0 Bootstrap Allocation |
| :--- | :--- | :--- | :--- |
| `RAX` | Return Value / Syscall Number | Return Value | Primary accumulator / token kind / opcode |
| `RBX` | Callee-saved | Callee-saved | Lexer token payload / hash / symbol ID |
| `RCX` | 4th Argument | 1st Argument | Shift count / loop counter / Win64 arg 1 |
| `RDX` | 3rd Argument / High-half mul/div | 2nd Argument | High arithmetic / Win64 arg 2 |
| `RSI` | 2nd Argument | Callee-saved | Source string cursor / SysV arg 2 |
| `RDI` | 1st Argument | Callee-saved | Destination write ptr / SysV arg 1 |
| `RBP` | Frame Pointer | Frame Pointer | Base frame pointer for local stack slots |
| `RSP` | Stack Pointer | Stack Pointer | Hardware call stack pointer (16-byte aligned) |
| `R8`  | 5th Argument | 3rd Argument | General scratch / Win64 arg 3 |
| `R9`  | 6th Argument | 4th Argument | General scratch / Win64 arg 4 |
| `R10` | Caller-saved (Syscall scratch) | Caller-saved | Syscall return address save / temporary |
| `R11` | Caller-saved (Flags scratch) | Caller-saved | RFLAGS scratch on `syscall` instruction |
| `R12` | Callee-saved | Callee-saved | Source input buffer base pointer (`src_buf`) |
| `R13` | Callee-saved | Callee-saved | Symbol & struct table base pointer (`sym_tbl`) |
| `R14` | Callee-saved | Callee-saved | Forward relocation patch table (`reloc_tbl`) |
| `R15` | Callee-saved | Callee-saved | Codegen output stream write pointer (`code_buf`) |

---

# 2. CORE BOOTSTRAP ASSEMBLY PRIMITIVES

## 2.1 Syscall Wrappers (Linux vs. Win64)

```nasm
; ==============================================================================
; Vetra Stage-0 x86-64 Syscall Dispatcher
; ==============================================================================
global _start
section .text

%ifdef WIN64
    ; Microsoft x64 ABI: Subsystem Console Entry
    extern ExitProcess, GetStdHandle, WriteFile, ReadFile, VirtualAlloc
    _start:
        sub rsp, 40                 ; 32-byte shadow space + 8-byte align
        call vetra_stage0_entry
        xor ecx, ecx
        call ExitProcess
%else
    ; System V AMD64 ABI: Linux direct syscall entry
    _start:
        xor ebp, ebp                ; Clear frame pointer (ABI requirement)
        mov rdi, [rsp]              ; argc
        lea rsi, [rsp + 8]          ; argv
        call vetra_stage0_entry
        mov edi, eax                ; exit code
        mov eax, 60                 ; sys_exit
        syscall
%endif

; ------------------------------------------------------------------------------
; sys_mmap / VirtualAlloc Bump-Arena Allocator (4 MiB Source, 8 MiB Codegen)
; ------------------------------------------------------------------------------
vetra_alloc_arenas:
%ifdef WIN64
    ; VirtualAlloc(NULL, 16MiB, MEM_COMMIT|MEM_RESERVE, PAGE_EXECUTE_READWRITE)
    xor rcx, rcx                    ; lpAddress = NULL
    mov rdx, 0x1000000              ; dwSize = 16 MiB
    mov r8d, 0x3000                 ; flAllocationType = MEM_COMMIT | MEM_RESERVE
    mov r9d, 0x40                   ; flProtect = PAGE_EXECUTE_READWRITE
    call VirtualAlloc
    mov r15, rax                    ; r15 = base of allocated bump arena
    ret
%else
    ; mmap(NULL, 16MiB, PROT_READ|PROT_WRITE|PROT_EXEC, MAP_PRIVATE|MAP_ANONYMOUS, -1, 0)
    xor edi, edi                    ; addr = NULL
    mov esi, 0x1000000              ; len = 16 MiB
    mov edx, 7                      ; prot = PROT_READ | PROT_WRITE | PROT_EXEC
    mov r10d, 0x22                  ; flags = MAP_PRIVATE | MAP_ANONYMOUS
    mov r8d, -1                     ; fd = -1
    xor r9d, r9d                    ; offset = 0
    mov eax, 9                      ; sys_mmap
    syscall
    mov r15, rax                    ; r15 = base of allocated bump arena
    ret
%endif
```

## 2.2 Machine Code Instruction Emitters

```nasm
; ------------------------------------------------------------------------------
; Left-to-Right Single-Pass x86-64 Machine-Code Emitter (stage0_x86_64.asm)
; R15 points to codegen memory; advances monotonically.
; ------------------------------------------------------------------------------
emit_byte:
    mov byte [r15], al
    inc r15
    ret

emit_dword:
    mov dword [r15], eax
    add r15, 4
    ret

emit_qword:
    mov qword [r15], rax
    add r15, 8
    ret

; Emit Function Prologue: push rbp; mov rbp, rsp; sub rsp, <frame_size>
emit_fn_prologue:
    ; 55 = push rbp
    mov byte [r15], 0x55
    ; 48 89 E5 = mov rbp, rsp
    mov dword [r15 + 1], 0x00E58948
    add r15, 4
    ; 48 81 EC <imm32> = sub rsp, frame_size
    mov word [r15], 0x8148
    mov byte [r15 + 2], 0xEC
    mov dword [r15 + 3], eax        ; eax = frame_size
    add r15, 7
    ret

; Emit Function Epilogue: mov rsp, rbp; pop rbp; ret
emit_fn_epilogue:
    ; 48 89 EC = mov rsp, rbp
    mov dword [r15], 0x00EC8948
    ; 5D = pop rbp
    mov byte [r15 + 3], 0x5D
    ; C3 = ret
    mov byte [r15 + 4], 0xC3
    add r15, 5
    ret
```

---

# 3. RING-0 `__pipeline__` ATOMIC DISPATCH (STAGE 2+)

In Stage 2+, the full asynchronous engine (`vetra/engines/execution/src/ring0_pipeline.vtra`) lowers the privileged Ring-0 supervisory waitlist using lock-free `cmpxchg16b` primitives on x86-64:

```nasm
; ------------------------------------------------------------------------------
; Ring-0 __pipeline__ PB-FCFE Enqueue Primitive (x86-64)
; Inputs:
;   RDI = Pointer to Ring0SupervisoryPipeline
;   RSI = Pointer to PipelineInstructionRecord (128-bit aligned: RDX:RAX)
; ------------------------------------------------------------------------------
ring0_pipeline_enqueue_x86:
    push rbx
    push r12
    mov r12, rdi                    ; R12 = pipeline descriptor
.retry_cas:
    mov rax, [r12 + 0]              ; Low 64-bit: Head index
    mov rdx, [r12 + 8]              ; High 64-bit: ABA generation counter
    mov rbx, rax
    inc rbx                         ; Next head index
    mov rcx, rdx
    inc rcx                         ; Next ABA counter
    ; Lock-free 128-bit atomic compare-and-swap
    lock cmpxchg16b oword [r12]
    jnz .retry_cas

    ; Slot acquired: write instruction record into pre-allocated ring buffer
    mov r8, [r12 + 16]              ; Ring buffer base
    and rax, 0x000FFFFF             ; Mask capacity (1M entries)
    shl rax, 6                      ; 64 bytes per PipelineInstructionRecord
    lea rdi, [r8 + rax]
    ; Fast 64-byte stream copy
    vmovdqu64 zmm0, [rsi]
    vmovdqu64 [rdi], zmm0
    pop r12
    pop rbx
    ret
```

---

# 4. AVX-512 & INTEL AMX ASYNCHRONOUS COPROCESSOR ACCELERATION

For high-throughput tensor operations (`$tensor`, `$mat`, `$vec`), Stage-2+ emits AVX-512 vector pipelines and Intel AMX systolic tile instructions:

```nasm
; ------------------------------------------------------------------------------
; Fused Matrix-Multiply Tile Kernel using Intel AMX (Advanced Matrix Extensions)
; Computes C[16x64] += A[16x64] * B[64x64] in BF16 precision
; ------------------------------------------------------------------------------
tile_matmul_amx_bf16:
    ; Configure tile sizes: tilecfg pointed by RDI
    ldtilecfg [rdi]
    ; Load tile A into TMM0 from memory [RSI] (stride in RDX)
    tileloadd tmm0, [rsi + rdx]
    ; Load tile B into TMM1 from memory [RCX] (stride in R8)
    tileloadd tmm1, [rcx + r8]
    ; Zero accumulator tile TMM2
    tilezero tmm2
    ; Systolic matrix multiply: TMM2 += TMM0 * TMM1 (BF16 pairs)
    tdpbf16ps tmm2, tmm0, tmm1
    ; Store result tile TMM2 back to memory [R9] (stride in R10)
    tilestored [r9 + r10], tmm2
    ; Release tile configuration
    tilerelease
    ret
```

---

# 5. `$X86BootstrapFSM` (`$stmac`)

```vetra
$struct: $state_x86_seed_init { $var: base_asm_assembled: bool; $var: mmap_arena_size: uint64; }
$struct: $state_x86_stage1_lex { $var: tokens_scanned: uint64; $var: reloc_slots: uint32; }
$struct: $state_x86_vir_codegen { $var: bytes_emitted: uint64; $var: avx512_enabled: bool; }
$struct: $state_x86_ring0_ready { $var: cmpxchg16b_verified: bool; $var: amx_configured: bool; }
$struct: $state_x86_stage2_active { $var: stage2_sha256: string; $var: async_enabled: bool; }
$struct: $state_x86_boot_failure { $var: err_code: string; $var: syscall_nr: uint32; }

$stmac: $X86BootstrapFSM {
    $states: [
        $state_x86_seed_init, $state_x86_stage1_lex, $state_x86_vir_codegen,
        $state_x86_ring0_ready, $state_x86_stage2_active, $state_x86_boot_failure
    ];
    $initial: $state_x86_seed_init;
    $transitions: [
        $state_x86_seed_init -> $state_x86_stage1_lex,
        $state_x86_stage1_lex -> $state_x86_vir_codegen,
        $state_x86_vir_codegen -> $state_x86_ring0_ready,
        $state_x86_ring0_ready -> $state_x86_stage2_active,
        $state_x86_seed_init -> $state_x86_boot_failure,
        $state_x86_stage1_lex -> $state_x86_boot_failure,
        $state_x86_vir_codegen -> $state_x86_boot_failure
    ];
}
```

---

# 6. REFERENCE SUPPLEMENT: x86-64 ABI CONTRACTS, CPUID GATING, EDGE CASES & VERIFICATION

## 1. x86-64 ABI, Alignment & Memory-Ordering Contract

| Property | Specification |
| :--- | :--- |
| System V AMD64 ABI | `RDI`, `RSI`, `RDX`, `RCX`, `R8`, `R9` int args; `XMM0..7` float args; `RAX`/`RDX` return; `RBX, RBP, R12..R15` callee-saved |
| Windows x64 ABI | `RCX`, `RDX`, `R8`, `R9` int args + 32-byte shadow space; `XMM6..15` callee-saved |
| Stack alignment | `RSP` MUST be 16-byte aligned immediately before `CALL` (`RSP % 16 == 8` on callee entry) |
| Atomic / Ring-0 CAS | `LOCK CMPXCHG16B` requires 16-byte aligned descriptor (`RDX:RAX` expected, `RCX:RBX` desired) |
| Feature probing | `CPUID` leaf `0x07` (`AVX-512F`, `AMX-BF16`, `AMX-TILE`) + `XGETBV(0)` OS XSAVE mask check |

## 2. Edge Cases & Failure Modes

1. **Missing `OSXSAVE` for AVX-512 / AMX**: Checking `CPUID` alone without `XGETBV(0)` (`ZMM`/`TILE` XCR0 bits) causes `#UD` on VMs/OSes that disable XSAVE; `vetrac` emits both checks.
2. **AMX `TILERELEASE` omission**: Exiting a function without `tilerelease` leaves `TMM` state dirty, penalizing subsequent `XSAVE` context switches; compiler inserts `tilerelease` on every exit/unwind path.
3. **Unaligned `CMPXCHG16B`**: Passing a non-16-byte aligned pointer triggers `#GP(0)`; Ring-0 `__pipeline__` descriptors enforce `align(64)` at compile time.
4. **AVX-512 frequency throttling**: On older Intel cores, heavy `ZMM` usage may downclock; `--mcpu` tuning selects `YMM` (256-bit) when throughput-per-watt favors AVX2.

## 3. Pure-Vetra CPUID Feature Gate Example

```vetra
$fn:"select_x86_matmul_isa"(bool has_amx_bf16, bool has_avx512, bool has_avx2) -> str {
    if (has_amx_bf16) { $ret "amx_tdpbf16ps"; }
    if (has_avx512)   { $ret "avx512_vnni"; }
    if (has_avx2)     { $ret "avx2_fma"; }
    $ret "sse2_baseline";
}
```

## 4. Performance, Platform & Test Guidance

- **Performance notes**: Use `VMOVDQU64`/`MOVNTDQ` for 64-byte Ring-0 `__pipeline__` transfers; keep hot `__stackpointer__` loops free of `MFENCE` where TSO store-load order suffices.
- **Test & verification**: Verify Stage-0 `stage0_x86_64.asm` -> Stage-1 -> Stage-2 == Stage-3 SHA-256 bit-identity on Linux ELF64 and Windows PE32+, and test AMX/AVX-512 under Intel SDE (`sde64`).

## 4.1 Hyper-Async vs. Minimal x86-64 Synchronous Gates

Only required, necessary, and important Vetra-internal and x86-64 backend-necessary primitives execute synchronously; everything else executes asynchronously via `$intr`, `$intr_cycle`, `$async`, and `$handle[T]`:

| Execution Mode | x86-64 Operations |
| :--- | :--- |
| **Minimal Synchronous Gates (Internal & Backend-Necessary Only)** | Top-half ISR vector ack (`<50ns`), `SYSCALL` / `SYSENTER` trap entry, `LOCK CMPXCHG16B` Ring-0 `__pipeline__` slot commit, `INVLPG` / TLB shootdown commit, `MFENCE` MMIO barrier, `DR0–DR7` breakpoint arm, and catastrophic `$boot_hot_ckpt_zone` (`E8314`) flush |
| **Asynchronous Execution (`$intr`/`$intr_cycle` & `$async`)** | Bottom-half `$intr` deferral, PB-FCFE worker dequeue, AVX-512/AMX batch dispatch, `$vmem` DMA tier migrations, `$spec_predict` tile pre-arming, and all userland/stdlib I/O |

## 5. Cross-Links
[`vetra-asm-self-hosting-bootstrap.md`](vetra-asm-self-hosting-bootstrap.md) · [`vetra-bootstrap-arch-aarch64.md`](vetra-bootstrap-arch-aarch64.md) · [`../engines/compilation-engine.md`](../engines/compilation-engine.md)


