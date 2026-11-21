# x86_64 OpenBSD seed kit

Static ELF64, triple `x86_64-unknown-openbsd`.

## ABI and OS notes

- `syscall`, `rax` = number, `rdi rsi rdx r10 r8 r9`, carry flag = error folded to `-errno`. Function entry points start with `endbr64` (IBT).
- `.note.openbsd.ident` marks the binary. Syscall pinning (OpenBSD 7.x `pinsyscalls`): every `syscall` instruction is emitted through one macro that also records `{site address, number}` in the section `.openbsd.syscalls`; the older `msyscall(2)` is not needed on current releases. Kernels that pin only libc ignore the section and refuse raw syscalls from a static program, which is why OpenBSD programs normally go through libc.
- W^X is enforced: JIT pages are RW then RX, never both. `mmap` of anonymous memory uses `MAP_ANON`.
- `getrandom` is `getentropy` (at most 256 bytes per call, looped), threads are `__tfork` (child gets `rax = 0` on the new stack and ends with `__threxit`), `futex` has the OpenBSD argument order, `sigprocmask` takes the mask by value (the wrapper adapts the pointer API).

## Verification

Assembled and link-checked; the `.openbsd.syscalls` record format and the `sysarch` TLS constant are reconstructed (see `GAPS.md`). Not executed.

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
