# x86_32 Linux seed kit

Static ELF32, triple `i686-unknown-linux-gnu`.

## ABI and OS notes

- Entry `_start`: `[esp]` = argc, argv, envp, auxv. AT_SYSINFO (type 32) becomes the syscall gate `vt_ksys_ptr` (the vdso `__kernel_vsyscall`, i.e. sysenter); until it is set the gate is an `int 0x80` stub. `clone` always uses the inline `int 0x80` (the child must not return through the vdso).
- Syscalls: `eax` = number, `ebx ecx edx esi edi ebp`, result `eax` (`-errno`). `mmap` is `mmap2` (offset in pages), `open` is `openat`, timespec arguments use the time64 layout (`clock_gettime64`, `clock_nanosleep_time64`, `futex_time64`), `stat`/`fstat` are `stat64`/`fstat64`, `getdents` is `getdents64`.
- Seed convention is cdecl: arguments on the stack, caller pops, result `eax` (`edx:eax` for 64-bit), callee-saved `ebx ebp esi edi`.
- TLS: `set_thread_area` GDT entry, selector loaded into `gs`; `gs:[0]` is the self pointer. A new thread installs its own entry after `clone`.
- Atomics: 8/16/32-bit with `lock`, 64-bit through `cmpxchg8b`; `vt_fence_seq_cst` is a `lock or` (no SSE2 needed).

## Verification

The full selftest executes natively on this host in 32-bit mode (syscalls, atomics, cmpxchg8b, futex, pipe, signal, TLS, coroutine, JIT, thread). The ELF32 container writer output executes and exits 42; the PE32 output parses. `hdrtest.s` and `wintest.s` are native test programs next to the kit, not part of its image.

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
