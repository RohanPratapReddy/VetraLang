# __vmmu__ gaps

Built and tested: every in scope row of `docs/engines/ledger/vmmu.tsv` (453 built, 383 out_of_scope with an owner).

| Area | Status | Notes |
| :-- | :-- | :-- |
| hardware | model | page tables, TLB, ECC, tags and devices run on the host model; the same code path drives real hardware through the backend, which needs bare metal and is not exercised on the development VPS |
| `kernel.vtra` import of the registry | done | boots through the registry (`registry_boot`) |
| containment ladder | done | level 1 signed drain order with acknowledgement, bounded parks and escalation; level 2 abort and bypass; level 3 shadow copy rollback of the tables and the pool (bounded by `vmmu_snapshot_limit`, TMR header, checksum); levels 4 and 5 containment; recovery back down by healthy report and quiet time |
| host probe fields (19.2 and 19.3, 19.5, 19.6) | out_of_scope | owned by `platform/vvm/memory/backend/capability` |
| deduplication, compression, collector, borrow checker | out_of_scope | owned by `__vetragot__`, the compression engine, the collector and the compiler |
| `vctrl/integ/run.sh` | broken harness | the temporary directory name with a dot is lexed as a numeric suffix (E11102); not a unit problem |
