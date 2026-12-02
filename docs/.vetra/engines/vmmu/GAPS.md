# __vmmu__ gaps

Built and tested: every in scope row of `docs/engines/ledger/vmmu.tsv` (453 built, 383 out_of_scope with an owner).

| Area | Status | Notes |
| :-- | :-- | :-- |
| hardware | model | page tables, TLB, ECC, tags and devices run on the host model; the same code path drives real hardware through the backend, which needs bare metal and is not exercised on the development VPS |
| `kernel.vtra` import of the registry | done | boots through the registry (`registry_boot`) |
| containment levels one to three | subset | the ladder records the level and aborts jobs from level two; the ring drain of level one and the shadow rollback of level three are the work of the table and the control plane (`__vetragot__`) |
| host probe fields (19.2 and 19.3, 19.5, 19.6) | out_of_scope | owned by `platform/vvm/memory/backend/capability` |
| deduplication, compression, collector, borrow checker | out_of_scope | owned by `__vetragot__`, the compression engine, the collector and the compiler |
| `vctrl/integ/run.sh` | broken harness | the temporary directory name with a dot is lexed as a numeric suffix (E11102); not a unit problem |
