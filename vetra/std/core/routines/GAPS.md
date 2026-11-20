# routines: status of std-routines-library.md

Rigorous tests still to write: random schedules against a reference model for the deque and lanes, exhaustive FSM table checks, reorder buffer wrap and flush fuzz, cycle model against hand pipelines with mixed hazards.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1.3 scheduler | subset | lanes with aging, 61st tick rule, steal order for SmtSiblingFirst only (other topologies are not ordered by the document); netpoller, timers, sysmon, preemption blocked |
| 2 enumerations | done | as constants |
| 3 descriptors | not-built | hardware descriptors need structs with enums and floats |
| 4 channels, deque, ROB | subset | single threaded models; waiting forms, rendezvous hand-off, atomics, slab arena not built |
| 6 pipelines (closure form) | subset (`stages`, level 8) | `rtn_pipe_two/three[T]`, `rtn_workers_run[R]`, `rtn_workers_reduce[R]` run on the calling thread |
| 5 classes, `$pl`, `$@`, 8 to 13 attachment and decorators | blocked | classes, `$pl`, `$@`, async runtime with workers |
| 7 state machines | subset | transition tables plus the v2 block fence and the table driven runtime `stmac_engine` (`rtn_fsm_engine_init`); the `$stmac` block itself is not parsed by the bootstrap compiler |
| 14.2 RoutinesError | done | numbers and names |
