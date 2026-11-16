# hw_control engine: status

Rigorous tests still to write: every table against its document section, every state machine transition pair, boundary values of each check, hostile inputs.

| Section | Status | Notes |
| :-- | :-- | :-- |
| 1 process lifecycle | subset | declaration check and state machine; no spawn, signals, handles, rlimits, IPC |
| 2 counters, timers, watchdogs | subset | integer models; no hardware time sources, no triggers |
| 3 en, dis-en, intr, hlt | subset | depth balance and vector check; no real interrupt control |
| MPU tile pre-arming (`mpu_prearm_controller`), NUMA migration, telemetry | blocked | not built |
| 14 ProcError | done | 9710..9726; 9739 used for not implemented (request a registry name) |
