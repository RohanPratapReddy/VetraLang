# x86_64 Android seed kit

Linux kernel ABI as used by Android, assembled for `x86_64-unknown-linux-android`. Same code path as the Linux kit.

## ABI and OS notes

- Numbers are the Linux ones (`sysall.inc`); the kernel register ABI is unchanged.
- Startup is the static `_start` (kernel entry) plus a `.note.android.ident` note. A program linked against bionic enters through `vt_c_main_entry(argc, argv, envp)`, which is the C `main` shape bionic's crt calls after `__libc_init`; that path never issues raw syscalls before libc initialised its own state.
- App processes run under the zygote seccomp filter. The kit only uses calls every Android app filter allows: read, write, openat, close, lseek, fstat, mmap, munmap, mprotect, madvise, clock_gettime, nanosleep, futex, clone (thread flags), rt_sigaction, rt_sigprocmask, getrandom, pipe2, dup, execve, wait4, ioctl, socket family, getdents64, exit, exit_group. `brk` is available but programs should prefer `mmap`.
- Bionic reserves some signals (32 and 33 for the thread library, 64 for the debugger); `vt_sys_sigaction` does not filter them.
- W^X: SELinux `execmem` is denied for untrusted apps, so JIT pages are RW then flipped to RX with `mprotect`; apps that need `PROT_EXEC` anonymous memory must be allowed by policy.

## Verification

Assembled for the triple, symbol closure and link checked with GNU ld; behaviour shares the Linux kit's code and is executed there. No Android device or emulator was available.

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
