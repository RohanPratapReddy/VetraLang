# UNIFIED COMPUTE AND MEMORY: WORKED EXAMPLE, ONE TRAINING STEP ON FOUR CONFIGURATIONS

- **NOTE**: Part five of six. A small training step (matmul, activation, loss, autograd, optimizer) from source to VBF to placement to execution, with the command stream, on (a) x86_64 Linux CPU only, (b) Apple Silicon unified memory, (c) Nvidia GPU discrete, (d) mixed CPU workers plus GPU. Packet names from [`33-...`](33-unified-compute-and-memory-command-routing.md) Section 4; rules from [`32-...`](32-unified-compute-and-memory-scheduler.md). **Illustrative**: source syntax is a sketch; sizes are chosen to show decisions, ids are symbolic. Status: DESIGN.

## Table of Contents

1. [Source and VBF](#1-source-and-vbf)
2. [Task Graph and Annotations](#2-task-graph-and-annotations)
3. [Configuration A: x86_64 Linux CPU Only](#3-configuration-a-x86_64-linux-cpu-only)
4. [Configuration B: Apple Silicon Unified Memory](#4-configuration-b-apple-silicon-unified-memory)
5. [Configuration C: Nvidia Discrete GPU](#5-configuration-c-nvidia-discrete-gpu)
6. [Configuration D: CPU Workers Plus GPU](#6-configuration-d-cpu-workers-plus-gpu)
7. [Error and Cancel Walk](#7-error-and-cancel-walk)

---

# 1. Source and VBF

```vetra
$fn: train_step(w: $tensor[f32, 4096, 4096], b: $tensor[f32, 4096], x: $tensor[f32, 256, 4096], y: $tensor[f32, 256, 4096], lr: f32) -> f32 {
    $var: z <- relu(x @ w + b);                 # matmul, bias add, activation
    $var: loss <- mean((z - y) ** 2);           # loss
    $var: g <- $grad(loss, [w, b]);             # autograd (gradient shadow tree, tape)
    sgd_update(w, b, g, lr);                    # optimizer
    $ret loss;
}
```

Compile (VDK, no syntax tree): the streaming front end emits one VBF function record per function (`train_step`, `relu`, `sgd_update`, and the generated backward bodies of the gradient shadow tree compiled asynchronously). Each record has a portable body plus annotations: `matmul` (tensor op tag, shape 256x4096x4096), `elementwise` (bias add, relu, sub, pow), `reduction` (mean), `data_parallel`, `compute_bound` (matmul) and `memory_bound` (elementwise). DCVBF recovery sections hold the portable bodies. Lowered bodies exist for the build's target ids (e.g. `x86_64_linux`, `apple_silicon_macos`, `nvidia_ptx`).

# 2. Task Graph and Annotations

| Node | Op | Class | flops | bytes in |
| :-: | :--- | :--- | :--- | :--- |
| n1 | `mm = x @ w` | matmul, compute_bound | 2x256x4096x4096 = 8.6 G | 4 + 64 MiB |
| n2 | `z = relu(mm + b)` | elementwise, fusable | 1 M | 4 MiB |
| n3 | `loss = mean((z-y)**2)` | elementwise + reduction, fused with n2 | 3 M | 4 MiB |
| n4 | `dz` (backward of n3,n2) | elementwise | 3 M | 8 MiB |
| n5 | `gw = x^T @ dz` | matmul | 8.6 G | |
| n6 | `gb = sum(dz, axis 0)` | reduction | 1 M | |
| n7 | `w -= lr*gw`, `b -= lr*gb` | elementwise, memory_bound | 17 M | 64 MiB |

Fusion: n2+n3 becomes `k_fwd_tail`; n4+n6 become `k_bwd_tail`. Dependencies by versions: n1 -> k_fwd_tail -> k_bwd_tail -> n5, k_bwd_tail -> n7(b part), n5 -> n7(w part).

# 3. Configuration A: x86_64 Linux CPU Only

Device set: `x86_64_linux`, AVX-512 + AMX descriptor, 16 cores, no accelerator. `$tier1_vram` absent.

Decisions: all nodes `cpu_task` on `q_cpu.node0`; matmuls become tile tasks (AMX 16x16x32 bf16 tiles or AVX-512 8x32 f32 micro-kernels, block sizes from `$tier0_cache`); n1 splits into 16 row-block tasks (one per worker); elementwise nodes fused and parallelized over the same row blocks; no copies.

Command stream (abridged):

```
SUBMIT graph=g1 nnodes=7
LAUNCH w=101 fn=mm_tile        grid=[16,1,1] args=(x,w,mm)           # 16 tile tasks, work-stealing
LAUNCH w=102 fn=k_fwd_tail     grid=[16,1,1] deps=[101]  args=(mm,b,y,z,loss_part)
LAUNCH w=103 fn=reduce_loss    grid=[1,1,1]  deps=[102]
LAUNCH w=104 fn=k_bwd_tail     grid=[16,1,1] deps=[102]
LAUNCH w=105 fn=mm_tile_xt     grid=[16,1,1] deps=[104]  args=(x,dz,gw)
LAUNCH w=106 fn=sgd            grid=[16,1,1] deps=[105,104]
FENCE  f=1 wait=[103,106]  EVENT done
```

Completion: `q_done` gets 6 packets; the future of `train_step` resolves with `loss`. Determinism `reproducible`: the 16 row blocks are always reduced in a fixed tree order.

# 4. Configuration B: Apple Silicon Unified Memory

Device set: `aarch64_macos` CPU row, `apple_amx` (in-core), `apple_agx_metal`, `apple_ane` (excluded: training needs fp32 grads and dynamic ops). `$tier1_vram` aliases `$tier2_dram`; page 16384.

Decisions: n1 and n5 (matmul, compute bound, large) go to `apple_agx_metal` (metallib kernels); fused tails to AGX too (data parallel, 1 M elements, above `gpu_min_elems`); reduction scalar and the tiny `b` update stay on CPU; AMX is used by CPU workers when AGX queue exceeds target depth. **No COPY packets**: residency states stay `host_owned`; the ownership token moves between CPU and AGX with cache maintenance.

```
MAP    ext=w dev=agx   bytes=64MiB  pinned=0     # creates a zero-copy view; no allocation, no copy
HINT   ext=x dev=agx   hint=next_use
LAUNCH w=201 dev=agx q=0 fn=mm_metal   grid=[16,64,1] block=[32,32,1] args=(x:v3,w:v7,mm:v1)
LAUNCH w=202 dev=agx q=0 fn=k_fwd_tail deps=[201]
LAUNCH w=203 dev=cpu fn=reduce_loss    deps=[202]
LAUNCH w=204 dev=agx q=0 fn=k_bwd_tail deps=[202]
LAUNCH w=205 dev=agx q=0 fn=mm_metal_xt deps=[204]
LAUNCH w=206 dev=agx q=0 fn=sgd        deps=[205,204]  # writes w version 8
FENCE  f=2 wait=[203,206]
```

Version check: `w:v7` read by 201 and written as `w:v8` by 206; the CPU view of `w` is invalidated and re-validated at fence f=2 (ownership token back to host).

# 5. Configuration C: Nvidia Discrete GPU

Device set: `x86_64_linux` host (kept for control), `nvidia_ptx` (`sm_80`+, 24 GiB, PCIe 4, copy engine, pinned pool). Residency starts `host_owned` (weights loaded from disk).

Decisions: every node on the GPU; the whole step as a **chain** on one device (locality); parameters and optimizer live on device for the whole run; only `loss` (4 bytes) returns to host.

First step (cold):

```
MAP    ext=w dev=0 tier=vram bytes=64MiB        # device alloc (async)
MAP    ext=b dev=0 ... ; MAP ext=x ...; MAP ext=y ...; MAP ext=act dev=0 ... ; MAP ext=gw ...
COPY   w h2d 64MiB q_copy.0.0 ; COPY x h2d 4MiB ; COPY y h2d 4MiB ; COPY b h2d 16KiB   # w version v7 stays authoritative on host until done
COMPILE fn=mm_tile target=nvidia_ptx isa=sm_80 -> VERIFY module (signature) -> loaded   # only if not cached
LAUNCH w=301 dev=0 q=0 fn=mm_ptx        grid=[32,16,1] block=[128,1,1] shared=49152 deps=[copy_w,copy_x,verify]
LAUNCH w=302 dev=0 q=0 fn=k_fwd_tail    grid=[1024,1,1] block=[256,1,1] deps=[301]   # fused bias+relu+sub+pow+partial mean
LAUNCH w=303 dev=0 q=0 fn=reduce_loss   grid=[1,1,1] block=[1024,1,1] deps=[302]
LAUNCH w=304 dev=0 q=0 fn=k_bwd_tail    grid=[1024,1,1] block=[256,1,1] deps=[302]
LAUNCH w=305 dev=0 q=1 fn=mm_ptx_xt     grid=[32,16,1] block=[128,1,1] deps=[304]   # second stream
LAUNCH w=306 dev=0 q=0 fn=sgd           grid=[8192,1,1] block=[256,1,1] deps=[305,304]
COPY   loss d2h 4B q_copy.0.1 deps=[303]
EVENT  record done
```

Steady state (steps after the first): no `MAP`, no `COPY` of `w`, `b`, activations; only `x`/`y` for the next batch are prefetched by `HINT prefetch` while step N computes; `w` is `device_owned`, host view absent until a checkpoint requests `shared_readonly` (async `COPY d2h`, optionally compressed).

Reproducible mode: matmul tile shape fixed, no float atomics in reductions, one stream order for dependent items.

# 6. Configuration D: Mixed CPU Workers Plus GPU

Device set: 16-core `x86_64_linux` plus `nvidia_ptx` (as C). Workload adds data loading, augmentation and metric logging per step.

Decisions: GPU runs matmuls, fused tails, sgd (data parallel, compute bound); CPU workers run the data pipeline (decode, augment: `control_heavy`, `io`) as many concurrent tasks (one per core, work stealing), tokenization/metrics bookkeeping, checkpoint compression, the scalar loss reduction post-processing and the profile feedback; the next batch is buffered in the **pinned pool** by CPU workers and uploaded by the copy queue while the GPU runs the current step (double buffering). Spill case: if the GPU queue exceeds `d_target` and a CPU core is idle, a small elementwise tail may run on the CPU SIMD path.

```
# per step i on the host side (all async, interleaved by fences)
LAUNCH w=410 dev=cpu grid=[14,1,1] fn=load_augment     args=(batch_i+1 -> pinned_buf[i%2])   # 14 workers
COPY   pinned_buf[i%2] -> x h2d  deps=[410]      q_copy.0.0  lane=1
LAUNCH w=411 dev=0 fn=mm_ptx ...  deps=[copy_x(i), sgd(i-1)]         # GPU steps as in C
LAUNCH w=412 dev=cpu fn=log_metrics deps=[loss_copy(i)] lane=2        # 1 worker
HINT   ext=w hint=compress dev=cpu weight=10   # only when a checkpoint is scheduled
```

Backpressure case: if `load_augment` outruns the GPU, `q_copy.0.0` fills, `E9912` suspends the producer routine; the CPU workers steal to other items (metrics, compression) instead of idling.

# 7. Error and Cancel Walk

| Event | Result |
| :--- | :--- |
| `E9904` on `MAP act` in C | placer demotes `y` and `x` copies, compresses cold optimizer state to host, retries; if still short it tiles `n1` by rows (two half-size launches) |
| device lost during `w=305` | `E9903`; `305` is idempotent (writes only `gw`), re-placed on CPU SIMD path; `w` is intact on host (move-on-completion), the run continues degraded (`E9926` warning) |
| user cancels `train_step` future | `CANCEL subtree`: queued launches removed, running slice finishes, no version bump for `w` (sgd not committed), `E9910` to awaiting routine |
| bad module signature | `VERIFY` yields `E9905`, `LAUNCH w=301` is cancelled by error, the interim CPU path runs the step and the compile result is discarded |

---

# Cross-Links

[`35-unified-compute-and-memory-gaps.md`](35-unified-compute-and-memory-gaps.md) · [`../../engines/tensor-engine.md`](../../engines/tensor-engine.md) · [`../../engines/weights-update-and-backpropagation-engine.md`](../../engines/weights-update-and-backpropagation-engine.md)
