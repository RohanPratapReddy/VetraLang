# x86_16 BIOS boot-sector seed kit

Real-mode 16-bit kit for a BIOS boot sector, triple `i386-pc-none-elf` with `.code16`. Linked with `link.ld` (`ld -m elf_i386 -T link.ld --oformat binary`).

## Layout and ABI

- Sector 0: section `.boot` at 0x7c00 (entry `_start`: segments, stack at 0x7c00, drive in `dl`, loads the rest of the image with INT 13h AH=42h or CHS AH=02h), `.parttab` at 0x7dbe, `.bootsig` (0x55 0xaa) at 0x7dfe. The loaded image continues at 0x7e00 and starts `vt_main()`.
- Conventions: cdecl16 (stack words right to left, caller pops, result `ax` / `dx:ax`), `ds = es = ss = 0`, flat 64 KiB addressing. `vt_unreal_enter` lifts `fs`/`gs` limits to 4 GiB; `vt_pm_run` runs a 32-bit flat protected-mode callback and returns.
- OS layer (`vt_sys_*`) is BIOS: fd 0 keyboard (INT 16h), 1 console (INT 10h), 2 serial COM1, 3 the boot drive as raw sectors; memory is a bump allocator; `exit` powers off (QEMU/ACPI/APM ports) after writing the status to port 0xf4; time is the BIOS tick counter; `nanosleep` is INT 15h AH=86h; `getrandom` is RDRAND or a PIT/tick mix (not cryptographic); signals are interrupt vectors (SIGFPE int 0, SIGTRAP int 3, SIGILL int 6, SIGINT int 1Bh, SIGALRM int 1Ch, SIGUSR1 int 60h).
- Processes, threads, sockets, file systems: `-ENOSYS`.

## Verification

Assembled, linked to a flat image: size, the `55aa` signature at offset 510 and the INT 13h loader are checked; the code was not executed (no emulator on the build host). See `GAPS.md`.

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
