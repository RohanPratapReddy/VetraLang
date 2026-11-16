# vvm_debug: open points against the library document

Status words: done, subset (works for the stated subset), open (not built, rigorous test needed), blocked (needs another library, service or hardware).

| Document section | Status |
| :--- | :--- |
| 11 debugger, profiling, checkpoint interfaces | subset: configuration records and duration parsing; hooks bind to the engine monitor |
| 11 agent protocol (`negotiate`), DAP, time travel | blocked: VDK side and protocol server |
| 12 section 8 checkpoint options | subset: interval and ttl parsing; floor and quota validation open (`ERR_CLI_CKPT_INTERVAL_BELOW_FLOOR`) |

| pointer | pure logic of this layer is in `vvm_runtime/options` (Result and closure forms) |
