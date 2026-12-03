# __pipeline__ progress log (re-read this after any context reset)

Task: build the Ring-0 supervisory waitlist AND the Vetra worker scheduler in pure Vetra at vetra/vdk/kernels/priority/__pipeline__/ until every non-out_of_scope
row of docs/engines/ledger/pipeline.tsv is built and tested. Loop: build chunk -> compile -> test -> commit -> re-audit docs (grep docs/ and .dmp/) -> add rows -> build gaps.
Rules: ring0 modules (no recursion, no raw memory, no syscall); no digits/phase words in names inside vetra/; tests in tests/vdk/kernels/pipeline (uncommitted, runner run_tests.sh);
never edit repo .vtra with Python; compiler /root/.tmp/compl_v36 (newest compl_v*); sibling agents: vmem a43467dab5747267e, seed aa87ce0efed7637dc (do not touch compl/seed).

## Done (committed)
- kernel.vtra: gate ledger, index rings, budget + config keys + chunk pools, task table + dependency counters + cycle refusal, segmented waitlist lanes (growth/idle shrink),
  overflow list with emergency reserve, ready heaps, aging, freeze/thaw, Tarjan watchdog, registry/E0814/wire words, state machine, top half rings, vector table, virtual mask,
  storm breaker, interrupt cycle table, rate limiter, snapshots, controller hooks (pl_set_budget, pl_on_pressure, pl_footprint_report, pl_release_shrink, pl_can_grow), tap, test hooks.
- tests: deps_basic, lanes_freeze, registry_watchdog, tophalf_cycle, ratelimit_divert, sizing_grow_shrink, budget_backpressure, isr_never_grows, resize_interleavings (all pass)

## In progress
- executor.vtra: routines, workers, Chase-Lev deque, steal, scheduler step, timers, handles, channels (written, compiling), then select, rob/latch/shadow ring, elastic pools,
  give-away, tc lanes/backpressure, fallback engine, shutdown, supervision (health/quiesce/drain/resume/reset/on_signal/status, signed orders, watchdog, heartbeat, fault containment)

## Next
- routing.vtra: packets (48 byte header, crc32c), command set, queues q_*, completions, capability tokens, work item/device/transfer machines, decision log, vctrl/vetragot
  interface (decide/route/command/report), spec_predict, per-engine client classes, adapters to vmmu/vetragot/vctrl/vmem by name
- ledger docs/engines/ledger/pipeline.tsv (all rows), decisions file, vpi.vtra facade, GAPS/INTERFACES docs, full audit pass, integration with sibling kernels when they land

## Decisions
- 128-bit slot commit = one 64-bit CAS of packed {epoch:16, position:48} (compiler has 32/64-bit atomics only); same freeze/claim atomicity.
- Reserved address space is static (bss); the budgeted/committed footprint is chunk accounting (chunks installed/released); budget set by the vmem controller via pl_set_budget.
- Dev profile traps unsigned underflow: all arithmetic is underflow-safe (compare before subtract / int64 differences).
- Timers: hashed timing wheel (one level with absolute expiry) instead of five levels; behavior identical, O(1) insert.
- Registry numbers for the budget rules from free slots: E9458, E9459 (exec band), E9929..E9931 (unified compute band): proposed, owner confirmation pending.

## Parked
(none)

## Findings to report (not mine to fix: compiler)
- compl (any version v29..v36) miscompiles `$if (workers_active != 8) { $ret 19; }` in tests/vdk/kernels/pipeline/sched_select_rob_pools.vtra when the left side is a global of an imported
  module and the loop before it called functions that changed it atomically; `8 != x`, `x == 8`, `x < 8 || x > 8`, or a local copy are correct. Repro: git history of that test. Tests use local copies.

## 2026-12-02 compiler finding (resolved: root cause found)
The "uint64 != literal" anomaly is a module-identity bug, not a compare bug: with an ABSOLUTE main path a module imported by absolute path (test) and by `./name` (executor) is loaded twice, with separate globals. Relative main path unifies. Repro: .dmp/.audit/repro/compare_uint64_literal.vtra (+ _files/). My fix: executor/routing import siblings by the same absolute path the tests use.

## 2026-12-02 evening
Done: facade (vpi/port/dunder) with PipelineKernel handle; routing.vtra interfaces (decision log, route/command/report/device_event/residency_ask), predictor, client classes; no-panic guards + fuzz (4 seeds x up to 60000 steps); fallback fuzz; ledger docs/engines/ledger/pipeline.tsv (48 rows, all built) + pipeline-decisions.md. Suite: 22/22 on compl_stable.
Next: re-audit docs/.dmp for new requirements; run suite on newest compiler; check siblings in git (vmmu/vetragot/vctrl/vmem) for new hooks.

## 2026-12-02 night (last round)
Done: doubly linked hierarchical wheel with O(1) cancel + generation ids (timer_cancel_mix: 40000 timers, interleaved cancels, node reuse); standby carrier handoff (carrier_handoff); bench harness (bench/run.sh) with machine independent assertions and recorded cycles; pool hint (flat alloc cost); ledger 1083 rows: 424 tested (checker verifies that test bodies reference the symbols), 112 not_a_requirement, 547 out_of_scope each with a doc citation; whole suite 29/29, also under --poison (compl_poison wrapper); pipeline integ, vctrl integ and bench green under --poison; vmmu suite under --poison running.
- final: ledger per statement curated; vmmu suite 29/29 and pipeline suite 29/29 under --poison; pl_check zero failures
