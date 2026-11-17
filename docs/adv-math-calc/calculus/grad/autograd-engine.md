# END-TO-END AUTOGRAD ENGINE SPECIFICATION (`$std::autograd`)

- **NOTE (foundation)**: This specification defines Vetra's runtime **Autograd Engine**, built directly on top of the compile-time **Gradient Shadow Tree (`GST`)** ([`gradient-shadow-tree-engine.md`](./gradient-shadow-tree-engine.md)), the **Gradient Tree** catalog ([`gradient-tree-container.md`](./gradient-tree-container.md)), and the **Weights Update & Backpropagation Engine (`WUBE`)** ([`weights-update-and-backpropagation-engine.md`](../../../engines/weights-update-and-backpropagation-engine.md)).
- **NOTE (end-to-end backward flow & direction vs. GST)**: Whereas **GST** (`gradient-shadow-tree-engine.md`) traverses and matches the AST **bottom-up** (post-order from leaves/inputs up to outputs/returns to compile `GradPlan`s), Vetra's **Autograd Engine** executes **in the opposite direction — strictly backwards (reverse-order / top-down)** from **return values (`$ret`) / model outputs / loss** through every **function (`$fn`), method (`$mtd`), class (`$cls`/`$pcls`), lambda (`$lambda`), and pipeline (`$pl`/`$ppl`)** back to **inputs, arguments (`args`), and `$param` leaves** for model training backpropagation.
- **NOTE (mixed CPU/GPU compute & RAM)**: Unlike PyTorch's single-device-per-tensor autograd model, Vetra's Autograd Engine natively supports **heterogeneous mixed CPU + GPU compute** and **mixed CPU + GPU RAM (`$vmem`)** across **Single-CPU**, **Single-CPU + Single-GPU**, and **Multi-CPU + Multi-GPU Distributed** topologies—including **speed-proportional gradient accumulation** ($m$ CPU accumulations + $n$ GPU accumulations per optimizer step when $\text{speed}_{\text{CPU}} = m \cdot \text{base\_common\_speed}$ and $\text{speed}_{\text{GPU}} = n \cdot \text{base\_common\_speed}$).
- **NOTE (parametric container & dtype contract)**: All differentiable parameters, buffers, and gradient accumulators must belong to Vetra's **9-Member Parametric Training Family** (`$param`, `$pbuf`, `$preg`, `$plist`, `$pdict`, `$pshard`, `$pslice`, `$parray`, `$ppl`; non-parametric targets fail with `E6001`). Per the Vetra dtype contract, parametric containers do **not** use elastic width stretching (precision is fixed at the declared width), **must** support `$vmem` compression/quantization, allow only `int`/`uint`/`float`/`bool` (atomic) + `complex` (non-atomic elementary), and cap element width at **32 bits** by default (`64` bits permitted only via top-of-file Phase-0 env; `> 64` bits forbidden).
- **NOTE (conventions & state machines)**: All code adheres to the **`$xxx`** convention (`$_`, `_$`, `$_..._$`; forward pass is `$fw` invoked via `obj(x)`; eval switch is `$eval` / `.eval()`). Every state in the formal `$stmac` is defined as an individual `$struct: $state_*` (`E4001`).
- **NOTE (execution model & error band)**: Operations follow Vetra's Hyper-Async model (`COMPUTE`, `ASYNC` returning `$handle[T]`, and minimal `SYNC-GATE`s at `__pipeline__` `@param.chg` commit, TLB/page-table commit, and ECC traps). Autograd Engine errors extend WUBE's band in **`E6130`–`E6159`** alongside reserved `E6001`–`E6005`.

---

## Table of Contents

| # | Section | # | Section |
| :-: | :--- | :-: | :--- |
| 1 | Architectural Overview & Position in Vetra | 7 | Higher-Order Gradients, Checkpointing & Custom `$autograd_fn` |
| 2 | End-to-End Backward Flow: Loss → Optimizer → Outputs → Inputs | 8 | Formal Engine State Machine (`$stmac: AutogradEngineFSM`) |
| 3 | Core Data Model (`AutogradContext`, `GradAccumulator`, `AccumQuota`) | 9 | Hyper-Async Execution, Sync Gates & Divergence Recovery |
| 4 | Gradient Accumulation, Loss Scaling, Clipping & Optimizer Step Lifecycle | 10 | `$std::autograd` API Surface & Parity Matrix vs. PyTorch |
| 5 | Mixed CPU/GPU Compute & Mixed `$vmem` RAM (`m : n` Speed-Proportional Engine) | 11 | Error Codes (`E6130`–`E6159`) & Conformance Test Plan |
| 6 | Distributed Multi-CPU + Multi-GPU Autograd & Reduction Topologies | — | — |

---

# 1. ARCHITECTURAL OVERVIEW & POSITION IN VETRA

## 1.1 Relationship to GST, WUBE, `$vmem` & `$tc`

```mermaid
flowchart TB
    SRC["Vetra Source ($ppl / $cls / $fn with $param)"]
    GST["Compile-Time GST (gradient-shadow-tree-engine.md)<br/>Rule Match · Activity Analysis · Residual Minimization · GradPlan"]
    AUTO["Runtime Autograd Engine ($std::autograd — THIS SPEC)<br/>Loss -> Optimizer -> Outputs -> Layers -> Inputs<br/>Mixed CPU+GPU m:n Accumulation · Hooks · Custom VJP · Higher-Order"]
    WUBE["WUBE (weights-update-and-backpropagation-engine.md)<br/>AdamW / Muon / SAM / SophiaG / AGC / GradScaler / @param.chg"]
    VMEM["Unified $vmem ($tier0_cache .. $tier5_storage)<br/>CPU DDR5 ($tier2_dram) + GPU HBM3 ($tier1_vram) + CXL ($tier3_cxl)"]
    TC["Traffic Controller ($tc / $tc_governor)<br/>Work-Stealing · Speed-Proportional m:n Scheduling · Zero-Barrier Cross-Fetch"]

    SRC --> GST --> AUTO --> WUBE
    AUTO <--> VMEM
    AUTO <--> TC
    WUBE <--> VMEM
```

| Layer | Responsibility |
| :--- | :--- |
| **GST (Compile-Time)** | Builds AST-aligned `GstNodeHot` arrays, computes `Varied`/`Useful`/`Active` bitsets, minimizes residuals, colors adjoint slots, and emits `GradPlan`s. |
| **Autograd Engine (Runtime)** | Manages `AutogradContext` (grad mode, graph retention, `create_graph`), executes `GradPlan`s across **mixed CPU + GPU** workers, accumulates micro-batch gradients into `$preg` slots, routes gradients all the way back to **model inputs** (`wrt`), fires backward hooks, and hands normalized gradients to the optimizer. |
| **WUBE (Update Engine)** | Applies curvature/first-order optimizer steps (`AdamW`, `SGD`, `Muon`, `SophiaG`, `SAM`), mixed-precision unscaling, AGC clipping, and atomic `@param.chg` commits via `__pipeline__`. |
| **`$vmem` + `$tc` (Memory & Fabric)** | Provides a single unified 256-bit virtual address space spanning CPU DDR5 (`$tier2_dram`), GPU HBM3 (`$tier1_vram`), CXL 3.0 (`$tier3_cxl`), ZRAM (`$tier4_zram`), and NVMe (`$tier5_storage`), plus speed-proportional scheduling. |

---

# 2. END-TO-END BACKWARD FLOW: LOSS → OPTIMIZER → OUTPUTS → INPUTS

## 2.1 Full Chain Rule Traversal

In a training or sensitivity-analysis step, Vetra's Autograd Engine tracks and differentiates the **entire causal chain**, not only parameter weights:

$$\text{Inputs } x \xrightarrow{\text{Model } f_\theta} \text{Outputs } \hat{y} \xrightarrow{\text{Loss } \mathcal{L}(\hat{y}, y)} \ell \xrightarrow{\text{GradScaler / Weighting}} \tilde{\ell} \xrightarrow{\text{Backward } \nabla} \left(\nabla_\theta \tilde{\ell},\; \nabla_{\hat{y}} \tilde{\ell},\; \nabla_x \tilde{\ell}\right) \xrightarrow{\text{Optimizer } \mathcal{O}} \theta_{t+1}$$

1. **Loss Root (`loss`):**
   - `backward(loss, grad_outputs?, ...)` seeds the root adjoint $\bar{\ell} = \text{grad\_outputs}$ (defaulting to scalar `1.0` for scalar loss; required explicit tensor for non-scalar loss, else `E6131`).
   - If `GradScaler` / mixed-precision loss scaling is active, $\bar{\ell}$ is seeded with `scale_factor` (or `loss * scale_factor` forward) so FP16/BF16/FP8 gradients do not underflow.
2. **Optimizer-Coupled Regularization & Objective Terms:**
   - Weight decay, SAM/ASAM sharpness perturbations (`$_perturbation_scratch`), gradient-penalty terms (e.g., WGAN-GP $\lVert \nabla_x D(x) \rVert_2^2$), and auxiliary losses (MoE load-balancing, KL divergence) are differentiated cleanly through `create_graph = true` when the optimizer or loss itself depends on first-order gradients.
3. **Loss → Model Outputs ($\nabla_{\hat{y}} \ell$):**
   - Computes the exact VJP of the loss node(s) with respect to the model's `$fw` output(s) $\hat{y}$, respecting fused GST leaves (e.g., `Softmax + CrossEntropy -> s - y`) so redundant intermediate tensors are never materialized.
4. **Model Outputs → Intermediate Layers ($\nabla_{h_l} \ell$):**
   - Executes `GradPlan.steps` in **reverse topological order** (or replays the GST 1-bit branch tape + residual stack for dynamic branches/loops).
   - Multi-consumer fan-out (`step.accumulate == 1`) accumulates `+=` into the shared adjoint slot; single-consumer (`0`) overwrites directly.
   - Encountering `@stop_grad` / `no_grad()` halts adjoint flow along that edge without error; encountering an unbroken `Discrete` cut on a required `$param -> loss` path raises `E6003` (`ERR_GRAD_PATH_CUT`).
5. **Hidden Layers → Model Inputs ($\nabla_x \ell$) & Parameter Leaves ($\nabla_\theta \ell$):**
   - Unlike modes that discard input gradients early, if `inputs` (`wrt`) includes model inputs $x$ (or `x.requires_grad == true`), GST's `Active = Varied & Useful` analysis keeps the `x -> loss` region active so **$\nabla_x \ell$ is computed accurately alongside $\nabla_\theta \ell$** (essential for adversarial training, input attribution, Physics-Informed Neural Networks, and chained models).
   - Parameter leaf adjoints accumulate (`@grad.acc`) into `$preg` / `$pbuf` slots ready for `optimizer.step()`.

## 2.2 Selective Differentiation (`wrt` / `inputs`)

- `autograd.backward(tensors, grad_tensors?, retain_graph = false, create_graph = false, inputs?)`
- `autograd.grad(outputs, inputs, grad_outputs?, retain_graph = false, create_graph = false, allow_unused = false)`
  - **`backward`:** Accumulates gradients into leaf `.grad` (`$preg`) buffers (mutating accumulators via `@grad.acc`), returning `void` (or `$handle[void]` in `ASYNC` mode).
  - **`grad`:** Pure functional differentiation returning `$plist[$pbuf]` of gradients with respect to `inputs` **without** mutating leaf `.grad` accumulators.

## 2.3 Reverse Direction vs. GST: Return / Output → Functions & Classes → Inputs / Args

| Engine | Traversal Direction | Purpose | Scope |
| :--- | :--- | :--- | :--- |
| **GST** (`gradient-shadow-tree-engine.md`) | **Bottom-Up** (leaves/inputs → expressions → `$ret`/output) | Compile-time rule matching (`height = 1 + max(child)`), hash-consing, activity analysis, `GradPlan` emission | Static AST / IR compilation |
| **Autograd Engine** (this spec) | **Top-Down / Reverse** (`loss` / `$ret` / outputs → `$fn`/`$cls`/`$mtd`/`$ppl` bodies → `args` / inputs / `$param`) | Runtime backpropagation for model training, propagating $\bar{y} \to \bar{x}$ and $\bar{\theta}$ across every call and layer | Execution across `$fn`, `$cls`, `$mtd`, `$lambda`, `$ppl` |

For every callable and object boundary during backpropagation:
1. **Functions (`$fn`) & Lambdas (`$lambda`):** Seeds the adjoint at `$ret` (the function's return value), walks `GradPlan.steps` in **reverse** statement/expression order, and produces adjoints for every formal **argument (`args` / `kwargs`)** and captured variable.
2. **Classes (`$cls`, `$pcls`, `$chcls`) & Methods (`$mtd`, `$fw`):** Seeds the adjoint at the `$fw` / method output, propagates backwards through internal `$param` / `$plist` / `$pdict` child layers (`$cslf` fields) in reverse call order, accumulates into each `$param` via `@grad.acc`, and returns adjoints to the caller's input arguments.
3. **Multi-Stage Pipelines (`$pl` / `$ppl`):** Replays pipeline stages in reverse (`stage_K -> ... -> stage_1`), handing the final stage's input adjoint back to the original model input $x$.

---

# 3. CORE DATA MODEL

```vetra
$enum: GradDeviceKind : u8 {
    CpuOnly          = 0,
    GpuOnly          = 1,
    HybridCpuGpu     = 2,   # Single CPU + Single GPU concurrent m:n accumulation
    DistributedMixed = 3    # Multi-CPU + Multi-GPU across nodes/sockets
}

$enum: AccumSyncPolicy : u8 {
    StepBarrier      = 0,   # Accumulate m (CPU) + n (GPU) locally, reduce once at optimizer.step()
    AsyncRingWindow  = 1,   # Overlap backward layer l reduction with layer l-1 VJP (Bucketed AllReduce)
    LocalUnlocked    = 2    # WUBE UpdateUnlocked / DNI / FF local step without global barrier
}

$struct: DeviceAccumQuota {
    u32 cpu_accum_m;        # m: CPU micro-batch accumulations per optimizer step
    u32 gpu_accum_n;        # n: GPU micro-batch accumulations per optimizer step
    u64 base_common_speed;  # normalized baseline throughput unit (samples/s or tokens/s)
    u32 cpu_microbatch_sz;  # micro-batch size per CPU accumulation step
    u32 gpu_microbatch_sz;  # micro-batch size per GPU accumulation step
    u8  auto_calibrate;     # 1 = $tc_governor dynamically tunes m:n from EMA step times
}

$struct: MixedMemoryPlacement {
    u8  param_tier;         # primary $vmem tier ($tier1_vram, $tier2_dram, $tier3_cxl)
    u8  grad_cpu_tier;      # CPU accumulator $preg tier ($tier2_dram / $tier0_cache)
    u8  grad_gpu_tier;      # GPU accumulator $preg tier ($tier1_vram / $tier0_cache)
    u8  activation_spill;   # overflow tier ($tier2_dram -> $tier3_cxl -> $tier4_zram)
    u8  compress_mode;      # 0 = none, 1 = codebook/FoR/sparsity bitmask (mandatory support for $param*)
}

$struct: AutogradContext {
    u64 ctx_id;
    u8  grad_enabled;       # 1 = active, 0 = no_grad() / inference_mode()
    u8  create_graph;       # 1 = retain VJP graph for higher-order differentiation
    u8  retain_graph;       # 1 = keep forward residuals after backward()
    u8  anomaly_detect;     # 1 = trap on NaN/Inf or E6003 immediately with GST node trace
    u8  device_mode;        # GradDeviceKind
    u8  sync_policy;        # AccumSyncPolicy
    DeviceAccumQuota quota;
    MixedMemoryPlacement mem_policy;
}

$struct: GradAccumulator {
    u32 param_slot_id;      # target $param leaf slot
    $preg cpu_grad;         # CPU-side accumulator in $tier2_dram / $tier0_cache (zeroed when m == 0)
    $preg gpu_grad;         # GPU-side accumulator in $tier1_vram / $tier0_cache (zeroed when n == 0)
    u64 cpu_samples_seen;   # exact sample count accumulated on CPU in current window
    u64 gpu_samples_seen;   # exact sample count accumulated on GPU in current window
    u32 accum_step_count;   # total micro-steps accumulated so far
    u8  dtype_tag;          # fixed precision tag (<= 32-bit default; 64-bit only via Phase-0 env)
    u8  needs_reduce;       # 1 if both cpu_grad and gpu_grad are dirty
}
```

---

# 4. GRADIENT ACCUMULATION, LOSS SCALING, CLIPPING & OPTIMIZER STEP LIFECYCLE

## 4.1 Canonical Step Lifecycle

Every training iteration follows a deterministic 6-phase lifecycle:

1. **`zero_grad(set_to_none = true)` (`COMPUTE` / `ASYNC`):**
   - Clears `cpu_grad` and `gpu_grad` accumulators (`set_to_none = true` releases/resets `$preg` slab occupancy without zero-memset bandwidth overhead; `set_to_none = false` zeroes in place) and resets `cpu_samples_seen = 0`, `gpu_samples_seen = 0`, `accum_step_count = 0`.
2. **Micro-Batch Forward (`$fw` via `model(x)`) (`ASYNC`):**
   - Runs across assigned device workers (`m` micro-batches on CPU, `n` on GPU).
   - Saves **only** GST-minimal forward residuals (`ResidualKind`: `SaveInput`, `SaveOutput`, `SaveMask1b` 1-bit boolean masks, or `Recompute` checkpoints) in `$vmem`.
3. **Micro-Batch Backward (`backward(loss)`) (`ASYNC`):**
   - Executes `GradPlan.steps` in reverse order.
   - Accumulates leaf gradients into device-local `$preg` (`cpu_grad` on CPU, `gpu_grad` on GPU) using `@grad.acc` **without cross-device synchronization** on intermediate micro-batches.
   - Fires per-tensor / per-module backward hooks in deterministic reverse order.
4. **Cross-Device Reduction & Sample-Exact Normalization (`ASYNC`):**
   - Once the `(m + n)` accumulation quota is reached, `AutogradEngine` reduces `cpu_grad` and `gpu_grad` across `$vmem` (zero-barrier cross-fetch between `$tier2_dram` and `$tier1_vram`—no manual `cudaMemcpy`).
   - Normalizes by exact accumulated sample/token weight:
     $$g_{\text{norm}} = \frac{g_{\text{cpu}} + g_{\text{gpu}}}{N_{\text{cpu}} + N_{\text{gpu}}}$$
     (when micro-batches already divide locally by $B_{\text{cpu}}$ and $B_{\text{gpu}}$, weights each device's sum by $\frac{m \cdot B_{\text{cpu}}}{m \cdot B_{\text{cpu}} + n \cdot B_{\text{gpu}}}$ and $\frac{n \cdot B_{\text{gpu}}}{m \cdot B_{\text{cpu}} + n \cdot B_{\text{gpu}}}$ so the result is **mathematically identical** to a single global batch of size $m B_{\text{cpu}} + n B_{\text{gpu}}$).
5. **Unscale & Gradient Clipping (`COMPUTE` / `ASYNC`):**
   - If AMP `GradScaler` is active: unscales `g_norm` by `1 / scale_factor` and checks for `Inf`/`NaN` (`$_unscale_preg_slots_`). If overflow is detected, skips `optimizer.step()` and halves `scale_factor`.
   - Applies global norm clipping (`clip_grad_norm_`) or Adaptive Gradient Clipping (`$agc_rate`) before parameter update.
6. **Optimizer Step & Atomic Commit (`optimizer.step()`, `SYNC-GATE` at `@param.chg`):**
   - WUBE applies the optimizer update rule (`AdamW`, `SGD`, `Muon`, `SophiaG`, `SAM`) using the normalized `$preg` gradient and updates `$param` via `__pipeline__` atomic slot commit (`@param.chg`).
   - Releases non-retained forward residuals immediately back to `$vmem` slabs.

---

# 5. MIXED CPU/GPU COMPUTE & MIXED `$vmem` RAM (`m : n` SPEED-PROPORTIONAL ENGINE)

## 5.1 Mathematical Formulation of Speed-Proportional `m : n` Accumulation

Let $\text{base\_common\_speed} > 0$ be the normalized common throughput unit (micro-batches or tokens per unit time) measured for the workload:
- **CPU compute speed:** $v_{\text{CPU}} = m \cdot \text{base\_common\_speed}$
- **GPU compute speed:** $v_{\text{GPU}} = n \cdot \text{base\_common\_speed}$

In an optimizer step window of duration $T_{\text{step}}$:
- **CPU** performs **$m$ gradient accumulations** (micro-batches $1 \dots m$) into `$preg` in `$tier2_dram` / `$tier0_cache`.
- **GPU** performs **$n$ gradient accumulations** (micro-batches $1 \dots n$) into `$preg` in `$tier1_vram` / `$tier0_cache`.
- **Total accumulations per step:** $K = m + n$ (e.g., if GPU is $8\times$ faster than CPU on the model, $m = 1, n = 8 \implies 1$ CPU accumulation + $8$ GPU accumulations concurrently in the exact same wall-clock window $T_{\text{step}}$!).

```
Wall-Clock Step Window T_step (Zero Intermediate Cross-Device Stalls):
CPU (speed = m * base): [fwd+bwd #1 -> +cpu_grad] ... [fwd+bwd #m -> +cpu_grad] --\
                                                                                    +--> $vmem Cross-Fetch Reduce -> Normalize -> optimizer.step()
GPU (speed = n * base): [fwd+bwd #1 -> +gpu_grad] ... [fwd+bwd #n -> +gpu_grad] --/
```

**Why this beats PyTorch Autograd:**
- PyTorch pins a graph to one device per tensor and forces explicit user `to(device)` copies; mixing CPU and GPU on the same backward step normally stalls the fast GPU on the slow CPU or triggers OOM when VRAM is full.
- Vetra's `$vmem` unifies `$tier1_vram` and `$tier2_dram` under one logical address space, while `$tc_governor` runs **$m$ CPU accumulations + $n$ GPU accumulations** in lockstep over the **wall-clock window** rather than 1:1 per micro-batch—achieving **near-100% utilization of both CPU and GPU** simultaneously.

## 5.2 Mixed CPU + GPU RAM (`$vmem`) Placement & Zero-Barrier Cross-Fetch

Because `$vmem` is a single unified virtual array across all tiers:
1. **Model Weights (`$param`):** Hot active layers live in `$tier1_vram` (for GPU) or `$tier2_dram` (for CPU), or are shared via zero-barrier cross-fetch (`$vmem` logical pointer dereference over PCIe/NVLink-C2C/CXL.cache) with read-only `$tier0_cache` caching.
2. **Device-Local Gradient Accumulators (`cpu_grad`, `gpu_grad`):**
   - CPU writes **only** to `cpu_grad` in `$tier2_dram` (NUMA-local DDR5), avoiding PCIe atomics during its $m$ accumulations.
   - GPU writes **only** to `gpu_grad` in `$tier1_vram` (HBM3), avoiding host-bus traffic during its $n$ accumulations.
3. **Activation Spill & Compression:** If GPU `$tier1_vram` nears its high-watermark (`__tc_rings__`), excess forward residuals automatically spill asynchronously (`page_migrate`) to CPU `$tier2_dram` / `$tier3_cxl` / `$tier4_zram`—and remain directly readable by backward kernels via `$vmem` without manual user offloading code.
4. **Dynamic Rebalancing (`auto_calibrate = 1`):** `$tc_governor` tracks the EMA micro-batch latency $\hat{t}_{\text{CPU}}$ and $\hat{t}_{\text{GPU}}$ and adjusts $(m, n)$ every epoch/window so $m \cdot \hat{t}_{\text{CPU}} \approx n \cdot \hat{t}_{\text{GPU}}$. If either device finishes its quota early, `$tc` work-stealing (`<&>`) can pull residual tail micro-batches or begin prefetching the next window.

---

# 6. SUPPORTED HARDWARE TOPOLOGIES (SINGLE TO DISTRIBUTED)

| Topology | `GradDeviceKind` | Accumulation Split `(m, n)` | Memory & Reduction Path |
| :--- | :--- | :--- | :--- |
| **1. Single CPU Only** | `CpuOnly` | `m >= 1`, `n = 0` | All `$param`, residuals, and `cpu_grad` in `$tier2_dram` / `$tier0_cache` (with `$tier3_cxl` / `$tier4_zram` spill). Parallelized across cores via `$par_for` / `SIME`. Zero GPU needed. |
| **2. Single GPU Only** | `GpuOnly` | `m = 0`, `n >= 1` | All `$param`, residuals, and `gpu_grad` in `$tier1_vram` / `$tier0_cache` (optional `$tier2_dram` activation offload). |
| **3. Single CPU + Single GPU** | `HybridCpuGpu` | `m >= 1` CPU + `n >= 1` GPU | Concurrent $m$ CPU micro-batches in `$tier2_dram` + $n$ GPU micro-batches in `$tier1_vram`; single `$vmem` cross-fetch merge + sample-weighted normalization before `optimizer.step()`. |
| **4. Multi-CPU + Multi-GPU Distributed** | `DistributedMixed` | Per-node $(m_k, n_k)$ ratios across $P$ nodes | **2-Level Hierarchical Reduction:** (a) Intra-node `$vmem` cross-fetch merges each node's $m_k$ CPU + $n_k$ GPU accumulators; (b) Inter-node Ring-AllReduce / Tree-Reduce over RDMA / CXL 3.0 (`extended_256` `$vmem`) merges across all $P$ nodes weighted by total local samples $\sum_k (m_k B_{\text{cpu},k} + n_k B_{\text{gpu},k})$, followed by synchronized or ZeRO-sharded (`$pshard`) `optimizer.step()`. |

---

# 7. HIGHER-ORDER GRADIENTS (RECURSIVE GRADIENT TREE), CHECKPOINTING & CUSTOM `$autograd_fn`

1. **Higher-Order Differentiation via Recursive Gradient Tree (`create_graph = true`):**
   - When `create_graph = true` (or for arbitrary $k$-th order differentiation $\nabla^k$, $k \ge 2$), the backward pass does not merely evaluate numeric adjoints—its emitted VJP graph is fed **recursively** back through **GST** to construct a $k$-level **Recursive Gradient Shadow Tree**:
     $$\text{Primal } f \xrightarrow{\text{GST}^{(0)}} \text{GradPlan}^{(1)} \xrightarrow{\text{GST}^{(1)}} \text{GradPlan}^{(2)} \xrightarrow{\text{GST}^{(2)}} \dots \xrightarrow{\text{GST}^{(k-1)}} \text{GradPlan}^{(k)}$$
   - **Per-Order Compilation & Pruning:** At each recursion depth $d \in [1, k]$, GST re-runs rule matching (against the Gradient Tree catalog), hash-consed CSE, and `Active = Varied & Useful` pruning on the $(d-1)$-th backward graph—so unused mixed partials are eliminated before execution and common derivative subexpressions are fused.
   - **Recursive Backpropagation Execution:** Each `GradPlan^{(d)}` executes in reverse order from the $(d-1)$-th gradient output back through functions, classes, and layers to the requested `wrt` inputs / `$param` leaves, enabling exact:
     - **2nd-order gradients & Hessians** (WGAN-GP gradient penalties $\lVert \nabla_x D(x) \rVert_2^2$, MAML/meta-learning, curvature-aware optimizers),
     - **Arbitrary $k$-th order PDE/physics derivatives** (PINNs, higher-order sensitivity analysis),
     - **Fast `ForwardOverReverse` HVPs** (`hvp`) and **$k$-th order `Jet` Taylor propagation** (`GradMode::Jet`),
     - **Bounded recursion guard:** `max_grad_order` (default `8`, configurable) prevents unbounded self-referential differentiation (`E6137`).
   - **Unified `$vmem` & Mixed CPU/GPU Support:** Higher-order residuals across recursion depths $1 \dots k$ share `$vmem`'s tiered spill (`$tier1_vram` ↔ `$tier2_dram` ↔ `$tier3_cxl` ↔ `$tier4_zram`) and execute under the same `m : n` speed-proportional CPU/GPU scheduling.
2. **Sublinear Activation Checkpointing (`@checkpoint` / `SelectiveCheckpointPlan`):**
   - Integrates directly with GST's `CostClass` and WUBE's `SelectiveCheckpointPlan`: drops heavy intermediate activations during `$fw` and rematerializes them inside `$tier0_cache` SRAM or `$tier1_vram` during `backward` in $O(\sqrt{L})$ memory.
   - Invertible `ReversibleResidualBlock` layers reconstruct activations algebraically in $O(1)$ memory.
3. **Custom Differentiable Functions (`$autograd_fn`):**
   - Users and kernel authors define `$cls` / `$struct` primitives with `$fw(ctx, ...)` and `backward(ctx, grad_out...)` (or attach `@grad_rule("...")` for GST registration), saving minimal residuals on `ctx.save_for_backward(...)` inside `$vmem`.
4. **Hooks & Telemetry:**
   - `register_hook` (on `$pbuf` / `$param` gradients), `register_full_backward_hook` (on `$cls` / `$ppl` modules), and `anomaly_detect` (traps immediately on `NaN`/`Inf` with exact GST `AstNodeId` source location).

---

# 8. FORMAL ENGINE STATE MACHINE (`$stmac: "AutogradEngineFSM"`)

Per `E4001` and [`state-machine-v2-format.md`](../../../conventions/state-machine-v2-format.md), every individual state is declared inside `$state:: $struct:` and wired in `$stgph:`:

```vetra
$stmac: "AutogradEngineFSM" {

    $state:: $struct: {
        $state_ag_idle        { u64 ctx_id; }
        $state_ag_forward     { u64 ctx_id; u32 cpu_done; u32 gpu_done; }
        $state_ag_backward    { u64 ctx_id; u32 active_step; u32 active_workers; }
        $state_ag_accum       { u64 ctx_id; u32 cpu_m_done; u32 gpu_n_done; }
        $state_ag_reduce      { u64 ctx_id; u64 total_samples; }
        $state_ag_unscale     { u64 ctx_id; f32 scale_factor; u8 overflow; }
        $state_ag_step_commit { u64 ctx_id; u64 epoch; }
        $state_ag_fault       { u64 ctx_id; u32 err_code; u32 ast_node_id; }
    };

    $stdef: {
        $n = 8;
        $state_ag_idle, $state_ag_forward, $state_ag_backward,
        $state_ag_accum, $state_ag_reduce, $state_ag_unscale,
        $state_ag_step_commit, $state_ag_fault
    }

    $stvar: {
        # Shared variables common to all states in AutogradEngineFSM:
        u64 ctx_id;
        u64 active_epoch;
        u32 target_cpu_m;
        u32 target_gpu_n;
    }

    $stmtd: {
        $mtd: sync_accum_quota(u32 m, u32 n) -> void { target_cpu_m <- m; target_gpu_n <- n; }
        $mtd: quota_satisfied() -> bool { $ret (cpu_m_done == target_cpu_m && gpu_n_done == target_gpu_n); }
        $mtd: halve_scale() -> void { scale_factor <- scale_factor * 0.5; }
    }

    $stev: {
        ev_fw_start, ev_fw_wait, ev_loss_ready, ev_bwd_step,
        ev_micro_bwd_done, ev_next_micro, ev_quota_met,
        ev_reduce_done, ev_grads_valid, ev_skip_overflow,
        ev_param_committed, ev_ag_error(err_code: u32, ast_node_id: u32)
    }

    $stinit: $state_ag_idle
    $stend:  $state_ag_idle  # (or $state_ag_fault on fatal unrecoverable error)
    # Runtime trackers: $current_state <- $stinit, $prev_state <- $null, $state_age <- 0

    $sthooks: {
        $on_enter($state_ag_forward)     { cpu_done <- 0; gpu_done <- 0; }
        $on_exit($state_ag_step_commit)  { active_epoch <- active_epoch + 1; }
        $on_transition($state_ag_unscale -> $state_ag_idle) { halve_scale(); }
    }

    $stgph: {
        $state_ag_idle        -> $state_ag_forward     on ev_fw_start;
        $state_ag_forward     -> $state_ag_forward     if (cpu_done == 0 && gpu_done == 0) on ev_fw_wait;
        $state_ag_forward     -> $state_ag_backward    on ev_loss_ready;
        $state_ag_backward    -> $state_ag_backward    if (active_step > 0) on ev_bwd_step;
        $state_ag_backward    -> $state_ag_accum       on ev_micro_bwd_done;
        $state_ag_accum       -> $state_ag_forward     if (!quota_satisfied()) on ev_next_micro;
        $state_ag_accum       -> $state_ag_reduce      if (quota_satisfied()) on ev_quota_met;
        $state_ag_reduce      -> $state_ag_unscale     on ev_reduce_done;
        $state_ag_unscale     -> $state_ag_step_commit if (overflow == 0) on ev_grads_valid;
        $state_ag_unscale     -> $state_ag_idle        if (overflow == 1) on ev_skip_overflow;
        $state_ag_step_commit -> $state_ag_idle        on ev_param_committed;
        *                     -> $state_ag_fault       on ev_ag_error;
    }

    $sterr: {
        on_invalid_event: fallback -> $state_ag_fault;
        on_hook_panic:    fallback -> $state_ag_fault;
    }
}
```

---

# 9. HYPER-ASYNC EXECUTION, SYNC GATES & DIVERGENCE RECOVERY

| Operation | Exec Class | Gate / Behavior |
| :--- | :---: | :--- |
| `no_grad()`, `inference_mode()`, `zero_grad(set_to_none=true)` | `COMPUTE` | Pure context/slot flag flip; zero blocking |
| `model(x)` (`$fw`) & micro-batch `backward(loss)` | `ASYNC` | Returns `$handle[T]`; CPU ($m$) and GPU ($n$) execute concurrently without intermediate barriers |
| `cross_fetch` / `DistAllReduce` (`$state_ag_reduce`) | `ASYNC` | Non-blocking `$vmem` / RDMA reduction returning `$handle[void]` |
| `page_migrate` (spill `$tier1_vram` ↔ `$tier2_dram`/`$tier3_cxl`/`$tier4_zram`) | `ASYNC` + `SYNC-GATE` | Async DMA transfer; brief `SYNC-GATE` only at page-table/TLB commit |
| `optimizer.step()` (`@param.chg` via `__pipeline__`) | `SYNC-GATE` | Single atomic `__pipeline__` slot commit publishing updated `$param` epoch |
| `NaN` / `Inf` overflow or `E6003` cut | `SYNC-GATE` | Trapped deterministically; `GradScaler` skips step on overflow or `$state_ag_fault` surfaces GST node id |

---

# 10. `$std::autograd` API SURFACE & PARITY MATRIX VS. PYTORCH

## 10.1 Core API Surface

| API | Signature / Role | Exec |
| :--- | :--- | :---: |
| `$std::autograd::backward` | `(outputs, grad_outputs?, retain_graph=false, create_graph=false, inputs?) -> $handle[void]` | `ASYNC` |
| `$std::autograd::grad` | `(outputs, inputs, grad_outputs?, retain_graph=false, create_graph=false, allow_unused=false) -> $handle[$plist[$pbuf]]` | `ASYNC` |
| `$std::autograd::jvp` / `vjp` / `hvp` | Functional forward-mode JVP, reverse-mode VJP, and Hessian-vector product | `ASYNC` |
| `$std::autograd::no_grad` / `enable_grad` | Scoped gradient-tracking context toggles | `COMPUTE` |
| `$std::autograd::inference_mode` | Zero-residual, zero-version-counter fast inference scope | `COMPUTE` |
| `$std::autograd::set_accum_quota` | `(cpu_m, gpu_n, base_common_speed?, auto_calibrate=true) -> void` | `COMPUTE` |
| `$std::autograd::set_anomaly_mode` | `(enabled: bool) -> void` (enables NaN/Inf & `E6003` source-node trapping) | `COMPUTE` |

## 10.2 Feature Parity & Advantages Over PyTorch Autograd

| Capability | PyTorch `torch.autograd` | Vetra `$std::autograd` |
| :--- | :--- | :--- |
| Reverse-mode VJP (`backward` / `grad`) | Dynamic tape built every step | **GST precompiled `GradPlan`** (zero tape overhead on static regions; 1-bit tape for dynamic branches) |
| Forward-mode JVP & Higher-Order (`create_graph`) | Supported (`torch.func.jvp` / `create_graph`) | **Native** (`GradMode::{Forward, Reverse, ForwardOverReverse, Jet}`) |
| Loss → Optimizer → Outputs → Inputs | Supported (`inputs=` arg) | **Native end-to-end** with GST `Active = Varied & Useful` pruning |
| Mixed CPU + GPU Compute in Same Step | Requires manual device placement & syncs | **Native concurrent `m : n` speed-proportional accumulation** (`CpuOnly`, `GpuOnly`, `HybridCpuGpu`, `DistributedMixed`) |
| Mixed CPU + GPU RAM | Manual `.cpu()` / `.cuda()` / CPUOffload hooks | **Unified `$vmem` address space** (`$tier0_cache`–`$tier5_storage`) with transparent zero-barrier cross-fetch & compression |
| Custom Autograd & Hooks | `autograd.Function`, `register_hook` | `$autograd_fn`, `@grad_rule`, `register_hook`, `@grad.acc`, `@param.chg` |

---

# 11. ERROR CODES (`E6130`–`E6159`) & CONFORMANCE TESTS

| Code | Symbolic Name | Trigger |
| :---: | :--- | :--- |
| `E6001` | `ERR_NON_PARAMETRIC_GRAD_CONTAINER` | Gradient/accumulation requested on non-`$param*` container |
| `E6003` | `ERR_GRAD_PATH_CUT` | `Discrete` op or unbroken cut blocks required `$param -> loss` path |
| `E6130` | `ERR_AG_NO_GRAD_CONTEXT` | `backward()` called on tensor/output with no active grad path |
| `E6131` | `ERR_AG_NON_SCALAR_ROOT_NO_SEED` | Non-scalar `loss` passed to `backward()` without `grad_outputs` |
| `E6132` | `ERR_AG_GRAPH_ALREADY_FREED` | Second `backward()` on same graph without `retain_graph = true` |
| `E6133` | `ERR_AG_PARAM_DTYPE_FORBIDDEN` | Parametric container uses disallowed dtype or width `> 32` (without Phase-0 `64`-bit env) or `> 64` |
| `E6134` | `ERR_AG_QUOTA_ZERO_DEVICES` | Both `cpu_accum_m == 0` and `gpu_accum_n == 0` in `DeviceAccumQuota` |
| `E6135` | `ERR_AG_ANOMALY_NAN_INF` | `NaN`/`Inf` detected in backward adjoint under `anomaly_detect = true` |
| `E6136` | `ERR_AG_UNUSED_INPUT` | `allow_unused = false` and requested `wrt` input has no path to `outputs` |
| `E6137` | `ERR_AG_MAX_ORDER_EXCEEDED` | Recursive higher-order gradient tree depth exceeds `max_grad_order` |

### Conformance Test Matrix
1. **End-to-End Gradient Check:** Finite-difference / Complex-step parity for Loss → Outputs → Hidden → Inputs (`wrt = [x, theta]`) across `$cls`, `$fn`, `$ppl`, and `$stmac` boundaries.
2. **Speed-Proportional `m : n` Equivalence:** Verify `HybridCpuGpu` with `(m=1, n=8)` produces bit-consistent (within FP tolerance) normalized gradients and identical `optimizer.step()` weights as a single global batch of size `B_cpu + 8 * B_gpu`.
3. **4-Topology Matrix:** Run identical training convergence test across `CpuOnly`, `GpuOnly`, `HybridCpuGpu`, and `DistributedMixed` (multi-CPU + multi-GPU).
4. **Mixed `$vmem` Spill & Compression:** Force `$tier1_vram` high-watermark spill to `$tier2_dram`/`$tier4_zram` with quantized `$param` buffers; verify zero OOM and exact backward completion.
5. **Negative Gates:** Assert `E6001`, `E6003`, `E6131`, `E6132`, `E6133` (`> 64`-bit or string/char in `$param`), and `E6134` fire deterministically.
