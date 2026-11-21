# x86_32 FreeBSD seed kit

Static ELF32, triple `i686-unknown-freebsd`.

## ABI and OS notes

- `int 0x80`, `eax` = number, arguments stay on the stack exactly as cdecl leaves them (`[esp+4]` = first argument); carry flag = error, folded to `-errno`. 64-bit arguments (`lseek` offset, `mmap` offset) occupy two stack words.
- `futex` is `_umtx_op` (WAIT_UINT_PRIVATE / WAKE_PRIVATE), threads are `thr_new` (52-byte `thr_param`, boot stub ends in `thr_exit`), TLS is `sysarch(I386_SET_GSBASE)` with `gs:[0]` the self pointer, signals use `sigaction` (kernel trampoline), `stat` is `fstatat(AT_FDCWD)`.
- Seed convention is cdecl.

## Verification

Assembled and link-checked. The `thr_param` size, `I386_SET_GSBASE` constant and the numbers missing in the reference table are from memory (see `GAPS.md`). Not executed.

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
