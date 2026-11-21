# x86_64 NetBSD seed kit

Static ELF64, triple `x86_64-unknown-netbsd`.

## ABI and OS notes

- `syscall`, `rax` = number, `rdi rsi rdx r10 r8 r9`, carry flag = error, folded to `-errno`.
- `.note.netbsd.ident` identifies the ABI. Numbers for the versioned calls (`__stat50`-style) come from the reference table where listed.
- Threads are `_lwp_create` with a hand-built `ucontext_t` (784 bytes: flags `_UC_CPU|_UC_STACK|_UC_TLSBASE`, register map with `_REG_RIP`/`_REG_RSP`/`_REG_RBX`); the boot stub calls `fn(arg)` and ends in `_lwp_exit`.
- `futex` is the NetBSD `futex` system call (FUTEX_PRIVATE_FLAG variants), TLS is `_lwp_setprivate`, signals go through `__sigaction_sigtramp` with the kit's trampoline calling `setcontext`.

## Verification

Assembled and link-checked. The `ucontext_t` register indices, the signal frame layout seen by the trampoline and the numbers of `getrandom`, `futex`, `setcontext`, `__sigprocmask14`, `__sigaltstack14`, the `_lwp_*` family are taken from memory of the NetBSD headers and are listed in `GAPS.md`. Not executed.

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
