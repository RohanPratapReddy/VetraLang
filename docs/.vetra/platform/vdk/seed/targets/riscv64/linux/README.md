# riscv64 Linux seed kit

Static, libc-free programs. Triple `riscv64-unknown-linux-gnu`. Assembled through the C preprocessor (`-x assembler-with-cpp`); the shared code is written once against the instruction layer of the architecture.

## ABI and OS notes

- Seed convention is the RISC-V psABI: args `a0-a5`, result `a0`, callee-saved `s1-s3` (`s11` carries `vt_state`); thread pointer `tp`.
- Syscalls: `ecall`, `a7` = number, errors are `-errno`; the asm-generic table has no open: `openat` is used. Cache: `fence.i` plus the `riscv_flush_icache` call.
- Entry: the kernel stack holds argc, argv, 0, envp, 0, auxv; `_start` passes its address to `vt_start_common`, which fills `vt_state`, calls `vt_main(argc, argv, envp)` and exits with its result.
- Atomics are exclusive-monitor or compare-and-swap loops with barriers; the instruction cache is made coherent by `vt_jit_icache_flush`; the container writer emits a one-segment ELF executable (`vt_hdr_build`).

## Verification

Assembled for the triple, symbol closure checked, golden instruction bytes and the container template (parsed with the LLVM object tools) compared in
`tests/platform/vdk/seed_targets/run.sh`. Nothing of this family executes on the build host (no emulator): the self test and the syscall layer are unrun. See `GAPS.md` in `../..`.

## Files

| File | Content |
| :--- | :--- |
| `target.inc` | flags of this kit |
| `start.s` | entry point, `vt_state`, argv / envp capture |
| `syscalls.s` | the OS layer: the `vt_sys_*` calls |
| `abi.s` | calling-convention trampolines, coroutine context switch |
| `tls.s` | thread pointer access, thread block |
| `atomics.s` | atomics, fences, spin locks |
| `jit.s` | code cache, write-then-execute switching, instruction-cache flush |
| `header.s` | ELF template and the writer routines |
| `selftest.s` | exit-code self test (`vt selftest ok`, status 0) |
| `sysall.inc` | generated: every system-call number of the platform that the reference tables list |
