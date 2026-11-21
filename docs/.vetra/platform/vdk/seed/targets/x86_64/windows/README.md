# x86_64 Windows seed kit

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
