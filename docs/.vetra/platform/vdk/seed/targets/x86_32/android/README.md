# x86_32 Android seed kit

Linux i386 ABI as used by Android x86, triple `i686-unknown-linux-android`. Same code as the Linux kit.

## ABI and OS notes

- Startup: static `_start` plus `.note.android.ident`; bionic-linked programs enter through the C `main` shape.
- Syscalls go through the vdso gate (`sysenter`) with the `int 0x80` fallback; numbers are the i386 Linux ones. Seccomp filters of app processes allow the same subset as on x86_64 (see the x86_64 Android README); the time64 calls need a kernel 5.1 or newer.
- Everything else is as in the x86_32 Linux README.

## Verification

Assembled and link-checked for the triple; the shared code is executed by the Linux kit. No Android device available.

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
