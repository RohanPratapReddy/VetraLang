#!/bin/sh
# gen_readmes_arm.sh : write docs/.vetra/platform/vdk/seed/targets/<arch>/<os>/README.md for every ARM-family kit (aarch64, arm32, thumb). Deterministic.
HERE=$(cd "$(dirname "$0")" && pwd)
T=${1:-$HERE/../../../../../docs/.vetra/platform/vdk/seed/targets}
w() { # dir title triple abi-variable ; os-specific notes from stdin
    d=$T/$1; mkdir -p "$d"
    {
        printf '# %s\n\nStatic, libc-free programs. Triple `%s`.\n\n## ABI and OS notes\n\n' "$2" "$3"
        eval "printf '%s\n' \"\$$4\""
        cat
        cat <<'TAIL'

## Verification

Assembled for the triple, symbol closure checked, golden instruction bytes and the container templates (parsed with the LLVM object tools)
compared in `tests/platform/vdk/seed_targets/run.sh`. Nothing of the ARM family executes on the build host (no emulator): the self test,
the syscall layer and the writers are unrun. See `GAPS.md` in `../..`.

## Files

| File | Content |
| :--- | :--- |
| `target.inc` | flags of this kit (object format, OS family, instruction state) |
| `start.s` | entry point, argv / envp capture, stack alignment, exit |
| `syscalls.s` | the OS layer: every `vt_sys_*` call the compiler, JIT, runtime and std need |
| `abi.s` | calling-convention trampolines, coroutine switch, JIT <-> interpreter frames |
| `tls.s` | thread-local block (thread pointer register or TEB slot) |
| `atomics.s` | exclusive-monitor primitives, fences, wide compare-exchange |
| `jit.s` | code cache: write-then-execute switching, instruction-cache flush, call-site patching |
| `header.s` | executable container templates (ELF, PE/COFF, Mach-O) and the patch and layout routines |
| `selftest.s` | exit-code self test (`vt selftest ok` on success, status 0) |
| `sysall.inc` | generated: every system-call number of the platform that the reference tables list |

All shared code lives in `vetra/platform/vdk/seed/targets/common/`; the files above only select the flags and include it. Assemble with
`sh platform/vdk/tools/seed_targets/asm_target.sh ARCH OS OUTDIR`.
TAIL
    } > "$d/README.md"
}
A64='- Seed convention is AAPCS64: args `x0-x7`, result `x0`, callee-saved `x19-x28 x29 x30`, `sp` 16-byte aligned at each call; `x18` is never touched (platform register). `x28` carries `vt_state` into Vetra code.
- Entry: `[sp]` = argc, argv, envp, then auxv (ELF) or apple strings (Apple); the kit calls `vt_main(argc, argv, envp)` and exits with its result.
- The thread pointer is `tpidr_el0` (slot 0 = self pointer). Instruction cache: `dc cvau` / `ic ivau` / `dsb` / `isb` over the range.
- 128-bit compare-exchange is an `ldaxp` / `stlxp` pair; all other primitives are `ldaxr` / `stlxr` loops (ARMv8.0, no LSE needed).'
A32='- Seed convention is AAPCS32 (hard-float VFP variant for doubles): args `r0-r3` then stack, 64-bit values in even/odd pairs, result `r0` (`r0:r1`), callee-saved `r4-r11`, `sp` 8-byte aligned at each call. `r10` carries `vt_state` into Vetra code.
- Atomics are `ldrex` / `strex` (`ldrexd` / `strexd` for 64 bit) between `dmb ish`; the thread pointer is TPIDRURW (`mcr p15, 0, rN, c13, c0, 2`, slot 0 = self pointer).'
w aarch64/linux "aarch64 Linux seed kit" aarch64-unknown-linux-gnu A64 <<'RDM'
- Syscalls: `svc #0`, `x8` = number, `x0-x5`, result `x0`, errors are `-errno`. The asm-generic table has no open, stat, rename, unlink, mkdir, rmdir, readlink, dup2: the kit uses openat, newfstatat, renameat, unlinkat, mkdirat, readlinkat, dup3 with `AT_FDCWD`.
- Threads are a raw `clone` (VM, FS, FILES, SIGHAND, THREAD, SYSVSEM, optional SETTLS); signals use `rt_sigaction` with the vdso return path (no restorer on aarch64).
RDM
w aarch64/android "aarch64 Android seed kit" aarch64-unknown-linux-android A64 <<'RDM'
- Linux kernel ABI as used by Android (numbers from the Linux aarch64 table); `.note.android.ident` is emitted; bionic enters through `vt_c_main_entry(argc, argv, envp)`.
- The app seccomp filter allows the same subset as the x86_64 Android kit; JIT pages are RW then flipped to RX (SELinux may still refuse `PROT_EXEC` anonymous memory).
RDM
w aarch64/freebsd "aarch64 FreeBSD seed kit" aarch64-unknown-freebsd A64 <<'RDM'
- Syscalls: `svc #0`, `x8` = number, carry flag set = error with `x0` = errno (folded to `-errno`). `stat` is `fstatat(AT_FDCWD)`, futex is `_umtx_op`, threads are `thr_new` with a boot stub ending in `thr_exit`, the kernel installs `tls_base`.
RDM
w aarch64/netbsd "aarch64 NetBSD seed kit" aarch64-unknown-netbsd A64 <<'RDM'
- Syscalls: `svc #0`, `x17` = number (NetBSD libc convention), carry-flag errors. Threads are `_lwp_create` with a hand-built `ucontext_t`; signals need the user trampoline passed to `__sigaction_sigtramp`; JIT mappings carry `PROT_MPROTECT(PROT_EXEC)`.
RDM
w aarch64/openbsd "aarch64 OpenBSD seed kit" aarch64-unknown-openbsd A64 <<'RDM'
- Syscalls: `svc #0`, `x8` = number, carry-flag errors; every call site is recorded in `.openbsd.syscalls` (pinsyscalls) and every function starts with `bti c`. `getrandom` is `getentropy` in 256-byte steps, threads are `__tfork`.
RDM
w aarch64/macos "aarch64 macOS seed kit" arm64-apple-macos A64 <<'RDM'
- Syscalls: `svc #0x80`, `x16` = BSD class number (no class prefix on arm64), carry-flag errors. Clock is `gettimeofday`, sleep is `select`, futex is `__ulock_wait` / `__ulock_wake`, entropy is `getentropy`. Pages are 16 KiB; Mach-O templates use a 16 KiB header page and `LC_UNIXTHREAD` with `ARM_THREAD_STATE64`.
- JIT: `MAP_JIT` RWX mapping (allow-jit entitlement); the per-thread write-protect toggle lives in libSystem, so begin / end only flush the instruction cache. `vt_sys_thread_create` is `-ENOSYS`.
RDM
w aarch64/ios "aarch64 iOS seed kit" arm64-apple-ios A64 <<'RDM'
- Same register ABI and number table as the macOS kit (`svc #0x80`, `x16`); the code is shared and only the triple and the `OS_IOS` flag differ. The sandbox filters raw syscalls and code signing forbids unsigned executable pages: the kit is for jailbroken / developer-mode devices and for assembling reference output.
RDM
w aarch64/windows "aarch64 Windows seed kit" aarch64-pc-windows-msvc A64 <<'RDM'
- No raw service numbers: `mainCRTStartup` reads the PEB through `x18` (TEB), searches every loaded module's export table by FNV hash, fills `vt_win_slots` and calls kernel32 / kernelbase through it. Frames carry SEH unwind data (`WFUNC`).
- Descriptors 0 to 2 are the standard handles, other descriptors are HANDLE values. mmap is anonymous only, threads run on system stacks, no signals, no sockets; the thread pointer lives in `TEB.TlsSlots[index]`.
RDM
w arm32/linux "arm32 Linux seed kit" armv7-unknown-linux-gnueabihf A32 <<'RDM'
- ARM state. Syscalls: `svc #0`, `r7` = EABI number (parked in `ip` across the call), `r0-r5`, errors are `-errno`. Time is 64-bit (`clock_gettime64`, `clock_nanosleep_time64`, `futex_time64`); file offsets stay 32-bit; `mmap` is `mmap2` with the offset in pages. The *at calls replace open, stat, rename, unlink, mkdir, rmdir, readlink, dup2.
- Threads are `clone` with a start block holding `{fn, arg, tls}`; signals use `rt_sigaction` with `SA_RESTORER` (`vt_sigreturn_tramp`). Instruction cache: the private `cacheflush` call (0xf0002).
RDM
w arm32/android "arm32 Android seed kit" armv7-unknown-linux-androideabi A32 <<'RDM'
- Linux EABI numbers unchanged, same code path as the Linux kit, plus `.note.android.ident`. Android armeabi-v7a is softfp: `vt_call_c_fp` assumes the hard-float VFP convention and must not be used for double arguments there (see GAPS).
RDM
w arm32/freebsd "arm32 FreeBSD seed kit" armv7-unknown-freebsd A32 <<'RDM'
- ARM state. Syscalls: `svc #0`, `r7` = number (parked in `ip`, as libc does), carry flag = error with positive errno; arguments beyond the fourth are read by the kernel from the user stack. 64-bit arguments (lseek, ftruncate, mmap offset) are rebuilt in the even-aligned layout. Futex is `_umtx_op`, threads are `thr_new` (52-byte param), instruction cache is `sysarch(ARM_SYNC_ICACHE)`.
RDM
w thumb/windows "thumb Windows seed kit" thumbv7-pc-windows-msvc A32 <<'RDM'
- Thumb-2 only (Windows on ARM). No raw service numbers: `mainCRTStartup` reads the PEB through the TEB (CP15 c13), resolves kernel32 / kernelbase exports by FNV hash into `vt_win_slots` and calls through it. TLS lives in `TEB.TlsSlots[index]`. Time uses a shift-subtract 64/32 divide (no hardware divide assumed).
- The shared arm32 files (abi, atomics, header, cache) are written to assemble in both ARM and Thumb states; the PE32 template carries machine `IMAGE_FILE_MACHINE_ARMNT`.
- Same design limits as the aarch64 Windows kit: anonymous mmap, system-chosen thread stacks, no signals, no sockets, narrow command line and empty environment.
RDM
