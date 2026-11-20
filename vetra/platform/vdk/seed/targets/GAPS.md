# Seed kits for the x86 family: what is not verified

Only x86_64 Linux and x86_32 Linux execute on the build host; every other kit is assembled for its triple, checked structurally with the LLVM
tools and linked (ELF kits) or symbol-closed (COFF, Mach-O), but never run. This file lists what remains unverified and why.

## Executed here

- x86_64 Linux: full selftest, container writers (ELF64 output runs), Windows text helpers.
- x86_32 Linux: full selftest (int 0x80 / vdso, `set_thread_area`, `clone`), ELF32 output runs, Windows text helpers.

## Not executed, by kit

| Kit | Unverified |
| :--- | :--- |
| x86_64 Windows | PEB walk, export parsing, forwarder following, every kernel32 / ntdll wrapper, vectored exception handling, thread start, TLS slot reads, `ws2_32` and `ProcessPrng` lazy loading. Hash constants and the UTF/command-line helpers are verified. `mainCRTStartup` stack alignment and shadow-space use follow the Win64 rules but were not run. |
| x86_32 Windows | the same, plus WOW64 behaviour; execve, wait4, ioctl, sockets, readlink, fcntl, getppid, brk are `-ENOSYS` by design. Monotonic time reads KUSER_SHARED_DATA at the fixed address 0x7ffe0000. |
| x86_64 macOS | all syscall gates and class offsets, `__ulock_wait/wake` return convention with ULF_NO_ERRNO, sigaction trampoline, `LC_UNIXTHREAD` static launch (modern macOS may refuse static executables), MAP_JIT entitlement. `vt_sys_thread_create` is `-ENOSYS` (needs `bsdthread_register`). Clock is `gettimeofday` (no commpage `mach_absolute_time`). |
| x86_64 FreeBSD, x86_32 FreeBSD | all gates; `_umtx_op` argument layout, `thr_new` / `thr_param` layout (104 and 52 bytes), `sysarch` constants (AMD64_SET_FSBASE = 129, I386_SET_GSBASE = 10). |
| x86_64 NetBSD | `ucontext_t` layout and register indices for `_lwp_create`, signal frame seen by the trampoline (`setcontext`), `futex` semantics. |
| x86_64 OpenBSD | `.openbsd.syscalls` record format (reconstructed), `sysarch` TLS constant, `__tfork` child convention, `pinsyscalls` acceptance of a static program. |
| x86_64 / x86_32 Android | seccomp acceptance of the call subset, bionic entry shape; no device. Behaviour is the Linux kit's. |
| x86_16 BIOS | everything runtime: boot flow, INT 13h loader (LBA and CHS), console and serial I/O, the protected-mode switch, unreal mode, signal vectors. Only assembly, linking, size and the 0x55 0xaa signature are verified. |

## System-call numbers filled from memory

The reference tables lack some rows; these `NRFILL` entries (in `common/sysmap_*.inc`) come from the platform headers recalled by hand and are
unverified: Linux x86_64 getrandom 318, getdents64 217, pipe2 293, accept4 288, futex 202, clone 56, gettid 186, arch_prctl 158, rt_sigreturn 15;
Linux i386 time64 and socket calls (clock_gettime64 403, clock_nanosleep_time64 407, futex_time64 422, getrandom 355, socket family 359 to 373),
openat 295, getdents64 220, pipe2 331, set_thread_area 243, clone 120; FreeBSD `_umtx_op` 454, `thr_new` 455, `thr_exit` 431, `thr_self` 432,
getrandom 563, sysarch 165, fstatat 552, fstat 551; NetBSD getrandom 91, futex 166, setcontext 312, `__sigprocmask14` 293, `__sigaltstack14` 281,
`_lwp_create` 309, `_lwp_exit` 310, `_lwp_self` 311, `_lwp_setprivate` 317; OpenBSD `__threxit` 302, getthrid 299, sysarch 165; macOS
getdirentries64, thread_selfid, ulock_wait/wake, getentropy. Rows that exist in the reference table are used as listed.

## Design limits worth knowing

- Windows `mmap` ignores the address hint and `MAP_FIXED`; `munmap` frees whole allocations only; `dup2` works only onto descriptors 0 to 2; `execve` is spawn, wait, exit.
- OpenBSD and Android JIT policies can still refuse `PROT_EXEC` mappings (W^X mount options, SELinux).
- The x86_32 kits keep `lseek` at 32-bit offsets (`vt_sys_llseek` on Linux for 64-bit) and use native `time_t` on FreeBSD.
- `getrandom` on x86_16 without RDRAND is a PIT/tick mix and is not cryptographic.
- The PE/Mach-O/ELF templates carry no relocation table and no debug data; ELF notes for NetBSD and OpenBSD binaries are produced by `start.s` for object linking but are not part of the minimal writer output (FreeBSD is identified by `EI_OSABI`).
- No new error names were registered.
