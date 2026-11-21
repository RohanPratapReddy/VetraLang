# thumb Windows seed kit

Static, libc-free programs. Triple `thumbv7-pc-windows-msvc`.

## ABI and OS notes

- Seed convention is AAPCS32 (hard-float VFP variant for doubles): args `r0-r3` then stack, 64-bit values in even/odd pairs, result `r0` (`r0:r1`), callee-saved `r4-r11`, `sp` 8-byte aligned at each call. `r10` carries `vt_state` into Vetra code.
- Atomics are `ldrex` / `strex` (`ldrexd` / `strexd` for 64 bit) between `dmb ish`; the thread pointer is TPIDRURW (`mcr p15, 0, rN, c13, c0, 2`, slot 0 = self pointer).
- Thumb-2 only (Windows on ARM). No raw service numbers: `mainCRTStartup` reads the PEB through the TEB (CP15 c13), resolves kernel32 / kernelbase exports by FNV hash into `vt_win_slots` and calls through it. TLS lives in `TEB.TlsSlots[index]`. Time uses a shift-subtract 64/32 divide (no hardware divide assumed).
- The shared arm32 files (abi, atomics, header, cache) are written to assemble in both ARM and Thumb states; the PE32 template carries machine `IMAGE_FILE_MACHINE_ARMNT`.
- Same design limits as the aarch64 Windows kit: anonymous mmap, system-chosen thread stacks, no signals, no sockets, narrow command line and empty environment.

## Verification

Assembled for the triple, symbol closure checked, golden instruction bytes and the container templates (parsed with the LLVM object tools)
compared in `tests/platform/vdk/seed/targets/run.sh`. Nothing of the ARM family executes on the build host (no emulator): the self test,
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
