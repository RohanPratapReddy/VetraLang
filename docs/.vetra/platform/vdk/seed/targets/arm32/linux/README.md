# arm32 Linux seed kit

Static, libc-free programs. Triple `armv7-unknown-linux-gnueabihf`.

## ABI and OS notes

- Seed convention is AAPCS32 (hard-float VFP variant for doubles): args `r0-r3` then stack, 64-bit values in even/odd pairs, result `r0` (`r0:r1`), callee-saved `r4-r11`, `sp` 8-byte aligned at each call. `r10` carries `vt_state` into Vetra code.
- Atomics are `ldrex` / `strex` (`ldrexd` / `strexd` for 64 bit) between `dmb ish`; the thread pointer is TPIDRURW (`mcr p15, 0, rN, c13, c0, 2`, slot 0 = self pointer).
- ARM state. Syscalls: `svc #0`, `r7` = EABI number (parked in `ip` across the call), `r0-r5`, errors are `-errno`. Time is 64-bit (`clock_gettime64`, `clock_nanosleep_time64`, `futex_time64`); file offsets stay 32-bit; `mmap` is `mmap2` with the offset in pages. The *at calls replace open, stat, rename, unlink, mkdir, rmdir, readlink, dup2.
- Threads are `clone` with a start block holding `{fn, arg, tls}`; signals use `rt_sigaction` with `SA_RESTORER` (`vt_sigreturn_tramp`). Instruction cache: the private `cacheflush` call (0xf0002).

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
