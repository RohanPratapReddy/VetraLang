# aarch64 iOS seed kit

Static, libc-free programs. Triple `arm64-apple-ios`.

## ABI and OS notes

- Seed convention is AAPCS64: args `x0-x7`, result `x0`, callee-saved `x19-x28 x29 x30`, `sp` 16-byte aligned at each call; `x18` is never touched (platform register). `x28` carries `vt_state` into Vetra code.
- Entry: `[sp]` = argc, argv, envp, then auxv (ELF) or apple strings (Apple); the kit calls `vt_main(argc, argv, envp)` and exits with its result.
- The thread pointer is `tpidr_el0` (slot 0 = self pointer). Instruction cache: `dc cvau` / `ic ivau` / `dsb` / `isb` over the range.
- 128-bit compare-exchange is an `ldaxp` / `stlxp` pair; all other primitives are `ldaxr` / `stlxr` loops (ARMv8.0, no LSE needed).
- Same register ABI and number table as the macOS kit (`svc #0x80`, `x16`); the code is shared and only the triple and the `OS_IOS` flag differ. The sandbox filters raw syscalls and code signing forbids unsigned executable pages: the kit is for jailbroken / developer-mode devices and for assembling reference output.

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
