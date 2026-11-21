# seal_rematerialize: gaps against docs/platform/seal/7

| Section | State |
| :--- | :--- |
| 1 invariants, 2 actors and regions, on disk layout | not built (OS) |
| 3 steps | modelled as states only |
| 4 state machine | done as a table model: states, forward edges, abort edges, commit point |
| 5 protected staging | blocked: OS (mlock, private directory) |
| 6.1 journal record | done (layout and hash chain); no test of the chain beyond construction |
| 6.2 write protocol (fsync points) | blocked: OS |
| 6.3 recovery on restart | done as a decision function over facts supplied by the caller |
| 7 commit per platform, 8 crash analysis | blocked: OS; the model has the single commit edge |
| 9 idempotence and concurrency (locks) | blocked: OS |
| 10 execution gate, 11 running the artifact | blocked: agent and loader |
| 12 cache, 13 audit | blocked: stubs (no cache, no audit log) |

Rigorous tests still to write: every edge of the transition table, abort from each state, no abort after COMMITTED, journal chain break at head, middle and tail, recovery table row by row, idempotence of recovery.
