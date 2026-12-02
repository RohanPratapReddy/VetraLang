# __pipeline__ decisions (taken without questions, recorded here)

- The slot commit is the 16-byte compare-and-swap of the pair (position low word, epoch high word, odd epoch means frozen), through `__atomic_cas128__` (lock cmpxchg16b); the pair is aligned inside the array; all access is behind slot_view, slot_cas, slot_set (kernel.vtra).
- Capacity is a reserved address range with chunk accounting: segments of 256 slots and pool chunks are committed on demand through the budget and retired when idle.
- Timers: one hierarchical wheel per worker (five levels of 64 slots); slot lists are intrusive doubly linked lists under a short per-slot lock with bounded waits (producer 256 tries, consumer 1,000,000, cancel 64); cancel is O(1) (state word, then unlink and free at once; a cancel that cannot take the lock in its bound leaves a tombstone freed at the next visit); a timer id carries the generation of its node.
- Syscall handoff with standby carriers: a context whose carrier is in a long call moves to a parked spare (spares are created when none is parked); the thread that returns parks itself in the standby pool and its routine goes back to the runnable queue; a full standby pool is E9443.
- Benchmarks: tests/vdk/kernels/pipeline/bench (run.sh, body.vtra, results.tsv). Machine independent assertions: gate operation counts, flat cost across sizes for submit, timer insert and cancel, rate limiter accuracy, footprint back to base when idle, no allocation on the interrupt path. Absolute figures are recorded as cycles of the time stamp counter and checked against the design budgets with a tolerance factor (the reference ratio of three cycles per nanosecond is an assumption).
- Ledger statuses: tested (symbol and test named, and the test body references the symbol), out_of_scope (with a citation of the document line that declares the scope, and for kernel owned statements an owner ledger row that is built), not_a_requirement (headers, tables of contents, links, plan administration).
- Pool allocation keeps a lowest-free-chunk hint so the cost stays flat as the pool grows.
- The ledger covers 1083 normative statements extracted by .dmp/.audit/tools/pl_extract.py; curated per statement for the execution engine, vvm/33, the async plan and plan 5 section 6; the other sources are mapped by statement rules at topic level (notes say so); checker: pl_check.py.
- Proposed registry numbers pending owner confirmation: E9458 budget exhausted, E9459 bad config, E9929 growth denied, E9930 pressure, E9931 shrink busy.
- PipelineKernel (the fabric handle) is defined in vpi.vtra; the compiler does not yet follow facade re-exports of imported names.
- Fallback order: entries known at engage run sorted by (lane, arrival); later arrivals run after the cursor in their own sorted order.
- Tests import the kernel modules by relative path (absolute imports of one module from two importers duplicated it in older compilers).
- Open: vetragot/vmem adapters, decision log, lookahead predictor, client classes (see pipeline.tsv status open).

## Registry numbers (proposed, pending owner)
E9458 budget exhausted, E9459 bad configuration, E9929 growth denied, E9930 pressure, E9931 shrink busy are used as the default numbers; they are proposed, pending owner confirmation.
- Every tested row names at most six exact functions chosen from the statement (per statement refinement inside each topic); the checker (.dmp/.audit/tools/pl_check.py) fails a tested row without the note "curated per statement", with more than six symbols, with a symbol missing from the module, or whose tests do not mention the symbol. Final counts: 1083 rows, 440 tested, 112 not_a_requirement, 531 out_of_scope (each with a document citation).
- Std library statements that describe what the pipeline must provide (bounded waits, keyed ordering, completion through the bottom half, top half without allocation, fast control word) are tested rows; the rest of the library API is cited as out of scope.
