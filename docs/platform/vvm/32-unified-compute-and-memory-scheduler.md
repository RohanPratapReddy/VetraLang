# UNIFIED COMPUTE AND MEMORY: THE UNIFIED SCHEDULER

- **NOTE**: Part three of six. The decision layer: which work runs on which processor, what is stored where, what moves when. Decides in `__vctrl__` (the controller: every placement and orchestration decision), executes through `__pipeline__` (mechanism) and `__vetragot__` (residency execution and coordination); `__vctrl__` is trigger target bit `2` of `err.vrg`; both Ring-0, engine-private, no user API (registry Sections 4.D and the `__vetragot__` row of [`../../conventions/dunder-variables-and-special-identifiers.md`](../../conventions/dunder-variables-and-special-identifiers.md)). Extends the scheduler of [`7-threading-async-pipelines-and-scheduling.md`](7-threading-async-pipelines-and-scheduling.md) Section 8 from CPU routines to a device set. Targets: [`30-...`](30-unified-compute-and-memory-backend-targets.md); memory: [`31-...`](31-unified-compute-and-memory-model.md); packets: [`33-...`](33-unified-compute-and-memory-command-routing.md).
- **NOTE (status)**: DESIGN.

## Table of Contents

1. [Work-Item Model](#1-work-item-model)
2. [Cost Model](#2-cost-model)
3. [Worker Pools](#3-worker-pools)
4. [Placement Policy](#4-placement-policy)
5. [Load Balancing](#5-load-balancing)
6. [Profile-Guided Tuning](#6-profile-guided-tuning)
7. [Data-Locality-Aware Placement](#7-data-locality-aware-placement)
8. [Thermal and Power Budgets](#8-thermal-and-power-budgets)
9. [Fallback Rules](#9-fallback-rules)
10. [Autograd Integration](#10-autograd-integration)
11. [Determinism Modes](#11-determinism-modes)
12. [Inference Serving Integration](#12-inference-serving-integration)
13. [Decision Flow](#13-decision-flow)

---

# 1. Work-Item Model

Source flows `source -> VBF/DCVBF -> compiled units` (no syntax tree; [`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Section 0). A **task graph** is built from VBF function records and call edges at load time (static part) and extended at run time (dynamic spawns).

| Field of a work item (`WorkNode`) | Source |
| :--- | :--- |
| `work_id` u64 | issued by `__pipeline__` at submit; the handle of every future |
| `fn_hash` | VBF function record |
| `kind` | `cpu_task`, `kernel`, `graph`, `copy`, `compile`, `host_callback` |
| `class` (annotation bits) | `data_parallel`, `sequential`, `memory_bound`, `compute_bound`, `control_heavy`, `latency_critical`, `reduction`, `elementwise`, `matmul`, `attention`, `io` : written by the compiler (VBF function annotation section) from loop analysis, SIME vectorization and the tensor engine op tags |
| `shape_hint` | static trip counts or tensor shapes; symbolic when dynamic |
| `reads`, `writes` | extents with versions ([`31-...`](31-unified-compute-and-memory-model.md) Section 7) |
| `deps` | fence ids from data hazards plus explicit `await` edges |
| `lanes` | `$tc` lane `$p0`, `$p1`, `$p2` |
| `hint` | user annotation `@place(cpu|gpu|any|device=n)` (static hint, advisory unless `strict`) |
| `deadline_ns`, `cancel_token` | for QoS and cancellation |

Tensor ops enter as **tensor-engine ops** ([`../../engines/tensor-engine.md`](../../engines/tensor-engine.md)); autograd nodes enter from the gradient shadow tree material of [`../../adv-math-calc/calculus/grad/autograd-engine.md`](../../adv-math-calc/calculus/grad/autograd-engine.md) and `gradient-shadow-tree-engine.md` (read-only references), each backward node being an ordinary `kernel` item whose inputs are saved activations.

Fusion: adjacent `elementwise`/`reduction` items on the same extents are fused into one `kernel` (one launch) when targets share the lowered body; the fused item has the union of reads/writes.

# 2. Cost Model

Intent: **CPUs are fast per thread but few and sequential; accelerators are slow per thread but massively parallel.** Rule of thumb encoded below.

`t(item, D) = t_launch(D) + t_compute(item, D) + t_move(item, D) + t_queue(D)`; the placer picks `argmin_D t` subject to feasibility (capability bits, memory fit, thermal, determinism mode).

| Term | Estimate |
| :--- | :--- |
| `t_launch(D)` | `launch_overhead_ns` of the descriptor (CPU worker: about 0.2 us; GPU: 3 to 10 us; graph accelerators: 50 us or more), amortized by fusion and batching |
| `t_compute` | `flops(item) / (eff(class, D) x peak(D))`; `eff` table by class: data-parallel and matmul on tensor-core rows 0.5 to 0.9, `control_heavy` on GPU 0.01 to 0.05, `sequential` on GPU about 0.001; CPU `control_heavy` 0.6 |
| `t_move` | sum over inputs not resident on D: `bytes / link_bw + link_latency` (zero for zero-copy views on unified rows; hidden when prefetch lands before issue) plus output copy-back if the consumer is elsewhere |
| `t_queue(D)` | `inflight_work(D) / throughput(D)` from live queue depth |

Class defaults (static fast path, no arithmetic when the class is decisive):

| Class | Default placement |
| :--- | :--- |
| `control_heavy`, `sequential`, `io`, `latency_critical` small | CPU workers (many concurrent workers on CPU cores, one per task, cheap spawn) |
| `data_parallel` with `elems` above `gpu_min_elems` (descriptor-derived, default 64 K elements) | accelerator, many thread blocks / workgroups |
| `matmul`, `attention`, convolution, large reduction | accelerator tensor path (tile shapes of [`30-...`](30-unified-compute-and-memory-backend-targets.md) Section 6); CPU AMX/SME path on unified rows when the accelerator queue is saturated |
| `memory_bound` | device with the highest `mem_bw` that already holds the data |
| small tensor ops (below `launch_overhead x peak`) | CPU SIMD, fused with neighbors |

# 3. Worker Pools

| Pool | Members | Rule |
| :--- | :--- | :--- |
| CPU pool | one worker per physical core (SMT optional), NUMA-node-grouped, pinned | work-stealing deques (the `__exec_sched__` / `__exec_steal__` machinery); spawn many concurrent workers for task and control-flow heavy work; each worker owns a local deque and steals from NUMA-near victims first |
| GPU queue set | per device: `compute_queue` x N streams, `copy_queue` x 1 to 2, `compile_queue` (host side) | stream count from `max_inflight`; priority by `$tc` lane; one launch = many thread blocks, grid sized to fill `compute_units x occupancy` |
| graph accelerators | one in-order queue per device plus the compile queue | batching by graph signature |
| host service pool | N workers for compression, zeroize, verify, compile | lowest priority, never starves `$p0` |

A GPU is driven by **submitter workers** (CPU workers that only translate packets to driver calls and poll completions); it never occupies a compute worker.

# 4. Placement Policy

Order of decision (first match wins, all steps async and cacheable by `(fn_hash, shape_bucket)`):

1. **strict hint**: `@place(... strict)` is honored or fails `E9921`.
2. **feasibility filter**: capability flags, memory fit, determinism mode, sealed kernel present or compilable.
3. **class default** (Section 2 table).
4. **cost model** among remaining devices.
5. **locality bias** (Section 7).
6. **tie break**: lowest `thermal` load, then lowest device ordinal.

Output: `PlacementDecision {work_id, device, queue, lanes, prefetch: [extent...], residency: [(extent, state, device)], fused_with}`, signed by `__vctrl__` as accepted (the executor rejects unsigned decisions: `E9924`). Placement caches by key; invalidated by thermal events, device loss, memory pressure or a changed profile.

# 5. Load Balancing

| Mechanism | Rule |
| :--- | :--- |
| CPU work stealing | classic randomized stealing, NUMA-near first, steal-half, victim chosen by deque length |
| GPU queue depth | per device target depth `d_target = ceil(link_latency / avg_kernel_time) + 1`; below target the placer prefers that device, above it adds backpressure `E9911` to producers |
| CPU/GPU balance | the placer keeps a rolling throughput ratio; when the GPU queue exceeds `d_target` and a CPU worker is idle, eligible `data_parallel` items spill to the CPU SIMD path |
| multi-device | data-parallel items are split into shards by relative `peak x (1 - load)`; collectives per [`../../std/ml-dl/std-dl-distributed-compiler-deploy-library.md`](../../std/ml-dl/std-dl-distributed-compiler-deploy-library.md); peer copies preferred over host bounce when `peer_access` |
| device loss | `E9903`: in-flight items are re-placed (data survives on host replicas by the move-on-completion rule), the device is quarantined |

# 6. Profile-Guided Tuning

Counters per `(fn_hash, device, shape_bucket)`: mean/p99 latency, bytes moved, occupancy, queue wait. Sources: completion events and `$intr` sampled counters. The profile feeds (a) `eff` correction, (b) tile shape and grid autotuning inside the descriptor limits (try candidates in the background on idle capacity; the winner is stored in the profile cache keyed by `isa_level`), (c) fusion decisions. Static hints always win over a profile unless the hint says `advisory`. Profile cache is part of the VRE cache area and is invalidated by VBF `function_hash` change.

# 7. Data-Locality-Aware Placement

`move_cost(item, D)` is added for every non-resident input; ties and near-ties (within 10 percent) go to the device already holding the largest input bytes. Producers prefer the consumer's device for outputs (`residency hint: next_use`). Chains of dependent items are placed as a **chain** on one device when intermediates fit (no intermediate leaves the device; intermediates may stay un-materialized in SBUF/shared memory after fusion).

# 8. Thermal and Power Budgets

Telemetry updates `thermal_headroom` and a package power budget (watts). When `thermal_headroom < 0.15` the placer derates `peak(D)` linearly; below `0.05` it stops adding to D, drains and raises `E9923` (warning) with the queue depth reduced. Mobile rows (`aarch64_android`, `aarch64_ios`, `apple_silicon_ios`) start with a conservative budget (50 percent of peak) and prefer the unit with the best flops per watt for non-latency-critical work. A `power_cap` setting in the engine config of `__pipeline__` bounds total watts; the placer enforces it by derating.

# 9. Fallback Rules

| Condition | Action |
| :--- | :--- |
| no accelerator present | everything on CPU; kernels use the SIMD native body (AVX2/AVX-512, NEON/SVE, AMX/SME) |
| accelerator present, lowered body missing | enqueue `COMPILE`; run interim on CPU SIMD or baseline JIT; swap on completion ([`30-...`](30-unified-compute-and-memory-backend-targets.md) Section 8) |
| device OOM (`E9904`) | demote cold replicas, compress, spill; if still impossible run item on host or split into tiles (tiled execution) |
| device lost, driver error | re-place on remaining device or CPU, `E9903` event |
| capability bit missing (e.g. no bf16) | cast path or CPU; `E9902` if strict |
| determinism mode strict and the device kernel is not bit-exact | CPU reference path or the deterministic kernel variant |

# 10. Autograd Integration

| Aspect | Rule |
| :--- | :--- |
| forward | placed like any task graph; ops tagged by the tensor engine; outputs and `saved_for_backward` tensors stay resident on the device that produced them |
| tape / shadow tree residency | the tape's **metadata** (node records, GST hot records, 16 B SoA per node) lives in host `$tier2_dram` (small, branchy, CPU-friendly); the **saved activations** live where produced (device) and are tagged for eviction priority (recompute vs save, below) |
| backward scheduling | the backward graph from the gradient shadow tree is compiled (async, in the compile queue) into a task graph that mirrors forward in reverse; each backward node is placed by data locality: same device as its saved activations; independent subtrees run on different queues concurrently |
| recompute vs spill | activation checkpointing decision: when device memory pressure exceeds `high`, the placer chooses recompute (extra flops, no transfer) when `recompute_cost < spill_cost = 2 x bytes / link_bw`, else spill-compress to host |
| gradient accumulation | accumulation buffers are `device_owned` and updated in place by an `axpy` kernel with versioned writes; across micro-batches the buffer never moves; across devices an all-reduce collective item is inserted |
| optimizer on device | optimizer state (moments) is co-located with its parameter; the update kernel is fused (`weights-update-and-backpropagation-engine.md`); parameters used by a CPU consumer are mirrored `shared_readonly` after the step through an async copy |
| mixed precision | master weights in f32 on the same device as the optimizer; bf16/fp16 working copies fed to the forward kernels |
| gradient hazards | write-after-read between backward kernels and the optimizer is resolved by versions; the optimizer item depends on the final accumulation fence |

# 11. Determinism Modes

| Mode | Behavior |
| :--- | :--- |
| `fast` (default) | any legal order and any kernel variant; atomics-based reductions allowed; results may differ between runs and devices within the tolerance of the numerics contract |
| `reproducible` | fixed reduction trees (tree shape from VBF, independent of thread count), no float atomics, fixed tile shapes and grid, fixed placement for a given `(fn_hash, shape)` taken from the recorded decision log, single stream order for dependent items; bit-identical on the same device model |
| `exact` | CPU reference kernels or device kernels certified bit-identical to them; cross-device bit-identical; slowest |

Mode set per process through `__pipeline__` engine config and per call scope (`$determinism(...)` scope, **PENDING** syntax). Debug-engine time-travel debugging requires `reproducible`; the placement decision log is the replay input ([`../../engines/debug-engine.md`](../../engines/debug-engine.md)). Violations: `E9922`.

# 12. Inference Serving Integration

vllm-class serving ([`../../std/ml-dl/std-dl-vllm-library.md`](../../std/ml-dl/std-dl-vllm-library.md)): the paged KV cache block table lives as `$vmem` extents; blocks are the migration unit (Section 4 of the memory doc). The scheduler keeps hot blocks on the device that runs the sequence, cold blocks compressed in `$tier2_dram`/`$tier4_zram` ([`19-compression-llm-weights-kv-and-neural-codec.md`](19-compression-llm-weights-kv-and-neural-codec.md)), and prefetches blocks of the next decode batch. Continuous batching forms one `kernel` item per iteration (variable shape, grid sized from the batch). Prefill (compute-bound, large matmul) goes to the accelerator; tokenizer, sampling control logic, request routing run on CPU workers; disaggregated prefill-decode moves KV slabs with peer or network `COPY` items. On Apple Silicon the KV cache is one zero-copy extent.

# 13. Decision Flow

`submit_graph` (user or loader) -> `__pipeline__` assigns `work_id`s and parks nodes in the waitlist (PB-FCFE, Tarjan dependency check) -> asks `__vctrl__` `decide(batch)` -> receives signed `PlacementDecision`s plus residency commands -> emits `MAP`/`COPY`/`HINT` and `LAUNCH` packets to per-device queues ([`33-...`](33-unified-compute-and-memory-command-routing.md)) -> completion events return to `__pipeline__` -> futures resolve, versions bump, successor nodes become ready. No step blocks.

---

# Cross-Links

[`33-unified-compute-and-memory-command-routing.md`](33-unified-compute-and-memory-command-routing.md) · [`34-unified-compute-and-memory-worked-example.md`](34-unified-compute-and-memory-worked-example.md) · [`../../engines/execution-engine.md`](../../engines/execution-engine.md) · [`../../engines/weights-update-and-backpropagation-engine.md`](../../engines/weights-update-and-backpropagation-engine.md) · [`../../engines/swarm-fabric-and-dcompute-engine.md`](../../engines/swarm-fabric-and-dcompute-engine.md)
