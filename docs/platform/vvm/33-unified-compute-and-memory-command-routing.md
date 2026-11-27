# UNIFIED COMPUTE AND MEMORY: COMMAND ROUTING, QUEUES, ASYNC PROTOCOL, STATE MACHINES, SECURITY, ERRORS

- **NOTE**: Part four of six. The exact command set and packet formats passed from Ring-0 to workers, the per-device queues, completion and error propagation, the async protocol, the `__pipeline__` / `__vetragot__` interface, the `$stmac` (v2, [`../../conventions/state-machine-v2-format.md`](../../conventions/state-machine-v2-format.md)) machines, security and the error enum. Context: [`30-...`](30-unified-compute-and-memory-backend-targets.md), [`31-...`](31-unified-compute-and-memory-model.md), [`32-...`](32-unified-compute-and-memory-scheduler.md).
- **NOTE (status)**: DESIGN. Numeric opcodes and error band `E9900..E9979` are **PENDING owner confirmation** (the band lies in the `E9900`-`E9999` reserved block of [`../../conventions/error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md); no other document uses it).

## Table of Contents

1. [Layering: Who Decides, Who Executes](#1-layering-who-decides-who-executes)
2. [Queues](#2-queues)
3. [Packet Header](#3-packet-header)
4. [Command Set](#4-command-set)
5. [Completion and Error Propagation](#5-completion-and-error-propagation)
6. [State Machines](#6-state-machines)
7. [Async Protocol](#7-async-protocol)
8. [Security](#8-security)
9. [Ring-0 Interface Between `__pipeline__` and `__vetragot__`](#9-ring-0-interface-between-pipeline-and-vetragot)
10. [Error Enum](#10-error-enum)

---

# 1. Layering: Who Decides, Who Executes

| Layer | Owner | Decides | Executes |
| :--- | :--- | :--- | :--- |
| intent | ring-3 `.vtra` code, loader | what work and data exist (task graph, `@place` hints) | nothing |
| policy | `__vctrl__` | device, queue, residency, prefetch, eviction, fusion, determinism choice | nothing; it only writes **decisions** and the residency directory |
| mechanism | `__pipeline__` | ordering (PB-FCFE), dependency, rate limiting, backpressure, cancellation | builds packets from decisions, owns queues and completions |
| worker | CPU workers, submitter workers, copy/compile pools | nothing | performs a packet |
| driver | per-target API ([`30-...`](30-unified-compute-and-memory-backend-targets.md) launch API class) | | device work |

Invariant: no layer calls a lower layer synchronously across Ring-0; every edge is a queue write with a work id.

# 2. Queues

| Queue | Per | Direction | Capacity | Discipline |
| :--- | :--- | :--- | :-: | :--- |
| `q_submit` | `__pipeline__` | user/loader to ring0 | 4096 slots | MPSC, atomic slot commit |
| `q_decide` | `__vctrl__` | pipeline to vctrl | 1024 | batch (up to 64 nodes) |
| `q_cpu.<node>` | NUMA node | to CPU workers | 8192 | per-worker deques plus steal |
| `q_compute.<dev>.<n>` | device stream | to submitter worker | `max_inflight` x 4 | in-order per stream |
| `q_copy.<dev>.<n>` | device copy engine | | 256 | in-order |
| `q_compile` | host | to compile pool | 512 | priority by lane, dedupe by `(fn_hash, target, isa)` |
| `q_service` | host | compression, zeroize, verify | 1024 | low priority |
| `q_done` | `__pipeline__` | completions from all | 16384 | MPSC, never drops (spills to the waitlist) |

Backpressure: a full queue returns `E9912` to the producer's submit; the producer receives a `BACKPRESSURE` event with a suggested retry delay; the waitlist absorbs bursts of `$p1`/`$p2` (never `$p0` drop).

# 3. Packet Header

Fixed 48-byte header, little-endian, cache-line aligned packets (64 B multiples):

| Offset | Field | Type | Meaning |
| :-: | :--- | :--- | :--- |
| 0 | `magic` | u16 | `0x5643` ("VC") |
| 2 | `op` | u8 | opcode (Section 4) |
| 3 | `flags` | u8 | bit0 `has_deps`, bit1 `signal`, bit2 `low_priority`, bit3 `strict_det`, bit4 `cancelable` |
| 4 | `len` | u32 | total packet bytes |
| 8 | `work_id` | u64 | unique id (also the future handle) |
| 16 | `parent_id` | u64 | submitting work (for cancellation trees), 0 if root |
| 24 | `queue` | u16 | target queue index |
| 26 | `device` | u16 | device ordinal |
| 28 | `lane` | u8 | `$tc` lane 0..2 |
| 29 | `ndeps` | u8 | count of `u64` fence ids following the header |
| 30 | `epoch` | u16 | `__vetragot__` `got_epoch` low bits (stale-decision check) |
| 32 | `cap_token` | u64 | capability token id (Section 8) |
| 40 | `deadline_ms` | u32 | 0 = none |
| 44 | `crc32c` | u32 | over header+payload |

## 3.1 Fast-Path 64-Bit Control Word (Classifier `0x01`)

For ~1–10 CPU/GPU cycle O(1) Ring-0 <-> Ring-3 control across `n >> 10,000` serial or parallel async executions (without constructing a full 48-byte packet or taking a syscall trap when `SYNC_GATE == 0`), `__pipeline__`, `__vetragot__`, and `__vctrl__` exchange a single 64-bit word with MSB classifier `0x01` (`bits[63:56]`):
- **Bytes 6..4 (`bits[55:32]`, 3B Fast-Ctrl Header)**: `CTRL_MASK[55:53]` (`bit55=__pipeline__`, `bit54=__vetragot__`, `bit53=__vctrl__`), `RING_DIR[52:51]`, `LANE_PRIO[50:49]`, `SYNC_GATE[48]`, `EVENT_CLASS[47:45]`, `EXEC_MODE[44:43]` (`SINGLE`/`SERIAL_CHAIN`/`PARALLEL_FANOUT`/`SIMD_WAVE_BROADCAST`), `CTRL_ACTION[42:40]`, `BATCH_SCALE_LOG2[39:35]` (`n = 2^exp` for `0..30`, `31` = descriptor/all-in-flight), `EPOCH_TAG[34:32]`.
- **Bytes 3..0 (`bits[31:0]`, 4B Band/Descriptor)**: 8 x 64K signal/syscall/`SIGTERM`/IRQ bands (`0x0000_0000..0x0007_FFFF`) or a 31-bit `$tier0_cache` wave-batch descriptor index (`bit31 == 1`).

# 4. Command Set

| Op | Name | Payload | Effect |
| :-: | :--- | :--- | :--- |
| `0x01` | `SUBMIT` | `graph_id u64, nnodes u32, nodes[]` (each `WorkNode` of scheduler doc Section 1) | register a task graph; returns `work_id` per node |
| `0x02` | `LAUNCH` | `kernel_hash u64, module_id u32, grid[3] u32, block[3] u32, shared_bytes u32, nargs u16, args[]` (arg = `(extent_id u64, version u32, access u8)` or inline scalar up to 64 B) | run a kernel or CPU task; for CPU rows `grid` is task count |
| `0x03` | `COPY` | `src (extent,tile,dev) , dst (extent,tile,dev), bytes u64, kind u8 (h2d, d2h, d2d, peer, compress, decompress)` | async transfer on a copy queue; keeps source authoritative until completion |
| `0x04` | `FENCE` | `fence_id u64, wait_ids[]` | a join point; signals when all `wait_ids` complete |
| `0x05` | `EVENT` | `event_id u64, kind u8 (signal, record, mem_pressure, thermal, backpressure, device_lost)` | records timestamps, publishes telemetry |
| `0x06` | `QUERY` | `target_work_id u64, what u8 (state, result, profile, caps)` | non-blocking state read |
| `0x07` | `CANCEL` | `target_work_id u64, scope u8 (self, subtree)` | cooperative cancel (Section 7) |
| `0x08` | `MAP` | `extent_id u64, device u16, tier u8, bytes u64, pinned u8, prot u8` | establish a device plane mapping (async allocate) |
| `0x09` | `UNMAP` | `extent_id u64, device u16, zeroize u8` | release mapping; zeroize job when set |
| `0x0A` | `HINT` | `extent_id u64, hint u8 (prefetch, evict_ok, next_use, access_once, pin, unpin, cold, compress), device u16, weight u8` | residency hint, advisory, cancelable |
| `0x0B` | `COMPILE` | `fn_hash u64, target_id u16, isa_level u32, opt u8, deadline_ms u32` | async lower and finalize a VBF body, verify and seal, load into module table |
| `0x0C` | `VERIFY` | `module_id u32, sig_off u32` | async signature and structure check of a device module |
| `0x0D` | `RESIZE_POOL` | `device u16, kind u8, count u16` | grow or shrink streams/workers |
| `0x7F` | `NOP` | none | alignment and keepalive |

Completion packet (`op = 0x80 | op`): header with the same `work_id`, plus `status u16` (0 = ok, else `E99xx` low 16 bits), `t_start_ns u64`, `t_end_ns u64`, `bytes_moved u64`, `result_extent u64` (optional), `profile_counters[4] u32`.

# 5. Completion and Error Propagation

| Rule | Text |
| :--- | :--- |
| path | worker or submitter -> `q_done` -> `__pipeline__` completion handler (bottom half) -> state update -> resolve future -> release dependents |
| error | a failed item carries its error code; every transitive dependent receives `cancelled(by_error)` unless it opted for `continue_on_error`; errors never become silent success |
| device error | `E9903` triggers quarantine and re-placement of in-flight items that are idempotent (marked in the node `class`) and failure of non-idempotent ones |
| partial results | a completed item keeps its output version; failed item never bumps versions |
| fatal | `E9917`, `E9905`, `E9906` are security faults: the owning task group is stopped (capability revoked) and the event goes to the debug engine |
| ordering | completions are not ordered between queues; dependents run only on their fences |

# 6. State Machines

Written in `$stmac` v2 layout (abridged: hooks and trackers omitted where trivial; `$stvar` shared fields stated).

**Work item** (owned by `__pipeline__`):

```vetra
$stmac: "WorkItemMachine" {
    $stdef: { $state_submitted; $state_waiting; $state_decided; $state_compiling; $state_queued; $state_running; $state_done; $state_failed; $state_cancelled; }
    $stvar: { work_id: u64; err: u16; attempt: u8; cancel_requested: bool; }
    $stev: { ev_deps_ready; ev_decision(dev: u16); ev_code_ready; ev_code_missing; ev_enqueued; ev_started; ev_finished; ev_error(code: u16); ev_cancel; ev_retry; }
    $stinit: $state_submitted;
    $stend:  $state_done, $state_failed, $state_cancelled;
    $stgph: {
        $state_submitted -> $state_waiting    on ev_deps_ready else;
        $state_submitted -> $state_decided    on ev_decision;
        $state_waiting   -> $state_decided    on ev_decision;
        $state_decided   -> $state_compiling  on ev_code_missing;
        $state_decided   -> $state_queued     on ev_enqueued;
        $state_compiling -> $state_queued     on ev_code_ready;
        $state_queued    -> $state_running    on ev_started;
        $state_running   -> $state_done       on ev_finished;
        $state_running   -> $state_decided    on ev_retry if (attempt < 3);
        * -> $state_cancelled                 on ev_cancel;
        * -> $state_failed                    on ev_error(code);
    }
    $sthooks: { $on_timeout($state_running, deadline_ms) { $trigger(ev_error(9909)); } }
    $sterr: { on_invalid_event: error(9913); on_hook_panic: fallback -> $state_failed; }
}
```

**Residency of one replica** (owned by `__vetragot__`; states of memory doc Section 2):

```vetra
$stmac: "ReplicaMachine" {
    $stdef: { $state_absent; $state_host_owned; $state_device_owned; $state_shared_readonly; $state_migrating; $state_compressed; $state_evicting; }
    $stvar: { extent_id: u64; version: u32; dev: u16; src_state: $state; }
    $stev: { ev_map_done; ev_copy_start(dst: u16); ev_copy_done; ev_write(dev: u16); ev_read(dev: u16); ev_evict; ev_compress_done; ev_zeroized; ev_fault(code: u16); }
    $stinit: $state_absent;
    $stend:  $state_absent;
    $stgph: {
        $state_absent          -> $state_host_owned      on ev_map_done;
        $state_host_owned      -> $state_migrating       on ev_copy_start(dst);
        $state_device_owned    -> $state_migrating       on ev_copy_start(dst);
        $state_migrating       -> $state_shared_readonly on ev_copy_done if (read_only_target());
        $state_migrating       -> $state_device_owned    on ev_copy_done if (write_target_is_device());
        $state_migrating       -> $prev_state            on ev_fault(code);
        $state_shared_readonly -> $state_host_owned      on ev_write(dev) if (dev == host());
        $state_shared_readonly -> $state_migrating       on ev_write(dev);
        $state_host_owned      -> $state_compressed      on ev_evict;
        $state_compressed      -> $state_host_owned      on ev_compress_done;
        * -> $state_evicting                             on ev_evict;
        $state_evicting        -> $state_absent          on ev_zeroized;
    }
    $sterr: { on_invalid_event: error(9917); on_hook_panic: fallback -> $state_absent; }
}
```

**Device** (owned by `__pipeline__`): `discovering -> compiling_caps -> ready -> throttled -> draining -> lost`, events `ev_caps_ready`, `ev_thermal_high`, `ev_thermal_ok`, `ev_drain`, `ev_lost`; `lost -> ready` on `ev_reprobe_ok`; each transition emits an `EVENT`.

**Transfer** (a `COPY`): `queued -> issued -> in_flight -> verifying -> done`, with `canceled` and `failed` exits; `verifying` is the optional CRC32C check of the destination tile.

# 7. Async Protocol

| Feature | Rule |
| :--- | :--- |
| handle | every submit returns a `work_id` which is also a `$handle[T]` future in user code; `await h` yields to the routine scheduler, never blocks a worker |
| poll | `QUERY state` or `h.poll()` returns `pending|running|done|failed|cancelled` without side effects |
| await variants | `await h`, `await_all([...])`, `await_any([...])`, `$select` over handles; fence ids compose graph edges without user waits |
| timeouts | `deadline_ms` in the header; expiry raises `ev_error(E9909)` and sends a cancel to the worker; the worker stops at the next safe point (kernel boundary; GPU kernels cannot be preempted unless the `preempt` flag is set, so long kernels are chunked by the placer into slices of at most 50 ms) |
| cancellation | cooperative: `CANCEL` marks the item and its subtree; queued items are removed; running items finish their slice and drop outputs (versions not bumped); transfers are aborted and the source stays authoritative; result `E9910` |
| backpressure | `E9912` plus `BACKPRESSURE` event with `retry_after_us`; producers using `await` are suspended by the scheduler automatically |
| exactly-once | completion packets carry `work_id`; the handler is idempotent per id |
| compile async | `COMPILE` is a work item like any other; user code awaiting a kernel that is compiling gets the interim path (scheduler doc Section 9), never a stall |
| ordering guarantees | per stream in-order; across items only by fences |

# 8. Security

| Control | Rule |
| :--- | :--- |
| capabilities | a `cap_token` is a Ring-0 minted, sealed record `(task_group, device_mask, extent_range_list, op_mask, expiry, nonce)` (backend of [`10-security-sandboxing-and-capabilities.md`](10-security-sandboxing-and-capabilities.md)); every packet is validated by `__pipeline__` before enqueue: `E9914` on denial; device-mask and op-mask are least privilege (a task without `COMPILE` cannot trigger code generation) |
| sealed kernels | device code is accepted only as a `vdev` module with the sealing trailer ([`../seal`](../seal)): Ed25519 per-install signature over module hash, kernel table and target id; `VERIFY` runs async before the first `LAUNCH`; failure `E9905` (bad signature) or `E9906` (not sealed); unsigned device code is refused even for the owner unless the debug engine has granted a time-limited debug cap |
| JIT output | code generated by `COMPILE` is signed by the VRE key before it is loadable (a compile result is a module like any other) |
| kernel arguments | arguments are `(extent_id, version, access)`; pointers never come from user code; the executor translates after bounds checks (memory doc Section 8) |
| resource limits | per task group: max device memory, max inflight items, max queue slots; breach `E9911`/`E9904` |
| side channels | zeroization on reuse; per-task device contexts; no cross-task kernel co-residency by default |
| packet integrity | CRC32C in header; `epoch` check rejects decisions made against an old `__vetragot__` GOT epoch (they are re-decided, not executed) |
| hardware lock | the tables follow the `PROT_NONE` / `PKRU=0` lock of the `__vetragot__` rules; user code can never read or write queues |

# 9. Ring-0 Interface Between `__pipeline__` and `__vetragot__`

Add-only sealed entry points; engine-private (not user callable; the registry diagnostics `E0801`..`E0808` apply to any user mention).

| Direction | Entry point | Meaning |
| :--- | :--- | :--- |
| pipeline to vetragot | `decide(batch: [WorkNode]) -> [PlacementDecision]` | async; result via `q_decide` reply |
| pipeline to vetragot | `residency_query(extent_id) -> [replica]` | read directory snapshot |
| pipeline to vetragot | `report(completion)` | profile and version update (cost-model feedback) |
| pipeline to vetragot | `device_event(dev, kind)` | thermal, lost, pressure |
| vetragot to pipeline | `route(work_id, decision)` | signed decision; pipeline builds packets |
| vetragot to pipeline | `command(op, payload)` | residency `MAP`/`COPY`/`HINT`/`UNMAP` the policy wants executed |
| existing | `enqueue(slot, priority)`, `commit(slot)`, `dequeue_next()`, `depth()`, `freeze()` | unchanged |

Authority split: `__vetragot__` may never launch or touch devices; `__pipeline__` may never choose a device or change residency on its own (it may only reject a decision: `E9924`, and then asks for a re-decision). Both write to a shared append-only **decision log** (replay input for `reproducible` mode and the debug engine). Rotation of `__vetragot__` offsets is orthogonal: logical ids stay valid; packets carry `epoch`.

# 10. Error Enum

Band `E9900..E9979` (**PENDING owner confirmation**; reserve `E9980..E9999` for extension). Enum `UnifiedComputeError`, tags `ERR_UC_*`.

| Code | Tag | Meaning |
| :-: | :--- | :--- |
| `E9900` | `ERR_UC_TARGET_UNKNOWN` | unknown backend target id |
| `E9901` | `ERR_UC_TARGET_UNSUPPORTED_OS` | target and OS combination not offered |
| `E9902` | `ERR_UC_CAPABILITY_MISSING` | required capability bit absent |
| `E9903` | `ERR_UC_DEVICE_LOST` | device reset or removed |
| `E9904` | `ERR_UC_DEVICE_OOM` | device memory exhausted after demotion |
| `E9905` | `ERR_UC_KERNEL_SIGNATURE_INVALID` | device module signature failed |
| `E9906` | `ERR_UC_KERNEL_NOT_SEALED` | device module lacks sealing trailer |
| `E9907` | `ERR_UC_COMPILE_FAILED` | async lowering or finalization failed |
| `E9908` | `ERR_UC_LAUNCH_INVALID` | grid, block, shared bytes or args invalid |
| `E9909` | `ERR_UC_TIMEOUT` | deadline expired |
| `E9910` | `ERR_UC_CANCELLED` | cancelled |
| `E9911` | `ERR_UC_BACKPRESSURE` | resource limit or backpressure |
| `E9912` | `ERR_UC_QUEUE_FULL` | queue capacity reached |
| `E9913` | `ERR_UC_PACKET_MALFORMED` | bad magic, length, CRC or illegal state event |
| `E9914` | `ERR_UC_CAPABILITY_DENIED` | capability token does not permit the packet |
| `E9915` | `ERR_UC_FENCE_CYCLE` | dependency cycle |
| `E9916` | `ERR_UC_RESIDENCY_CONFLICT` | forbidden access in a residency state |
| `E9917` | `ERR_UC_COHERENCE_VIOLATION` | two writers or invalid transition |
| `E9918` | `ERR_UC_MAP_OUT_OF_BOUNDS` | access outside a mapping |
| `E9919` | `ERR_UC_COPY_FAILED` | transfer failed |
| `E9920` | `ERR_UC_VERSION_STALE` | stale extent version at launch |
| `E9921` | `ERR_UC_NO_PLACEMENT` | strict hint or no feasible device |
| `E9922` | `ERR_UC_DETERMINISM_VIOLATION` | mode cannot be honored |
| `E9923` | `ERR_UC_THERMAL_THROTTLE` | warning, derated device |
| `E9924` | `ERR_UC_DECISION_REJECTED` | executor rejected unsigned or stale decision |
| `E9925` | `ERR_UC_ZEROIZE_FAILED` | zeroization failed |
| `E9926` | `ERR_UC_FALLBACK_TAKEN` | warning, fallback path used |
| `E9927` | `ERR_UC_TAPE_EVICTED` | saved activation was dropped and recompute impossible |
| `E9928` | `ERR_UC_ABI_MISMATCH` | calling convention or ABI mismatch |

---

# Cross-Links

[`34-unified-compute-and-memory-worked-example.md`](34-unified-compute-and-memory-worked-example.md) · [`35-unified-compute-and-memory-gaps.md`](35-unified-compute-and-memory-gaps.md) · [`7-threading-async-pipelines-and-scheduling.md`](7-threading-async-pipelines-and-scheduling.md) · [`../../std/systems/std-ring0-synchronizers-library.md`](../../std/systems/std-ring0-synchronizers-library.md)
