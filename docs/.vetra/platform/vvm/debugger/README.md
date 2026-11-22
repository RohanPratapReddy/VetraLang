# Debug engine (session model, breakpoint table, stepping, trace ring, ptrace host)

`src/debug.vtra` plus parts in `src/debug/`: DebugError band, breakpoint kinds and table with hit counts, ignore counts, logpoints, temporary points and the four hardware slots, stepping decisions, the time travel trace ring with a replay cursor, session state and command admission, and the host part (ptrace sessions, registers, target memory, frame pointer unwinding, ELF core files, RSP and DAP frames). Interfaces: `src/debug/INTERFACES.md`. Smoke tests: `sh tests/platform/vvm/debugger/base/run.sh`.
