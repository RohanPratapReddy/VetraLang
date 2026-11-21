# x86_64 macOS seed kit

Mach-O x86_64, triple `x86_64-apple-macos`. Static executable with `LC_UNIXTHREAD` (no dyld) where the OS allows it; `vt_c_main_entry(argc, argv, envp)` is the `LC_MAIN` shape for dyld-launched programs.

## ABI and OS notes

- `syscall`, class offset in `eax`: BSD class `0x2000000 | n`, Mach traps `0x1000000 | n`, machdep `0x3000000 | n` (`thread_fast_set_cthread_self64` sets the `gs` base). Arguments `rdi rsi rdx r10 r8 r9`; failure = carry flag with `rax` = errno, folded to `-errno`.
- Stack: 16-byte aligned at every call (the same System V rule); no red zone use in the kit. No libSystem means no `mach_absolute_time`: `clock_gettime` is `gettimeofday` (microseconds), `nanosleep` is `select`.
- `futex` is `__ulock_wait` / `__ulock_wake` (UL_COMPARE_AND_WAIT with ULF_NO_ERRNO, microsecond timeouts, wake-all flag).
- Signals: `sigaction` with a user trampoline that calls `sigreturn(uctx, style)`.
- JIT: `mmap(MAP_JIT)` RWX. On x86_64 there is no per-thread write-protect toggle (`pthread_jit_write_protect_np` is arm64 only), so `vt_jit_write_begin/end` are no-ops plus a serialising flush. Hardened-runtime processes need the `com.apple.security.cs.allow-jit` entitlement.
- Threads are not implemented (needs `bsdthread_register` plus the pthread start glue): `vt_sys_thread_create` returns `-ENOSYS`.

## Verification

Assembled for the triple, Mach-O structure checked (`__text`, `__data`, class-2 numbers); the container writer's Mach-O output parses with llvm-objdump. Not executed (no macOS host).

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
`sh platform/vdk/tools/seed_targets/asm_target.sh ARCH OS OUTDIR`; the tests are `tests/platform/vdk/seed/targets/run.sh`.
