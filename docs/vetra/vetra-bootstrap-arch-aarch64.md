# VETRA BOOTSTRAP ARCHITECTURE: ARM64 / AArch64 RISC SPECIFICATION

- **NOTE**: This specification defines the complete, concrete **ARM64 / AArch64 RISC assembly architecture** for bootstrapping Vetra from raw machine code (`primitive_aarch64.s`) to self-hosting (`stage1_vetrac` $\to$ `stage2_vetrac`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard ([`../conventions/dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md)). The `__pipeline__` symbol is privileged strictly to internal Ring-0 supervisor execution.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*` (`E4001`).
- **NOTE (assembly-rooted, LLVM-free)**: The trust root of the AArch64 bootstrap is the hand-written `primitive_aarch64.s` (about 2,000 instructions) assembled once by any conforming A64 assembler; there is no C, Rust or IR seed anywhere in the chain. External assemblers/disassemblers (GNU `as`/`objdump`, vendor tools) are used **only as differential oracles** in the test plan (Section 8.5): every encoding in this document was cross-checked against an independent assembler, and none of them is a build dependency of `stage1_vetrac`/`stage2_vetrac`.
- **NOTE**: Related specifications:
  - Master Bootstrap Spec: [`vetra-asm-self-hosting-bootstrap.md`](vetra-asm-self-hosting-bootstrap.md)
  - x86-64 Architecture: [`vetra-bootstrap-arch-x86-64.md`](vetra-bootstrap-arch-x86-64.md)
  - GPU Architecture: [`vetra-bootstrap-arch-gpu-ptx-cdna-xe.md`](vetra-bootstrap-arch-gpu-ptx-cdna-xe.md)
  - TPU & SoC Architecture: [`vetra-bootstrap-arch-tpu-soc.md`](vetra-bootstrap-arch-tpu-soc.md)
  - Target list and feature baselines (read-only here): [`targets.md`](targets.md)
- **NOTE (execution classes)**: every operation below is labelled `SYNC-GATE` (one of the minimal Vetra-internal/backend gates: top-half ISR ack, atomic `__pipeline__` slot commit, TLB/page-table commit, capability/ECC trap, constant-time zeroization, strict durability fence) or `ASYNC` (completes via `$intr`/`$intr_cycle`, returns `$handle[T]`). Stage-0 and Stage-1 run strictly synchronously by design (master spec Section 2.4); that is a property of the *seed*, not of the Stage-2+ runtime.

## Table of Contents

1. [ARM64 Register Mapping & AAPCS64 Calling Convention](#1-arm64-register-mapping--aapcs64-calling-convention)
2. [Core Bootstrap Assembly Primitives](#2-core-bootstrap-assembly-primitives)
3. [Ring-0 `__pipeline__` Atomic Dispatch](#3-ring-0-__pipeline__-atomic-dispatch-stage-2)
4. [NEON, Crypto Extensions, SVE2 & SME Acceleration](#4-neon-crypto-extensions-sve2--sme-acceleration)
5. [Binary Formats, Unwinding & Code Coherency](#5-binary-formats-unwinding--code-coherency)
6. [`$Aarch64BootstrapFSM`](#6-aarch64bootstrapfsm-stmac)
7. [`$vmem` Tier Mapping on AArch64](#7-vmem-tier-mapping-on-aarch64)
8. [Reference Supplement: ABI Contracts, Edge Cases, Verification & Parity](#8-reference-supplement-aapcs64-abi-contracts-memory-ordering-edge-cases-verification--parity)

---

# 1. ARM64 REGISTER MAPPING & AAPCS64 CALLING CONVENTION

The Stage-0 ARM64 Host Compiler adheres strictly to the **ARM 64-bit Architecture Procedure Call Standard (AAPCS64)** on Linux (`aarch64-linux-gnu`) and, with the documented Apple deltas, on macOS (`aarch64-apple-darwin`). Windows-on-ARM64 (`aarch64-pc-windows-msvc`) is a Stage-2+ cross target only (Section 1.3); it has no Stage-0.

## 1.1 Register Role Assignment Table
| Register | AAPCS64 Standard Role | Vetra-0 Bootstrap Allocation |
| :--- | :--- | :--- |
| `X0`–`X7` | Arguments / Return Values (`X0` primary ret, `X1` sec ret) | Primary scratch / function arguments / syscall params |
| `X8` | Indirect Result Location / Syscall Number (`NR` on Linux) | Linux syscall identifier register (`W8`/`X8`) |
| `X9`–`X15` | Caller-saved Temporary Registers | General expression evaluation & temporary math scratch |
| `X16`–`X17` | Intra-Procedure-call scratch (`IP0`, `IP1`) | Long branch veneers & relocation jump pads; `X16` = Darwin syscall number |
| `X18` | Platform Register (Reserved on Darwin/Windows; free scratch on Linux) | Untouched on every host (Reserved for OS thread-local pointer / shadow-call-stack pointer) |
| `X19` | Callee-saved Register | Source code cursor pointer (`src_ptr`) |
| `X20` | Callee-saved Register | Codegen output write pointer (`code_ptr`) |
| `X21` | Callee-saved Register | Symbol & struct registry base pointer (`sym_base`) |
| `X22` | Callee-saved Register | Relocation fixup table pointer (`reloc_base`) |
| `X23`–`X28` | Callee-saved Registers | General compiler state & loop nesting counters |
| `X29` (`FP`) | Frame Pointer | Call stack frame pointer (`[X29, #-offset]`); always a valid frame-record chain |
| `X30` (`LR`) | Link Register | Function return address storage |
| `SP` | Stack Pointer | Hardware call stack pointer (16-byte alignment mandatory) |
| `XZR`/`WZR` | Zero register (encoding 31 in data-processing operands) | Constant zero (`mov x0, xzr`, `cmp x1, #0` canonicalisation); **encoding 31 means `SP` in address/ADD-immediate Rn/Rd fields** — the emitters in Section 2.3 distinguish the two |
| `V0`–`V31` | SIMD / Floating-Point Registers (128-bit NEON); `D8`–`D15` (low 64 bits of `V8`–`V15`) callee-saved | Vector math, float conversions, tensor operations |
| `Z0`–`Z31`, `P0`–`P15`, `FFR` | SVE/SVE2 registers (overlay `V0`–`V31`, length `VL` = 128..2048 bits, multiple of 128) | Stage-2+ only; `Z8`–`Z15` upper bits and all `P` are caller-saved |
| `ZA` | SME matrix array (`SVL x SVL` bytes), tiles `ZA0.B`, `ZA0-1.H`, `ZA0-3.S`, `ZA0-7.D`, `ZA0-15.Q` | Stage-2+ tensor tile accumulator; **no register** in the AAPCS64 sense, lazily saved (Section 4.6) |
| `NZCV`, `FPCR`, `FPSR`, `TPIDR_EL0`, `TPIDR2_EL0` | Condition flags; FP control/status; user thread pointer; SME lazy-save pointer | `TPIDR_EL0` = `$routine` thread-local base in Stage-2+; `TPIDR2_EL0` reserved for ZA lazy-save |

## 1.2 AAPCS64 Calling-Contract Details (as implemented by `vetrac` for every Vetra-to-Vetra and Vetra-to-C call)

Vetra functions use the **platform AAPCS64 unchanged** (no private convention) so that `$extern` FFI, the profiler, unwinders and debuggers need no Vetra-specific knowledge. The rules `vetrac` implements (Arm IHI 0055 "Procedure Call Standard for the Arm 64-bit Architecture", Stage C):

| Rule | Behaviour |
| :--- | :--- |
| Integer/pointer arguments | `X0`–`X7` in order (NGRN); a 16-byte-aligned `__int128`/`u128` argument takes an even-aligned register pair `(X2,X3)`, skipping `X1` if needed |
| FP/vector arguments | `V0`–`V7` (NSRN): `s`/`d`/`q` views for `f32`/`f64`/`f128`/NEON 128-bit vectors; 64-bit vectors in `Dn` |
| Homogeneous Floating-point Aggregate (HFA) | struct/array of 1..4 identical `f32`/`f64`/`f16` members passes in consecutive `V` registers; if fewer than needed remain, the whole HFA goes on the stack and NSRN is exhausted (`$struct: Vec3 { f32 x; f32 y; f32 z; }` → `S0,S1,S2`) |
| Homogeneous Short-Vector Aggregate (HVA) | same rule for up to four identical NEON vector members |
| Composite ≤ 16 bytes (non-HFA) | copied into 1–2 consecutive `X` registers (8-byte chunks, 16-byte-aligned types start at an even register) |
| Composite > 16 bytes | **caller makes a copy, passes a pointer** in the next `X` register (or on the stack) |
| Indirect result | for an over-16-byte composite return, the caller passes the result address in **`X8`** (not `X0`); callee returns it in `X0` is *not* guaranteed — callee must not rely on it |
| Return values | `X0`/`X1` integers (`u128` in the pair), `V0`..`V3` for HFA/HVA, `V0` for `f32`/`f64` (`S0`/`D0`) |
| Stack arguments | each stacked argument occupies a multiple of 8 bytes, 8-byte aligned (16-byte for 16-byte-aligned types); **Apple deviates** — see Section 1.3 |
| Callee-saved | `X19`–`X29` (and `X30` by prologue), `D8`–`D15` (**only the low 64 bits**); everything else, including `Z8`–`Z15` bits above 64, `P0`–`P15`, `FFR`, `NZCV`, is caller-saved |
| Stack pointer | `SP` is 16-byte aligned at every public interface and whenever it is used as a base register (hardware checks `SCTLR_EL1.SA0`); **no guaranteed red zone**: signal frames may overwrite memory below `SP` (Linux AArch64 does not honour a red zone in user mode) |
| Frame chain | `X29` points at a 16-byte frame record `{prev X29, saved X30}`; Vetra keeps it valid in every function (including `$nano_routine` bodies) so the sampling profiler and `vetra debug --ttd` can walk stacks without DWARF |
| Variadic functions | Linux: named args per the rules above, then variadic args also in `X0..X7`/`V0..V7` with a register save area (`va_list` is a 32-byte struct `{stack, gr_top, vr_top, gr_offs, vr_offs}`); **Darwin: all variadic arguments go on the stack** |
| Tail calls | `b`/`br` after restoring callee-saved registers and `SP`; allowed only when the callee's stack-argument area is no larger than the caller's (otherwise rejected, then lowered as a normal call) |
| Unwinding | `.eh_frame` CFI (Section 5.4); `X30` return state may be PAC-signed (Section 1.4) |

## 1.3 Platform Deltas (Stage-0 and Stage-2+ targets)

| Property | Linux (`aarch64-unknown-linux-gnu`) | macOS (`aarch64-apple-darwin`) | Windows ARM64 (`aarch64-pc-windows-msvc`, Stage-2+ cross only) |
| :--- | :--- | :--- | :--- |
| Syscall instruction / number reg | `svc #0`, number in `X8`, args `X0`–`X5` | `svc #0x80`, number in `X16`; BSD class `0x2000000` is **not** or-ed on arm64 | no stable syscall ABI; `ntdll.dll`/`kernel32.dll` imports only |
| Error return | `X0 = -errno` (`-4095..-1`) | carry flag set, `X0 = errno` | `NTSTATUS`/`GetLastError` |
| `X18` | free (shadow-call-stack pointer only if the build uses SCS) | **reserved**, never touched | **reserved**: points to the TEB |
| Page size | 4, 16 or 64 KiB (kernel-configured; query `AT_PAGESZ` = 6) | **16 KiB** | 4 KiB |
| Variadic args | in registers | **on the stack** | in registers (`X4` carries the variadic-count helper for `__chkstk`-style frames) |
| Stack-arg packing | 8-byte slots | **natural alignment** (a `u8` argument consumes 1 byte) | 8-byte slots |
| Executable format | ELF64 `EM_AARCH64` (183) | Mach-O 64 `CPU_TYPE_ARM64` (`0x0100000C`), **ad-hoc code signature mandatory** | PE32+ `IMAGE_FILE_MACHINE_ARM64` (`0xAA64`) |
| W^X | allowed (`PROT_WRITE|PROT_EXEC` permitted unless SELinux `execmem` denies) | JIT pages need `MAP_JIT` + per-thread `pthread_jit_write_protect_np` | `PAGE_EXECUTE_READWRITE` allowed (policy dependent) |
| Unwind info | `.eh_frame` / `.eh_frame_hdr` | `__TEXT,__unwind_info` compact unwind + `__eh_frame` | `.pdata` + `.xdata` (ARM64 packed unwind) |
| `$vmem` free-memory probe | `/proc/self/pagemap`, `mincore`, `MAP_FIXED_NOREPLACE` | `mach_vm_region`, `vm_region_recurse_64` | `VirtualQuery` |

The Stage-0 allocator therefore never assumes a 4 KiB page: ELF `p_align` is `0x10000` (a multiple of every legal Linux page size) and Mach-O segments use `0x4000` alignment.

## 1.4 Pointer Authentication, BTI and MTE (hardening features Vetra emits)

| Feature | Detection | What `vetrac` emits (Stage-2+, `$target_feature` enabled) | Stage-0 |
| :--- | :--- | :--- | :--- |
| BTI (FEAT_BTI) | `AT_HWCAP2` bit 17 | `bti c` at every function entry reachable by `blr`, `bti j` at jump-table targets; ELF `GNU_PROPERTY_AARCH64_FEATURE_1_BTI` note (`PT_GNU_PROPERTY`) | none: Stage-0 binaries carry no BTI note, so the kernel does not enforce landing pads |
| PAC (FEAT_PAuth) | `AT_HWCAP` bit 30 (`PACA`), bit 31 (`PACG`) | `paciasp` / `autiasp` (HINT space `0xD503233F` / `0xD50323BF`, executes as NOP on older cores) around any function that spills `X30`; CFI `DW_CFA_AARCH64_negate_ra_state` (`0x2D`) | none |
| MTE (FEAT_MTE) | `AT_HWCAP2` bit 18 (`MTE`), bit 22 (`MTE3`) | optional hardware backing for the memory-safety engine's slab guards: 16-byte granule, `irg`/`stg`/`st2g`/`ldg`, `prctl(PR_SET_TAGGED_ADDR_CTRL)` | none |
| Shadow call stack | build option | `X18` as SCS pointer on Linux only; **forbidden** on Darwin/Windows where `X18` is reserved | none |

---

# 2. CORE BOOTSTRAP ASSEMBLY PRIMITIVES

## 2.1 Syscall Wrappers (Linux ELF64 vs. Darwin Mach-O)

**Linux AArch64 has no legacy syscalls**: there is no `open`, `stat`, `pipe`, `dup2`, `mkdir`, `unlink`; only the `*at` forms (`openat` with `AT_FDCWD = -100`). The Vetra-0 intrinsic `$sys_open` therefore lowers to `openat(AT_FDCWD, path, flags, mode)`. Stage-0 needs exactly seven kernel services:

| Vetra-0 intrinsic | Linux `X8` | Linux arguments | Darwin `X16` | Notes |
| :--- | :-: | :--- | :-: | :--- |
| `$sys_read` | `63` | `fd, buf, count` | `3` | returns bytes or `-errno` |
| `$sys_write` | `64` | `fd, buf, count` | `4` | |
| `$sys_open` | `56` (`openat`) | `AT_FDCWD(-100), path, flags, mode` | `5` (`open`) | flags: `O_RDONLY=0`, `O_WRONLY=1`, `O_CREAT=0x40` (Linux, octal 0100) vs `0x200` (Darwin) |
| `$sys_close` | `57` | `fd` | `6` | |
| `$sys_mmap` | `222` | `addr, len, prot, flags, fd, off` | `197` | Linux `MAP_PRIVATE|MAP_ANONYMOUS = 0x22`; Darwin `MAP_PRIVATE|MAP_ANON = 0x1002` |
| `$sys_exit` | `93` (`exit`) / `94` (`exit_group`) | `status` | `1` | Stage-0 uses `exit_group` so no other thread survives |
| (internal) `lseek`/`fstat` | `62` / `80` (`fstat`) | for file-size probing of the source `.vtra` | `199` / `339` (`fstat64`) | Stage-0 may instead `read` until `0` |

Other Linux numbers used by later stages (the generic `asm-generic/unistd.h` numbering that Linux AArch64 uses; it is a different table from x86-64's): `munmap 215`, `mprotect 226`, `madvise 233`, `brk 214`, `clock_gettime 113`, `nanosleep 101`, `sched_yield 124`, `futex 98`, `getrandom 278`, `memfd_create 279`, `pipe2 59`, `eventfd2 19`, `epoll_create1 20`, `epoll_ctl 21`, `epoll_pwait 22`, `ioctl 29`, `getdents64 61`, `unlinkat 35`, `newfstatat 79`, `clone 220`, `clone3 435`, `execve 221`, `wait4 260`, `prctl 167`, `perf_event_open 241`, `membarrier 283`, `rt_sigaction 134`, `rt_sigreturn 139`, `io_uring_setup 425`, `io_uring_enter 426`, `io_uring_register 427`.

### 2.1.1 The generic syscall table shared by AArch64 and RISC-V 64, and the libc call conventions side by side

Linux AArch64 and Linux RISC-V 64 both use the generic `asm-generic/unistd.h` numbering, so every number in the table above is also the RISC-V 64 number; only the trap instruction and the registers differ. Numbers were checked against the header on the build host (`__NR_openat 56`, `close 57`, `read 63`, `write 64`, `exit 93`, `exit_group 94`, `munmap 215`; `mmap` is `__NR3264_mmap = 222` on 64-bit).

| Item | Linux AArch64 | Linux RISC-V 64 | Linux x86-64 (for comparison) |
| :--- | :--- | :--- | :--- |
| Trap instruction | `svc #0` | `ecall` | `syscall` |
| Number register | `X8` | `A7` | `RAX` |
| Argument registers | `X0-X5` | `A0-A5` | `RDI, RSI, RDX, R10, R8, R9` |
| Result | `X0` (`-errno` in `[-4095,-1]`) | `A0` (same) | `RAX` (same) |
| Preserved by the kernel | all but `X0` | all but `A0` | all but `RAX, RCX, R11` |
| `read / write / openat / close` | `63 / 64 / 56 / 57` | `63 / 64 / 56 / 57` | `0 / 1 / 257 / 3` |
| `exit` / `exit_group` | `93 / 94` | `93 / 94` | `60 / 231` |
| libc integer arguments | `X0-X7` | `A0-A7` | `RDI, RSI, RDX, RCX, R8, R9` |
| libc float arguments | `V0-V7` | `FA0-FA7` | `XMM0-7` |
| Callee-saved | `X19-X28`, `X29` (FP); `X30` (LR) holds the return address | `S0-S11`, `SP`; `RA` saved by non-leaf callees | `RBX, RBP, R12-R15` |
| Stack alignment at call | 16 bytes | 16 bytes | 16 bytes |
| Variadic float arguments (Linux) | same registers as non-variadic (Apple arm64 puts all variadic arguments on the stack) | passed in integer registers `A0-A7` (hard-float ABI), not `FA*` | `AL` = vector register count, floats in `XMM` |

The `openat` flags `O_WRONLY|O_CREAT|O_TRUNC` are `0x241` on both (generic `fcntl.h`); `mode` is the 4th argument (`X3` / `A3`). Both sequences below were assembled with `clang --target=aarch64-linux-gnu` and `--target=riscv64-linux-gnu`; they were **not executed** (no emulator on the host), so treat the register assignment as checked against the ABI text but not by a run.

```gas
// AArch64: create a file, write it, close it, exit_group
.globl _start
.section .rodata
fname: .asciz "raw_arm64.txt"
msg:   .ascii "Direct kernel file write!\n"
.equ msg_len, . - msg
.section .text
_start:
    mov  x0, #-100                 // AT_FDCWD
    adrp x1, fname
    add  x1, x1, :lo12:fname
    mov  x2, #0x241                // O_WRONLY | O_CREAT | O_TRUNC
    mov  x3, #0644
    mov  x8, #56                   // openat
    svc  #0
    tbnz x0, #63, 1f               // -errno
    mov  x19, x0                   // fd
    mov  x0, x19
    adrp x1, msg
    add  x1, x1, :lo12:msg
    mov  x2, #msg_len
    mov  x8, #64                   // write
    svc  #0
    mov  x0, x19
    mov  x8, #57                   // close
    svc  #0
    mov  x0, #0
    b    2f
1:  mov  x0, #1
2:  mov  x8, #94                   // exit_group
    svc  #0
```

```gas
# RISC-V 64: the same sequence
.globl _start
.section .rodata
fname: .asciz "raw_rv64.txt"
msg:   .ascii "Direct kernel file write!\n"
.equ msg_len, . - msg
.section .text
_start:
    li   a0, -100                  # AT_FDCWD
    la   a1, fname
    li   a2, 0x241                 # O_WRONLY | O_CREAT | O_TRUNC
    li   a3, 0644
    li   a7, 56                    # openat
    ecall
    bltz a0, 1f                    # -errno
    mv   s1, a0                    # fd (callee-saved)
    mv   a0, s1
    la   a1, msg
    li   a2, msg_len
    li   a7, 64                    # write
    ecall
    mv   a0, s1
    li   a7, 57                    # close
    ecall
    li   a0, 0
    j    2f
1:  li   a0, 1
2:  li   a7, 94                    # exit_group
    ecall
```

```gas
// =============================================================================
// Vetra Stage-0 AArch64 Syscall Dispatcher (primitive_aarch64.s)  -- Linux ELF64
// =============================================================================
.global _start
.text
.align 4

_start:
    // Kernel entry: SP -> argc, argv[0..argc-1], NULL, envp..., NULL, auxv...
    mov x29, #0                     // Clear frame pointer (terminates the frame chain)
    mov x30, #0                     // Clear link register
    ldr x0, [sp]                    // argc
    add x1, sp, #8                  // argv
    bl vetra_stage0_entry

    // Linux exit_group: nr = 94 (0x5E); x0 = status returned by the entry
    mov x8, #94
    svc #0

// -----------------------------------------------------------------------------
// sys_mmap Bump-Arena Allocator (16 MiB contiguous virtual region)
// = 4 MiB source + 2 MiB symbols + 8 MiB codegen + 2 MiB rodata (master spec 3.1)
// Returns x0 = base or a value in [-4095, -1] (negative errno) -> ERR_BOOT_002
// -----------------------------------------------------------------------------
vetra_alloc_arenas_aarch64:
    // Linux mmap: x0=addr, x1=len, x2=prot, x3=flags, x4=fd, x5=offset
    mov x0, #0                      // addr = NULL
    mov x1, #0x1000000              // len = 16 MiB
    mov x2, #3                      // prot = PROT_READ | PROT_WRITE (no PROT_EXEC: Stage-0 only *writes* machine code to a file)
    mov x3, #0x22                   // flags = MAP_PRIVATE | MAP_ANONYMOUS
    mov x4, #-1                     // fd = -1
    mov x5, #0                      // offset = 0
    mov x8, #222                    // sys_mmap nr = 222 (Linux AArch64)
    svc #0
    cmn x0, #4095                   // x0 + 4095 carries iff x0 in [-4095,-1]  (error window)
    b.hs .Larena_fail
    mov x20, x0                     // X20 = codegen write pointer (offset +6 MiB inside the arena)
    ret
.Larena_fail:
    mov x0, #2                      // ERR_BOOT_002 process status class
    mov x8, #94
    svc #0
```

The earlier revision mapped the arena `PROT_EXEC`; that is **not required** (Stage-0 never executes the buffer; it writes a finished ELF/Mach-O image with `$sys_write`) and is rejected on hardened kernels and on Darwin without `MAP_JIT`. Only the Stage-2+ tier-up JIT (`engines/interpreter`) maps executable memory, and only through the W^X protocol of Section 5.5.

Darwin variant (selected by `.ifdef DARWIN` at assemble time); differences only in the trap instruction, number register and error convention:

```gas
// Darwin arm64: number in x16, trap `svc #0x80`, error = carry set (x0 = errno)
.ifdef DARWIN
vetra_sys_write_darwin:             // x0=fd, x1=buf, x2=count
    mov x16, #4                     // SYS_write
    svc #0x80
    b.cc 1f                         // carry clear = success
    neg x0, x0                      // normalise to Linux-style -errno
1:  ret
.endif
```

macOS has no stable raw-syscall ABI (Apple reserves the right to renumber); the Darwin Stage-0 therefore carries a documented fallback `VETRA_DARWIN_LIBSYSTEM=1` that imports `_write/_read/_open/_mmap/_exit` from `/usr/lib/libSystem.B.dylib` through chained fixups (Section 5.2). Raw `svc #0x80` is the default because it keeps Stage-0 dependency-free; its numbers above have been stable since the first arm64 macOS release.

## 2.2 Fixed 32-bit Machine Code Instruction Emitters

Every ARM64 instruction is exactly 4 bytes (little-endian 32-bit word, 4-byte aligned). Stage-0 emits machine instructions with zero variable-length decoding stalls:

```gas
// -----------------------------------------------------------------------------
// AArch64 32-bit Instruction Emitter Primitives
// Input: W0 = 32-bit encoded instruction, X20 = codegen write pointer
// Execution class: SYNC (seed; single-threaded by design)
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

    // sub sp, sp, #imm12 (encoded with frame size in W1; frame MUST be a multiple of 16, <= 4080)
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

Frames larger than 4080 bytes need `sub sp, sp, #imm12, lsl #12` (shift bit 22) plus a second `sub`; frames above 1 MiB use `movz`/`movk` into `X16` and `sub sp, sp, x16` (never `X17`, which stack-probe veneers use). Stack probing for `>4 KiB` frames touches one word per 4 KiB page (`str xzr, [sp, #-4096]!`-style loop) so the kernel's stack guard-gap logic grows the stack deterministically.

### 2.2.1 64-bit Immediate Materialisation (`emit_mov_imm64`)

```gas
// x0 = Rd (0..30), x1 = imm64. Emits 1..4 instructions: first non-zero halfword as MOVZ, the rest MOVK.
// All-zero immediate -> single `movz Rd, #0`. (Stage-1 additionally selects MOVN when >= 3 halfwords are 0xFFFF.)
emit_mov_imm64:
    mov  x2, #0                     // hw index 0..3
    mov  x3, #0                     // emitted_any
.Lhw:
    lsl  x5, x2, #4                 // shift = hw * 16
    lsr  x4, x1, x5
    and  x4, x4, #0xFFFF
    cbz  x4, .Lnext
    movz w6, #0xD280, lsl #16       // MOVZ (64-bit) base 0xD2800000
    cbz  x3, 1f
    movz w6, #0xF280, lsl #16       // MOVK (64-bit) base 0xF2800000
1:  orr  w6, w6, w4, lsl #5         // imm16 -> bits [20:5]
    orr  w6, w6, w2, lsl #21        // hw    -> bits [22:21]
    orr  w6, w6, w0                 // Rd    -> bits [4:0]
    str  w6, [x20], #4
    mov  x3, #1
.Lnext:
    add  x2, x2, #1
    cmp  x2, #4
    b.lt .Lhw
    cbnz x3, .Ldone
    movz w6, #0xD280, lsl #16       // imm64 == 0
    orr  w6, w6, w0
    str  w6, [x20], #4
.Ldone:
    ret
```

## 2.3 Encoding Field Reference (every encoding below was verified with an independent assembler)

| Instruction (64-bit form) | Base word | Field layout |
| :--- | :--- | :--- |
| `add xd, xn, xm` | `0x8B000000` | `Rm<<16 \| Rn<<5 \| Rd` (shift type in `[23:22]`, imm6 in `[15:10]`) |
| `sub` / `adds` / `subs` | `0xCB000000` / `0xAB000000` / `0xEB000000` | same; `cmp xn, xm` = `subs xzr, xn, xm` = `0xEB00001F \| Rm<<16 \| Rn<<5` |
| `and` / `orr` / `eor` / `ands` | `0x8A000000` / `0xAA000000` / `0xCA000000` / `0xEA000000` | same |
| `mul xd, xn, xm` (= `madd xd,xn,xm,xzr`) | `0x9B007C00` | `Rm<<16 \| Rn<<5 \| Rd`; `msub` = `0x9B008000 \| Ra<<10 ...` |
| `sdiv` / `udiv` | `0x9AC00C00` / `0x9AC00800` | `Rm<<16 \| Rn<<5 \| Rd`; no divide-by-zero trap (result `0`) |
| `lslv` / `lsrv` / `asrv` | `0x9AC02000` / `0x9AC02400` / `0x9AC02800` | shift amount taken `mod 64` |
| `movz` / `movk` / `movn` | `0xD2800000` / `0xF2800000` / `0x92800000` | `hw<<21 \| imm16<<5 \| Rd` |
| `ldr xt, [xn, #imm]` (unsigned, scaled by 8) | `0xF9400000` | `(imm/8)<<10 \| Rn<<5 \| Rt`, imm in `0..32760` |
| `str xt, [xn, #imm]` | `0xF9000000` | same |
| `ldr wt` / `str wt` (scaled by 4) | `0xB9400000` / `0xB9000000` | `(imm/4)<<10` |
| `ldrb` / `strb` (scaled by 1) | `0x39400000` / `0x39000000` | `imm<<10` |
| `ldur xt, [xn, #simm9]` / `stur` | `0xF8400000` / `0xF8000000` | `(simm9 & 0x1FF)<<12 \| Rn<<5 \| Rt` |
| `stp xt, xt2, [xn, #imm]` (offset) | `0xA9000000` | `(imm/8 & 0x7F)<<15 \| Rt2<<10 \| Rn<<5 \| Rt`; `ldp` = `0xA9400000`; pre-index `!`: `0xA9800000`/`0xA9C00000`; post-index: `0xA8800000`/`0xA8C00000` |
| `b` / `bl` | `0x14000000` / `0x94000000` | `imm26` = word offset, range **±128 MiB** |
| `b.cond` | `0x54000000` | `imm19<<5 \| cond`, range **±1 MiB**; cond: `eq0 ne1 cs2 cc3 mi4 pl5 vs6 vc7 hi8 ls9 ge10 lt11 gt12 le13` |
| `cbz` / `cbnz` (64-bit) | `0xB4000000` / `0xB5000000` | `imm19<<5 \| Rt`, ±1 MiB |
| `tbz` / `tbnz` (bit < 32) | `0x36000000` / `0x37000000` | `b5=0`, `b40<<19 \| imm14<<5 \| Rt`, **±32 KiB**; bit ≥ 32 sets `b5` (`0xB6000000`/`0xB7000000`) |
| `adr` / `adrp` | `0x10000000` / `0x90000000` | `immlo<<29 \| immhi<<5 \| Rd`; `adr` ±1 MiB byte offset, `adrp` ±4 GiB in 4 KiB page units |
| `ldr xt, =literal` (`ldr xt, #off`) | `0x58000000` | `imm19<<5 \| Rt`, ±1 MiB word offset |
| `br xn` / `blr xn` / `ret [xn]` | `0xD61F0000` / `0xD63F0000` / `0xD65F0000` | `Rn<<5`; `ret` = `ret x30` = `0xD65F03C0` |
| `cset xd, cond` (= `csinc xd,xzr,xzr,!cond`) | `0x9A9F07E0` | `(cond^1)<<12 \| Rd`; `cset x0,eq` = `0x9A9F17E0` |
| `svc #imm16` | `0xD4000001` | `imm16<<5`: `svc #0` = `0xD4000001`, `svc #0x80` = `0xD4001001` |
| `nop` / `yield` / `brk #imm16` | `0xD503201F` / `0xD503203F` / `0xD4200000` | `brk`: `imm16<<5` |
| `dmb ish` / `ishld` / `ishst` | `0xD5033BBF` / `0xD50339BF` / `0xD5033ABF` | |
| `dsb sy` / `isb` | `0xD5033F9F` / `0xD5033FDF` | |
| `ldxr`/`ldaxr`/`stxr`/`stlxr` (64-bit) | `0xC85F7C00` / `0xC85FFC00` / `0xC8007C00` / `0xC800FC00` | `Rs<<16 \| Rn<<5 \| Rt` (`Rs` = status for `stxr`/`stlxr`) |
| `ldar` / `stlr` (64-bit) | `0xC8DFFC00` / `0xC89FFC00` | `Rn<<5 \| Rt` |
| `cas`/`casal` (LSE, 64-bit) | `0xC8A07C00` / `0xC8E0FC00` | `Rs<<16 \| Rn<<5 \| Rt` |
| `ldadd`/`ldaddal` (LSE, 64-bit) | `0xF8200000` / `0xF8E00000` | `Rs<<16 \| Rn<<5 \| Rt` |
| `bti c` / `paciasp` / `autiasp` | `0xD503245F` / `0xD503233F` / `0xD50323BF` | HINT-space; NOPs on cores without the feature |
| `mrs xt, cntvct_el0` / `ctr_el0` / `dczid_el0` | `0xD53BE040` / `0xD53B0020` / `0xD53B00E0` | `\| Rt`, shown with `Rt` = `x0`; readable from EL0 |
| `dc zva`/`dc cvau`, `ic ivau` | `0xD50B7420` / `0xD50B7B20`, `0xD50B7520` | `\| Rt`, shown with `Rt` = `x0` |

## 2.4 Branch Reach, Fixup Kinds and Veneers

Stage-0 records every forward reference in the 1 MiB patch table (16-byte records: `kind: u32`, `site_off: u32`, `sym_id: u32`, `addend: i32`):

| Fixup kind | Patched field | Range | Failure |
| :--- | :--- | :--- | :--- |
| `FIX_B26` (`b`, `bl`) | `imm26` | ±128 MiB | `ERR_BOOT_004` (branch target offset overflow); Stage-1 inserts a veneer instead |
| `FIX_BCOND19` / `FIX_CBZ19` | `imm19` | ±1 MiB | `ERR_BOOT_004`; Stage-1 inverts the condition around an unconditional `b` |
| `FIX_TBZ14` | `imm14` | ±32 KiB | `ERR_BOOT_004`; Stage-1 lowers to `tbnz` over `b` |
| `FIX_ADRP21` + `FIX_ADD12` / `FIX_LDST12` | `immhi:immlo` page delta + low-12 | ±4 GiB | `ERR_BOOT_004` |
| `FIX_ABS64` | 8-byte data word | full | none (data relocation; becomes `R_AARCH64_RELATIVE` in PIE output) |

Long-branch veneer (Stage-1 linker, emitted at most once per target per 128 MiB window, 12 bytes, uses only `X16`/`IP0`):

```gas
veneer_to_far_target:
    adrp x16, far_target            // page of the target (+/-4 GiB)
    add  x16, x16, :lo12:far_target
    br   x16
```

Patching `b`/`bl` in Stage-0 assembly (`x0` = site address, `x1` = target address; returns `x0 = 0` ok, `1` = range error that becomes `ERR_BOOT_004`):

```gas
patch_b26:
    sub  x2, x1, x0
    asr  x2, x2, #2                 // word offset
    sbfx x3, x2, #0, #26            // sign-extend low 26 bits ...
    cmp  x3, x2                     // ... round-trip must be lossless, else out of range
    b.ne .Lb26_range
    ldr  w4, [x0]
    and  w4, w4, #0xFC000000        // keep opcode (b or bl)
    and  w2, w2, #0x03FFFFFF
    orr  w4, w4, w2
    str  w4, [x0]
    mov  x0, #0
    ret
.Lb26_range:
    mov  x0, #1
    ret
```

The Stage-1 (`Vetra-0`) counterpart is a pure-Vetra function that Stage-1 itself uses when emitting AArch64 code:

> **PENDING CONVENTION (R2-I1-01)**: `load_u32`/`store_u32` below are the Vetra-0 raw-memory intrinsics (the master spec already uses `load_u8`); they are not defined in `docs/conventions/`. Proposed: `load_u8/u16/u32/u64(ptr)` and `store_u8/u16/u32/u64(ptr, v)` as Vetra-0-only intrinsics lowering to `ldrb/ldrh/ldr` and `strb/strh/str`.

```vetra
# Stage-1 emitter helper (Vetra-0 subset: int64/uint32/ptr, no generics). Returns 0 on success, 1 on range error (ERR_BOOT_004).
$fn:"patch_b26"(ptr site, ptr target) -> int64 {
    $var: int64 delta <- (target - site) >> 2;          # arithmetic shift of a signed byte delta
    if (delta < -33554432 || delta > 33554431) {        # -(2^25) .. 2^25-1
        $ret 1;
    }
    $var: uint32 opcode <- load_u32(site) & 0xFC000000;
    store_u32(site, opcode | (delta & 0x03FFFFFF));
    $ret 0;
}
```

## 2.5 Raw I/O, variadic spill and the RISC-V 64 comparison (freestanding `printf`)

- **NOTE (verification status)**: nothing in this section was assembled or run on the host (the development host is x86-64 Linux and has no AArch64 or RISC-V assembler or emulator). The numbers 63, 64, 56, 57, 93, 94, 222 were compared with `asm-generic/unistd.h` (the table AArch64 and RISC-V 64 share); the sequences are taken from the architecture manuals and mirror the tested x86-64 routines of [`x86_64/4-std-core-file-others.md`](x86_64/4-std-core-file-others.md) sections 5.4, 5.12 and 5.13. Treat every fence as an **unassembled sketch** until a cross assembler is available.
- **NOTE (RISC-V)**: RISC-V 64 is an extra target of the manifest and is **not in [`targets.md`](targets.md)**; `vetrac` rejects it with `ERR_BOOT_006` under `PENDING CONVENTION (R2-I1-03)` of [`vetra-codebase-scaffolding.md`](vetra-codebase-scaffolding.md) (section 6.6). The table below is a reference for that future row, not a supported target.

| Item | Linux AArch64 | Linux RISC-V 64 (extra target) | macOS arm64 |
| :--- | :--- | :--- | :--- |
| syscall number register | `x8` | `a7` | `x16` (BSD number, no `0x2000000` class) |
| argument registers | `x0`-`x5` | `a0`-`a5` | `x0`-`x5` |
| instruction | `svc #0` | `ecall` | `svc #0x80` |
| result / error | `x0`, `[-4095,-1]` is `-errno` | `a0`, `[-4095,-1]` is `-errno` | `x0`; carry set means `x0` = positive `errno` |
| registers destroyed | `x0` | `a0` | `x0`, `x1` |
| `read` / `write` / `close` | 63 / 64 / 57 | 63 / 64 / 57 | 3 / 4 / 6 |
| open | `openat` 56, `AT_FDCWD = -100` | `openat` 56, `AT_FDCWD = -100` | `open` 5 |
| `mmap` / `munmap` | 222 / 215 | 222 / 215 | 197 / 73 |
| `exit` / `exit_group` | 93 / 94 | 93 / 94 | `exit` 1 |
| open flags | `O_WRONLY 1`, `O_CREAT 0x40`, `O_TRUNC 0x200`, `0x241` | same values | `O_CREAT 0x200`, `O_TRUNC 0x400` |
| integer argument registers (calls) | `x0`-`x7` | `a0`-`a7` | `x0`-`x7` |
| variadic integer values | same registers as named arguments; no count register | same; floats travel in integer registers | **always on the stack** (8-byte slots) |
| stack alignment | 16 bytes, checked by hardware at every `sp`-based access | 16 bytes | 16 bytes |
| string address | `adrp x1, sym` + `add x1, x1, :lo12:sym` | `la a1, sym` | `adrp x1, sym@PAGE` + `add x1, x1, sym@PAGEOFF` |

Raw read-echo-exit on Linux AArch64 (the textbook sequence is correct as written; `read` returns the byte count that `write` then forwards, errors are not tested here):

```gas
// Linux AArch64, GNU as syntax. NOT assembled on the host.
.global _start
.section .bss
buf: .skip 64
.section .text
_start:
    mov   x0, #0                  // fd 0
    adrp  x1, buf
    add   x1, x1, :lo12:buf
    mov   x2, #64
    mov   x8, #63                 // read
    svc   #0
    cmp   x0, #0                  // 0 = EOF, negative = -errno: stop before write
    b.le  1f
    mov   x2, x0                  // count = bytes read
    mov   x0, #1
    adrp  x1, buf
    add   x1, x1, :lo12:buf
    mov   x8, #64                 // write
    svc   #0
1:  mov   x0, #0
    mov   x8, #94                 // exit_group (the textbook uses 93: ends only this thread)
    svc   #0
```

```gas
// Linux RISC-V 64 (RV64GC), GNU as syntax. NOT assembled on the host. RISC-V is an extra target, not in targets.md.
.global _start
.section .bss
buf: .skip 64
.section .text
_start:
    li    a0, 0                   # fd 0
    la    a1, buf
    li    a2, 64
    li    a7, 63                  # read
    ecall
    blez  a0, 1f                  # 0 = EOF, negative = -errno
    mv    a2, a0
    li    a0, 1
    la    a1, buf
    li    a7, 64                  # write
    ecall
1:  li    a0, 0
    li    a7, 94                  # exit_group
    ecall
```

**One contiguous variadic array.** `vt_dprintf(fd, fmt, ...)` receives `fd` and `fmt` in the first two integer registers, so the variadic integer values start at `x2` (AArch64) or `a2` (RISC-V) and run to `x7`/`a7` (six registers) and then continue on the caller's stack. A frame of exactly 64 bytes (16 for the saved frame record, 48 for the spill) places the spilled registers immediately below the caller's stack arguments, so value `i` is at `16 + 8*i` from the frame base for every `i`, with no register-or-stack branch (the x86-64 System V routine needs that branch because its spill area cannot be contiguous with the overflow area; Win64 is contiguous by the home-space rule). This covers integer and pointer values; `double` values live in `v0`-`v7` (AArch64) and are not part of the seed subset.

```gas
// Linux AArch64 prologue of vt_dprintf. NOT assembled on the host. The rest of the routine is the tested x86-64 algorithm.
vt_dprintf:
    stp   x29, x30, [sp, #-64]!   // frame record (16 bytes) + spill area (48 bytes at sp+16 .. sp+64)
    mov   x29, sp
    stp   x2, x3, [sp, #16]
    stp   x4, x5, [sp, #32]
    stp   x6, x7, [sp, #48]       // value i = [x29, #16 + 8*i]; i = 6 is the caller's first stack argument at [x29, #64]
    // ... walk the format with x19 (cursor), x20 (fd), x21 (index), x22 (buffer fill), x23 (bytes produced)
    ldp   x29, x30, [sp], #64
    ret
// macOS arm64: variadic values are already on the stack at [x29, #16] after a 16-byte frame record, so no spill is needed.
```

```gas
# Linux RISC-V 64 prologue of vt_dprintf. NOT assembled on the host.
vt_dprintf:
    addi  sp, sp, -64
    sd    ra, 8(sp)
    sd    s0, 0(sp)
    mv    s0, sp
    sd    a2, 16(sp)
    sd    a3, 24(sp)
    sd    a4, 32(sp)
    sd    a5, 40(sp)
    sd    a6, 48(sp)
    sd    a7, 56(sp)              # value i = 16 + 8*i (s0); i = 6 is the caller's first stack argument at 64(sp)
    # ... walk the format with s1.. (cursor, fd, index, buffer fill, bytes produced)
    ld    ra, 8(sp)
    ld    s0, 0(sp)
    addi  sp, sp, 64
    ret
```

Corrections to the common textbook examples: (1) the AArch64 libc example is labelled "Apple Silicon" but uses Linux syntax (`:lo12:`, plain `printf`); on macOS the assembler wants `sym@PAGE`/`sym@PAGEOFF`, a leading underscore on `_printf`/`_scanf`, `-lSystem`, and variadic arguments on the stack (`str x1, [sp]` before `bl _printf`), so the Linux listing cannot be assembled for Darwin; (2) the raw AArch64 and RISC-V examples end with `exit` (93), which terminates only the calling thread; Vetra uses `exit_group` (94); (3) the raw examples use the `read` result as the `write` count without testing it, so a failed `read` (`-errno`) becomes a huge unsigned count; the sketches above stop on `<= 0`; (4) the 32-bit x86 libc example calls `printf` with `esp` 4 bytes off 16-byte alignment (entry `esp % 16 == 12`, one `push ebp`, one argument push, then `call`), which modern i386 ABIs forbid (by inspection; it could not be run, no 32-bit C runtime on the host).

---

# 3. RING-0 `__pipeline__` ATOMIC DISPATCH (STAGE 2+)

In Stage 2+, ARM64 lowers the privileged Ring-0 supervisory waitlist queue to a **bounded multi-producer/multi-consumer ring with a per-slot sequence number** (Vyukov-style), with one ring per priority class (`π0`..`π3`); the PB-FCFE dequeue scans `π0` first and is strict FIFO inside a class. Producer *claim* is a single 64-bit compare-and-swap on the enqueue position (execution class `SYNC-GATE`: the atomic `__pipeline__` slot commit); the 64-byte payload copy and the publish are ordinary stores ending in one store-release.

> **Correction**: the first revision of this document advanced a `{head, generation}` pair with `ldaxp`/`stlxp` and copied the payload *after* the claim. A consumer could then observe the new head before the payload bytes were written (no publish edge), and 128-bit single-copy atomicity of the pair is only architecturally guaranteed with `FEAT_LSE2` or inside an exclusive pair. The per-slot sequence protocol below fixes both; the 128-bit pair survives in Section 3.3 where it is genuinely needed (tagged-pointer wait lists).

## 3.1 Slot Protocol and Layout

| Offset | Size | Field | Notes |
| :-: | :-: | :--- | :--- |
| `+0` | 8 | `seq` | initial value = slot index; `pos` = free for producer ticket `pos`; `pos+1` = published (consumer ticket `pos`); `pos + mask + 1` = recycled |
| `+8` | 8 | reserved | trace cookie for `vetra inspect --ring0-pipeline` (keeps the record 16-byte aligned for `ldp`/`stp` of `Q` registers) |
| `+16` | 48 | `PipelineInstructionRecord` | `instruction_id u64`, `priority_tier u8` (+pad), `timestamp_ns u64`, `pending_dependencies u32` (+pad), `kernel_entry_fn ptr`, `payload_ctx ptr` (see [`vetra-codebase-scaffolding.md`](vetra-codebase-scaffolding.md) Section 5.1) |

Ring descriptor (`Ring0SupervisoryPipeline` per priority class), each field group on its own 64-byte line to avoid false sharing between producers and consumers:

| Offset | Field |
| :-: | :--- |
| `+0` | `enq_pos` (u64) |
| `+64` | `deq_pos` (u64) |
| `+128` | `mask` (u64, `capacity - 1`, capacity a power of two; default 1,048,576 = `0xFFFFF`) |
| `+136` | `slots` (ptr, 64-byte aligned; slot `i` at `slots + (i & mask) * 64`) |

## 3.2 Enqueue and Dequeue

```gas
// -----------------------------------------------------------------------------
// Ring-0 __pipeline__ PB-FCFE Enqueue Primitive (AArch64)  [SYNC-GATE: atomic slot commit]
// Inputs:
//   X0 = Pointer to ring descriptor (Ring0SupervisoryPipeline, one per priority class)
//   X1 = Pointer to 48-byte PipelineInstructionRecord
// Output: X0 = 0 on success, -1 if the ring is full (caller diverts to the rate-limiter waitlist)
// Clobbers: X2-X10, NZCV.  Uses LSE `casal` when HWCAP_ATOMICS (bit 8) else LDXR/STXR.
// -----------------------------------------------------------------------------
ring0_pipeline_enqueue_aarch64:
    ldr  x2, [x0, #128]              // mask
    ldr  x3, [x0, #136]              // slots
.Lenq_retry:
    ldr  x4, [x0]                    // pos = enq_pos (plain load; validated by the CAS)
    and  x5, x4, x2
    add  x5, x3, x5, lsl #6          // slot = slots + (pos & mask) * 64
    ldar x6, [x5]                    // seq (acquire: pairs with the consumer's stlr recycle)
    sub  x7, x6, x4                  // dif = seq - pos
    cbz  x7, .Lenq_claim
    tbnz x7, #63, .Lenq_full         // seq < pos: slot still holds an unconsumed record -> full
    yield                            // another producer already advanced enq_pos: re-read
    b    .Lenq_retry
.Lenq_claim:
    add  x8, x4, #1
.ifdef USE_LSE
    mov  x9, x4
    casal x9, x8, [x0]               // if (enq_pos == pos) enq_pos = pos+1;  x9 = observed value
    cmp  x9, x4
    b.ne .Lenq_retry
.else
    ldxr x9, [x0]
    cmp  x9, x4
    b.ne .Lenq_clrex
    stxr w10, x8, [x0]               // relaxed store-exclusive: ordering is carried by the seq publish below
    cbnz w10, .Lenq_retry            // reservation lost (cache-line contention / interrupt): retry
.endif
    // Slot exclusively ours: copy 48 bytes then publish with a single store-release.
    ldp  q0, q1, [x1]
    ldr  q2, [x1, #32]
    stp  q0, q1, [x5, #16]
    str  q2, [x5, #48]
    add  x7, x4, #1
    stlr x7, [x5]                    // seq = pos + 1 : record visible to consumers (release)
    mov  x0, #0
    ret
.Lenq_clrex:
    clrex                            // drop the dangling exclusive monitor on the failure path
    b    .Lenq_retry
.Lenq_full:
    mov  x0, #-1
    ret

// -----------------------------------------------------------------------------
// Dequeue (single or multiple consumers).  X0 = ring, X1 = destination record (48 B)
// Output: X0 = 0 on success, -1 if empty.
// -----------------------------------------------------------------------------
ring0_pipeline_dequeue_aarch64:
    ldr  x2, [x0, #128]
    ldr  x3, [x0, #136]
.Ldeq_retry:
    ldr  x4, [x0, #64]               // pos = deq_pos
    and  x5, x4, x2
    add  x5, x3, x5, lsl #6
    ldar x6, [x5]                    // seq (acquire: payload stores of the producer happen-before our loads)
    add  x7, x4, #1
    sub  x7, x6, x7                  // dif = seq - (pos + 1)
    cbz  x7, .Ldeq_claim
    tbnz x7, #63, .Ldeq_empty        // seq < pos+1: nothing published yet
    yield
    b    .Ldeq_retry
.Ldeq_claim:
    add  x8, x4, #1
    add  x10, x0, #64                // &deq_pos
.ifdef USE_LSE
    mov  x9, x4
    casal x9, x8, [x10]
    cmp  x9, x4
    b.ne .Ldeq_retry
.else
    ldxr x9, [x10]
    cmp  x9, x4
    b.ne .Ldeq_clrex
    stxr w11, x8, [x10]
    cbnz w11, .Ldeq_retry
.endif
    ldp  q0, q1, [x5, #16]
    ldr  q2, [x5, #48]
    stp  q0, q1, [x1]
    str  q2, [x1, #32]
    add  x7, x4, x2
    add  x7, x7, #1                  // pos + mask + 1 : slot recycled for the producer one lap ahead
    stlr x7, [x5]
    mov  x0, #0
    ret
.Ldeq_clrex:
    clrex
    b    .Ldeq_retry
.Ldeq_empty:
    mov  x0, #-1
    ret
```

Backoff: a contended claim retries with the `yield` hint (`0xD503203F`, a NOP that tells an SMT core to deprioritise the thread). After 4,096 consecutive failed claims the enqueue returns `-1` and the caller escalates to `$state_arm_boot_failure` only if the ring is *full for the longest-lived record* (`deadlock_resolver_lock` expiry in the scaffolding's `Ring0SupervisoryPipeline`). The `sevl`/`wfe` event-wait idiom is reserved for the idle consumer loop in `$baremetal` where `stlr` to the watched line wakes it (`wfe` is woken by clearing of the exclusive monitor, which `stlxr`/`stlr` to the monitored granule does).

## 3.3 128-bit Tagged-Pointer Wait Lists (`ldaxp`/`stlxp`, `casp`)

Dependency wait lists (instructions waiting for `pending_dependencies == 0`) are intrusive lock-free stacks whose head is `{ptr, generation}` — a 16-byte pair that **must** be updated atomically to defeat ABA. This is the legitimate use of the pair primitives:

```gas
// Push node X1 onto the stack whose 16-byte-aligned head {top, gen} lives at [X0].
// node->next lives at [X1]. Exclusive pair loop (all A-profile cores):
waitlist_push_llsc:
.Lpush_retry:
    ldaxp x4, x5, [x0]               // x4 = top, x5 = generation
    str   x4, [x1]                   // node->next = top
    add   x6, x5, #1                 // generation + 1
    stlxp w7, x1, x6, [x0]           // {top, gen} = {node, gen+1}
    cbnz  w7, .Lpush_retry
    ret

// LSE (FEAT_LSE): single CASP on an even/odd register pair, no reservation granule contention.
// casp compares {x2,x3} with memory and, on equality, stores {x4,x5}; {x2,x3} always receives the old value.
waitlist_push_casp:
    ldp   x2, x3, [x0]               // expected {top, gen}  (plain pair load; validated by CASP)
.Lcasp_retry:
    str   x2, [x1]
    add   x5, x3, #1
    mov   x4, x1
    mov   x6, x2
    mov   x7, x3
    caspal x2, x3, x4, x5, [x0]
    cmp   x2, x6
    ccmp  x3, x7, #0, eq
    b.ne  .Lcasp_retry               // lost the race: x2,x3 already hold the new current value
    ret
```

Both forms require the head to be 16-byte aligned (a misaligned `ldaxp`/`stlxp`/`casp` raises an alignment fault). The `generation` wrap (2^64) is not reachable in practice (at 10^9 pushes/s it takes 584 years).

## 3.4 Memory-Ordering Contract Used by the Pipeline

| Operation | Barrier choice | Reason |
| :--- | :--- | :--- |
| producer publish | `stlr` (release) | makes payload stores visible before `seq` |
| consumer observe | `ldar` (acquire) | orders payload loads after `seq` |
| `enq_pos`/`deq_pos` claim | `casal` (acquire+release) or `ldxr`/`stxr` relaxed + publish edge | positions carry no data |
| cross-device (GPU/NIC) doorbell | `dsb st` then MMIO store (`$vmem` device mapping `Device-nGnRE`) | device-visible ordering; only SYNC-GATE that uses `dsb` |
| page-table / `TLBI` commit | `dsb ishst; tlbi vae1is, x; dsb ish; isb` | SYNC-GATE (TLB shootdown commit) |
| self-modifying / JIT code | Section 5.5 sequence | instruction-cache coherency |
| barrier of last resort | `dmb ish` | full inner-shareable fence; never inside the ring fast path |

`seq` loads/stores use the architecture's single-copy atomic 64-bit accesses (naturally aligned slots at 64-byte stride). Release/acquire is the weakest ordering that is correct; Vetra's `$atomic` `SeqCst` operations lower to `ldar` (load) and `stlr` (store) with **no** trailing `dmb ish`: the RCsc pairing of `ldar`/`stlr` already makes a `SeqCst` store followed by a `SeqCst` load sequentially consistent, and clang 21 emits exactly that (Section 3.6); a `stlr` followed by `dmb ish` is a correct but over-fenced lowering that earlier drafts of this paragraph prescribed. `dmb ish` remains the lowering of `$fence(SeqCst)` only. `MemoryOrder::Consume` is treated as `Acquire`.

## 3.5 `$baremetal` EL1 Vector Table and Top-Half ISR (SYNC-GATE)

Under the hosted profile, the Ring-0 supervisor is a pinned user-space thread and `SVC #0x2A` is only a logical vector id used by `$intr: 0x2A` (scaffolding Section 5.1). Under `$baremetal`, Vetra owns EL1: `VBAR_EL1` points at a 2 KiB-aligned table of 16 entries, 128 bytes (32 instructions) each.

| Offset | Source | Type |
| :-: | :--- | :--- |
| `0x000` / `0x080` / `0x100` / `0x180` | current EL, `SP_EL0` | sync / IRQ / FIQ / SError |
| `0x200` / `0x280` / `0x300` / `0x380` | current EL, `SP_ELx` | sync / IRQ / FIQ / SError |
| `0x400` / `0x480` / `0x500` / `0x580` | lower EL, AArch64 | sync (`SVC`, aborts) / IRQ / FIQ / SError |
| `0x600` / `0x680` / `0x700` / `0x780` | lower EL, AArch32 | not used (traps to `$state_arm_boot_failure`) |

`ESR_EL1.EC = 0x15` identifies `SVC` from AArch64; `ESR_EL1.EC = 0x24/0x25` data aborts, `0x20/0x21` instruction aborts, `0x00` unknown.

```gas
// GICv3 top-half IRQ handler (target: < 50 ns ack-to-enqueue). 16-byte-aligned vector slot at VBAR_EL1 + 0x480.
.balign 128
el1_irq_lower_el:
    stp  x0, x1, [sp, #-16]!
    mrs  x0, ICC_IAR1_EL1            // acknowledge: x0 = INTID (1020..1023 = spurious)
    cmp  x0, #1020
    b.hs 2f                          // spurious: no EOI, return
    // enqueue {INTID, timestamp} into the pi0 ring (lock-free, Section 3.2); then EOI so the line can re-fire
    mrs  x1, CNTVCT_EL0
    // ... ring0_pipeline_enqueue_aarch64 inlined (SYNC-GATE) ...
    msr  ICC_EOIR1_EL1, x0           // priority drop + deactivate (EOImode 0)
    isb
2:  ldp  x0, x1, [sp], #16
    eret
```

The bottom half is **ASYNC**: it runs as a `$intr_cycle` task on an elastic worker after the record is dequeued from the `π0` ring.

## 3.6 Lock-Free Bump Allocator and the C11 Order Mapping (compiled output, assembled only)

The shared bump arena of `std-mem-library.md` 3.1.1 (`ArenaAllocator::new_shared`) is one 64-bit offset word advanced by compare-and-swap; the x86-64 form with its executed stress test is in [`x86_64/4-std-core-file-others.md`](x86_64/4-std-core-file-others.md) 5.20 and [`x86_64/6-std-systems-net-db-crypto-science-backend-devtools-graphs.md`](x86_64/6-std-systems-net-db-crypto-science-backend-devtools-graphs.md) 6.18. Layout: `+0` base, `+8` capacity, `+64` offset (own cache line; 128 on cores whose `CTR_EL0` reports 128-byte lines, Section 8.4). The two blocks below are the same algorithm for AArch64 (`x0` = arena, `x1` = size, `x2` = alignment power of two; result `x0` = pointer, `-12` exhausted or overflow, `-22` bad alignment). They were **assembled** with the integrated assembler of clang 21 (`--target=aarch64-linux-gnu`, `-march=armv8-a` for the LL/SC block and `-march=armv8.1-a` for the LSE block) and shaped after what clang 21 emits for the equivalent C11 loop with `memory_order_relaxed` for success and failure; **none was executed** (no AArch64 host). The order is Relaxed on purpose: the RMW is atomic on one location, so two callers can never get overlapping chunks, and nothing else is published by the allocation.

```gas
// LL/SC (ARMv8.0): no memory access between ldxr and stxr (constrained-loop rule, Section 8.2 item 5)
arena_cas_alloc_llsc:
    cbz   x2, .Lbad
    sub   x3, x2, #1              // align - 1
    tst   x3, x2
    b.ne  .Lbad                   // not a power of two
    ldr   x4, [x0]                // base
    ldr   x5, [x0, #8]            // capacity
    cmp   x1, x5
    b.hi  .Loom                   // size > capacity: nothing below can wrap
    add   x9, x0, #64             // &offset
.Lretry:
    ldxr  x6, [x9]                // cur = load-exclusive(offset), Relaxed
    add   x7, x4, x6
    adds  x7, x7, x3              // base + cur + align - 1, carry => ENOMEM
    b.cs  .Loom_clrex
    bic   x7, x7, x3              // aligned address
    sub   x7, x7, x4              // aligned offset
    adds  x7, x7, x1              // new offset, carry => ENOMEM
    b.cs  .Loom_clrex
    cmp   x7, x5
    b.hi  .Loom_clrex             // does not fit: no state change
    stxr  w8, x7, [x9]            // may fail spuriously (monitor lost): retry
    cbnz  w8, .Lretry
    sub   x7, x7, x1
    add   x0, x4, x7              // aligned start of the chunk
    ret
.Loom_clrex:
    clrex                         // drop the reservation taken by ldxr before leaving the loop
.Loom:
    mov   x0, #-12
    ret
.Lbad:
    mov   x0, #-22
    ret
```

```gas
// LSE (ARMv8.1, AT_HWCAP bit 8): one cas, no reservation granule that unrelated stores can break
arena_cas_alloc_lse:
    cbz   x2, .Lbad
    sub   x3, x2, #1
    tst   x3, x2
    b.ne  .Lbad
    ldr   x4, [x0]
    ldr   x5, [x0, #8]
    cmp   x1, x5
    b.hi  .Loom
    add   x9, x0, #64
    ldr   x6, [x9]                // cur, Relaxed
.Lretry:
    add   x7, x4, x6
    adds  x7, x7, x3
    b.cs  .Loom
    bic   x7, x7, x3
    sub   x7, x7, x4
    adds  x7, x7, x1
    b.cs  .Loom
    cmp   x7, x5
    b.hi  .Loom
    mov   x10, x6                 // expected
    cas   x10, x7, [x9]           // x10 <- observed (no a/l suffix: Relaxed on both sides)
    cmp   x10, x6
    b.eq  .Ldone
    mov   x6, x10                 // lost the race: retry with the fresh offset
    b     .Lretry
.Ldone:
    sub   x7, x7, x1
    add   x0, x4, x7
    ret
.Loom:
    mov   x0, #-12
    ret
.Lbad:
    mov   x0, #-22
    ret
```

RISC-V 64 is an extra target (not in `targets.md`); the `A` extension form with `lr.d`/`sc.d` (Relaxed: no `.aq`/`.rl`), assembled only, with the constrained-loop rule respected (9 base-ISA instructions between `lr.d` and `sc.d`, forward branches only, no memory access):

```gas
# RISC-V 64 (rv64gc), a0 = arena, a1 = size, a2 = alignment; result a0
arena_cas_alloc_rv:
    beqz  a2, .Lbad
    addi  t0, a2, -1
    and   t1, t0, a2
    bnez  t1, .Lbad
    ld    t2, 0(a0)               # base
    ld    t3, 8(a0)               # capacity
    bltu  t3, a1, .Loom           # size > capacity
    addi  t6, a0, 64              # &offset
.Lretry:
    lr.d  t4, (t6)                # cur
    add   t5, t2, t4
    add   t1, t5, t0              # base + cur + align - 1
    bltu  t1, t5, .Loom           # carry
    not   t5, t0
    and   t1, t1, t5              # aligned address
    sub   t1, t1, t2              # aligned offset
    add   a3, t1, a1              # new offset
    bltu  a3, t1, .Loom           # carry
    bltu  t3, a3, .Loom           # new offset > capacity
    sc.d  t5, a3, (t6)
    bnez  t5, .Lretry
    sub   a3, a3, a1
    add   a0, t2, a3
    ret
.Loom:
    li    a0, -12
    ret
.Lbad:
    li    a0, -22
    ret
```

Order mapping facts taken from the same clang 21 run (C11 operations on 32-bit `_Atomic int`, `-ffreestanding -O2 -S`; assembled-only, none run), complementing the table of `std-sync-library.md` 2.3.1:

| C11 operation | AArch64 `armv8-a` (LL/SC) | AArch64 `armv8.1-a` (LSE) | AArch64 `armv8.3-a+rcpc` | RV64GC | RV64 `rv64gc_ztso` |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `load(Acquire)` | `ldar` | `ldar` | **`ldapr`** (RCpc: weaker than `ldar`, still a valid Acquire) | `lw; fence r,rw` | `lw` |
| `store(Release)` | `stlr` | `stlr` | `stlr` | `fence rw,w; sw` | `sw` |
| `load(SeqCst)` / `store(SeqCst)` | `ldar` / `stlr`, no `dmb` | same | same | `fence rw,rw; lw; fence r,rw` / `fence rw,w; sw; fence rw,rw` | `fence rw,rw; lw` / `sw; fence rw,rw` (the store-buffering fence stays, as `xchg` does on x86) |
| `exchange(Acquire)` | `ldaxr; stxr` loop (no `stlxr`: nothing to release) | `swpa` | `swpa` | `amoswap.w.aq` | `amoswap.w` |
| `fetch_add(AcqRel)` | `ldaxr; add; stlxr; cbnz` | `ldaddal` | `ldaddal` | `amoadd.w.aqrl` | `amoadd.w` |
| `compare_exchange(AcqRel, Acquire)` | `ldaxr; cmp; stlxr` loop, `clrex` on mismatch | `casal` | `casal` | `lr.w.aq; ...; sc.w.rl` loop | `lr.w; ...; sc.w` loop |
| `compare_exchange_weak(Relaxed, Relaxed)` (the arena) | `ldxr; ...; stxr` | `cas` | `cas` | `lr.d; ...; sc.d` | `lr.d; ...; sc.d` |
| `fence(SeqCst)` | `dmb ish` | `dmb ish` | `dmb ish` | `fence rw,rw` | `fence rw,rw` |

The `rv64gc_ztso` column is the clang 21 output with the `Ztso` extension enabled (all `.aq`/`.rl` bits and the acquire/release fences disappear; the `SeqCst` fences remain). Items that the circulating C11-to-assembly tables get wrong and that this document corrects: (1) `SeqCst` loads and stores on AArch64 need no `dmb` (only the fence does); (2) an `acq_rel` read-modify-write is `ldaxr`/`stlxr` (LL/SC) or `…al` forms (LSE), not `ldar`/`stlr` pairs around a plain add; (3) a `Relaxed` RMW uses `ldxr`/`stxr` or the suffix-less `cas`/`ldadd`, never the `a`/`l` forms; (4) a `ldaddal x1, x0, [x0]` that reuses the address register as result assembles but destroys the address, so the register allocation must keep them apart when the address is needed again; (5) a loop with `ldxr` must tolerate spurious `stxr` failure and must not touch memory between `ldxr` and `stxr`; (6) the RISC-V `seq_cst` load and store sequences are those of the unprivileged specification mapping table (`fence rw,rw; l*; fence r,rw` and `fence rw,w; s*; fence rw,rw` as emitted by clang 21 and GCC); the alternative mapping that uses `.aqrl` AMOs and `lr.aq`/`sc.rl` is also legal but must not be mixed with it in one program (`PENDING CONVENTION R5-MEM-03`: the compilation engine 6.7-style table has no RISC-V section, so which of the two mappings the extra RISC-V target uses is not fixed).

## 3.7 Ring-0 Non-Blocking Synchronizers: Commit Gates, Joins, Mailbox, Seqlock, Ring Push (assembled only)

The library [`std-ring0-synchronizers-library.md`](../std/systems/std-ring0-synchronizers-library.md) (`$std::systems::supervisor_sync`) lowers its gates to the sequences below. Every routine is a single attempt or a **bounded** retry that returns a failure status (the caller then takes the asynchronous path); none waits for another CPU. The x86-64 twins of the same routines were **executed** natively ([`x86_64/6-std-systems-net-db-crypto-science-backend-devtools-graphs.md`](x86_64/6-std-systems-net-db-crypto-science-backend-devtools-graphs.md) 6.22); these AArch64 and RISC-V forms are **assembled only** (clang 21.1.8 integrated assembler, `aarch64-linux-gnu` with `-march=armv8-a` for the LL/SC and privileged blocks and `-march=armv8.1-a` for the LSE block; `riscv64-linux-gnu` `rv64gc`), **not run on the host** (no AArch64 or RISC-V hardware or emulator). Spot encodings read back with `llvm-objdump`: `casal x3, x2, [x0]` = `0xc8e3fc02`, `ldaddal x1, x2, [x0]` = `0xf8e10002`, `swpal xzr, x0, [x1]` = `0xf8ff8020`, RISC-V `lr.d.aq a2, (a0)` = `0x1405362f`, `amoadd.w.aqrl a2, a1, (a0)` = `0x06b5262f`. Argument and result registers follow AAPCS64 (`x0..x7`) and the RISC-V calling convention (`a0..a7`).

LL/SC (ARMv8.0, no LSE): one attempt reports a lost reservation as a failed attempt; the bounded increment is a constrained loop (only register arithmetic between `ldxr` and `stxr`); the dependency counter is a bounded-in-practice LL/SC loop (lock-free; with `FEAT_LSE` use the `ldaddal` form below, which is wait-free).

```gas
// r0s_cas64_llsc(x0 = word*, x1 = expected, x2 = desired) -> x0 = observed, w1 = 0 committed | 1 failed
// One attempt only (the gate never loops); a lost reservation is reported as a failed attempt.
r0s_cas64_llsc:
    ldaxr x3, [x0]
    cmp   x3, x1
    b.ne  .Lc_mismatch
    stlxr w4, x2, [x0]
    cbnz  w4, .Lc_lost
    mov   x0, x3
    mov   w1, #0
    ret
.Lc_mismatch:
    clrex
.Lc_lost:
    mov   x0, x3
    mov   w1, #1
    ret

// r0s_cas_inc_bounded_llsc(x0 = word*, w1 = max_tries) -> x0 = old value, w1 = 0 committed | 1 bound hit
// Constrained loop: only register arithmetic between ldxr and stxr.
r0s_cas_inc_bounded_llsc:
.Lci_retry:
    ldxr  x2, [x0]
    add   x3, x2, #1
    stxr  w4, x3, [x0]
    cbz   w4, .Lci_ok
    subs  w1, w1, #1
    b.ne  .Lci_retry
    mov   w1, #1
    ret
.Lci_ok:
    mov   x0, x2
    mov   w1, #0
    ret

// r0s_dep_arrive_llsc(x0 = counter32*) -> w0 = 1 last arriver | 0 more outstanding | 2 over-arrival
r0s_dep_arrive_llsc:
.Lda_retry:
    ldaxr w1, [x0]
    sub   w2, w1, #1
    stlxr w3, w2, [x0]
    cbnz  w3, .Lda_retry
    cmp   w1, #1
    b.eq  .Lda_last
    b.gt  .Lda_more
    mov   w0, #2
    ret
.Lda_last:
    mov   w0, #1
    ret
.Lda_more:
    mov   w0, #0
    ret
```

LSE (`FEAT_LSE`, ARMv8.1): single-instruction commits. The seqlock writer adds `dmb ishst` after publishing the odd value (the Linux `smp_wmb` after the increment) so that the payload stores cannot become visible before it; the reader orders its payload loads before the second sequence load with `dmb ishld`; the ring publishes the payload with a release store (`stlr`) and reads the cell sequence with an acquire load (`ldar`).

```gas
// r0s_cas64_lse(x0 = word*, x1 = expected, x2 = desired) -> x0 = observed (committed iff x0 == x1)
r0s_cas64_lse:
    mov    x3, x1
    casal  x3, x2, [x0]
    mov    x0, x3
    ret

// r0s_cas128_lse(x0 = 16-byte aligned word*, x1 = expected[2]*, x2 = desired[2]*) -> w0 = 1 committed | 0 failed; expected[] = observed
r0s_cas128_lse:
    ldp    x4, x5, [x1]
    mov    x6, x4
    mov    x7, x5
    ldp    x8, x9, [x2]
    caspal x4, x5, x8, x9, [x0]
    stp    x4, x5, [x1]
    eor    x6, x6, x4
    eor    x7, x7, x5
    orr    x6, x6, x7
    cmp    x6, #0
    cset   w0, eq
    ret

// r0s_counter_add_lse(x0 = ctr*, x1 = delta) -> x0 = old value (wait-free)
r0s_counter_add_lse:
    ldaddal x1, x2, [x0]
    mov    x0, x2
    ret

// r0s_dep_arrive_lse(x0 = counter32*) -> w0 = 1 last arriver | 0 more outstanding | 2 over-arrival
r0s_dep_arrive_lse:
    mov    w1, #-1
    ldaddal w1, w2, [x0]
    cmp    w2, #1
    b.eq   .Lla_last
    b.gt   .Lla_more
    mov    w0, #2
    ret
.Lla_last:
    mov    w0, #1
    ret
.Lla_more:
    mov    w0, #0
    ret

// r0s_mailbox_post_lse(x0 = slot*, x1 = msg != 0) -> x0 = 0 posted | observed non-zero (slot full)
r0s_mailbox_post_lse:
    mov    x2, xzr
    casal  x2, x1, [x0]
    mov    x0, x2
    ret
// r0s_mailbox_take_lse(x0 = slot*) -> x0 = message or 0
r0s_mailbox_take_lse:
    mov    x1, x0
    swpal  xzr, x0, [x1]
    ret

// r0s_seq_write_begin_lse(x0 = seq*) -> w0 = 1 odd value published | 0 another writer is active
r0s_seq_write_begin_lse:
    ldr    x1, [x0]
    tbnz   x1, #0, .Lsw_busy
    add    x2, x1, #1
    mov    x3, x1
    casal  x3, x2, [x0]
    cmp    x3, x1
    cset   w0, eq
    dmb    ishst                 // odd value is visible before any data store (Linux smp_wmb after the increment)
    ret
.Lsw_busy:
    mov    w0, #0
    ret
// r0s_seq_write_end(x0 = seq*): even value, release store orders every data store before it
r0s_seq_write_end:
    ldr    x1, [x0]
    add    x1, x1, #1
    stlr   x1, [x0]
    ret
// r0s_seq_read2(x0 = seq*, x1 = data[2]*, x2 = out[2]*, w3 = max_tries) -> w0 = 0 consistent | 1 bound hit
r0s_seq_read2:
.Lsr_retry:
    ldar   x4, [x0]
    tbnz   x4, #0, .Lsr_again
    ldp    x5, x6, [x1]
    dmb    ishld                 // data loads complete before the second sequence load
    ldr    x7, [x0]
    cmp    x4, x7
    b.ne   .Lsr_again
    stp    x5, x6, [x2]
    mov    w0, #0
    ret
.Lsr_again:
    yield
    subs   w3, w3, #1
    b.ne   .Lsr_retry
    mov    w0, #1
    ret

// r0s_ring_push_lse(x0 = ring*, x1 = value, w2 = max_tries) -> w0 = 0 ok | 1 full | 2 bound hit
// ring: enq @0, deq @64, mask @128, cells* @136; cell = { u64 seq; u64 data }; the pop side mirrors this with seq - (pos + 1)
r0s_ring_push_lse:
    ldr    x8, [x0, #128]
    ldr    x9, [x0, #136]
    ldr    x3, [x0]
.Lpu_retry:
    and    x4, x3, x8
    add    x4, x9, x4, lsl #4
    ldar   x5, [x4]              // acquire: pairs with the consumer's release of seq
    subs   x5, x5, x3
    b.eq   .Lpu_claim
    b.mi   .Lpu_full
    ldr    x3, [x0]
    b      .Lpu_spent
.Lpu_claim:
    add    x6, x3, #1
    mov    x7, x3
    cas    x7, x6, [x0]          // claim position; relaxed: positions carry no data
    cmp    x7, x3
    b.eq   .Lpu_commit
    mov    x3, x7
.Lpu_spent:
    subs   w2, w2, #1
    b.ne   .Lpu_retry
    mov    w0, #2
    ret
.Lpu_commit:
    str    x1, [x4, #8]
    add    x6, x3, #1
    stlr   x6, [x4]              // release: payload before seq
    mov    w0, #0
    ret
.Lpu_full:
    mov    w0, #1
    ret
```

EL1-only forms: bounded masking that returns the previous `DAIF`, the inner-shareable TLB invalidation (hardware broadcast: no IPI, the `dsb ish` is the completion barrier of the asynchronous shootdown ticket), the wake hint and the idle `wfe` (idle loop only, never inside a gate). They fault at EL0 and were assembled only.

```gas
// EL1 only: assembled, not run on the host
r0s_irq_save:                    // bounded O(1)-instruction critical section: returns the previous DAIF value
    mrs    x0, daif
    msr    daifset, #2           // mask IRQ (I bit)
    ret
r0s_irq_restore:                 // x0 = value returned by r0s_irq_save
    msr    daif, x0
    ret
r0s_tlb_shootdown_commit:        // x0 = (asid << 48) | (va >> 12); inner-shareable broadcast, no IPI
    dsb    ishst                 // page-table store is visible before the invalidate
    tlbi   vae1is, x0
    dsb    ish                   // invalidate complete in the inner-shareable domain
    isb
    ret
r0s_event_signal:                // wake hint for cores parked in the idle loop; never part of a synchronizer
    dsb    ishst
    sev
    ret
r0s_idle_once:                   // idle loop only, outside every gate; wfe returns on any event, interrupt or spurious wake
    wfe
    ret
```

RISC-V (`rv64gc`): the bounded increment is a constrained LR/SC loop (at most 16 instructions, only simple integer instructions between `lr` and `sc`, so the architecture guarantees eventual success of an uncontended-enough loop; the retry bound still applies), the dependency counter and the mailbox take are single AMOs, there is no 128-bit CAS in the base ISA (Zacas `amocas.q` where present, else a packed `{index, generation}` word), and the S-mode forms mask `sstatus.SIE`. `wfi` may be a no-op and is idle-loop only. Remote TLB invalidation is an SBI RFENCE call (`ecall`), not shown.

```gas
# r0s_cas_inc_bounded_rv(a0 = word*, a1 = max_tries) -> a0 = old value, a1 = 0 committed | 1 bound hit
r0s_cas_inc_bounded_rv:
1:  lr.d.aq  a2, (a0)
    addi     a3, a2, 1
    sc.d.rl  a4, a3, (a0)
    beqz     a4, 2f
    addi     a1, a1, -1
    bnez     a1, 1b
    li       a1, 1
    ret
2:  mv       a0, a2
    li       a1, 0
    ret
# r0s_dep_arrive_rv(a0 = counter32*) -> a0 = 1 last arriver | 0 more outstanding | 2 over-arrival
r0s_dep_arrive_rv:
    li       a1, -1
    amoadd.w.aqrl a2, a1, (a0)
    li       a3, 1
    beq      a2, a3, 3f
    bgt      a2, a3, 4f
    li       a0, 2
    ret
3:  li       a0, 1
    ret
4:  li       a0, 0
    ret
# r0s_mailbox_take_rv(a0 = slot*) -> a0 = message or 0
r0s_mailbox_take_rv:
    amoswap.d.aqrl a0, zero, (a0)
    ret
# r0s_seq_read_check_rv(a0 = seq*, a1 = expected even value) -> a0 = 1 unchanged | 0 changed
r0s_seq_read_check_rv:
    fence    r, r
    ld       a2, 0(a0)
    xor      a0, a2, a1
    seqz     a0, a0
    ret
# S-mode only: assembled, not run on the host
r0s_irq_save_rv:                 # clears sstatus.SIE (bit 1), returns the old sstatus
    csrrci   a0, sstatus, 2
    ret
r0s_irq_restore_rv:              # a0 = old sstatus: restores SIE only
    andi     a0, a0, 2
    csrs     sstatus, a0
    ret
r0s_remote_fence_rv:             # local TLB flush for one address; remote harts need SBI RFENCE (ecall), not run here
    sfence.vma a0, zero
    ret
r0s_idle_once_rv:
    wfi
    ret
```

Obligations when these forms are first run (pass criteria, in addition to Section 8.5): the MP litmus test with plain accesses must show the stale-data outcome on AArch64 and never with the `ldar`/`stlr` forms above; the seqlock reader must never accept a torn pair with the barriers shown and must be able to accept one if `dmb ishld` is removed; every `stxr`/`sc` failure injected at random must leave each bounded routine inside its bound.

---

# 4. NEON, CRYPTO EXTENSIONS, SVE2 & SME ACCELERATION

## 4.1 Feature Detection (Linux and Darwin)

| ISA level | Linux (`getauxval`) | Direct (`mrs`, needs `HWCAP_CPUID` bit 11 emulation) | Darwin (`sysctlbyname`) |
| :--- | :--- | :--- | :--- |
| FP / ASIMD (NEON) | `AT_HWCAP` bit 0 / bit 1 | `ID_AA64PFR0_EL1.FP/AdvSIMD` | always present |
| AES / PMULL / SHA1 / SHA2 | `AT_HWCAP` bits 3 / 4 / 5 / 6 | `ID_AA64ISAR0_EL1` | `hw.optional.arm.FEAT_AES`, `..FEAT_PMULL`, `..FEAT_SHA256` (all M1+) |
| CRC32 | `AT_HWCAP` bit 7 | `ID_AA64ISAR0_EL1.CRC32` | `hw.optional.armv8_crc32` |
| LSE atomics (`casal`, `ldadd`, `swp`, `casp`) | `AT_HWCAP` bit 8 (`ATOMICS`) | `ID_AA64ISAR0_EL1.Atomic` | `hw.optional.arm.FEAT_LSE` |
| FEAT_LSE2 (unaligned atomics) | `AT_HWCAP` bit 25 (`USCAT`) | `ID_AA64MMFR2_EL1.AT` | n/a |
| DotProd (`sdot`/`udot`) | `AT_HWCAP` bit 20 (`ASIMDDP`) | `ID_AA64ISAR0_EL1.DP` | `hw.optional.arm.FEAT_DotProd` |
| SVE | `AT_HWCAP` bit 22 | `ID_AA64PFR0_EL1.SVE` | not implemented on Apple silicon |
| SVE2 | `AT_HWCAP2` bit 1 | `ID_AA64ZFR0_EL1.SVEver` | not implemented on Apple silicon |
| BF16 / I8MM | `AT_HWCAP2` bits 14 / 13 | `ID_AA64ISAR1_EL1` | `hw.optional.arm.FEAT_BF16`, `..FEAT_I8MM` |
| BTI / MTE | `AT_HWCAP2` bits 17 / 18 | `ID_AA64PFR1_EL1` | n/a |
| **SME** (streaming SVE + `ZA`) | `AT_HWCAP2` bit 23 | `ID_AA64PFR1_EL1.SME` | `hw.optional.arm.FEAT_SME`, `..FEAT_SME2` (Apple M4 family) |
| SME2 | `AT_HWCAP2` bit 37 on kernels that extended HWCAP2 to 64 bits; otherwise `ID_AA64PFR1_EL1.SME == 2` | | `hw.optional.arm.FEAT_SME2` |
| Vector length | `rdvl x0, #1` (bytes), `prctl(PR_SVE_GET_VL = 51)` / `PR_SVE_SET_VL = 50` | | |
| Streaming vector length (`SVL`) | `rdsvl x0, #1` (bytes, only legal when `FEAT_SME`), `prctl(PR_SME_GET_VL = 64)` / `PR_SME_SET_VL = 63` | | Apple M4: `SVL` = 512 bits |

`AT_HWCAP` = 16, `AT_HWCAP2` = 26 in the auxiliary vector; `AT_PAGESZ` = 6; `AT_HWCAP2` bit assignments above are the Linux `arch/arm64/include/uapi/asm/hwcap.h` values (`HWCAP2_SVE2 = 1<<1`, `HWCAP2_SME = 1<<23`, `HWCAP2_BTI = 1<<17`, `HWCAP2_MTE = 1<<18`, `HWCAP2_I8MM = 1<<13`, `HWCAP2_BF16 = 1<<14`).

```vetra
# Stage-2+ ISA selection from the auxiliary vector. Pure value logic: no I/O, deterministic.
$struct: Aarch64Caps {
    bool neon;
    bool crc32;
    bool sha2;
    bool lse;
    bool dotprod;
    bool sve2;
    bool sme;
    bool bf16;
    bool i8mm;
}

$fn:"decode_aarch64_caps"(uint64 hwcap, uint64 hwcap2) -> Aarch64Caps {
    $var: Aarch64Caps caps <- Aarch64Caps {
        neon:    (hwcap  & 0x0000_0002) != 0,
        crc32:   (hwcap  & 0x0000_0080) != 0,
        sha2:    (hwcap  & 0x0000_0040) != 0,
        lse:     (hwcap  & 0x0000_0100) != 0,
        dotprod: (hwcap  & 0x0010_0000) != 0,
        sve2:    (hwcap2 & 0x0000_0002) != 0,
        sme:     (hwcap2 & 0x0080_0000) != 0,
        bf16:    (hwcap2 & 0x0000_4000) != 0,
        i8mm:    (hwcap2 & 0x0000_2000) != 0
    };
    $ret caps;
}

$fn:"select_arm64_matmul_isa"(Aarch64Caps caps) -> str {
    if (caps.sme)  { $ret "sme_bfmopa"; }        # outer-product tiles in ZA, Section 4.5
    if (caps.sve2) { $ret "sve2"; }              # vector-length-agnostic loops, Section 4.4
    if (caps.bf16 && caps.neon) { $ret "neon_bfmmla"; }
    $ret "neon_asimd";                           # 128-bit baseline (fmla by element, Section 4.2)
}

$test: "caps_match_linux_hwcap_bits" {
    $var: Aarch64Caps c <- decode_aarch64_caps(0x0000_01C3, 0x0080_0002);   # FP|ASIMD|SHA2|CRC32|ATOMICS ; SVE2|SME
    assert_true(c.neon && c.crc32 && c.sha2 && c.lse && c.sve2 && c.sme, "all decoded capability bits set");
    assert_eq(select_arm64_matmul_isa(c), "sme_bfmopa");
    assert_eq(select_arm64_matmul_isa(decode_aarch64_caps(0x0000_0003, 0x0)), "neon_asimd");
}
```

## 4.2 NEON Baseline Micro-Kernel (Stage-2 floor; every A64 core has it)

`C[4x4] += A_packed[K][4] * B_packed[K][4]` with `fmla` by element; the loop is fully register-resident (16 accumulators are `V16..V19`, 4 lanes each):

```gas
// x0 = A (K x 4 f32, column-packed), x1 = B (K x 4 f32, row-packed), x2 = C (4x4 f32, column-major), x3 = K (>0)
neon_gemm_4x4_f32:
    movi v16.4s, #0
    movi v17.4s, #0
    movi v18.4s, #0
    movi v19.4s, #0
.Lk4:
    ld1  {v0.4s}, [x0], #16          // A[k][0..3]
    ld1  {v1.4s}, [x1], #16          // B[k][0..3]
    fmla v16.4s, v0.4s, v1.s[0]      // C[:,0] += A[k][:] * B[k][0]
    fmla v17.4s, v0.4s, v1.s[1]
    fmla v18.4s, v0.4s, v1.s[2]
    fmla v19.4s, v0.4s, v1.s[3]
    subs x3, x3, #1
    b.ne .Lk4
    ld1  {v4.4s-v7.4s}, [x2]
    fadd v16.4s, v16.4s, v4.4s
    fadd v17.4s, v17.4s, v5.4s
    fadd v18.4s, v18.4s, v6.4s
    fadd v19.4s, v19.4s, v7.4s
    st1  {v16.4s-v19.4s}, [x2]
    ret
```

Execution class: `ASYNC` at the Vetra API level (`$std::linalg_vm` GEMM returns a `$handle[Mat]`); the kernel itself is a leaf with no gates. Numerics: `fmla` is a fused multiply-add (single rounding), so results differ in the last ulp from `fmul`+`fadd` on other targets; the golden-test tolerance is in `engines/testing-and-benchmarking.md`.

## 4.3 SHA-256 and CRC32C for the Stage-2 == Stage-3 Gate

The self-hosting verification hashes two multi-megabyte binaries; on A64 with `FEAT_SHA256` (`AT_HWCAP` bit 6, all Apple silicon) the compression function runs on the crypto extension, otherwise on a scalar path in `bootstrap_compiler.vtra`. Both produce identical digests (the digest is part of the attestation seal, `ERR_BOOT_016`).

```gas
// One 4-round group of SHA-256 with message-schedule extension. State: v0 = ABCD, v1 = EFGH.
// m0..m3 = W[t..t+3], W[t+4..t+7], W[t+8..t+11], W[t+12..t+15]; kreg = K[t..t+3].
// In-place: m0 becomes W[t+16..t+19]; callers rotate (m0,m1,m2,m3) -> (m1,m2,m3,m0) each group.
.macro sha256_group m0, m1, m2, m3, kreg
    add       v18.4s, \m0\().4s, \kreg\().4s     // W + K
    mov       v19.16b, v0.16b                    // save ABCD for sha256h2
    sha256su0 \m0\().4s, \m1\().4s
    sha256h   q0, q1, v18.4s                     // ABCD <- 4 rounds
    sha256h2  q1, q19, v18.4s                    // EFGH <- 4 rounds
    sha256su1 \m0\().4s, \m2\().4s, \m3\().4s
.endm

// CRC32C (Castagnoli) over 8 bytes per instruction, used by the $vmem ECC scrubber's CRC32C lane (FEAT_CRC32)
crc32c_update_u64:                                // w0 = crc, x1 = data word
    crc32cx w0, w0, x1
    ret
```

Rounds 48..63 use the same group *without* `su0`/`su1` (the schedule is finished). The scalar fallback follows FIPS 180-4 Section 6.2.2 exactly; `ror`, `bic`-free `Ch`/`Maj` forms use `orn`/`eor`/`and`, 64 rounds, zero allocation.

## 4.4 SVE2 Vector-Length-Agnostic Loops (hardware lengths 128..2048 bits)

SVE code never hard-codes the vector length: loop counters advance by `incw`/`incb` and tails are handled by predicates, so one binary runs on 128-bit (Neoverse N2 class), 256-bit (Neoverse V1) and 512-bit (A64FX) hardware.

```gas
// y[i] += a * x[i]   (f32).  x0 = n, x1 = x, x2 = y, s0 = a      [AAPCS64: a arrives in s0]
sve_saxpy_f32:
    dup    z0.s, z0.s[0]               // broadcast a
    mov    x3, #0
    whilelt p0.s, x3, x0               // p0 = lanes with i < n
1:  ld1w   {z1.s}, p0/z, [x1, x3, lsl #2]
    ld1w   {z2.s}, p0/z, [x2, x3, lsl #2]
    fmla   z2.s, p0/m, z1.s, z0.s
    st1w   {z2.s}, p0, [x2, x3, lsl #2]
    incw   x3                          // x3 += VL/32
    whilelt p0.s, x3, x0
    b.first 1b                         // alias of b.mi: first lane still active
    ret

// SVE2 MATCH: find the first byte of src[0..n) equal to any of 16 delimiter bytes (used by the Stage-2 SIMD lexer).
// x0 = src, x1 = n, x4 = pointer to 16 delimiter bytes.  Returns x0 = index of first match, or n.
sve2_find_delim:
    mov    x2, #0
    ptrue  p3.b
    ld1rqb {z1.b}, p3/z, [x4]          // 16 delimiters replicated into every 128-bit segment
    whilelt p0.b, x2, x1
1:  ld1b   {z0.b}, p0/z, [x0, x2]
    match  p1.b, p0/z, z0.b, z1.b      // per-segment "equals any of" (SVE2)
    b.ne   2f                          // Z clear => at least one active lane matched
    incb   x2
    whilelt p0.b, x2, x1
    b.first 1b
    mov    x0, x1                      // no match
    ret
2:  brkb   p2.b, p0/z, p1.b            // lanes strictly before the first match
    cntp   x3, p0, p2.b
    add    x0, x2, x3
    ret
```

SVE2-specific instructions Vetra uses beyond SVE1: `match`/`nmatch` (lexers, delimiter scans), `histcnt`/`histseg` (histograms for `$std::compress`), `bdep`/`bext`/`bgrp` (bit permutation: Vetra `$bits` gather/scatter), `eor3`/`bcax` (3-input XOR for ChaCha/Keccak), `tbl2`/`tbx` (two-register permutes), `smlalb/smlalt` widening multiply-adds (quantised INT8 GEMM), `sdot`/`udot` indexed variants, `pmullb/pmullt` (carry-less multiply, GHASH/CRC folding), `aese/aesd/aesmc` in SVE (`FEAT_SVE_AES`).

## 4.5 SME: Streaming Mode, `ZA` Tiles and Outer-Product GEMM

SME adds two orthogonal PSTATE bits: **`PSTATE.SM`** (streaming SVE mode; vector length becomes `SVL`, a separately configured length, 128..2048 bits) and **`PSTATE.ZA`** (the `ZA` array is enabled). `SMSTART SM`, `SMSTART ZA` and plain `SMSTART` (both) set them; `SMSTOP` clears them. Architectural effects Vetra relies on:

- Changing `PSTATE.SM` (either direction) **zeroes `Z0..Z31`, `P0..P15`, `FFR`** (the SVE/NEON register file is not preserved across the mode change, including `D8..D15`); it does **not** touch `ZA`.
- Enabling `ZA` (`SMSTART ZA`) **zeroes `ZA`**; `SMSTOP ZA` discards its contents.
- In streaming mode, many NEON instructions are illegal (`FEAT_SME_FA64` re-enables the full A64 set); streaming code uses the SVE subset plus the SME instructions.
- Tile naming by element size: `ZA0.B` (1 tile), `ZA0-1.H` (2), `ZA0-3.S` (4), `ZA0-7.D` (8), `ZA0-15.Q` (16). Each `.S` tile is `(SVL/32) x (SVL/32)` 32-bit elements; at `SVL = 512` that is a 16x16 `f32` tile, and one `FMOPA`/`BFMOPA` performs 4,096 (`f32`) / 8,192 (widening BF16, two `k` per instruction) multiply-adds.

```gas
// -----------------------------------------------------------------------------
// SME Outer-Product Fused Matrix Accumulator Kernel (BF16 -> FP32)
// ZA0.S (SVL/32 x SVL/32 floats) += sum over k-pairs of A_pair(row) (x) B_pair(col)
// Packed layouts (host packs once; the packer is in std::linalg_vm):
//   A_packed[kp][row][2] bf16, B_packed[kp][col][2] bf16: one full halfword vector per k-pair
// x0 = A_packed, x1 = B_packed, x2 = C (row-major f32), x3 = K (even), x4 = ldc in bytes
// Execution class: ASYNC at the API (completion via $intr); the kernel body is a leaf.
// -----------------------------------------------------------------------------
tile_matmul_sme_bf16:
    stp   x29, x30, [sp, #-80]!
    mov   x29, sp
    stp   d8,  d9,  [sp, #16]          // D8..D15 are callee-saved but SMSTART zeroes them:
    stp   d10, d11, [sp, #32]          // save before the mode change, restore after SMSTOP
    stp   d12, d13, [sp, #48]
    stp   d14, d15, [sp, #64]
    lsr   x3, x3, #1                   // K -> number of k-pairs
    smstart                            // PSTATE.SM = 1, PSTATE.ZA = 1 (ZA zeroed)
    zero  {za}                         // explicit: do not depend on the implicit zeroing
    ptrue p0.h                         // all halfword lanes for the loads
    ptrue p1.s                         // all word lanes for the stores
1:  ld1h  {z0.h}, p0/z, [x0]
    ld1h  {z1.h}, p0/z, [x1]
    addvl x0, x0, #1                   // advance by one streaming vector (SVL bytes)
    addvl x1, x1, #1
    bfmopa za0.s, p0/m, p0/m, z0.h, z1.h
    subs  x3, x3, #1
    b.ne  1b
    cntw  x5                           // rows = SVL/32 (streaming vector length in words)
    mov   w12, #0                      // slice index register must be w12..w15
2:  st1w  {za0h.s[w12, 0]}, p1, [x2]   // store horizontal slice (row) w12 of tile ZA0.S
    add   x2, x2, x4
    add   w12, w12, #1
    cmp   w12, w5
    b.lo  2b
    smstop                             // PSTATE.SM = 0, PSTATE.ZA = 0
    ldp   d14, d15, [sp, #64]
    ldp   d12, d13, [sp, #48]
    ldp   d10, d11, [sp, #32]
    ldp   d8,  d9,  [sp, #16]
    ldp   x29, x30, [sp], #80
    ret

// Non-widening FP32 and INT8 variants differ only in the outer-product instruction and the packing factor:
//   fmopa  za0.s, p0/m, p0/m, z0.s, z1.s          // f32 x f32 -> f32 (1 k per step)
//   fmopa  za0.s, p0/m, p0/m, z0.h, z1.h          // f16 x f16 -> f32 (widening, 2 k per step)
//   smopa  za0.s, p0/m, p0/m, z0.b, z1.b          // s8  x s8  -> s32 (4 k per step)
//   umopa  za0.s, p0/m, p0/m, z0.b, z1.b          // u8  x u8  -> u32
```

## 4.6 SME ABI Obligations (what `vetrac` guarantees around `SMSTART`/`SMSTOP`)

| Concern | Rule |
| :--- | :--- |
| Streaming attribute | a Vetra kernel that executes in streaming mode is compiled `streaming`; one that works in either mode is `streaming-compatible` (reads `SVCR` via `mrs x, s3_3_c4_c2_2` first and branches); callers of a `streaming` function enter/leave `SM` around the call |
| Vector state across the mode change | caller spills live `V8..V15` (low halves) and any live `Z`/`P` registers *before* `SMSTART SM`/`SMSTOP SM`; values are gone afterwards |
| `ZA` ownership and lazy save | a function that uses `ZA` and may call a function that also uses `ZA` sets up a 16-byte **ZA save buffer descriptor** in `TPIDR2_EL0` (`{za_save_buffer ptr, num_za_save_slices u16, ...}`); a callee that wants `ZA` first checks `TPIDR2_EL0 != 0`, then saves `ZA` to the buffer (`str za[w12, 0], [x]` loop) and clears `TPIDR2_EL0` (the *commit-lazy-save* routine, `__arm_tpidr2_save` in the Arm SME ABI); the caller restores on return if `TPIDR2_EL0 == 0` |
| Signals / context switch | the kernel saves `SM`, `ZA` and `SVL`-dependent state in the signal frame (`ZA_MAGIC`), so no Vetra action is needed beyond using `sigaltstack` large enough (`> MINSIGSTKSZ` + `SVL^2` bytes for `ZA`) |
| Vector length | `SVL` is fixed per process by `prctl(PR_SME_SET_VL)` (default = kernel maximum for the *current* cluster); Vetra stores `SVL` in `$vmem` tile metadata and refuses to resume a checkpoint on a host with a different `SVL` unless the tiles are re-packed (`ERR_VMEM_CKPT_*` family, E8314 context) |
| Interrupt/trap interaction | the top-half ISR (Section 3.5) never uses `SM`/`ZA`; the OS saves/restores them lazily |

## 4.7 BF16 and INT8 Matrix-Multiply Extensions (non-SME cores)

| Feature | Instruction | Effect | Use in Vetra |
| :--- | :--- | :--- | :--- |
| `FEAT_BF16` | `bfmmla v0.4s, v1.8h, v2.8h` | `2x4 (bf16) * 4x2 (bf16) -> 2x2 f32` accumulate per 128-bit segment | NEON BF16 GEMM on Neoverse N2/V1, Graviton3 |
| `FEAT_BF16` | `bfdot v0.4s, v1.8h, v2.8h`, `bfcvt h0, s0` / `bfcvtn` | pair dot-product / round-to-nearest-even convert | AMP `bf16` casts (`$std::dl::data`) |
| `FEAT_I8MM` | `smmla`/`ummla`/`usmmla v0.4s, v1.16b, v2.16b` | `2x8 (i8) * 8x2 (i8) -> 2x2 i32` | INT8/INT4 quantised inference (`$std::quant`) |
| `FEAT_DotProd` | `sdot v0.4s, v1.16b, v2.16b` (and by-element form) | four `i8` MACs per 32-bit lane | `$std::quant` AVX-512 VNNI parity |
| `FEAT_FP16` | `fmla v0.8h, ...`, `fcvtl`/`fcvtn` | native half-precision arithmetic | FP16 inference |
| `FEAT_FHM` | `fmlal`/`fmlsl` | widening f16 -> f32 FMA | AMP accumulation |
| `FEAT_FRINTTS` | `frint32z`, `frint64x` | round to int32/int64 range | `bit_cast`/`as` float-to-int saturation paths |

## 4.8 Elementary-function kernels on NEON and SVE (`exp`, `log`, `sin`, `cos`) -- mapping table and snippets

- **NOTE (status)**: **not executed on the host.** The build host is x86-64 and has no AArch64 emulator or hardware. The two fences below were assembled with clang's integrated assembler (`clang --target=aarch64-linux-gnu -march=armv9-a+sve2 -c`), which checks syntax and encodings only; every mnemonic of the mapping table was assembled the same way. Nothing in this section was run, so no accuracy figure is claimed for AArch64 here (PENDING CONVENTION ARM-VK-1). The measured numbers (accuracy, width identity) belong to the x86-64 execution of the **same operation sequence** ([`x86_64/5-std-math-mldl-advmath.md`](x86_64/5-std-math-mldl-advmath.md) Section 5.11); the claim for AArch64 is a derivation: every instruction below is an IEEE-754 exact operation (fused `fmla`, `fadd`, `fmul`, `fdiv`, `fsqrt`, `frintn`) or an integer operation, so the same sequence gives the same bits.
- **NOTE (normative text)**: operation sequences, constants and coefficient tables are those of [`../std/math/std-math-library.md`](../std/math/std-math-library.md) Section 10 (FUSED profile, Horner, `log` interval `[3/4, 3/2)`, lane-count independence 10.9). This section only maps them to instructions.
- **NOTE (environment)**: `FPCR.FZ = 0` (no flush of denormal results), `FPCR.FIZ = 0` and `FPCR.AH = 0` (FEAT_AFP alternate behaviours off), `FPCR.RMode = RN`; `FPCR.DN` may be either (NaN payloads are not part of the contract). Estimate instructions (`frecpe`, `frsqrte`, 8-bit estimates) are **not** used in the strict tier.

| Operation (value to produce) | NEON (`f64x2`) | SVE / SVE2 (vector-length agnostic, predicate `p0`) | Notes |
| :--- | :--- | :--- | :--- |
| `fma(a, b, c)`, `c - a*b` | `fmla vd.2d, vn.2d, vm.2d` (`vd += vn*vm`), `fmls` (`vd -= vn*vm`) | `fmla`/`fmls` (accumulator form), `fmad` (`zdn = zdn*zm + za`), `fmsb` | the accumulator is the destination, so a Horner step `acc*r + c` is `fmad` on SVE and `mov v3, c; fmla v3, acc, r; mov acc, v3` on NEON; `movprfx` removes the copy on SVE |
| `rint` to nearest even | `frintn vd.2d, vn.2d` | `frintn zd.d, p0/m, zn.d` | independent of `FPCR.RMode` |
| `k = (int64) kd` | `fcvtzs vd.2d, vn.2d` (or `fcvtns`, nearest even) | `fcvtzs zd.d, p0/m, zn.d` | `kd` is already an integer, both are exact |
| `p * 2^k` | `shl`/`add`/`sshr .2d` to build `2^k1`, `2^k2`, then two `fmul` | `fscale zdn.d, p0/m, zdn.d, zm.d` (one operation) | NEON has no scale instruction; the two-multiplication form is bit-identical to `vscalefpd` and `fscale` |
| `log` reduction `(k, m)` | `sub vd.2d, vx, vc` (bits of `0.75`), `ushr #52`, `eor`/`sub` sign extension or `sshr`, `and` mantissa mask, `add` | the same with `lsr`/`asr z.d`; SVE2 `flogb zd.d, p0/m, zn.d` returns `floor(log2 x)` | the interval `[3/4, 3/2)` is fixed by the integer path; `flogb` alone cannot produce `m` |
| compare and select | `fcmgt`, `fcmge`, `fcmeq`, `fcmlt` + `bsl`/`bit`/`bif` | `fcmgt pd.d, p0/z, zn.d, zm.d` + `sel zd.d, pg, zn.d, zm.d` | unordered compares are false, as on x86 `cmp...pd` ordered predicates |
| clamp that keeps `NaN` | `fmax`/`fmin` (propagate `NaN`) | `fmax`/`fmin zdn.d, p0/m, zdn.d, zm.d` | **never** `fmaxnm`/`fminnm` (they return the number and drop the `NaN`); x86 `maxpd`/`minpd` keep `NaN` by operand order, a different mechanism with the same effect |
| `div`, `sqrt` | `fdiv`, `fsqrt` (correctly rounded) | `fdiv`, `fsqrt` | not `frecpe`/`frsqrte` + `frecps`/`frsqrts` |
| lane flag to scalar | `umaxv`/`addv` over the compare mask, `fmov x, d` | `cntp x, p0, pg.d` / `ptest` | for the Payne-Hanek lanes |
| link register | save `x30` before any `bl` (`stp x29, x30, [sp, #-16]!`) | same | leaf kernels need nothing; a routine that calls another with `bl` and returns with `ret` without saving `x30` returns into itself |

NEON `f64x2` `exp` (all steps of math spec 10.5: clamp, `kd`, two-constant remainder with its error `rl`, degree-9 Horner, Fast2Sum, two-multiplication scaling). Constants are 16-byte vectors (the same pattern twice) so each is one `ldr q`.

```gas
vetra_exp_f64x2:                          // x0 = src (2 x f64), x1 = dst; V0-V7 and V16-V19 are caller-saved
    adrp  x2, vetra_kn_exp
    add   x2, x2, :lo12:vetra_kn_exp
    ldr   q0, [x0]
    ldr   q1, [x2, #32]
    fmax  v0.2d, v0.2d, v1.2d   // FMAX propagates NaN (FMAXNM would drop it)
    ldr   q1, [x2, #16]
    fmin  v0.2d, v0.2d, v1.2d
    ldr   q1, [x2, #48]
    fmul  v1.2d, v0.2d, v1.2d   // t = x*log2(e)
    frintn v1.2d, v1.2d   // kd = rint(t), round to nearest even regardless of FPCR.RMode
    fcvtzs v2.2d, v1.2d   // k as int64 (kd is already an integer)
    ldr   q3, [x2, #64]
    mov   v4.16b, v0.16b
    fmls  v4.2d, v1.2d, v3.2d   // rh = x - kd*ln2_hi (fused, exact)
    ldr   q3, [x2, #80]
    mov   v5.16b, v4.16b
    fmls  v5.2d, v1.2d, v3.2d   // r = rh - kd*ln2_lo
    fsub  v6.2d, v4.2d, v5.2d
    fmls  v6.2d, v1.2d, v3.2d   // rl = (rh - r) - kd*ln2_lo
    ldr   q7, [x2, #240]
    ldr   q3, [x2, #224]
    fmla  v3.2d, v7.2d, v5.2d   // v3 = q8 + acc*r (FMLA adds into its destination)
    mov   v7.16b, v3.16b
    ldr   q3, [x2, #208]
    fmla  v3.2d, v7.2d, v5.2d   // v3 = q7 + acc*r (FMLA adds into its destination)
    mov   v7.16b, v3.16b
    ldr   q3, [x2, #192]
    fmla  v3.2d, v7.2d, v5.2d   // v3 = q6 + acc*r (FMLA adds into its destination)
    mov   v7.16b, v3.16b
    ldr   q3, [x2, #176]
    fmla  v3.2d, v7.2d, v5.2d   // v3 = q5 + acc*r (FMLA adds into its destination)
    mov   v7.16b, v3.16b
    ldr   q3, [x2, #160]
    fmla  v3.2d, v7.2d, v5.2d   // v3 = q4 + acc*r (FMLA adds into its destination)
    mov   v7.16b, v3.16b
    ldr   q3, [x2, #144]
    fmla  v3.2d, v7.2d, v5.2d   // v3 = q3 + acc*r (FMLA adds into its destination)
    mov   v7.16b, v3.16b
    ldr   q3, [x2, #128]
    fmla  v3.2d, v7.2d, v5.2d   // v3 = q2 + acc*r (FMLA adds into its destination)
    mov   v7.16b, v3.16b
    ldr   q3, [x2, #112]
    fmla  v3.2d, v7.2d, v5.2d   // v3 = q1 + acc*r (FMLA adds into its destination)
    mov   v7.16b, v3.16b
    ldr   q3, [x2, #96]
    fmla  v3.2d, v7.2d, v5.2d   // v3 = q0 + acc*r (FMLA adds into its destination)
    mov   v7.16b, v3.16b
    fmul  v16.2d, v5.2d, v5.2d   // r2
    ldr   q3, [x2, #0]
    fadd  v17.2d, v3.2d, v5.2d   // s = 1 + r
    fsub  v18.2d, v17.2d, v3.2d
    fsub  v18.2d, v5.2d, v18.2d   // err = r - (s - 1)
    mov   v19.16b, v18.16b
    fmla  v19.2d, v7.2d, v16.2d   // tail = Q*r2 + err
    fadd  v19.2d, v19.2d, v6.2d   // tail += rl
    fadd  v7.2d, v17.2d, v19.2d   // p = s + tail
    sshr  v8.2d, v2.2d, #1   // k1 = floor(k/2) (arithmetic shift)
    ldr   q3, [x2, #256]
    add   v9.2d, v8.2d, v3.2d
    shl   v9.2d, v9.2d, #52   // s1 = 2^k1
    sub   v10.2d, v2.2d, v8.2d
    add   v10.2d, v10.2d, v3.2d
    shl   v10.2d, v10.2d, #52   // s2 = 2^(k-k1)
    fmul  v7.2d, v7.2d, v9.2d   // exact
    fmul  v7.2d, v7.2d, v10.2d   // the only rounding of the scaling step
    str   q7, [x1]
    ret
.section .rodata
.balign 16
vetra_kn_exp:   // f64x2 vector constants: every entry is the same 64-bit pattern twice (one 16-byte lane pair), 16-byte stride
    .quad 0x3FF0000000000000, 0x3FF0000000000000   // +0: 1.0
    .quad 0x4086300000000000, 0x4086300000000000   // +16: clamp high
    .quad 0xC087500000000000, 0xC087500000000000   // +32: clamp low
    .quad 0x3FF71547652B82FE, 0x3FF71547652B82FE   // +48: RN(1/ln 2)
    .quad 0x3FE62E42FEFA3000, 0x3FE62E42FEFA3000   // +64: ln 2 truncated to 41 bits
    .quad 0x3D53DE6AF278ECE6, 0x3D53DE6AF278ECE6   // +80: RN(ln 2 - hi)
    .quad 0x3FE000000000000A, 0x3FE000000000000A   // +96: q0
    .quad 0x3FC55555555554FA, 0x3FC55555555554FA   // +112: q1
    .quad 0x3FA555555555088C, 0x3FA555555555088C   // +128: q2
    .quad 0x3F81111111127B9D, 0x3F81111111127B9D   // +144: q3
    .quad 0x3F56C16C184266DE, 0x3F56C16C184266DE   // +160: q4
    .quad 0x3F2A01A012A69052, 0x3F2A01A012A69052   // +176: q5
    .quad 0x3EFA0199A16DF60C, 0x3EFA0199A16DF60C   // +192: q6
    .quad 0x3EC71DF253BE4167, 0x3EC71DF253BE4167   // +208: q7
    .quad 0x3E928AD68A509E1D, 0x3E928AD68A509E1D   // +224: q8
    .quad 0x3E5AD7F77FEA9CB0, 0x3E5AD7F77FEA9CB0   // +240: q9
    .quad 1023, 1023   // +256: int64 1023
```

SVE `exp` as a vector-length-agnostic loop (`whilelt`/`b.first`, constants replicated with `ld1rd`; `fscale` replaces the two-multiplication scaling). The loop body is the same operation sequence as the NEON fence, so lanes of every vector length produce the same bits (math spec 10.9).

```gas
vetra_exp_f64_sve:                        // x0 = src, x1 = dst, x2 = element count; any vector length 128..2048 bits
    mov    x3, #0
    whilelt p0.d, x3, x2
    adrp   x4, vetra_kz_exp
    add    x4, x4, :lo12:vetra_kz_exp
.Lexp_loop:
    ld1d   {z0.d}, p0/z, [x0, x3, lsl #3]
    ld1rd  {z1.d}, p0/z, [x4, #0]   // exp_lo
    fmax   z0.d, p0/m, z0.d, z1.d   // FMAX propagates NaN (FMAXNM would drop it)
    ld1rd  {z1.d}, p0/z, [x4, #8]   // exp_hi
    fmin   z0.d, p0/m, z0.d, z1.d
    ld1rd  {z1.d}, p0/z, [x4, #16]   // log2e
    fmul   z2.d, z0.d, z1.d   // t = x*log2(e)
    frintn z2.d, p0/m, z2.d   // kd = rint(t), nearest even
    fcvtzs z4.d, p0/m, z2.d   // k (int64)
    ld1rd  {z3.d}, p0/z, [x4, #24]   // ln2_hi
    movprfx z5, z0
    fmls   z5.d, p0/m, z2.d, z3.d   // rh = x - kd*ln2_hi (fused, exact)
    ld1rd  {z3.d}, p0/z, [x4, #32]   // ln2_lo
    movprfx z6, z5
    fmls   z6.d, p0/m, z2.d, z3.d   // r = rh - kd*ln2_lo
    fsub   z7.d, z5.d, z6.d
    fmls   z7.d, p0/m, z2.d, z3.d   // rl = (rh - r) - kd*ln2_lo
    ld1rd  {z8.d}, p0/z, [x4, #120]   // q9
    ld1rd  {z9.d}, p0/z, [x4, #112]   // q8
    fmad   z8.d, p0/m, z6.d, z9.d   // acc = acc*r + q8
    ld1rd  {z9.d}, p0/z, [x4, #104]   // q7
    fmad   z8.d, p0/m, z6.d, z9.d   // acc = acc*r + q7
    ld1rd  {z9.d}, p0/z, [x4, #96]   // q6
    fmad   z8.d, p0/m, z6.d, z9.d   // acc = acc*r + q6
    ld1rd  {z9.d}, p0/z, [x4, #88]   // q5
    fmad   z8.d, p0/m, z6.d, z9.d   // acc = acc*r + q5
    ld1rd  {z9.d}, p0/z, [x4, #80]   // q4
    fmad   z8.d, p0/m, z6.d, z9.d   // acc = acc*r + q4
    ld1rd  {z9.d}, p0/z, [x4, #72]   // q3
    fmad   z8.d, p0/m, z6.d, z9.d   // acc = acc*r + q3
    ld1rd  {z9.d}, p0/z, [x4, #64]   // q2
    fmad   z8.d, p0/m, z6.d, z9.d   // acc = acc*r + q2
    ld1rd  {z9.d}, p0/z, [x4, #56]   // q1
    fmad   z8.d, p0/m, z6.d, z9.d   // acc = acc*r + q1
    ld1rd  {z9.d}, p0/z, [x4, #48]   // q0
    fmad   z8.d, p0/m, z6.d, z9.d   // acc = acc*r + q0
    fmul   z10.d, z6.d, z6.d   // r2
    ld1rd  {z11.d}, p0/z, [x4, #40]   // one
    fadd   z12.d, z11.d, z6.d   // s = 1 + r
    fsub   z13.d, z12.d, z11.d
    fsub   z13.d, z6.d, z13.d   // err = r - (s - 1)
    fmad   z8.d, p0/m, z10.d, z13.d   // tail = Q*r2 + err
    fadd   z8.d, z8.d, z7.d   // tail += rl
    fadd   z8.d, z12.d, z8.d   // p = s + tail
    fscale z8.d, p0/m, z8.d, z4.d   // p * 2^k: one correctly rounded operation (same value as the two-multiplication form)
    st1d   {z8.d}, p0, [x1, x3, lsl #3]
    incd   x3
    whilelt p0.d, x3, x2
    b.first .Lexp_loop
    ret
.section .rodata
.balign 8
vetra_kz_exp:     // scalar constants, 8-byte stride, replicated by ld1rd
    .quad 0xC087500000000000   // +0: exp_lo
    .quad 0x4086300000000000   // +8: exp_hi
    .quad 0x3FF71547652B82FE   // +16: log2e
    .quad 0x3FE62E42FEFA3000   // +24: ln2_hi
    .quad 0x3D53DE6AF278ECE6   // +32: ln2_lo
    .quad 0x3FF0000000000000   // +40: one
    .quad 0x3FE000000000000A   // +48: q0
    .quad 0x3FC55555555554FA   // +56: q1
    .quad 0x3FA555555555088C   // +64: q2
    .quad 0x3F81111111127B9D   // +72: q3
    .quad 0x3F56C16C184266DE   // +80: q4
    .quad 0x3F2A01A012A69052   // +88: q5
    .quad 0x3EFA0199A16DF60C   // +96: q6
    .quad 0x3EC71DF253BE4167   // +104: q7
    .quad 0x3E928AD68A509E1D   // +112: q8
    .quad 0x3E5AD7F77FEA9CB0   // +120: q9
```

`log` and `sincos` follow the same mapping rows (their x86-64 fences are the executed reference: [`x86_64/5-std-math-mldl-advmath.md`](x86_64/5-std-math-mldl-advmath.md) Section 5.11) and are **not** written out for AArch64 here (PENDING CONVENTION ARM-VK-2). Known pitfalls of published NEON kernels, executed or checked against the ISA: `tst v6.4s, v2.4s, v6.4s` is not an AArch64 instruction (`cmtst` is); nested `bl` without saving `x30` loops forever; `fmaxnm`/`fminnm` for the clamp loses `NaN`; `vtstq_s32`-style masks used as `bsl` selectors must be all-ones lanes (`cmtst`/`fcm*` produce them, a plain `and` does not).

---

# 5. BINARY FORMATS, UNWINDING & CODE COHERENCY

## 5.1 ELF64 AArch64 (Stage-0 minimal static executable; Stage-1+ full linker output)

Stage-0 writes the image with `$sys_write` as `Elf64_Ehdr` (64 bytes) + three `Elf64_Phdr` (56 bytes each = 168) + code, so `e_entry = 0x400000 + 232` and the first instruction is 4-byte aligned. All header fields are emitted from a read-only template:

```gas
.section .rodata
elf_header_template:
    .byte 0x7f, 0x45, 0x4c, 0x46            // EI_MAG0..3 "\x7fELF"
    .byte 2, 1, 1, 0                        // EI_CLASS=ELFCLASS64, EI_DATA=ELFDATA2LSB, EI_VERSION=1, EI_OSABI=SYSV
    .byte 0, 0, 0, 0, 0, 0, 0, 0            // EI_ABIVERSION + padding (16-byte e_ident)
    .hword 2                                // e_type = ET_EXEC (Stage-2+ PIE output uses ET_DYN = 3)
    .hword 183                              // e_machine = EM_AARCH64 (0xB7)
    .word  1                                // e_version
    .quad  0x4000E8                         // e_entry = 0x400000 + 232
    .quad  64                               // e_phoff
    .quad  0                                // e_shoff (no section headers in Stage-0 output)
    .word  0                                // e_flags (none defined for AArch64)
    .hword 64, 56, 3, 64, 0, 0              // e_ehsize, e_phentsize, e_phnum, e_shentsize, e_shnum, e_shstrndx

phdr_text:                                  // PT_LOAD, R+X, headers + code at offset 0
    .word 1, 5                              // p_type = PT_LOAD, p_flags = PF_R|PF_X
    .quad 0, 0x400000, 0x400000             // p_offset, p_vaddr, p_paddr
    .quad 0                                 // p_filesz  (patched = 232 + code_size)
    .quad 0                                 // p_memsz   (patched)
    .quad 0x10000                           // p_align = 64 KiB: valid for 4/16/64 KiB kernels
phdr_data:                                  // PT_LOAD, R+W, .data/.bss  (p_offset ≡ p_vaddr mod p_align)
    .word 1, 6
    .quad 0, 0, 0, 0, 0
    .quad 0x10000
phdr_stack:                                 // PT_GNU_STACK, RW (non-executable stack)
    .word 0x6474e551, 6
    .quad 0, 0, 0, 0, 0
    .quad 16
```

Stage-2+ ELF additions: `PT_GNU_PROPERTY` (`0x6474e553`) with `GNU_PROPERTY_AARCH64_FEATURE_1_AND` (`0xC0000000`; bit 0 BTI, bit 1 PAC), `PT_TLS` for `$routine` thread-locals (TLS descriptors `R_AARCH64_TLSDESC`), `PT_GNU_EH_FRAME` for `.eh_frame_hdr`, `PT_DYNAMIC` for PIE/shared objects. Relocation types the Stage-1+ linker resolves or emits:

| Type | Value | Meaning | Where used |
| :--- | :-: | :--- | :--- |
| `R_AARCH64_ABS64` | 257 | `S + A` (64-bit data) | static data, vtables |
| `R_AARCH64_LD_PREL_LO19` | 273 | literal pool `ldr` | constant islands |
| `R_AARCH64_ADR_PREL_LO21` | 274 | `adr` | short address forms |
| `R_AARCH64_ADR_PREL_PG_HI21` | 275 | `adrp` page delta | `adrp`+`add`/`ldr` pairs |
| `R_AARCH64_ADD_ABS_LO12_NC` | 277 | low 12 bits for `add` | pairs above |
| `R_AARCH64_LDST64_ABS_LO12_NC` | 286 | low 12 bits for 64-bit `ldr`/`str` (scaled /8) | pairs above |
| `R_AARCH64_TSTBR14` / `CONDBR19` | 279 / 280 | `tbz` / `b.cond`, `cbz` | local branches |
| `R_AARCH64_JUMP26` / `CALL26` | 282 / 283 | `b` / `bl` | direct calls, with veneers |
| `R_AARCH64_COPY`, `GLOB_DAT`, `JUMP_SLOT`, `RELATIVE` | 1024, 1025, 1026, 1027 | dynamic relocations | PIE/shared output |
| `R_AARCH64_TLS_TPREL64`, `TLSDESC`, `IRELATIVE` | 1030, 1031, 1032 | TLS and ifunc | `$routine` locals, CPU-dispatched `memcpy` |

## 5.2 Mach-O arm64 (`aarch64-apple-darwin`) and the Mandatory Ad-hoc Signature

An arm64 Mach-O that is not code-signed is killed by the kernel (`SIGKILL`, "Code Signature Invalid"). Therefore the Darwin Stage-0 must emit a **valid ad-hoc signature** itself (using `FEAT_SHA256`, present on every Apple-silicon core) and cannot delegate to an external `codesign`:

| Item | Value |
| :--- | :--- |
| `mach_header_64` | magic `0xFEEDFACF`, `cputype 0x0100000C`, `cpusubtype 0` (`ARM64_ALL`), `filetype 2` (`MH_EXECUTE`), `flags = MH_NOUNDEFS (0x1) \| MH_DYLDLINK (0x4) \| MH_TWOLEVEL (0x80) \| MH_PIE (0x200000)` |
| Load commands (minimum) | `LC_SEGMENT_64 __PAGEZERO` (vmsize `0x100000000`, no access), `LC_SEGMENT_64 __TEXT` (R+X, contains header + `__text`), `LC_SEGMENT_64 __DATA` (R+W, if any), `LC_SEGMENT_64 __LINKEDIT`, `LC_DYLD_CHAINED_FIXUPS` (`0x80000034`), `LC_DYLD_EXPORTS_TRIE` (`0x80000033`), `LC_SYMTAB` (`0x2`), `LC_DYSYMTAB` (`0xB`), `LC_LOAD_DYLINKER` (`0xE`, `/usr/lib/dyld`), `LC_UUID` (`0x1B`; **derived from the content hash**, never random, for determinism), `LC_BUILD_VERSION` (`0x32`, platform `1` macOS, minos `11.0`), `LC_MAIN` (`0x80000028`, entry offset), `LC_LOAD_DYLIB` (`0xC`, `libSystem.B.dylib`; required by dyld even for a syscall-only program), `LC_FUNCTION_STARTS` (`0x26`), `LC_CODE_SIGNATURE` (`0x1D`, last load command, points into `__LINKEDIT`) |
| Page / segment alignment | `0x4000` (16 KiB) for segment `vmaddr`/`fileoff` |
| Code signature blob | `SuperBlob` magic `0xFADE0CC0` containing one `CodeDirectory` (magic `0xFADE0C02`, `hashType 2` = SHA-256, `hashSize 32`, `pageSize` log2 `12`: one hash per 4 KiB of file up to `codeLimit`, flags `0x2` = adhoc) and optionally an empty requirements blob; all fields **big-endian** |
| Determinism | no timestamps; `LC_UUID` = first 16 bytes of SHA-256 of `__TEXT`; code directory identifier = fixed `vetra.stage0`; so `Stage 2 == Stage 3` holds for the Mach-O flavour as well |
| Fallback | `VETRA_DARWIN_LIBSYSTEM=1` builds import `_write`, `_mmap`, ... through `LC_DYLD_CHAINED_FIXUPS` (`dyld_chained_fixups_header`, `DYLD_CHAINED_PTR_64`, `imports_format 1`) instead of raw `svc #0x80` |

## 5.3 PE32+ ARM64 (Stage-2+ cross target)

`IMAGE_FILE_MACHINE_ARM64` = `0xAA64`; 4 KiB sections; the stack-argument/unwind data model is `.pdata` (`RUNTIME_FUNCTION { BeginAddress, UnwindData }`) with ARM64 packed unwind (`Flag = 1/2`, `FunctionLength`, `RegF`, `RegI`, `H`, `CR`, `FrameSize`) or `.xdata` for complex prologues. `X18` is the TEB pointer; `X29` frame chain is mandatory for ETW stack walking. No Stage-0 exists for this target (a Windows-ARM64 `vetrac` is cross-built by an already-bootstrapped Stage-2).

## 5.4 DWARF and Unwind Contract

DWARF register numbers on AArch64: `X0..X30 = 0..30`, `SP = 31`, `PC = 32`, `ELR_mode = 33`, `RA_SIGN_STATE = 34`, `P0..P15 = 48..63`, `V0..V31 = 64..95`, `Z0..Z31 = 96..127`. At function entry `CFA = SP + 0` and the return address is in `X30` (register 30). `vetrac` emits `.eh_frame` with CIE augmentation `"zR"`, code alignment factor 4, data alignment factor -8, return-address column 30, and per-function FDEs. The canonical prologue `stp x29, x30, [sp, #-16]!; mov x29, sp` yields this CFI program:

| Location after | CFI instruction |
| :--- | :--- |
| `stp x29, x30, [sp, #-16]!` | `DW_CFA_def_cfa_offset 16`, `DW_CFA_offset x29 at cfa-16`, `DW_CFA_offset x30 at cfa-8` |
| `mov x29, sp` | `DW_CFA_def_cfa_register x29` |
| epilogue `ldp x29, x30, [sp], #16` | `DW_CFA_restore x29`, `DW_CFA_restore x30`, `DW_CFA_def_cfa sp, 0` |
| `paciasp` (PAC enabled) | `DW_CFA_AARCH64_negate_ra_state` (`0x2D`): the return address in `X30` is signed until the matching `autiasp` |

Darwin uses compact unwind (`__TEXT,__unwind_info`, encoding `UNWIND_ARM64_MODE_FRAME = 0x04000000` for the canonical frame) with `.eh_frame` fallback for non-standard frames; Windows uses `.pdata`/`.xdata` (Section 5.3). Exception propagation is a Stage-2+ feature of `$std::exceptions` (zero-cost unwinding) and uses the Itanium C++ ABI personality model on ELF/Darwin.

## 5.5 Instruction/Data Cache Coherency (JIT and `$vmem` code tier)

AArch64 instruction and data caches are not coherent for self-written code; any code produced at run time (interpreter tier-up in `engines/interpreter`, the Stage-2 `vetra run` JIT, `$std::translational` stubs) must publish it with the sequence below (the equivalent of `__clear_cache`), using the line sizes in `CTR_EL0` (`DminLine = bits[19:16]`, `IminLine = bits[3:0]`, both log2 of words; `IDC = bit 28`, `DIC = bit 29` allow skipping the clean/invalidate when set):

```gas
// x0 = start, x1 = end (exclusive). SYNC-GATE (code-publication fence); clobbers x2-x5.
vetra_clear_icache:
    mrs   x2, ctr_el0
    ubfx  x3, x2, #16, #4              // DminLine (log2 words)
    mov   x4, #4
    lsl   x3, x4, x3                   // data cache line bytes
    tbnz  x2, #28, 2f                  // IDC=1: no D-cache clean needed to the point of unification
    sub   x5, x3, #1
    bic   x5, x0, x5
1:  dc    cvau, x5                     // clean data line to PoU
    add   x5, x5, x3
    cmp   x5, x1
    b.lo  1b
2:  dsb   ish
    tbnz  x2, #29, 4f                  // DIC=1: no I-cache invalidate needed
    and   x3, x2, #0xF
    lsl   x3, x4, x3                   // instruction cache line bytes
    sub   x5, x3, #1
    bic   x5, x0, x5
3:  ic    ivau, x5                     // invalidate instruction line to PoU
    add   x5, x5, x3
    cmp   x5, x1
    b.lo  3b
    dsb   ish
4:  isb                                // flush the local pipeline
    ret
```

On Darwin, write the code while `pthread_jit_write_protect_np(0)` is active on a `MAP_JIT` page, then `(1)`, then run the sequence above (or `sys_icache_invalidate`). On Linux with `PROT_EXEC` pages, `mprotect(PROT_READ|PROT_EXEC)` after the write is the W^X-friendly form.

---

# 6. `$Aarch64BootstrapFSM` (`$stmac`)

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
        $state_arm_vir_codegen -> $state_arm_boot_failure,
        $state_arm_ring0_ready -> $state_arm_boot_failure
    ];
}
```

State semantics (the `ldaxp_stlxp_verified` flag records that the self-test of **both** the sequence-ring protocol of Section 3.2 and the tagged-pair list of Section 3.3 passed on this core; `sme_configured` is true only when `AT_HWCAP2` bit 23 is set and `SVL` was read):

| State | Entry condition | Failure edge condition → `ERR_BOOT_*` tag |
| :--- | :--- | :--- |
| `$state_arm_seed_init` | `primitive_aarch64.s` assembled; 16 MiB arena mapped | `mmap` error window → `ERR_BOOT_002`; host not `aarch64-*-{linux,darwin}` → `ERR_BOOT_006` |
| `$state_arm_stage1_lex` | source buffer read (≤ 4 MiB) | source > 4 MiB → `ERR_BOOT_002` |
| `$state_arm_vir_codegen` | codegen bytes emitted, all fixups resolved | any `FIX_*` out of range → `ERR_BOOT_004` |
| `$state_arm_ring0_ready` | ring + tagged-list self tests pass | self-test mismatch → `ERR_BOOT_010` |
| `$state_arm_stage2_active` | `sha256(stage2_vetrac)` computed | digest mismatch with Stage 3 → `ERR_BOOT_012`; cross-arch → `ERR_BOOT_014` |

---

# 7. `$vmem` TIER MAPPING ON AARCH64

`$vmem` has six canonical tiers (`$tier0_cache` … `$tier5_storage`; alias table in [`../conventions/containers-and-constants.md`](../conventions/containers-and-constants.md) Section 3.3). AArch64 mechanisms backing each:

| Tier | AArch64 mechanism | Instructions / registers |
| :--- | :--- | :--- |
| `$tier0_cache` | L1/L2/SLC residency control | `prfm pldl1keep/pldl1strm/pldl2keep/pstl1keep, [x]`, `dc zva` zeroing (`DCZID_EL0.BS` gives block size: `4 << BS` bytes; `DZP` bit 4 = prohibited), `dc cvac/cvap/civac` clean/invalidate by VA, non-temporal pairs `ldnp`/`stnp` |
| `$tier1_vram` | device-local GPU memory | mapped as `Device-nGnRE`/write-combining through the GPU driver BAR; `dsb st` before doorbell writes |
| `$tier2_dram` | normal Inner/Outer-Shareable Write-Back memory | `MAIR_EL1` attribute `0xFF` (WB, RA/WA); 16 KiB-granule alignment on Apple |
| `$tier3_cxl` | CXL.mem via normal memory with higher latency | same attributes as DRAM; `dc cvap` (`FEAT_DPB`) / `dc cvadp` (`FEAT_DPB2`) for persistence |
| `$tier4_zram` | compressed in-DRAM pages | LZ4/zstd kernels (NEON/SVE2), CRC32C via `crc32c*` |
| `$tier5_storage` | block/file-backed | `io_uring` (Linux), `dispatch_io` (Darwin); `$sys_mmap` of the file for read paths |

ECC scrubbing (`E8312`/`E8313` family) reads `ESR_EL1`/`ERXSTATUS_EL1` (RAS extension, `FEAT_RAS`) in `$baremetal` and the kernel's EDAC/`MCE`-equivalent notification in hosted mode; uncorrectable errors raise the `SYNC-GATE` ECC trap.

---

# 8. REFERENCE SUPPLEMENT: AAPCS64 ABI CONTRACTS, MEMORY ORDERING, EDGE CASES, VERIFICATION & PARITY

## 8.1 AAPCS64 Register, Alignment & Memory-Ordering Contract

| Property | Specification |
| :--- | :--- |
| Calling convention | `X0..X7` integer/pointer args, `V0..V7` float/vector args, `X8` indirect struct return, `X19..X28` callee-saved, `X29` FP, `X30` LR; details in Section 1.2 |
| Stack alignment | `SP` MUST remain 16-byte aligned at all `BL`/`BLR` and load/store boundaries (`E_ABI_MISALIGN`) |
| Memory ordering | Weakly ordered: Ring-0 `__pipeline__` uses per-slot `ldar`/`stlr` publish with a 64-bit `casal` (or `ldxr`/`stxr`) claim (Section 3); `ldaxp`/`stlxp`/`casp` for 128-bit tagged heads; explicit `DMB ISH` / `DMB ISHLD` / `DMB ISHST` + `ISB` |
| Feature probing | `getauxval(AT_HWCAP/AT_HWCAP2)` (Linux), `sysctlbyname("hw.optional.arm.FEAT_*")` (Darwin); `MIDR_EL1`/`ID_AA64*_EL1` only via the kernel's `HWCAP_CPUID` emulation at EL0 or directly at EL1 |
| Binary formats | ELF64 (`aarch64-unknown-linux-gnu`), Mach-O (`aarch64-apple-darwin`, `X18` platform-reserved, ad-hoc signature required); PE32+ (`aarch64-pc-windows-msvc`, Stage-2+ cross only) |
| Endianness | little-endian only (`SCTLR_EL1.E0E = 0`); big-endian A64 (`aarch64_be`) is N-A |
| Atomic alignment | naturally aligned; 16-byte pairs 16-byte aligned; `FEAT_LSE2` relaxes alignment inside a 16-byte granule only |

## 8.2 Edge Cases & Failure Modes

1. **`X18` reservation on Apple Silicon and Windows**: `vetrac` MUST never allocate `X18` on `aarch64-apple-darwin` or Windows-on-ARM64; violating this corrupts TLS/kernel state. On Linux it is also left unallocated in Stage-0/1 (only the shadow-call-stack option claims it).
2. **SME `SMSTART SM` register clobbering**: changing `PSTATE.SM` zeroes `Z0..Z31`, `P0..P15`, `FFR` (and with them `V0..V31`, hence `D8..D15`); enabling `ZA` zeroes `ZA`. Caller-saved vector state MUST be spilled before `smstart`/`smstop` and callee-saved `D8..D15` restored after (Section 4.5 shows the pattern).
3. **Cache-line `LDXR`/`STXR` livelock**: contended `__pipeline__` claims retry with the `yield` hint; the `casal` path (LSE) is preferred because it has no reservation granule that unrelated stores to the same line can break. After the bounded retry budget the enqueue reports *full* instead of spinning forever (`$state_arm_boot_failure` only if the head record's deadline expires).
4. **Missing SVE2/SME silicon**: Stage-2 probes `HWCAP2_SVE2`/`HWCAP2_SME` and falls back to 128-bit NEON (`ASIMD`) transparently (`select_arm64_matmul_isa`).
5. **Exclusive-monitor loss on exception return / context switch**: `stxr` fails spuriously; every `ldxr` loop MUST tolerate that and retry (all loops above do). Never place a load/store/`dmb` between `ldxr` and `stxr` in a loop that must be guaranteed to make progress beyond the architecture's constrained-LL/SC window (≤ 128 bytes of straight-line code, no memory accesses).
6. **Unaligned 128-bit pair access**: `ldaxp`/`stlxp`/`casp` fault if the address is not 16-byte aligned; the ring descriptor allocator guarantees alignment, and the Stage-1 verifier rejects a `$struct` containing a tagged pair at a non-16-aligned offset.
7. **Page-size assumptions**: 4 KiB (x86/most Linux), 16 KiB (Apple, some Linux), 64 KiB (RHEL aarch64). ELF `p_align = 0x10000`, Mach-O `0x4000`; `$vmem` slabs align to `max(AT_PAGESZ, 16 KiB)`.
8. **Immediate range failures**: `ldr` scaled offset > 32760, `stp` offset outside −512..504 (multiple of 8), `add`/`sub` immediate > 4095 (use shifted form or `movz`/`movk` into `X16`), logical immediates must be bitmask-encodable (the emitter falls back to `movz`/`movk` + register form).
9. **Division semantics**: `sdiv`/`udiv` by zero yields `0` (no trap) and `INT64_MIN / -1` yields `INT64_MIN`; Vetra's checked integer division inserts an explicit `cbz` guard to raise the language-level error.
10. **Darwin W^X**: `mmap(PROT_WRITE|PROT_EXEC)` without `MAP_JIT` fails with `EPERM` on hardened binaries; Stage-0 never needs it (Section 2.1).
11. **Mach-O signature invalidation**: any byte change after signing (e.g. patching `LC_UUID` last) invalidates the code directory; the emitter writes headers first, hashes last.

## 8.3 Pure-Vetra Target Feature Gate Example

```vetra
$fn:"select_arm64_matmul_isa_from_hwcap2"(uint64 hwcap2) -> str {
    if ((hwcap2 & 0x0080_0000) != 0) {
        $ret "sme_bfmopa";
    }
    if ((hwcap2 & 0x0000_0002) != 0) {
        $ret "sve2";
    }
    $ret "neon_asimd";
}

$test: "isa_gate_prefers_sme_then_sve2_then_neon" {
    assert_eq(select_arm64_matmul_isa_from_hwcap2(0x0080_0002), "sme_bfmopa");
    assert_eq(select_arm64_matmul_isa_from_hwcap2(0x0000_0002), "sve2");
    assert_eq(select_arm64_matmul_isa_from_hwcap2(0x0), "neon_asimd");
}
```

## 8.4 Performance, Platform & Test Guidance

- **Performance notes**: Align Ring-0 `__pipeline__` slots to 64 bytes (one cache line; Apple performance cores have **128-byte** lines, so the descriptor groups use 128-byte separation when `CTR_EL0`/`hw.cachelinesize` reports 128) and use `DC ZVA` for zero-initialising large `$vmem` slabs (block size from `DCZID_EL0`). Prefer `casal` over `ldxr`/`stxr` under contention; prefer `ldp`/`stp` of `Q` registers for 32/64-byte record copies; keep loop-carried NEON accumulators in registers (`V16..V31` are caller-saved and free for kernels).
- **Test & verification** (Section 8.5 lists the oracle matrix): Verify Stage-0 `primitive_aarch64.s` -> Stage-1 -> Stage-2 == Stage-3 SHA-256 bit-identity on both Linux (`aarch64-linux-gnu`) and macOS (`aarch64-apple-darwin`), and test SME/SVE2 under QEMU user-mode (`qemu-aarch64 -cpu max,sve512=on,sme=on`; QEMU implements SVE2 and SME with configurable vector lengths) and on real hardware (Neoverse N2/V2, Graviton3/4, Apple M4).

## 8.5 Verification Matrix and Encoding Oracles

| Check | Method | Pass criterion |
| :--- | :--- | :--- |
| Every constant in Section 2.3 | assemble the mnemonic with an independent assembler and compare the 32-bit word | byte-identical |
| `emit_*` primitives | Stage-0 emits a golden function; disassemble with an independent `objdump` | mnemonic stream equals the expected listing |
| Branch fixups | boundary tests at `±(2^25−1)`, `±2^18`, `±2^13` words | in-range ok; first out-of-range → `ERR_BOOT_004` |
| Pipeline ring | 8 producers × 8 consumers × 10^7 records under `taskset`, validated checksums | no loss/duplication; order within a class is FIFO per producer |
| Tagged list | ABA stress: pop/push the same node 10^7 times from 16 threads | no corruption (generation increments observed) |
| SHA-256 CE vs scalar | NIST CAVP vectors + 4 GiB random | digests equal |
| SME kernels | against a scalar reference for `SVL ∈ {128, 256, 512, 2048}` (QEMU) | max relative error ≤ 2^-8 per BF16 input rounding |
| Bit-identity | `sha256(stage2) == sha256(stage3)` per host OS | equal (`ERR_BOOT_012` otherwise) |
| Lock-free arena allocator and C11 order table (Section 3.6) | the three `gas` blocks assembled with clang 21's integrated assembler for `aarch64-linux-gnu` (`armv8-a`, `armv8.1-a`) and `riscv64-linux-gnu` (`rv64gc`); the table rows come from `clang -O2 -S` of the equivalent C11 operations for `armv8-a`, `armv8.1-a`, `armv8.3-a+rcpc`, `rv64gc`, `rv64gc_ztso`; the same algorithm in x86-64 was executed (4 threads, byte-level audit) | assembled only, **not executed** (no AArch64 or RISC-V host): run the x86-64 driver logic (`x86_64/6-...` 6.18) on hardware before relying on it; a weak-memory litmus run (MP with Relaxed accesses is allowed to show violations on AArch64, which TSO cannot show) is the missing positive control |
| Ring-0 non-blocking synchronizers (Section 3.7) | the `gas` blocks assembled with clang 21.1.8 for `aarch64-linux-gnu` (`armv8-a`, `armv8.1-a`) and `riscv64-linux-gnu` (`rv64gc`); the x86-64 twins were executed natively (spec `std-ring0-synchronizers-library.md` Section 20) | assembled only, **not executed** (no AArch64 or RISC-V host); pass criteria when run: Section 3.7 closing paragraph |
| Elementary-function kernels (Section 4.8) | assemble with `clang --target=aarch64-linux-gnu -march=armv9-a+sve2`; run under QEMU or hardware and compare with the x86-64 outputs of the same operation sequence | assembled only on the x86-64 build host, **not executed** (ARM-VK-1); pass criterion when run: bit-equal to the x86-64 scalar twin on the sample set of the math spec Section 10.12 |

## 8.6 Hyper-Async vs. Minimal AArch64 Synchronous Gates

Only required, necessary, and important Vetra-internal and AArch64 backend-necessary primitives execute synchronously; everything else executes asynchronously via `$intr`, `$intr_cycle`, `$async`, and `$handle[T]`:

| Execution Mode | AArch64 Operations |
| :--- | :--- |
| **Minimal Synchronous Gates (Internal & Backend-Necessary Only)** | `SVC #0x2A` / `EL1` trap entry & top-half ISR ack (`<50ns`, `ICC_IAR1_EL1`/`ICC_EOIR1_EL1`), `casal`/`LDXR`/`STXR`/`LDAXP`/`STLXP` Ring-0 `__pipeline__` slot commit, `DSB SY` / `DMB ISH` / `ISB` memory & MMIO barriers, `TLBI` shootdown commit, instruction-cache publication (Section 5.5), constant-time key zeroisation, and catastrophic `$boot_hot_ckpt_zone` (`E8314`) flush |
| **Asynchronous Execution (`$intr`/`$intr_cycle` & `$async`)** | Bottom-half `$intr` deferral, PB-FCFE worker scheduling, NEON/SVE2/SME batch dispatch (`$handle[T]`), `$vmem` DMA tier migrations, `$spec_predict` pre-arming, SHA-256/CRC32C bulk hashing, and all userland/stdlib I/O |

Per-operation classification used throughout this document:

| Operation | Class | Completion / blocking behaviour |
| :--- | :--- | :--- |
| `$sys_read/write/open/close/mmap/exit` (Stage-0/1) | seed-synchronous | single-threaded by design; replaced by `io_uring` (`ASYNC`) in Stage-2+ `$std::fs` |
| `ring0_pipeline_enqueue/dequeue` | `SYNC-GATE` | bounded, wait-free for the claimant after a successful CAS; returns *full*/*empty* instead of blocking |
| tagged wait-list push/pop | `SYNC-GATE` | lock-free; `casp`/`ldaxp` loop |
| `tile_matmul_sme_bf16`, `sve_saxpy_f32`, `neon_gemm_4x4_f32` | `ASYNC` (via the Vetra API) | leaf kernels; the enclosing task completes via `$intr_cycle` |
| `vetra_clear_icache` | `SYNC-GATE` | code-publication fence |
| `SMSTART`/`SMSTOP` | part of the enclosing kernel | not separately observable |

## 8.7 Toolchain-Construct Migration Table (what an existing AArch64 project uses → Vetra)

| C / C++ / Rust / Java / Python construct | Vetra equivalent |
| :--- | :--- |
| GNU `as` directives (`.global`, `.align`, `.quad`, `.macro`) in a hand-written seed | the same directives in `primitive_aarch64.s` only; no assembly outside `docs/vetra/` and the seed |
| C inline asm (`asm volatile`), Rust `core::arch::asm!`, `core::arch::aarch64::*` intrinsics, C `<arm_neon.h>`/`<arm_sve.h>`/`<arm_sme.h>` | `$std::simd` types (`f32x4`, scalable vector types pending R2-G1-10/11) lowered by `vetrac` to the instructions in Section 4; no user-visible inline assembly |
| `__builtin_cpu_supports`, `getauxval`, Rust `is_aarch64_feature_detected!` | `$std::compiler::target_has("sve2")` (const-evaluable, PENDING R2-A1-14) and the runtime `decode_aarch64_caps` above |
| `__clear_cache`, Java `Unsafe`/Panama code-cache flush, CPython JIT `ffi` | `vetra_clear_icache` (Section 5.5) invoked by the JIT tier |
| `libatomic` / `std::atomic` / `AtomicU64` / `VarHandle` | `$atomic[T]` lowered to `ldar`/`stlr`/`casal`/`ldadd*` or `ldxr`/`stxr` loops |
| `crt0.o` / `_start` from glibc | `_start` in Section 2.1: no libc |
| `ld -z notext -pie`, `lld` | Stage-1+ built-in deterministic linker emitting ELF/Mach-O/PE (see [`../engines/compilation-engine.md`](../engines/compilation-engine.md)) |

## 8.8 Cross-Links
[`vetra-asm-self-hosting-bootstrap.md`](vetra-asm-self-hosting-bootstrap.md) · [`vetra-bootstrap-arch-x86-64.md`](vetra-bootstrap-arch-x86-64.md) · [`vetra-bootstrap-arch-gpu-ptx-cdna-xe.md`](vetra-bootstrap-arch-gpu-ptx-cdna-xe.md) · [`vetra-codebase-scaffolding.md`](vetra-codebase-scaffolding.md) · [`../engines/compilation-engine.md`](../engines/compilation-engine.md) · [`../engines/execution-engine.md`](../engines/execution-engine.md) · [`../engines/memory-safety.md`](../engines/memory-safety.md) · [`../conventions/containers-and-constants.md`](../conventions/containers-and-constants.md)
