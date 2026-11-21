#!/bin/sh
# gen_readmes.sh : write docs/.vetra/platform/vdk/seed/targets/<arch>/<os>/README.md for every kit. Deterministic; run after changing a kit.
HERE=$(cd "$(dirname "$0")" && pwd)
T=${1:-$HERE/../../../../../docs/.vetra/platform/vdk/seed/targets}
common_files() {
cat <<'EOF'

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
EOF
}
w() { # path title body-file-from-stdin
    mkdir -p "$(dirname "$1")"
    { printf '# %s\n' "$2"; cat; common_files; } > "$1"
}
d=$T/x86/sixtyfour/linux
w "$d/README.md" "x86_64 Linux seed kit" <<'EOF'

Static, libc-free ELF64 programs. Triple `x86_64-unknown-linux-gnu`.

## ABI and OS notes

- Entry `_start`: `[rsp]` = argc, argv, envp, auxv. The kit records AT_PAGESZ, AT_RANDOM and the vdso (AT_SYSINFO_EHDR), aligns the stack to 16 and calls `vt_main(argc, argv, envp)`; its result is the exit status (`exit_group`).
- Syscalls: `syscall` instruction, `eax` = number, `rdi rsi rdx r10 r8 r9`, result `rax`, errors are `-errno` (value in [-4095, -1]). `rcx` and `r11` are clobbered by the kernel.
- Seed convention is System V: args `rdi rsi rdx rcx r8 r9`, result `rax`, callee-saved `rbx rbp r12-r15`, stack 16-byte aligned at each call.
- `open` is `openat(AT_FDCWD)`, `accept` is `accept4(0)`, `futex_wait/wake` use FUTEX_PRIVATE, `thread_create` is a raw `clone` (VM, FS, FILES, SIGHAND, THREAD, SYSVSEM, optional SETTLS) whose child runs `fn(arg)` and ends with `exit` (not `exit_group`).
- Signals: `vt_sys_sigaction` installs a `rt_sigaction` record with SA_RESTORER (`vt_sigreturn_tramp`) and SA_SIGINFO; the handler receives `(sig, siginfo*, ucontext*)`.
- TLS: `arch_prctl(ARCH_SET_FS)`; `fs:[0]` holds the self pointer.
- JIT: `mmap` RW, flip with `mprotect` RW <-> RX (never both), `cpuid` serialises.

## Verification

Executed natively: the full selftest (getpid, open/write/close, mmap/munmap, clock, getrandom, atomics, cmpxchg16b, futex, pipe, signal delivery, TLS, coroutine switch, eight-argument C call, JIT, thread). The container writers run here and the ELF output executes. `hdrtest.s` (container writers) and `wintest.s` (Windows text helpers) are native test programs that live next to the kit but are not part of its image. See `GAPS.md` in `../..`.
EOF
d=$T/x86/sixtyfour/android
w "$d/README.md" "x86_64 Android seed kit" <<'EOF'

Linux kernel ABI as used by Android, assembled for `x86_64-unknown-linux-android`. Same code path as the Linux kit.

## ABI and OS notes

- Numbers are the Linux ones (`sysall.inc`); the kernel register ABI is unchanged.
- Startup is the static `_start` (kernel entry) plus a `.note.android.ident` note. A program linked against bionic enters through `vt_c_main_entry(argc, argv, envp)`, which is the C `main` shape bionic's crt calls after `__libc_init`; that path never issues raw syscalls before libc initialised its own state.
- App processes run under the zygote seccomp filter. The kit only uses calls every Android app filter allows: read, write, openat, close, lseek, fstat, mmap, munmap, mprotect, madvise, clock_gettime, nanosleep, futex, clone (thread flags), rt_sigaction, rt_sigprocmask, getrandom, pipe2, dup, execve, wait4, ioctl, socket family, getdents64, exit, exit_group. `brk` is available but programs should prefer `mmap`.
- Bionic reserves some signals (32 and 33 for the thread library, 64 for the debugger); `vt_sys_sigaction` does not filter them.
- W^X: SELinux `execmem` is denied for untrusted apps, so JIT pages are RW then flipped to RX with `mprotect`; apps that need `PROT_EXEC` anonymous memory must be allowed by policy.

## Verification

Assembled for the triple, symbol closure and link checked with GNU ld; behaviour shares the Linux kit's code and is executed there. No Android device or emulator was available.
EOF
d=$T/x86/sixtyfour/freebsd
w "$d/README.md" "x86_64 FreeBSD seed kit" <<'EOF'

Static ELF64, triple `x86_64-unknown-freebsd`.

## ABI and OS notes

- `syscall` instruction, `rax` = number, `rdi rsi rdx r10 r8 r9`; failure sets the carry flag and `rax` = errno: every wrapper folds this into `-errno`.
- The ELF note `.note.tag` ("FreeBSD", ABI tag) and `EI_OSABI` = 9 (container writer) identify the ABI.
- `stat` is `fstatat(AT_FDCWD)`, `getdents` is the FreeBSD 12 call, `futex` is `_umtx_op` (UMTX_OP_WAIT_UINT_PRIVATE / WAKE_PRIVATE), threads are `thr_new` with a boot stub that ends in `thr_exit`, TLS is `sysarch(AMD64_SET_FSBASE)`, `getrandom` is the system call (FreeBSD 12+).
- Signals use `sigaction`; the kernel provides the signal trampoline, so no user restorer is installed.
- There is no `brk`: `vt_sys_brk` returns `-ENOSYS`.

## Verification

Assembled and link-checked for the triple. Numbers not present in the reference table (`_umtx_op`, `thr_new`, `thr_exit`, `thr_self`, `getrandom`, `sysarch`, `fstat`, `fstatat`) are filled from the platform headers (see `GAPS.md`). Not executed.
EOF
d=$T/x86/sixtyfour/netbsd
w "$d/README.md" "x86_64 NetBSD seed kit" <<'EOF'

Static ELF64, triple `x86_64-unknown-netbsd`.

## ABI and OS notes

- `syscall`, `rax` = number, `rdi rsi rdx r10 r8 r9`, carry flag = error, folded to `-errno`.
- `.note.netbsd.ident` identifies the ABI. Numbers for the versioned calls (`__stat50`-style) come from the reference table where listed.
- Threads are `_lwp_create` with a hand-built `ucontext_t` (784 bytes: flags `_UC_CPU|_UC_STACK|_UC_TLSBASE`, register map with `_REG_RIP`/`_REG_RSP`/`_REG_RBX`); the boot stub calls `fn(arg)` and ends in `_lwp_exit`.
- `futex` is the NetBSD `futex` system call (FUTEX_PRIVATE_FLAG variants), TLS is `_lwp_setprivate`, signals go through `__sigaction_sigtramp` with the kit's trampoline calling `setcontext`.

## Verification

Assembled and link-checked. The `ucontext_t` register indices, the signal frame layout seen by the trampoline and the numbers of `getrandom`, `futex`, `setcontext`, `__sigprocmask14`, `__sigaltstack14`, the `_lwp_*` family are taken from memory of the NetBSD headers and are listed in `GAPS.md`. Not executed.
EOF
d=$T/x86/sixtyfour/openbsd
w "$d/README.md" "x86_64 OpenBSD seed kit" <<'EOF'

Static ELF64, triple `x86_64-unknown-openbsd`.

## ABI and OS notes

- `syscall`, `rax` = number, `rdi rsi rdx r10 r8 r9`, carry flag = error folded to `-errno`. Function entry points start with `endbr64` (IBT).
- `.note.openbsd.ident` marks the binary. Syscall pinning (OpenBSD 7.x `pinsyscalls`): every `syscall` instruction is emitted through one macro that also records `{site address, number}` in the section `.openbsd.syscalls`; the older `msyscall(2)` is not needed on current releases. Kernels that pin only libc ignore the section and refuse raw syscalls from a static program, which is why OpenBSD programs normally go through libc.
- W^X is enforced: JIT pages are RW then RX, never both. `mmap` of anonymous memory uses `MAP_ANON`.
- `getrandom` is `getentropy` (at most 256 bytes per call, looped), threads are `__tfork` (child gets `rax = 0` on the new stack and ends with `__threxit`), `futex` has the OpenBSD argument order, `sigprocmask` takes the mask by value (the wrapper adapts the pointer API).

## Verification

Assembled and link-checked; the `.openbsd.syscalls` record format and the `sysarch` TLS constant are reconstructed (see `GAPS.md`). Not executed.
EOF
d=$T/x86/sixtyfour/macos
w "$d/README.md" "x86_64 macOS seed kit" <<'EOF'

Mach-O x86_64, triple `x86_64-apple-macos`. Static executable with `LC_UNIXTHREAD` (no dyld) where the OS allows it; `vt_c_main_entry(argc, argv, envp)` is the `LC_MAIN` shape for dyld-launched programs.

## ABI and OS notes

- `syscall`, class offset in `eax`: BSD class `0x2000000 | n`, Mach traps `0x1000000 | n`, machdep `0x3000000 | n` (`thread_fast_set_cthread_self64` sets the `gs` base). Arguments `rdi rsi rdx r10 r8 r9`; failure = carry flag with `rax` = errno, folded to `-errno`.
- Stack: 16-byte aligned at every call (the same System V rule); no red zone use in the kit. No libSystem means no `mach_absolute_time`: `clock_gettime` is `gettimeofday` (microseconds), `nanosleep` is `select`.
- `futex` is `__ulock_wait` / `__ulock_wake` (UL_COMPARE_AND_WAIT with ULF_NO_ERRNO, microsecond timeouts, wake-all flag).
- Signals: `sigaction` with a user trampoline that calls `sigreturn(uctx, style)`.
- JIT: `mmap(MAP_JIT)` RWX. On x86_64 there is no per-thread write-protect toggle (`pthread_jit_write_protect_np` is arm64 only), so `vt_jit_write_begin/end` are no-ops plus a serialising flush. Hardened-runtime processes need the `com.apple.security.cs.allow-jit` entitlement.
- Threads are not implemented (needs `bsdthread_register` plus the pthread start glue): `vt_sys_thread_create` returns `-ENOSYS`.

## Verification

Assembled for the triple, Mach-O structure checked (`__text`, `__data`, class-2 numbers); the container writer's Mach-O output parses with llvm-objdump. Not executed (no macOS host).
EOF
d=$T/x86/sixtyfour/windows
w "$d/README.md" "x86_64 Windows seed kit" <<'EOF'

PE32+ (COFF objects), triple `x86_64-pc-windows-msvc`, no libc, no import table.

## ABI and OS notes

- Entry `mainCRTStartup`: `rsp` = 8 mod 16, PEB at `gs:[0x60]`. The kit walks `PEB.Ldr.InMemoryOrderModuleList`, finds `ntdll.dll` and `kernel32.dll` by case-insensitive FNV-1a hash of `BaseDllName`, parses the export directory (forwarded exports followed) and fills `vt_win_slots` from the table in section `.vtwapi` (`WAPI name, module`). Slots for modules not yet loaded (bcryptprimitives, ws2_32) are filled after `LoadLibraryA`.
- NT system calls are never issued directly: SSDT numbers change between builds (`sysall.inc` lists the Windows 10 numbers for reference only). The documented ntdll stubs (`NtQueryDirectoryFile`, `RtlWaitOnAddress`, `RtlWakeAddress*`) are called through the hashed table; everything else uses kernel32.
- Internal (seed) convention is System V; every wrapper converts to the Windows x64 convention (`rcx rdx r8 r9`, 32-byte shadow space, `rsp` 16-aligned at calls). `W2V_BEGIN` thunks (VEH, console control, thread start) preserve `rbx rbp rdi rsi r12-r15` and `xmm6-xmm15`.
- Unwind data: every function that calls an API declares its frame with `.seh_*` (`.pdata`/`.xdata` are produced); pure leaf functions have none.
- `fd` is a HANDLE (0 to 2 are the standard handles), `-errno` comes from `GetLastError` through `vt_win_errtab`. Open flags are the kit values in `win_consts.inc`.
- Memory is `VirtualAlloc`/`VirtualProtect`/`VirtualFree` (file-backed `mmap` is a copy-on-write view); futex is `WaitOnAddress`; threads are `CreateThread` (the stack is a reservation, `tls` is stored through `TlsSetValue`); signals are vectored exception handling: ACCESS_VIOLATION = SIGSEGV, ILLEGAL_INSTRUCTION = SIGILL, integer/float faults = SIGFPE, breakpoint/single-step = SIGTRAP, console Ctrl-C = SIGINT; the handler gets `(sig, EXCEPTION_RECORD*, CONTEXT*)` and may edit the context.
- `getrandom` is `ProcessPrng` (loaded lazily), sockets load `ws2_32.dll` on first use, `execve` is spawn + wait + exit (Windows has no replace-image exec), `dup2` only onto 0 to 2.
- TLS: `TlsAlloc` index, fast path `gs:[0x1480 + 8*index]` (TEB.TlsSlots).
- JIT: `VirtualAlloc` RW, `VirtualProtect` to RX, `FlushInstructionCache(-1)`; dynamic code needs `RtlAddFunctionTable` if SEH must unwind through it.

## Verification

Assembled for the triple; COFF sections, `.pdata`/`.xdata` records, hash constants (independent awk computation) and the container writer's PE32+ output (headers, sections, import table) are checked. The UTF-8/UTF-16, command-line and environment helpers run natively on Linux (`wintest.s`). The PEB walk, export resolution and the API wrappers cannot execute without Windows (see `GAPS.md`).
EOF
d=$T/x86/thirtytwo/linux
w "$d/README.md" "x86_32 Linux seed kit" <<'EOF'

Static ELF32, triple `i686-unknown-linux-gnu`.

## ABI and OS notes

- Entry `_start`: `[esp]` = argc, argv, envp, auxv. AT_SYSINFO (type 32) becomes the syscall gate `vt_ksys_ptr` (the vdso `__kernel_vsyscall`, i.e. sysenter); until it is set the gate is an `int 0x80` stub. `clone` always uses the inline `int 0x80` (the child must not return through the vdso).
- Syscalls: `eax` = number, `ebx ecx edx esi edi ebp`, result `eax` (`-errno`). `mmap` is `mmap2` (offset in pages), `open` is `openat`, timespec arguments use the time64 layout (`clock_gettime64`, `clock_nanosleep_time64`, `futex_time64`), `stat`/`fstat` are `stat64`/`fstat64`, `getdents` is `getdents64`.
- Seed convention is cdecl: arguments on the stack, caller pops, result `eax` (`edx:eax` for 64-bit), callee-saved `ebx ebp esi edi`.
- TLS: `set_thread_area` GDT entry, selector loaded into `gs`; `gs:[0]` is the self pointer. A new thread installs its own entry after `clone`.
- Atomics: 8/16/32-bit with `lock`, 64-bit through `cmpxchg8b`; `vt_fence_seq_cst` is a `lock or` (no SSE2 needed).

## Verification

The full selftest executes natively on this host in 32-bit mode (syscalls, atomics, cmpxchg8b, futex, pipe, signal, TLS, coroutine, JIT, thread). The ELF32 container writer output executes and exits 42; the PE32 output parses. `hdrtest.s` and `wintest.s` are native test programs next to the kit, not part of its image.
EOF
d=$T/x86/thirtytwo/android
w "$d/README.md" "x86_32 Android seed kit" <<'EOF'

Linux i386 ABI as used by Android x86, triple `i686-unknown-linux-android`. Same code as the Linux kit.

## ABI and OS notes

- Startup: static `_start` plus `.note.android.ident`; bionic-linked programs enter through the C `main` shape.
- Syscalls go through the vdso gate (`sysenter`) with the `int 0x80` fallback; numbers are the i386 Linux ones. Seccomp filters of app processes allow the same subset as on x86_64 (see the x86_64 Android README); the time64 calls need a kernel 5.1 or newer.
- Everything else is as in the x86_32 Linux README.

## Verification

Assembled and link-checked for the triple; the shared code is executed by the Linux kit. No Android device available.
EOF
d=$T/x86/thirtytwo/freebsd
w "$d/README.md" "x86_32 FreeBSD seed kit" <<'EOF'

Static ELF32, triple `i686-unknown-freebsd`.

## ABI and OS notes

- `int 0x80`, `eax` = number, arguments stay on the stack exactly as cdecl leaves them (`[esp+4]` = first argument); carry flag = error, folded to `-errno`. 64-bit arguments (`lseek` offset, `mmap` offset) occupy two stack words.
- `futex` is `_umtx_op` (WAIT_UINT_PRIVATE / WAKE_PRIVATE), threads are `thr_new` (52-byte `thr_param`, boot stub ends in `thr_exit`), TLS is `sysarch(I386_SET_GSBASE)` with `gs:[0]` the self pointer, signals use `sigaction` (kernel trampoline), `stat` is `fstatat(AT_FDCWD)`.
- Seed convention is cdecl.

## Verification

Assembled and link-checked. The `thr_param` size, `I386_SET_GSBASE` constant and the numbers missing in the reference table are from memory (see `GAPS.md`). Not executed.
EOF
d=$T/x86/thirtytwo/windows
w "$d/README.md" "x86_32 Windows seed kit" <<'EOF'

PE32 (COFF objects), triple `i686-pc-windows-msvc`, no libc, no import table.

## ABI and OS notes

- Entry `mainCRTStartup`: PEB at `fs:[0x30]`, `PEB.Ldr` +0x0c, `InMemoryOrderModuleList` +0x14, `DllBase` +0x10, `BaseDllName` +0x24/+0x28 from the list link, export directory at NT headers +0x78. API resolution and the hash are the same as in the x86_64 kit; calls are `stdcall` (the callee pops), seed code is cdecl.
- WOW64: on 64-bit Windows the process runs the 32-bit ntdll/kernel32, and system calls cross into 64-bit code through the WOW64 thunk (`fs:[0xc0]`, Wow32Reserved). The kit never issues `sysenter` or `int 2eh` itself, so it is unaffected; there are no stable public x86 syscall numbers (`sysall.inc` is empty on purpose).
- Same API wrappers as the x86_64 kit for read, write, open, close, lseek, fstat, stat, mmap, munmap, mprotect, madvise, exit, getpid, gettid, clock_gettime (precise system time; monotonic from KUSER_SHARED_DATA InterruptTime), nanosleep, getrandom, futex, thread_create, sigaction (VEH) and kill (own process), rename, unlink, mkdir, rmdir, chdir, getcwd, pipe, dup2 (0 to 2), getdents, fsync, ftruncate.
- Not implemented (return `-ENOSYS`): execve, wait4, ioctl, sockets, readlink, fcntl, getppid, brk.
- TLS: `TlsAlloc` index, fast path `fs:[0xe10 + 4*index]` (TEB.TlsSlots). timespec is `{ int64 sec, int64 nsec }`.

## Verification

Assembled for the triple; the PE32 container (imports included) parses with llvm-readobj; the text helpers run natively on 32-bit Linux. The PEB walk and API wrappers cannot execute here (see `GAPS.md`).
EOF
d=$T/x86/sixteen/bios
w "$d/README.md" "x86_16 BIOS boot-sector seed kit" <<'EOF'

Real-mode 16-bit kit for a BIOS boot sector, triple `i386-pc-none-elf` with `.code16`. Linked with `link.ld` (`ld -m elf_i386 -T link.ld --oformat binary`).

## Layout and ABI

- Sector 0: section `.boot` at 0x7c00 (entry `_start`: segments, stack at 0x7c00, drive in `dl`, loads the rest of the image with INT 13h AH=42h or CHS AH=02h), `.parttab` at 0x7dbe, `.bootsig` (0x55 0xaa) at 0x7dfe. The loaded image continues at 0x7e00 and starts `vt_main()`.
- Conventions: cdecl16 (stack words right to left, caller pops, result `ax` / `dx:ax`), `ds = es = ss = 0`, flat 64 KiB addressing. `vt_unreal_enter` lifts `fs`/`gs` limits to 4 GiB; `vt_pm_run` runs a 32-bit flat protected-mode callback and returns.
- OS layer (`vt_sys_*`) is BIOS: fd 0 keyboard (INT 16h), 1 console (INT 10h), 2 serial COM1, 3 the boot drive as raw sectors; memory is a bump allocator; `exit` powers off (QEMU/ACPI/APM ports) after writing the status to port 0xf4; time is the BIOS tick counter; `nanosleep` is INT 15h AH=86h; `getrandom` is RDRAND or a PIT/tick mix (not cryptographic); signals are interrupt vectors (SIGFPE int 0, SIGTRAP int 3, SIGILL int 6, SIGINT int 1Bh, SIGALRM int 1Ch, SIGUSR1 int 60h).
- Processes, threads, sockets, file systems: `-ENOSYS`.

## Verification

Assembled, linked to a flat image: size, the `55aa` signature at offset 510 and the INT 13h loader are checked; the code was not executed (no emulator on the build host). See `GAPS.md`.
EOF
