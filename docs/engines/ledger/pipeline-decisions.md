# __pipeline__ decisions (taken without questions, recorded here)

- 64-bit packed compare-and-swap (epoch 16 bits, position 48 bits) replaces the 128-bit slot commit; odd epoch means frozen.
- Capacity is a reserved address range with chunk accounting: segments of 256 slots and pool chunks are committed on demand through the budget and retired when idle.
- One level hashed timing wheel with absolute expiry instead of a hierarchy.
- Proposed registry numbers pending owner confirmation: E9458 budget exhausted, E9459 bad config, E9929 growth denied, E9930 pressure, E9931 shrink busy.
- PipelineKernel (the fabric handle) is defined in vpi.vtra; the compiler does not yet follow facade re-exports of imported names.
- Fallback order: entries known at engage run sorted by (lane, arrival); later arrivals run after the cursor in their own sorted order.
- Tests import the kernel modules by relative path (absolute imports of one module from two importers duplicated it in older compilers).
- Open: vetragot/vmem adapters, decision log, lookahead predictor, client classes (see pipeline.tsv status open).

## Registry numbers (proposed, pending owner)
E9458 budget exhausted, E9459 bad configuration, E9929 growth denied, E9930 pressure, E9931 shrink busy are used as the default numbers; they are proposed, pending owner confirmation.
