# vvm_memory: open points against the library document

Status words: done, subset (works for the stated subset), open (not built, rigorous test needed), blocked (needs another library, service or hardware).

| Document section | Status |
| :--- | :--- |
| 6 arena, stack limits | subset: validation of arena, stack and frame limits |
| 6 `$vmem` tiers, heap, safety model | subset (budget counters done): blocked: needs the vmem engine; rigorous test: tier budgets and guard behaviour |
| runtime parts in `vvm_runtime` (tier budgets) | done: Result based pure logic |

## vmem core (docs/engines/memory-safety.md; ledger docs/engines/ledger)

| Document section | Status |
| :--- | :--- |
| 1.3, 1.3.1, 4.4 tiers, matrix, chains | done (tables and pure rules), design point numbers only |
| 2.1, 2.5 address codec, tags, provenance, size classes | done for the codec and arithmetic; hardware tag realisations (MTE, LAM) blocked on bare metal |
| 2.2 to 2.4 controller keys | done in `engine_controls/vmem_startup.vtra` (not duplicated) |
| 8.2, 8.4 translation and reference tables, epochs, invariants | subset: linear row tables in caller arrays (no open addressing, no CRC or TMR rows); I2 and I7 not modelled |
| 16.1 free only invariant | subset: placement skips marked foreign ranges, `vmem_map_physical` answers E8316 |
| 16.6 gate classification | done (table) |
| 17 API | subset: simulated store without generics, `Result`, ownership, async handles; `vmem_prefetch`, `vmem_share`, `vmem_numa_hint` keep little state; `vmem_fill_async`, `vmem_checkpoint`, `vmem_restore`, `PinGuard.bus_handle`, `into_shared` not built |
| 3, 7, 9 to 15 | not built (waves B to E) |
