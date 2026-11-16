# hw_control engine: status

Rigorous tests: written (tests/engines/hw_control/rigorous_*: known answers, tables, seeded differential runs, mutation.sh); remaining gaps are the blocked rows below.

| Section | Status | Notes |
| :-- | :-- | :-- |
| 1 process lifecycle | subset | declaration check, state machine, `Result`/`Option` forms and the `ProcDriver` trait (`proc_start`, `proc_stop`, `HostedDriver`); real spawn, signals, handles, rlimits, IPC need the OS |
| 2 counters, timers, watchdogs | subset | integer models plus float64 views, closure timer walk, `WdWait` poll future; no hardware time sources |
| 3 en, dis-en, intr, hlt | subset | depth balance and vector check; no real interrupt control |
| MPU tile pre-arming (`mpu_prearm_controller`), NUMA migration, telemetry | blocked | not built |
| 14 ProcError | done | 9710..9726; 9739 used for not implemented (request a registry name) |
