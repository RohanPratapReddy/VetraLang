# debug engine: status

Rigorous tests: written (tests/platform/vvm/debugger/rigorous_*: known answers, tables, seeded differential runs, mutation.sh); remaining gaps are the blocked rows below.

| Section | Status | Notes |
| :-- | :-- | :-- |
| 1 session lifecycle, protocols (DAP, RSP) | subset | state and admission only; `dbg_protocol_frame` stub |
| 2 breakpoints, watchpoints | subset | table and rules; no patching, no DRn programming, no condition compiler |
| 3.1 stepping | subset | decisions over events; no single step trap |
| 3.3 TTD | subset | sequence ring and cursor; no recording of state, no replay |
| 4 unwinding, registers, GPU state | blocked | stubs answer ERR_DEBUG_NOT_IMPLEMENTED |
| 5 memory inspection, sanitizers | blocked | stub |
| 24.1 DebugError | done | 9400..9418; 9439 used for not implemented (request a registry name) |
| typed part (level 8) | done | `DebugTarget` trait with `NoTarget`, `dbg_open`, `dbg_read_checked`, closure walks over breakpoints (`dbg_bp_each`, `dbg_bp_count`, `dbg_bp_first_match`), float64 `dbg_ttd_fill`, `StopWait` poll future; ptrace, wire protocols, unwinding, registers need the OS |
