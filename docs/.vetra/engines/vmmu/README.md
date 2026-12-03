# __vmmu__ (virtual memory management unit)

Package: `vetra/vdk/tools/vetrac/kernels/priority/__vmmu__` (`mmu.vtra` the unit, `kernel.vtra` the registry and fabric adapter, `vpi.vtra` the facade). The unit owns the dynamic allocation and translation of CPU and GPU memory, storage and caches, per tier, in both directions, and controls the unified virtual memory of `kernels/vmem`. It absorbed the former `priority/__vmem__` dunder kernel (the seven memory configuration dunders).

Ledger: `docs/engines/ledger/vmmu.tsv` (generated and checked by `.dmp/.audit/tools/vmmu_gen.sh` and `vmmu_check.sh`: every built row names symbols that exist and tests that passed). Decisions: `docs/engines/ledger/vmmu-decisions.md`. Tests: `tests/vdk/kernels/vmmu/run.sh <compiler>`.
