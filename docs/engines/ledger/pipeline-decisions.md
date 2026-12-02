# __pipeline__ decisions (taken without questions, recorded here)

- The slot commit is the 16-byte compare-and-swap of the pair (position low word, epoch high word, odd epoch means frozen), through `__atomic_cas128__` (lock cmpxchg16b); the pair is aligned inside the array; all access is behind slot_view, slot_cas, slot_set (kernel.vtra).
- Capacity is a reserved address range with chunk accounting: segments of 256 slots and pool chunks are committed on demand through the budget and retired when idle.
- Timers: one hierarchical wheel per worker (five levels of 64 slots), O(1) insert and cancel, cascading; slot lists are lock-free stacks with a state word instead of intrusive doubly linked lists (cancel marks, the visit frees).
- The syscall handoff marks the worker blocked and lets every worker steal from its queues; there is no standby carrier thread in the model.
- The ledger covers 1083 normative statements extracted by .dmp/.audit/tools/pl_extract.py; curated per statement for the execution engine, vvm/33, the async plan and plan 5 section 6; the other sources are mapped by statement rules at topic level (notes say so); checker: pl_check.py.
- Proposed registry numbers pending owner confirmation: E9458 budget exhausted, E9459 bad config, E9929 growth denied, E9930 pressure, E9931 shrink busy.
- PipelineKernel (the fabric handle) is defined in vpi.vtra; the compiler does not yet follow facade re-exports of imported names.
- Fallback order: entries known at engage run sorted by (lane, arrival); later arrivals run after the cursor in their own sorted order.
- Tests import the kernel modules by relative path (absolute imports of one module from two importers duplicated it in older compilers).
- Open: vetragot/vmem adapters, decision log, lookahead predictor, client classes (see pipeline.tsv status open).

## Registry numbers (proposed, pending owner)
E9458 budget exhausted, E9459 bad configuration, E9929 growth denied, E9930 pressure, E9931 shrink busy are used as the default numbers; they are proposed, pending owner confirmation.
