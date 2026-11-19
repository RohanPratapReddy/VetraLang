# loom_observability: status

Rigorous tests still to write: every FSM transition table against the doc, invalid event totality per state, method table order against the class, config validator bounds.

| Item | Status | Notes |
| :--- | :--- | :--- |
| archetype data (error code, pillars, tier, Send/Sync) | done | all parts |
| typed FSM ($stmac) | subset | state and transition tables with a step function; E4001 compile time checks blocked |
| method tables of the primary class | subset | names and async flags; bodies blocked |
| $pl and $ppl pipelines, $dec aspects, $sig, enums and config structs | blocked | declarative forms are not compiled; names are in loom_export |
| class bodies (I/O, network, OS, hardware, clocks, crypto) | blocked | stubs: no function performs the real work; callers get no result type |
| $handle Result payloads, deadline and cancel token arguments | blocked | needs Result enum payloads |
