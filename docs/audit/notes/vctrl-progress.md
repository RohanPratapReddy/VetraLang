# __vctrl__ progress log (re-read after any context reset)

Working copy of the source parts: /root/.tmp/vc/parts/p01..p16 (cat into all.vtra; the committed kernel is vetra/vdk/kernels/priority/__vctrl__/kernel.vtra = the concatenation).
Compile: /root/.tmp/compl_v36 all.vtra -o all.x (about 90 s). Tests: tests/vdk/kernels/vctrl/*.vtra are appended to the kernel text by run.sh and run with expected exit codes (.rc).

## Done (compiles)
p01 consts/errors | p02 SipHash MAC, CRC32C, packet bytes | p03 model structs | p04 Ctl, bind, devices, device FSM | p05 work graph (cycles, fences, fusion, inheritance, aging) |
p06 directory, replica FSM, versions, tokens | p07 cost model + feasibility (elastic budgets) | p08 elastic budgets, scale orders, make_room, yield | p09 placement policy |
p10 residency planning, prefetch, recompute | p11 decide/sign/verify/log/route | p12 packets/commands/fast word | p13 report/events/cancel/errors |
p14 supervisor (party FSM, boot/shutdown, sigterm tree, watchdog, escalation, restart, reconstruct, fault, poison) | p15 control plane (signals, irq, syscalls, daemon, bus, cfg, locks) |
p16 scale tick, kv plan, snapshot, invariants, supervise_tick, unbind, simulated fabric (compiling)

## In progress
assemble into repo, tests, ledger vctrl.tsv, decisions file, vpi.vtra

## Next
sibling integration (pipeline, vetragot, vmmu, vmem adapters), whole-ecosystem tests, audit loop

## Decisions
- kernel is self-contained: the sibling kernels are reached through function-pointer ports (PartyPort hooks, VmemPort budget surfaces) because the older kernel sketches import libraries that do not exist
- all arithmetic is integer fixed point (permille, nanoseconds, giga-ops, MB/s): deterministic for replay
- the controller is a Ring-0 module ($privilege: ring0): no recursion, no raw pointers
- MAC: SipHash-2-4 with two keyed instances for a 128 bit tag; compares are constant time

## Parked
(none)

## Update (cycle: integration)
- Fuzz green (4 seeds, 27 isolated ops). Ledger vctrl.tsv 78 rows tested; decisions file I1-I2 added.
- Bridges: bridge.vtra (vmmu + vmem hooks and budget surface), bridge_got.vtra (vetragot ports, alias, flat decision), bridge_pipeline.vtra (pipeline hooks, decision record).
- Integration test tests/vdk/kernels/vctrl/integ/run.sh passes on compl_stable (real boot, STOP/CONT, decision to replicas, budget order, shutdown).
- Full suite (10 cases) passes on compl_stable; no regression versus the earlier compiler.
- Next: re-audit docs vs ledger, cross-kernel crash/restart scenarios, commit.

## Update (cycle: collectives, lanes, fast word, adapters, audit)
- Built: collectives (t_coll), lane/rate coupling + os give-away + actions (t_lanes), fast control word + 0x80 chains (t_fast), engine adapters (events, orders, grants, heartbeat), lifecycle commands, daemon control and all 14 syscalls (t_daemon), fabric port + dunder dispatch, bridges for lanes/rate/signed pressure orders.
- Integration (tests/vdk/kernels/vctrl/integ/run.sh, dot-free scratch dir) exercises real vmmu, vetragot ports/controller (read copy ends shared, write copy one owner, stale epoch and unknown extent refused by the table), pipeline hooks, vmem hooks and adapters, vmmu signed pressure order into the pipeline.
- Audit passes: 3 (each found gaps: fast word, engine adapters, lifecycle, backpressure watermarks/actions, os give-away); last pass found nothing uncovered.
- Suite on compl_stable: 15 cases + integration + dunder green; fuzz 31 ops + mixed seeds green.
