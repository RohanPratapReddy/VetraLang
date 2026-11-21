# Seed kits for the x86 and ARM families: what is not verified

Only x86_64 Linux and x86_32 Linux execute on the build host (Node.js additionally runs the wasm module templates); every other kit is assembled for its triple, checked structurally with the LLVM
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

# ARM family (aarch64, arm32, thumb)

Twelve kits: aarch64 {linux, android, freebsd, netbsd, openbsd, macos, ios, windows}, arm32 {linux, android, freebsd}, thumb windows. Nothing of the
ARM family executes on the build host (no emulator, no cross linker): every unit is assembled for its triple with the integrated clang assembler,
symbol closure, machine type, section layout, gate instructions, golden bytes (llvm-mc against known encodings and against the first bytes of the
kit objects) and the container templates (parsed with llvm-readobj / llvm-objdump) are checked by `tests/platform/vdk/seed/targets/run.sh`. Everything
below is therefore unverified at run time.

## Not executed, by kit

| Kit | Unverified |
| :--- | :--- |
| all ARM kits | the self test (`vt_main`), every `vt_sys_*` call, atomics (`ldaxr` / `ldrex` loops, `ldaxp` / `ldrexd` pairs), coroutine switch, `vt_jit_to_interp` / `vt_interp_to_jit` frames, the container writers (`vt_hdr_build`, layout and PE import routines: only the templates are parsed, the patch and layout code is assembled but never run), linking. Link-only checks with GNU ld are absent because the host has no ARM linker. |
| aarch64 Linux, Android | clone argument order `(flags, stack, ptid, tls, ctid)`, the 24-byte `rt_sigaction` record without restorer, `AT_FDCWD` forms. Android: seccomp acceptance, bionic entry shape. |
| aarch64 FreeBSD | `thr_new` (104-byte `thr_param`, stack size passed as block minus base), `_umtx_op` layout, `sigaction` record (32 bytes), `fstatat` for `stat`. |
| aarch64 NetBSD | `ucontext_t` layout and register indices for `_lwp_create` (x0 = block, sp = 31, pc = 32, tpidr = 34), the signal frame offset (siginfo = 128 bytes) used by the user trampoline, `x17` as the number register, `futex` semantics. |
| aarch64 OpenBSD | `.openbsd.syscalls` record format (reconstructed), `bti c` placement, `__tfork` child convention, `pinsyscalls` acceptance of a static program, no `getrandom` (entropy loop over `getentropy`). |
| aarch64 macOS, iOS | gate and class (`x16`, `svc #0x80`, carry flag), `__ulock_wait/wake` return convention with `ULF_NO_ERRNO`, `sigaction` tramp convention `tramp(catcher, style, sig, info, uctx)`, `LC_UNIXTHREAD` with `ARM_THREAD_STATE64` (modern macOS and iOS refuse static executables: dyld, code signature and a 16 KiB-aligned `LC_MAIN` image are needed for a real launch), `tpidr_el0` as the thread pointer (Apple uses `tpidrro_el0` for its own TSD), `MAP_JIT` without the per-thread write-protect toggle (libSystem `pthread_jit_write_protect_np` is not reachable without libc), 16 KiB pages, fixed 64-byte cache line stepping in the flush loop, `timeval` microsecond width in the `gettimeofday` clock. `vt_sys_thread_create` is `-ENOSYS` (needs `bsdthread_register`). iOS adds sandbox and code-signing limits. |
| aarch64 Windows | PEB walk through `x18`, export parsing, forwarder skipping, every kernel32 / kernelbase wrapper, `ProcessPrng` lazy loading, `WaitOnAddress` futex, TEB TLS slots at `+0x1480`, SEH unwind data (prologue records only, no epilogue records, no unwind for the thread boot stub), `x18` never written. No raw service numbers exist by design. |
| arm32 Linux, Android | `mmap2` page offsets, time64 calls (`clock_gettime64`, `clock_nanosleep_time64`, `futex_time64`), `clone` argument order, `rt_sigaction` with `SA_RESTORER`, the private `cacheflush` call (0xf0002), TPIDRURW preservation across context switches, ARM state only. Android armeabi-v7a is softfp: `vt_call_c_fp` (doubles in `d0-d7`) assumes the hard-float VFP convention. |
| arm32 FreeBSD | `svc` with `ip` as the saved `r7`, 64-bit argument rebuild for `lseek`, `ftruncate` and `mmap` (even-aligned stack layout), `thr_new` (52-byte `thr_param`), `_umtx_op` with the fifth argument on the stack, `sysarch(ARM_SYNC_ICACHE)`. |
| thumb Windows | everything of the aarch64 Windows row at 32-bit width (TEB through CP15 `c13`, `TlsSlots` at `+0xe10`, PEB offsets `0x30 / 0x0c / 0x14`), the PE32 entry point (no Thumb bit is set in `AddressOfEntryPoint`), the shift-subtract 64/32 divide (divisor must stay below 2^31), SEH unwind data is not emitted. |

## System-call numbers

`sysall.inc` of each unix kit is generated from the reference tables by `tools/seed_targets/gen_sysall.sh` (rows 'Linux ARM_64', 'Linux EABI',
'FreeBSD arm64', 'FreeBSD armv7', 'NetBSD arm64', 'OpenBSD arm64', 'macOS arm64'); Android shares the Linux tables and iOS the macOS one. Numbers
the tables lack are filled by hand in `common/sysmap_*_aarch64.inc` and `sysmap_*_arm32.inc` and are unverified: the BSD and Linux `NRFILL` rows are the
machine-independent numbers already listed for the x86 kits (FreeBSD `_umtx_op` 454, `thr_new` 455, `thr_exit` 431, `thr_self` 432, getrandom 563,
sysarch 165, fstatat 552, fstat 551; NetBSD getrandom 91, futex 166, setcontext 312, `_lwp_*` 309 to 311, `__sigaction_sigtramp` 340; OpenBSD
`__threxit` 302, getthrid 299; macOS getdirentries64 0x158, thread_selfid 0x174, ulock_wait 0x203, ulock_wake 0x204, getentropy 0x1f4) plus the ARM private
`cacheflush` 0xf0002 (Linux arm32). Windows ARM has no service numbers (`sysall.inc` says so).

## Design limits worth knowing

- aarch64 Linux and arm32 Linux have no `open`, `stat`, `rename`, `unlink`, `mkdir`, `rmdir`, `readlink`, `dup2` calls: the `*at` forms are used with `AT_FDCWD`; `dup2` on equal descriptors returns the descriptor without a system call.
- arm32 kits keep file offsets at 32 bits (`lseek`, `ftruncate`) and use 64-bit time everywhere (`time64` calls on Linux; FreeBSD armv7 `time_t` is already 64-bit).
- Windows ARM kits: anonymous `mmap` only (address hint and `MAP_FIXED` ignored), whole-allocation `munmap`, descriptors 0 to 2 are the standard handles and others are HANDLE values, threads run on system-chosen stacks (the stack argument only holds the start block), no signals, no sockets, no `execve`, narrow command line (low byte of each UTF-16 unit) and an empty environment; the UTF-8 / UTF-16 text helpers of the x86 Windows kits are not ported.
- The TLS block layout, the `vt_state` offsets and every exported `vt_*` name are the same as on the x86 kits; 128-bit atomics exist on aarch64 only (`vt_atomic_cas128`, `load128`, `store128`), arm32 offers 64-bit forms.
- OpenBSD and Android JIT policies can still refuse `PROT_EXEC` mappings (W^X mount options, SELinux); macOS and iOS need the allow-jit entitlement.

## Wide family (riscv64 linux / freebsd / openbsd, riscv32 linux, loongarch64 linux, ppc64le linux / freebsd, s390x linux, mips64 linux, mips32 linux, sparcv9 linux) and wasm32 (wasi, browser)

Nothing of these kits executes here: no emulator exists on the build host and none may be installed. They are assembled for their triples (C preprocessor + integrated assembler), symbol closure is checked,
object and ELF-template headers are parsed with `llvm-readobj`, gate / atomic / cache-maintenance instructions are checked in `llvm-objdump` output and golden bytes are compared with `llvm-mc` encodings and
the reference tables (dictionary rows when the tables directory is given). The wasm module template is additionally validated, instantiated and run with Node.js when it is installed.

| Kit | Unverified |
| :--- | :--- |
| all wide kits | the self test and every syscall wrapper never ran; link checks are missing (no non-x86 linker): addresses, relocations, `vt_start_common` register use, delay-slot filling and the exact instruction forms of every macro are assembler-verified only. Sub-word (8 and 16 bit) atomics, 128-bit compare-exchange (`vt_has_cx16` is 0 everywhere), `vt_jit_emit_far_jump` and `vt_jit_patch_b26`, signal / thread creation wrappers (`clone`, sigaction restorers) and socket address helpers are not provided; the raw `clone`, `rt_sigaction` and socket gates are. The 8 / 16 bit atomics exist only on wasm. |
| riscv64 / riscv32 linux | `riscv_flush_icache` argument layout (start, end, flags; riscv32 has no row for it in the table, the call then returns ENOSYS); `lla` / `call` pseudo expansions need linker relaxation support; riscv32 `clock_gettime` / `futex` use the time64 numbers of the table (64-bit time structs) and `mmap` is the page-unit `mmap2` number. |
| riscv64 freebsd / openbsd | `t0` as the number register and the `t0 != 0` error flag follow the FreeBSD tables (the OpenBSD convention is flagged as reference in them); OpenBSD syscalls are only recorded in `.openbsd.syscalls`, pinned-syscall enforcement was not tested; `fence.i` only (no `sysarch` icache call); OpenBSD `openat` / `mkdirat` / `unlinkat` / `getentropy` numbers are filled by hand when the OpenBSD riscv64 table lacks the row. |
| loongarch64 linux | page size default 16 KiB; `ibar` / `dbar` hint values (all barriers are `dbar 0`); `la.local` expansion in static code. |
| ppc64le linux / freebsd | the kit never loads the TOC (static absolute addresses via `@highest` ... `@l`): a PIE or dynamic link would need `.TOC.` setup; `bl` calls are followed by `nop` for TOC restore only; FreeBSD powerpc64le is a tier-2/experimental target and its table rows are the machine independent amd64 rows; cache-line stride is a fixed 32 bytes. |
| s390x linux | seed convention differs from the C ABI (`%r7` is the sixth argument, `%r7`-`%r9` are scratch): C callers must treat them as caller-saved; `mmap` argument block (old_mmap) layout; thread pointer through access registers `%a0` / `%a1`; the vector and floating registers are not saved by the context switch. |
| mips64 linux (n64, big endian) / mips32 linux (o32, little endian) | arguments five and six of o32 wrappers come in `$8` / `$9` (not on the stack) and are spilled to `16($sp)` / `20($sp)`; result is mirrored in `$v0` and `$a0`; `rdhwr` / `set_thread_area` TLS; `synci` step from `rdhwr $1`; n32 is not covered; the table rows for `MIPS64` mix n64 and n32 numbers; mips32 is little endian only; no 64-bit atomics on o32. |
| sparcv9 linux | no register window is opened, so `%l0`-`%l3` / `%o7` are spilled by ENTER / LEAVE and the context switch assumes `flushw` plus saving `%l` / `%i` registers is enough; `vt_ctx_make` stores entry minus 8 for `retl`; argc is read at `%sp + 2047 + 128` (initial stack layout as recalled from the libc start code); `set sym` assumes link addresses below 4 GiB; `ta %xcc, 0x6d` and the carry-flag error test. |
| wasm32 wasi / browser | objects are relocatable (no wasm linker here): `__heap_base`, `__stack_pointer`, the indirect function table and data addresses are resolved by a linker that was not run, so `_start`, `vt_main` and the syscall wrappers never executed. The module writer template is validated and run (Node.js), the `vt_wasm_build` function itself is disassembled only. No stack switching (`vt_ctx_*` trap) and no in-place JIT: generated code is a new module (`vt_jit_instantiate`, browser only, host import `vt_host_jit_instantiate`; WASI returns `-ENOSYS`). The browser host imports (`env.vt_host_*`) define a contract that no host implements yet. WASI `path_open` rights are limited to the low 32 bits. `vt_sys_open` takes (dirfd, path, length, oflags, rights) because WASI has no ambient current directory. |
