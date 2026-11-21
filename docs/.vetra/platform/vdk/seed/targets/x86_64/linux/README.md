# x86_64 Linux seed kit

Static, libc-free ELF64 programs. Triple `x86_64-unknown-linux-gnu`.

## ABI and OS notes

- Entry `_start`: `[rsp]` = argc, argv, envp, auxv. The kit records AT_PAGESZ, AT_RANDOM and the vdso (AT_SYSINFO_EHDR), aligns the stack to 16 and calls `vt_main(argc, argv, envp)`; its result is the exit status (`exit_group`).
- Syscalls: `syscall` instruction, `eax` = number, `rdi rsi rdx r10 r8 r9`, result `rax`, errors are `-errno` (value in [-4095, -1]). `rcx` and `r11` are clobbered by the kernel.
- Seed convention is System V: args `rdi rsi rdx rcx r8 r9`, result `rax`, callee-saved `rbx rbp r12-r15`, stack 16-byte aligned at each call.
- `open` is `openat(AT_FDCWD)`, `accept` is `accept4(0)`, `futex_wait/wake` use FUTEX_PRIVATE, `thread_create` is a raw `clone` (VM, FS, FILES, SIGHAND, THREAD, SYSVSEM, optional SETTLS) whose child runs `fn(arg)` and ends with `exit` (not `exit_group`).
- Signals: `vt_sys_sigaction` installs a `rt_sigaction` record with SA_RESTORER (`vt_sigreturn_tramp`) and SA_SIGINFO; the handler receives `(sig, siginfo*, ucontext*)`.
- TLS: `arch_prctl(ARCH_SET_FS)`; `fs:[0]` holds the self pointer.
- JIT: `mmap` RW, flip with `mprotect` RW <-> RX (never both), `cpuid` serialises.

## Verification

Executed natively: the full selftest (getpid, open/write/close, mmap/munmap, clock, getrandom, atomics, cmpxchg16b, futex, pipe, signal delivery, TLS, coroutine switch, eight-argument C call, JIT, thread). The container writers run here and the ELF output executes. `hdrtest.s` (container writers) and `wintest.s` (Windows text helpers) are native test programs that live next to the kit but are not part of its image. See `GAPS.md` in `../..`.

## Files

| File | Content |
| :--- | :--- |
| `target.inc` | flags of this kit (object format, OS family) |
| `start.s` | entry point, argv / envp capture, stack alignment, exit |
| `syscalls.s` | the OS layer: every `vt_sys_*` call the compiler, JIT, runtime and std need |
| `abi.s` | calling-convention trampolines, coroutine switch, JIT <-> interpreter frames |
| `tls.s` | thread-local block (thread pointer or TEB slot) |
| `atomics.s` | lock-prefixed primitives, fences, double-width compare-exchange |
| `jit.s` | code cache: write-then-execute switching, serialising flush, call-site patching |
| `header.s` | executable container templates (ELF, PE/COFF, Mach-O) and the patch and layout routines |
| `selftest.s` | exit-code self test (`vt selftest ok` on success, status 0) |
| `sysall.inc` | generated: every system-call number of the platform that the reference tables list |

All shared code lives in `vetra/platform/vdk/seed/targets/common/`; the files above only select the flags and include it. Assemble with
`sh platform/vdk/tools/seed_targets/asm_target.sh ARCH OS OUTDIR`; the tests are `tests/platform/vdk/seed_targets/run.sh`.
