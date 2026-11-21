# Process and hardware control engine (process lifecycle, counters, watchdog)

Source `src/hw_control.vtra` plus parts in `src/hw_control/`: ProcError band, process declaration check and lifecycle state machine with restart policy, hardware counter model, software timer deadlines, watchdog, critical section depth and interrupt vector check, and stubs for the operating system and PMU. Interfaces: `src/hw_control/INTERFACES.md`. Smoke tests: `sh tests/engines/hw_control/run.sh`.
