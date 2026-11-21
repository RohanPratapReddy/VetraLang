# x86_32 Windows seed kit

PE32 (COFF objects), triple `i686-pc-windows-msvc`, no libc, no import table.

## ABI and OS notes

- Entry `mainCRTStartup`: PEB at `fs:[0x30]`, `PEB.Ldr` +0x0c, `InMemoryOrderModuleList` +0x14, `DllBase` +0x10, `BaseDllName` +0x24/+0x28 from the list link, export directory at NT headers +0x78. API resolution and the hash are the same as in the x86_64 kit; calls are `stdcall` (the callee pops), seed code is cdecl.
- WOW64: on 64-bit Windows the process runs the 32-bit ntdll/kernel32, and system calls cross into 64-bit code through the WOW64 thunk (`fs:[0xc0]`, Wow32Reserved). The kit never issues `sysenter` or `int 2eh` itself, so it is unaffected; there are no stable public x86 syscall numbers (`sysall.inc` is empty on purpose).
- Same API wrappers as the x86_64 kit for read, write, open, close, lseek, fstat, stat, mmap, munmap, mprotect, madvise, exit, getpid, gettid, clock_gettime (precise system time; monotonic from KUSER_SHARED_DATA InterruptTime), nanosleep, getrandom, futex, thread_create, sigaction (VEH) and kill (own process), rename, unlink, mkdir, rmdir, chdir, getcwd, pipe, dup2 (0 to 2), getdents, fsync, ftruncate.
- Not implemented (return `-ENOSYS`): execve, wait4, ioctl, sockets, readlink, fcntl, getppid, brk.
- TLS: `TlsAlloc` index, fast path `fs:[0xe10 + 4*index]` (TEB.TlsSlots). timespec is `{ int64 sec, int64 nsec }`.

## Verification

Assembled for the triple; the PE32 container (imports included) parses with llvm-readobj; the text helpers run natively on 32-bit Linux. The PEB walk and API wrappers cannot execute here (see `GAPS.md`).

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
