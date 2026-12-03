# scheduler: status

| Section | Status | Notes |
| :-- | :-- | :-- |
| 1 work item model, 2 cost model, 4 placement, 5 balance, 7 locality, 9 fallback, 11 determinism | subset | integer model; steps 1 to 6 in vctrl |
| 6 profile tuning, 8 thermal budget beyond the derate and floor, 10 autograd, 12 serving | not built | no feedback loop; no power cap |
| capability descriptor | subset | no 128 byte encoding; floats of the doc are integers |
| numeric target ids | pending | named constants in routing/ids |
| decision authority | changed | `__vctrl__` decides, `__pipeline__` and `__vetragot__` consume; only vctrl needs adjusting when the docs land |

## The Ring-0 controller kernel (`vetra/vdk/tools/vetrac/kernels/priority/__vctrl__`, 2026-12-02)

The library above is the earlier subset. The controller kernel is the full implementation and covers the rows that the library lists as not built:

| Section | Status in `__vctrl__` | Notes |
| :-- | :-- | :-- |
| 1 to 5, 7, 9, 11, 13 | built | placement order, cost model with growth and pressure terms, chain, spill, shards, fallbacks, determinism modes, signed decisions, chained log |
| 6 profile tuning | built | per (function, device, bucket) counters correct the efficiency table |
| 8 thermal and power | built | derate, stop, drain, power cap; the load of the host (`os_pressure_set`) lowers the CPU pools with hysteresis |
| 10 autograd, 12 serving | built | recompute against spill, KV block plan |
| lanes and rate classes of the waitlist kernel | built | sampled through a port, hysteresis, shedding with the four actions of the traffic controller block (throttle, pause, drop, reroute), rate term in the cost |
| collectives (all-reduce, broadcast, reduce, scatter, gather, all-gather, reduce-scatter) | built | ring, tree and flat plans by the cost model, canonical tree in the strict modes, signed plans, replan when a device drops |
| elastic budgets, supervision, signals, interrupts, syscalls, command bus, locks, daemons | built | see `docs/engines/ledger/vctrl.tsv` |

Still open: the numeric target ids and the 128 byte capability encoding (the kernel keeps capabilities as integer fields).

