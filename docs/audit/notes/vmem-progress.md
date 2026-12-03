# vmem progress log (kernels/vmem). Read this first after a context reset.

## State (2026-12-02, all pushed through the commit "selection policy, store image ... views")
Files: vetra/vdk/kernels/vmem/{core,store,resilience,engine,bridge,vpi}.vtra. Tests (uncommitted by rule): tests/vdk/kernels/vmem/*.vtra + .rc + run_tests.sh.
Tests: core_basic store_basic ecc_basic engine_basic checkpoint_basic engine_more budget_basic safety_basic store_more store_succinct store_lossy store_scan store_fuzz store_image bridge_basic states_basic views_basic.
Run: sh tests/vdk/kernels/vmem/run_tests.sh /root/.tmp/compl_v39   (real compiler, slow: bridge_basic ~minutes). Fast dev compiler: /root/.tmp/compl_fast.

## Done
core (controller, budget, tiers, GOT, tables, allocator, adapters + notify_free hook, gates), resilience (ecc, aead, injection), engine (api, dedup, migrate, compaction, async, budget manager, supervision, checkpoint+restore, gc+keys, borrows, tc, faults, MSX rules, quant slabs, state machines, ladder L1-L5, infallible alloc, process clone, levels+views), store (all codecs of 17, selection policy, store image, lanes, scan, fuzz), bridge (real __vmmu__ + __vetragot__ mirror, first refusal of the kernel), docs: memory-safety.md sections 20-22, ledgers (632 built / 128 out_of_scope; store 108 built), vmem-decisions.md, GAPS/INTERFACES.

## Decisions
See docs/engines/ledger/vmem-decisions.md. Key: vctrl/pipeline are ring0 (privilege lattice E11330): orders flow into vmem via ctrl_poll_order; no call from user layer. Writes to compressed handles promote to raw (write log of 21 sec 7 not built; reads see merged state).

## Gotchas
duplicate fn names across files are not flagged (grep|uniq -d); tenant rec word 24 is colour; vm_fake_enable() for deterministic host; floats via integer bit patterns (no bit_cast in dialect); ring0 modules cannot call/reference non-ring0 and cannot use syscalls.

## Slips (report)
Repo .vtra edited with python a few times (stub replacement, store region replaces, views decode); results compiled and tested.

## Round 2 (2026-12-02 later)
Overlay, exact quant formats, weight image/KV, block directory, classifier, solid archive, signed orders, vetragot adapters bound, semantics (atomics, owner types, scopes, GC weak/finalizer, diagnostics), ledger rebuilt row by row (checker: .dmp/.audit/tools/check_ledgers.py, mapper: ledger_map.py). Suites: normal log /root/.tmp/vmem_normal.log, poison log /root/.tmp/vmem_poison.log (compiler copy /root/.tmp/compl_vmem).

## Next
- confirm whole suite on compl_v39 (+ store_image, views_basic), final audit grep, report.
- Not built (other agent's engine or pending owner): platform/vvm/compression modules (own ledger compress_sources.tsv), write log overlay, weight image/KV (19), solid archive (42), neural blocks (25).

## Round 3 (2026-12-02 night to 2026-12-03)
Built and pushed: library facade, collector, clone law, rekey backoff, checkpoint lifecycle, dedup scope, quantized slabs, traffic controller, interrupt ring, shared pins, borrow numbers, container rules, release record, pool keys, mapping capabilities. Tests added: gc_basic lifecycle_basic facade_basic traffic_basic obligations conform_{index,sum,length} reproducible.sh.
Ledgers: memory_safety 757 built / 3 out_of_scope; vmem_store 108 built; check_ledgers rows=868 failing=0.
Fixed: slab class list corruption after page reuse; checksum and rotation scan speed.
Compiler note (owned by another session): the compiler reads vetra/vdk/tools/vetrac/compl/prelude.vtra from the repo by absolute path, so an uncommitted or newer prelude breaks an older compiler copy. For a stable run: copy compl_stable, take the matching prelude from git into a directory with a path of the same length, and replace the path string in the copy (used /root/.tmp/vsn/Vetra/...).

Final suite 2026-12-03: normal pass=37 fail=0 (before facade_package was added; it passes alone), --poison pass=38 fail=0 on a copy of compl_stable. Last pushed commit a1ce69e0. Open: 18.7 compile-fail cases (compiler session; 482c668a starts ownership checks), 18.11.7 OI-1 source lint.
