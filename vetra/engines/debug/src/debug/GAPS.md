# debug engine: status

Rigorous tests still to write: hit rule matrix (thread, ignore, condition, temporary), hardware slot exhaustion and fallback, stepping event traces per mode, ring wrap and cursor edges, command admission table.

| Section | Status | Notes |
| :-- | :-- | :-- |
| 1 session lifecycle, protocols (DAP, RSP) | subset | state and admission only; `dbg_protocol_frame` stub |
| 2 breakpoints, watchpoints | subset | table and rules; no patching, no DRn programming, no condition compiler |
| 3.1 stepping | subset | decisions over events; no single step trap |
| 3.3 TTD | subset | sequence ring and cursor; no recording of state, no replay |
| 4 unwinding, registers, GPU state | blocked | stubs answer ERR_DEBUG_NOT_IMPLEMENTED |
| 5 memory inspection, sanitizers | blocked | stub |
| 24.1 DebugError | done | 9400..9418; 9439 used for not implemented (request a registry name) |
