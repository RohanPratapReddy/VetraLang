# debug engine: status

Rigorous tests: written (tests/platform/vvm/debugger/rigorous_*: known answers, tables, seeded differential runs, mutation.sh); remaining gaps are the blocked rows below.

| Section | Status | Notes |
| :-- | :-- | :-- |
| 1 session lifecycle, protocols (DAP, RSP) | subset | state and admission; `dbg_rsp_encode/decode` (checksum, `}` escapes) and `dbg_dap_encode/decode` (Content-Length framing) are real; no run-length decoding (`*`), no message dispatch |
| 2 breakpoints, watchpoints | subset | table and rules; `dbg_write_target_memory` can patch a process but no breakpoint instruction is inserted by this part, no DRn programming, no condition compiler |
| 3.1 stepping | subset | decisions over events; `dbg_single_step` is a real PTRACE_SINGLESTEP |
| 3.3 TTD | subset | sequence ring and cursor; no recording of state, no replay |
| 4 unwinding, registers, GPU state | subset | ptrace `dbg_read_registers/write_registers` (27 words), frame pointer `dbg_unwind` (no CFI or `.eh_frame` tables, so frameless code ends the chain early), ELF core registers and memory (`dbg_core_*`); GPU state: not built, no GPU on the host |
| 5 memory inspection, sanitizers | subset | `dbg_read_target_memory` and `dbg_write_target_memory` over `/proc/PID/mem`; sanitizers: not built |
| 24.1 DebugError | done | 9400..9418; 9439 stays registered, nothing answers it any more (request a registry name) |
| typed part (level 8) | done | `DebugTarget` trait with `PtraceTarget` (ptrace launch and attach, registers, memory), `dbg_open`, `dbg_read_checked`, closure walks over breakpoints, float64 `dbg_ttd_fill`, `StopWait` poll future |
| host part | subset | Linux x86-64 only (other machines: ptrace requests are not issued; core files of another machine answer ERR_DEBUG_ARCH_UNSUPPORTED); count returning functions answer the negated code |
