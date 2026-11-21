# x86_64 FreeBSD seed kit

Static ELF64, triple `x86_64-unknown-freebsd`.

## ABI and OS notes

- `syscall` instruction, `rax` = number, `rdi rsi rdx r10 r8 r9`; failure sets the carry flag and `rax` = errno: every wrapper folds this into `-errno`.
- The ELF note `.note.tag` ("FreeBSD", ABI tag) and `EI_OSABI` = 9 (container writer) identify the ABI.
- `stat` is `fstatat(AT_FDCWD)`, `getdents` is the FreeBSD 12 call, `futex` is `_umtx_op` (UMTX_OP_WAIT_UINT_PRIVATE / WAKE_PRIVATE), threads are `thr_new` with a boot stub that ends in `thr_exit`, TLS is `sysarch(AMD64_SET_FSBASE)`, `getrandom` is the system call (FreeBSD 12+).
- Signals use `sigaction`; the kernel provides the signal trampoline, so no user restorer is installed.
- There is no `brk`: `vt_sys_brk` returns `-ENOSYS`.

## Verification

Assembled and link-checked for the triple. Numbers not present in the reference table (`_umtx_op`, `thr_new`, `thr_exit`, `thr_self`, `getrandom`, `sysarch`, `fstat`, `fstatat`) are filled from the platform headers (see `GAPS.md`). Not executed.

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
