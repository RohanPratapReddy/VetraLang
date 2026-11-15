# VETRA BOOTSTRAP ARCHITECTURE: x86-64 CISC SPECIFICATION

- **NOTE**: This specification defines the complete, concrete **x86-64 CISC assembly architecture** for bootstrapping Vetra from raw machine code (`primitive_x86_64.asm`) to self-hosting (`stage1_vetrac` $\to$ `stage2_vetrac`). Sources of truth for instruction semantics: Intel SDM Vols. 1-4 (cited as `SDM`), AMD64 APM Vols. 1-5 (`APM`), System V AMD64 psABI 1.0 (`psABI`), Microsoft x64 ABI documentation, and the Linux x86-64 syscall table.
- **NOTE**: The bootstrap is **assembly-rooted and LLVM-free**: no LLVM IR, C, Rust or Python seed exists anywhere in this lineage. Every byte emitted by Stage 0 is produced by the hand-written emitters in Section 2; the only external tools allowed in the *verification* path are two independent assemblers (`nasm`, GNU `as`) and `objdump`/`ndisasm` as disassembly cross-checks (Section 10).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard ([`../conventions/dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md)). The `__pipeline__` symbol is privileged strictly to internal Ring-0 supervisor execution.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*` (`E4001`).
- **NOTE**: Assembly fences in this document use `nasm` (Intel syntax) because Stage 0 for x86-64 is assembled with `nasm`; AArch64 uses `gas` ([`vetra-bootstrap-arch-aarch64.md`](vetra-bootstrap-arch-aarch64.md)).
- **NOTE**: Related specifications:
  - Master Bootstrap Spec: [`vetra-asm-self-hosting-bootstrap.md`](vetra-asm-self-hosting-bootstrap.md)
  - Target matrix: [`targets.md`](targets.md)
  - ARM64 Architecture: [`vetra-bootstrap-arch-aarch64.md`](vetra-bootstrap-arch-aarch64.md)
  - GPU Architecture: [`vetra-bootstrap-arch-gpu-ptx-cdna-xe.md`](vetra-bootstrap-arch-gpu-ptx-cdna-xe.md)
  - TPU & SoC Architecture: [`vetra-bootstrap-arch-tpu-soc.md`](vetra-bootstrap-arch-tpu-soc.md)

## Table of Contents
1. x86-64 register mapping & dual-ABI conventions
2. Core bootstrap assembly primitives (syscalls, arenas, emitters, encodings, fixups)
3. Output binary formats emitted by Stage 0 (ELF64, PE32+)
4. Ring-0 `__pipeline__` atomic dispatch (Stage 2+)
5. AVX-512 & Intel AMX asynchronous coprocessor acceleration
6. Memory model & atomic lowering table
7. Unwind, debug info & exception metadata (DWARF CFI, Win64 `.pdata`)
8. `$X86BootstrapFSM` (`$stmac`)
9. Reference supplement: ABI contracts, CPUID gating, edge cases, verification
10. Cross-checking encodings: assemblers, disassemblers, emulators

---

# 1. x86-64 REGISTER MAPPING & DUAL-ABI CONVENTIONS

The Stage-0 Assembly Host Compiler supports both **System V AMD64 ABI** (Linux, BSD, macOS) and **Microsoft x64 ABI** (Windows) within a single unified codebase via compile-time condition `%ifdef WIN64`.

## 1.1 Register Role Assignment Table
| Register | System V AMD64 Role | Microsoft x64 Role | Vetra-0 Bootstrap Allocation |
| :--- | :--- | :--- | :--- |
| `RAX` | Return Value / Syscall Number (`AL` = number of vector registers used by a variadic call) | Return Value | Primary accumulator / token kind / opcode |
| `RBX` | Callee-saved | Callee-saved | Lexer token payload / hash / symbol ID |
| `RCX` | 4th Argument; **clobbered by `syscall`** (holds return RIP) | 1st Argument | Shift count / loop counter / Win64 arg 1 |
| `RDX` | 3rd Argument / High-half mul/div | 2nd Argument | High arithmetic / Win64 arg 2 |
| `RSI` | 2nd Argument | Callee-saved | Source string cursor / SysV arg 2 |
| `RDI` | 1st Argument | Callee-saved | Destination write ptr / SysV arg 1 |
| `RBP` | Callee-saved Frame Pointer | Callee-saved Frame Pointer | Base frame pointer for local stack slots |
| `RSP` | Stack Pointer | Stack Pointer | Hardware call stack pointer (16-byte aligned at call sites) |
| `R8`  | 5th Argument / syscall arg 5 | 3rd Argument | General scratch / Win64 arg 3 |
| `R9`  | 6th Argument / syscall arg 6 | 4th Argument | General scratch / Win64 arg 4 |
| `R10` | Caller-saved; **4th syscall argument** (replaces `RCX` for `syscall`) | Caller-saved (also `syscall` arg 4 in NT stubs) | Syscall arg 4 / temporary |
| `R11` | Caller-saved; **clobbered by `syscall`** (holds saved `RFLAGS`) | Caller-saved | RFLAGS scratch on `syscall` instruction |
| `R12` | Callee-saved | Callee-saved | Source input buffer base pointer (`src_buf`) |
| `R13` | Callee-saved | Callee-saved | Symbol & struct table base pointer (`sym_tbl`) |
| `R14` | Callee-saved | Callee-saved | Forward relocation patch table (`reloc_tbl`) |
| `R15` | Callee-saved | Callee-saved | Codegen output stream write pointer (`code_buf`) |

Additional architectural state relevant to bootstrap (SDM Vol. 1 Ch. 3, 8-14):

| State | Facts that matter to Vetra |
| :--- | :--- |
| `RFLAGS` | `CF/PF/AF/ZF/SF/OF` produced by ALU ops; `DF` MUST be clear on function entry/exit (psABI 3.2.1); Stage 0 never sets `DF`. |
| `FS`/`GS` bases | Linux user TLS uses `FS`; Win64 uses `GS` (`TEB` at `gs:[0x30]`, `PEB` at `gs:[0x60]`). Stage 0 touches neither; Stage 2+ `$tc` workers address per-worker slots through `FS`-relative TLS (`arch_prctl(ARCH_SET_FS)` on Linux, `TlsAlloc` on Windows). |
| `MXCSR` | Default `0x1F80` (all exceptions masked, round-to-nearest, `FTZ`/`DAZ` off). Deterministic float emission requires the compiler to NOT set `FTZ`/`DAZ` unless `$fast_math` (see `directives-and-build-profiles.md`). Callee-saved control bits per psABI. |
| `x87 CW` | Default `0x037F` (psABI); long double is unsupported in `Vetra-0`. |
| `XMM0..15` / `YMM` / `ZMM0..31` / `K0..7` | SysV: `XMM0-7` float args, none callee-saved. Win64: `XMM6-15` callee-saved (low 128 bits only), upper `YMM`/`ZMM` halves are volatile. `K0..7` opmasks volatile in both. `VZEROUPPER` MUST be executed before a call from `YMM`/`ZMM` code into legacy-SSE code (transition penalty / false dependency, SDM Vol. 1 §15.3). |
| Segment selectors | `CS/SS/DS/ES` flat in 64-bit mode; Stage 0 never loads them. |

## 1.2 System V AMD64 psABI essentials used by Stage 1+ (non-seed) code

| Topic | Rule |
| :--- | :--- |
| Argument classes | Per eightbyte: `INTEGER` (GPRs `RDI,RSI,RDX,RCX,R8,R9`), `SSE`/`SSEUP` (`XMM0-7`), `X87`/`X87UP`/`COMPLEX_X87` (memory/stack for args), `NO_CLASS`, `MEMORY` (stack copy). Aggregates > 16 bytes (or with unaligned fields) are `MEMORY`; aggregates <= 16 bytes are split per eightbyte. |
| Return | `RAX:RDX` for `INTEGER` pairs, `XMM0:XMM1` for `SSE` pairs; `MEMORY` returns via hidden first pointer argument in `RDI` and `RAX` returns that pointer. |
| Stack | `RSP` is 16-byte aligned **before** the `call` (so `RSP % 16 == 8` on entry); 32-byte alignment when passing `__m256`, 64-byte for `__m512` on the stack. Arguments beyond registers are pushed right-to-left in 8-byte slots. |
| Red zone | 128 bytes below `RSP` are usable by leaf functions in user mode (never in kernel, signal-unsafe code, or `$baremetal` interrupt handlers). Stage 0 does not use the red zone; Stage 1+ may in leaf functions of the `$release` profile only. |
| Varargs | `AL` = upper bound on the number of `XMM` registers used; prologue saves `RDI..R9` and `XMM0-7` into the register save area when the function is variadic. |
| Callee-saved | `RBX, RBP, R12-R15` (plus `RSP`); `MXCSR`/x87 control words. |
| Symbol visibility | Non-PIE `ET_EXEC` for Stage 0 output (absolute addresses at fixed base `0x400000`); Stage 1+ default output is `ET_DYN` (PIE) with `RIP`-relative addressing (`lea rax, [rel sym]`). |

## 1.3 Microsoft x64 ABI essentials

| Topic | Rule |
| :--- | :--- |
| Arguments | First four integer/pointer args in `RCX, RDX, R8, R9`; floats in `XMM0-3` at the same position (position-based, not class-based). Remaining args on the stack above a **32-byte shadow space** that the caller always reserves. |
| Aggregates | Passed by value only if size is exactly 1, 2, 4 or 8 bytes; otherwise the caller copies to a temporary and passes a pointer. |
| Return | `RAX` (or `XMM0`); > 8-byte aggregates through hidden pointer in `RCX`. |
| Stack | 16-byte aligned at `call`; there is **no red zone**. Stack probes: frames > 4 KiB call `__chkstk` (Vetra-emitted `vetra_chkstk`, probes one page at a time so the guard page mechanism grows the stack). |
| Callee-saved | `RBX, RBP, RDI, RSI, RSP, R12-R15`, `XMM6-XMM15`. |
| Unwind | Every non-leaf function has a `RUNTIME_FUNCTION` entry in `.pdata` and `UNWIND_INFO` in `.xdata` (Section 7.2); there is no frame-pointer walking requirement. |
| System calls | NT system-call numbers change between Windows builds; user programs MUST call `kernel32`/`ntdll` exports. Stage 0 therefore needs an import table (Section 3.2). |

### 1.3.1 System V versus Microsoft x64 at a call site (variadic calls, shadow space)

The same x86-64 instructions run on both operating systems, but the register order, the stack contract and the variadic rule differ. Code written for one ABI corrupts registers or the stack on the other, so a foreign-call thunk (the `$extern "C"` thunk of [`../x86_64/1-seed-contract.md`](x86_64/1-seed-contract.md)) selects the column by target.

| Feature | System V AMD64 (Linux, BSD, macOS) | Microsoft x64 (Windows) |
| :--- | :--- | :--- |
| Integer/pointer argument registers | `RDI, RSI, RDX, RCX, R8, R9` (six) | `RCX, RDX, R8, R9` (four) |
| First stack argument | argument 7 | argument 5, at `[RSP+32]` at the moment of `call` |
| Floating-point argument registers | `XMM0-7`, assigned by class (independent of the integer counter) | `XMM0-3`, assigned by position (argument *n* uses register *n*) |
| Shadow (home) space | none | caller always reserves 32 bytes at `[RSP..RSP+31]` before `call`, even for zero or one argument; the callee may spill `RCX, RDX, R8, R9` there |
| Red zone | 128 bytes below `RSP` (user mode, leaf functions) | none: anything below `RSP` may be overwritten at any time |
| Variadic call | `AL` = upper bound on the `XMM` registers used (0 when no float is passed); floats stay only in `XMM` | no `AL` convention; every floating-point argument must be present **both** in its `XMMn` and in the integer register of the same position (`RCX/RDX/R8/R9`), because a variadic callee spills only the integer registers |
| Callee-saved integer registers | `RBX, RBP, R12-R15` | `RBX, RBP, RDI, RSI, R12-R15` (and `RSP`) |
| Callee-saved vector registers | none (all `XMM` are caller-saved) | `XMM6-XMM15` |
| Stack alignment | `RSP` 16-byte aligned immediately before `call` | same |
| Typical frame at entry of `main` | after `push rbp` the stack is aligned | after `push rbp` the stack is aligned; add `sub rsp, 32` for the shadow space; without `push rbp` use `sub rsp, 40` (32 + 8 to undo the return-address misalignment) |

Worked call, `printf("Str: %s, Int: %d, Float: %.2f\n", "Hi", 42, 3.14)` (the second listing is the Windows form; both are in `.intel_syntax noprefix`):

```gas
# System V: format RDI, "Hi" RSI, 42 RDX, double in XMM0, AL = 1
    push rbp
    mov  rbp, rsp
    lea  rdi, [rip + fmt]
    lea  rsi, [rip + hi]
    mov  edx, 42
    movsd xmm0, qword ptr [rip + pi]
    mov  eax, 1                      # one vector register used
    call printf
    xor  eax, eax
    pop  rbp
    ret

# Microsoft x64: format RCX, "Hi" RDX, 42 R8, the double is the 4th slot
    sub  rsp, 40                     # shadow space (32) + realignment (8)
    lea  rcx, [rip + fmt]
    lea  rdx, [rip + hi]
    mov  r8d, 42
    movsd xmm3, qword ptr [rip + pi] # slot 4 -> XMM3 (not XMM0)
    movq r9, xmm3                    # variadic: mirror the double into R9
    call printf
    xor  eax, eax
    add  rsp, 40
    ret
```

Verification status: the System V listing was linked with `gcc -no-pie` and run (`Str: Hi, Int: 42, Float: 3.14`). The Windows listing was assembled and linked with `x86_64-w64-mingw32-gcc` (the disassembly shows `sub rsp,0x28` ... `movq r9,xmm3`), but no Windows or Wine runtime was available, so it is **not executed**. Note that `mov $1, % eax` with a space (a typo seen in informal write-ups) does not assemble; write `mov eax, 1`.

## 1.4 Vetra-0 internal calling convention on x86-64

`Vetra-0` `$fn`s are called with the System V register order on **both** x86-64 OSes (`RDI, RSI, RDX, RCX, R8, R9`, return `RAX`), so the Stage-0 code generator contains exactly one call-lowering routine; on Windows the entry stub (Section 2.1) and every call into `kernel32` perform an explicit register shuffle to the Win64 order and reserve shadow space. Arguments 7+ are pushed right-to-left. Every function body begins with the frame prologue of Section 2.3 and maps parameters to `[RBP-8*i]` slots (all `Vetra-0` locals live in memory; there is no register allocation in Stage 0, which is what makes the emitter ~2,000 instructions).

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
        mov eax, 231                ; sys_exit_group (60 = sys_exit, single thread only)
        syscall
%endif

; ------------------------------------------------------------------------------
; sys_mmap / VirtualAlloc Bump-Arena Allocator (single 17 MiB arena: 4 MiB source, 2 MiB symbols, 8 MiB codegen, 1 MiB patches, 2 MiB data)
; Stage 0 only WRITES machine code into the arena and then writes it to a file;
; it never executes it, so the arena is READ|WRITE (never RWX): this keeps Stage 0
; runnable under W^X-enforcing kernels (SELinux execmem, OpenBSD, hardened macOS).
; ------------------------------------------------------------------------------
vetra_alloc_arenas:
%ifdef WIN64
    ; VirtualAlloc(NULL, 17MiB, MEM_COMMIT|MEM_RESERVE, PAGE_READWRITE)
    sub rsp, 40                     ; shadow space + alignment for the call
    xor rcx, rcx                    ; lpAddress = NULL
    mov rdx, 0x1100000              ; dwSize = 17 MiB
    mov r8d, 0x3000                 ; flAllocationType = MEM_COMMIT | MEM_RESERVE
    mov r9d, 0x04                   ; flProtect = PAGE_READWRITE
    call VirtualAlloc
    add rsp, 40
    test rax, rax
    jz .fail                        ; NULL => ERR_BOOT_002
    mov r15, rax                    ; r15 = base of allocated bump arena
    ret
%else
    ; mmap(NULL, 17MiB, PROT_READ|PROT_WRITE, MAP_PRIVATE|MAP_ANONYMOUS, -1, 0)
    xor edi, edi                    ; addr = NULL
    mov esi, 0x1100000              ; len = 17 MiB
    mov edx, 3                      ; prot = PROT_READ | PROT_WRITE
    mov r10d, 0x22                  ; flags = MAP_PRIVATE | MAP_ANONYMOUS (4th arg lives in R10, not RCX)
    mov r8d, -1                     ; fd = -1
    xor r9d, r9d                    ; offset = 0
    mov eax, 9                      ; sys_mmap
    syscall
    cmp rax, -4095                  ; kernel returns -errno in [-4095, -1]
    jae .fail                       ; unsigned compare: error => ERR_BOOT_002
    mov r15, rax                    ; r15 = base of allocated bump arena
    ret
%endif
.fail:
    mov eax, 1                      ; ERR_BOOT_002 -> Stage-0 exit status 1 (class `1`, cli doc Section 1.2); tag printed by caller
    ret
```

### 2.1.1 Syscall ABI and the six `Vetra-0` I/O intrinsics

On x86-64 Linux the number goes in `RAX`, arguments in `RDI, RSI, RDX, R10, R8, R9`; the kernel clobbers `RCX` and `R11` and returns `-errno` (a value in `[-4095, -1]`) in `RAX` (Linux `arch/x86/entry/entry_64.S`; man 2 syscall). `syscall`/`sysret` is legal only in 64-bit mode with `EFER.SCE=1` (SDM Vol. 2B `SYSCALL`). The six intrinsics lower as:

| `Vetra-0` intrinsic | Linux x86-64 | Notes |
| :--- | :--- | :--- |
| `$sys_open(path, flags, mode)` | `openat` (`257`) with `RDI = AT_FDCWD (-100)`, path in `RSI`, flags `RDX`, mode `R10` | `openat` is used instead of legacy `open` (`2`) so the same lowering exists on AArch64 (which has no `open`). Flag bits: `O_RDONLY=0`, `O_WRONLY=1`, `O_CREAT=0x40`, `O_EXCL=0x80`, `O_TRUNC=0x200`; Stage 0 writes outputs with `O_WRONLY|O_CREAT|O_TRUNC` (`0x241`) and mode `0755` (subject to `umask`; Stage 0 follows with `fchmod` (`91`) so the result is deterministic). |
| `$sys_read(fd, ptr, n)` | `read` (`0`) | Stage 0 loops until `RAX == 0` (EOF); short reads are legal. |
| `$sys_write(fd, ptr, n)` | `write` (`1`) | Loops on short writes; `-EINTR` (`-4`) is retried. |
| `$sys_close(fd)` | `close` (`3`) | |
| `$sys_mmap(len)` | `mmap` (`9`) anonymous private | Bump arena only; `munmap` (`11`) is never issued in Stage 0. |
| `$sys_exit(code)` | `exit_group` (`231`) | `exit` (`60`) only terminates the calling thread. |

| Other x86-64 Linux calls used by Stage 1+ | Number | Purpose |
| :--- | :-: | :--- |
| `arch_prctl` | 158 | `ARCH_SET_FS (0x1002)`, `ARCH_REQ_XCOMP_PERM (0x1023)` for AMX (Section 5.2) |
| `mprotect` | 10 | W^X flips for the JIT/OSR tier of the interpreter engine |
| `fstat`/`lseek` | 5 / 8 | File size probing for `mmap` file views |
| `clone`/`clone3` | 56 / 435 | `$tc` worker threads (`CLONE_VM|CLONE_FS|CLONE_FILES|CLONE_SIGHAND|CLONE_THREAD|CLONE_SYSVSEM|CLONE_SETTLS`) |
| `futex` | 202 | Parking primitive under `$std::sync` |
| `io_uring_setup/enter/register` | 425 / 426 / 427 | Asynchronous I/O completion ring (`ASYNC` class) |
| `getrandom` | 318 | Seed for `$std::rng` (never used in the deterministic bootstrap path) |

**macOS x86-64** (target 9 in [`targets.md`](targets.md)) uses the same register convention but the number is `0x2000000 | BSD_number` (`exit = 0x2000001`, `write = 0x2000004`, `mmap = 0x20000C5`) and failure is signalled by `CF=1` with `errno` in `RAX`; Apple does not guarantee the syscall ABI, so Stage 1+ prefers `libSystem` imports for anything beyond the six intrinsics. **Windows** has no direct-syscall path (Section 3.2).

### 2.1.2 Raw read/write and file creation without libc (verified sequences)

Both listings are `.intel_syntax noprefix`, assemble with `as --64` and link with `ld` (no libc). They were run on an x86-64 Linux host. The first echoes at most 64 bytes of stdin to stdout (`echo "pipe says hi" | ./raw_rw` printed `pipe says hi`, exit status 0); a result `<= 0` from `read` (end of input, or `-errno`) skips the write. The second creates a file (strace showed `openat(AT_FDCWD, "raw_x86.txt", O_WRONLY|O_CREAT|O_TRUNC, 0644) = 3`; the resulting file had mode `644` and 26 bytes).

```gas
.intel_syntax noprefix
.globl _start
.section .bss
buf: .skip 64
.section .text
_start:
    xor  eax, eax            # read(0, buf, 64)
    xor  edi, edi
    lea  rsi, [rip + buf]
    mov  edx, 64
    syscall
    test rax, rax
    jle  1f
    mov  rdx, rax            # write(1, buf, n)
    mov  eax, 1
    mov  edi, 1
    lea  rsi, [rip + buf]
    syscall
1:  mov  eax, 231            # exit_group(0)
    xor  edi, edi
    syscall
```

```gas
.intel_syntax noprefix
.globl _start
.section .rodata
fname: .asciz "raw_x86.txt"
msg:   .ascii "Direct kernel file write!\n"
.equ msg_len, . - msg                 # computed, never typed by hand
.section .text
_start:
    mov  eax, 257                     # openat(AT_FDCWD, fname, 0x241, 0644)
    mov  rdi, -100
    lea  rsi, [rip + fname]
    mov  edx, 0x241                   # O_WRONLY(1) | O_CREAT(0x40) | O_TRUNC(0x200)
    mov  r10d, 0644                   # 4th syscall argument is R10 (RCX is clobbered by syscall)
    syscall
    test rax, rax
    js   2f                           # -errno: do not use it as an fd
    mov  r12, rax                     # fd, kept in a register the kernel preserves
    mov  eax, 1                       # write(fd, msg, msg_len)
    mov  rdi, r12
    lea  rsi, [rip + msg]
    mov  edx, msg_len
    syscall
    mov  eax, 3                       # close(fd)
    mov  rdi, r12
    syscall
    xor  edi, edi
    jmp  3f
2:  mov  edi, 1
3:  mov  eax, 231                     # exit_group
    syscall
```

Flag arithmetic (checked against `asm-generic/fcntl.h`): `O_WRONLY = 1`, `O_CREAT = 0100 octal = 0x40`, `O_TRUNC = 01000 octal = 0x200`, sum `0x241 = 577`; mode `0644 octal = 420 = 0x1A4`; `AT_FDCWD = -100` (`linux/fcntl.h`). The numeric flag values are the generic ones shared by x86, ARM, AArch64 and RISC-V; some other Linux ports (MIPS, Alpha, SPARC, PA-RISC) renumber `O_CREAT`/`O_TRUNC`, which is one more reason the Stage-0 emitter keeps a per-target table instead of hard-coding `0x241` (not verified here: only the x86 headers are installed).

### 2.1.3 Freestanding formatted output: `mini_printf` (corrected, executed)

A seed or runtime that has no libc still needs a formatter for diagnostics (`[ERR_BOOT_002] ... errno=N`). The routine below supports `%s %d %u %x` (32-bit like C), `%ld %lu %lx` (64-bit), `%c` and `%%`; unknown conversions are skipped; a null `%s` prints `(null)`. Compared with the usual first draft it fixes: (1) one `write` per character, now one `write` per 256-byte buffer flush, with a loop on short writes and a retry on `-EINTR`; (2) `%d` read a full 64-bit slot, but C `%d` is `int`: the low 32 bits are now sign-extended (`%u/%x` zero-extended), and `l` selects 64 bits; (3) only the five register slots (`RSI..R9`) were read, so a sixth variadic argument read garbage: after the spill array the cursor now jumps to the caller's stack arguments at `[RBP+16]`; (4) the digit scratch buffer extended below `RSP` (into the red zone, which a signal can overwrite): the frame is now sized so that all live data lies above `RSP`; (5) the clobber set is explicit: `.Lput` preserves everything except `RAX, RCX, RDX, RSI, RDI, R11`, which is why loop state lives in `R8-R10, R12-R15, RBX`. The routine returns 0 in `RAX` (it does not count bytes).

Execution record: assembled with `as --64` and linked with `ld`; the test line below printed exactly what the C `printf` printed for the same arguments, including a `%d` argument whose upper 32 register bits were `0x1`, a `%ld` of `-5000000000`, a `%u` of `0xFFFFFFFF`, and the two arguments passed on the stack. A second test printed 40 lines of 130 bytes each (5200 bytes, 40 `write` calls under `strace -c`), `INT_MIN` for `%d`, `INT64_MIN` for `%ld`, and matched `printf` byte for byte except that `%s` of a null pointer prints `(null)` here (C leaves it undefined).

```gas
# Freestanding mini_printf for Linux x86-64 (System V AMD64 ABI), no libc.
# Build: as --64 mini_printf.s -o mini_printf.o && ld mini_printf.o -o mini_printf
.intel_syntax noprefix
.globl _start
.section .rodata
fmt:    .asciz "Hello %s! Score: %d, Temp: %d%% ld=%ld u=%u x=%x c=%c\n"
who:    .asciz "Hacker"
null_s: .asciz "(null)"
.section .text
_start:
    lea  rdi, [rip + fmt]
    lea  rsi, [rip + who]
    mov  rdx, 0x100001068            # %d reads only the low 32 bits: 4200
    mov  rcx, -15
    movabs r8, -5000000000           # %ld
    mov  r9d, 0xFFFFFFFF             # %u
    push 'Z'                         # 7th slot: %c  (pushed right to left)
    push 255                         # 6th slot: %x
    call mini_printf
    add  rsp, 16
    mov  eax, 231                    # exit_group(0)
    xor  edi, edi
    syscall

# mini_printf(const char *fmt, ...)  -- writes to fd 1, returns 0 in rax
# Conversions: %s %d %u %x (32-bit, like C) %ld %lu %lx (64-bit) %c %%
# Output is collected in a 256-byte stack buffer and written with one
# write(2) per flush (loops on short writes, retries -EINTR).
# Variadic arguments: rsi,rdx,rcx,r8,r9 are spilled to a local array; after
# the fifth the cursor jumps to the caller's stack arguments at [rbp+16].
# Frame (rbp-relative): -8..-40 saved rbx,r12-r15 | -80..-41 arg spill |
# -112..-80 digit scratch | -368..-112 output buffer (rsp = rbp-368, all
# live data is above rsp, nothing is placed in the red zone).
mini_printf:
    push rbp
    mov  rbp, rsp
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub  rsp, 328
    mov  [rbp - 80], rsi
    mov  [rbp - 72], rdx
    mov  [rbp - 64], rcx
    mov  [rbp - 56], r8
    mov  [rbp - 48], r9
    mov  rbx, rdi                    # format cursor
    lea  r12, [rbp - 80]             # next variadic slot
    lea  r14, [rbp - 368]            # output buffer base
    mov  r13, r14                    # output write cursor
.Lloop:
    movzx eax, byte ptr [rbx]
    test al, al
    jz   .Ldone
    inc  rbx
    cmp  al, '%'
    je   .Lspec
    call .Lput
    jmp  .Lloop
.Lspec:
    xor  r15d, r15d                  # r15 = 1 when an 'l' modifier was seen
.Lmod:
    movzx eax, byte ptr [rbx]
    test al, al
    jz   .Ldone
    inc  rbx
    cmp  al, 'l'
    jne  .Lconv
    mov  r15d, 1
    jmp  .Lmod
.Lconv:
    cmp  al, '%'
    je   .Lemit_char
    cmp  al, 's'
    je   .Lstr
    cmp  al, 'c'
    je   .Lchar
    cmp  al, 'd'
    je   .Lsigned
    cmp  al, 'u'
    je   .Lunsigned
    cmp  al, 'x'
    je   .Lhex
    jmp  .Lloop                      # unknown conversion: skipped
.Lemit_char:
    call .Lput
    jmp  .Lloop
.Lchar:
    call .Lnext_arg
    call .Lput
    jmp  .Lloop
.Lstr:
    call .Lnext_arg
    test rax, rax
    jnz  1f
    lea  rax, [rip + null_s]
1:  mov  r8, rax
2:  movzx eax, byte ptr [r8]
    test al, al
    jz   .Lloop
    call .Lput
    inc  r8
    jmp  2b
.Lsigned:
    call .Lnext_arg
    test r15, r15
    jnz  1f
    movsxd rax, eax                  # C int: sign-extend the low 32 bits
1:  lea  r8, [rbp - 80]
    mov  r9, r8                      # r9 = end of digit scratch (exclusive)
    xor  esi, esi                    # sign flag
    test rax, rax
    jns  2f
    neg  rax                         # INT64_MIN stays 2^63, read as unsigned
    mov  esi, 1
2:  mov  r10d, 10
    call .Ldigits
    test esi, esi
    jz   .Lemit
    dec  r8
    mov  byte ptr [r8], '-'
    jmp  .Lemit
.Lunsigned:
    mov  r10d, 10
    jmp  .Lunsigned_base
.Lhex:
    mov  r10d, 16
.Lunsigned_base:
    call .Lnext_arg
    test r15, r15
    jnz  1f
    mov  eax, eax                    # C unsigned int: zero-extend
1:  lea  r8, [rbp - 80]
    mov  r9, r8
    call .Ldigits
.Lemit:                              # write [r8, r9) through .Lput
    cmp  r8, r9
    jae  .Lloop
    movzx eax, byte ptr [r8]
    call .Lput
    inc  r8
    jmp  .Lemit
.Ldone:
    call .Lflush
    xor  eax, eax
    add  rsp, 328
    pop  r15
    pop  r14
    pop  r13
    pop  r12
    pop  rbx
    pop  rbp
    ret

# .Lnext_arg: rax = next 8-byte variadic slot (register spill, then stack)
.Lnext_arg:
    lea  rax, [rbp - 40]             # end of the spill array
    cmp  r12, rax
    jne  1f
    lea  r12, [rbp + 16]             # first stack argument
1:  mov  rax, [r12]
    add  r12, 8
    ret

# .Ldigits: rax = unsigned value, r10 = base; writes digits backwards ending
# at r8 (r8 moves down). Clobbers rax, rdx.
.Ldigits:
1:  xor  edx, edx
    div  r10
    add  dl, '0'
    cmp  dl, '9'
    jbe  2f
    add  dl, 39                      # ':' + 39 = 'a'
2:  dec  r8
    mov  [r8], dl
    test rax, rax
    jnz  1b
    ret

# .Lput: append al to the buffer, flush when full. Preserves everything
# except rax, rcx, rdx, rsi, rdi, r11.
.Lput:
    mov  [r13], al
    inc  r13
    lea  rcx, [r14 + 256]
    cmp  r13, rcx
    jb   1f
    call .Lflush
1:  ret

.Lflush:
    mov  rsi, r14
    mov  rdx, r13
    sub  rdx, rsi
    jz   .Lflush_end
.Lflush_try:
    mov  eax, 1                      # write
    mov  edi, 1
    syscall                          # clobbers rcx, r11; rsi, rdx, rdi kept
    cmp  rax, -4                     # -EINTR: retry
    je   .Lflush_try
    test rax, rax
    jle  .Lflush_end                 # error or zero: drop the buffer
    add  rsi, rax
    sub  rdx, rax
    jnz  .Lflush_try                 # short write: continue
.Lflush_end:
    mov  r13, r14
    ret
```

Expected output of the listing: `Hello Hacker! Score: 4200, Temp: -15% ld=-5000000000 u=4294967295 x=ff c=Z`.

### 2.1.4 32-bit x86 (i386) Linux reference

Not a Vetra target; recorded because 32-bit tool output and `-m32` test binaries still appear. `int 0x80` (or `sysenter` through the vDSO): number in `EAX`, arguments in `EBX, ECX, EDX, ESI, EDI, EBP`, result or `-errno` in `EAX`; the kernel preserves every other register. Numbers (from `asm/unistd_32.h`): `exit 1`, `read 3`, `write 4`, `open 5`, `close 6`, `mmap 90` (old single-structure form), `mmap2 192`, `exit_group 252`, `openat 295`. The C calling convention (`cdecl`) passes all arguments on the stack, pushed right to left, the caller removes them (`add esp, 4*n`), `EAX/ECX/EDX` are caller-saved and `EBX/ESI/EDI/EBP` callee-saved. A `write(1, msg, 17)` through `int 0x80` was assembled with `as --32`, linked with `ld -m elf_i386` and run (it printed the message, exit status 0).

## 2.2 Machine Code Instruction Emitters

```nasm
; ------------------------------------------------------------------------------
; Left-to-Right Single-Pass x86-64 Machine-Code Emitter (primitive_x86_64.asm)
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
    mov dword [r15 + 3], eax        ; eax = frame_size (multiple of 16)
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

### 2.2.1 Encoding of local-variable accesses (`ModRM` with `RBP` base)

`mov rax, [rbp+disp]` is `REX.W 8B /r` with `ModRM.mod = 01` (disp8) or `10` (disp32), `reg = 000 (RAX)`, `rm = 101 (RBP)`; Stage 0 picks the short form when `-128 <= disp <= 127`:

```nasm
; edi = signed displacement from RBP.  Emits `mov rax, [rbp+disp]`.
;   disp8 : 48 8B 45 dd              (4 bytes)
;   disp32: 48 8B 85 dd dd dd dd     (7 bytes)
emit_load_rax_rbp:
    cmp edi, -128
    jl  .d32
    cmp edi, 127
    jg  .d32
    mov eax, 0x00458B48             ; 48 8B 45 xx  (xx patched below)
    movzx ecx, dil
    shl ecx, 24
    or  eax, ecx
    mov dword [r15], eax
    add r15, 4
    ret
.d32:
    mov dword [r15], 0x00858B48     ; 48 8B 85 (4th byte overwritten by disp32 low byte)
    mov dword [r15 + 3], edi
    add r15, 7
    ret
```

The store form `mov [rbp+disp], rax` differs only in opcode `89` instead of `8B`.

### 2.2.2 Exact byte sequences emitted for the `Vetra-0` operator set

All forms below follow the SDM Vol. 2 opcode map; they are verified by the golden-table procedure of Section 10 (two independent assemblers + disassemblers), which is the normative check. `r/m` operands use `ModRM.mod = 11`; the table assumes the left operand lives in `RAX` and the right in `RBX` (`reg=011`) exactly as `emit_binop` in the master doc.

| `Vetra-0` operation | Instruction | Bytes |
| :--- | :--- | :--- |
| load imm64 | `mov rax, imm64` | `48 B8 <8 bytes>` (`REX.W B8+rd`) |
| load imm32 (zero-ext, value `0..2^32-1`) | `mov eax, imm32` | `B8 <4 bytes>` |
| load imm32 sign-extended | `mov rax, simm32` | `48 C7 C0 <4 bytes>` |
| `a + b` | `add rax, rbx` | `48 01 D8` |
| `a - b` | `sub rax, rbx` | `48 29 D8` |
| `a * b` | `imul rax, rbx` | `48 0F AF C3` |
| `a // b` (floor), `a % b` (floored) | `cqo; idiv rbx` then fix-up (Section 2.2.3) | `48 99 48 F7 FB` + fix-up |
| `a & b`, `a \| b`, `a ^ b` | `and/or/xor rax, rbx` | `48 21 D8` / `48 09 D8` / `48 31 D8` |
| `a <&s n` (shift left, count in `CL`) | `shl rax, cl` | `48 D3 E0` |
| `a >&s n` (logical right) / signed arithmetic right | `shr rax, cl` / `sar rax, cl` | `48 D3 E8` / `48 D3 F8` |
| `-a`, `~a` | `neg rax`, `not rax` | `48 F7 D8`, `48 F7 D0` |
| `a == b` etc. | `cmp rax, rbx; setcc al; movzx eax, al` | `48 39 D8` + `0F 9x C0` + `0F B6 C0` |
| cc codes (`0F 9x` / `0F 8x`) | `e=4, ne=5, l=C, ge=D, le=E, g=F, b=2, ae=3, be=6, a=7` | signed `l/ge/le/g`, unsigned `b/ae/be/a` |
| `!a` | `test rax, rax; sete al; movzx eax, al` | `48 85 C0` + `0F 94 C0` + `0F B6 C0` |
| load byte `load_u8(p + i)` | `movzx eax, byte [rax+rcx]` | `0F B6 04 08` |
| store byte | `mov [rax+rcx], dl` | `88 14 08` |
| local address | `lea rax, [rbp+disp8]` | `48 8D 45 dd` |
| call (pc-relative) | `call rel32` | `E8 <rel32>` |
| unconditional jump | `jmp rel32` | `E9 <rel32>` |
| conditional jump | `jcc rel32` | `0F 8x <rel32>` |
| push/pop argument spill | `push rax` / `pop rcx` | `50` / `59` |
| syscall | `syscall` | `0F 05` |
| indirect call through import slot (Win64) | `call [rip+disp32]` | `FF 15 <disp32>` |

`rel32` operands are relative to the address of the **next** instruction (`target - (site + 4)`); a `jcc`/`jmp`/`call` whose target is already known (backward branch) is emitted in its final form, a forward branch emits a `0` placeholder and a fix-up record.

### 2.2.3 Floor division and floored remainder

The conventions define `//` as floor division and `%` with the sign of the divisor ([`../conventions/constants,notations-and-operators.md`](../conventions/constants,notations-and-operators.md)); `idiv` truncates toward zero. Stage 0 emits the correction inline (the sequence is identical in the Stage-1 backend):

```nasm
; rax = a, rbx = b (b != 0, checked earlier: ERR_BOOT_* trap path calls $sys_exit)
;   cqo            48 99
;   idiv rbx       48 F7 FB        -> rax = trunc quotient, rdx = remainder (sign of a)
;   test rdx, rdx  48 85 D2        ; remainder zero => no fix-up
;   jz   .done     74 xx
;   mov  rcx, rdx  48 89 D1
;   xor  rcx, rbx  48 31 D9        ; sign differs from divisor?  (rem ^ b) < 0
;   jns  .done     79 xx
;   dec  rax       48 FF C8        ; quotient -= 1   (floor)
;   add  rdx, rbx  48 01 DA        ; remainder += b  (sign of divisor)
; .done:
```

`INT64_MIN // -1` raises `#DE` (divide error, SIGFPE on Linux) in hardware; Stage 0-generated code compares the divisor with `-1` (and the dividend with `INT64_MIN`) first and branches to the shared trap stub of the output program (stderr message, then `$sys_exit(1)`; master doc Section 2.1). Division by zero is `#DE` as well and is caught the same way (explicit test, no signal handler). `Vetra-0` `+ - *` wrap in two's complement (no overflow trap; the Language-1 `$overflow_checks` profile switch does not exist in the seed dialect).

> **PENDING CONVENTION (R2-I2-02)**: integer `/` between integer operands is undefined in the conventions (R2-A6-09: true division vs trap). `Vetra-0` therefore **rejects `/` on integer operands** (`ERR_BOOT_001`, "use `//`") and provides only `//` and `%` above. See `gaps/I2.md`.

### 2.2.4 Forward-branch and call fix-ups

Stage 0 records one 16-byte fix-up per unresolved forward reference in the patch table (`R14`): `{ site_ptr: u64, label_id: u64 }`. When a label is defined every pending record for that id is patched:

```nasm
; rdi = site (address of the rel32 field), rsi = target address
; Returns RAX = 0 on success, 4 (ERR_BOOT_004) if the displacement does not fit in int32.
patch_rel32:
    lea  rax, [rdi + 4]             ; address of next instruction
    sub  rsi, rax                   ; displacement
    movsxd rax, esi
    cmp  rax, rsi                   ; sign-extension round trip must be exact
    jne  .overflow
    mov  dword [rdi], esi
    xor  eax, eax
    ret
.overflow:
    mov  eax, 4
    ret
```

Because the whole codegen buffer is at most 8 MiB, a `rel32` always fits and the overflow path is a defensive check against corrupted records (Section 9.2 edge case 5).

### 2.2.5 Identifier hashing

Symbol names are interned as 64-bit **FNV-1a** hashes (offset basis `0xCBF29CE484222325`, prime `0x100000001B3`); the 64-byte symbol record stores the hash, so lookup is an open-addressed probe over the 2 MiB table. Collisions are resolved by comparing the original name bytes kept in the `.rodata` buffer.

```nasm
; rdi = ptr, rsi = len  ->  rax = FNV-1a 64-bit hash.  Clobbers rdx, r8.
fnv1a64:
    mov  rax, 0xCBF29CE484222325
    mov  r8,  0x100000001B3
.loop:
    test rsi, rsi
    jz   .done
    movzx edx, byte [rdi]
    xor  rax, rdx
    imul rax, r8
    inc  rdi
    dec  rsi
    jmp  .loop
.done:
    ret
```

This is the same function as `hash_fnv1a` in the master doc's `Vetra-0` example; Stage 1 re-implements it in `Vetra-0`, and a self-test asserts `fnv1a64("")==0xCBF29CE484222325` and `fnv1a64("a")==0xAF63DC4C8601EC8C`.

---

# 3. OUTPUT BINARY FORMATS EMITTED BY STAGE 0

Stage 0 writes a runnable executable with no assembler/linker involved. All header fields are emitted with canonical values, timestamps zero, so output is a pure function of the `Vetra-0` source (`Stage 2 == Stage 3` determinism, `ERR_BOOT_012`).

## 3.1 ELF64 executable (Linux, `EM_X86_64 = 0x3E`)

Layout (two `PT_LOAD` segments so no page is both writable and executable; `p_offset % p_align == p_vaddr % p_align` is mandatory):

```
file offset   vaddr        content
0x0000        0x400000     Elf64_Ehdr (64) | Elf64_Phdr[2] (112) | code | .rodata        (R+X)  entry = 0x4000B0
page-aligned  next page    initialized data (.data)  + .bss as memsz > filesz        (R+W)
```

Byte-exact `Elf64_Ehdr` (little-endian):

| Offset | Size | Field | Value |
| :-: | :-: | :--- | :--- |
| 0x00 | 4 | `e_ident[EI_MAG0..3]` | `7F 45 4C 46` |
| 0x04 | 1 | `EI_CLASS` | `02` (ELFCLASS64) |
| 0x05 | 1 | `EI_DATA` | `01` (little endian) |
| 0x06 | 1 | `EI_VERSION` | `01` |
| 0x07 | 1 | `EI_OSABI` | `00` (SYSV; `03` GNU only when `STB_GNU_UNIQUE`/ifuncs are used - never in Stage 0) |
| 0x08 | 8 | `EI_ABIVERSION` + padding | zero |
| 0x10 | 2 | `e_type` | `0002` (`ET_EXEC`) in Stage 0; `0003` (`ET_DYN`, PIE) from Stage 1 |
| 0x12 | 2 | `e_machine` | `003E` |
| 0x14 | 4 | `e_version` | `00000001` |
| 0x18 | 8 | `e_entry` | `0x4000B0` (= base + 64 + 2*56) |
| 0x20 | 8 | `e_phoff` | `0x40` |
| 0x28 | 8 | `e_shoff` | `0` (Stage 0 emits no section headers; `readelf -l` works, `readelf -S` shows none) |
| 0x30 | 4 | `e_flags` | `0` |
| 0x34 | 2 | `e_ehsize` | `0x40` |
| 0x36 | 2 | `e_phentsize` | `0x38` |
| 0x38 | 2 | `e_phnum` | `2` |
| 0x3A | 2 | `e_shentsize` | `0x40` |
| 0x3C | 2 | `e_shnum` | `0` |
| 0x3E | 2 | `e_shstrndx` | `0` |

`Elf64_Phdr` fields (56 bytes): `p_type u32, p_flags u32, p_offset u64, p_vaddr u64, p_paddr u64, p_filesz u64, p_memsz u64, p_align u64`. Segment 0: `PT_LOAD(1)`, `PF_R|PF_X = 5`, offset `0`, vaddr `0x400000`, `p_align 0x1000`. Segment 1: `PT_LOAD(1)`, `PF_R|PF_W = 6`, `p_filesz` = initialized data bytes, `p_memsz` = filesz + bss, same alignment. A `PT_GNU_STACK` (`0x6474E551`, flags `PF_R|PF_W`) header is added from Stage 1 so the kernel does not map an executable stack (legacy default when absent).

```nasm
; Tiny-ELF header template (Stage-0 data; patched fields marked <>)
elf_header:
    db 0x7F, "ELF", 2, 1, 1, 0
    times 8 db 0
    dw 2, 0x3E                     ; ET_EXEC, EM_X86_64
    dd 1                           ; e_version
    dq <entry>                     ; 0x4000B0
    dq 64, 0                       ; e_phoff, e_shoff
    dd 0                           ; e_flags
    dw 64, 56, 2, 64, 0, 0         ; ehsize, phentsize, phnum, shentsize, shnum, shstrndx
phdr_text:
    dd 1, 5
    dq 0, 0x400000, 0x400000
    dq <text_filesz>, <text_filesz>, 0x1000
phdr_data:
    dd 1, 6
    dq <data_off>, <data_vaddr>, <data_vaddr>
    dq <data_filesz>, <data_memsz>, 0x1000
```

The kernel (`fs/binfmt_elf.c`) needs only `PT_LOAD` and `e_entry`; `argc/argv/envp/auxv` are laid out at the initial `RSP` (`[rsp] = argc`, `[rsp+8] = argv[0]`, ...), which `_start` in Section 2.1 reads.

## 3.2 PE32+ executable (Windows, `IMAGE_FILE_MACHINE_AMD64 = 0x8664`)

Stage 0 emits: DOS header (`'MZ'`, `e_lfanew` at `0x3C` pointing to the PE header, usually `0x40` for a stub-free image) -> `'PE\0\0'` -> `IMAGE_FILE_HEADER` (20 bytes) -> `IMAGE_OPTIONAL_HEADER64` (240 bytes, 16 data directories) -> section table -> sections.

| Field | Value |
| :--- | :--- |
| `Machine` | `0x8664` |
| `TimeDateStamp` | `0` (determinism; MSVC `/Brepro` uses a content hash - Vetra uses zero) |
| `SizeOfOptionalHeader` | `0xF0` |
| `Characteristics` | `0x0022` (`EXECUTABLE_IMAGE | LARGE_ADDRESS_AWARE`) |
| `Magic` | `0x020B` (PE32+) |
| `AddressOfEntryPoint` | RVA of `_start` |
| `ImageBase` | `0x140000000` (default 64-bit EXE base) |
| `SectionAlignment` / `FileAlignment` | `0x1000` / `0x200` |
| `Subsystem` | `3` (`WINDOWS_CUI`, console) |
| `DllCharacteristics` | `0x8160` (`HIGH_ENTROPY_VA | DYNAMIC_BASE | NX_COMPAT | TERMINAL_SERVER_AWARE`); `DYNAMIC_BASE` requires a `.reloc` directory, so Stage 0 clears it (`0x8120`) and loads at the preferred base; Stage 1+ emits base relocations |
| `SizeOfStackReserve/Commit` | `0x100000` / `0x1000` |
| `NumberOfRvaAndSizes` | `16` (`[1]` Import, `[3]` Exception (`.pdata`), `[5]` Base Reloc) |

Sections (header = 40 bytes: `Name[8], VirtualSize, VirtualAddress, SizeOfRawData, PointerToRawData, ..., Characteristics`):

| Section | `Characteristics` | Content |
| :--- | :--- | :--- |
| `.text` | `0x60000020` (code, execute, read) | Stage-0 output code |
| `.rdata` | `0x40000040` (initialized data, read) | string literals, import tables (`.idata` may be merged here) |
| `.data` | `0xC0000040` (initialized data, read, write) | writable globals, bss via `VirtualSize > SizeOfRawData` |
| `.pdata` / `.xdata` | `0x40000040` | `RUNTIME_FUNCTION[]` and `UNWIND_INFO` (Section 7.2) |

Import directory entry (20 bytes, zero-terminated array): `OriginalFirstThunk` (ILT RVA), `TimeDateStamp=0`, `ForwarderChain=0`, `Name` (RVA of `"KERNEL32.dll"`), `FirstThunk` (IAT RVA). ILT/IAT are arrays of 8-byte thunks (bit 63 = ordinal; else RVA of `{u16 hint, name\0}`), zero-terminated. Imports required by Stage 0 (all `kernel32.dll`): `ExitProcess, GetStdHandle, WriteFile, ReadFile, CreateFileA, CloseHandle, VirtualAlloc, GetCommandLineA`. Calls are `call qword ptr [rip+IAT_slot]` (`FF 15 disp32`), with the Win64 shadow space of Section 1.3.

---

# 4. RING-0 `__pipeline__` ATOMIC DISPATCH (STAGE 2+)

In Stage 2+, the full asynchronous engine (`vetra/engines/execution/src/ring0_pipeline.vtra`) lowers the privileged Ring-0 supervisory waitlist using lock-free `cmpxchg16b` primitives on x86-64. "Ring 0" here is Vetra's **logical** supervisor level (`__pipeline__` is a registered required Ring-0 engine dunder, 128-bit class); in a hosted user-mode process it is realized in user space, under `$baremetal` it runs at CPL 0.

```nasm
; ------------------------------------------------------------------------------
; Ring-0 __pipeline__ PB-FCFE Enqueue Primitive (x86-64)
; Inputs:
;   RDI = Pointer to Ring0SupervisoryPipeline   (MUST be 16-byte aligned; Vetra aligns to 64)
;   RSI = Pointer to PipelineInstructionRecord (64 bytes, 64-byte aligned)
; Descriptor layout: [+0] head index (u64) | [+8] ABA generation (u64) | [+16] ring base
; CMPXCHG16B contract (SDM Vol. 2A): compares RDX:RAX with m128; if equal stores RCX:RBX and ZF=1,
; else loads m128 into RDX:RAX and ZF=0.  The LOCK prefix makes it a full memory barrier.
; ------------------------------------------------------------------------------
ring0_pipeline_enqueue_x86:
    push rbx
    push r12
    mov r12, rdi                    ; R12 = pipeline descriptor
    mov rax, [r12 + 0]              ; initial snapshot, low half = head index
    mov rdx, [r12 + 8]              ; high half = ABA generation counter
.retry_cas:
    mov rbx, rax
    inc rbx                         ; desired head = head + 1
    mov rcx, rdx
    inc rcx                         ; desired generation = generation + 1
    lock cmpxchg16b [r12]           ; on failure RDX:RAX already hold the fresh value -> loop without reloading
    jnz .retry_cas

    ; Slot acquired (RAX = old head index): write instruction record into pre-allocated ring buffer
    mov r8, [r12 + 16]              ; Ring buffer base
    and rax, 0x000FFFFF             ; Mask capacity (1M entries, power of two)
    shl rax, 6                      ; 64 bytes per PipelineInstructionRecord
    lea rdi, [r8 + rax]
    ; 64-byte record copy (AVX-512F path; guarded by the CPUID gate of Section 9.3)
    vmovdqu64 zmm0, [rsi]
    vmovdqu64 [rdi], zmm0
    ; Publish: a consumer must not read the slot before this store becomes visible.
    ; x86 TSO keeps stores ordered, so a plain store of the slot's sequence word suffices (Section 6).
    pop r12
    pop rbx
    ret

; Fallback record copy for CPUs without AVX512F (selected at load time):
;   movdqu xmm0,[rsi] ; movdqu xmm1,[rsi+16] ; movdqu xmm2,[rsi+32] ; movdqu xmm3,[rsi+48]
;   movdqu [rdi],xmm0 ; ... (4 x 16 B)       -- or `mov ecx,8 ; rep movsq`
```

Properties: **lock-free** (system-wide progress; a failed CAS means another producer advanced), **ABA-safe** via the generation counter in the upper 64 bits, **wait-free dequeue not claimed** (single consumer per slot via sequence word). `CMPXCHG16B` availability is `CPUID.01H:ECX[13]` (`CX16`); Vetra refuses to start the Ring-0 pipeline without it (`ERR_BOOT_006`). The vector number used for the supervisory preemption software interrupt (`int 0x2A`) is Vetra-reserved and meaningful only under `$baremetal`; in hosted mode preemption uses the `$tc` signal/APC path.

---

# 5. AVX-512 & INTEL AMX ASYNCHRONOUS COPROCESSOR ACCELERATION

For high-throughput tensor operations (`$tensor`, `$mat`, `$vec`), Stage-2+ emits AVX-512 vector pipelines and Intel AMX systolic tile instructions.

## 5.1 Feature detection (SDM Vol. 1 §14, Vol. 2A `CPUID`, Vol. 2B `XGETBV`)

| Feature | CPUID bit | `XCR0` requirement |
| :--- | :--- | :--- |
| `AVX2` | leaf 7 sub 0, `EBX[5]` | bits 1,2 (SSE, AVX state) |
| `AVX512F` | leaf 7 sub 0, `EBX[16]` | bits 5,6,7 (opmask, `ZMM_Hi256`, `Hi16_ZMM`) |
| `AVX512BW` / `DQ` / `VL` | `EBX[30]` / `EBX[17]` / `EBX[31]` | same |
| `AVX512_VNNI` | leaf 7 sub 0, `ECX[11]` | same |
| `AVX512_BF16` | leaf 7 sub 1, `EAX[5]` | same |
| `AVX512_FP16` | leaf 7 sub 0, `EDX[23]` | same |
| `AVX512_IFMA` | leaf 7 sub 0, `EBX[21]` | same |
| `AMX-TILE` / `AMX-INT8` / `AMX-BF16` | leaf 7 sub 0, `EDX[24]` / `EDX[25]` / `EDX[22]` | bits 17,18 (`TILECFG`, `TILEDATA`) |
| `AMX-FP16` / `AMX-COMPLEX` | leaf 7 sub 1, `EAX[21]` / `EDX[8]` | same |
| `CX16` / `OSXSAVE` | leaf 1, `ECX[13]` / `ECX[27]` | `OSXSAVE` must be 1 before executing `XGETBV` |

Both the CPUID bit **and** the `XCR0` bits must be set; checking only CPUID raises `#UD` on guests/OSes that mask XSAVE state (Section 9.2).

## 5.2 AMX operating contract

AMX adds 8 tile registers `TMM0-7`, each `rows <= 16` by `colsb <= 64` bytes (1 KiB maximum), described by a 64-byte `TILECFG` loaded with `ldtilecfg`:

| `TILECFG` offset | Size | Meaning |
| :-: | :-: | :--- |
| 0 | 1 | `palette_id` (`1` = 8 tiles of up to 16x64 B; `0` = tiles disabled) |
| 1 | 1 | `start_row` (restart point after a fault; `0` normally) |
| 2..15 | 14 | reserved (must be 0) |
| 16..47 | 16 x u16 | `colsb[0..15]` - bytes per row of each tile |
| 48..63 | 16 x u8 | `rows[0..15]` - number of rows of each tile |

On Linux a process must request permission for the dynamically-enabled `XTILEDATA` state before the first use (otherwise `SIGILL`): `arch_prctl(ARCH_REQ_XCOMP_PERM = 0x1023, XFEATURE_XTILEDATA = 18)` (Linux 5.16+). Windows enables AMX when `XFEATURE_MASK` supports it (11 22H2+).

```nasm
section .data
align 64
amx_tilecfg_16x16_bf16:                 ; palette 1; TMM0=C (16 rows x 64 B = 16x16 fp32), TMM1=A, TMM2=B
    db 1, 0                             ; palette_id, start_row
    times 14 db 0
    dw 64, 64, 64, 0, 0, 0, 0, 0        ; colsb[0..7]
    times 16 db 0                       ; colsb[8..15]
    db 16, 16, 16, 0, 0, 0, 0, 0        ; rows[0..7]
    times 8 db 0                        ; rows[8..15]

section .text
; ------------------------------------------------------------------------------
; Fused matrix-multiply tile kernel using Intel AMX (BF16):
;   C[16x16 fp32] += sum over k-blocks of A[16x32 bf16] * B[32x16 bf16]
; Tile shape rules for TDPBF16PS dst, a, b (SDM Vol. 2): dst = M rows x N dwords,
; a = M rows x K pairs (colsb = 4*K bytes), b = K rows x N pairs (colsb = 4*N bytes, VNNI layout:
; for each k-pair row, the two consecutive bf16 of each column are adjacent).  K = 16 pairs = 32 bf16.
; The three tile registers MUST be distinct (otherwise #UD).
; Inputs (SysV): RDI = &C (fp32, row stride RSI bytes), RDX = &A (bf16, row stride RCX bytes),
;                R8  = &B (VNNI-packed bf16, row stride R9 bytes),
;                stack arg [rsp+8] = k_blocks (each block = 32 k-elements)
; ------------------------------------------------------------------------------
vetra_amx_gemm_16x16_bf16:
    push rbx
    mov  rbx, [rsp + 16]                ; k_blocks (after push rbx)
    lea  rax, [rel amx_tilecfg_16x16_bf16]
    ldtilecfg [rax]
    tilezero tmm0                       ; accumulator C
.kloop:
    test rbx, rbx
    jz   .store
    tileloadd tmm1, [rdx + rcx]         ; A block: base RDX, stride RCX (SIB index = stride)
    tileloadd tmm2, [r8  + r9]          ; B block: base R8,  stride R9
    tdpbf16ps tmm0, tmm1, tmm2          ; tmm0 += tmm1 * tmm2  (bf16 pairs -> fp32)
    add  rdx, 64                        ; next 32 bf16 along K for A (64 bytes)
    mov  rax, r9
    shl  rax, 4                         ; next 16 k-pair rows of B = 16 * stride
    add  r8, rax
    dec  rbx
    jmp  .kloop
.store:
    tilestored [rdi + rsi], tmm0        ; write C tile (accumulate-into-memory is done by the caller via tileloadd of C first)
    tilerelease                         ; return TMM state to INIT so XSAVE stays cheap
    pop  rbx
    ret
```

Notes: `tdpbf16ps` accumulates in `fp32` with round-to-nearest-even and **flushes denormals**; the tensor engine's `$deterministic` mode therefore forbids AMX for bit-exact reductions unless the reference path also flushes. Integer variants: `tdpbssd/tdpbsud/tdpbusd/tdpbuud` (int8 x int8 -> int32, `K = 64` bytes per row). Other VNNI/AVX-512 building blocks Vetra's `$vec`/`$mat` lowering uses: `vdpbf16ps` (BF16 dot), `vpdpbusd`/`vpdpwssd` (int8/int16 dot, AVX512-VNNI), `vfmadd231ps/ph` (FMA), `vpmadd52luq/huq` (IFMA for big-integer/Montgomery), `vpopcntq`, `vgf2p8affineqb` (GF(2^8) for erasure coding), `vpshufbitqmb`, `vpermb`/`vpermi2b` (byte table lookups for the regex DFA engine), `vpcompress*`/`vpexpand*` (stream compaction). Optional: **AVX10** (converged vector ISA, AVX10.1/10.2) and **APX** (`R16-R31` via the `REX2` prefix `0xD5`, NDD 3-operand forms, `CCMP`/`CTEST`, `PUSH2/POP2`) are target features (`target_feature = "apx_f"`) enabled only for Stage-2+ `$release`, never in `$bootstrap`.

> Asynchronous behaviour: a tile kernel is a leaf compute region (`COMPUTE` class: pure, no gates). The tensor engine enqueues it as a work item on a `$tc` worker; the caller observes completion through `$handle[T]` (`ASYNC`). The only synchronous gates on this path are `ldtilecfg`/`tilerelease` ordering (per-worker) and the OS permission request.

---

# 6. MEMORY MODEL & ATOMIC LOWERING TABLE

x86-64 implements **TSO** (SDM Vol. 3A §8.2): loads are not reordered with older loads, stores are not reordered with older stores, stores are not reordered with older loads **except** that a load may pass an older store to a *different* address (store-buffer forwarding). Locked instructions and `XCHG` with memory are full barriers; `MFENCE` orders all prior loads/stores before later ones; `SFENCE` orders non-temporal stores; `LFENCE` serializes instruction dispatch (used as a speculation barrier). Lowering of Vetra `$atomic` operations ([`../std/core/std-sync-library.md`](../std/core/std-sync-library.md), [`../std/core/std-concurrency-library.md`](../std/core/std-concurrency-library.md)):

| Vetra operation / order | x86-64 lowering |
| :--- | :--- |
| `load(Relaxed/Acquire/SeqCst)` | plain `mov` (TSO gives acquire for free; `SeqCst` loads need no fence when all `SeqCst` stores use `xchg`) |
| `store(Relaxed/Release)` | plain `mov` |
| `store(SeqCst)` | `xchg [m], r` (implicit lock, preferred) or `mov` + `mfence` |
| `fetch_add/sub` | `lock xadd [m], r` |
| `fetch_and/or/xor` (result used) | `cmpxchg` loop; (result unused) `lock and/or/xor [m], r` |
| `swap` | `xchg [m], r` |
| `compare_exchange` (all orders) | `lock cmpxchg [m], r` (`ZF` result; success order SeqCst on x86) |
| 128-bit `compare_exchange` | `lock cmpxchg16b` (16-byte aligned, `CX16` required) |
| `fence(Acquire/Release/AcqRel)` | compiler barrier only (no instruction) |
| `fence(SeqCst)` | `mfence` (or a dummy `lock or dword [rsp], 0`, cheaper on Intel) |
| `MemoryOrder::Consume` | treated as `Acquire` (see `std-concurrency-library.md`) |
| MMIO / device-ordering barrier (`$baremetal`) | `mfence` (UC/WC regions); non-temporal stores need `sfence` |
| spin-wait hint | `pause` (`F3 90`); `tpause`/`umwait` (WAITPKG) for timed waits |

Self-modifying code (Stage-2+ interpreter OSR JIT) requires only a store followed by a serializing/branch transition on x86 (cross-modifying code needs the SDM Vol. 3A §8.1.3 protocol); AArch64 instead needs `dc cvau`/`ic ivau`/`isb` ([`vetra-bootstrap-arch-aarch64.md`](vetra-bootstrap-arch-aarch64.md)).

---

# 7. UNWIND, DEBUG INFO & EXCEPTION METADATA

## 7.1 DWARF call-frame information (Linux, Stage 1+)

x86-64 DWARF register numbers (psABI Table 3.36): `0 RAX, 1 RDX, 2 RCX, 3 RBX, 4 RSI, 5 RDI, 6 RBP, 7 RSP, 8-15 R8-R15, 16 return-address column, 17-32 XMM0-15, 33-40 ST0-7, 41-48 MM0-7, 49 RFLAGS, 50-55 ES CS SS DS FS GS`. The generated `.eh_frame` CIE uses `code_alignment_factor = 1`, `data_alignment_factor = -8`, `return_address_register = 16`, initial instructions `DW_CFA_def_cfa r7, 8; DW_CFA_offset r16, 1` (return address at `CFA-8`). The standard frame emitted by Section 2.2's prologue is described by the FDE program:

| After instruction | CFI |
| :--- | :--- |
| `push rbp` | `DW_CFA_def_cfa_offset 16; DW_CFA_offset r6, 2` (RBP saved at `CFA-16`) |
| `mov rbp, rsp` | `DW_CFA_def_cfa_register r6` |
| `leave`/epilogue | `DW_CFA_def_cfa r7, 8` |

`$try`/`$catch` lowers to zero-cost landing pads described in `.gcc_except_table`-style LSDA tables plus the personality routine `vetra_eh_personality`; Phase-2 unwind runs `$defer`/`$drop` in LIFO order. Debug info is DWARF v5 (`.debug_info/.debug_abbrev/.debug_line/.debug_str_offsets/.debug_rnglists`), consumed by the debug engine ([`../engines/debug-engine.md`](../engines/debug-engine.md)).

## 7.2 Win64 `.pdata` / `.xdata`

`RUNTIME_FUNCTION { u32 BeginAddress; u32 EndAddress; u32 UnwindInfoAddress }` (all RVAs, sorted by `BeginAddress`, binary-searched by the OS). `UNWIND_INFO { u8 Version:3|Flags:5; u8 SizeOfProlog; u8 CountOfCodes; u8 FrameRegister:4|FrameOffset:4; UNWIND_CODE codes[] ; [handler RVA + data] }`. Unwind operations emitted for the Vetra prologue: `UWOP_PUSH_NONVOL (0)` for `push rbp`, `UWOP_SET_FPREG (3)` for `mov rbp, rsp` (`FrameRegister = 5`), `UWOP_ALLOC_SMALL (2)` for frames `8..128` bytes or `UWOP_ALLOC_LARGE (1)` above. Language-specific handlers (`UNW_FLAG_EHANDLER/UHANDLER`) point at `vetra_seh_handler`, which maps `EXCEPTION_ACCESS_VIOLATION`, `EXCEPTION_INT_DIVIDE_BY_ZERO`, `EXCEPTION_STACK_OVERFLOW` into the `E8xxx`/`E0xxx` diagnostic path. CodeView/PDB generation is an optional Stage-2+ tool (`vetra-pdbgen`) not needed for `Stage 2 == Stage 3`.

## 7.3 Control-flow integrity (optional, `$release`)

CET Indirect Branch Tracking: emit `endbr64` (`F3 0F 1E FA`) at every indirect-call target; shadow stack needs no instrumentation (hardware `CALL`/`RET` maintain it) but `longjmp`-like stack switching in `$routine` context switches must use `rdsspq`/`incsspq`/`rstorssp`. The `$bootstrap` profile emits neither (determinism: byte layout must not depend on host CET policy).

---

# 8. `$X86BootstrapFSM` (`$stmac`)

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

# 9. REFERENCE SUPPLEMENT: x86-64 ABI CONTRACTS, CPUID GATING, EDGE CASES & VERIFICATION

## 9.1 x86-64 ABI, Alignment & Memory-Ordering Contract

| Property | Specification |
| :--- | :--- |
| System V AMD64 ABI | `RDI`, `RSI`, `RDX`, `RCX`, `R8`, `R9` int args; `XMM0..7` float args; `RAX`/`RDX` return; `RBX, RBP, R12..R15` callee-saved |
| Windows x64 ABI | `RCX`, `RDX`, `R8`, `R9` int args + 32-byte shadow space; `XMM6..15` callee-saved |
| Stack alignment | `RSP` MUST be 16-byte aligned immediately before `CALL` (`RSP % 16 == 8` on callee entry) |
| Atomic / Ring-0 CAS | `LOCK CMPXCHG16B` requires 16-byte aligned descriptor (`RDX:RAX` expected, `RCX:RBX` desired) |
| Feature probing | `CPUID` leaf `0x07` (`AVX-512F`, `AMX-BF16`, `AMX-TILE`) + `XGETBV(0)` OS XSAVE mask check |
| Memory ordering | x86-TSO (Section 6); atomics lowered per the table |
| Execution class | Everything in Sections 2-3 is `COMPUTE`/seed-synchronous; Section 4's slot commit is a `SYNC-GATE`; Section 5 kernels are `ASYNC` via `$handle[T]` |

## 9.2 Edge Cases & Failure Modes

1. **Missing `OSXSAVE` for AVX-512 / AMX**: Checking `CPUID` alone without `XGETBV(0)` (`ZMM`/`TILE` XCR0 bits) causes `#UD` on VMs/OSes that disable XSAVE; `vetrac` emits both checks.
2. **AMX `TILERELEASE` omission**: Exiting a function without `tilerelease` leaves `TMM` state dirty, penalizing subsequent `XSAVE` context switches; compiler inserts `tilerelease` on every exit/unwind path.
3. **Unaligned `CMPXCHG16B`**: Passing a non-16-byte aligned pointer triggers `#GP(0)`; Ring-0 `__pipeline__` descriptors enforce `align(64)` at compile time.
4. **AVX-512 frequency throttling**: On older Intel cores, heavy `ZMM` usage may downclock; `--mcpu` tuning selects `YMM` (256-bit) when throughput-per-watt favors AVX2.
5. **Branch displacement overflow**: forward `rel32` fix-ups are range-checked (`patch_rel32`); a record pointing outside the 8 MiB codegen buffer is `ERR_BOOT_004`.
6. **`mmap` failure**: `RAX` in `[-4095,-1]` after the syscall -> `ERR_BOOT_002`; Stage 0 prints `[ERR_BOOT_002] arena allocation failed (errno=N)` using `$sys_write(2, ...)` and exits with status `1` (Stage 0 is not the `vetra` CLI; the `vetra bootstrap` driver maps its own failures to the CLI exit-code table).
7. **AMX permission not granted (Linux)**: `arch_prctl(0x1023, 18)` returns `-EINVAL`/`-ENXIO` when the CPU/kernel lacks AMX; the CPUID gate then selects `avx512_vnni`/`avx2_fma` (Section 9.3).
8. **`INT64_MIN // -1` / divide by zero**: hardware `#DE`; Stage 0 pre-tests the divisor (Section 2.2.3) so no signal handler is needed.
9. **`syscall` clobbers `RCX`/`R11`**: Stage 0 never keeps live values in these across `syscall` (Vetra-0 code keeps all locals in `[RBP-off]`).
10. **Win64 stack probes**: frames above 4096 bytes without `vetra_chkstk` skip the guard page and fault on the next access; the code generator inserts the probe call when `frame_size >= 4096`.

## 9.3 Pure-Vetra CPUID Feature Gate Example

```vetra
$@derive(Clone, Default)
$struct: CpuidRegs {
    uint32 eax;
    uint32 ebx;
    uint32 ecx;
    uint32 edx;
}

$@derive(Clone, Default, PartialEq)
$struct: X86Features {
    bool cx16;
    bool avx2;
    bool avx512f;
    bool avx512_vnni;
    bool amx_tile;
    bool amx_bf16;
}

# Decode CPUID(7,0) plus CPUID(1,0).ECX and the XCR0 mask into usable features.
# Execution class: COMPUTE (pure); the CPUID/XGETBV instructions themselves live in the
# assembly runtime stub that fills `CpuidRegs` (one-time seed-synchronous probe at startup).
$fn:"decode_x86_features"(CpuidRegs leaf1, CpuidRegs leaf7, uint64 xcr0) -> X86Features {
    $var: bool osxsave <- ((leaf1.ecx >&s 27) & 1) == 1;
    $var: bool ymm_ok  <- osxsave && ((xcr0 & 0x6) == 0x6);         # XCR0[1:2] SSE+AVX state
    $var: bool zmm_ok  <- ymm_ok && ((xcr0 & 0xE0) == 0xE0);        # XCR0[5:7] opmask + ZMM
    $var: bool tile_ok <- osxsave && ((xcr0 & 0x60000) == 0x60000); # XCR0[17:18] TILECFG+TILEDATA
    $var: X86Features f <- X86Features::default();
    f.cx16        <- ((leaf1.ecx >&s 13) & 1) == 1;
    f.avx2        <- ymm_ok && (((leaf7.ebx >&s 5) & 1) == 1);
    f.avx512f     <- zmm_ok && (((leaf7.ebx >&s 16) & 1) == 1);
    f.avx512_vnni <- zmm_ok && (((leaf7.ecx >&s 11) & 1) == 1);
    f.amx_tile    <- tile_ok && (((leaf7.edx >&s 24) & 1) == 1);
    f.amx_bf16    <- tile_ok && (((leaf7.edx >&s 22) & 1) == 1);
    $ret f;
}

$fn:"select_x86_matmul_isa"(X86Features f) -> str {
    if (f.amx_tile && f.amx_bf16)   { $ret "amx_tdpbf16ps"; }
    if (f.avx512f && f.avx512_vnni) { $ret "avx512_vnni"; }
    if (f.avx2)                     { $ret "avx2_fma"; }
    $ret "sse2_baseline";
}

$test: "x86_gate_requires_xcr0" {
    # AVX-512F advertised by CPUID but OS did not enable ZMM state => must not select it.
    $var: CpuidRegs l1 <- CpuidRegs::default();
    $var: CpuidRegs l7 <- CpuidRegs::default();
    l1.ecx <- 1 <&s 27;                       # OSXSAVE
    l7.ebx <- 1 <&s 16;                       # AVX512F
    l7.ecx <- 1 <&s 11;                       # AVX512_VNNI
    assert_eq(select_x86_matmul_isa(decode_x86_features(l1, l7, 0x7)), "sse2_baseline");
    assert_eq(select_x86_matmul_isa(decode_x86_features(l1, l7, 0xE7)), "avx512_vnni");
}
```

> The `$var: T x <- e;` and `<&s`/`>&s` forms follow the conventions ([`../conventions/constants,notations-and-operators.md`](../conventions/constants,notations-and-operators.md) §4); `uint32` shifts of a runtime value use the scalar bit-shift operators, not `<<`/`>>` (those are magnitude comparisons).

## 9.4 Performance, Platform & Test Guidance

- **Performance notes**: Use `VMOVDQU64`/`MOVNTDQ` for 64-byte Ring-0 `__pipeline__` transfers; keep hot `__stackpointer__` loops free of `MFENCE` where TSO store-load order suffices. A Stage-0 compile of `bootstrap_compiler.vtra` is dominated by `$sys_read`/`$sys_write` and the symbol-table probe; there is no I/O buffering other than the arenas.
- **Test & verification**: Verify Stage-0 `primitive_x86_64.asm` -> Stage-1 -> Stage-2 == Stage-3 SHA-256 bit-identity on Linux ELF64 and Windows PE32+, and test AMX/AVX-512 under Intel SDE (`sde64`).
- **Benchmark example**:

```vetra
$bench: "x86_feature_gate_decode"(iterations: 1_000_000, warmup: 10_000) {
    $var: CpuidRegs l1 <- CpuidRegs::default();
    $var: CpuidRegs l7 <- CpuidRegs::default();
    black_box(select_x86_matmul_isa(decode_x86_features(l1, l7, 0xE7)));
}
```

## 9.5 Hyper-Async vs. Minimal x86-64 Synchronous Gates

Only required, necessary, and important Vetra-internal and x86-64 backend-necessary primitives execute synchronously; everything else executes asynchronously via `$intr`, `$intr_cycle`, `$async`, and `$handle[T]`:

| Execution Mode | x86-64 Operations |
| :--- | :--- |
| **Minimal Synchronous Gates (Internal & Backend-Necessary Only)** | Top-half ISR vector ack (`<50ns`), `SYSCALL` / `SYSENTER` trap entry, `LOCK CMPXCHG16B` Ring-0 `__pipeline__` slot commit, `INVLPG` / TLB shootdown commit, `MFENCE` MMIO barrier, `DR0-DR7` breakpoint arm, and catastrophic `$boot_hot_ckpt_zone` (`E8314`) flush |
| **Asynchronous Execution (`$intr`/`$intr_cycle` & `$async`)** | Bottom-half `$intr` deferral, PB-FCFE worker dequeue, AVX-512/AMX batch dispatch, `$vmem` DMA tier migrations, `$spec_predict` tile pre-arming, and all userland/stdlib I/O |

---

# 10. CROSS-CHECKING ENCODINGS: ASSEMBLERS, DISASSEMBLERS, EMULATORS

Because the seed is hand-written machine-code emission, encoding mistakes are the dominant bootstrap risk. The verification matrix (run by `vetra bootstrap --verify-encodings` and in CI) is:

| Check | Tool | What it proves |
| :--- | :--- | :--- |
| Byte-for-byte golden table of Section 2.2.2 | `nasm -f bin` and GNU `as` (two independent assemblers) assemble the *same textual sequences*; outputs must be identical to each other and to Stage 0's emitted bytes | emitter correctness without trusting either tool alone (feeds the DDC procedure in [`../engines/compilation-engine.md`](../engines/compilation-engine.md) §11.4) |
| Disassembly round trip | `objdump -D -b binary -mi386:x86-64 -M intel`, `ndisasm -b 64`, and Stage-1's own decoder | every emitted byte decodes to the intended instruction with the intended length |
| ELF validity | `readelf -h -l`, `eu-readelf`, kernel `execve` | header/phdr conformance (Section 3.1) |
| PE validity | `llvm-readobj`-free path: `objdump -x` (binutils PE), `wine` smoke run, Windows `CreateProcess` | Section 3.2 conformance |
| Instruction-set coverage | Intel SDE (`sde64 -- ./stage1_vetrac`), `qemu-x86_64` user-mode with `-cpu max` | AVX-512/AMX paths on hosts lacking them |
| Determinism | `sha256sum` of two builds with different working directories, wall-clock time, `ASLR` seeds | Stage-0 output is a pure function of the source |

> Using `objdump`/`readelf` in the verification path does not make the bootstrap depend on LLVM or GNU toolchains: these tools only *observe* bytes; nothing they produce feeds back into the lineage.

## Cross-Links
[`vetra-asm-self-hosting-bootstrap.md`](vetra-asm-self-hosting-bootstrap.md) · [`vetra-bootstrap-arch-aarch64.md`](vetra-bootstrap-arch-aarch64.md) · [`targets.md`](targets.md) · [`../engines/compilation-engine.md`](../engines/compilation-engine.md) · [`../engines/execution-engine.md`](../engines/execution-engine.md) · [`../engines/tensor-engine.md`](../engines/tensor-engine.md)
