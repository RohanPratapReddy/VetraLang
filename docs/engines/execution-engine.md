# END-TO-END EXECUTION ENGINE SPECIFICATION (RUNTIME & HARDWARE ORCHESTRATOR)

- **NOTE**: This specification defines the complete end-to-end architecture, runtime subsystems, execution models, and hardware orchestration layer of the native **Execution Engine**.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form. For Phase-0 executor/scheduler `__xxx__` controls (`__exec_*__`, `__tc_*__`, `__hw_*__`, `__stackpointer__`, `__addr_trans_table__`, `__addr_ref_table__`) and anti-dunder class rules (`$_` / `_$`), see [`dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md).
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.
- **NOTE (see also, ring-0 synchronizers)**: the primitives behind the synchronous gates of Section 17.1 (atomic `__pipeline__` slot commit, SPSC ring append, TLB/page-table commit, dependency-counter joins, steal commit for `__exec_steal__`, `__tc_rings__` rings) are specified, with progress guarantees and bounded retry rules, in [`../std/systems/std-ring0-synchronizers-library.md`](../std/systems/std-ring0-synchronizers-library.md) (`$std::systems::supervisor_sync`, dunder map in its Section 13).

---

# 0. EXECUTOR OVER VBF AND JIT CODE (ASYNC, LAZY)

**Decision (default).** The executor runs `.vtra source -> VBF/DCVBF -> compiled machine code -> execution` (pipeline: [`compilation-engine.md`](compilation-engine.md) section 0.1; tiers: [`interpreter-engine.md`](interpreter-engine.md) section 0). Module `executor` (platform/vvm/interpreter):

1. **Lazy load**: the image or in-memory function store is mapped; only the function index (hash -> offset) is read at start. A function record is decoded and verified the first time a call stub fires; callees stay as stubs. Startup cost is independent of program size.
2. **Code mapping**: machine code from `jit_baseline`, `jit_opt` or an AOT image is placed in W^X pages (write, then flip to execute, never both); a code cache keyed by function hash tracks entry points; stubs are patched atomically; superseded code is retired after all tasks pass a safepoint.
3. **Task model**: every call chain runs inside a task on the `$async` scheduler; blocking compile-on-demand, I/O and checkpoint operations are awaits. Tasks are scheduled by function hash for compile work and by readiness (poll protocol) for user code. The entry point, top-level statements and `$async` functions all use the same model; `$async` lowering is a bootstrap level nine feature.
4. **Hand-offs**: stub -> `async_pipeline` (compile job) -> `install` -> stub patched; debugger events and checkpoints travel on bounded channels.
5. **Flags** (add-only, see CLI docs): `--async-compile` [`on`], `--compile-threads` [cores minus one], `--jit-tier` [`auto`], `--eager-load` [`off`; loads and verifies the whole image at start].


## 0.1 Tier policy, code cache and compile queue

```text
 Source/VBF ──> [Loader] ──> [VBF Verifier] ──> [Interpreter]   (always the first executor)
                  class-loader      │                 ▲
                  role              │ dashed          │ dashed
                                    ▼                 ┆
                                  [JIT] ┄┄┄┄┄┄┄┄┄┄┄┄┄┘
   verifier -> JIT (dashed): verified VBF, hot-candidate hints, profile data
   JIT -> interpreter (dashed): compiled code installed into the interpreter's function dispatch table,
        entered on the next call or by on-stack replacement; a guard failure deoptimizes back to the interpreter
   everything is async: compile queue, install, deopt notifications
```

Executor wiring: `exec_tier_select(heat, first, second, jit, jit_tier)` (`vetra/platform/vvm/executor/tiers.vtra`) is the tier policy; the code cache (bytes and entries limits, least recently used eviction, W^X mapping) and the compile queue live in `vetra/platform/vvm/jit`; compile requests run async on the executor's scheduler (`--async-compile`, `--compile-threads`). Machine code is allocated in private anonymous mappings (read-write while written, then read-execute, never both). When the unified-compute controller (vctrl) places a function on an accelerator, the request names the back end (`platform/vdk/backends`).

# 1. EXECUTION ENGINE ARCHITECTURAL OVERVIEW

## 1.1 Engine Core Responsibilities & Hardware Interfacing
The **Execution Engine** is the native runtime system and hardware orchestration layer that manages the execution of compiled native code. Its responsibilities include:
1. **Binary Loading & Relocation**: Mapping executable sections (`.text`, `.rodata`, `.data`, `.bss`) into physical/virtual memory and linking symbols across compilation units.
2. **Hardware Resource Binding**: Pinning execution handles and worker threads to physical CPU cores, NUMA nodes, GPU contexts, and storage channels.
3. **Execution Model Dispatch**: Driving the 4 native concurrency engines (`SISE`, `SIME`, `MISE`, `MIME`).
4. **Traffic Controller Scheduling**: Real-time packet routing, priority queuing, and backpressure enforcement.
5. **Memory & Cache Hierarchy Orchestration**: Managing two-stage page tables (`$page`, `$vpage`), Cache Allocation Technology (CAT), hardware cache lines (`$clflush`, `$clwb`, `$stream_store`), garbage collection (`$gc`), contiguous **`__stackpointer__`** dead-variable flushing & compaction (`$dfrag`), and lock-free **`__addr_trans_table__`** / **`__addr_ref_table__`** relocation across all CPU/GPU/VRAM/DRAM/ZRAM/NVMe tiers to prevent fragmentation, illegal accesses, and OOM.
6. **Asynchronous Pipeline & State Machine Drivers**: Driving continuous streaming pipelines (`$pl` / `$pipeline`, including executable graphs compiled by [flowchart-parser-engine.md](flowchart-parser-engine.md) & [std-flowchart-library.md](../std/core/std-flowchart-library.md)) and synchronous/event-driven state machines (`$stmac`).
7. **Foreign Polyglot Bridge**: Coordinating JIT-compiled translational bridges (`$translate: true`), Python GIL states, and zero-copy DLPack tensor memory sharing.
8. **Fault & Interrupt Trapping**: Handling hardware IRQs, software traps (`intr`), and structured exception unwinding via [`$std::interrupts`](../std/systems/std-interrupts-library.md) (`InterruptFrame`, `IdtBuilder`/`IvtBuilder`, `SoftIrqDispatcher`, `IsrErrorBridge`).
9. **Weights Update & Backpropagation Runtime (`../adv-math-calc/calculus/grad/autograd-engine.md`)**: Driving Phase-0 `__autograd_*__` pre-initialized `$preg` slots, selective `$vmem` activation checkpointing & `page_migrate`, async `DNI` critic updates (`UpdateUnlocked`), dual-pass `ForwardForward` training, `GradScaler` overflow checks (`E6006`), and atomic `@param.chg` commits inside `$ppl`.
10. **High-Speed Network Execution Engine (`network-engine.md`)**: Driving Phase-0 `__nete_*__` `io_uring` SQPOLL / DPDK PMD zero-copy rings, $O(1)$ `HierarchicalTimingWheel` timers & `SwissConnPool` SIMD probes, $O(N/W)$ `SimdHttpFrameScanner`, compact `24 B/node` `FlatDomNodeArena`, `10-bit/URL` `CuckooUrlFilter`, and zero-copy `Scapy`/SSH2 channels for `$std::net`, `$std::ssl`, `$std::http`, `$std::browser`, and `$std::net::automation`.
11. **High-Speed Database Storage, Query & Transaction Engine (`database-engine.md`)**: Driving Phase-0 `__dbe_*__` HugePage `S3FifoBufferPool` ($O(1)$ eviction), $O(\log_B N)$ `SimdBPlusPageIndex`, $O(k)$ `AdaptiveRadixTree`, `LsmRibbonStore`, pipelined `ZeroCopyWireFramer` ($O(1 \cdot \text{RTT} + N/B)$), fused 1024-row `JitVectorizedExecutor`, `u64` `BitsetUnitOfWork` + $O(V+E)$ Kahn DML sort, wait-free `EpochMvccStore`, and `CsrGraphEngine` across `$std::db`, `$std::sqlalchemy`, `$std::orm`, `$std::nosql`, and `$std::$file:binaryfmt`.

## 1.2 Bootstrapping & Binary Loading Lifecycle
When an executable artifact (ELF, PE/COFF, Mach-O, or in-memory JIT execution block) is launched, the engine bootstrap proceeds as follows:
- **Phase 1: Memory Layout Initialization**: Allocates virtual address space, sets memory permissions (`RX` for code, `R` for constants, `RW` for mutable data, and guard pages for stack boundaries).
- **Phase 2: Hardware Introspection & Discovery**: Queries CPUID / ARM MIDR, enumerates topology cores, L1/L2/L3 cache sizes, NUMA memory nodes, and GPU compute capabilities.
- **Phase 3: Relocation & Trampoline Binding**: Resolves static and dynamic symbol tables, patches direct jump targets, and links imported foreign libraries.
- **Phase 4: Runtime Subsystem Ignition**: Spawns the Traffic Controller daemon, initializes the Garbage Collector safe-point tracker, and triggers the `$main` entry block.

```mermaid
graph TD
    A[Native Binary / JIT Block] --> B[Section Loader & Relocator]
    B --> C[Memory Protection RX/RW/R]
    C --> D[Hardware Topology Discovery]
    D --> E[Execution Model Scheduler]
    E --> F[SISE Engine]
    E --> G[SIME Engine]
    E --> H[MISE Engine]
    E --> I[MIME Engine]
    F & G & H & I --> J[Traffic Controller & Memory Bus]
    J --> K[Hardware Execution: CPU / GPU / Storage]
```

---

# 2. HARDWARE TOPOLOGY BINDING & RESOURCE ORCHESTRATION ($pu, $mem, $store)

## 2.1 Processing Unit Binding ($pu) & Combined Heterogeneous Co-Execution
- Unlike traditional languages/runtimes that silo execution strictly onto CPU-only (`RAM`) or GPU-only (`VRAM`), the Vetra execution engine binds runtime tasks either individually OR **simultaneously across combined heterogeneous processing units** (`CPU cores + GPU SMs + NPU/MPU/TPU tiles`):
  - **CPU Pinning**: Worker handles bind to dedicated physical core affinity masks to eliminate context-switching overhead and OS thread migration latency.
  - **GPU Compute Contexts**: Sets up hardware command queues and memory streams across physical GPUs.
  - **MPU / NPU / TPU Accelerator Contexts**: Binds neural/matrix processing units (`$type: "mpu"` / `"npu"`) alongside CPU and GPU on the same `$vmem` fabric.
  - **Combined Heterogeneous Mesh (`$type: "hetero_mesh"`)**: Co-schedules a single heavy DL training/inference graph or high-traffic parallel job across `CPU + GPU + MPU` at the exact same time (`AllSiliconMesh`) with **zero host-device copy barriers**.
  - **vCPU / vGPU Multi-Tenant Isolation**: Enforces hardware time-slice allocations and compute quotas.

```vetra
$pu: ($name <- "runtime_host_binding"){
    $type: "cpu";
    $cores: 16;
    $threads: 32;
    $handles: ["h_ingest", "h_filter", "h_matrix", "h_egress"];
    $affinity: strict;               # binds each handle to a fixed core
}

$pu: ($name <- "runtime_accel_binding"){
    $type: "gpu";
    $cores: 4096;
    $threads: 8192;
    $handles: ["h_cuda_0", "h_cuda_1"];
    $affinity: dynamic;
}

$pu: ($name <- "combined_hetero_mesh"){
    $type: "hetero_mesh";            # Mixed simultaneous CPU + GPU + NPU/MPU execution
    $units: ["cpu", "gpu", "mpu", "npu"];
    $cross_fetch: barrier_free;      # GPU/MPU read CPU DDR5 & CPU reads GPU HBM3 directly over $vmem
    $affinity: adaptive_coexec;
}
```

## 2.2 Multi-Tiered Memory Manager ($mem)
- Manages memory allocations across the **six canonical `$vmem` tiers** (alias spellings such as `$tier1_hbm`, `$tier1_sram`, `$tier3_nvme`, `$tier3_gpuram` resolve to one of these per the alias table in [`containers-and-constants.md`](../conventions/containers-and-constants.md)):

| Tier | Canonical name | Typical media | Order-of-magnitude bandwidth / latency | Allocation owner |
| :--- | :--- | :--- | :--- | :--- |
| 0 | `$tier0_cache` | on-die L1/L2/L3 SRAM, GPU shared memory / L2, MPU scratchpads | `1`-`40 ns`, `> 1 TB/s` per core cluster | pinned by `$cache_topology` / `$l1_shared`; never demand-allocated by user code |
| 1 | `$tier1_vram` | HBM3 / GDDR6 GPU video memory (and the secure region used by `$tier1_secure_sram`) | `~2.4 TB/s` (HBM3), `~300 ns` from GPU SM | GPU allocator arena per stream |
| 2 | `$tier2_dram` | DDR5 system DRAM (default allocator tier) | `~100 GB/s`, `~80 ns` | default allocator, `PageLockedBuffer` |
| 3 | `$tier3_cxl` | CXL.mem expansion / pooled coherent fabric memory | `~64 GB/s` per x16 link, `~250 ns` | CXL pool manager (`E8316` on allocated-space violation) |
| 4 | `$tier4_zram` | compressed DRAM pages (LZ4/Zstd); storage-converted ZRAM | `~10 GB/s` effective, `~2 us` | `$p2` background compactor |
| 5 | `$tier5_storage` | NVMe / enterprise SSD via `O_DIRECT` + `io_uring` (also `$store` objects) | `~7 GB/s` (PCIe 4 x4), `~80 us` | `$store` runtime, mapped files |

- **NUMA Awareness**: allocations land on the NUMA node local to the executing CPU core (`$policy: numa_local`); `numa_interleave` stripes pages round-robin across nodes in 4 KiB (or hugepage) units; `numa_bind(<node>)` fails with `ERR_EXEC_NUMA_NODE_ABSENT` if the node does not exist.
- **Tier selection is a hint, not an address**: user code never names a physical tier address; `$mem` returns a logical `$vmem` handle and the engine may later relocate it (Section 5.5, `__addr_trans_table__`).
- **Execution class**: `$mem` declaration and `page_migrate` issue are `ASYNC` (return `$handle[uint64]` = pages moved, completed via `$intr`); only the final translation-table commit of a relocation is a `SYNC-GATE` (TLB/page-table commit).

```vetra
$mem: ($name <- "hybrid_system_mem"){
    $main: "64 GB DDR5";             # $tier2_dram
    $vram: "32 GB HBM3";             # $tier1_vram
    $cxl: "256 GB CXL";              # $tier3_cxl
    $numa_nodes: 2;
    $policy: numa_interleave;
}
```

## 2.3 Storage Hierarchy Runtime ($store)
- Interfaces with NVMe direct kernel-bypass I/O (SPDK / io_uring), enterprise solid-state arrays, and distributed object stores:

```vetra
$store: ($name <- "high_throughput_store"){
    $type: "nvme";
    $size: "8 TB";
    $direct_io: true;                # bypass OS page cache for deterministic read/write
    $iops: 1600000;
}
```

## 2.4 Tiered Page Migration Operations (page_migrate)
- The memory engine monitors access heat maps and migrates memory pages dynamically:

```vetra
# Promote hot pages from system DRAM to GPU VRAM
page_migrate(from: $mem.$main, to: $mem.$vram, pages: 8192);

# Evict cold inactive pages from DRAM to high-speed NVMe tier
page_migrate(from: $mem.$main, to: $store.$high_throughput_store, pages: 32768);
```

## 2.5 Unified Virtual Memory Runtime Integration ($vmem) & Barrier-Free Cross-Fetch
- **Universal Address Space**: All tiers managed by `$mem` and `$store` (`$tier0_cache`, `$tier1_vram` GPU RAM, `$tier2_dram` CPU Host RAM, `$tier3_cxl`, `$tier4_zram`, `$tier5_storage`) are mapped directly into the cohesive 64-bit / 128-bit / 256-bit `$vmem` virtual address space.
- **Barrier-Free Cross-Reference & Cross-Fetch (`CPU RAM <-> GPU VRAM <-> MPU SRAM`)**: Whereas legacy toolchains block GPU kernels from touching CPU RAM or CPU cores from touching GPU VRAM without explicit `cudaMemcpy` bounce barriers, `$vmem` lets **GPU SMs/MPUs directly cross-fetch CPU DDR5/CXL memory** and **CPU AVX-512/AMX cores directly cross-fetch GPU HBM3 VRAM** via CXL 3.0, NVLink-C2C, PCIe P2P DMA, and hardware UVM/HMM using the exact same invariant `$vmem` pointer.
- **Simultaneous Mixed Co-Execution (`CPU + GPU + Other MPUs`)**: CPU threads, GPU warp vector lanes (`SIME`), MPU/NPU matrix tiles, voting consensus arbiters (`MISE`), and multi-handle scatter-gather channels (`MIME`) execute concurrently over shared `$vmem` handles with zero manual marshalling.
- **Zero Physical Address Exposure & `__vetragot__` Sealing**: All CPU, GPU, MPU, and DMA pointers reference ONLY logical `$vmem` array indices; direct/indirect resolution of raw physical RAM/VRAM/Cache/Storage addresses (`E8307`) or probing Ring-0/MPK-sealed [`__vetragot__`](../conventions/dunder-variables-and-special-identifiers.md) (`E8306`) is hardware-blocked.
- **Collision & Mismatch Elimination**: Zero address overlaps between CPU host virtual memory, GPU device addresses, MPU scratchpads, and PCIe DMA buffers (`__vetragot__` + `__addr_trans_table__` + `__addr_ref_table__`).
- **Zero-Leak Invariant**: The execution engine works with the compile-time borrow-checker (`$borrow_checker`) and precise generational compaction (`$dfrag` + `__stackpointer__`) to ensure all blocks in `$vmem` are reclaimed with zero segmentation faults.

---

# 3. THE 4 EXECUTION ENGINES (SISE, SIME, MISE, MIME)

The runtime houses 4 distinct concurrency execution engines:

## 3.1 SISE Runtime (Single Instruction Single Execution)
- **Execution Profile**: Strictly deterministic serial execution pinned to an isolated physical core.
- **Operating Model**: Disables OS scheduler interrupts, preemption, and thread migrations. Used for hard real-time controllers, critical avionics loops, and cycle-accurate telemetry samplers.

```vetra
$bulk: ($name <- "sise_realtime_loop"; $model <- SISE){
    $pu: {$type: "cpu"; $cores: 1; $threads: 1;};

    $stage: 1 <- $routine:"deterministic_tick"(sample){
        # Zero scheduling jitter; execution latency is cycle-exact
        output = process_sensor_sample(sample);
        $ret output;
    };
}
```

## 3.2 SIME Runtime (Single Instruction Multiple Execution)
- **Execution Profile**: Synchronous data-parallel execution across vector lanes and GPU warps.
- **Hardware Mapping**:
  - On x86-64: Executes across AVX2 (256-bit) and AVX-512 (512-bit) vector units.
  - On ARM64: Executes across NEON (128-bit) and SVE2 (Scalable Vector Extension) predication lanes.
  - On GPU: Dispatches 32-thread warps (NVIDIA) or 64-thread wavefronts (AMD).
- **Divergence Handling**: Conditional branches form active lane predication masks; inactive lanes are masked out without thread serialization.

```vetra
$bulk: ($name <- "sime_vector_engine"; $model <- SIME){
    $pu: {$type: "gpu"; $cores: 2048; $threads: 4096;};

    $kernel: $fn:"vector_normalize"(Arr[float32:4096] data, float32 max_val){
        # 4096 elements evaluated concurrently across hardware vector units
        if (data > max_val){
            data = max_val;          # active only for lanes satisfying condition
        }
        $ret data;
    }
}
```

## 3.3 MISE Runtime (Multiple Instruction Single Execution)
- **Execution Profile**: High-reliability fault-tolerant execution running multiple divergent instruction streams concurrently on a single critical data item.
- **Lockstep Voting Engine**: A hardware/runtime voting arbiter gathers outputs from 3 independent instruction streams (primary, redundant, analytic) and performs majority consensus voting.
- **Fault Trapping**: If the voting outputs diverge beyond a defined tolerance, the engine immediately dispatches a critical fault interrupt: `intr(0xFA)`.

```vetra
$bulk: ($name <- "mise_flight_actuator"; $model <- MISE){
    $pu: {$type: "cpu"; $cores: 3; $threads: 3;};
    $target: &actuator_flight_surface;

    # Triple-modular redundancy execution
    $stream: 1 <- $fn:"primary_calc"(sensor_input){ $ret sensor_input * 1.05; };
    $stream: 2 <- $fn:"backup_calc"(sensor_input){ $ret sensor_input + (sensor_input * 0.05); };
    $stream: 3 <- $fn:"analytic_calc"(sensor_input){ $ret sensor_input * k_gain; };

    # Lockstep majority voting arbiter
    $vote: (mode: majority_exact, tolerance: 0.001){
        if ($consensus){
            $target <- $consensus_value;
        } else {
            intr(0xFA);              # voting fault interrupt
            hlt;
        }
    }
}
```

## 3.4 MIME Runtime (Multiple Instruction Multiple Execution — Combined CPU + GPU + MPU Mesh)
- **Execution Profile**: Massively distributed, heterogeneous computing distributing multiple distinct instruction streams simultaneously across **CPU cores, GPU SMs, NPU/MPU matrix tiles**, thread pools, NUMA memory nodes, and NVMe channels over barrier-free `$vmem` cross-fetch.
- **Scatter-Gather Coordination**: Partitioning workloads across mixed processor handles via `scatter()` and consolidating outputs via `gather()` without host-device `cudaMemcpy` stalls.

```vetra
$bulk: ($name <- "mime_hetero_combined_grid"; $model <- MIME){
    $pu: {
        $type: "hetero_mesh";        # Combines CPU + GPU + MPU/NPU on the same live workload
        $units: ["cpu", "gpu", "mpu"];
        $handles: ["h_cpu_ingest", "h_gpu_matmul", "h_mpu_quant", "h_egress"];
    };

    $handle: "h_cpu_ingest" <- $async $fn:"ingest_and_sparse_embed"(){
        # Writes directly into shared $vmem; GPU & MPU cross-fetch immediately with zero copy barrier
        dma_copy(from: stream_src, to: &shared_vmem_buf, size: 67108864);
        ack "h_cpu_ingest";
    };

    $handle: "h_gpu_matmul" <- $async $fn:"gpu_attention_worker"(){
        # GPU directly reads shared_vmem_buf (CPU DDR5/CXL) & writes GPU VRAM slice concurrently
        processed_attn = shared_vmem_buf |> gpu_flash_attention;
        ack "h_gpu_matmul";
    };

    $handle: "h_mpu_quant" <- $async $fn:"mpu_ffn_tile_worker"(){
        # MPU/NPU co-executes in parallel on unified $vmem handles alongside CPU & GPU
        processed_mlp = shared_vmem_buf |> mpu_quantized_ffn;
        ack "h_mpu_quant";
    };

    $handle: "h_egress" <- $async $fn:"egress_worker"(){
        storage_pool.write(processed_attn, processed_mlp);
        ack "h_egress";
    };
}
```

## 3.5 Execution-Model Contracts & Selection Guide

| Property | `SISE` | `SIME` | `MISE` | `MIME` |
| :--- | :--- | :--- | :--- | :--- |
| Parallelism | none (1 core) | data-parallel lanes (`<= 64` on CPU, `32`/`64` per warp/wavefront) | `3` redundant streams (`DMR` with `2`) | `N` heterogeneous handles |
| Determinism | cycle-exact on an isolated core | bitwise-deterministic reductions only with `$deterministic` (fixed lane-tree order) | deterministic vote | handle completion order is not deterministic; results are |
| Latency / jitter target | `< 1 us` jitter on isolated core (needs `isolcpus`/`nohz_full`-class host support) | throughput-oriented | `< 10 us` rollback on ALU/FPU upset (Section 5.10) | throughput + `$tc` fairness |
| Failure mode | missed deadline -> `intr(0x01)` trace + `E8201`-range trap record | lane predication fault -> scalar replay of the faulting lane | divergence -> `intr(0xFA)`, `ERR_EXEC_MISE_DIVERGENCE`, last-good output held | handle failure isolated to its `$handle`; siblings continue |
| Execution class of dispatch | `ASYNC` (spawn) / local loop | `ASYNC` kernel launch | `ASYNC` launch; `$vote` arbiter is a local compare | `ASYNC` |
| Typical host | avionics/robotics control loop | numeric kernels, regex wavefronts ([`regex-parser-engine.md`](regex-parser-engine.md)) | actuators, safety interlocks | serving, training, ETL |

- **Divergence rule (`SIME`)**: a branch inside a `$kernel` becomes a predication mask; both sides execute with inactive lanes masked. If the active-lane fraction drops below `1/8` for more than `64` consecutive iterations the engine recompiles the region as a `MIME` scalar loop on the same handles (`W_SIME_DIVERGENT`).
- **Vote rule (`MISE`)**: `mode: majority_exact` compares bit patterns (use for integers and enums); `tolerance: t` compares floating point with `|a-b| <= t` (absolute for `|x| < 1`, else relative). Two-of-three agreement outvotes the third and logs the outlier; no agreement raises the trap. A worked arbiter is in Section 19.2.
- **Memory-model scope**: a `MIME` job spanning devices must publish data with `$fence(MemoryOrder::Release, MemScope::System)` (or the `ack`/`$dma_commit()` that implies it) before another device reads it; hardware CXL.cache coherent regions are exempt (Section 17.4).

---

# 4. TRAFFIC CONTROLLER RUNTIME ENGINE ($tc / $traffic_controller)

The **Traffic Controller** runtime monitors system resources, load balances packet queues, enforces backpressure, and arbitrates bus conflicts across concurrent pipelines.

## 4.1 Declarative Controller Definition & Resource Arbitration
The controller acts as an autonomic arbiter regulating pipeline ingestion and multi-core resource allocation:

```vetra
$traffic_controller: ($name <- "tc_core"){
    $priority_queues: {
        $p0: (weight: 60, preemptive: true);   # Critical / Low-Latency queue
        $p1: (weight: 30, preemptive: false);  # Standard operational throughput
        $p2: (weight: 10, preemptive: false);  # Bulk / Background telemetry
    };

    $backpressure: {
        $high_watermark: 0.85;                # 85% queue capacity engages throttle
        $low_watermark: 0.40;                 # 40% queue capacity releases throttle
        $action: throttle;                    # Options: throttle, pause, drop, reroute
    };

    $telemetry: true;
}
```

## 4.2 Runtime Ingress Priority Scheduling
- Ingress queues are evaluated by priority:
  - `$p0`: Preempts all lower priority queues immediately.
  - `$p1`: Serviced via weighted fair queuing (WFQ).
  - `$p2`: Serviced during compute slack cycles.

```vetra
# Routing incoming workloads by priority
tc_core.route(critical_heartbeat, priority <- $p0);
tc_core.route(standard_payload,   priority <- $p1);
tc_core.route(bulk_analytics,     priority <- $p2);
```

## 4.3 Congestion Control & Backpressure Watermarking
- The engine dynamically inspects queue fill levels:
  - When queue capacity exceeds `$high_watermark` (e.g. 85%), the engine engages `$action`: `throttle`, `pause`, `drop`, or `reroute`.
  - When queue capacity falls below `$low_watermark` (e.g. 40%), backpressure is disengaged and nominal flow resumes.

## 4.4 Bus & DMA Channel Conflict Resolution
- Arbitrates concurrent PCIe, CXL, and direct DMA access requests:
  - If multiple pipelines request simultaneous transfer to GPU VRAM, `$tc` guarantees round-robin channel allocation without starvation.

## 4.5 Real-Time Telemetry & Metric Sampling
- Telemetry daemon samples performance & backend saturation metrics asynchronously:

```vetra
stats = tc_core.$telemetry;
current_throughput = stats.throughput;
dropped_packets = stats.drop_rate;
memory_saturation = stats.memory_saturation;
```

| `$telemetry` field | Type | Meaning | Sampling |
| :--- | :--- | :--- | :--- |
| `throughput` | `f64` (items/s) | completions per second, EWMA `alpha = 0.2` | every `$intr_cycle` tick (default `10 ms`) |
| `drop_rate` | `f64` (0..1) | dropped / admitted over the last window | same |
| `memory_saturation` | `f64` (0..1) | worst tier fill: `max(bytes_used / bytes_budget)` over the six tiers | same |
| `queue_fill` | `[f32; 3]` | `$p0`, `$p1`, `$p2` occupancy | same |
| `steal_count` | `u64` | successful steals since start | monotonic counter |
| `os_pressure` | `u8` (0..255) | host load/PSI proxy driving `$traffic_controller` OS-fairness giveaway | `1 s` |

Reading `stats` is a pure-local snapshot of per-worker counters (no lock); it may lag by one tick.

## 4.6 Simultaneous Combined (`CPU + GPU + MPU`) Co-Execution, Elastic Routing & Anti-`cpufull`/`gpufull`/`OOM`
- Whereas legacy languages force programs into either CPU-only/RAM-only or GPU-only/VRAM-only silos separated by copy barriers, Vetra's **`$tc`** + [`__stackpointer__`](../conventions/dunder-variables-and-special-identifiers.md) + **`__addr_trans_table__`** + **`__addr_ref_table__`** ([`memory-safety.md`](memory-safety.md)) treat **every available CPU core, GPU SM, and MPU/NPU accelerator** as one unified co-executing silicon mesh over invariant logical **`$vmem`**, combining **proactive simultaneous co-execution** with **reactive saturation failover**:
  1. **Proactive Mixed CPU + GPU + MPU Co-Execution (Heavy-Duty Throughput)**: Even at nominal utilization (`< 0.85`), `$tc` splits a single heavy job, DL training/inference step, or parallel `$pl` across all present silicon simultaneously—e.g., running GPU TensorCores on dense attention/GEMMs, NPU/MPU tiles on quantized FFN/convolution blocks, and CPU AVX-512/AMX cores on sparse embeddings, sampling, optimizer `@param.chg` writes, and pre/post-processing **in parallel without `cudaMemcpy` or pointer-translation barriers** (`GPU -> CPU DDR5`, `CPU -> GPU HBM3`, `MPU -> DRAM/VRAM` via direct `$vmem` cross-fetch).
  2. **Heavy-Parameter DL Model Training & Inference Failover**: Multi-billion/trillion-parameter weights (`$param`), optimizer states (`$preg`), activation checkpoints (`$pbuf`), and long-context KV caches stream continuously across `GPU HBM3 ($tier1_vram) <-> Host DDR5 ($tier2_dram) <-> ZRAM ($tier4_zram) <-> NVMe Storage ($tier5_storage)`. When **`gpufull`** hits (`>= $high_watermark: 0.85`), `$tc` + `__stackpointer__` flush dead activations, compact surviving tensors, spill cold layers/KV pages downward, and rebalance overflow MoE experts, attention heads, or optimizer updates onto CPU/MPU lanes.
  3. **High-Traffic Concurrent & Parallel Workloads**: Under heavy `$routine` / `$worker_pool` / `$par_for` request storms, when **`cpufull`** hits (`>= 0.85` CPU cores/cache/DRAM), `$tc` + `__stackpointer__` compact live containers, stream dormant worker states/queues to `$tier4_zram` / `$tier5_storage`, burst parallelizable batches onto free GPU `SIME` warps and MPU engines, and apply `$tc` queue pacing—**never dropping or aborting live tasks**.
  4. **Atomic Coherence & Hysteresis Recovery**: Every relocation and cross-device fetch commits atomically into `__addr_trans_table__` (`compute_node`, `coherence_domain`, `phys_tier`, `phys_ptr`, `epoch_gen`) and `__addr_ref_table__` (lock-step reference backpatch). Once pressure drops below `$low_watermark` (`0.40`), `$tc` schedules non-blocking DMA prefetch (`$p1`/`$p2`) back to fast `$tier1_vram` / `$tier0_cache`.

---

# 5. MEMORY MANAGEMENT, PAGING & CACHE CONTROLLERS

## 5.1 Hardware Cache Hierarchy Management ($l1, $l2, $l3_llc, $l1_shared)
- Configures hardware snooping coherence protocols (`MESI`, `MOESI`) across cores.
- GPU scratchpads (`$l1_shared`) are partitioned at runtime between L1 data cache and software-managed shared memory.

## 5.2 Cache Allocation Technology (CAT) Way-Mask Enforcement
- For virtualized tenants (`vcpu` / `vgpu`), the execution engine programmatically configures Intel RDT / AMD QoS MSRs to allocate dedicated L3 cache ways, eliminating noisy neighbor interference:

```vetra
$cache_topology: ($name <- "tenant_qos"; $target <- "vcpu"){
    $cat: {
        $llc_ways: 16;
        $mask: 0x00FF;               # lower 8 ways allocated exclusively to this tenant
        $priority: high;
    };
}
```

## 5.3 Deterministic Cache Invalidation, Flush & Non-Temporal Stores
- `$clflush(&ptr)`: Flushes the target cache line across all CPU/GPU levels back to main memory and invalidates the line.
- `$clwb(&ptr)`: Writes back dirty cache lines to memory while retaining the line clean in cache.
- `$stream_store(&dst, data)`: Writes 256-bit / 512-bit vector chunks directly to RAM via Write-Combining (WC) buffers, completely bypassing L1 and L2 caches.
- Memory fences: `lfence`, `sfence`, `mfence` (on x86) and `dmb ishld`, `dmb ishst`, `dmb ish` (on ARM) serialize memory operations and flush write buffers.

```vetra
# Deterministic cache line management
$clwb(&sensor_telemetry_buffer);     # write back dirty line to memory
sfence;                              # ensure store buffer drains

$stream_store(&frame_buffer[0], zmm_pixel_vector); # bypass cache to memory
```

## 5.4 Two-Stage Virtual Memory & Hugepage Management ($page, $vpage)
- Dynamically allocates 2 MB and 1 GB hugepages to maximize Translation Lookaside Buffer (TLB) hit rates and eliminate page-table walk overhead during massive matrix operations:

```vetra
$page: ($name <- "matrix_hugepage"; $size <- 2MB){
    $vpage: 0x7FFF0000;
    $perms: RW;
}
```

## 5.5 Garbage Collection ($gc) Safe-Points, `__stackpointer__` Compaction ($dfrag) & Address Tables
- **Safe-Point Polling**: The compiler inserts zero-cost safe-point checks at loop headers. During a `$gc` sweep or anti-OOM threshold trigger, worker handles pause at safe-points (via Epoch-Based Reclamation) while unused variables and finished containers are flushed.
- **Contiguous `__stackpointer__` Compaction (`$dfrag`)**: Flushes completed variables from CPU/GPU cache, DDR5 RAM, GPU HBM3 VRAM, CXL, storage-converted ZRAM, and NVMe arenas, slides persisting/live objects and containers into those freed contiguous slots, resets `__stackpointer__` to the compacted boundary, and reclaims full hugepages to prevent OOM.
- **Lockstep `__addr_trans_table__` & `__addr_ref_table__` Update**: Every relocated object updates `old_vaddr -> new_vaddr` inside `__addr_trans_table__` (`CLWB` + TLB shootdown IPI when crossing page boundaries) and atomically backpatches all active borrows/handles listed in `__addr_ref_table__`, while incrementing epoch generations (`epoch_gen += 1`) and clearing `valid_bit` on flushed slots so no stale pointer can read or corrupt newly moved occupants.

```vetra
$gc: sweep_roots;                    # triggers safe-point garbage collection
$dfrag: persistent_heap_arena;       # compacts surviving objects via __stackpointer__ + updates trans/ref tables
```

## 5.6 Physical Address Isolation & Periodic `__vetragot__` Offset Re-Randomization
- **Sealed Hardware Boundary**: The Execution Engine configures MMU/IOMMU, Intel MPK (`PKRU=0` to user domains), and ARM MPAM so application code can only address logical `$vmem` coordinates and never physically touch Host DDR5 RAM, GPU VRAM, CPU/GPU caches, CXL, or NVMe Storage addresses (`ForbiddenPhysicalAddressError` `E8307`) or sealed [`__vetragot__`](../conventions/dunder-variables-and-special-identifiers.md) (`ForbiddenVetraGotAccessError` `E8306`).
- **Periodic Offset Rotation Timer**: Alongside background compaction and `page_migrate`, the runtime triggers hardware CSPRNG offset rotation in `__vetragot__` every `$rekey_interval_ms` (plus jitter), atomically syncing `__addr_trans_table__` & `__addr_ref_table__` and trapping any pre-rotation leaked offsets (`GotEpochExpiredError` `E8308`) without interrupting `CPU + GPU + MPU` combined workloads.

## 5.7 Vectorized Canonical `Origin ± Delta` Materialization & CoW Mutation Pipeline
- Across CPU (`AVX-512` / `AMX`), GPU (`TensorCores` / warps), and MPU/NPU DMA engines, identical values across distinct `$vmem` containers, tasks, and types map in `__vetragot__` to a **single physical canonical `Origin`** (`$tier0_cache` / `$tier1_vram` / `$tier2_dram` / `$tier3_cxl` / `$tier4_zram` / `$tier5_storage`), while similar values attach only a compact signed/sparse `±delta`.
- **Fused Register Materialization & Zero-Alias Writes**: Hardware load units fuse `origin + (±delta)` directly into vector registers (`ZMM` / GPU warp registers / MPU tiles) at memory bandwidth speed, while store instructions consult `__vetragot__` (`Re-Delta`, `CoW Re-Anchor`, `Convergent Re-Link`, or `Standalone Promotion`) so mutating one container/variable updates `__vetragot__` and `±delta`/CoW slabs cleanly without corrupting sibling logical `$vmem` locations.

## 5.8 Asynchronous Wait-Free `$vmem` / Ring-0 `__vetragot__` Fast-Path, Stability & Catastrophic Failover
- **Zero-Syscall Hardware Fast-Path & Wait-Free Background Overlap**: Hot reads/writes resolve via L1 TLB + `PKRU` + L1 shadow `got_epoch` checks in `< 1 ns` with **zero `SYSCALL` overhead or STW pauses**; async Ring-0 `__vetragot__` shadow offset rotation (1-cycle `LOCK CMPXCHG16B` EBR flip), background `__stackpointer__` compaction, `Origin ± delta` scans, and `pre_staged_cow_pool` refills stream over wait-free `$chan_ring` & `io_uring` `SQPOLL` DMA engines bounded at `$bg_bw_cap_pct <= 15%` with `$anti_thrash_cooldown_us: 250` hysteresis so `$p0` compute suffers zero interference.
- **L1–L5 Catastrophic Crash Fallback Ladder**: On `$chan_ring` saturation (`L1` -> `$p1` inline drain), CoW pool exhaustion (`L2` -> standalone emergency DRAM/ZRAM/Storage bypass), failed shadow flip (`L3` -> atomic rollback to active `got_epoch`), GPU TDR / CXL / NVLink drop (`L4` -> invariant-`$vmem` CPU + Storage failover), or `#DF`/`#MC` (`L5` -> `IST1` `$tier5_storage` WAL flush + `E8309` containment), active jobs recover cleanly without total system crash or data loss.

## 5.9 VPS-Wide Singleton `$vmem` Attachment & Asynchronous Exponential Subsystem Cloning (`__vetragot__`, `$tc`, `__stackpointer__`)
- **Single Host Controller Across All `.vtra` Tasks**: Every `.vtra` process on a host/VPS attaches to the single `$vetra_host_ctrl` and unified `$vmem` array using an isolated `task_namespace_id` + `PKRU`/`PKEY` domain (`E8310` blocks split-brain controllers), eliminating inter-task memory/GPU collisions while allowing safe cross-file `Origin ± Delta` deduplication.
- **Exponential Async Clone Spawn & Minimal-Traffic Despawn**: During exponential surges (`dq_dt` spike / `ring_fill_pct >= 75%`), `__vetragot__` (`$got_shard_clone`), `$tc` (`$tc_worker_clone`), `__stackpointer__` (`$sp_mover_clone`), and delta/cross-fetch workers spawn `2^k` sharded clones asynchronously with zero STW pauses; when traffic stays below `$clone_despawn_solo_wm` (`25%`) over `$clone_despawn_cooldown_ms` (`500 ms`), clones drain zero-drop, merge EBR ownership, and despawn back to solo (`1`). Faulty or exhausted clones trigger `< 50 us` lease revocation + sibling/singleton work-stealing (`E8311` + `E8309` containment).

## 5.10 Hardware Bit-Flip Guarding, ECC Failover, Catastrophic Shutdown Flush & Single-Slot Portable Checkpointing
- **Compute & Memory Bit-Flip Protection (`DMR`/`TMR` + `CE`/`DUE` ECC Failover)**: Safety-critical `MISE` lanes run lockstep `DMR`/`TMR` register-digest checks (`< 10 us` rollback on ALU/FPU upset), while `$p2` scrubbers retire `CE`-degraded pages and reconstruct `DUE` faults live from `Origin ± Delta` replicas or Reed-Solomon parity shards (`E8312`).
- **PLP Catastrophic Shutdown Quiesce (`E8313`)**: On `PWR_FAIL` / `NMI` / thermal `PROCHOT#`, `IST1`/`IST2` handlers freeze GPU/MPU DMA rings and flush dirty CPU/SIMD/AMX registers, `$stmac` atomic struct state pointers, `$tc` queues, and `__vm_osr_map__` frames via `$stream_store` / `O_DIRECT` + `FUA` into the boot-adjacent `$boot_hot_ckpt_zone`.
- **Single-Slot Lossless Hypercompressed Checkpointing & Cross-Hardware Resume (`E8314`)**: Every `$ckpt_interval_ms` (`250 ms` default and floor; incremental dirty-delta capture, bandwidth cap `15 %`, self-throttling when behind; the cost model and the decision against a `30 s` default are in Section 17.7), `$vetra_host_ctrl` captures all CPU (`ZMM`/`TMM`), GPU warp, MPU tile, `$process`, and `$vmem` state, runs 4-stage bit-exact lossless hypercompression (`__stackpointer__` trim + zero RLE -> `Origin ± Delta` -> byte-shuffle/XOR-stride -> dictionary `Zstd`/`FSE`), seals it with backend-only `AES-256-GCM` (`$vetra_host_ctrl`-exclusive decryption), and atomically overwrites **1** ping-pong slot (`Slot A ↔ Slot B`) per task. Clean completion deletes & `TRIM`s the slot immediately; faulted/interrupted tasks retain it for **`30 min`–`7 days`** (user-configured) before auto-reaping, enabling seamless revival on rebooted hardware or migration across different CPU/GPU architectures (`x86_64 <-> ARM64`) via invariant `$vmem` + portable `__vm_osr_map__`.

---

# 6. STATE MACHINE EXECUTION ENGINE ($stmac)

## 6.1 Runtime Scheduling Across All 11 Models
The execution engine provides dedicated drivers for all 11 state machine models:
1. `finite-state-machines` (General discrete FSM)
2. `finite-state-automaton` (DFA / NFA symbol recognizer)
3. `mealy-machine` ($output = \lambda(S_t, I_t)$ evaluated during edge transitions)
4. `moore-machine` ($output = \lambda(S_t)$ emitted synchronously on state entry)
5. `markov-chain` (Stochastic transition probability distribution evaluation)
6. `regular-expressions` (Non-backtracking lexical DFA)
7. `non-finite continuous linear state systems` (Linear state-space integration)
8. `non-finite continuous non-linear state systems` (Non-linear dynamic solvers)
9. `continuously approximated non finite state systems` (Fluid-limit queue rate solvers)
10. `local space-time approximated non finite state systems` (Finite-element mesh grid cell driver)
11. `non-linear chaotic state systems` (Chaotic attractor trajectory solvers)

## 6.2 The State Struct Invariant (Atomic Struct Pointer Swapping)
- **CRITICAL INVARIANT**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.
- **Zero-Allocation State Advancement**:
  - The active state is maintained as an atomic pointer to an individual `$struct`.
  - State transitions compile to an atomic pointer update:
    $$\text{ActiveStatePointer} \leftarrow \&\text{TargetStateStruct}$$
  - No memory allocations, string comparisons, or dynamic heap allocations occur during transitions.

```vetra
# Definition of individual state structs
$struct: $state_idle {
    $id: 0;
    $name: "IDLE";
    $entry_action: &on_idle_enter;
}

$struct: $state_running {
    $id: 1;
    $name: "RUNNING";
    $entry_action: &on_running_enter;
}

$struct: $state_error {
    $id: 2;
    $name: "ERROR";
    $entry_action: &on_error_enter;
}

# State machine driver binding
$stmac: ($name <- "core_engine_fsm"; $model <- "finite-state-machines"){
    $current_state: &$state_idle;

    $transition: ($from <- &$state_idle, $to <- &$state_running, $guard <- (signal == START)){
        # Atomic pointer swap to new state struct
        $current_state <- &$state_running;
    }

    $transition: ($from <- &$state_running, $to <- &$state_error, $guard <- (fault == true)){
        $current_state <- &$state_error;
    }
}
```

## 6.3 Synchronous Clocking vs. Event Triggers
- `clock <sm>`: Advances synchronous state machines by one clock tick.
- `trigger <sm>`: Evaluates event guards immediately and executes transitions.

```vetra
clock core_engine_fsm;               # advances synchronous tick
trigger core_engine_fsm(START);      # processes event guard
```

## 6.4 Continuous Integration Numerical Solvers (Euler / RK4)
- For continuous linear and non-linear systems, the engine executes numerical integration steps per clock cycle:
  $$x_{t+1} = x_t + v_t \cdot \Delta t$$

## 6.5 Chaotic Orbit Tracking & Lyapunov Drift Cutoffs
- For chaotic systems (e.g. Lorenz attractor), the runtime monitors orbit divergence:
  - If trajectory divergence between instances exceeds the threshold (`>>>`), an emergency synchronization event is triggered.

---

# 7. STREAMING PIPELINE, PARAMETRIC MODEL PIPELINE ($pl & $ppl) & GRAPH EXECUTION

## 7.1 Stage Queue Management & Piped Sequential Execution (|>)
- The pipeline driver manages continuous data streaming across sequential stages linked via the `|>` pipe operator, superscalar `||>` lanes, and complicated/switchable executable `$flowchart` programs (`$std::flowchart`, lowered and stored directly inside `$pl` / `$pipeline`).
- For deep learning architectures (LLMs, Transformers, Mixture-of-Experts, Hybrid ML+DL MoEs, Mamba/SSMs, and pipeline-parallel stages), the **`$ppl` / `$parampipeline` Differentiable Execution Driver** (backed by [`autograd-engine.md`](../adv-math-calc/calculus/grad/autograd-engine.md)) pins `$param` weights and `$pshard` slices in `$tier1_vram` HBM3, stages forward activations in `$preg` / `$parray` with zero non-parametric dynamic allocations (`$static`-coerced `$pass` metadata), orchestrates `GPipe` / `1F1B` / `Interleaved1F1B` / `ZeroBubble` microbatch forward-backward schedules alongside `Checkpointing` (`SelectiveCheckpointPlan` / `ReversibleResidualBlock` via `$vmem` `page_migrate`), async `DNI` unlocked updates, dual-pass `ForwardForward`, and `GradScaler` overflow checks (`E6006`/`E6007`), dispatches any `ml::*` frozen `$std::ml` expert slots onto isolated read-only `$tier0_cache` host SIMD lanes joined cleanly via `$bridge_lane` (`StraightThrough`, `GumbelSoftmaxRouter`, or `FeatureConditionerStopGrad`) without stalling HBM3 VJP backward stages, and commits optimizer updates atomically via `$param` / `$preg` / `$pslice` / `$pbuf`.

```vetra
$pl: ($name <- "data_ingest_pipeline"){
    $stage: 1 <- $fn:"read_packets"(raw_input){ $ret parse(raw_input); };
    $stage: 2 <- $fn:"filter_noise"(parsed){ $ret filter(parsed, threshold <- 0.05); };
    $stage: 3 <- $fn:"transform_matrix"(filtered){ $ret to_tensor(filtered); };
}

# Invoking continuous streaming through pipe
final_tensor = raw_stream |> data_ingest_pipeline;
```

## 7.2 Non-Blocking Async Task Lifecycle (async, await, ack)
- `$async`: Spawns a lightweight asynchronous task thread.
- `await`: Non-blocking wait yielding execution until the target task completes.
- `ack`: Signals explicit completion acknowledgement back to the upstream producer.

```vetra
$async out = data_ingest_pipeline.run(raw_input);
data = await out;
ack data;
```

## 7.3 Pipeline Lifecycle State Controller (start, pause, restart, hlt)
The execution engine provides explicit hardware lifecycle commands to control pipeline flow:

```vetra
start data_ingest_pipeline;
pause data_ingest_pipeline;
restart data_ingest_pipeline;
hlt data_ingest_pipeline;
```

---

# 8. FOREIGN TRANSLATIONAL BRIDGE EXECUTION RUNTIME

## 8.1 Dynamic Shared Library Execution & Trampoline Dispatch
- For foreign language modules imported with `$translate: true`, the engine loads cached compiled binaries (`.so`, `.dll`) and dispatches calls through zero-overhead assembly trampolines:

```vetra
$import: "external_cpp_matrix.cpp" as $cpp_matrix {
    $translate: true;
    $target: "native";
}

result = $cpp_matrix.solve(matrix_a, matrix_b);
```

## 8.2 Python GIL Runtime Control ($gil: release / acquire / isolate)
- **`$gil: release`**: The engine calls `PyEval_SaveThread()` immediately before calling foreign computational code, releasing the Python Global Interpreter Lock. This allows native multi-threaded pipelines (`$pl: $threading <- MIME`) to run compiled Python kernels across multiple CPU/GPU handles concurrently.
- **`$gil: acquire`**: Re-acquires the GIL via `PyEval_RestoreThread()` when returning data.
- **`$gil: isolate`**: Runs foreign Python code inside a dedicated sub-interpreter with its own private heap.

```vetra
$import: "torch_models.py" as $torch_nn {
    $translate: true;
    $gil: release;                   # releases GIL during deep learning forward pass
}
```

## 8.3 Zero-Copy Tensor Exchange Protocol (DLPack Direct Memory Sharing)
- Foreign tensors (`torch.Tensor`, `numpy.ndarray`) are wrapped in `DLManagedTensor` structures.
- The native array (`Arr[dtype:shape]`) directly references the foreign tensor's underlying device pointer (`<&->`), achieving true zero-copy bidirectional data exchange:

```vetra
# Zero-copy mapping between native array and foreign DLPack tensor pointer
Arr[float32:1024, 1024] native_tensor <&-> $torch_nn.get_output_tensor();
```

## 8.4 Foreign Call Contract: Carrier Replacement & Blocking Isolation
- A `$translate: true` call executes on a **carrier thread** `T` so a foreign function that blocks (disk, locks, `sleep`) cannot stall the `W` worker. The call is `ASYNC` from the caller's view (`$handle[T]`); the carrier-replacement rule of Section 12.1 applies if the call exceeds `$syscall_handoff_us` (default `20 us`).
- **Calling convention**: the trampoline marshals arguments per the target ABI (System V AMD64, Win64, AAPCS64) and saves callee-saved registers; a foreign exception/`longjmp`/`panic` crossing the boundary is caught at the trampoline and converted to `ERR_EXEC_FOREIGN_LIB_LOAD` or the translated error of the originating language; unwinding foreign frames through Vetra frames is never attempted.
- **Library load**: `dlopen`-class resolution uses the cached artifact of the translational engine; missing symbol or ABI hash mismatch -> `ERR_EXEC_FOREIGN_LIB_LOAD`.

## 8.5 Zero-Copy Tensor Contract (DLPack)
| Aspect | Rule |
| :--- | :--- |
| Struct | DLPack `DLManagedTensorVersioned` (v1.x, with `flags`) preferred; legacy `DLManagedTensor` accepted read-only |
| Device | `kDLCPU`, `kDLCUDA`, `kDLCUDAHost`, `kDLROCM`, `kDLOneAPI`, `kDLVulkan`, `kDLMetal` map onto `$tier2_dram` / `$tier1_vram` views; a device the engine has no `$pu` for -> `ERR_EXEC_DLPACK_MISMATCH` |
| dtype | `kDLFloat` 16/32/64, `kDLBfloat` 16, `kDLInt`/`kDLUInt` 8-64, `kDLBool`, `kDLComplex` 64/128 map to the matching `Arr[dtype:shape]` element type; unsupported lanes or bit widths -> mismatch |
| Strides | element strides (not bytes); non-contiguous views are accepted only when the native `Arr` declares the same strides, else the engine inserts an explicit contiguous copy and sets `IS_COPIED` |
| Read-only | `DLPACK_FLAG_BITMASK_READ_ONLY` -> a mutable native binding is rejected |
| Lifetime | the `deleter` is called exactly once, when the last native view drops; the foreign object is kept alive through the `$gil` rules of Section 8.2 |
| Synchronisation | producer stream/event must be waited on (`$dma_wait()`) before first access; consumer completion fence is signalled on drop |
| Execution class | binding is local (no copy); only an inserted copy is `ASYNC` |

---

# 9. FAULT HANDLING, HARDWARE TRAPS & EXECUTION RECOVERY

## 9.1 Hardware & Software Interrupt Dispatcher (intr)
- The execution engine installs a low-level Interrupt Descriptor Table (IDT on x86) and Vector Base Address Table (VBAR on ARM).
- `intr(code)` triggers software interrupts directly:
  - `intr(0x80)`: Native system call.
  - `intr(0x01)`: Debug breakpoint trap.
  - `intr(0xFA)`: MISE multi-core voting disparity fault.
  - `intr(0x0E)`: Memory page fault / segmentation trap.

```vetra
# Triggering low-level hardware trap
if (checksum_invalid){
    intr(0xFA);                      # dispatch voting disparity trap
}
```

- **Vector mapping** (software `intr` numbers use the x86 vector numbering as the architecture-neutral id; AArch64 maps them through the table below):

| `intr` id | x86-64 meaning | AArch64 equivalent (`ESR_ELx.EC` / exception class) | Delivery |
| :--- | :--- | :--- | :--- |
| `0x01` | `#DB` debug / `int3` breakpoint (`0x03`) | `0x3C` BRK, `0x30/0x31` breakpoint, `0x32/0x33` software step | synchronous trap |
| `0x02` | NMI | `SError`/NMI (FEAT_NMI) | asynchronous, uses `IST2` / separate stack |
| `0x06` | `#UD` invalid opcode | `0x00` unknown reason | synchronous |
| `0x08` | `#DF` double fault (`IST1`) | recursive exception (hardware reset path) | non-recoverable, flushes checkpoint |
| `0x0D` | `#GP` | `0x20/0x21` instruction abort, capability fault | synchronous |
| `0x0E` | `#PF` page fault / segmentation trap | `0x24/0x25` data abort | synchronous, drives `$vmem` demand paging |
| `0x11` | `#AC` alignment check (split-lock detection) | alignment fault (`0x22`, `0x26`) | synchronous |
| `0x12` | `#MC` machine check | `SError` (RAS) | asynchronous, ECC `CE`/`DUE` path (`E8312`) |
| `0x80` | `int 0x80` / `syscall` native call | `0x15` SVC (`SVC #0`) | synchronous |
| `0xFA` | MISE voting disparity (user vector 250) | software-generated `BRK`-class record | synchronous, `ERR_EXEC_MISE_DIVERGENCE` |

- **Handler contract**: the top half (`$intr` `$noexcept`) acknowledges the vector, appends a record to a cache-aligned SPSC ring and returns in `< 50 ns` (`SYNC-GATE`); the bottom half is a `$nano_routine`/`$micro_routine` continuation under `$intr_cycle` (`ASYNC`). Vector numbers `0xF0`-`0xFE` other than `0xFA` are reserved for the engine; user vectors are allocated through `$std::interrupts` ([`std-interrupts-library.md`](../std/systems/std-interrupts-library.md)).
## 9.2 Critical Section Protection (en, dis-en)
- `dis-en intr`: Disables local CPU core interrupts to enter an atomic critical section.
- `en intr`: Re-enables interrupts upon exiting.

```vetra
dis-en intr;                         # disable hardware interrupts for atomic block
atomic_hardware_register_update();
en intr;                             # restore interrupts
```

## 9.3 Structured Exception Unwinding (try, catch, except, error)
- Implements two-phase zero-cost DWARF / Windows SEH exception unwinding:
  1. **Phase 1 (Search)**: Walks stack frames to find matching `except` or `catch` blocks.
  2. **Phase 2 (Unwind)**: Destructs intermediate local structs and transfers execution to the handler block.

```vetra
try {
    dangerous_device_io();
} except (DeviceTimeoutError error) {
    recover_device_bus();
} catch (GeneralFault fault) {
    log_fault(fault);
    intr(0x0E);
}
```

---

# 10. CISC (x86-64) VS. RISC (ARM64) EXECUTION ENGINE MATRIX

## 10.1 x86-64 CISC Execution Profile (Strong Memory Model TSO)
- **Memory Model**: Total Store Order (TSO).
  - Loads are not reordered with other loads.
  - Stores are not reordered with other stores.
  - Stores are not reordered with older loads.
  - Only Store-Load reordering can occur across cores.
- **Barrier Enforcement**: Standard loads and stores require zero memory fences; only non-temporal streaming stores (`MOVNTDQ`) require `SFENCE`, and full memory fences require `MFENCE`.
- **Atomic Operations**: `lock`-prefixed read-modify-write instructions (`lock cmpxchg`, `lock xadd`, implicitly locked `xchg`) are executed with cache-line locking; a bus lock only occurs for split (cache-line-crossing) operands, which the engine prevents by alignment and `#AC` split-lock detection. 128-bit CAS uses `lock cmpxchg16b`.

## 10.2 ARM64 RISC Execution Profile (Weakly Ordered Memory Model)
- **Memory Model**: Weakly Ordered Memory.
  - Loads and stores can be aggressively reordered by out-of-order execution pipelines.
  - Cores maintain order only through explicit data dependencies or memory barrier instructions.
- **Barrier Enforcement**:
  - Load-Load / Load-Store ordering requires `DMB ISHLD`.
  - Store-Store ordering requires `DMB ISHST`.
  - Full memory ordering requires `DMB ISH`.
  - Pipeline instruction synchronization requires `ISB`.
- **Atomic Operations**: Employs Load-Linked / Store-Conditional primitives (`ldaxr` / `stlxr`, with bounded backoff) or Large System Extensions (`CAS`, `CASAL`, `LDADDAL`, `SWPAL`, `CASP` for 128 bit), selected at load time from `ID_AA64ISAR0_EL1.Atomic`. Load-acquire/store-release (`ldar`/`stlr`) are RCsc; `ldapr` (`FEAT_LRCPC`) gives the cheaper RCpc acquire. The full per-operation lowering table is in Section 17.4.

## 10.3 Cross-Architectural Runtime Execution Comparison Matrix

| Runtime Feature | x86-64 CISC Architecture | ARM64 RISC Architecture | GPU Accelerator Runtime |
| :--- | :--- | :--- | :--- |
| **Instruction Execution** | Variable length (1–15 B), CISC decoding | Fixed 32-bit, pipelined load-store | SIMT Warp / Wavefront scheduling |
| **Memory Consistency** | Total Store Order (TSO - Strong) | Weakly Ordered Memory (Relaxed) | Scoped Relaxed Memory Model |
| **Store Buffer Drain** | `sfence` instruction | `dmb ishst` instruction | `membar.cta` / `membar.gl` |
| **Full Memory Barrier** | `mfence` instruction | `dmb ish` instruction | `membar.sys` |
| **Cache Line Flush** | `clflush` / `CLFLUSH [addr]` | `dc civac, Xt` | Driver invalidation / Cache bypass |
| **Cache Line Writeback** | `clwb` / `CLWB [addr]` | `dc cvac, Xt` | Driver writeback |
| **Streaming Store** | `stream_store` (`MOVNTDQ [rdi], zmm`) | `stnp q0, q1, [x0]` | Surface store with `.cs` cache hint |
| **Hardware Prefetch** | `PREFETCHT0 [addr]` | `prfm pldl1keep, [Xt]` | Global memory prefetch `.L2` |
| **Atomic Swap / CAS** | `lock cmpxchg` / `xchg` | `ldaxr` / `stlxr` / `cas` | `atom.cas` / `atom.exch` |
| **Core Pinning** | `pthread_setaffinity_np` (Linux) | CPU affinity mask / Core cluster | Stream priority & CUDA Green Contexts |
| **Cache QoS (CAT)** | Intel RDT MSRs (`0xC90+`) | ARM MPAM (Memory Partitioning & Monitoring) | Hardware Compute Partitioning |
| **Interrupt Vectoring** | IDT (Interrupt Descriptor Table) | VBAR_EL1 (Vector Base Address) | CUDA Exception & Assert Trap Handler |

---

# 11. SELF-HOSTING RUNTIME BOOTSTRAPPING & HARDWARE HANDOVER

## 11.1 Zero-Dependency Early Bootstrap Environment
The native runtime system is completely self-hosting and initializes without external dependencies (such as a foreign C standard library libc). The native executable entry point (`_start` on Linux/ELF, `mainCRTStartup` on Windows/PE, or `start` on Mach-O) branches directly to Vetra's native runtime bootstrap entry block `$bootstrap_entry`.

```
                  +-----------------------------------+
                  | ELF / PE Native Kernel Entry      |
                  | (_start / $bootstrap_entry)       |
                  +-----------------+-----------------+
                                    |
                    Zero-libc Stack & Register Context
                                    v
                  +-----------------+-----------------+
                  | Phase A: Early Bump Allocator     |
                  | (Static BSS Arena: 16 MB)         |
                  +-----------------+-----------------+
                                    |
                    CPU Feature Bits & Arch Registers
                                    v
                  +-----------------+-----------------+
                  | Phase B: Hardware Handover        |
                  | (CPUID / MIDR / Stack Guards)     |
                  +-----------------+-----------------+
                                    |
                    Page Tables & Virtual Memory Pool
                                    v
                  +-----------------+-----------------+
                  | Phase C: Unified $vmem Activation |
                  | (Tier 0..5 Memory Pool Setup)     |
                  +-----------------+-----------------+
                                    |
                    Subsystems & Threading Runtimes
                                    v
                  +-----------------+-----------------+
                  | Phase D: Subsystem Ignition       |
                  | (SISE/SIME/MISE/MIME, $tc, GC)    |
                  +-----------------+-----------------+
                                    |
                    Dispatch Program Entry Point
                                    v
                  +-----------------+-----------------+
                  | User Entry: $main Function        |
                  +-----------------------------------+
```

## 11.2 Early Bootstrap Memory Allocator (Bump Allocator)
Before the advanced unified virtual memory manager (`$vmem`), buddy page allocators, and garbage collector are active, the runtime requires memory to store hardware introspection tables, thread descriptors, and symbol relocation maps.
- **Mechanism**: The runtime embeds a fixed 16MB contiguous BSS arena (`EarlyBootstrapAllocator`).
- **Allocation Protocol**: Pure monotonic pointer bumping (`ptr += align(size, 16)`). Zero synchronization overhead during single-threaded early boot.
- **Handover Protocol**: Once `$vmem` page tables are committed into hardware MMU registers, the bump allocator transfers all active metadata into the permanent `$vmem.$tier2_dram` pool and seals the bootstrap arena.

## 11.3 Hardware Introspection & CPU Feature Handover
The bootstrap sequence queries hardware capabilities directly via CPU assembly instructions:
- **x86-64 Feature Handover**: Queries `CPUID.01H` and `CPUID.07H` for AVX-512 (`F`, `CD`, `BW`, `DQ`, `VL`), AMX (`TILE`, `INT8`, `BF16`), and hardware transactional memory. Configures `CR4.OSXSAVE` and `XCR0` state vectors.
- **ARM64 Feature Handover**: Reads `ID_AA64PFR0_EL1`, `ID_AA64ISAR0_EL1`, and `ID_AA64ZFR0_EL1` to detect SVE/SVE2 vector lengths, FP16 arithmetic, and BFloat16 matrix operations.

## 11.4 Deterministic Subsystem Ignition Sequence
The runtime initiates subsystems in strict topological dependency order:
1. `STAGE_EARLY_TRAPS`: Install early interrupt and CPU exception handlers (`SIGSEGV`, `SIGBUS`, `SIGILL` / CPU IDT).
2. `STAGE_TLS_BIND`: Initialize Thread Local Storage (TLS) pointer (`FS_BASE` on x86-64, `TPIDR_EL0` on ARM64).
3. `STAGE_VMEM_INIT`: Construct 256-bit universal virtual memory space and establish Tier 0..5 memory pools.
4. `STAGE_SCHEDULER_IGNITE`: Spawn hardware worker threads and bind affinity masks for `SISE`, `SIME`, `MISE`, and `MIME` concurrency engines.
5. `STAGE_TRAFFIC_CONTROLLER`: Launch the asynchronous packet routing and memory bus arbitration daemon (`$tc`).
6. `STAGE_GC_SAFEPOINTS`: Register stack map walkers and start the background safe-point monitor.
7. `STAGE_MAIN_DISPATCH`: Jump to user code entry point `$main`.

## 11.5 Runtime Bootstrap Ignition State Machine

Every state in the runtime bootstrap lifecycle is defined strictly as an individual `$struct`.

```vetra
$package: $std::runtime::bootstrap;

$struct: $state_runtime_entry_trapped {
    $field: entry_sp: $u64;
    $field: raw_argc: $u32;
    $field: raw_argv_ptr: $u64;
    $field: boot_timestamp: $u64;
}

$struct: $state_runtime_early_alloc_active {
    $field: arena_base_ptr: $u64;
    $field: arena_size_bytes: $u64;
    $field: allocated_bytes: $u64;
}

$struct: $state_runtime_hardware_probed {
    $field: cpu_vendor: $str;
    $field: total_physical_cores: $u32;
    $field: vector_width_bits: $u16;
    $field: numa_nodes_count: $u16;
}

$struct: $state_runtime_vmem_mapped {
    $field: vmem_root_table: $u64;
    $field: tier0_cache_bytes: $u64;
    $field: tier2_dram_bytes: $u64;
    $field: handover_complete: $bool;
}

$struct: $state_runtime_subsystems_ignited {
    $field: active_schedulers_mask: $u8;
    $field: traffic_controller_pid: $u32;
    $field: gc_safe_points_registered: $u32;
}

$struct: $state_runtime_main_dispatched {
    $field: main_entry_address: $u64;
    $field: total_bootstrap_cycles: $u64;
}

$stmac: ($name <- "runtime_bootstrap_ignition_fsm"; $model <- finite-state-machines) {
    $states: [$struct:$state_runtime_entry_trapped, $struct:$state_runtime_early_alloc_active, $struct:$state_runtime_hardware_probed, $struct:$state_runtime_vmem_mapped, $struct:$state_runtime_subsystems_ignited, $struct:$state_runtime_main_dispatched];
    $init: $struct:$state_runtime_entry_trapped;

    $transition: (from: $state_runtime_entry_trapped, to: $state_runtime_early_alloc_active, on: trigger);
    $transition: (from: $state_runtime_early_alloc_active, to: $state_runtime_hardware_probed, on: trigger);
    $transition: (from: $state_runtime_hardware_probed, to: $state_runtime_vmem_mapped, on: trigger);
    $transition: (from: $state_runtime_vmem_mapped, to: $state_runtime_subsystems_ignited, on: trigger);
    $transition: (from: $state_runtime_subsystems_ignited, to: $state_runtime_main_dispatched, on: trigger);
}
```

## 11.6 Runtime Bootstrap Classes & Implementations

```vetra
$package: $std::runtime::bootstrap;

# Monotonic Bump Allocator for Zero-Dependency Early Boot (Phase A, single-threaded)
$cls: "EarlyBootstrapAllocator" {
    $field: arena_memory: [$u8; 16777216];   # 16 MiB fixed static arena in .bss
    $field: offset: $u64;

    $fn: "new"() -> EarlyBootstrapAllocator {
        $ret EarlyBootstrapAllocator { arena_memory: [0; 16777216], offset: 0 };
    }

    # alignment MUST be a power of two (checked with a debug assertion)
    $fn: "allocate"(size: $u64, alignment: $u64) -> $u64 {
        $var: $u64 mask <- alignment - 1;
        $var: $u64 aligned <- ($cslf.offset + mask) & !mask;
        $var: $u64 next_offset <- aligned + size;
        if (next_offset > 16777216) {
            $ret 0;                          # early boot OOM: caller raises ERR_EXEC_BOOT_ARENA_EXHAUSTED
        }
        $cslf.offset <- next_offset;
        $ret aligned;
    }
}

# Hardware Introspection Handover Data Structure
$struct: HardwareHandoverContext {
    $field: cpu_has_avx512: $bool;
    $field: cpu_has_sve2: $bool;
    $field: cpu_has_amx: $bool;
    $field: cache_line_size_bytes: $u16;
    $field: l1_data_cache_size: $u32;
    $field: l2_cache_size: $u32;
    $field: l3_cache_size: $u32;
    $field: total_system_memory: $u64;
}

# Subsystem Ignition Coordinator
$cls: "RuntimeBootstrapper" {
    $field: allocator: EarlyBootstrapAllocator;
    $field: hardware_ctx: HardwareHandoverContext;
    $field: is_ignited: $bool;

    # Defaults below are placeholders overwritten by probe_cpu_architecture()
    $fn: "new"() -> RuntimeBootstrapper {
        $ret RuntimeBootstrapper {
            allocator: EarlyBootstrapAllocator::new(),
            hardware_ctx: HardwareHandoverContext {
                cpu_has_avx512: $true,
                cpu_has_sve2: $false,
                cpu_has_amx: $false,
                cache_line_size_bytes: 64,
                l1_data_cache_size: 49152,
                l2_cache_size: 1048576,
                l3_cache_size: 33554432,
                total_system_memory: 68719476736
            },
            is_ignited: $false
        };
    }

    $fn: "bootstrap_runtime"() -> $bool {
        $cslf.probe_cpu_architecture();       # Step 1: CPUID / MIDR_EL1 / ID_AA64*
        $cslf.initialize_vmem();              # Step 2: page tables, tier pools
        $cslf.ignite_schedulers();            # Step 3: H-T-W-R workers, $tc
        $cslf.is_ignited <- $true;
        $ret $true;
    }

    $fn: "probe_cpu_architecture"() {
        # Execute CPUID or read ARM MIDR/ID registers (see Section 11.3)
    }

    $fn: "initialize_vmem"() {
        # Map the 256-bit universal address space into hardware page tables
    }

    $fn: "ignite_schedulers"() {
        # Spawn SISE/SIME/MISE/MIME handles and start the Traffic Controller
    }
}
```

---

# 12. MULTI-SCALE M:N:K ROUTINE SCHEDULER (H-T-W-R MODEL)

Inspired by Go's M:N scheduler and extended cleanly across hardware execution scales, the runtime maps millions of asynchronous routines onto physical silicon using the four-level **H-T-W-R** scheduling fabric governed by **`$traffic_controller` (`$tc`)**:

| Level | Component | Description & Ownership |
| :---: | :--- | :--- |
| **`H`** | **SMT Hyperthread / Core (`$hyperthread`)** | Hardware execution thread discovered via CPUID/MPIDR topology (`@smt_affinity`). Holds L1/L2 cache affinity hints. |
| **`T`** | **OS Kernel Thread (`$thread` / `M`)** | Kernel-scheduled worker carrying CPU context; decoupled from routine blocking via scheduler activations / `sysmon` handoff. |
| **`W`** | **Logical Worker (`$worker_pool` / `P`)** | Scheduling context holding local L1-warm Chase-Lev work-stealing deque, `$tny-ptr` slab cache, and `$p0` `$nano_routine` ring. |
| **`R`** | **Multi-Scale Routines** | `$routine` (2-8 KB growable stack), `$micro_routine` (128-512 B stackless `$struct`), `$nano_routine` (0 B reg window), `$pico_routine` (SIMD mask). |

## 12.1 Syscall Handoff & Non-Blocking OS Thread Decoupling
- When a `$routine` invokes a blocking OS syscall (e.g., synchronous disk I/O), the worker `W` immediately detaches its Chase-Lev deque and hands it to a standby OS thread `T_standby`, keeping the `$worker_pool` saturated at 100% CPU utilization while async socket I/O routes exclusively through the `$netpoller` into `$micro_routine` continuations.

## 12.2 Traffic Controller (`$tc`) Tiered Priority & Chase-Lev Work-Stealing Order
1. **Priority Ring `$p0` (`$nano_routine` / Hazard Bypass)**: Polled every scheduler iteration (`< 3 ns`).
2. **Local Worker `W` Chase-Lev LIFO Pop (`$micro_routine` / `$routine`)**: Cache-hot sequential burst draining.
3. **Priority Ring `$p1` (`$netpoller` Ready Continuations)**: Checked every 32 ticks to guarantee bounded tail latency.
4. **Priority Ring `$p2` & Locality-Ordered `$steal`**: Idle worker steals half-batch from **SMT sibling `H`** first, then **same-socket L3 core**, then global `$tc` overflow queue.

## 12.3 Parking, Timers & `$netpoller`
- **Park/unpark**: an idle `W` spins for at most `2 us` (`pause`/`yield`, bounded), then parks on a per-worker futex-class word; `unpark` is issued by the thread that pushes work to an idle worker's deque. At most `ceil(N/2)` workers are ever simultaneously spinning to bound wasted power.
- **Timers**: one hierarchical timing wheel per `W` (`5` levels x `64` slots, `1 ms` base tick, `O(1)` insert/cancel), merged into the `$intr_cycle` tick; sub-millisecond deadlines are served from the local `TSC_DEADLINE`/`CNTP_TVAL_EL0` timer.
- **`$netpoller`**: one `epoll`/`io_uring`/`kqueue`/IOCP instance per NUMA node, results delivered as `$micro_routine` continuations onto `$p1`; readiness is edge-triggered so one wakeup drains the socket.
- **Queue, park and dispatch costs (measured on the reference VM)**: dispatching through one shared bounded queue with one lock and two condition variables costs about `0.6-0.8 us` per task, so a task under `~10 us` of work does not pay for itself with 4 workers (2.76x at 10 us, 3.82x at 100 us, 0.12x at 100 ns); the `W` deques (Section 12.2) exist to remove that shared lock above `~1 M` tasks per second. A fork-join region over 6 threads costs `~26-30 us` and a data-parallel kernel only breaks even above `~32 K-64 K` elements and stops scaling once it is memory-bound (`std-concurrency-library.md` 6.1 has the tables). The park rule above is the measured compromise: spinning wins only while the lock holder runs on another core (a four-thread contended lock cost `56-68 ns` per pair with a futex mutex and `77-83 ns` with a spin lock when vCPUs were descheduled).
- **Syscall handoff threshold**: a `T` inside a syscall longer than `$syscall_handoff_us` (default `20 us`) loses its `W` to a standby thread (Section 12.1); the number of standby threads is capped at `max_workers` (`ERR_EXEC_POOL_SATURATED` beyond it).

---

# 13. MICROPROCESSOR-STYLE PIPELINE EXECUTION ENGINE

The Execution Engine executes `$pl` DAGs and bulk loops in one of three hardware-mirrored pipelining modes under `$tc` supervision:

| Mode | Configuration | Data Path & Stage Mechanics | Best Bulk Speedup Profile |
| :--- | :--- | :--- | :--- |
| **Unpipelined** | `$pipelining: none` | Sequential `S1 -> S2 -> ... -> SK`; zero latch overhead, single item in flight | Latency-critical scalar `SISE` state machines |
| **Serial Pipelined** | `$pipelining: serial` | In-order `IF -> ID -> EX -> MEM -> WB` separated by `$latch` buffers; RAW **`$forward`** bypass + **`$stall`** + **`$flush`** | Deterministic scalar streaming (`~K x` overlap) |
| **Parallel Superscalar** | `$pipelining: parallel` | `W`-wide multi-issue reservation stations (`\|\|>`) feeding heterogeneous `$worker_pool` routines + in-order **`$rob`** commit | Extreme bulk throughput (`~W x K` acceleration) |

```vetra
$exec_profile: "bulk_pipelined_runtime" {
    $scheduler: "H_T_W_R_chase_lev";
    $tc_governor: "bulk_fabric_tc";
    $rob_entries: 128;
    $forwarding_network: true;
    $speculative_branch_pred: "tage_8bit";
    $on_high_watermark: $stall(stages: ["IF", "ID"]);
    $on_sustained_load: $autoscale(pool: "bulk_workers", delta: +4);
}
```

---

# 14. RUNTIME `$default` PRELUDE BINDING & `$@` DECORATED EXECUTION HOOKS

At engine startup, `$std::routines` (`std.routines`) initializes directly inside the precompiled `$default` prelude alongside `$tc` root worker pools and H-T-W-R topologies. Usage-site `$@` expressions bind dynamically (in interpreted/JIT Tier 1–2) or statically (in compiled release/Tier 3) without altering underlying non-decorated definitions.

## 14.1 Work-Stealing Scheduler & Heterogeneous Device Offload Pipeline (`$pl`)

```vetra
$pl: ($name <- "hetero_work_steal_pipeline"; $threading <- MIME; $pipelining <- parallel; $issue_width <- 8) {
    $tc: "exec_runtime_tc";
    $rob: ($entries <- 128; $commit_width <- 8; $precise_exceptions <- true);
    $stage: "IF"  <- $nano_routine:"pop_chase_lev_deque"()       |> $latch[IF_ID];
    $stage: "ID"  <- $nano_routine:"classify_compute_target"()   |> $latch[ID_EX];
    $stage: "EX"  <- $worker_pool:"numa_domain_workers"          ||> $latch[EX_MEM];
    $stage: "MEM" <- $micro_routine:"sync_device_completion"()   |> $latch[MEM_WB];
    $stage: "WB"  <- $rob_retire(scheduler_telemetry_sink);
}
```

## 14.2 Binding Modes of `$@` Execution Hooks

| Tier / profile | Binding time | Mechanism | Cost when no hook is attached | Class of the binding step |
| :--- | :--- | :--- | :--- | :--- |
| Tier 0 (VBF interpreter) / Tier 1 (baseline JIT) | first evaluation of the usage site | inline-cache slot holds `HookChain*` (null = none) | one load + not-taken branch | COMPUTE |
| Tier 2 (template JIT) | at site compilation | patchable 5-byte nop (x86-64) / `nop` (AArch64), rewritten to a call on attach | 0 instructions retired (nop) | COMPUTE; the patch itself is a W^X flip, see [`interpreter-engine.md`](interpreter-engine.md) Section 12 |
| Tier 3 (`$release` AOT/optimizing JIT) | compile time, only for symbols marked hookable | direct call to a generated wrapper; unmarked symbols are never instrumented | none (symbol has no probe) | COMPUTE |
| Runtime attach/detach | `register_*` / `RemovableHandle.remove()` | publishes a new immutable `HookChain` with one release store; the old chain is retired through EBR | n/a | COMPUTE; no gate, readers never block |

Every `$@` binding is *additive*: a decorated site is semantically the undecorated definition plus a chain of observers/wrappers, so removing all hooks restores the exact original machine code path (verified by the determinism test below). A hook that raises is isolated according to `HookErrorPolicy` of [`std-hooks-library.md`](../std/core/std-hooks-library.md) and never corrupts the decorated function.

```vetra
$test: "hook_attach_detach_is_semantics_preserving" {
    $fn:"square"(i64 x) -> i64 { $ret x * x; }

    $var: u64 calls <- 0u64;
    $var: RemovableHandle h <- register_fn_hook("square", FnHookPoint::PreCall,
        $lambda(ctx, args): calls <- calls + 1u64; $ret None, HookPriority { level: 0 })?;
    assert_eq(square(12I64), 144I64);
    assert_eq(calls, 1u64);

    h.remove();
    assert_eq(square(12I64), 144I64);                 # chain retired, fast path restored
    assert_eq(calls, 1u64);                           # hook no longer runs
}

$bench: "hook_probe_overhead" {
    $measure: ["ipc", "branch_misses", "ns_per_call"];
    # Compare the same loop with active_count == 0 and with one PreCall hook attached.
    $iter: square(7I64);
}
```

Upstream parity: CPython `sys.monitoring` (PEP 669) and `sys.settrace`, JVMTI `MethodEntry`/`MethodExit` events and JFR, V8 inspector/`async_hooks`, Linux `ftrace`/`kprobes` (patchable nop at function entry, exactly the Tier-2 scheme above), and DynamoRIO/Pin binary instrumentation. Vetra differs by making the *no-hook* state free in compiled code and by publishing chains with EBR instead of a global lock.

---

# 15. UNIVERSAL CODE-SEGMENT HOOK DISPATCH (`$std::hooks`)

The Execution Engine integrates [`std-hooks-library.md`](../std/core/std-hooks-library.md) (`$std::hooks`) across every runtime segment with a branch-predicted `fastpath_bypass` (zero overhead when `active_count == 0`):
- **Functions & Loops**: `FnHookPoint` (`PreCall`, `PostCall`, `AroundCall`, `OnReturn`, `OnRaise`) and `ControlFlowHookPoint` (`PreIter`, `PostIter`, `OnBreak`, `OnContinue`, `OnBranchSelect`, `OnMatchArm`).
- **Variables, Containers & `$vmem` Slabs**: `DataSlabHookPoint` (`OnRead`, `OnWrite`, `OnMutate`, `OnMove`, `OnDrop`, `OnPageMigrate`, `OnQuantDequant`).
- **`$stmac`, `$pl` & `$tc` Async**: `ObjectStateHookPoint` (`PreTransition`, `PostTransition`), `PipelineHookPoint` (`PreStage`, `PostStage`), and `AsyncRuntimeHookPoint` (`OnTcAdvance`, `OnEbrReclaim`) executing lock-free on `$async_shadow_ring`.

## 15.1 Probe Dispatch Contract

| Aspect | Rule |
| :--- | :--- |
| Dispatch order | by `HookPriority.level` descending, ties by registration order; `AroundCall` hooks nest outermost-first |
| Re-entrancy | a hook that triggers its own probe is suppressed (per-routine `in_hook` flag); cross-hook recursion depth is bounded by `HookDispatchPolicy.max_depth` |
| Execution class | `Mode::Sync` callbacks run inline (COMPUTE, must not park); `Mode::Async` callbacks are enqueued on the `$async_shadow_ring` and complete via `$intr_cycle` (ASYNC); no hook dispatch is a SYNC-GATE |
| Memory | the ring lives in `$tier0_cache` (spill to `$tier2_dram`); events are 64-byte records with `tc_coord` and `got_epoch` |
| Failure | ring full -> `drop_oldest` or `block_producer` per policy; a blocked producer parks only that routine (`ERR_EXEC_POOL_SATURATED` is not used for hooks) |
| Determinism | hook order and the `tc_coord` stamp are deterministic under `$deterministic` replay ([`debug-engine.md`](debug-engine.md)) |

```vetra
$test: "slab_write_hook_sees_every_store" {
    $own Buffer[u32] buf <- vmem_alloc[u32](16usize, $tier2_dram, 64)?;
    $var: u64 writes <- 0u64;
    $var: RemovableHandle h <- register_slab_watch_hook(&buf, DataSlabHookPoint::OnWrite,
        $lambda(ctx, view): writes <- writes + 1u64, HookPriority { level: 0 })?;
    $var: usize i <- 0usize;
    while (i < 16usize) { buf[i] <- i as u32; i <- i + 1usize; }
    assert_eq(writes, 16u64);
    h.remove();
}
```

> **PENDING CONVENTION (R2-AFIX-02)**: the argument shape of `register_slab_watch_hook` and the hook callbacks are written as `$lambda(ctx, args): ...` per owner decision R3-4 (`struct,classes-and-functions.md` Section 30.1); the argument shape follows the proposed forms in [`std-hooks-library.md`](../std/core/std-hooks-library.md).

Upstream parity: CPython `sys.monitoring` events (`PY_START`, `LINE`, `BRANCH`, `RAISE`) map to `PreCall`/`OnBranchSelect`/`OnRaise`; JVMTI `FieldModification` watches map to `OnWrite` slab watches (but are per-slab, not per-field, and hardware-assisted via MPK/`DR0..DR3` where available); V8 `Debugger.setBreakpoint` maps to `AroundCall` with the debugger of [`debug-engine.md`](debug-engine.md).


---

# 16. HYPER-ASYNC RUNTIME WITH MINIMAL INTERNAL/BACKEND SYNCHRONOUS GATES, RING-0 `__pipeline__`, MULTI-STEP LOOKAHEAD, ADAPTIVE RATE LIMITING, ELASTIC WORKER POOLS & CATASTROPHIC SYNCHRONOUS FALLBACK

Vetra is architected as a **Hyper-Async Runtime with Minimal Internal/Backend Synchronous Gates**. Running literally every low-level operation asynchronously breaks hardware trap semantics, Ring-0 capability checks, and memory/TLB invariants. Accordingly, **only** required, necessary, and important Vetra-internal and backend-necessary tasks execute synchronously—solely where asynchronous deferral would corrupt state, race hardware interrupts, or destabilize recovery. **Everything else**—user-space routines, CPU/GPU/MPU kernel dispatches, memory tier migrations, lookahead pre-staging, bottom-half interrupt handlers, and storage/network I/O—executes **asynchronously via hardware/software interrupts (`$intr`, `$intr_cycle`) and non-blocking calls (`$async`, `$handle[T]`)** for super hyperspeed, memory safety, and stability.

## 16.1 Non-Blocking Async Instruction & Fetch Model (With Minimal Sync Gates)
- **Non-Blocking Dispatch**: Every user-space instruction dispatch, compute kernel launch, and I/O request returns an asynchronous execution handle (`$handle[T]`) immediately without thread sleep or busy-wait stalls; only internal/backend gate commits (such as Ring-0 waitlist slot CAS and trap vector acks) execute synchronously.
- **Zero-Wait Memory Hierarchy**: Cache misses and cross-tier memory transfers do not stall execution units. The runtime immediately switches to independent fiber contexts while streaming the requested data asynchronously in the background via DMA completion interrupts.

## 16.2 Ring-0 Privileged Internal Waitlist Pipeline (`__pipeline__`)
When intense concurrency surges occur, Vetra maintains an internal, privileged supervisor pipeline: **`__pipeline__`**.
- **Ring-0 Supervisory Isolation**: `__pipeline__` operates on **Ring 0** (bare-metal supervisor privilege). It is **strictly distinct from physical CPU/GPU silicon pipelines**, and **strictly distinct from userland `$pl` (standard pipelines) and `$ppl` (differentiable neural pipelines)**.
- **Waitlist Semantics**: Holds all asynchronous instructions that must wait until predecessor instructions or prerequisite memory stages complete.
- **Scheduling Policy**: Dispatched strictly on a **Priority-Based First-Come-First-Executed (PB-FCFE)** basis. Higher priority tiers take immediate precedence; within the same priority tier, strict FIFO arrival order is enforced.

## 16.3 Asynchronous Multi-Step Lookahead Predictive Staging (`$spec_predict`)
- **$K$-Step Forward Anticipation**: An internal sliding window predicts the next $K$ execution steps (branch trajectories, kernel invocations, and memory access patterns).
- **MPU / GPU / CPU Pipeline Pre-Arming**: Systolic matrix tiles, GPU warps, and CPU vector ALUs are pre-configured, tiled, and pre-armed ahead of time.
- **Zero-Loss Near-Miss Locality Retention**: If execution branches slightly away from the exact prediction, spatial and mathematical locality ensures that pre-staged memory blocks and pre-armed pipeline tiles are repurposed with near-zero flush overhead—ensuring predictive pre-staging is **never a net loss**.

## 16.4 Self-Sustaining Asynchronous Kernel Rate Limiter (`$rate_limiter`)
- An autonomous micro-architectural rate limiter prevents CPU/GPU queue exhaustion and thermal throttling.
- Dynamic token-bucket algorithms track hardware queue depths and memory bandwidth pressure to throttle or admit kernel dispatches without blocking threads.

## 16.5 Elastic Async Worker Pools, Load Balancing & Graceful Termination
- **Dynamic Auto-Scaling**: Worker pools expand dynamically during traffic surges to absorb load without dropping requests.
- **Internal Async Load Balancer**: Distributes tasks evenly across available CPU cores, NUMA nodes, and GPU SMs using lock-free work-stealing.
- **Async Graceful Termination**: When traffic stabilizes below low watermarks, worker pools gracefully drain in-flight handles and terminate idle workers down to baseline capacity.

## 16.6 Traffic Controller OS-Fairness & Priority-Based Giveaway (`$traffic_controller`)
- Vetra scheduling **never chokes, starves, or freezes host OS processes, background system tasks, or external applications**.
- When host OS or external high-priority tasks require resources, Vetra automatically yields execution slices and throttles internal pipelines via cooperative preemption until OS pressure subsides.

## 16.7 Vetra Internal Interrupt Cycles (`$intr_cycle`)
- All asynchronous completions, lookahead validations, and pipeline advancements are driven by Vetra's internal interrupt cycles:
  - **Top-Half ISR (`$noexcept`)**: Zero-heap event trapping into cache-aligned SPSC lock-free ring buffers.
  - **Bottom-Half Workers (`$nano_routine` / `$micro_routine`)**: Priority-driven event drain and continuation dispatch with sub-nanosecond latency.

## 16.8 Catastrophic Failure Recovery & Deterministic Synchronous Fallback
- If a fatal hardware fault, unrecoverable bus error, or interrupt storm occurs, the runtime **never crashes or halts ungracefully**.
- The interrupt supervisor triggers a **deterministic synchronous fallback mode**: pauses async pipelines, flushes DMA queues, checkpoints state, and serializes execution in lock-step mode until stability is restored.

## 16.9 Universal Asynchronous Interrupt Coordinator State Machine (`$stmac`)

```vetra
# Explicit Structs for Each Individual FSM State (E4001 compliance)
$struct: $state_async_idle {
    $field: timestamp: u64
}

$struct: $state_async_pipeline_waitlist {
    $field: queued_instruction_id: u64,
    $field: priority_tier: u8,
    $field: waitlist_depth: u32,
    $field: predecessor_handle_id: u64
}

$struct: $state_async_lookahead_predicting {
    $field: current_pc: u64,
    $field: lookahead_steps: u32,
    $field: predicted_target_branch: u64
}

$struct: $state_async_pipeline_prearmed {
    $field: mpu_tile_id: u32,
    $field: gpu_warp_mask: u64,
    $field: memory_prestage_bytes: u64
}

$struct: $state_async_rate_limited {
    $field: queue_depth: u32,
    $field: backpressure_tokens: u32,
    $field: throttle_duration_ns: u64
}

$struct: $state_async_worker_scaling {
    $field: current_workers: u32,
    $field: target_workers: u32,
    $field: is_scaling_up: bool
}

$struct: $state_async_os_giveaway_yielding {
    $field: os_pressure_level: u8,
    $field: yielded_time_slices: u32
}

$struct: $state_async_dispatched {
    $field: handle_id: u64,
    # target_device: 0 = CPU, 1 = GPU, 2 = MPU, 3 = DMA, 4 = Storage
    $field: target_device: u8
}

$struct: $state_async_in_flight {
    $field: handle_id: u64,
    $field: hardware_queue_slot: u32,
    $field: speculative_epoch: u64
}

$struct: $state_async_intr_top_half {
    $field: irq_vector: u32,
    $field: raw_status_bits: u64
}

$struct: $state_async_intr_bottom_half {
    $field: irq_vector: u32,
    $field: continuation_fn_ptr: u64,
    $field: execution_tier: u8
}

$struct: $state_async_near_miss_repurposed {
    $field: repurposed_bytes: u64,
    $field: pipeline_reuse_factor: f32
}

$struct: $state_async_completed {
    $field: handle_id: u64,
    $field: latency_cycles: u64
}

$struct: $state_async_catastrophic_fault {
    $field: fault_code: u32,
    $field: failing_pc: u64,
    $field: hardware_error_reg: u64
}

$struct: $state_async_sync_fallback {
    $field: fallback_epoch: u64,
    $field: drained_handles_count: u32,
    $field: lock_step_active: bool
}

# Formal State Machine Orchestrating the Asynchronous Lifecycle
$stmac: UniversalAsyncInterruptCoordinatorFSM {
    $states: [
        $state_async_idle,
        $state_async_pipeline_waitlist,
        $state_async_lookahead_predicting,
        $state_async_pipeline_prearmed,
        $state_async_rate_limited,
        $state_async_worker_scaling,
        $state_async_os_giveaway_yielding,
        $state_async_dispatched,
        $state_async_in_flight,
        $state_async_intr_top_half,
        $state_async_intr_bottom_half,
        $state_async_near_miss_repurposed,
        $state_async_completed,
        $state_async_catastrophic_fault,
        $state_async_sync_fallback
    ]

    $transition: ($state_async_idle -> $state_async_pipeline_waitlist) on "enqueue_surge"
    $transition: ($state_async_pipeline_waitlist -> $state_async_lookahead_predicting) on "predecessor_done"
    $transition: ($state_async_lookahead_predicting -> $state_async_pipeline_prearmed) on "lookahead_armed"
    $transition: ($state_async_pipeline_prearmed -> $state_async_rate_limited) on "backpressure_high"
    $transition: ($state_async_pipeline_prearmed -> $state_async_dispatched) on "tokens_available"
    $transition: ($state_async_rate_limited -> $state_async_dispatched) on "tokens_replenished"
    $transition: ($state_async_dispatched -> $state_async_in_flight) on "hardware_accept"
    $transition: ($state_async_in_flight -> $state_async_os_giveaway_yielding) on "os_pressure_detected"
    $transition: ($state_async_os_giveaway_yielding -> $state_async_in_flight) on "os_pressure_eased"
    $transition: ($state_async_in_flight -> $state_async_intr_top_half) on "hardware_irq_fired"
    $transition: ($state_async_intr_top_half -> $state_async_intr_bottom_half) on "drain_ring_event"
    $transition: ($state_async_intr_bottom_half -> $state_async_near_miss_repurposed) on "branch_diverged_adjacent"
    $transition: ($state_async_intr_bottom_half -> $state_async_completed) on "exact_completion"
    $transition: ($state_async_near_miss_repurposed -> $state_async_completed) on "reused_completion"
    $transition: ($state_async_in_flight -> $state_async_catastrophic_fault) on "unrecoverable_hardware_trap"
    $transition: ($state_async_catastrophic_fault -> $state_async_sync_fallback) on "engage_synchronous_recovery"
    $transition: ($state_async_sync_fallback -> $state_async_idle) on "system_stabilized"
}
```

## 16.10 Synchronous Gates vs. Asynchronous Interrupt & Call Pipeline

| Execution Path | Classification | Mechanism | Purpose & Invariant |
| :--- | :--- | :--- | :--- |
| Top-half hardware/software ISR vector acknowledgment | **Sync Gate (Vetra-Internal)** | `$intr` `$noexcept` top-half | Acknowledges IRQ/trap vector and appends event to cache-aligned SPSC ring without heap allocation or preemption race |
| Ring-0 `__pipeline__` waitlist slot commit | **Sync Gate (Backend-Necessary)** | Atomic `cmpxchg16b` / `ldaxp` | Serializes dependency-slot reservation so predecessor-successor DAG edges never tear |
| Memory fence & TLB/MMIO commit barrier | **Sync Gate (Backend-Necessary)** | `mfence` / `dsb sy` | Guarantees hardware visibility before device doorbell write or page-table swap |
| Catastrophic fault freeze & checkpoint flush | **Sync Gate (Vetra-Internal)** | `$boot_hot_ckpt_zone` lock-step | Pauses async dispatch and flushes in-flight state on unrecoverable bus/ECC fault |
| Bottom-half event drain & continuation dispatch | **Async Interrupt (`$intr_cycle`)** | `$nano_routine` / `$micro_routine` | Drains SPSC ring and resumes continuations with sub-nanosecond latency |
| User compute, kernel launches & I/O | **Async Call (`$async`, `$handle[T]`)** | `$tc` + Chase-Lev deque | Non-blocking dispatch returning `$handle[T]`; zero thread parking |
| `$spec_predict` lookahead, `$rate_limiter` & worker scaling | **Async Background** | `$intr_cycle` periodic tick | Pre-arms tiles, adjusts token buckets, and scales worker pools without stalling active fibers |

### Pure-Vetra Sync-Gate + Async-Interrupt Pipeline Example

```vetra
$struct: $exec_gate_token {
    $field: slot_id: u64,
    $field: epoch: u64
}

$fn:"dispatch_with_internal_sync_gate"(u64 task_id, u64 pred_handle) -> $handle[u64] {
    # 1. Minimal Backend-Necessary Sync Gate: atomic Ring-0 waitlist slot commit.
    #    User code never names the Ring-0 pipeline dunder; the typed $std::runtime entry point
    #    performs the privileged transition and the cmpxchg16b / ldaxp+stlxp commit.
    $var: $exec_gate_token gate <- $std::runtime::pipeline_commit_slot_sync(task_id, pred_handle);

    # 2. Everything else runs asynchronously via $async + $intr_cycle completion
    $handle: "h_exec" <- $async $fn:"run_async_stage"($exec_gate_token g) -> u64 {
        $var: u64 res <- $intr_cycle.await_completion(g.slot_id, g.epoch);
        $ret res;
    }(gate);

    $ret "h_exec";
}
```

### Failure & Stability Invariants
- **Bounded Sync Duration**: Every Vetra-internal synchronous gate is strictly $O(1)$, non-allocating, and bounded to sub-microsecond hardware primitives; no user callback or I/O wait may ever execute inside a synchronous gate.
- **No Unhandled Interrupt Storms**: If `$intr_cycle` ring saturation exceeds watermark thresholds, `$rate_limiter` throttles new `$async` admissions while the top-half sync gate preserves existing completions.
- **Deterministic Recovery**: Catastrophic hardware traps engage `$state_async_sync_fallback` atomically, draining active DMA rings before returning control to the Hyper-Async scheduler.


---

# 17. RUNTIME API REFERENCE (`$std::runtime`, `ENG-API-SIG`)

> **Convention (`ENG-API-SIG`)**: Engine driver APIs are exported under the canonical `$std::compiler`, `$std::vmem`, `$std::runtime`, `$std::debug`, and `$std::testing` module paths defined in [`modules-and-package-manager.md`](../conventions/modules-and-package-manager.md). Everything in this section lives in `$std::runtime` unless stated otherwise. User code never touches `__pipeline__`, `__stackpointer__`, `__vetragot__`, `__addr_trans_table__`, `__addr_ref_table__` or any `__exec_*__` / `__tc_*__` / `__hw_*__` dunder (E0801-E0808); it reaches the same machinery only through the typed entry points below, which perform the Ring-0 transition on the caller's behalf.

## 17.1 Execution-Class Ledger (Every Blocking-Looking API)

Hyper-Async rule: an API is `ASYNC` (returns `$handle[T]` or parks only the calling routine, completing through `$intr` / `$intr_cycle`) unless it is one of the minimal Vetra-internal/backend gates. The complete list of `SYNC-GATE`s inside the Execution Engine is closed; anything not in the second table is `ASYNC`.

| API / mechanism | Class | What actually happens | Why a gate is (not) needed |
| :--- | :---: | :--- | :--- |
| `~> $routine:"f"(...)` / `spawn_routine` | `ASYNC` | pushes a `$routine` onto the local Chase-Lev deque (or `$p0` ring for `$nano_routine`), returns `$handle[T]` | enqueue is lock-free and wait-free for the owner |
| `await h` / `join` | `ASYNC` | parks the calling routine, never the OS thread; resumed by the completion continuation | |
| `$chan` `send` / `recv` | `ASYNC` | bounded: parks the routine when full/empty; unbounded send never parks | |
| `$select` | `ASYNC` | registers on every arm, first ready arm wins | |
| `sleep`, `Deadline`, timers | `ASYNC` | hierarchical timer wheel; expiry fires an `$intr_cycle` tick | |
| `page_migrate`, `$dfrag`, `$gc` | `ASYNC` | background DMA / compaction, `$handle[uint64]` | only the translation-table commit step is a gate (below) |
| `checkpoint_now` | `ASYNC` | captures dirty delta, compresses, seals, overwrites the inactive slot | only the final superblock flip is a gate |
| `shutdown` | `ASYNC` | ordered drain (Section 17.8) | |
| `foreign_call` (`$translate: true`) | `ASYNC` | trampoline dispatch on a carrier thread, completion via `$intr` | the foreign function may block; the carrier is replaced (Section 8.4) |
| `intr(code)` software trap | `ASYNC` for the handler's bottom half | the vector acknowledgement itself is the gate below | |
| `en intr` / `dis-en intr` | local instruction (`sti`/`cli`, `msr daifclr/daifset`) | no scheduling effect | bounded critical section only: the compiler rejects `$await`, `$select`, unbounded loops and non-`@noyield` calls inside the region (`E_CRITICAL_SECTION_SUSPEND`, `E3000`-range) |

| `SYNC-GATE` (closed list) | Mechanism | Bound |
| :--- | :--- | :--- |
| Top-half ISR vector acknowledgement + SPSC ring append | `$intr` `$noexcept` top half | O(1), no allocation, `< 50 ns` |
| Atomic `__pipeline__` waitlist slot commit | `lock cmpxchg16b` (x86-64) / `ldaxp`+`stlxp` or `casp` (AArch64) | one 128-bit CAS, `< 100 ns` |
| TLB / page-table commit for a relocation | `__addr_trans_table__` entry swap + `invlpg` / `tlbi` + shootdown IPI | per page, bounded by IPI round trip |
| Capability / ECC trap | `#MC`/`SError`/MPK fault entry | handler is non-allocating |
| Constant-time zeroization of secret tiers | `$const_time` wipe of `$tier1_secure_sram` regions | bounded by region size, no data-dependent branch |
| Strict durability fence | `FUA` + `fsync`-class barrier on `$boot_hot_ckpt_zone` (and `O_DIRECT` WAL tails of other engines) | one device flush |
| Checkpoint superblock flip | single 8 B atomic store + flush of the ping-pong pointer | O(1) |

## 17.2 Routines, Spawn & Join

The four routine scales of Section 12 are spawned with the `~>` operator (or `$spawn`), which is `ASYNC`:

| Scale | Stack | Spawn cost target | May block | Typical use |
| :--- | :--- | :--- | :---: | :--- |
| `$routine` | `2`-`8 KiB` growable segmented stack (guard page, doubling up to `$max_stack`, default `1 MiB`) | `< 200 ns` | yes (parks) | request handlers, tasks |
| `$micro_routine` | `128`-`512 B` stackless `$struct` state | `< 80 ns` | only through declared `$await` points | continuations of `$netpoller` events |
| `$nano_routine` | `0 B`, register window | `< 30 ns` | no | `$p0` hazard bypass, ISR bottom halves |
| `$pico_routine` | SIMD mask | `< 50 ns` spawn + switch | no | lane-level SIME work |

```vetra
# Spawn options and the typed handle API (prototypes)
$enum: RoutineScale : u8 { Routine, Micro, Nano, Pico }

$struct: SpawnOpts {
    $field: scale: RoutineScale;
    $field: priority: u8;                 # 0 = $p0 (preemptive), 1 = $p1, 2 = $p2
    $field: affinity: Option[u32];        # $pu handle id; None = scheduler decides
    $field: stack_max_bytes: u32;         # $routine only, default 1048576
    $field: deadline: Option[Deadline];
    $field: cancel: Option[CancelToken];
    $field: detached: bool;               # true: handle drop does not cancel
}

$fn:"spawn_routine"[T](SpawnOpts opts, $fn() -> T body) -> Result[$handle[T], ExecEngineError];   # ASYNC
$fn:"handle_cancel"[T](&$handle[T] h) -> void;                    # ASYNC, cooperative; happens-before is_cancelled()==true
$fn:"handle_is_done"[T](&$handle[T] h) -> bool;                   # pure-local atomic load (Acquire)
$fn:"yield_now"() -> void;                                        # $yield, cooperative reschedule point
```

- **Ownership**: a `$handle[T]` owns the result slot; dropping a non-`detached` handle requests cancellation (structured concurrency) and the runtime waits (asynchronously, inside the owner's drop continuation) for the child to reach a safe-point.
- **Failure**: `ERR_EXEC_POOL_SATURATED` is retryable (`$tc` high watermark reached with `$action: pause`/`drop`); `ERR_EXEC_SHUTDOWN_IN_PROGRESS` is terminal; `ERR_EXEC_SPAWN_BLOCKED_IN_GATE` is a programming error (spawning from inside a `$noexcept` top half).
- **Panics/traps**: an unhandled trap inside a routine terminates only that routine (`ERR_EXEC_TRAP_UNHANDLED` stored in the handle) unless it is `#MC`-class (Section 5.10).
- **Determinism**: under `$test_concurrent` with seed `s`, spawn order, steal victim choice (`__exec_steal__` PRNG stream) and timer tick alignment are a pure function of `s`.

## 17.3 Channels, Select, Deadlines & Cancellation

| Operation | Signature | Class | Complexity | Notes |
| :--- | :--- | :---: | :---: | :--- |
| create | `$chan[T, cap: N]` | local | `O(N)` slab in `$tier2_dram` | `cap: 0` = rendezvous; backing store `$chan_ring` (Vyukov MPMC) |
| `send` | `ch.send(v) -> Result[$void, ChannelError]` | `ASYNC` | `O(1)` uncontended, `< 100 ns` | parks routine when full; `Err` when closed |
| `try_send` | `ch.try_send(v) -> Result[$void, ChannelError]` | local | `O(1)` | never parks |
| `recv` | `ch.recv() -> Option[T]` | `ASYNC` | `O(1)` | `None` after close and drain |
| `close` | `ch.close()` | local | `O(1)` + wake all waiters | idempotent |
| `$select` | arms over `recv`/`send`/`Deadline`/`CancelToken` | `ASYNC` | `O(arms)` | uniform-random choice among ready arms (seeded from the routine id under `$deterministic`) |
| deadline | `Deadline::after(Duration)` | `ASYNC` completion | `O(1)` timer-wheel insert | expiry yields `TimeoutError` (mapped to `ERR_EXEC_DEADLINE_EXCEEDED` in engine APIs) |
| cancel | `CancelSource::cancel()` | local, wakes waiters | `O(waiters)` | observed at `$await`/`$yield`/loop back-edges every `N` iterations |

Happens-before follows the axioms of [`language-keywords-and-state-machines-reference.md`](../conventions/language-keywords-and-state-machines-reference.md) §15.1 (send happens-before matching receive; the `k`-th receive happens-before the `(k+C)`-th send completes).

## 17.4 Atomics, Fences & ISA Lowering

`atomic[T]` supports `load`, `store`, `swap`, `compare_exchange` (returns `Result[T, T]`), `fetch_add/sub/and/or/xor/min/max` under `MemoryOrder` (`Relaxed`, `Acquire`, `Release`, `AcqRel`, `SeqCst`; `Consume` is an alias of `Acquire`). Supported widths: 8/16/32/64 bit natively, 128 bit where the target has a double-width CAS (`cmpxchg16b`, `casp`, `ldaxp/stlxp`); other widths fall back to the runtime's striped lock table (flagged lint `W_ATOMIC_NOT_LOCK_FREE` (engine lint id, gap `R2-B2-02`)). Compile-time `InvalidMemoryOrder` rejects `load(Release)` and `store(Acquire)`.

| Operation | x86-64 (TSO) | AArch64 (ARMv8.0 baseline) | AArch64 (ARMv8.1 LSE / v8.3 RCpc) | NVIDIA PTX (sm_70+) |
| :--- | :--- | :--- | :--- | :--- |
| `load(Relaxed)` | `mov` | `ldr` | `ldr` | `ld.relaxed.gpu` |
| `load(Acquire)` | `mov` | `ldar` | `ldapr` (RCpc, `FEAT_LRCPC`) | `ld.acquire.gpu` |
| `load(SeqCst)` | `mov` | `ldar` | `ldar` | `fence.sc.gpu; ld.acquire.gpu` |
| `store(Release)` | `mov` | `stlr` | `stlr` | `st.release.gpu` |
| `store(SeqCst)` | `xchg` (implicit lock) | `stlr` (+ `dmb ish` before a later `ldar` is not required: `ldar`/`stlr` are RCsc) | `stlr` | `fence.sc.gpu; st.relaxed.gpu` |
| `swap` | `xchg` | `ldaxr/stlxr` loop | `swpal` | `atom.exch.acq_rel.gpu` |
| `compare_exchange` | `lock cmpxchg` | `ldaxr/stlxr` loop | `casal` | `atom.cas.acq_rel.gpu` |
| `fetch_add` | `lock xadd` | `ldaxr/stlxr` loop | `ldaddal` | `atom.add.acq_rel.gpu` |
| `fetch_and/or/xor` | `lock and/or/xor` (CAS loop if result needed) | loop | `ldclral/ldsetal/ldeoral` | `atom.and/or/xor` |
| 128-bit CAS | `lock cmpxchg16b` | `ldaxp/stlxp` loop | `caspal` | not provided (use two-word ticket) |
| `$fence(Acquire)` | compiler barrier only | `dmb ishld` | `dmb ishld` | `fence.acq_rel.gpu` |
| `$fence(Release)` / `AcqRel` | compiler barrier only | `dmb ish` | `dmb ish` | `fence.acq_rel.gpu` |
| `$fence(SeqCst)` | `mfence` | `dmb ish` | `dmb ish` | `fence.sc.gpu` |
| `$fence(.., System)` | `mfence` (+ `clwb` of dirty lines for DMA producers) | `dsb sy` | `dsb sy` | `fence.sc.sys` |
| pause / spin hint | `pause` | `yield` (or `wfe` in a bounded `Deadline` loop) | same | `nanosleep` |

- Notes: x86-64 forbids split locks (an atomic operand crossing a cache line) via `#AC` split-lock detection; the allocator therefore aligns every `atomic[T]` to `max(size_of(T), 8)` and 128-bit atomics to 16 B. The legacy `membar.cta/gl/sys` spellings in the comparison matrix of Section 10.3 are the pre-Volta names of the PTX `fence.*` forms.
- ARMv8.0 `ldaxr/stlxr` loops can livelock under heavy contention; the lowering inserts bounded exponential backoff (`isb`-free `yield`) after 16 failed attempts. On `FEAT_LSE` hardware the single-instruction forms are always used (selected at load time by `$target_feature`, ID_AA64ISAR0_EL1.Atomic).
- **Execution class**: all atomics and fences are pure-local instructions; the only `SYNC-GATE` is `$fence(.., MemScope::System)` when it must drain a DMA/PCIe write queue.

## 17.5 Worker Pools, `$tc` & `$pu` Control API

```vetra
$struct: PoolStats {
    $field: workers: u32;
    $field: queued: u64;
    $field: steals: u64;
    $field: parked_workers: u32;
    $field: carrier_replacements: u64;    # Section 17.2 / 12.1 handoffs
    $field: p0_depth: u32;
    $field: p1_depth: u32;
    $field: p2_depth: u32;
}

$fn:"pool_resize"(str pool_name, u32 min_workers, u32 max_workers) -> $handle[Result[u32, ExecEngineError]];   # ASYNC
$fn:"pool_stats"(str pool_name) -> Result[PoolStats, ExecEngineError];                       # pure-local snapshot
$fn:"tc_set_qos"(str tc_name, u8 w_p0, u8 w_p1, u8 w_p2) -> Result[$void, ExecEngineError]; # weights must sum to 100
$fn:"tc_set_watermarks"(str tc_name, f32 low, f32 high) -> Result[$void, ExecEngineError];  # 0 < low < high <= 1
$fn:"pu_bind"(str pu_name, u32 handle_id, u64 cpu_mask) -> Result[$void, ExecEngineError];  # strict affinity
$fn:"pipeline_commit_slot_sync"(u64 task_id, u64 pred_handle) -> $exec_gate_token;   # SYNC-GATE: atomic Ring-0 waitlist slot commit (Section 17.1)
```

- `tc_set_qos` rejects weights that do not sum to `100` or make `$p0` weight `0` (`ERR_EXEC_TC_CONFIG_INVALID`). `$p0` is preemptive; `$p1` is weighted fair queueing (stride scheduling, deficit counter `quantum = weight * 1 ms`); `$p2` runs only in slack slices and is promoted after `starvation_bound = 8 * quantum` so it can never starve indefinitely.
- Auto-scaling hysteresis: grow when `queue_fill >= $high_watermark (0.85)` for `3` consecutive `$intr_cycle` ticks; shrink only after `queue_fill <= $low_watermark (0.40)` for `$clone_despawn_cooldown_ms` (default `500 ms`); never below `min_workers`.
- Priority inversion: runtime mutexes use priority inheritance (boost to the highest waiting `$p*`); `$p0` routines must not wait on a `$p2`-owned mutex without a `Deadline`.
- SISE isolation prerequisites (platform note): the engine requests an isolated core set (Linux `isolcpus=` / `nohz_full=` / `rcu_nocbs=`, IRQ affinity steering, `SCHED_FIFO`); when the host refuses, `pu_bind` returns `ERR_EXEC_AFFINITY_DENIED` and the engine degrades the model to `SIME`-compatible soft pinning only if the `$bulk` declares `$allow_soft_pin: true`.

## 17.6 Memory, Tier & Cache Control API

```vetra
$fn:"page_migrate_async"(TierId from, TierId to, u64 pages, MigrateHint hint) -> $handle[Result[u64, ExecEngineError]];  # ASYNC
$fn:"cache_flush_line"(&$buf[u8] region) -> void;       # $clflush / dc civac, local instruction
$fn:"cache_writeback_line"(&$buf[u8] region) -> void;   # $clwb / dc cvac
$fn:"cache_set_cat_mask"(str tenant, u32 way_mask) -> Result[$void, ExecEngineError];   # Intel RDT CBM / AMD QoS / Arm MPAM CPBM
$fn:"gc_collect"(GcMode mode) -> $handle[u64];          # ASYNC, bytes reclaimed
$fn:"dfrag_compact"(str arena_name) -> $handle[Result[u64, ExecEngineError]];   # ASYNC, bytes slid
```

- **`page_migrate_async`**: granule is the hugepage size of the source tier (2 MiB default, 1 GiB when `$page` requests it); migrations to `$tier1_vram` use the copy engines (CUDA async copy / SDMA / Level Zero blit) so SMs never stall; source pages stay valid until the destination translation entry commits (the single `SYNC-GATE` of the operation), after which the old frame is released through epoch-based reclamation. `MigrateHint` is one of `Promote`, `Demote`, `Pin`, `Unpin` (`Pin` forbids further migration; subject to `E8316` allocated-space checks).
- **`cache_set_cat_mask`**: the mask must be contiguous and non-empty (hardware requirement of Intel CAT/AMD QoS bitmasks) and `popcount(mask) >= min_cbm_bits` reported by `CPUID.10H`; `ERR_EXEC_CACHE_QOS_UNSUPPORTED` on CPUs without RDT/MPAM, in which case the request degrades to a no-op with a lint instead of failing a `$bulk` that marked it `$best_effort: true`.
- **`$gc` sweep**: safe-point polling at loop headers and function prologues; roots enumerated from the stack maps; epoch-based reclamation retires frames only after every worker has passed a quiescent state.
- **Zero-copy invariants**: no API in this section ever returns or accepts a physical address; the only handle is the logical `$vmem` coordinate (`E8307` if forged).

## 17.7 Checkpoint & Restore API (Cadence, Cost Model and Defaults)

```vetra
$struct: CheckpointPolicy {
    $field: enable: bool;
    $field: interval_ms: u32;             # default 250, floor 250 (ERR_EXEC_CKPT_INTERVAL_BELOW_FLOOR below it)
    $field: bg_bw_cap_pct: u8;            # default 15, max 25
    $field: fault_retention_sec: u32;     # clamped [1800, 604800]
    $field: delete_on_success: bool;      # default true
    $field: quota_bytes: Option[u64];     # E8317 when the compressed slot cannot fit
}

$fn:"checkpoint_now"(CheckpointPolicy policy) -> $handle[Result[u64, ExecEngineError]];  # ASYNC, bytes written
$fn:"checkpoint_restore"(str task_namespace_id) -> $handle[Result[$void, ExecEngineError]];  # ASYNC
```

**Decision on the default interval (resolves `R2-A6-02`).** The engine default `$ckpt_interval_ms` is **`250 ms`**, and the CLI default `--ckpt-interval` is the same value (the CLI previously said `30 s`; it was changed to agree, see [`vetra-debug-execute-and-checkpoint-cli.md`](../cli/vetra-debug-execute-and-checkpoint-cli.md)). Justification, from the checkpoint design in [`memory-safety.md`](memory-safety.md) §10:

1. **The checkpoint is the recovery point for failures the `PWR_FAIL` flush cannot cover.** The emergency `IST1`/`IST2` flush only has the `5`-`20 ms` capacitor/PLP window and is useless against kernel panic, GPU TDR with a hung DMA ring, `#DF`, or a hard reset. For those, the recovery point objective (RPO) equals the checkpoint interval; `30 s` would silently throw away up to half a minute of work in exactly the cases the feature exists for.
2. **Cost is proportional to the dirty set, not the heap.** Capture is incremental: pages are tracked with the hardware dirty bit (x86 `D`, AArch64 `DBM`) plus the `Origin ± Delta` slabs, so each interval writes only what changed since the previous epoch into the inactive ping-pong half. Compression is applied to that delta only.
3. **Bandwidth is bounded by `bg_bw_cap_pct = 15 %`.** On a `~7 GB/s` NVMe tier that is `~1.0 GB/s`, i.e. `~260 MB` of pre-compression delta per `250 ms` interval, `~790 MB` at the typical `3:1` four-stage ratio. Tasks that dirty more than that per interval are automatically **self-throttled**: if `capture + compress + seal + flush` time exceeds `50 %` of the interval, the next interval becomes `max(interval, 2 * last_cost)` (never below the floor), and a `W_CKPT_BEHIND` lint is emitted; the interval returns to the configured value when cost falls below `25 %`.
4. **Floor = default.** `250 ms` is also the minimum: below it capture would overlap the previous seal and the single-slot (`O(1)` footprint) invariant could not hold. Operators with very large, low-dirty-rate heaps raise it explicitly (`--ckpt-interval=30s` remains valid); nothing in the engine requires `30 s`.

Execution class: `checkpoint_now`/`checkpoint_restore` are `ASYNC`; the superblock flip (one 8 B atomic store followed by a `FUA` flush) and, on clean exit, the `secure_zero` + crypto-shred of the sealing key are the only `SYNC-GATE`s (strict durability fence, constant-time zeroization). Restore verifies the AES-256-GCM tag first; tamper maps to `E8314` (VMEM band), not to an `ExecEngineError`.

## 17.8 Shutdown & Lifecycle

Ordered, all stages `ASYNC` except the final fence:
1. **Stop intake**: `$tc` stops admitting new routines (`ERR_EXEC_SHUTDOWN_IN_PROGRESS` to spawners) and closes `$netpoller` accept paths.
2. **Drain rings**: `$p0` -> `$p1` -> `$p2` until empty or the grace `Deadline` (default `10 s`) expires; expired routines receive cancellation and are given one further quantum.
3. **Join workers**: every `W` reaches a quiescent state; carrier threads exit.
4. **Flush `$vmem`**: dirty write-back to tier 5, `$store` objects synced (the strict durability fence is the one gate).
5. **Run `$drop`** for remaining owners in reverse construction order, then `E8309` containment state is cleared and the checkpoint slot is deleted (`delete_on_success`) or retained (`fault_retention_sec`) depending on the exit status.

Bounded-queue executors (`ThreadPool`) follow the same order locally: set `shutdown` under the queue lock, broadcast to all workers and blocked producers, drain (graceful) or cancel (immediate), join workers, then free the queue; the state is reference-counted so a producer woken by shutdown never touches freed memory (`std-concurrency-library.md` 6.1).

---

# 18. EXECUTION ENGINE ERROR REGISTRY (`ExecEngineError`)

Engine-level APIs of Section 17 report failures through one `$enum`. `$vmem` safety, ECC and checkpoint faults keep their `E83xx` VMEM codes (`E8306`-`E8317`) and `$ppl` / autograd engine faults keep `E6xxx`; `ExecEngineError` carries only scheduler/runtime/bootstrap conditions. Band: `E9440..E9459` inside the toolchain growth block `E9400..E9499` (the block the debug engine already uses for `DebugError`) of [`error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md) §8.2 (registry row pending, see gap `R2-B2-01`).

> **Registry**: `ExecEngineError` -> `E9440..E9459` has its row in §8.12 of the error registry (toolchain growth block `E9400..E9499`, with `DebugError` `E9400..E9439`).
>
> **PENDING CONVENTION (R2-B2-02)**: engine lint ids used in this document (`W_ATOMIC_NOT_LOCK_FREE`, `W_CKPT_BEHIND`, `W_MISE_OUTLIER`, `W_SIME_DIVERGENT`) are not in a convention-defined lint registry.

```vetra
@error_band("E9440..E9459")
$enum: ExecEngineError : u16 {
    ERR_EXEC_BOOT_ARENA_EXHAUSTED,         # E9440: 16 MiB early bump arena overflowed in Phase A
    ERR_EXEC_NUMA_NODE_ABSENT,             # E9441
    ERR_EXEC_AFFINITY_DENIED,              # E9442: host refused pinning / isolation
    ERR_EXEC_POOL_SATURATED,               # E9443: retryable, $tc admission refused
    ERR_EXEC_STACK_OVERFLOW,               # E9444: guard page hit, routine terminated
    ERR_EXEC_SPAWN_BLOCKED_IN_GATE,        # E9445
    ERR_EXEC_TC_CONFIG_INVALID,            # E9446
    ERR_EXEC_MISE_DIVERGENCE,              # E9447: voting disparity beyond tolerance (intr 0xFA)
    ERR_EXEC_TRAP_UNHANDLED,               # E9448
    ERR_EXEC_CKPT_INTERVAL_BELOW_FLOOR,    # E9449
    ERR_EXEC_SHUTDOWN_IN_PROGRESS,         # E9450
    ERR_EXEC_FOREIGN_LIB_LOAD,             # E9451
    ERR_EXEC_GIL_VIOLATION,                # E9452
    ERR_EXEC_DLPACK_MISMATCH,              # E9453: dtype/shape/stride/device mismatch
    ERR_EXEC_PAGE_MIGRATE_REFUSED,         # E9454
    ERR_EXEC_CACHE_QOS_UNSUPPORTED,        # E9455
    ERR_EXEC_DEADLINE_EXCEEDED,            # E9456
    ERR_EXEC_CANCELLED,                    # E9457
    ERR_EXEC_GATE_VIOLATION,               # E9458: a gate refused the operation (nested gate or too many operations)
    ERR_EXEC_VERIFY_FAILED                 # E9459: the image did not pass verification, nothing of it ran
}
```

| Variant | Retryable | Raised by | Typical remedy |
| :--- | :---: | :--- | :--- |
| `ERR_EXEC_POOL_SATURATED` | yes (backoff) | `spawn_routine` | wait for `$tc` hysteresis release (`< 0.40`) or raise `max_workers` |
| `ERR_EXEC_AFFINITY_DENIED` | no | `pu_bind`, SISE start | grant `CAP_SYS_NICE`/isolated CPUs or set `$allow_soft_pin` |
| `ERR_EXEC_MISE_DIVERGENCE` | no (fail-safe) | `$vote` arbiter | actuator holds last-good value; see Section 3.3 |
| `ERR_EXEC_DLPACK_MISMATCH` | no | `<&->` binding | fix dtype/stride/device of the foreign tensor |
| `ERR_EXEC_GATE_VIOLATION` | no | SYNC-GATE commit or claim | do not nest gates; keep a gate within its operation limit |
| `ERR_EXEC_VERIFY_FAILED` | no | verification before execution | rebuild the image; it is never run unverified |
| `ERR_EXEC_DEADLINE_EXCEEDED`, `ERR_EXEC_CANCELLED` | n/a | `$await` with `Deadline` / `CancelToken` | handled by caller; cancellation is not a fault |

---

# 19. WORKED EXAMPLES

## 19.1 Heterogeneous `MIME` Job with Checkpointing, Deadline and Cancellation

```vetra
$fn:"train_step_job"(CancelToken cancel) -> Result[u64, ExecEngineError] {
    $var: CheckpointPolicy ck <- CheckpointPolicy {
        enable: true, interval_ms: 250u32, bg_bw_cap_pct: 15u8,
        fault_retention_sec: 3600u32, delete_on_success: true, quota_bytes: None
    };
    $var: SpawnOpts opts <- SpawnOpts {
        scale: RoutineScale::Routine, priority: 1u8, affinity: None,
        stack_max_bytes: 1048576u32, deadline: Some(Deadline::after(Duration::from_secs(30))),
        cancel: Some(cancel), detached: false
    };
    $var: $handle[Result[u64, ExecEngineError]] ck_h <- checkpoint_now(ck);

    $var: $handle[u64] worker <- spawn_routine(opts, $fn:"run_one_step"() -> u64 {
        # GPU, MPU and CPU lanes cross-fetch the same $vmem handle without cudaMemcpy
        $ret 1u64;
    })?;

    $select {
        case v <- worker:    { $ret Ok(v); }
        case $timeout(Duration::from_secs(30)): { handle_cancel(&worker); $ret Err(ExecEngineError::ERR_EXEC_DEADLINE_EXCEEDED); }
        case _ <- cancel.cancelled(): { handle_cancel(&worker); $ret Err(ExecEngineError::ERR_EXEC_CANCELLED); }
    }
}
```

## 19.2 `MISE` Triple-Modular Redundancy with Fail-Safe Arbitration

The arbiter compares three results with tolerance `0.001` (absolute for `|x| < 1`, relative otherwise). A one-of-three outlier is outvoted and logged (`W_MISE_OUTLIER`); a three-way disagreement raises `intr(0xFA)` and `ERR_EXEC_MISE_DIVERGENCE`, and the `$target` keeps its last-good value (fail-operational) rather than being written.

```vetra
$fn:"vote3"(f64 a, f64 b, f64 c, f64 tol) -> Result[f64, ExecEngineError] {
    $var: f64 ab <- abs(a - b);
    $var: f64 ac <- abs(a - c);
    $var: f64 bc <- abs(b - c);
    if (ab <= tol && ac <= tol) { $ret Ok(a); }
    if (ab <= tol) { $ret Ok((a + b) / 2.0); }
    if (ac <= tol) { $ret Ok((a + c) / 2.0); }
    if (bc <= tol) { $ret Ok((b + c) / 2.0); }
    intr(0xFA);
    $ret Err(ExecEngineError::ERR_EXEC_MISE_DIVERGENCE);
}
```

## 19.3 Bounded Producer/Consumer over `$chan`

```vetra
$fn:"run_pipeline"() -> uint64 {
    $chan[uint64, cap: 64] ch;
    $var: atomic[uint64] total <- 0;

    $handle: "h_prod" <- $async $fn:"producer"() {
        for (uint64 i = 0; i < 100000; i <- i + 1) { ch.send(i); }
        ch.close();
        ack "h_prod";
    };

    $handle: "h_cons" <- $async $fn:"consumer"() {
        while (true) {
            Option[uint64] v = ch.recv();
            match (v) {
                case Some(x): total.fetch_add(x);
                case None: ack "h_cons"; $ret;
            }
        }
    };

    await "h_prod";
    await "h_cons";
    $ret total.load();
}
```

---

# 20. TESTS & BENCHMARKS

```vetra
$test: "exec_chan_no_loss_no_dup" {
    $var: $chan[uint64, cap: 16] ch <- $chan::new();
    $var: $handle[uint64] p <- ~> $routine:"exec_test_producer"(&ch);
    $var: uint64 sum <- 0u64;
    while (true) {
        Option[uint64] v = ch.recv();
        match (v) { case Some(x): sum += x; case None: break; }
    }
    assert_eq(sum, 49995000u64);          # sum 0..9999
    assert_eq(await p, 10000u64);
}

$test: "exec_atomic_sc_store_buffering_forbidden" {
    # SB litmus test with SeqCst: the outcome r1 == 0 && r2 == 0 must never occur
    $var: u32 bad <- 0u32;
    for (i in 0..200000) {
        $var: atomic[u32] x <- 0; $var: atomic[u32] y <- 0;
        $var: $handle[u32] t1 <- ~> $routine:"sb_t1"(&x, &y);
        $var: $handle[u32] t2 <- ~> $routine:"sb_t2"(&x, &y);
        if (await t1 == 0u32 && await t2 == 0u32) { bad += 1u32; }
    }
    assert_eq(bad, 0u32);
}

$test: "exec_checkpoint_interval_floor" {
    $var: CheckpointPolicy p <- CheckpointPolicy { enable: true, interval_ms: 100u32, bg_bw_cap_pct: 15u8,
        fault_retention_sec: 3600u32, delete_on_success: true, quota_bytes: None };
    assert_eq(await checkpoint_now(p), Err(ExecEngineError::ERR_EXEC_CKPT_INTERVAL_BELOW_FLOOR));
}

$test: "exec_tc_qos_weights_must_sum_100" {
    assert_eq(tc_set_qos("tc_core", 60u8, 30u8, 20u8), Err(ExecEngineError::ERR_EXEC_TC_CONFIG_INVALID));
    assert(tc_set_qos("tc_core", 60u8, 30u8, 10u8).is_ok());
}

$bench: "exec_spawn_join_nano"(iterations: 100, warmup: 5) {
    for (i in 0..1000000) { await (~> $nano_routine:"exec_noop"()); }
}

$bench: "exec_chan_pingpong_uncontended"(iterations: 100, warmup: 5) {
    $var: $chan[uint64, cap: 1] ch <- $chan::new();
    for (i in 0..1000000) { ch.send(i as uint64); black_box(ch.recv()); }
}

$bench: "exec_steal_latency_intra_socket"(iterations: 50, warmup: 5) {
    # one producer worker, N-1 idle thieves; metric: ns from push to first steal
    $measure: ["ipc", "stall_cycles", "tc_steal_count"];
}
```

- **Targets**: `$pico_routine` spawn + switch under `50 ns`; `$nano_routine` spawn+join under `30 ns`; steal latency under `1 us` intra-socket and under `5 us` cross-socket; channel send/recv under `100 ns` uncontended; checkpoint capture under `35 %` of the interval at `15 %` bandwidth cap.
- **Chaos/fuzz**: `$test_concurrent` permutations over `$chan` and steal edges; formal `$verify` of the SPSC top-half ring and Chase-Lev deque invariants (no lost/duplicated task, `top <= bottom + 1`); chaos tests injecting interrupts inside critical sections and `$fuzz` over `$tc` configuration structs.

---

# 21. CROSS-LANGUAGE RUNTIME PARITY & MIGRATION

## 21.1 Parity Matrix

| Capability | C | C++ | Python | Rust | Java | Vetra execution engine |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Threads | `pthread_create`, C11 `thrd_create` | `std::thread`, `std::jthread` | `threading.Thread` | `std::thread::spawn` | `Thread` | `$routine` on H-T-W-R workers |
| Lightweight tasks | none | coroutines (`<coroutine>`) | `asyncio` tasks | `async`/tokio tasks | virtual threads (Loom) | `$micro_routine`, `$nano_routine`, `$pico_routine` |
| Structured concurrency | none | P2300 `std::execution` (C++26) | `asyncio.TaskGroup` | `tokio::task::JoinSet`, scoped threads | `StructuredTaskScope` | non-`detached` `$handle[T]` drop-cancels |
| Work stealing | none | TBB | none | rayon | `ForkJoinPool` | Chase-Lev deque (`__exec_steal__`) |
| Channels | none | none (libs) | `queue.Queue` | `mpsc`, crossbeam | `BlockingQueue` | `$chan[T, cap: N]` |
| Select | `poll`/`epoll` | none | `asyncio.wait` | `tokio::select!` | `Selector` | `$select` |
| Atomics + orderings | `<stdatomic.h>` | `std::atomic` | none (GIL) | `std::sync::atomic` | `VarHandle`/`Atomic*` | `atomic[T]` with explicit `MemoryOrder` |
| Mutex/condvar | `pthread_mutex_t`, `pthread_cond_t` | `std::mutex`, `condition_variable` | `Lock`, `Condition` | `Mutex`, `Condvar`, `parking_lot` | `ReentrantLock`, `Condition` | `$std::concurrency` (priority inheritance, `Deadline`) |
| Latch/barrier/semaphore | `pthread_barrier_t`, `sem_t` | `std::latch/barrier/counting_semaphore` | `threading.Barrier`, `Semaphore` | `Barrier`, `tokio::sync::Semaphore` | `CountDownLatch`, `Phaser` | `SyncLatch`, barrier, semaphore (concurrency lib) |
| Thread affinity | `sched_setaffinity` | same | `os.sched_setaffinity` | `core_affinity` | none | `$pu` binding, `pu_bind` |
| Real-time scheduling | `sched_setscheduler(SCHED_FIFO)` | same | `os.sched_setscheduler` | `libc` | none (RTSJ) | `SISE` + isolated core |
| Signals/interrupts | `signal`/`sigaction` | same | `signal` | `signal-hook` | `Signal` (internal) | `intr` dispatcher, critical sections `en`/`dis-en` |
| Exceptions | `setjmp`/`longjmp` | `try/catch` | `try/except` | `Result`/`panic` | `try/catch` | `try/catch/except/error` + `Result[T, E]` |
| Memory ordering model | by arch | `memory_order_*` | n/a | `Ordering::*` | JMM | SC-DRF; TSO on x86-64, weak on AArch64; lowered per Section 17.4 |
| Dynamic loading | `dlopen` | same | `ctypes` | `libloading` | `System.load` | trampoline dispatch (Section 8.1) |
| NUMA control | `libnuma`, `mbind` | same | `numactl` | `hwloc` crate | none | `$mem` `$policy`, `$numa_nodes` |
| Cache partitioning | `resctrl` | same | none | none | none | `$cache_topology` `$cat` |
| Huge pages | `madvise(MADV_HUGEPAGE)`, `MAP_HUGETLB` | same | none | `memmap2` flags | `-XX:+UseLargePages` | `$page` (`2MB`, `1GB`) |
| Memory locking | `mlock` | same | `mlock` via ctypes | `region` crate | none | `$tier1_secure_sram` / `PageLockedBuffer` |
| Garbage collection | none | none (RAII) | refcount + cycle GC (`gc`) | none (ownership) | G1/ZGC/Shenandoah | `$gc` + `$borrow_checker` + `$dfrag` compaction |
| Process checkpoint | CRIU | CRIU | `dill`/CRIU | CRIU | CRaC | single-slot periodic checkpoint (Section 17.7) |

## 21.2 Not Provided (with reason)

| Upstream feature | Reason |
| :--- | :--- |
| Python GIL as a *runtime* lock | Vetra has no GIL; `$gil` controls only the *foreign* CPython bridge (Section 8.2) |
| JVM classloaders, JIT deoptimization, `Unsafe`, JFR | no VM image; native AOT/JIT tiers are specified in [`interpreter-engine.md`](interpreter-engine.md) and [`compilation-engine.md`](compilation-engine.md) |
| `fork()` without `exec` in a multithreaded process | undefined in POSIX beyond async-signal-safe calls; Vetra re-initialises workers lazily in the child (edge case 3 below) |
| Thread cancellation by signal (`pthread_cancel`) | replaced by cooperative `CancelToken`; async cancellation corrupts invariants |
| Thread-local storage as a primary tool | supported (`TPIDR_EL0` / `FS_BASE`), but per-`W` worker-local state is preferred over per-`T` TLS because routines migrate across threads |
| `volatile` as a synchronisation primitive | `atomic[T]` only; `$mmio` for device registers |

## 21.3 Migration Table

| C / C++ / Java / Python / Rust | Vetra |
| :--- | :--- |
| `pthread_create(&t, 0, f, a)` / `std::thread t(f)` / `new Thread(r).start()` / `Thread(target=f).start()` / `thread::spawn(f)` | `~> $routine:"f"(a)` returning `$handle[T]` |
| `pthread_join` / `t.join()` / `future.get()` | `await h` (parks the routine only) |
| `std::mutex`+`lock_guard` / `synchronized` / `with lock:` / `Mutex::lock()` | `Mutex` guard from `$std::concurrency` (RAII `$drop` release) |
| `std::atomic<int>::fetch_add(1, relaxed)` | `x.fetch_add(1, MemoryOrder::Relaxed)` |
| `sched_setaffinity` / `taskset` | `$pu: { $affinity: strict }` or `pu_bind` |
| `mbind` / `numa_alloc_onnode` | `$mem` `$policy: numa_bind(<node>)` |
| `mlockall`, `madvise(MADV_WILLNEED)` | `$page` + `page_migrate_async(.., Promote)` |
| `dlopen`/`dlsym` | `$import: "x.so" as $name { $translate: true }` |
| `setjmp`/`longjmp` | `try`/`catch` with `Result[T, E]`; no non-local jump across frames |
| `atexit` / `Runtime.addShutdownHook` / `atexit.register` | `$defer` in `$main`, `$drop` order in Section 17.8 |

---

# 22. SCHEDULER & RUNTIME CONTRACTS, EDGE CASES

| Property | Guarantee |
| :--- | :--- |
| Fairness | Per-priority-ring FIFO; starvation bounded by the preemption quantum from `__exec_sched__`; `$p2` promoted after `8` quanta |
| Steal protocol | Victim chosen SMT-sibling first, then L3-sibling, then remote NUMA; steal batch size from `__exec_steal__` (default half the victim deque, minimum `1`) |
| Routine switch cost | `$pico_routine` register-only switch (tens of cycles); `$nano_routine` stackless; `$micro_routine` small stack; `$routine` full stack |
| Stack overflow | Guard page; overflow raises a deterministic fault (`ERR_EXEC_STACK_OVERFLOW`) routed to `error` handlers, never silent corruption |
| Blocking calls | Blocking inside a `$micro_routine` must be declared; otherwise the runtime parks the carrier worker and spawns a replacement (bounded by `max_workers`) |
| Shutdown | Ordered: stop intake, drain rings, join workers, flush `$vmem`, run `$drop` for remaining owners (Section 17.8) |
| Determinism | Under `$test_concurrent` with a fixed seed, scheduling decisions are reproducible |
| Memory model | SC-DRF; no UB class for races on non-atomics (provable races are compile errors) |
| Gate bound | every `SYNC-GATE` is `O(1)` and non-allocating (Section 17.1) |

**Edge cases**

1. **Oversubscription** (`routines > workers * cap`): backpressure through `$tc` watermarks; spawn fails with the retryable `ERR_EXEC_POOL_SATURATED` rather than growing without bound.
2. **Priority inversion**: mitigated by priority inheritance on runtime mutexes.
3. **Fork in multithreaded process**: only the forking routine survives in the child; the runtime re-initializes workers lazily and discards the parent's `$netpoller` registrations.
4. **Signal arrival inside a critical section**: deferred until the section exits unless it is non-maskable.
5. **GIL interplay** (`$gil` release/acquire/isolate): releasing while holding a borrowed Python object is a compile-time error in the translational engine.
6. **Clock skew**: monotonic clocks only for timeouts; wall-clock changes never alter deadlines.
7. **Spawn inside a top half**: forbidden (`ERR_EXEC_SPAWN_BLOCKED_IN_GATE`); the top half may only append to its SPSC ring.
8. **Checkpoint during `$dfrag`**: the capture epoch waits for the compaction epoch boundary so relocated objects are never captured half-moved (asynchronously; the interval is merely stretched by the wait).
9. **Cancellation racing completion**: if the routine completes first, `handle_cancel` is a no-op and the value is returned; there is never both a value and a cancellation.

---

# 23. PLATFORM NOTES & CROSS-LINKS

- **Platform**: Linux `futex` (`FUTEX_WAIT_BITSET`/`WAKE`), macOS `os_unfair_lock`/`__ulock_wait`, Windows `WaitOnAddress`/`WakeByAddressSingle` underlie parking; all hidden behind one park/unpark interface. Timers: `timerfd`/`CLOCK_MONOTONIC`, `mach_absolute_time`, `QueryUnbiasedInterruptTime`. Cache QoS: Intel RDT (`resctrl` MSRs `0xC90+`), AMD QoS, Arm MPAM. GPU contexts: CUDA primary context + green contexts, ROCm HIP streams, Level Zero command queues.
- **Benchmarks**: `$bench` with PMU `$measure: ["ipc","stall_cycles","tc_steal_count"]`; scaling curves from 1 to N workers.
## 23.1 Platform Matrix

| Primitive | Linux x86-64 / AArch64 | macOS (Apple silicon) | Windows x64 / ARM64 | Vetra interface |
| :--- | :--- | :--- | :--- | :--- |
| Park / unpark | `futex(FUTEX_WAIT_BITSET\|PRIVATE)` | `__ulock_wait2` | `WaitOnAddress` | `park(addr, expected, deadline)` -> ASYNC wake via `$intr` |
| Monotonic clock | `clock_gettime(CLOCK_MONOTONIC)` / vDSO, `CNTVCT_EL0` | `mach_continuous_time` | `QueryUnbiasedInterruptTimePrecise` | `$tc` time coordinate |
| Thread pinning | `sched_setaffinity`, `isolcpus` | thread affinity tags (hint only; `ERR_EXEC_AFFINITY_DENIED` for hard pins) | `SetThreadGroupAffinity` | `pu_bind` |
| Huge pages | `MAP_HUGETLB`, THP | superpages via `VM_FLAGS_SUPERPAGE_SIZE_2MB` | `MEM_LARGE_PAGES` (needs `SeLockMemoryPrivilege`) | `$vmem` slab flags |
| Stack guard | `mprotect(PROT_NONE)` guard page + `SIGSEGV` on alt stack | same (`sigaltstack`) | `PAGE_GUARD` + vectored handler | `ERR_EXEC_STACK_OVERFLOW` |

## 23.2 Execution-Model Parity (Why Vetra Differs)

| Runtime | Scheduling unit | Blocking model | Vetra analogue |
| :--- | :--- | :--- | :--- |
| JVM (HotSpot) | platform thread; virtual threads (JEP 444) multiplexed on a `ForkJoinPool` carrier | virtual threads unmount on blocking JDK calls, pinned inside `synchronized`/native frames | `$routine` on `$worker_pool`; no pinning concept because no API blocks a worker (ASYNC) |
| CPython | OS thread + GIL (PEP 703 free-threaded build optional) | blocking C calls release the GIL | no GIL; foreign Python is bracketed by `$gil: scoped_release` ([`translational-engine.md`](translational-engine.md)) |
| V8 / Node.js | one isolate per thread, run-to-completion event loop (libuv) | blocking is forbidden by convention; worker threads for CPU | run-to-completion `$stmac` steps plus work stealing across `$worker_pool` lanes |
| Go | goroutine on M:P:G scheduler, async preemption by signal | netpoller parks goroutines | same shape; preemption quantum from `__exec_sched__` |
| Tokio (Rust) | task on a work-stealing multi-thread runtime, cooperative | `block_in_place` escape hatch | none needed; SYNC-GATE is limited to the minimal list of the execution contract |

```vetra
$bench: "scaling_work_stealing" {
    $measure: ["ipc", "stall_cycles", "tc_steal_count"];
    # one run per worker count: 1, 2, 4, 8, 16, 32 (scaling curve)
    $iter: parallel_sum(range_u64(0u64, 100000000u64));
}
```

- **Sealed code (design note)**: when a sealing scope is on, `vetra run`, `vetra exec` and the VRE launcher verify a sealed artifact (checks V1 to V15) before any instruction runs, rematerialize a container built for another OS or CPU through an atomic, journaled transaction inside the seal agent, and execute only the committed artifact **through the descriptor that was verified** (no path is reopened). Long steps are `$handle`s; only the signature gate, the single wrap-opening call and the commit are synchronization points. Off by default. See [`../platform/seal/7-rematerialization-transaction.md`](../platform/seal/7-rematerialization-transaction.md) and [`../platform/seal/6-verification-pipeline-and-error-codes.md`](../platform/seal/6-verification-pipeline-and-error-codes.md) Section 4.
- **Cross-links**: [`debug-engine.md`](debug-engine.md) · [`memory-safety.md`](memory-safety.md) · [`process-and-hardware-control.md`](process-and-hardware-control.md) · [`interpreter-engine.md`](interpreter-engine.md) · [`testing-and-benchmarking.md`](testing-and-benchmarking.md) · [`../cli/vetra-debug-execute-and-checkpoint-cli.md`](../cli/vetra-debug-execute-and-checkpoint-cli.md) · [`../conventions/language-keywords-and-state-machines-reference.md`](../conventions/language-keywords-and-state-machines-reference.md)

---

# 24. COMPLETE `$export`

```vetra
$export: {
    ExecEngineError, RoutineScale, SpawnOpts, PoolStats, CheckpointPolicy,
    EarlyBootstrapAllocator, HardwareHandoverContext, RuntimeBootstrapper,
    pipeline_commit_slot_sync, spawn_routine, handle_cancel, handle_is_done, yield_now,
    pool_resize, pool_stats, tc_set_qos, tc_set_watermarks, pu_bind,
    page_migrate_async, cache_flush_line, cache_writeback_line, cache_set_cat_mask,
    gc_collect, dfrag_compact, checkpoint_now, checkpoint_restore,
    $state_runtime_entry_trapped, $state_runtime_early_alloc_active, $state_runtime_hardware_probed,
    $state_runtime_vmem_mapped, $state_runtime_subsystems_ignited, $state_runtime_main_dispatched,
    $state_async_idle, $state_async_pipeline_waitlist, $state_async_lookahead_predicting,
    $state_async_pipeline_prearmed, $state_async_rate_limited, $state_async_worker_scaling,
    $state_async_os_giveaway_yielding, $state_async_dispatched, $state_async_in_flight,
    $state_async_intr_top_half, $state_async_intr_bottom_half, $state_async_near_miss_repurposed,
    $state_async_completed, $state_async_catastrophic_fault, $state_async_sync_fallback,
    runtime_bootstrap_ignition_fsm, UniversalAsyncInterruptCoordinatorFSM
};
```


---

## ADDENDUM (add-only): UNIFIED COMPUTE AND MEMORY

The Ring-0 `__pipeline__` is the **mechanism** half of a unified async decision layer: it owns the waitlist, PB-FCFE ordering, Tarjan dependency tracking, per-device queues (`q_submit`, `q_compute.<dev>.<n>`, `q_copy.<dev>.<n>`, `q_compile`, `q_done`), packet building (`SUBMIT`, `LAUNCH`, `COPY`, `FENCE`, `EVENT`, `QUERY`, `CANCEL`, `MAP`, `UNMAP`, `HINT`, `COMPILE`, `VERIFY`), completions, backpressure and cancellation; the **policy** half (device, queue, residency) is `__vetragot__`. New sealed entry points `decide`, `route`, `command`, `device_event`, `report` (doc 33 Section 9). Work-item, residency and device machines are `$stmac` v2 (doc 33 Section 6). Workers extend to a device set: CPU work-stealing pool plus GPU submitter workers (doc 32 Section 3). Compile, transfer, launch, completion, error and cancel are all async work items.

Set: [`30`](../platform/vvm/30-unified-compute-and-memory-backend-targets.md) targets · [`31`](../platform/vvm/31-unified-compute-and-memory-model.md) memory · [`32`](../platform/vvm/32-unified-compute-and-memory-scheduler.md) scheduler · [`33`](../platform/vvm/33-unified-compute-and-memory-command-routing.md) commands, state machines, errors `E9900..E9979` (PENDING owner confirmation) · [`34`](../platform/vvm/34-unified-compute-and-memory-worked-example.md) example · [`35`](../platform/vvm/35-unified-compute-and-memory-gaps.md) gaps. Status: DESIGN.
