# vvm_traps: open points against the library documents

Status words: done, subset (works for the stated subset), open (not built, rigorous test needed), blocked (needs another library, service or hardware).

| Document section | Status |
| :--- | :--- |
| 9 section 2 eleven reasons, names, messages | done |
| 9 section 2.2 mapping to `InterpError` | done (`vvm_trap_status`) |
| 9 sections 3, 5 to 7 trap delivery, `EXC` unwinding, panic, defer, tiers | blocked: needs the object and runtime profiles and fibers; rigorous test: exact trap state per reason against the machine |
| 9 section 4 exit statuses | done for the table of doc 12 section 12 (data); the unified CLI table is open |
| 9 section 10 other enums (memory, execution, debug bands) | open: only the members the launcher needs are present |
| 12 section 12 exit status | done: all eleven outcomes |
| 12 section 13 signals | subset: the exit number only; delivery is blocked (host) |

| pointer | pure logic of this layer is in `vvm_runtime/options` (Result and closure forms) |
