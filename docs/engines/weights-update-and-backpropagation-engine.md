# END-TO-END WEIGHTS UPDATE & BACKPROPAGATION ENGINE SPECIFICATION

- **NOTE (forward pass and eval mode, R3)**: the forward pass of every model class, layer, transform and `$pl`/`$ppl` stage in this document is the `$fw` special method, invoked as the direct object call `obj(x)` (never `obj.forward(x)`); the evaluation mode switch is `$eval` / `.eval()` (counterpart `train()`). Normative definition: [`std-dl-library.md` Sections 3.2 and 3.3](../std/ml-dl/std-dl-library.md).
- **NOTE**: This specification defines Vetra's native **Weights Update & Backpropagation Engine**, spanning automatic differentiation (VJP/JVP), traditional backpropagation drawback mitigations, modern curvature-aware optimizers, gradient clipping, sublinear/O(1) activation checkpointing & reversible blocks, unlocked Synthetic Gradients (`DNI`), weight-symmetry-free Feedback Alignment (`FA`/`DFA`/`DTP`), Hinton's **Forward-Forward (`FF`)** dual-pass algorithm, Predictive Coding, Equilibrium Propagation, Phase-0 `__wube_*__` startup JIT initialization, and **Vetra `$vmem` optimization scenarios**.
- **NOTE**: All tensor/gradient/updation containers enforce Vetra's **9-Member Parametric Training Family** (**`$param`**, **`$pbuf`**, **`$preg`**, **`$plist`**, **`$pdict`**, **`$pshard`**, **`$pslice`**, **`$parray`**, and **`$ppl` / `$parampipeline`**). Computing gradients or applying weight updates on any non-parametric container fails compilation (`E6001` `ERR_NON_PARAMETRIC_GRAD_CONTAINER`), and non-parametric captures inside `$ppl` are forced `$static` (`E6002`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Top-level **Phase-0 engine dunders (`__wube_*__`)** execute **before** AST compilation and runtime step `0` to pre-initialize JIT kernels and `$vmem` arenas per [`dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md) — **100% forbidden inside functions, routines, classes, structs, traits, or `$export`** (`E0801`–`E0808`) and, per the dunder conventions, permitted only in the package root entry file (`src/main.vtra` / `src/lib.vtra`). Class internal methods/fields strictly use anti-dunder visibility sigils (**`$_`**, **`_$`** , **`$_..._$`**).
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct` (`E4001`); the machines of this document use the guarded-block form (Form G) or the edge-list form (Form E), never both in one `$stmac` (`E4003`).
- **NOTE (execution model)**: Hyper-Async with minimal synchronous gates. Every API in this document is `COMPUTE` (pure CPU work that never parks the routine), `ASYNC` (returns `$handle[T]`, completes via `$intr` / `$intr_cycle`), or `SYNC-GATE` (only: top-half ISR acknowledge, atomic `__pipeline__` slot commit, TLB/page-table commit, capability/ECC trap, constant-time zeroization, strict durability fence). Training steps are `ASYNC`; the only gates on the training path are the `__pipeline__` slot commit that publishes an optimizer commit, the page-table commit that pins/swaps `$vmem` slabs, and the ECC trap.
- **NOTE (error codes)**: `E6001`-`E6007` keep their reserved legacy struct meanings; engine-level failures not covered by them are the symbolic `ERR_WUBE_*` members of `WubeError` (`@error_band("E6100..E6129")`, Section 10.4).

## Table of Contents
1. Engine Architectural Overview & Parametric Container Binding
2. Taxonomy of Traditional Backprop Drawbacks
3. Architectural Mitigation Engine · 3A. Autograd API Surface, Transforms & Custom VJPs
4. Optimizer, Curvature & Exploding-Gradient Subsystem · 4A. Optimizer Catalog, LR Schedules, Mixed Precision & Distributed Update
5. Memory & Compute Alternatives (Checkpointing, Reversible, DNI, FA/DFA/DTP, FF, PC, EP)
6. Phase-0 `__wube_*__` Controls & Startup JIT
7. `$vmem` Optimization Scenarios · 7A. Quantized Backprop · 7B. Time-Asynchronous Execution · 7C. Hooks
8. Formal Engine State Machine, `$export`, Worked Examples
9. Hyper-Async Backpropagation, Sync Gates, Divergence Fallback
10. Reference Supplement (parity, API contracts, stability, errors, examples, tests, migration)

---

# 1. ENGINE ARCHITECTURAL OVERVIEW & PARAMETRIC CONTAINER BINDING

## 1.1 1.1 Engine Position Between SSA/Autograd IR & Hardware Execution
The **Weights Update & Backpropagation Engine** sits directly between Vetra's **Compilation Engine** ([`compilation-engine.md`](compilation-engine.md)), **Interpreter/JIT Engine** ([`interpreter-engine.md`](interpreter-engine.md)), **`$vmem` Unified Virtual Memory Subsystem** ([`memory-safety.md`](memory-safety.md)), and **Execution Engine** ([`execution-engine.md`](execution-engine.md)):

```mermaid
flowchart LR
    P0["Phase-0 Engine Dunders (__wube_*__)<br/>Pre-boot $vmem $preg map & Tier-2/3 JIT kernels"]
    IR["SSA / Autograd & $ppl Graph<br/>Parametric Check: E6001..E6005"]
    ARCH["Architectural Mitigation Analyzer<br/>Activations, Residual Highways, Norms"]
    CREDIT["Credit-Assignment Dispatcher<br/>VJP / Checkpointed / Reversible / DNI / DFA / FF / PC / EP"]
    OPT["WeightsUpdateEngine<br/>AdamW / Muon / SAM / SophiaG / AGC / GradScaler"]
    VMEM["Vetra $vmem & $tc Fabric<br/>$tier0_cache <-> $tier1_vram <-> $tier2_dram/$tier3_cxl/$tier4_zram"]

    P0 --> IR --> ARCH --> CREDIT --> OPT --> VMEM
```

## 1.2 1.2 Core Taxonomies & Parametric Container Bindings

```vetra
$enum: BackpropMode {
    ReverseAutodiffVJP,       # Exact reverse-mode VJP tape over $param / $preg / $parray
    ForwardAD_JVP,            # Exact forward-mode Jacobian-Vector Product (dual numbers)
    CheckpointedVJP,          # Binomial sqrt(L) or SelectiveCheckpointPlan rematerialized VJP
    ReversibleO1,             # Invertible ReversibleResidualBlock: O(1) activation memory
    SyntheticGradientDNI,     # Decoupled Neural Interfaces predicting delta_l without backward wait
    FeedbackAlignmentFA,      # Asymmetric random feedback B_l replacing W_l^T
    DirectFeedbackAlignmentDFA,# Direct error-projection B_l * e to every hidden layer
    ForwardForwardFF,         # Dual forward passes (Positive vs Negative) with Goodness theta
    PredictiveCodingPC,       # Iterative local variational energy error relaxation
    EquilibriumPropEP         # Free vs nudged contrastive Hebbian fixed-point updates
}

$enum: LockingSemantics {
    LockedSequential,         # Classical Forward -> Backward -> Update global barriers
    ForwardUnlocked,          # Local prediction/parallel stage overlap during forward pass
    BackwardUnlocked,         # Layers compute local errors without waiting on downstream L..l+1
    UpdateUnlocked,           # Weights W_l commit via @param.chg immediately after local step
    BackpropFreeLocal         # ForwardForward / PredictiveCoding / EP: zero global backward tape
}

$enum: ActivationKind {
    Sigmoid, Tanh, ReLU, LeakyReLU, ELU, SELU, GELU, SiLU, Mish, SwiGLU, GeGLU
}

$enum: NormKind {
    NoneNorm, BatchNorm, LayerNorm, RMSNorm, GroupNorm, QKNorm
}

$enum: CheckpointTierPolicy {
    SaveInVramTier1,          # Pin boundary tensor in $tier1_vram HBM3
    RecomputeInTier0Sram,     # Recomputation inside $tier0_cache L1/Shared SRAM (zero HBM3 write)
    AsyncMigrateToDramTier2,  # Non-blocking DMA page_migrate -> $tier2_dram HugePages
    AsyncMigrateToCxlTier3,   # Disaggregated CXL 3.0 Type-3 host-coherent expansion pool
    CompressToZramTier4,      # LZ4-compressed fast volatile swap pool for long-context checkpoints
    EvictReversible           # Recompute reverse state algebraically in O(1) memory
}
```

## 1.3 1.3 Enforced Safety Invariants (`E6001`–`E6007`)
1. **Parametric Exclusivity (`E6001` `ERR_NON_PARAMETRIC_GRAD_CONTAINER`)**: Only `$param`, `$pbuf` (forward-only statistics/fixed random feedback $B_l$, no gradients), `$preg`, `$plist`, `$pdict`, `$pshard`, `$pslice`, `$parray`, and `$ppl`/`$parampipeline` participate in differentiable graph execution; gradient accumulation (`@grad.acc`) and `@param.chg` target `$preg` -> `$param`/`$pshard`/`$pslice` exclusively.
2. **Forced-`$static` Capture (`E6002` `ERR_PPL_NON_STATIC_CONTAINER`)**: Inside `$ppl`, non-parametric variables (`$var`, `$buf`, `$reg`, `$arr`, `$list`, `$dict`) are frozen `$static` metadata so control state never severs the backward graph (`E6003` `GradientPathCutError`).
3. **Hybrid ML+DL Non-Collision (`E6004`/`E6005`)**: Within `$ppl`, frozen `$std::ml` (`ml::*`) experts run on isolated `$tier0_cache` / `$tier2_dram` read-only MPK domains separated cleanly from differentiable `$std::dl` (`dl::*`) experts and surrogate `bridge::*` adapters.
4. **Overflow & Synthetic Divergence Guards (`E6006`/`E6007`)**: `GradientOverflowNanError` (`E6006`) quarantines `NaN`/`Inf` gradients cleanly before corrupting `$param`; `SyntheticGradDivergenceError` (`E6007`) halts or falls back to VJP when a `DNI` critic's bootstrap MSE diverges past safety bounds.

---

# 2. MATHEMATICAL & COMPUTATIONAL TAXONOMY OF TRADITIONAL BACKPROP DRAWBACKS

Traditional backpropagation computes $\nabla_{W_l} \mathcal{L} = \delta_l h_{l-1}^T$ recursively via $\delta_l = \left(\prod_{k=l+1}^{L} J_k^T\right) \delta_L$, where each layer Jacobian is $J_k = \frac{\partial h_k}{\partial h_{k-1}} = \operatorname{diag}(f'(a_k)) W_k$. Across deep models, four structural failures emerge:

| Drawback | Exact Mathematical / Hardware Root Cause | Concrete Training Failure | Modern Vetra Engine Solution |
| :--- | :--- | :--- | :--- |
| **1. Vanishing & Exploding Gradients** | Repeated Jacobian product $\prod_{k=l+1}^L \sigma(J_k)$: $\sigma_{\max}(J_k) < 1$ decays exponentially ($\le 0.25^L$ for `Sigmoid`); $\sigma_{\max}(J_k) > 1$ blows up exponentially and overflows FP16/BF16 `$preg`. | Earliest layers ($l \approx 1$) freeze ($\|\nabla_{W_1}\mathcal{L}\| \to 0$) or step weights become `NaN`/`Inf`. | Non-saturating activations (`ReLU`/`GELU`/`SiLU`/`SwiGLU`), Residual Highways ($I + J_F$), DeepNorm / ReZero / $1/\sqrt{2L}$ scaling, `RMSNorm`/`LayerNorm`, `AGC` & norm clipping, `GradScaler` (`E6006`). |
| **2. Locking Problems & $O(L)$ Memory Wall** | **Forward Lock** ($h_l$ waits on $0..l-1$), **Backward Lock** ($\delta_l$ waits on $l+1..L$), **Update Lock** ($W_l$ cannot update until full backward completes); storing every $h_l$ costs $O(L \cdot B \cdot S \cdot d)$ in `$tier1_vram`. | Pipeline bubbles, HBM3 OOM on long contexts/deep nets, zero layer-level parameter-update parallelism. | `SelectiveCheckpointPlan`, `ReversibleResidualBlock` ($O(1)$ mem), `SyntheticGradientEngine` (`DNI` breaking Backward + Update locks), `Schedule1F1B`/`ZeroBubble`, `$vmem` async offload. |
| **3. Saddle Points & Pathological Ravines** | Vanilla SGD steps $-\eta \nabla L(W)$ slow down near flat plateaus ($\nabla L \approx 0$ where Hessian has $\lambda_{\min}(H) < 0 < \lambda_{\max}(H)$) and zig-zag across narrow ravines ($\kappa = \lambda_{\max}/\lambda_{\min} \gg 1$). | Stagnant training near high-index saddle points in high-dimensional loss landscapes. | Adaptive `$preg` preconditioning (`AdamW`/`RMSprop`/`AdaGrad`/`Muon`), `SophiaG` diagonal Hessian scaling, `SAMOptimizer` sharpness-aware ascent, `PerturbedSGD` escape. |
| **4. Biological Implausibility (Weight Symmetry)** | Exact chain rule requires symmetric backward weights $W_k^T$ ("weight transport problem"), global phase separation (forward vs backward ticks), and non-local signed error distribution. | Impossible on biological synapses and hard to deploy on asymmetric analog/neuromorphic silicon. | `FeedbackAlignmentEngine` (`FA`/`DFA`/`DTP` fixed random $B_k$), `ForwardForwardEngine` (Positive/Negative dual forward passes + Goodness $\theta$), `PredictiveCodingNetwork`, `EquilibriumPropEngine`. |

Additional practical failure modes of exact backpropagation that the engine monitors (and which motivate the telemetry fields of Section 10.2):

| Failure mode | Cause | Symptom | Engine response |
| :--- | :--- | :--- | :--- |
| **Dead units (dying ReLU)** | pre-activation permanently `< 0` after a large update | `dead_relu_ratio` rises, loss plateaus | `DeadNeuronMonitor` (threshold `0.99`), switch to `GELU`/`SiLU`, lower LR |
| **Loss spikes** | Adam second-moment lag after a rare batch (`β₂ = 0.999` gives a `~1000`-step memory) | sudden loss jump then slow recovery | spike guard skips the step (`spike_factor = 10`), `β₂ = 0.95` for LLMs, QK-norm |
| **Ill-conditioning / sharp minima** | condition number `κ(H) >> 1`, large-batch sharpness | generalisation gap | `SAM`/`ASAM`, `Muon`/`Shampoo` preconditioning, LR warmup |
| **Gradient noise scale** | small batch relative to `B_noise = tr(Σ)/‖G‖²` | unstable, non-monotone loss | gradient accumulation to reach `B ≥ B_noise`, LR scaling `η ∝ B` (linear) or `√B` (Adam) |
| **Precision loss in accumulation** | summing `10^6` fp16/bf16 terms | silently biased gradients | fp32 accumulators, Kahan-compensated global-norm reductions |
| **Memory-bandwidth wall** | optimizer step reads/writes `12-16 B/param` | step time dominated by HBM traffic, not FLOPs | fused optimizer kernels, 8-bit states, ZeRO sharding |
| **Stale gradients in async/pipeline schedules** | weights update before earlier micro-batches finish backward | divergence at high delay `τ` | weight stashing (PipeDream), `1F1B` with flush, DNI critics bound the staleness |

---

# 3. ARCHITECTURAL MITIGATION ENGINE (COMPILE-TIME & FORWARD CONDITIONING)

Before backward passes ever run, the **Architectural Mitigation Engine** audits layer Jacobians, residual scaling, normalization placement, and per-layer gradient health across every `$ppl` block.

```vetra
$struct: ActivationHealthReport {
    ActivationKind activation;
    float64 max_derivative_bound;
    float64 dead_neuron_fraction;
    float64 saturation_fraction;
    bool vanishing_risk;
}

$struct: ResidualHighwayConfig {
    bool use_pre_norm;        # Pre-LN/Pre-RMSNorm keeps main residual identity path clean
    bool use_deepnorm;        # Scales residual branch by alpha = (2L)^0.25 and init by beta = (8L)^-0.25
    bool use_rezero;          # Trainable scalar gate alpha_l initialized to 0 in $param
    bool use_layer_scale;     # Per-channel diagonal gamma_l initialized to 1e-5 in $param
    float64 depth_scale;      # 1.0 / sqrt(2.0 * num_layers) residual projection scaling
}

$struct: LayerGradientStats {
    str layer_name;
    float64 grad_l2_norm;
    float64 param_l2_norm;
    float64 grad_to_param_ratio;
    float64 dead_relu_ratio;
    float64 cosine_to_prev_step;
    bool has_nan_or_inf;
}

$cls: "ActivationJacobianAnalyzer" {
    $static $method: "theoretical_gain"(ActivationKind act) -> float64;
    $static $method: "max_derivative"(ActivationKind act) -> float64;
    $static $method: "audit_activations"(ActivationKind act, &$preg[float32] pre_act, &$preg[float32] post_act) -> ActivationHealthReport;
}

$cls: "DeadNeuronMonitor" {
    $field: $pbuf[float64] zero_rate_ema;
    $field: float64 dead_threshold;
    $mtd: "new"(usize num_features, float64 threshold <- 0.99, float64 ema_decay <- 0.95) -> DeadNeuronMonitor;
    $mtd: "observe"(&$preg[float32] post_act) -> float64;
    $mtd: "dead_mask"() -> TorchTensor[bool];
}

$cls: "VarianceScalingVerifier" {
    # Verifies fan_in/fan_out gain and 1/sqrt(2*L) residual output scaling before step 0
    $mtd: "verify_residual_init"(&$ppl[Any] pipeline, &ResidualHighwayConfig cfg) -> Result[float64, DlError];
    $mtd: "apply_deepnorm_scaling"($mut $plist[$param[float32]] resid_weights, u32 num_layers) -> float64;
}

$cls: "ResidualGradientHighway" {
    $field: ResidualHighwayConfig config;
    $field: $param[float32] gate_alpha;  # Active trainable scalar (ReZero) or vector (LayerScale)
    $mtd: "new"(ResidualHighwayConfig cfg, usize hidden_dim) -> ResidualGradientHighway;
    $mtd: $fw(&$preg[float32] residual_x, &$preg[float32] branch_fx) -> $preg[float32];
    $mtd: "guaranteed_min_jacobian_singular_value"() -> float64;
}

$cls: "GradientFlowAuditor" {
    $field: $pbuf[float64] layer_norm_ema;
    $field: float64 vanish_floor;
    $field: float64 explode_ceiling;

    $mtd: "new"(float64 vanish_floor <- 1e-7, float64 explode_ceiling <- 1e3) -> GradientFlowAuditor;
    $mtd: "audit_pipeline"(&$ppl[Any] model, &$plist[$preg[float32]] grads) -> $arr[LayerGradientStats];
    $mtd: "vanishing_layers"(&$arr[LayerGradientStats] stats) -> $arr[str];
    $mtd: "exploding_layers"(&$arr[LayerGradientStats] stats) -> $arr[str];
    $mtd: "mean_gradient_snr"(&$arr[LayerGradientStats] stats) -> float64;
}
```

### Key Mathematical Guarantees Guaranteed by Section 3
1. **Sigmoid / Tanh Saturation Prevention**: `ActivationJacobianAnalyzer::max_derivative` flags `Sigmoid` ($f'(a) \le 0.25$) and `Tanh` ($f'(a) \le 1.0$, saturating exponentially at $|a| > 3$) vs `ReLU`/`GELU`/`SiLU`/`SwiGLU` ($f'(a) \approx 1.0$ across positive activations).
2. **Identity Gradient Conduit**: For $h_{l+1} = h_l + \alpha_l F(h_l)$, the backward VJP is $\frac{\partial \mathcal{L}}{\partial h_l} = \frac{\partial \mathcal{L}}{\partial h_{l+1}} (I + \alpha_l J_F)$, providing a direct unattenuated gradient superhighway from depth $L$ straight to layer $0$.
3. **Pre-Norm Stability & Variance Preservation**: Combining `RMSNorm`/`LayerNorm` (`BatchNorm` / `GroupNorm` / `QKNorm`) on branch inputs with $1/\sqrt{2L}$ output projection scaling keeps forward activation variance $\operatorname{Var}(h_L) = O(1)$ and prevents early-step logit blowup without requiring long warmups.

---

# 3A. AUTOGRAD API SURFACE, TRANSFORMS, CUSTOM VJPs & GRADIENT DEBUGGING

The engine of Sections 4-8 consumes gradients produced by Vetra's autograd. This section fixes the user-visible API surface (parity with `torch.autograd`, `torch.func`, JAX transforms and TensorFlow `GradientTape`). All entries operate on the parametric family (`$param`, `$preg`, `$plist`, ...); applying them to a non-parametric container is `E6001`.

## 3A.1 3A.1 Transform Catalog
| Vetra | Computes | Cost (forward = 1) | PyTorch | JAX | TF | Exec |
| :--- | :--- | :-: | :--- | :--- | :--- | :-: |
| `grad(f)(x)` | `∇f(x)` for scalar `f` | `~2-3x` | `torch.func.grad` / `loss.backward()` | `jax.grad` | `GradientTape.gradient` | COMPUTE on host tensors, ASYNC on accelerator tensors (returns `$handle`) |
| `value_and_grad(f)` | `(f(x), ∇f(x))` in one pass | same | `torch.func.grad_and_value` | `jax.value_and_grad` | `tape.gradient` + value | same |
| `vjp(f, x)` | `(f(x), v ↦ vᵀJ)` | `~2x` per cotangent | `torch.func.vjp` | `jax.vjp` | `tape.gradient(target, src, output_gradients=v)` | same |
| `jvp(f, x, t)` | `(f(x), J t)` forward mode (dual numbers) | `~1.5-2x` per tangent | `torch.func.jvp` | `jax.jvp` | `ForwardAccumulator` | same |
| `jacobian_rev(f)` | full `J` by `m` VJPs (`m` = outputs) | `m x` | `torch.func.jacrev` | `jax.jacrev` | `tape.jacobian` | ASYNC |
| `jacobian_fwd(f)` | full `J` by `n` JVPs (`n` = inputs) | `n x` | `torch.func.jacfwd` | `jax.jacfwd` | n/a | ASYNC |
| `hessian(f)` | forward-over-reverse `H` | `n x` VJP | `torch.func.hessian` | `jax.hessian` | `tape.jacobian` of gradient | ASYNC |
| `hvp(f, x, v)` | `H v` without forming `H` (reverse-over-forward or double-backward) | `~4-5x` | `torch.autograd.functional.hvp` | `jax.jvp(grad(f))` | nested tapes | same as `grad` |
| `vmap(f)` | batched map with per-example gradients (`vmap(grad(f))`) | `1x` batched | `torch.func.vmap` | `jax.vmap` | `tf.vectorized_map` | ASYNC |
| `checkpoint(f)` | rematerialise `f` in backward | `+1x` forward | `torch.utils.checkpoint` | `jax.checkpoint` | `tf.recompute_grad` | same as `grad` |
| `stop_gradient(x)` / `detach(x)` | identity forward, zero backward | `0` | `x.detach()` | `jax.lax.stop_gradient` | `tf.stop_gradient` | COMPUTE |
| `NoGradGuard` | scoped disable of tape recording | `0` | `torch.no_grad()` | n/a | n/a | COMPUTE (RAII guard) |
| `AnomalyGuard` | scoped NaN/Inf origin detection (records forward span per op) | `~3x` | `detect_anomaly` | `jax_debug_nans` | `tf.debugging.enable_check_numerics` | COMPUTE |

Reverse-mode tape: a node is `{op_id: u32, inputs: [u32;k], saved: [SavedTensor], vjp_fn}`; nodes are arena-allocated per step (`O(1)` teardown), topologically ordered by construction (append order), and executed in reverse. `backward(loss, retain: bool <- false)` frees saved tensors as each node's VJP completes unless `retain = true` (required for higher-order derivatives and multiple backward calls). Gradient accumulation into a `$preg` is *additive* (`g += contribution`), so fan-out is correct; zeroing is explicit (`zero_grad(set_to_none: bool <- true)`; `set_to_none` frees the slab and avoids a memset).

Constraints: the tape records only differentiable ops on tensors that `requires_grad` (reachable from a `$param`); integer and boolean tensors never carry gradients; in-place mutation of a saved tensor is a compile-time borrow error (`E0502` aliasing-xor-mutability) when the compiler can see it, otherwise a runtime version-counter mismatch (`ERR_WUBE_STALE_EPOCH`).

## 3A.2 3A.2 Custom VJPs (extension point)
User-defined differentiable ops implement `$trait: CustomVjp`, which is a library trait (no new syntax):

```vetra
$trait: CustomVjp[In, Out] {
    $mtd: $fw($ref In x, $mut_ref SaveCtx ctx) -> Out;
    $fn:"backward"($ref SaveCtx ctx, $ref Out grad_out) -> In;     # returns grad wrt x
    $fn:"jvp"($ref In x, $ref In tangent) -> Option[Out];          # optional forward-mode rule
}

$cls: "ClampSte" {
    $field: float32 lo;
    $field: float32 hi;
    $mtd: $fw(&$preg[float32] x, $mut_ref SaveCtx ctx) -> $preg[float32] {
        ctx.save(x);
        $ret x.clamp($cslf.lo, $cslf.hi);
    }
    $mtd: "backward"($ref SaveCtx ctx, &$preg[float32] g) -> $preg[float32] {
        $var: $preg[float32] x <- ctx.saved(0);
        $ret g * ((x >= $cslf.lo) & (x <= $cslf.hi)).to_float32();                 # gradient passes only inside the range
    }
}
```
Rules: `backward` must be pure and deterministic; it may not read `$param` values other than through `ctx`; a `CustomVjp` whose backward returns a different shape than its input is `ERR_WUBE_SHAPE_MISMATCH`; a missing `jvp` makes forward-mode fall back to double-backward (`2x` cost). Registration with the autograd engine happens at link time (no runtime registry mutation after Phase 0).

## 3A.3 3A.3 Gradient Checking and Debugging
| Tool | What it does | Defaults |
| :--- | :--- | :--- |
| `gradcheck(f, inputs, eps, atol, rtol)` | central finite differences `(f(x+εe_i) - f(x-εe_i)) / 2ε` in `float64` vs analytic VJP | `eps = 1e-6` (f64), `atol = 1e-5`, `rtol = 1e-3`; `eps = 1e-4` when `f` is evaluated in `float32` |
| `gradgradcheck` | same for second derivatives | same |
| `AnomalyGuard` | stores the forward `SourceSpan` of every op; on first non-finite gradient reports `layer name -> op -> source line` | off in `$release` (`~3x` slowdown) |
| `GradientFlowAuditor` (Section 3) | per-layer norms, dead-neuron and SNR statistics | EMA decay `0.95` |
| Determinism switch | `WubeConfig.deterministic = true` forces fixed-order reductions (tree reduce with fixed fan-in 8), no atomics in scatter-add (sort-then-segment-sum), bitwise-identical gradients across runs on the same hardware and across x86-64/ARM64 for CPU kernels | off by default (`~5-20%` slower) |

---

# 4. OPTIMIZER, CURVATURE & EXPLODING-GRADIENT MITIGATION SUBSYSTEM (`WeightsUpdateEngine`)

## 4.1 4.1 Unified `$preg` Preconditioning & Adaptive Update Equations
Unlike vanilla SGD ($W_{t+1} = W_t - \eta g_t$) which shares a scalar $\eta$ globally and stalls on saddles/ravines, **`WeightsUpdateEngine`** maintains per-parameter optimizer state strictly in pre-allocated **`$preg`** slots (never raw user arrays) so tier-2/3 JIT fused `@param.chg` kernels update parameters atomically:

- **Adaptive Per-Coordinate Rates (`AdaGrad`, `RMSprop`, `Adam`/`AdamW`/`NAdam`/`RAdam`, `Adafactor`)**: Track running first moment $m_t = \beta_1 m_{t-1} + (1-\beta_1) g_t$ and second uncentered moment $v_t = \beta_2 v_{t-1} + (1-\beta_2) g_t^2$ in `$preg`, normalizing updates by $1/(\sqrt{\hat{v}_t} + \epsilon)$ to step rapidly along shallow saddle directions and dampen steep ravine oscillations.
- **Matrix-Orthogonalized Momentum (`Muon`)**: Applies $k$-step Newton-Schulz orthogonalization directly on 2D+ `$preg` momentum matrices (`ns_steps = 5`), equalizing singular directions across attention/MLP projections.
- **Second-Order & Sharpness-Aware Saddle Escape**:
  - **`SAMOptimizer`**: Finds flat, wide minima via two-step adversarial ascent-descent: $\hat{\epsilon} = \rho \frac{g_t}{\|g_t\|_2}$, then evaluates $g_{\text{sam}} = \nabla \mathcal{L}(W_t + \hat{\epsilon})$ before committing `@param.chg`.
  - **`SophiaG`**: Tracks a lightweight Gauss-Newton / Hutchinson diagonal Hessian EMA $h_t = \beta_2 h_{t-1} + (1-\beta_2) \hat{H}_k$ in `$preg`, stepping with clipped preconditioning $\operatorname{clip}(m_t / \max(\gamma h_t, \epsilon), \rho)$ (`rho` = per-coordinate update clip, default `0.04`) to blast through flat saddle plateaus faster than AdamW.
  - **`PerturbedSGD`**: Adds calibrated isotropic Gaussian perturbation whenever $\|\nabla \mathcal{L}\| \le r_{\text{saddle}}$, proving $O(\log^4 d)$ escape from strict saddle points ($\lambda_{\min}(H) \le -\sqrt{\epsilon_H}$).

```vetra
$struct: GradientOverflowNanError {
    u32 code <- 6006u;
    str error_id <- "E6006";
    str layer_name;
    float64 grad_scale;
    str message;
}

$cls: "AdaptiveGradClipper" {
    # NFNet / Brock et al. Adaptive Gradient Clipping (AGC):
    # Clips grad G iff ||G||_F / max(||W||_F, eps) > clip_factor (lambda)
    $field: float64 clip_factor;
    $field: float64 eps;
    $field: bool scale_invariant_to_weight_norm;

    $mtd: "new"(float64 clip_factor <- 0.01, float64 eps <- 1e-3, bool scale_invariant <- true) -> AdaptiveGradClipper;
    $mtd: "clip_gradients"(&$plist[$param[float32]] params, $mut $plist[$preg[float32]] grads) -> float64;
}

$cls: "SAMOptimizer" {
    $field: $plist[$param[float32]] params;
    $field: float64 rho;
    $field: bool adaptive;  # ASAM elementwise |w|-scaled perturbation
    $field: $plist[$preg[float32]] $_perturbation_scratch; # Non-inheritable $_ internal buffer

    $mtd: "new"(&$plist[$param[float32]] params, float64 rho <- 0.05, bool adaptive <- false) -> SAMOptimizer;
    $mtd: "first_step"(bool zero_grad <- true) -> void;
    $mtd: "second_step"(Any base_optimizer, bool zero_grad <- true) -> void;
    $mtd: "commit_preg_inplace_$"(float64 step_scale) -> void; # Internal _$ non-object-callable helper
}

$cls: "SophiaG" {
    $field: $plist[$param[float32]] params;
    $field: float64 lr;
    $field: (float64, float64) betas;
    $field: float64 rho;
    $field: float64 weight_decay;
    $field: u32 hessian_interval_k;
    $field: $plist[$preg[float32]] $_hessian_diag_slots;

    $mtd: "new"(&$plist[$param[float32]] params, float64 lr <- 1e-4, (float64, float64) betas <- (0.965, 0.99), float64 rho <- 0.04, float64 weight_decay <- 0.1, u32 hessian_interval_k <- 10u) -> SophiaG;
    $mtd: "update_hessian"(&$plist[$preg[float32]] hutchinson_diag) -> void;
    $mtd: "step"(bool bs_scaled <- true) -> Result[void, GradientOverflowNanError];
}

$cls: "PerturbedSGD" {
    $field: $plist[$param[float32]] params;
    $field: float64 lr;
    $field: float64 momentum;
    $field: float64 saddle_grad_threshold;
    $field: float64 noise_radius;

    $mtd: "new"(&$plist[$param[float32]] params, float64 lr <- 0.01, float64 momentum <- 0.9, float64 saddle_grad_threshold <- 1e-4, float64 noise_radius <- 1e-2) -> PerturbedSGD;
    $mtd: "step"() -> bool; # Returns true when saddle-escape perturbation was injected
}

$cls: "WeightsUpdateEngine" {
    $field: BackpropMode mode;
    $field: LockingSemantics locking;
    $field: float64 max_global_norm;
    $field: Option[float64] value_clip_bound;
    $field: Option[AdaptiveGradClipper] agc;
    $field: bool raise_on_nan;

    $mtd: "new"(BackpropMode mode <- BackpropMode::ReverseAutodiffVJP, float64 max_global_norm <- 1.0, Option[float64] value_clip <- None, Option[AdaptiveGradClipper] agc <- None, bool raise_on_nan <- true) -> WeightsUpdateEngine;
    $mtd: "clip_and_audit_preg"(&$plist[$param[float32]] params, $mut $plist[$preg[float32]] grads, float64 inv_loss_scale <- 1.0) -> Result[float64, GradientOverflowNanError];
    $mtd: "apply_atomic_param_chg"($mut $plist[$param[float32]] params, &$plist[$preg[float32]] deltas) -> Result[u64, NonParametricContainerError];
    $mtd: "$_unscale_preg_slots_$"($mut $plist[$preg[float32]] grads, float64 inv_scale) -> bool;
}
```

## 4.2 4.2 `WeightsUpdateEngine` Execution Classes and Errors
| Method | Exec | Complexity | Errors |
| :--- | :-: | :-: | :--- |
| `AdaptiveGradClipper.clip_gradients` | COMPUTE (fused SIMD; one scalar reduction) | `O(P)` | `ERR_WUBE_NON_FINITE_GRAD` |
| `SAMOptimizer.first_step` / `second_step` | ASYNC (two backward passes bracket them) | `O(P)` each | `ERR_WUBE_NON_FINITE_GRAD` |
| `SophiaG.update_hessian` | ASYNC (every `k` steps; Hutchinson probe = 1 extra backward) | `O(P)` + backward | `ERR_WUBE_NON_FINITE_GRAD` |
| `SophiaG.step`, `PerturbedSGD.step` | COMPUTE | `O(P)` | `GradientOverflowNanError` (`E6006`) |
| `WeightsUpdateEngine.clip_and_audit_preg` | COMPUTE | `O(P)` | `GradientOverflowNanError` (`E6006`) |
| `WeightsUpdateEngine.apply_atomic_param_chg` | ASYNC; single `__pipeline__` slot commit gate publishes the update | `O(P)` | `NonParametricContainerError` (`E6001`) |

`P` = number of parameters in the group. Thread-safety: an optimizer instance is owned by one training routine; `step` calls on the same instance are serialised by the exclusive (mutating) access the borrow checker requires for `step`; separate instances over disjoint `ParamGroup`s run concurrently. Memory: optimizer state lives in `$preg` slabs placed by the Phase-0 slot map (`$tier2_dram` default for moments); no step allocates (all scratch is pre-sized at construction; `_perturbation_scratch`, `_hessian_diag_slots`).

---

# 4A. OPTIMIZER CATALOG, LR SCHEDULES, MIXED PRECISION & DISTRIBUTED UPDATE

All optimizers keep their per-parameter state in `$preg` slots (Section 4.1) and commit through the fused atomic `@param.chg`. `state_bytes` is per parameter for `float32` master weights; "slots" names the `$preg` slots.

## 4A.1 4A.1 Optimizer Catalog (parity with `torch.optim`, Optax, Keras)
| Optimizer | Update (per coordinate unless noted) | Slots | State B/param | Key defaults | Typical use |
| :--- | :--- | :--- | :-: | :--- | :--- |
| `SGD` (+momentum, Nesterov, dampening) | `v = μ v + g`; `w -= η (g + μ v)` (Nesterov) | `v` | 4 (0 if `μ=0`) | `η=0.1`, `μ=0.9` | CV baselines |
| `Adagrad` | `G += g²`; `w -= η g / (√G + ε)` | `G` | 4 | `η=0.01`, `ε=1e-10` | sparse features |
| `RMSprop` | `v = ρ v + (1-ρ) g²`; `w -= η g / (√v + ε)` | `v` (+`m`, `g_avg` if centered/momentum) | 4-12 | `ρ=0.99`, `ε=1e-8` | RNNs |
| `Adadelta` | running averages of `g²` and `Δw²` | 2 | 8 | `ρ=0.9`, `ε=1e-6` | legacy |
| `Adam` | `m,v` EMAs with bias correction `m̂=m/(1-β₁ᵗ)`, `v̂=v/(1-β₂ᵗ)`; `w -= η m̂/(√v̂+ε)` | `m`, `v` | 8 | `β=(0.9,0.999)`, `ε=1e-8`, `η=1e-3` | default |
| `AdamW` | Adam + **decoupled** decay `w -= η λ w` | `m`, `v` | 8 | `λ=0.01` (LLMs `0.1`) | transformers |
| `AMSGrad` | Adam with `v_max = max(v_max, v)` | `m`,`v`,`v_max` | 12 | | convergence-proof variant |
| `NAdam`, `RAdam`, `Adamax` | Nesterov / rectified-variance warmup / `L∞` second moment | 2 | 8 | RAdam rectifies when `ρₜ > 4` | |
| `Adafactor` | factored second moment (row/col statistics), optional relative step | `r`, `c` (+`m`) | `~0.5-4` | `ε=(1e-30, 1e-3)`, `clip=1.0` | memory-bound LLMs |
| `Adan` | Nesterov-style gradient-difference momentum | 3 | 12 | | |
| `Lion` | `w -= η (sign(β₁ m + (1-β₁) g) + λ w)`; `m = β₂ m + (1-β₂) g` | `m` | 4 | `β=(0.9,0.99)`, `η` 3-10x smaller than Adam | memory-light |
| `LAMB` / `LARS` | layer-wise trust ratio `‖w‖/‖update‖` | like Adam / SGD | 8 / 4 | | large batch (32k+) |
| `Sophia` (`SophiaG`) | `w -= η clip(m / max(γ h, ε), ρ)`; diagonal Hessian EMA `h` every `k` steps | `m`,`h` | 8 | `ρ=0.04`, `k=10`, `β=(0.965,0.99)` | LLM pre-training |
| `Shampoo` / `SOAP` | Kronecker-factored preconditioners `L^{-1/4} G R^{-1/4}` (SOAP: Adam in the preconditioner eigenbasis) | `L`,`R` (+eigenbasis) | `O(d_in² + d_out²)` per matrix | precondition every `10` steps, block size `1024` | large 2-D weights |
| `Muon` | momentum, then Newton-Schulz orthogonalisation of the update matrix (quintic, `ns_steps=5`) | `m` | 4 | `η=0.02`, `μ=0.95` | 2-D hidden weights (embeddings/norms stay on AdamW) |
| `Prodigy` / `D-Adaptation` | learning-rate-free distance estimation | 3 | 12 | `η=1.0` | no LR tuning |
| `ScheduleFree AdamW` | interpolation + averaging replaces LR decay | `z`,`v` | 8 | | no schedule |
| `SAM` / `ASAM` | two-step: ascent `ε̂ = ρ g/‖g‖` (ASAM: scaled by `|w|`) then descent at `w+ε̂` | scratch `ε̂` | +4 | `ρ=0.05` (ASAM `0.5`) | flat minima, `2x` cost |
| `Lookahead` | slow weights `φ += α (θ - φ)` every `k` fast steps | `φ` | +4 | `k=5`, `α=0.5` | wrapper |
| `SWA` / `EMA` of weights | running average `w̄ = d w̄ + (1-d) w` | `w̄` | +4 | EMA `d=0.9999` | evaluation weights |
| `PagedAdamW8bit`, `Lion8bit`, `AdamW4bit` | block-wise quantised moments (block `2048`/`256`) | quantised `m`,`v` + scales | `~2-2.5` / `~1.1` | Section 7A | VRAM-constrained fine-tuning |
| `Adam-mini` | one `v` per parameter block (head/neuron) | `m`, block-`v` | `~4.1` | | memory-light |

Mathematical conventions fixed by the engine: bias correction uses the *step count after increment*; `ε` is added outside the square root; decoupled weight decay multiplies by the *current* learning rate (including schedule); `weight_decay` is never applied to biases and norm gains by default (`wd_exclude: [bias, norm.*]`); `foreach`-style fusion (one kernel over all parameters of a group) is the default, per-tensor loops only when `deterministic` or debugging.

Parameter groups: `ParamGroup{ params: $plist[$param[float32]], lr, weight_decay, betas, eps, wd_exclude, lr_scale, grad_clip }`, with per-group overrides (layer-wise LR decay, embedding LR, adapter LR for LoRA). `lr_scale` multiplies the scheduled LR.

## 4A.2 4A.2 Learning-Rate Schedules
| Schedule | Formula (`t` step, `T` total, `w` warmup) | Parity |
| :--- | :--- | :--- |
| `ConstantLR` / `LinearWarmup` | `η·min(1, t/w)` | `LinearLR`, `get_linear_schedule_with_warmup` |
| `StepLR`, `MultiStepLR` | `η γ^{⌊t/s⌋}` | same names |
| `ExponentialLR` | `η γ^t` | same |
| `PolynomialLR` | `η (1 - t/T)^p` | same |
| `CosineAnnealing` | `η_min + ½(η-η_min)(1+cos(πt/T))` | `CosineAnnealingLR`, `optax.cosine_decay_schedule` |
| `CosineWarmRestarts` | cosine with period `T_i = T_0 · mult^i` | `CosineAnnealingWarmRestarts` |
| `OneCycle` | warmup to `η_max` (`pct_start=0.3`), anneal to `η_max/div_final` | `OneCycleLR` |
| `CyclicLR` | triangular/triangular2/exp_range between `η_min`, `η_max` | `CyclicLR` |
| `InverseSqrt` | `η·min(t^{-1/2}, t·w^{-3/2})` | Transformer paper (Noam) |
| `WSD` (warmup-stable-decay) | linear warmup, constant, then decay (`10-20%` of `T`) | MiniCPM/LLaMA-3 style |
| `ReduceOnPlateau` | multiply by `factor=0.1` after `patience` epochs without `min_delta` improvement | `ReduceLROnPlateau` |
| `ChainedScheduler` / `SequentialLR` | composition | same |
Schedules are pure functions `lr(step) -> float64` (`COMPUTE`), evaluated on the host once per optimizer step and passed to the fused kernel as a scalar; they are checkpointed with the optimizer (step counter only).

## 4A.3 4A.3 Mixed Precision and Loss Scaling
| Mode | Master weights | Compute dtype | Loss scaling | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `fp32` | fp32 | fp32 (TF32 matmul optional) | none | reference |
| `bf16` | fp32 (or bf16 + Kahan compensation) | bf16 | **none** (8-bit exponent) | default on Ampere+/MI300/TPU |
| `fp16` | fp32 | fp16 | dynamic `GradScaler` | init `2^16`, growth factor `2`, backoff `0.5`, growth interval `2000` clean steps, floor `2^-8` below which `ERR_WUBE_SCALE_UNDERFLOW` |
| `fp8` (`e4m3` fwd, `e5m2` bwd) | fp32/bf16 | fp8 + per-tensor scale | delayed scaling (`amax` history `1024`, margin `0`) | Section 7A item 3 |
| `nvfp4` / `mxfp4` | bf16 | 4-bit micro-block (`16`/`32` elements) + fp8 scale | per-block | training research-grade; stochastic rounding on gradients |
Protocol per step (`GradScaler`): `scaled_loss = loss * S`; backward produces scaled gradients; `unscale` multiplies by `1/S` *in fp32* while checking `isfinite` in the same fused kernel (one pass); on non-finite: skip `@param.chg`, `S *= backoff`; after `growth_interval` clean steps `S *= growth`. Stochastic rounding is used when casting updates to bf16/fp8 master copies; gradient accumulation always sums in fp32.

## 4A.4 4A.4 Gradient Accumulation, Clipping and Regularisation
- **Accumulation**: `accumulate(n)` runs `n` micro-batches, divides the loss by `n`, and commits once; the non-synchronised micro-steps skip the all-reduce (`no_sync` window).
- **Clipping order**: unscale -> (optional per-value clip) -> global-norm clip (`max_global_norm` default `1.0`; norm computed in fp32 with Kahan-compensated tree reduction, `O(P)` and one all-reduce of a scalar) -> AGC (per-unit) -> optimizer step. Clipping coefficient `min(1, max_norm / (norm + 1e-6))`.
- **Regularisation**: decoupled `weight_decay`, `L1` via proximal soft-threshold step, gradient noise injection (`η/(1+t)^0.55` variance schedule), label smoothing and dropout live in `$std::dl`, not in this engine.

## 4A.5 4A.5 Distributed Update
| Strategy | What is sharded | Communication per step | Vetra mapping |
| :--- | :--- | :--- | :--- |
| Data parallel (DDP) | nothing (replicated) | all-reduce of gradients, bucket `25 MiB`, overlapped with backward | `$pshard` replicated; AllReduce over RDMA (see [`networking-and-distributed.md`](networking-and-distributed.md)) |
| ZeRO-1 / ZeRO-2 / ZeRO-3, FSDP | optimizer state / +gradients / +parameters | reduce-scatter + all-gather | `$pshard` over `$tier1_vram`, moments in `$tier2_dram`/`$tier3_cxl` |
| Tensor parallel | weight matrices split by rows/cols | all-reduce / all-gather inside layers | `$pslice` |
| Pipeline parallel | layers split across ranks | point-to-point activations | `$ppl` stages with `GPipe`, `1F1B` (bubble `(p-1)/(m+p-1)`), interleaved, `ZeroBubble` |
| Gradient compression | n/a | PowerSGD (rank `r`), top-k + error feedback, 1-bit Adam/LAMB | optional `CompressedAllReduce`; error-feedback residual kept in `$preg` |
All collectives are `ASYNC` (`$handle[T]`, completion via RDMA `$intr`) and overlap with compute; a collective that does not complete within `collective_timeout_ms` (default `300_000`) raises `ERR_WUBE_ALLREDUCE_FAILED` and the step is rolled back (Section 9.5). Determinism across ranks requires `deterministic = true` (fixed reduction tree) because floating-point addition is not associative.

---

# 5. MEMORY & COMPUTE ALTERNATIVES (SOLVING THE LOCKING PROBLEM & $O(L)$ MEMORY WALL)

## 5.1 5.1 Selective Gradient Checkpointing & $O(1)$ Reversible Networks
Instead of storing every activation tensor $h_0 \dots h_L$ ($O(L \cdot B \cdot S \cdot d)$ VRAM), Vetra supports two complementary memory-compression mechanisms:
1. **`SelectiveCheckpointPlan`**: Differentiates compute-bound operations (`MUST_SAVE`: linear/matmul outputs, Flash-SDPA attention weights, MoE dispatch states) from memory-bandwidth-bound ops (`MUST_RECOMPUTE`: `RMSNorm`, `LayerNorm`, `GELU`, `SwiGLU` elementwise, dropout masks). Only ~`12–18%` of forward activations are retained (or asynchronously DMA-streamed via `$vmem` `page_migrate`), saving `~70–85%` `$tier1_vram` with `<15%` compute overhead. Binomial $\sqrt{L}$ scheduling handles deeper residual stacks.
2. **`ReversibleResidualBlock`**: Uses two coupled half-streams $(x_1, x_2)$ with invertible updates:
   $$y_1 = x_1 + F(x_2), \qquad y_2 = x_2 + G(y_1)$$
   During backward VJP, exact input activations are reconstructed algebraically on the fly ($x_2 = y_2 - G(y_1),\ x_1 = y_1 - F(x_2)$), giving **$O(1)$ activation memory** independent of depth $L$ without storing intermediate checkpoints.


```vetra
$struct: SelectiveCheckpointEntry {
    str op_name;
    CheckpointTierPolicy policy;
    u64 approx_bytes;
}

$cls: "SelectiveCheckpointPlan" {
    $field: $arr[SelectiveCheckpointEntry] entries;
    $field: bool binomial_sqrt_schedule;
    $field: float64 max_vram_fraction;

    $mtd: "new"(bool binomial_sqrt_schedule <- true, float64 max_vram_fraction <- 0.70) -> SelectiveCheckpointPlan;
    $mtd: "add_rule"(str op_name, CheckpointTierPolicy policy, u64 approx_bytes <- 0u) -> &$cslf;
    $mtd: "wrap_ppl_stage"(str stage_id, Fn[$preg[float32]($preg[float32])] stage_fn, $preg[float32] x) -> $preg[float32];
    $mtd: "estimated_vram_savings_ratio"() -> float64;
}

$cls: "ReversibleResidualBlock" {
    $field: Any f_branch;
    $field: Any g_branch;

    $mtd: "new"(Any f_branch, Any g_branch) -> ReversibleResidualBlock;
    $mtd: $fw(&$preg[float32] x1, &$preg[float32] x2) -> ($preg[float32], $preg[float32]);
    $mtd: "reconstruct_and_vjp"(&$preg[float32] y1, &$preg[float32] y2, &$preg[float32] dy1, &$preg[float32] dy2) -> ($preg[float32], $preg[float32]);
}
```

## 5.2 5.2 Decoupled Neural Interfaces & Synthetic Gradients (`DNI`)
To shatter **Backward Locking** and **Update Locking**, every module/stage $l$ pairs with a compact auxiliary **`SyntheticGradientCritic`** $M_l(h_l, y_{\text{label}})$ predicting $\hat{\delta}_l \approx \frac{\partial \mathcal{L}}{\partial h_l}$ *the instant stage $l$ completes its forward pass*:
1. Layer $l$ computes $h_l = F_l(h_{l-1})$ and immediately evaluates $\hat{\delta}_l = M_l(h_l)$ in `$tier0_cache` / local HBM3.
2. Layer $l$ computes local parameter gradients $\nabla_{W_l} = \hat{\delta}_l \frac{\partial h_l}{\partial W_l}$ and triggers **`@param.chg`** immediately (**`LockingSemantics::UpdateUnlocked`**) without stalling for downstream layers $l+1 \dots L$.
3. Asynchronously in a parallel `$tc` `$routine`, stage $l+1$'s arrival provides a true/bootstrapped target $\delta_l^{\text{boot}} = \hat{\delta}_{l+1} \frac{\partial h_{l+1}}{\partial h_l}$, updating critic $M_l$ via $\mathcal{L}_{\text{critic}} = \|\hat{\delta}_l - \delta_l^{\text{boot}}\|_2^2$ (with EMA target stabilization in `$pbuf`). If $\|\hat{\delta}_l - \delta_l^{\text{boot}}\|$ explodes or NaNs, the engine raises **`SyntheticGradDivergenceError` (`E6007`)** or cleanly drops back to exact VJP.

```vetra
$struct: SyntheticGradDivergenceError {
    u32 code <- 6007u;
    str error_id <- "E6007";
    str critic_stage_id;
    float64 critic_mse;
    str message;
}

$cls: "SyntheticGradientCritic" {
    $field: str stage_id;
    $field: $param[float32] proj_w;
    $field: $param[float32] proj_b;
    $field: $pbuf[float64] loss_ema;
    $field: u32 warmup_vjp_steps;
    $field: float64 max_mse_threshold;
    $field: float64 $_tape_secret_seed; # Non-inheritable $_ internal entropy seed

    $mtd: "new"(str stage_id, usize hidden_dim, Option[usize] num_classes <- None, u32 warmup_vjp_steps <- 200u, float64 max_mse_threshold <- 50.0) -> SyntheticGradientCritic;
    $mtd: "predict_grad"(&$preg[float32] h_out, Option[&TorchTensor[i64]] cond_label <- None) -> $preg[float32];
    $mtd: "update_critic_bootstrap"(&$preg[float32] h_out, &$preg[float32] bootstrap_target_grad, float64 critic_lr <- 1e-3) -> Result[float64, SyntheticGradDivergenceError];
}

$cls: "SyntheticGradientEngine" {
    $field: $plist[SyntheticGradientCritic] critics;
    $field: LockingSemantics unlock_mode;

    $mtd: "new"(LockingSemantics unlock_mode <- LockingSemantics::UpdateUnlocked) -> SyntheticGradientEngine;
    $mtd: "attach_critic"(SyntheticGradientCritic critic) -> &$cslf;
    $mtd: "step_unlocked_stage"(usize stage_idx, $mut Any layer_module, &$preg[float32] h_in, float64 lr) -> Result[$preg[float32], SyntheticGradDivergenceError];
}
```

## 5.3 5.3 Weight-Symmetry-Free Feedback Alignment (`FA`, `DFA`, `DTP`)
To resolve **Biological Implausibility** (the Weight Transport problem requiring exact $W_l^T$ on backward connections), Vetra provides immutable random feedback matrices $B_l$ stored in non-trainable **`$pbuf`** buffers:
- **Feedback Alignment (`FA`)**: Replaces $W_{l+1}^T \delta_{l+1}$ with $B_l \delta_{l+1}$; forward weights $W_l$ spontaneously rotate to align with $B_l^T$, driving $\delta_l$ into the same descending half-space ($\delta_{\text{FA}}^T \delta_{\text{BP}} > 0$).
- **Direct Feedback Alignment (`DFA`)**: Projects the global output error $e = \hat{y} - y$ directly to every hidden layer simultaneously ($\delta_l = (B_l^{\text{direct}} e) \odot f'(a_l)$), achieving **Backward Unlocking** and **Asymmetric Bio-Plausibility** together.
- **Difference Target Propagation (`DTP`)**: Computes layer targets $\hat{h}_l = h_l - G_l(h_{l+1}) + G_l(\hat{h}_{l+1})$ using learned approximate inverses $G_l$ instead of linear derivatives.

```vetra
$enum: FeedbackAlignmentKind { FA, DFA, DTP }

$cls: "FeedbackAlignmentBridge" {
    $field: FeedbackAlignmentKind kind;
    $field: $pbuf[float32] fixed_feedback_b; # Non-grad random matrix B_l (eliminates W_l^T symmetry)
    $mtd: "new"(FeedbackAlignmentKind kind, usize in_err_dim, usize layer_dim, float64 std_scale <- 0.05) -> FeedbackAlignmentBridge;
    $mtd: "propagate_error"(&$preg[float32] error_signal, &$preg[float32] act_deriv) -> $preg[float32];
}

$cls: "FeedbackAlignmentEngine" {
    $field: FeedbackAlignmentKind mode;
    $field: $plist[FeedbackAlignmentBridge] bridges;
    $mtd: "new"(FeedbackAlignmentKind mode <- FeedbackAlignmentKind::DFA) -> FeedbackAlignmentEngine;
    $mtd: "backward_local_alignment"(&$preg[float32] output_error, &$plist[$preg[float32]] act_derivs) -> $plist[$preg[float32]];
}
```

## 5.4 5.4 Hinton's Forward-Forward (`FF`) Algorithm, Predictive Coding & Equilibrium Propagation
The **Forward-Forward (`FF`) Engine** replaces the forward-backward pair completely with **two strictly local forward passes**:
1. **Positive Pass ($x^+$)**: Feeds real data paired with its true label overlay; each layer pushes its local Goodness $G_l(h^+) = \sum_j (h_{l,j}^+)^2 > \theta$.
2. **Negative Pass ($x^-$)**: Feeds corrupted/hybrid-label data (e.g., mismatched class overlay or interpolated image/mask); each layer pushes Goodness $G_l(h^-) < \theta$.
3. **Symmetry-Free Local Objective**: Optimizes $\mathcal{L}_{\text{FF}}^{(l)} = \log\left(1 + \exp\left(-(G_l(h^+) - \theta)\right)\right) + \log\left(1 + \exp\left(+(G_l(h^-) - \theta)\right)\right)$ locally per layer using its own `@param.chg`, with **zero backward pass across layers**.
4. **L2 Strip Normalization Invariant**: Before passing $h_l$ to layer $l+1$, **`ForwardForwardLayer`** divides by $\|h_l\|_2$ (`strip_norm`), erasing length/goodness information so downstream layers must extract new relational features rather than exploiting upstream magnitude.

```vetra
$cls: "GoodnessMetric" {
    $field: float64 threshold_theta;
    $mtd: "new"(float64 threshold_theta <- 2.0) -> GoodnessMetric;
    $mtd: "compute_goodness"(&$preg[float32] hidden_h) -> $preg[float32]; # Mean/Sum h^2
    $mtd: "ff_contrastive_loss"(&$preg[float32] g_pos, &$preg[float32] g_neg) -> $preg[float32];
}

$cls: "ForwardForwardLayer" {
    $field: $param[float32] weight;
    $field: $param[float32] bias;
    $field: GoodnessMetric goodness;

    $mtd: "new"(usize in_features, usize out_features, float64 threshold_theta <- 2.0) -> ForwardForwardLayer;
    $mtd: "strip_layer_norm"(&$preg[float32] h) -> $preg[float32]; # Passes unit-direction only upward
    $mtd: "train_local_dual_pass"(&$preg[float32] x_pos, &$preg[float32] x_neg, float64 lr <- 0.03) -> ($preg[float32], $preg[float32], float64);
}

$cls: "ForwardForwardEngine" {
    $field: $plist[ForwardForwardLayer] layers;
    $mtd: "new"(&$plist[ForwardForwardLayer] layers) -> ForwardForwardEngine;
    $mtd: "overlay_label"(&TorchTensor[float32] x, &TorchTensor[i64] label_ids, usize num_classes <- 10u) -> TorchTensor[float32];
    $mtd: "train_batch"(&TorchTensor[float32] x_real, &TorchTensor[i64] y_real, usize num_classes <- 10u, float64 lr <- 0.03) -> float64;
    $mtd: "predict"(&TorchTensor[float32] x, usize num_classes <- 10u) -> TorchTensor[i64];
}

$cls: "PredictiveCodingNetwork" {
    # Biologically plausible hierarchical local prediction error eps_l = h_l - f(W_l * h_{l+1})
    $field: $plist[$param[float32]] generative_weights;
    $field: u32 infer_steps;
    $field: float64 infer_rate;
    $mtd: "new"(&$arr[usize] dims, u32 infer_steps <- 20u, float64 infer_rate <- 0.1) -> PredictiveCodingNetwork;
    $mtd: "relax_and_update"(&TorchTensor[float32] x_obs, &TorchTensor[float32] y_target, float64 weight_lr <- 1e-3) -> float64;
}

$cls: "EquilibriumPropEngine" {
    # Scellier & Bengio Equilibrium Propagation: Free fixed-point vs weakly nudged beta fixed-point
    $field: float64 beta_nudge;
    $field: u32 settle_steps;
    $mtd: "new"(float64 beta_nudge <- 0.1, u32 settle_steps <- 30u) -> EquilibriumPropEngine;
    $mtd: "contrastive_hebbian_step"($mut Any energy_model, &TorchTensor[float32] x, &TorchTensor[float32] y, float64 lr <- 1e-3) -> float64;
}
```

## 5.5 5.5 Mode Selection, Costs and Execution Classes

| Mode (`BackpropMode`) | Activation memory | Extra compute | Locking | Quality vs exact BP | Exec of its step | Use when |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `ReverseAutodiffVJP` | `O(L·B·S·d)` | `1x` | Locked (F/B/U) | exact | ASYNC | models that fit memory |
| `ForwardAD_JVP` | `O(1)` per tangent | `n` tangents for `n` inputs | n/a | exact | ASYNC | few inputs, many outputs; Jacobian-vector products |
| `CheckpointedVJP` | `O(√L)` segments (binomial) or `~12-18%` selective | `+1` forward on recomputed spans (`≈ +33%` step time) | Locked | exact (bitwise equal under `deterministic`) | ASYNC | long context / deep nets |
| `ReversibleO1` | `O(1)` in depth | `+1` forward through `F`,`G` per block; reconstruction error `~1e-6` relative in fp32 | Locked | exact up to round-off (needs invertible blocks, so no stride/pooling) | ASYNC | very deep residual stacks |
| `SyntheticGradientDNI` | local only | critic forward/backward `~5-10%` | Backward + Update unlocked | approximate; bounded by critic MSE (`max_mse_threshold`) | ASYNC | pipeline-parallel, model-parallel latency hiding |
| `FeedbackAlignmentFA` / `DirectFeedbackAlignmentDFA` | `O(1)` per layer (no weight transport) | `~1x` | Backward unlocked (DFA fully) | lower than BP on deep/convolutional nets; competitive on MLPs/transformers with care | ASYNC | neuromorphic/analog targets, research |
| `ForwardForwardFF` | `~2x` inference (two passes), no tape | `2x` forward per step | none (layer-local) | lower on large tasks; good for local-learning hardware | ASYNC | edge/on-device, BP-free research |
| `PredictiveCodingPC` | `O(L·d)` activities, `infer_steps` (default `20`) relaxations | `infer_steps x` | local | matches BP in the limit of small `infer_rate` | ASYNC | biologically plausible, energy-based |
| `EquilibriumPropEP` | `2 x` free/nudged states | `settle_steps x` (default `30`) | local | approaches BP as `β → 0` | ASYNC | energy-based/Hopfield-type models |

Checkpoint arithmetic: with `L` layers and `k` evenly spaced checkpoints, stored activations are `k + L/k` layer-sized tensors, minimised at `k = √L`; recomputation costs one extra forward pass over each segment. `SelectiveCheckpointPlan` (default `max_vram_fraction = 0.70`) saves only compute-bound outputs and recomputes bandwidth-bound ones, so extra time is `<15%` rather than `~33%`. Every checkpoint boundary is committed through the `__pipeline__` slot commit gate (Section 9.7); the tensors themselves migrate asynchronously (`page_migrate`) to `$tier2_dram`/`$tier3_cxl`/`$tier4_zram` and prefetch two layers ahead.

DNI details: critic default is a linear map (`proj_w`, `proj_b`) from `h_l` (and the one-hot label for conditional DNI) to `δ̂_l`, initialised to zero so training starts as plain SGD without gradient; `warmup_vjp_steps = 200` trains critics from true gradients before updates are unlocked. FF details: goodness `G = Σ h²` (default) or mean of squares; threshold `θ = 2.0`; negative samples come from wrong-label overlays (supervised) or hybrid images (unsupervised); inference sums goodness over layers `2..L` for each candidate label (`num_classes x` forward passes, batched).

---

# 6. PHASE-0 SPECIAL ENGINE-ONLY DUNDER CONTROLS (`__wube_*__`) & STARTUP JIT COMPILATION

Per [`dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md) and [`interpreter-engine.md`](interpreter-engine.md), the weights update engine runs hot nested loops over millions of `$param` / `$preg` scalars. To guarantee zero runtime warmup stutter on Interpreter Tier-2/3 JIT and pre-partitioned `$vmem` arenas before execution step `0`, Vetra registers **8 unique, closed-registry Phase-0 `__wube_*__` singletons**:

| Dunder (`__xxx__`) | Inner Len | SIMD Slot Format | Unique Phase-0 Engine Target |
| :--- | :-: | :-: | :--- |
| **`__wube_mode__`** | `9` | `128-bit` (`<= 12` ch) | Active credit-assignment paradigm (`vjp_ppl`, `ckpt_vjp`, `reversible`, `dni_unlock`, `dfa`, `ff_dual`, `pc`, `ep`) |
| **`__wube_clip__`** | `9` | `128-bit` (`<= 12` ch) | Phase-0 global gradient clipping policy (`l2_norm`, `agc`, `value`, `agc_rate`) & initial AMP `GradScaler` factor |
| **`__wube_ckpt__`** | `9` | `128-bit` (`<= 12` ch) | Phase-0 selective checkpoint policy (`sqrt_l`, `selective`, `reversible`) & async tier offload threshold |
| **`__wube_dni__`** | `8` | `128-bit` (`<= 12` ch) | Phase-0 Synthetic Gradient (`DNI`) critic warmup steps, target EMA decay, and `UpdateUnlocked` / `BackwardUnlocked` mode |
| **`__wube_ff__`** | `7` | `128-bit` (`<= 12` ch) | Phase-0 Forward-Forward goodness threshold $\theta$, dual-pass pairing policy, and unit L2 strip-norm toggle |
| **`__wube_jit__`** | `8` | `128-bit` (`<= 12` ch) | Phase-0 Tier-2/3 JIT immediate OSR bypass & ahead-of-step pre-compilation for fused VJP + `@param.chg` kernels |
| **`__wube_preg_slot_map__`** | `18` | `256-bit` (`<= 28` ch) | Pre-partitioned `$vmem` HBM3/DRAM/CXL `$preg` gradient, optimizer moment ($m_t, v_t, h_t$), and checkpoint arena layout |
| **`__wube_jit_kernel_table__`** | `21` | `256-bit` (`<= 28` ch) | Pre-compiled fused backward-VJP + optimizer update machine-code dispatch table bound at interpreter/JIT startup |

- **Strict Scope Rule (`E0801..E0808`, `ERR_MOD_501`)**: `__wube_*__` controls exist **ONLY** at top-level Phase-0 scope (evaluated before compilation and JIT warmup). Any `__xxx__` inside `$fn`, `$routine*`, `$cls`, `$struct`, `$trait`, or `$export` is a fatal compile error (`E0801..E0803`). Inside engine classes, internal state/helpers strictly use **`$_`** / **`_$`** / **`$_..._$`** (such as `$_tape_secret_seed`, `commit_preg_inplace_$`, `$_unscale_preg_slots_$`).

```vetra
# ==============================================================================
# TOP-LEVEL PHASE-0 ENGINE BOOTSTRAP (Executed BEFORE step 0, JIT & $main)
# ==============================================================================
__wube_mode__             <- { $paradigm: "ckpt_vjp"; $locking: "LockedSequential"; };
__wube_clip__             <- { $policy: "agc"; $agc_rate: 0.01; $init_scale: 65536.0; };
__wube_ckpt__             <- { $strategy: "selective"; $sqrt_segments: true; $offload_tier: $tier2_dram; };
__wube_jit__              <- { $precompile_step0: true; $tier: 3; $osr_bypass: true; $fuse_param_chg: true; };
__wube_preg_slot_map__    <- [ ($slot: "grad", $tier: $tier1_vram), ($slot: "adam_m_v", $tier: $tier2_dram), ($slot: "ckpt_boundary", $tier: $tier3_cxl) ];
__wube_jit_kernel_table__ <- [ "fused_rms_vjp", "fused_swiglu_vjp", "fused_adamw_param_chg", "agc_norm_reduce" ];
```

---

# 7. VETRA `$vmem` OPTIMIZATION SCENARIOS FOR BACKPROP & WEIGHTS UPDATION

Leveraging Vetra's 256-bit Unified Virtual Memory (`$vmem`, [`memory-safety.md`](memory-safety.md)) and custom allocators (`$std::mem`, [`std-mem-library.md`](../std/core/std-mem-library.md)), the engine eliminates traditional PyTorch/CUDA PCIe bounce buffers, HBM3 fragmentation, and OOM stalls across **8 high-impact `$vmem` optimization scenarios (A-H)**:

| Scenario | Traditional Bottleneck | Vetra `$vmem` Mechanism Applied | Net Training Gain |
| :--- | :--- | :--- | :--- |
| **A. Tiered Checkpointing & Async DMA** | Storing $O(L \cdot B \cdot S \cdot d)$ activations exhausts HBM3 VRAM or stalls on synchronous `cudaMemcpy`. | `MUST_SAVE` boundary checkpoints stream via non-blocking `page_migrate(...)` ($tier1_vram <-> $tier2_dram / $tier3_cxl / LZ4 $tier4_zram); `MUST_RECOMPUTE` ops die in scope-bound `$own` RAII (`0 ms`) or `$tier0_cache` SRAM. | Cuts HBM3 footprint `65%–85%` while hiding PCIe/CXL latency behind matmuls. |
| **B. ZeRO-Style `$preg` Optimizer Tiering** | FP32 master weights + AdamW $m_t, v_t$ / SophiaG $h_t$ ($12\text{–}16\text{ B/param}$) dwarf model weights in HBM3. | Keep BF16/FP8 `$param` pinned in `$tier1_vram` (`2.4 TB/s`); shard FP32 moments in HugePages-backed `$tier2_dram`/`$tier3_cxl` via `__wube_preg_slot_map__` + `__vmem_numa__`; prefetch micro-tiles to `$tier0_cache` during `@param.chg`. | Fits $4\times\text{–}8\times$ larger `$ppl` LLMs on identical GPU HBM3 capacity. |
| **C. `compact_64` / `medium_128` / `extended_256` & `$tny-ptr`** | 64-bit host/device pointer translation & bloated autograd node headers waste L1/L2 cache. | Use `compact_64` (`8 B`) + `16-bit $tny-ptr` micro-routine VJP frames in 64 KB SRAM slabs intra-node; switch to `medium_128` for CXL ZeRO-Offload and `extended_256` for direct cross-node RDMA `$pshard` `AllReduce`. | Preserves full L1/L2 cache line density and zero host-device marshalling. |
| **D. Zero-Copy `$move`, NLL Borrow & Epoch `ArenaAllocator` + `$dfrag`** | Dynamic sequence lengths & sparse MoE `$ppl` routes fragment CUDA caching allocators and trigger stalls. | Transfer checkpoint slabs across `$handle` offload queues via zero-copy `$move`; NLL allows lock-free concurrent `$ref` reads right up to exclusive `$mut_ref` `@param.chg`; per-step `ArenaAllocator` + `$dfrag` (`$coalesce_hugepages: true`) eliminates slab holes. | Near-zero allocator tail latency and contiguous SIME coalesced loads. |
| **E. `$tc` Traffic Controller QoS Arbitration** | Background checkpoint I/O & telemetry saturate PCIe/memory bandwidth and starve active backward GEMMs. | Pin active VJP GEMMs & `@param.chg` writes to `$tc` `$p0` (`weight: 60`, preemptive), checkpoint prefetch to `$p1`, and `$tier5_storage` (`NVMe direct_io`) checkpoint saves to `$p2` throttled at `$high_watermark: 0.85`. | Deterministically shields backward critical path from background spill stalls. |
| **F. Near-Zero-Tape Modes (`DNI` & `FF`) + MPK Isolation** | Global backward graphs prevent streaming async training; stray bad gradients can corrupt frozen state. | **`DNI`** keeps only local `$tier0_cache`/small HBM3 slice + critic `$pbuf` (`$move` across `MIME`); **`FF`** ping-pongs $x^+/x^-$ inside a single double-buffered `$tier0_cache`/`$tier1_vram` slab (~`2x` inference mem); Intel MPK / ARM PKEY + guard pages isolate frozen `ml::*` experts from trainable `dl::*` slabs. | Unlocks parallel updates, slashes training memory to near-inference size, prevents `SIGSEGV`. |
| **G. Host/VPS Singleton `$vmem`, Async `CPU + GPU + MPU`, `Origin ± Delta`, Exponential Clones, ECC Failover & Single-Slot Portable Checkpoints (`__stackpointer__` + `$tc` + `__vetragot__`)** | Legacy toolchains isolate CPU+RAM vs. GPU+VRAM, collide across concurrent scripts, suffer silent data corruption (`SDC`) from HBM3/DDR5 bit-flips, lose days of training on sudden power loss, bloat disks with multi-TB checkpoints, and fail to resume on different GPUs/nodes. | One host/VPS singleton `$vetra_host_ctrl` + unified `$vmem` isolates concurrent `.vtra` training/inference jobs (`task_namespace_id`, `E8310`). **GPU TensorCores, MPU/NPU tiles, and CPU AVX-512/AMX cores co-execute asynchronously** (`< 1 ns` fast-path) while wait-free `$async_shadow_ring` daemons overlap `got_epoch++` CSPRNG rotation (`<= 15%` `$bg_bw_cap_pct`), **cross-job `Origin ± Delta` dedup** + CoW, **`2^k` exponential clone spawning & minimal-load despawn** (`E8311`), and **hardware ECC `CE`/`DUE` parity reconstruction (`E8312`)** against HBM3/DDR5 bit-flips. Periodically (and within `5–20 ms` on `PWR_FAIL` `IST1`/`IST2`, `E8313`), full `$param`/`$preg`/optimizer/RNG/GPU state is **losslessly hypercompressed** (zero-RLE + `Origin ± Delta` + exponent-mantissa shuffle + `Zstd`/`FSE`), **backend-AEAD-encrypted**, and atomically overwritten into **1 ping-pong slot** in boot-adjacent `$boot_hot_ckpt_zone` (deleted immediately on clean finish; retained `30m..7d` on fault before auto-reap, `E8314`)—enabling seamless same-host revival or migration onto different GPUs/CPUs (`E8309` contained). | Bit-flip-safe multi-job training, `O(1)` encrypted hot checkpoints & cross-hardware resume. |
| **H. Quantized Low-Bit & QLoRA Backprop + Time-Async `$vmem` Overlap (`$std::quant`)** | Full-precision weights, FP32 optimizer states, and FP16 activations still hit HBM3 capacity ceilings and stall on synchronous host-device paging during fine-tuning and QAT. | Bit-pack frozen base weights in `NF4`/`INT4`/`AWQ`/`GPTQ`/`EXL2`/`GGUF` `$pbuf` slabs protected by `MPK` `PKEY_FROZEN_QBASE` (`4x–8x` VRAM savings), train `BF16` `$param` LoRA/DoRA adapters (`PKEY_TRAINABLE_ADAPTER`), run `FP8 E4M3/E5M2` & `NVFP4` delayed-scaling + `FakeQuantize` STE, page `PagedAdamW8bit` states asynchronously via `$async_shadow_ring` + `$tc` + `got_epoch++` EBR, and compress saved activations/KV-cache to `FP8`/`INT8`. | Fits `65B–405B` fine-tuning & QAT on single-node GPUs with zero paging stalls. |

```vetra
$cls: "VmemBackpropOptimizer" {
    $field: str address_mode; # "compact_64" | "medium_128" | "extended_256"
    $mtd: "configure_step_arena"(u64 arena_bytes) -> void;
    $mtd: "prefetch_ckpt_tier"(&$preg[float32] handle, str from_tier, str to_tier) -> void;
    $mtd: "compact_moe_grad_slabs"(float64 frag_threshold <- 0.25) -> bool;
    $mtd: "enable_elastic_compute_and_storage_routing"(float64 gpu_high_wm <- 0.85, float64 cpu_high_wm <- 0.85, bool spill_to_storage <- true) -> void;
    $mtd: "configure_hetero_coexec_mesh"(bool enable_cpu_amx <- true, bool enable_gpu_tensorcore <- true, bool enable_mpu_npu <- true, bool barrier_free_cross_fetch <- true) -> void;
    $mtd: "bind_quantized_base_pbuf"(u64 slab_id, str quant_format, u32 bits, bool mpk_readonly) -> bool;
    $mtd: "alloc_qlora_adapter_param"(u64 base_slab_id, u32 rank, str dtype <- "bf16") -> u64;
    $mtd: "page_adamw8bit_async"(u64 opt_slab_id, str from_tier, str to_tier, u64 tc_target) -> bool;
    $mtd: "advance_tc_shadow_ring"(u64 tc_step, bool dni_shield, bool ff_speculative) -> u64;
}
```

---

# 7A. QUANTIZED BACKPROPAGATION & COMPRESSION-AWARE WEIGHT UPDATES (`$std::quant` + `$vmem`)

WUBE integrates directly with [`std-quantization-compression-library.md`](../std/ml-dl/std-quantization-compression-library.md) (`$std::quant`) and [`memory-safety.md`](memory-safety.md#151-quantized-low-bit-vmem-slab-packing-mpk-isolation--pagedadamw8bit-tiering) so quantization is not merely an inference post-processing step, but a first-class memory-saving execution mode throughout forward, backward, and optimizer updates:

1. **QLoRA & Frozen-Base Adapter Backprop (`QloraBackpropAdapter`)**:
   - Base weights stay packed in `NF4` (NormalFloat4 with double quantization), `INT4`, `AWQ`, `GPTQ`, or `EXL2` `$pbuf` slabs pinned with `MPK`/`PKEY_FROZEN_QBASE` (read-only).
   - During forward and backward matmuls, tiles stream through `$tier0_cache` SRAM via `dequantize_tile_sram` on-the-fly (`4x–8x` VRAM savings) without ever materializing full-precision base weights in `$tier1_vram`.
   - Gradients flow only into trainable `BF16`/`FP16` `$param` low-rank adapters (`lora_a`, `lora_b`, optional `dora_mag`) isolated under `PKEY_TRAINABLE_ADAPTER`.
2. **Quantization-Aware Training (QAT) & Straight-Through Estimator (`FakeQuantSteKernel`)**:
   - Forward pass simulates `INT8`, `INT4`, or `INT2` quantization (`round(x / scale) + zero_point` clamped to `[qmin, qmax]`); backward pass applies the Straight-Through Estimator (`STE`), passing gradients unattenuated inside `[qmin, qmax]` and zeroing out-of-range outliers while computing `LSQ` / `PACT` learnable scale gradients.
3. **FP8 & NVFP4 Delayed-Scaling Backprop (`Fp8DelayedScaleTracker`)**:
   - Maintains a lock-free rolling `amax` history ring in `$vmem` for `fp8_e4m3` (forward activations & weights), `fp8_e5m2` (backward gradients), and `NVFP4`/`MXFP4` micro-block scaling—updating scales asynchronously at the next `$tc` boundary without host-device stalls.
4. **Low-Bit & Paged Optimizers (`PagedQuantOptimizer`)**:
   - `PagedAdamW8bit`, `Lion8bit`, and `AdamW4bit` compress first/second moments (`m_t`, `v_t`) into block-wise 8-bit/4-bit `$preg` slabs in `$tier2_dram` HugePages and prefetch/evict micro-tiles asynchronously via `page_migrate` overlapped behind backward GEMMs.
5. **Quantized Activation Checkpointing & KV-Cache Compression (`QuantActivationCheckpoint`)**:
   - Boundary `MUST_SAVE` activations and long-context KV-cache blocks compress to `FP8`/`INT8`/`NF4` in `$vmem` during forward and dequantize in `$tier0_cache` ahead of backward consumption.

```vetra
$cls: "QloraBackpropAdapter" {
    $field: u64 base_pbuf_slab;
    $field: u64 adapter_param_slab;
    $field: str base_quant_fmt; # "nf4" | "awq" | "gptq" | "exl2" | "gguf_k"
    $field: u32 lora_rank;
    $field: float64 lora_alpha;
    $field: bool enable_dora;

    $mtd: "dequantize_tile_sram"(u64 tile_idx, bool double_quant <- true) -> &$tier0_cache;
    $mtd: "backward_adapter_only"(&$pbuf grad_out, u64 tc_coord) -> bool;
}

$cls: "FakeQuantSteKernel" {
    $field: u32 bit_width; # 8u | 4u | 2u
    $field: i64 qmin;
    $field: i64 qmax;
    $field: bool learnable_lsq_scale;

    $mtd: "forward_fake_quant"(&$pbuf x, float64 scale, i64 zp) -> &$pbuf;
    $mtd: "backward_ste_clamp"(&$pbuf grad_out, &$pbuf x_saved, float64 scale) -> &$pbuf;
}

$cls: "Fp8DelayedScaleTracker" {
    $field: u32 amax_history_len;
    $field: float64 margin;
    $field: bool nvfp4_micro_scale;

    $mtd: "record_amax_async"(float64 tile_amax, u64 tc_coord) -> void;
    $mtd: "compute_next_scale"(str fp8_dtype) -> float64; # "fp8_e4m3" | "fp8_e5m2" | "nvfp4"
}

$cls: "PagedQuantOptimizer" {
    $field: str opt_kind; # "PagedAdamW8bit" | "Lion8bit" | "AdamW4bit"
    $field: u32 block_size;
    $field: float64 lr;
    $field: float64 weight_decay;

    $mtd: "prefetch_opt_tile_async"(u64 param_slab_id, u64 tc_coord) -> bool;
    $mtd: "step_quantized_update"(u64 param_slab_id, &$pbuf grad_tile, u64 tc_coord) -> bool;
}

$cls: "QuantActivationCheckpoint" {
    $field: str ckpt_quant_dtype; # "fp8_e4m3" | "int8" | "nf4"
    $field: bool compress_kv_cache;

    $mtd: "compress_and_evict"(&$pbuf act_tensor, u64 layer_id, u64 tc_coord) -> u64;
    $mtd: "prefetch_and_dequant"(u64 ckpt_slab_id, u64 tc_coord) -> &$tier0_cache;
}
```

---

# 7B. TIME-ASYNCHRONOUS EXECUTION CONVENTIONS IN WUBE (`$tc`, `$async_shadow_ring`, `got_epoch++` EBR, `Origin ± Delta`, `2^k` Clones & `DNI`/`FF`)

To prevent quantization dequantization, `amax` reduction, and `PagedAdamW8bit` paging from introducing synchronization bubbles, WUBE enforces Vetra's full time-asynchronous execution model:

- **`$tc` Monotonic Time-Coordinate Ordering (`WubeTimeCoordScheduler`)**: Every forward tile, STE backward gradient, `amax` scale update, and optimizer commit carries an explicit `$tc` coordinate. Independent layers and `2^k` worker lanes advance without global barriers.
- **`$async_shadow_ring` & `got_epoch++` EBR (`WubeAsyncShadowRing`)**: Gradient accumulation, `PagedAdamW8bit` CPU↔GPU `page_migrate`, and stale quantized tile reclamation run over wait-free multi-slot `$async_shadow_ring` buffers governed by `got_epoch++` Epoch-Based Reclamation (EBR).
- **`Origin ± Delta` CoW & `2^k` Exponential Clones**: `2^k` data-parallel or speculative training clones share a single deduplicated quantized base (`Origin` registered at Phase-0 in the GOT table), writing only sparse `Origin ± Delta` adapter and scale deltas into private CoW `$param` slabs.
- **Barrier-Free `CPU + GPU + MPU` Cross-Fetch & `DNI`/`FF` Modes**: MPU/NPU SRAM handles sub-byte tile unpacking, GPU TensorCores execute `FP8`/`BF16` GEMMs, and CPU AMX/AVX-512 updates paged 8-bit optimizer slabs concurrently. `DNI` (Decoupled Neural Interfaces) stages update their weights immediately from critic gradients, so the scheduler keeps a stage's in-flight critic update shielded from reclamation until its `$tc` coordinate commits; `FF` (Forward-Forward) overlaps the positive and negative passes of independent layers on separate `$tc` lanes because no global backward tape orders them.

```vetra
$cls: "WubeTimeCoordScheduler" {
    $field: u64 current_tc;
    $field: u32 active_clone_pow2; # 2^k exponential worker clones
    $field: bool dni_critical_window;        # true while a DNI critic update is in flight (shields it from EBR reclamation)
    $field: bool ff_speculative_enabled;     # true when FF positive/negative passes may overlap across lanes

    $mtd: "issue_async_tc_lane"(u64 layer_id, bool allow_ff) -> u64;
    $mtd: "spawn_exp_clones_pow2"(u32 k, u64 origin_qbase_slab) -> u32;
    $mtd: "record_origin_delta_cow"(u64 origin_slab, &$pbuf delta_adapter, u64 tc_coord) -> bool;
}

$cls: "WubeAsyncShadowRing" {
    $field: u32 ring_depth;
    $field: u64 got_epoch;
    $field: float64 bg_bw_cap_pct; # <= 15% background cap for EBR & paging

    $mtd: "enqueue_grad_and_page"(u64 grad_slab, u64 opt8_slab, u64 tc_coord) -> u32;
    $mtd: "reclaim_stale_quant_ebr"(u64 safe_epoch) -> u64;
}
```

---

# 7C. WUBE HOOK INJECTION POINTS (`$std::hooks`)

WUBE exposes deterministic, zero-overhead hook injection points backed by [`std-hooks-library.md`](../std/core/std-hooks-library.md) (`$std::hooks`) so users and profilers can intercept any backpropagation or weight-update phase via `RemovableHandle`:

| WUBE Hook Point | Trigger Phase | Typical Use Cases |
| :--- | :--- | :--- |
| `on_pre_vjp` / `on_post_vjp` | Before/after layer VJP rematerialization | Gradient norm logging, custom surrogate injection |
| `on_ste_clip` | During `FakeQuantSteKernel` STE pass | `LSQ`/`PACT` scale telemetry, outlier clamping audit |
| `on_grad_audit` | Inside `GradientFlowAuditor` check | Dead-neuron alerts, `AGC`/`SAM` perturbation inspection |
| `on_pre_param_commit` / `on_post_param_commit` | Around `$tc` atomic `@param.chg` commit | `PagedAdamW8bit` verification, `Origin ± Delta` CoW logging |
| `SavedTensorsHooksGuard` | Scoped around forward-to-backward saved tensors | Automatic `FP8`/`INT8` compression & `$tier2_dram` async offload |

Hook execution classes and payloads: all hooks run on the routine that produced the event (`COMPUTE`); hook callbacks receive read-only views (`&HookContext`, `&$pbuf`) except `SavedTensorsHooksGuard`, whose `pack`/`unpack` pair may replace the saved tensor with a compressed or offloaded representation (the engine verifies that `unpack(pack(x))` has the original shape and dtype, else `ERR_WUBE_SHAPE_MISMATCH`). A hook that exceeds `hook_budget_us` (default `50`) on the critical path is detached and counted in telemetry. With zero registered hooks each point costs one predicted branch.

```vetra
$cls: "WubeHookDispatcher" {
    $field: HookGuard active_hooks;
    $mtd: "attach_vjp_hook"(str phase, Fn[void(&HookContext, &$pbuf)] cb) -> RemovableHandle;
    $mtd: "attach_saved_tensors_quant_offload"(str quant_dtype <- "fp8_e4m3") -> SavedTensorsHooksGuard;
}
```

---

# 8. FORMAL ENGINE STATE MACHINE (`$stmac`), HYBRID `$ppl` INTEGRATION, `$export` & WORKED EXAMPLES

Every state in `WeightsUpdateEngineStateMachine` is strictly modeled as its own `$struct: $state_wube_*` and respects hybrid ML+DL (`ml::*` frozen vs `dl::*` trainable + `bridge::*` surrogate) non-collision inside `$ppl`.

```vetra
$struct: $state_wube_phase0_bootstrapped { u64 jit_kernel_count; bool vmem_slots_mapped; }
$struct: $state_wube_forward_recording    { BackpropMode mode; u64 saved_ckpt_bytes; }
$struct: $state_wube_quant_dequant        { str quant_format; u64 active_qslab_id; u64 tc_coord; }
$struct: $state_wube_local_unlocked_step  { u32 unlocked_stage_id; float64 critic_mse; }
$struct: $state_wube_ff_dual_forward      { float64 goodness_pos_mean; float64 goodness_neg_mean; }
$struct: $state_wube_rematerialize_vjp    { u32 recomputed_blocks; u64 active_preg_count; }
$struct: $state_wube_ste_clip             { u32 bit_width; float64 amax_scale; u64 clamped_elems; }
$struct: $state_wube_grad_health_audit    { float64 total_grad_norm; float64 dead_ratio; bool grad_finite; }
$struct: $state_wube_async_page           { u64 opt8_slab_id; u64 tc_coord; u64 got_epoch; }
$struct: $state_wube_tc_commit            { u64 committed_tc; u32 shadow_ring_slot; bool origin_cow_merged; }
$struct: $state_wube_atomic_param_commit  { u64 updated_params; float64 dfrag_ratio; }
$struct: $state_wube_fault_quarantined    { u32 error_code; str fault_stage; }

$stmac: ($name <- "WeightsUpdateEngineStateMachine"; $model <- "finite-state-machines") {
    $current_state: &$state_wube_phase0_bootstrapped;

    $transition: ($from <- &$state_wube_phase0_bootstrapped, $to <- &$state_wube_forward_recording, $guard <- (mode_requires_tape == true)) {
        $current_state <- &$state_wube_forward_recording;
    }
    $transition: ($from <- &$state_wube_phase0_bootstrapped, $to <- &$state_wube_quant_dequant, $guard <- (quantized_base_bound == true)) {
        $current_state <- &$state_wube_quant_dequant;
    }
    $transition: ($from <- &$state_wube_quant_dequant, $to <- &$state_wube_forward_recording, $guard <- (sram_tile_ready == true)) {
        $current_state <- &$state_wube_forward_recording;
    }
    $transition: ($from <- &$state_wube_phase0_bootstrapped, $to <- &$state_wube_ff_dual_forward, $guard <- (mode_is_ff_dual == true)) {
        $current_state <- &$state_wube_ff_dual_forward;
    }
    $transition: ($from <- &$state_wube_forward_recording, $to <- &$state_wube_local_unlocked_step, $guard <- (dni_critic_ready == true)) {
        $current_state <- &$state_wube_local_unlocked_step;
    }
    $transition: ($from <- &$state_wube_forward_recording, $to <- &$state_wube_rematerialize_vjp, $guard <- (loss_evaluated == true)) {
        $current_state <- &$state_wube_rematerialize_vjp;
    }
    $transition: ($from <- &$state_wube_rematerialize_vjp, $to <- &$state_wube_ste_clip, $guard <- (qat_ste_enabled == true)) {
        $current_state <- &$state_wube_ste_clip;
    }
    $transition: ($from <- &$state_wube_ste_clip, $to <- &$state_wube_grad_health_audit, $guard <- (ste_clamp_done == true)) {
        $current_state <- &$state_wube_grad_health_audit;
    }
    $transition: ($from <- &$state_wube_rematerialize_vjp, $to <- &$state_wube_grad_health_audit, $guard <- (vjp_completed == true)) {
        $current_state <- &$state_wube_grad_health_audit;
    }
    $transition: ($from <- &$state_wube_local_unlocked_step, $to <- &$state_wube_grad_health_audit, $guard <- (critic_mse_ok == true)) {
        $current_state <- &$state_wube_grad_health_audit;
    }
    $transition: ($from <- &$state_wube_local_unlocked_step, $to <- &$state_wube_fault_quarantined, $guard <- (critic_mse_ok == false)) {
        $current_state <- &$state_wube_fault_quarantined;
    }
    $transition: ($from <- &$state_wube_grad_health_audit, $to <- &$state_wube_async_page, $guard <- (grad_finite == true && paged_opt8_enabled == true)) {
        $current_state <- &$state_wube_async_page;
    }
    $transition: ($from <- &$state_wube_async_page, $to <- &$state_wube_tc_commit, $guard <- (shadow_ring_ready == true)) {
        $current_state <- &$state_wube_tc_commit;
    }
    $transition: ($from <- &$state_wube_tc_commit, $to <- &$state_wube_atomic_param_commit, $guard <- (ebr_epoch_safe == true)) {
        $current_state <- &$state_wube_atomic_param_commit;
    }
    $transition: ($from <- &$state_wube_grad_health_audit, $to <- &$state_wube_atomic_param_commit, $guard <- (grad_finite == true && paged_opt8_enabled == false)) {
        $current_state <- &$state_wube_atomic_param_commit;
    }
    $transition: ($from <- &$state_wube_grad_health_audit, $to <- &$state_wube_fault_quarantined, $guard <- (grad_finite == false)) {
        $current_state <- &$state_wube_fault_quarantined;
    }
    $transition: ($from <- &$state_wube_ff_dual_forward, $to <- &$state_wube_atomic_param_commit, $guard <- (ff_local_updates_ready == true)) {
        $current_state <- &$state_wube_atomic_param_commit;
    }
}

$export: {
    BackpropMode, LockingSemantics, ActivationKind, NormKind, CheckpointTierPolicy,
    ActivationHealthReport, ResidualHighwayConfig, LayerGradientStats,
    ActivationJacobianAnalyzer, DeadNeuronMonitor, VarianceScalingVerifier,
    ResidualGradientHighway, GradientFlowAuditor,
    GradientOverflowNanError, AdaptiveGradClipper, SAMOptimizer, SophiaG,
    PerturbedSGD, WeightsUpdateEngine,
    SelectiveCheckpointEntry, SelectiveCheckpointPlan, ReversibleResidualBlock,
    SyntheticGradDivergenceError, SyntheticGradientCritic, SyntheticGradientEngine,
    FeedbackAlignmentKind, FeedbackAlignmentBridge, FeedbackAlignmentEngine,
    GoodnessMetric, ForwardForwardLayer, ForwardForwardEngine,
    PredictiveCodingNetwork, EquilibriumPropEngine,
    VmemBackpropOptimizer,
    QloraBackpropAdapter, FakeQuantSteKernel, Fp8DelayedScaleTracker,
    PagedQuantOptimizer, QuantActivationCheckpoint,
    WubeTimeCoordScheduler, WubeAsyncShadowRing, WubeHookDispatcher,
    $state_wube_phase0_bootstrapped, $state_wube_forward_recording, $state_wube_quant_dequant,
    $state_wube_local_unlocked_step, $state_wube_ff_dual_forward, $state_wube_rematerialize_vjp,
    $state_wube_ste_clip, $state_wube_grad_health_audit, $state_wube_async_page,
    $state_wube_tc_commit, $state_wube_atomic_param_commit, $state_wube_fault_quarantined,
    WeightsUpdateEngineStateMachine
};
```

## 8.1 8.1 Multi-Paradigm Worked Examples (Checkpointed Transformer, Unlocked DNI, Forward-Forward & Quantized QLoRA Async)

```vetra
at $env:$path::$default <- "std.dl" get { "Sequential", "Linear", "RMSNorm", "AdamW", "Muon", "GradientFlowAuditor" }
at $env:$path::$default <- "std.quant" get { "NF4Quantizer", "PagedAdamW8bit" }

# Example A: Transformer $ppl with Selective Checkpointing + AGC + SAM + $vmem Offload
$var: SelectiveCheckpointPlan ckpt_plan <- SelectiveCheckpointPlan::new(true, 0.70);
ckpt_plan.add_rule("sdpa_qkv", CheckpointTierPolicy::SaveInVramTier1);
ckpt_plan.add_rule("rmsnorm",  CheckpointTierPolicy::RecomputeInTier0Sram);
ckpt_plan.add_rule("ffn_gate", CheckpointTierPolicy::AsyncMigrateToDramTier2);

$var: AdaptiveGradClipper agc <- AdaptiveGradClipper::new(0.01);
$var: WeightsUpdateEngine wube <- WeightsUpdateEngine::new(BackpropMode::CheckpointedVJP, 1.0, None, Some(agc), true);
$var: SAMOptimizer sam <- SAMOptimizer::new(model_params, 0.05, true);

# Example B: Unlocked DNI Training Pipeline (eliminates backward/update locking)
$var: SyntheticGradientEngine dni <- SyntheticGradientEngine::new(LockingSemantics::UpdateUnlocked);
dni.attach_critic(SyntheticGradientCritic::new("block_0", 1024u, Some(1000u), 200u, 50.0));

# Example C: Hinton's Forward-Forward Dual-Pass Classifier (Zero backward pass, ~2x inference $vmem)
$var: ForwardForwardEngine ff <- ForwardForwardEngine::new([
    ForwardForwardLayer::new(784u, 512u, 2.0),
    ForwardForwardLayer::new(512u, 512u, 2.0)
]);
$var: float64 ff_loss <- ff.train_batch(mnist_images, mnist_labels, 10u, 0.03);

# Example D: QLoRA NF4 + PagedAdamW8bit + FP8 Activations + Time-Async $tc Shadow-Ring Step
$var: VmemBackpropOptimizer vopt <- VmemBackpropOptimizer::new("compact_64");
vopt.bind_quantized_base_pbuf(101u, "nf4", 4u, true); # MPK PKEY_FROZEN_QBASE read-only
$var: u64 adapter_slab <- vopt.alloc_qlora_adapter_param(101u, 16u, "bf16");
$var: WubeTimeCoordScheduler tc_sched <- WubeTimeCoordScheduler::new(1u, 3u, true, true); # 2^3 = 8 clones, DNI + FF
$var: WubeAsyncShadowRing ring <- WubeAsyncShadowRing::new(3u, 1u, 15.0);
$var: u64 tc0 <- tc_sched.issue_async_tc_lane(0u, true);
vopt.page_adamw8bit_async(201u, "tier2_dram", "tier1_vram", tc0);
$var: u64 committed_tc <- vopt.advance_tc_shadow_ring(tc0, true, true);
```



---

# 9. HYPER-ASYNC BACKPROPAGATION WITH MINIMAL SYNC GATES, RING-0 `__pipeline__`, MULTI-STEP LOOKAHEAD, GRADIENT RATE LIMITING & NUMERICAL DIVERGENCE CATASTROPHIC FALLBACK

The Weights Update & Backpropagation Engine ([`weights-update-and-backpropagation-engine.md`](weights-update-and-backpropagation-engine.md)) implements a **Hyper-Async gradient evaluation and parameter optimization pipeline with Minimal Internal/Backend Synchronous Gates** ([`../conventions/containers-vector,matrix,tensor-and-polynomials.md`](../conventions/containers-vector,matrix,tensor-and-polynomials.md)). Only required, necessary, and important Vetra-internal and backend-necessary tasks—gradient-buffer ownership lock acquisition, selective checkpoint boundary commits, and catastrophic `NaN`/`Inf` rollback—run synchronously; **everything else** (forward/backward autograd streams, FP8/INT4/NF4 quantization, AllReduce collectives, and optimizer weight updates) executes asynchronously via `$intr` / `$intr_cycle` interrupts and non-blocking `$async` / `$handle[T]` calls.

## 9.1 9.1 Decoupled Asynchronous Forward & Backward Passes
- **Non-Blocking Gradient Invocations**: Forward activation passes and backward vector-Jacobian products (VJPs) execute as independent, asynchronous streams. Forward passes proceed to subsequent mini-batches without waiting for backward passes of previous batches to complete.
- **Asynchronous Weight Updates**: Optimizers (SGD, AdamW, SAM) apply weight updates asynchronously in background worker pools as gradients become valid.

## 9.2 9.2 Ring-0 `__pipeline__` Gradient Waitlist Coordination
- When backward passes generate massive parallel gradient accumulation tasks across distributed accelerator ranks, pending backpropagation kernels are held in the internal Ring-0 waitlist pipeline: **`__pipeline__`**.
- **Ring-0 Supervisory Isolation**: `__pipeline__` sits strictly in the Ring-0 supervisor domain, distinct from physical GPU warp queues and distinct from user-level `$pl` and `$ppl`.
- **Scheduling Policy**: Dispatched on a **Priority-Based First-Come-First-Executed (PB-FCFE)** discipline as prerequisite forward activations finish checkpointing.

## 9.3 9.3 Asynchronous Multi-Step Lookahead & Optimizer Pre-Staging (`$spec_predict`)
- The backpropagation scheduler anticipates backward computation graphs $K$ steps in advance:
  - **MPU/GPU Pipeline Pre-Arming**: Backward matrix transpose kernels and fused AdamW update tiles are pre-configured on accelerator units.
  - **Optimizer State Pre-Staging**: 8-bit or 16-bit optimizer momentums ($m_t, v_t$) are streamed asynchronously into free `$vmem.$tier1_vram` before gradients finish computing.
  - **Zero-Loss Near-Miss Locality Retention**: In dynamic architectures with conditional routing (e.g. mixture-of-experts), pre-staged optimizer states for adjacent experts remain resident in cache/SRAM and are reused with zero flush penalty.

## 9.4 9.4 Asynchronous Gradient Rate Limiter (`$rate_limiter`)
- An autonomous rate limiter monitors VRAM memory consumption and gradient bus saturation.
- It dynamically meters backward pass launches using a non-blocking token bucket algorithm to prevent CUDA Out-of-Memory (OOM) fragmentation and GPU thermal throttling.

## 9.5 9.5 Catastrophic Numerical Divergence Recovery & Synchronous Fallback
- If exploding gradients, catastrophic numerical instability (`NaN` or `Inf` cascade), or loss divergence occurs:
  1. The gradient supervisor immediately catches the anomaly, halts asynchronous pipeline advancement, and quarantines corrupted gradient buffers.
  2. Initiates **Deterministic Synchronous Fallback**: rolls back parameter weights to the most recent validated synchronous checkpoint.
  3. Executes an emergency synchronous forward-backward step in lock-step mode with extreme precision (FP64 / FP32 clipping), restores numerical stability, and safely returns to asynchronous training.

## 9.6 9.6 Formal Asynchronous Backpropagation State Machine (`$stmac`)

```vetra
# Explicit Structs for Each Backprop State Machine Phase (E4001 compliance)
$struct: $state_abackprop_idle {
    u64 timestamp <- 0;
}

$struct: $state_abackprop_waitlisted {
    u32 layer_id <- 0;
    u8 priority_tier <- 0;
    u64 batch_epoch <- 0;
}

$struct: $state_abackprop_lookahead_prearmed {
    u32 layer_id <- 0;
    u64 optimizer_state_bytes_prestaged <- 0;
}

$struct: $state_abackprop_rate_throttled {
    u8 vram_pressure_level <- 0;
    u32 backpressure_tokens <- 0;
}

$struct: $state_abackprop_async_computing {
    u32 layer_id <- 0;
    u32 stream_id <- 0;
}

$struct: $state_abackprop_near_miss_reused {
    u32 expert_id <- 0;
    u64 reused_momentum_bytes <- 0;
}

$struct: $state_abackprop_catastrophic_nan_fault {
    u32 layer_id <- 0;
    u32 nan_count <- 0;
}

$struct: $state_abackprop_sync_recovery {
    u64 restored_checkpoint_id <- 0;
    bool lock_step_active <- false;
}

$stmac: ($name <- "AsyncBackpropCoordinatorFSM"; $model <- "finite-state-machines") {
    $states: [
        $struct:$state_abackprop_idle,
        $struct:$state_abackprop_waitlisted,
        $struct:$state_abackprop_lookahead_prearmed,
        $struct:$state_abackprop_rate_throttled,
        $struct:$state_abackprop_async_computing,
        $struct:$state_abackprop_near_miss_reused,
        $struct:$state_abackprop_catastrophic_nan_fault,
        $struct:$state_abackprop_sync_recovery
    ];
    $init: $struct:$state_abackprop_idle;

    $transition: (from: $state_abackprop_idle, to: $state_abackprop_waitlisted, on: backward_pass_surge);
    $transition: (from: $state_abackprop_waitlisted, to: $state_abackprop_lookahead_prearmed, on: lookahead_prearm);
    $transition: (from: $state_abackprop_lookahead_prearmed, to: $state_abackprop_rate_throttled, on: vram_near_exhaustion);
    $transition: (from: $state_abackprop_lookahead_prearmed, to: $state_abackprop_async_computing, on: tokens_available);
    $transition: (from: $state_abackprop_rate_throttled, to: $state_abackprop_async_computing, on: vram_freed);
    $transition: (from: $state_abackprop_async_computing, to: $state_abackprop_near_miss_reused, on: moe_expert_skipped);
    $transition: (from: $state_abackprop_near_miss_reused, to: $state_abackprop_async_computing, on: adjacent_expert_bound);
    $transition: (from: $state_abackprop_async_computing, to: $state_abackprop_catastrophic_nan_fault, on: nan_inf_detected);
    $transition: (from: $state_abackprop_catastrophic_nan_fault, to: $state_abackprop_sync_recovery, on: engage_checkpoint_recovery);
    $transition: (from: $state_abackprop_sync_recovery, to: $state_abackprop_idle, on: synchronous_recovery_complete);
}
```

## 9.7 9.7 Synchronous Gates vs. Asynchronous Interrupt & Call Pipeline

| WUBE Operation | Classification | Mechanism | Purpose & Invariant |
| :--- | :--- | :--- | :--- |
| Gradient-buffer pin (`PinGuard`) for exclusive `$mut_ref` access | **SYNC-GATE (TLB/page-table commit)** | `vmem_pin` + compile-time `$borrow_checker` | Pinning installs the page-table entry so `__stackpointer__` compaction cannot relocate the slab mid-VJP; aliasing itself is rejected at compile time, not by a runtime lock |
| Selective checkpoint boundary & `got_epoch++` commit | **SYNC-GATE (atomic `__pipeline__` slot commit)** | Atomic epoch swap + EBR | Ensures activation snapshots are coherent before backward recomputation reads them |
| Catastrophic `NaN` / `Inf` divergence trap | **SYNC-GATE (top-half ISR acknowledge)** + `__pipeline__` freeze commit | `$intr` trap, then ASYNC rollback | Acknowledges the trap and freezes optimizer commits; restoring the last clean FP64/FP32 checkpoint is `ASYNC` except the final page-table commit that swaps the restored slab in |
| Forward/backward VJP & DNI synthetic gradient passes | **ASYNC (`$async`, `$handle[T]`)** | `$ppl` + `__pipeline__` | Runs layer-parallel forward, backward, and DNI updates without blocking caller |
| `FP8` / `INT4` / `NF4` quantization & dequantization | **ASYNC (`$async` + `$intr_cycle`)** | `$async` + `$intr_cycle` | Streams quantized activations/weights across `$vmem` tiers asynchronously |
| Distributed AllReduce / collective comms & AdamW step | **ASYNC (`$async` + RDMA `$intr`)** | `$async` + RDMA `$intr` | Overlaps gradient collectives with backward compute and updates weights on completion |

### Pure-Vetra Sync-Gate + Async-Backward Pipeline Example

```vetra
$fn:"step_layer_backward_hyper_async"(u32 layer_id, $mut_ref Buffer[float32] grad_buf) -> Result[$handle[$void], WubeError] {
    # 1. Minimal gate (page-table commit): pin the gradient buffer in a PinGuard
    PinGuard[float32] grad_pin <- vmem_pin[float32](&grad_buf)?;

    # 2. Everything else runs asynchronously via $async + $intr_cycle completion
    $handle: "h_bwd" <- $async $fn:"async_vjp_and_adamw"(u32 lid, PinGuard[float32] gp) -> $void {
        launch_vjp_kernel(lid, gp.ptr());
        $await kernel_completion(lid);                 # completes via $intr, no polling
        launch_adamw_kernel(lid, gp.ptr());
    }(layer_id, grad_pin);

    $ret Ok(h_bwd);
}
```

### Failure & Stability Invariants
- **No Unpinned Backward Writes**: Every GPU/MPU backward kernel receives a synchronously pinned `PinGuard[T]` so `__stackpointer__` compaction cannot relocate a gradient slab mid-VJP.
- **Zero Silent Divergence**: `NaN`/`Inf` detection traps (top-half acknowledge gate) into `$state_abackprop_sync_recovery`, quarantining bad gradients before any optimizer step commits.

---

# 10. REFERENCE SUPPLEMENT: WUBE API CONTRACTS, NUMERICAL STABILITY GUARANTEES, EDGE CASES & CROSS-LANGUAGE PARITY

> **Convention (`ENG-API-SIG`)**: Engine driver APIs are exported under the canonical `$std::compiler`, `$std::vmem`, `$std::runtime`, `$std::debug`, and `$std::testing` module paths defined in [`modules-and-package-manager.md`](../conventions/modules-and-package-manager.md).

## 10.1 10.1 Cross-Language Autograd & Optimizer Parity Matrix

| Capability | C / C++ | Python | Rust | Java | JS / other | Vetra (`$ppl` + `WeightsUpdateEngine`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Reverse-mode AD | libtorch `autograd` / Enzyme / CppAD | PyTorch `autograd` / JAX `grad` / TF `GradientTape` | `candle` / `burn` / `dfdx` | DJL / DL4J / Tribuo | TF.js `tf.grad` | Compile-time SSA VJP tape + `$ppl` unbroken gradient proof (`E6003`) |
| Forward-mode AD | Enzyme fwd, `ceres::Jet` | `torch.func.jvp` / `jax.jvp` | `autodiff` crates | n/a | n/a | `jvp` / dual numbers (Section 3A) |
| Higher-order / Hessian-vector | libtorch double backward | `torch.func.hessian`, `jax.hessian` | limited | n/a | n/a | `hessian`, `hvp` (Section 3A) |
| Activation checkpointing | `torch::utils::checkpoint` | `checkpoint` / `remat` | `burn` checkpointing | manual | n/a | `SelectiveCheckpointPlan` (`sqrt_l` / `selective` / `reversible`) |
| Optimizers & clipping | `torch::optim::AdamW` | `AdamW` / `GradScaler` / AGC / Optax | `candle_nn::optim` / `burn-optim` | ND4J updaters | TF.js optimizers | Fused `$preg` AdamW / `PagedAdamW8bit` / SAM / AGC + AMP `GradScaler` (Section 4A) |
| LR schedulers | `torch::optim::lr_scheduler` | `torch.optim.lr_scheduler`, `optax.schedules` | `burn-lr-scheduler` | custom | custom | Section 4A.2 |
| Non-backprop alternatives | research C++ | custom PyTorch hooks | experimental | n/a | n/a | First-class `DNI`, `FA`/`DFA`/`DTP`, Hinton Forward-Forward (`FF`), predictive coding, equilibrium propagation |
| Quantized backprop | `bitsandbytes` | `bitsandbytes` / QLoRA / `torchao` | `candle` Q4/Q8 | n/a | n/a | `$std::quant` NF4 + FP8 activations + `$vmem` tier offload |
| Distributed training | NCCL / MPI | DDP / FSDP / DeepSpeed / `jax.pjit` | `tch` + NCCL | Horovod | n/a | `$pshard`/`$pslice` over RDMA collectives (Section 4A.5) |
| Gradient checking | `torch::autograd::gradcheck` | `torch.autograd.gradcheck` | `numerical_gradient` crates | n/a | n/a | `gradcheck` / `gradgradcheck` (Section 3A.3) |

## 10.2 10.2 `WeightsUpdateEngine` API Reference & Contracts

| Symbol | Signature (Proposed) | Exec | Complexity | Thread-Safety | Memory Ownership |
| :--- | :--- | :-: | :---: | :--- | :--- |
| `wube_backward` | `$async $fn:"wube_backward"($mut_ref ParamGraph g, $ref Tensor[float32] loss) -> Result[GradStats, WubeError]` | ASYNC | `O(ops)` / `O(sqrt(L))` mem | Exclusive `$mut_ref` on `$preg` gradients | Accumulates grads into the Phase-0 `$preg` slot arena (`__wube_preg_slot_map__`) |
| `wube_clip_grads` | `$fn:"wube_clip_grads"($mut_ref ParamGroup params, ClipPolicy pol) -> Result[float32, WubeError]` | COMPUTE (one scalar all-reduce is ASYNC when distributed: use `wube_clip_grads_async`) | `O(params)` SIMD | Data-parallel reduction | In-place scale on `$preg`; returns pre-clip norm |
| `wube_step` | `$async $fn:"wube_step"($mut_ref ParamGroup params, $ref OptimizerCfg cfg) -> Result[StepTelemetry, WubeError]` | ASYNC (final `@param.chg` commit = single `__pipeline__` slot commit gate) | `O(params)` fused | Epoch-synced (`got_epoch++`) | Updates `$param` + `$preg` moments in-place |
| `wube_rollback_ckpt` | `$async $fn:"wube_rollback_ckpt"($mut_ref ParamGraph g, uint64 ckpt_id) -> Result[$void, WubeError]` | ASYNC (page-table commit swapping the restored slab in is the only gate) | `O(dirty_pages)` | Stop-the-step for this graph only | Restores `$param` + `$preg` from `$vmem` checkpoint |
| `wube_zero_grad` | `$fn:"wube_zero_grad"($mut_ref ParamGroup params, bool set_to_none <- true) -> $void` | COMPUTE | `O(1)` (`set_to_none`) / `O(params)` | exclusive | frees or zeroes grad slabs |
| `wube_accumulate` | `$fn:"wube_accumulate"($mut_ref ParamGroup params, u32 n) -> AccumWindow` | COMPUTE | `O(1)` | exclusive | opens a no-sync window |
| `wube_unscale` | `$async $fn:"wube_unscale"($mut_ref ParamGroup params, $mut_ref GradScaler s) -> Result[bool, WubeError]` | ASYNC | `O(params)` fused with `isfinite` | exclusive | returns `false` when non-finite found (step must be skipped) |
| `wube_set_lr` | `$fn:"wube_set_lr"($mut_ref ParamGroup params, float64 lr) -> Result[$void, WubeError]` | COMPUTE | `O(groups)` | exclusive | `ERR_WUBE_INVALID_CONFIG` if `lr <= 0` or non-finite |
| `wube_state_dict` / `wube_load_state_dict` | optimizer state export/import (moments, step, scaler, schedule position) | ASYNC | `O(state bytes)` | exclusive | streams through `vmem_checkpoint`; format `safetensors`-compatible |

Observability: `StepTelemetry{ step, loss_scale, grad_norm, clipped: bool, nonfinite: bool, lr, tokens_per_s, hbm_peak_bytes, ckpt_bytes_saved, recompute_ms, allreduce_ms }`, emitted through `$std::tracing` and the `on_post_param_commit` hook.

## 10.3 10.3 Numerical Stability Invariants, Failure Modes & Edge Cases

1. **Gradient tape cut (`E6003`)**: Any non-differentiable cast or detached `$static` container on a `$param` -> loss edge is rejected statically by `verify_ppl_gradient_continuity`.
2. **NaN / Inf gradient spike**: `GradScaler` / `wube_clip_grads` detects non-finite norms before `wube_step` mutates weights; `AsyncBackpropCoordinatorFSM` skips the update, halves loss scale, or enters `$state_abackprop_sync_recovery` (`wube_rollback_ckpt`).
3. **Zero-gradient / unused parameter**: Unused `$param` slots receive `0` gradient safely without NaN in AdamW `v_t` (`eps` denominator floor enforced); with `set_to_none` the optimizer skips parameters whose grad is `None` and does *not* apply weight decay to them unless `decay_unused = true` (matches PyTorch semantics).
4. **AMP underflow**: If dynamic `GradScaler` scale falls below the floor (`2^-8`, i.e. repeated backoffs) it raises `WubeError::ERR_WUBE_SCALE_UNDERFLOW` instead of silently stalling training (`E6006` remains reserved for `GradientOverflowNanError`).
5. **DNI critic divergence**: If synthetic gradient cosine similarity drops below threshold (default `0.1` for `3` consecutive checks), the Phase-0 DNI policy (`__wube_dni__` configuration) falls back to exact `ckpt_vjp` for one warmup window.
6. **Loss spikes**: step skipped when `loss > spike_factor x EMA(loss)` (default `spike_factor = 10`, EMA decay `0.99`) after `1000` warmup steps; recorded in telemetry, not an error.
7. **Large accumulation sums**: gradients accumulate in fp32 regardless of compute dtype; bf16 accumulators are rejected (`ERR_WUBE_UNSUPPORTED_DTYPE`).
8. **Non-associativity**: results differ in the last bits when the reduction order changes (more ranks, different bucket sizes); bitwise reproducibility requires `deterministic = true` and fixed topology; cross-topology reproducibility is `N-A`.
9. **Weight decay on shared tied weights** (embedding tied with LM head) applies once per unique `$param`, never twice.
10. **Resuming from checkpoint**: optimizer state, step counter, scaler scale, schedule position, RNG state and data-order cursor are restored atomically; missing any of them raises `ERR_WUBE_CKPT_MISSING`.
11. **Mixed `$param` dtypes in one group**: rejected (`ERR_WUBE_UNSUPPORTED_DTYPE`); use separate groups.
12. **Frozen parameters** (`requires_grad = false`, quantised bases): never enter grad lists; attempting `wube_step` with them is `E6001`.

## 10.4 10.4 Error Taxonomy (`WubeError`)

> **Convention (`ERR-RANGE`)**: `WubeError` carries `@error_band("E6100..E6129")` (the `DL` compile-time/engine band `E6000`–`E6499`; `E6001`–`E6007` keep their reserved legacy struct meanings, `DlError` owns `E6001..E6099`). Variants are `ERR_WUBE_*` numbered sequentially from the band start.

> **PENDING CONVENTION (R2-B3-05)**: the sub-band `E6100..E6129` is the registry's published "first free" slot of the `DL` block (`E6100`); the registry table has no per-enum row for it yet.

```vetra
@error_band("E6100..E6129")
$enum: WubeError : uint16 {
    ERR_WUBE_NON_FINITE_GRAD = 6100,
    ERR_WUBE_SCALE_UNDERFLOW = 6101,
    ERR_WUBE_CKPT_MISSING = 6102,
    ERR_WUBE_ROLLBACK_FAILED = 6103,
    ERR_WUBE_PIN_FAILED = 6104,
    ERR_WUBE_OOM_TIER = 6105,
    ERR_WUBE_INVALID_MODE = 6106,
    ERR_WUBE_CRITIC_DIVERGED = 6107,
    ERR_WUBE_QUANT_RANGE = 6108,
    ERR_WUBE_ALLREDUCE_FAILED = 6109,
    ERR_WUBE_STALE_EPOCH = 6110,
    ERR_WUBE_UNSUPPORTED_DTYPE = 6111,
    ERR_WUBE_SHAPE_MISMATCH = 6112,
    ERR_WUBE_INVALID_CONFIG = 6113,
    ERR_WUBE_LOSS_SPIKE = 6114
}
```

## 10.5 10.5 Pure-Vetra Worked Example: Guarded Backward + Clip + Step

```vetra
$struct: $state_step_ready {
    uint64 step_idx <- 0;
    float32 loss_scale <- 65536.0;
}

$struct: $state_step_applied {
    uint64 step_idx <- 0;
    float32 grad_norm <- 0.0;
}

$struct: $state_step_nan_rolled_back {
    uint64 step_idx <- 0;
    uint64 ckpt_id <- 0;
}

$stmac: ($name <- "wube_step_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_step_ready;
    $transition: ($from <- &$state_step_ready, $to <- &$state_step_applied, $guard <- (finite_grads == true)) {
        $current_state <- &$state_step_applied;
    }
    $transition: ($from <- &$state_step_ready, $to <- &$state_step_nan_rolled_back, $guard <- (finite_grads == false)) {
        $current_state <- &$state_step_nan_rolled_back;
    }
}

$async $fn:"train_micro_step"($mut_ref ParamGraph g, $mut_ref ParamGroup p, $ref Tensor[float32] loss, $ref OptimizerCfg cfg) -> Result[float32, WubeError] {
    GradStats gs = $await wube_backward(&mut g, loss)?;
    $if (!gs.all_finite) {
        $await wube_rollback_ckpt(&mut g, gs.last_good_ckpt)?;
        $ret Err(WubeError::ERR_WUBE_NON_FINITE_GRAD);
    }
    float32 norm = wube_clip_grads(&mut p, cfg.clip_policy)?;
    $await wube_step(&mut p, cfg)?;
    $ret Ok(norm);
}
```

## 10.6 10.6 Pure-Vetra Worked Example: Mixed-Precision Accumulation Loop with Dynamic Loss Scaling

```vetra
$async $fn:"train_epoch"($mut_ref ParamGraph g, $mut_ref ParamGroup p, $mut_ref GradScaler scaler, $mut_ref $iter[Batch] data, $ref OptimizerCfg cfg, u32 accum) -> Result[float64, WubeError] {
    $var: float64 loss_sum <- 0.0;
    $var: u64 micro <- 0;
    $for (batch in data) {
        float32 scaled_loss = scaler.scale(model_forward_loss(g, &batch));      # loss * S (fp32)
        $await wube_backward(&mut g, &scaled_loss)?;
        micro += 1;
        $if (micro % accum != 0) { $continue; }                                 # no_sync window: skip all-reduce
        $var: bool finite <- $await wube_unscale(&mut p, &mut scaler)?;         # 1/S + isfinite in one fused pass
        $if (finite) {
            wube_clip_grads(&mut p, cfg.clip_policy)?;
            $await wube_step(&mut p, cfg)?;
            scaler.on_clean_step();                                             # grow after growth_interval clean steps
        } $else {
            scaler.on_overflow();                                               # S *= 0.5, step skipped
            $if (scaler.scale() < scaler.floor()) { $ret Err(WubeError::ERR_WUBE_SCALE_UNDERFLOW); }
        }
        wube_zero_grad(&mut p, true);
        loss_sum += scaled_loss.to_float64() / scaler.scale().to_float64();
    }
    $ret Ok(loss_sum / micro.to_float64());
}
```

## 10.7 10.7 Test, Benchmark and Property Guidance

```vetra
$test: "adamw_matches_reference_step" {
    $var: $param[float64] w <- $param::from([1.0, -2.0, 3.0]);
    $var: float64[3] g <- [0.1, -0.2, 0.3];
    $var: AdamW opt <- AdamW::new(&[w], lr: 1e-3, betas: (0.9, 0.999), eps: 1e-8, weight_decay: 0.01);
    opt.step_with_grads(&[g]).unwrap();
    # reference (hand-computed): m=(0.01,-0.02,0.03), v=(1e-5,4e-5,9e-5); bias-corrected m^=g, v^=g^2
    assert_close(w.value()[0], 1.0 - 1e-3 * (1.0 + 0.01 * 1.0), 1e-12);
    assert_close(w.value()[1], -2.0 - 1e-3 * (-1.0 + 0.01 * -2.0), 1e-12);
}

$test: "gradcheck_custom_clamp_ste" {
    $var: ClampSte op <- ClampSte{lo: -1.0, hi: 1.0};
    assert_exact(gradcheck_custom(&op, $preg::from([0.3, -0.7, 0.9]), eps: 1e-6, atol: 1e-5, rtol: 1e-3));
}

$test: "dynamic_scaler_backoff_and_growth" {
    $var: GradScaler s <- GradScaler::new(init: 65536.0, growth: 2.0, backoff: 0.5, growth_interval: 2000);
    s.on_overflow();
    assert_exact(s.scale() == 32768.0);
    $for (i in 0..2000) { s.on_clean_step(); }
    assert_exact(s.scale() == 65536.0);
}

$bench: "fused_adamw_step_1b_params_bf16"(iterations: 20, warmup: 3) {
    $var: ParamGroup p <- synthetic_group(1_000_000_000, dtype: "bf16");
    black_box($await wube_step(&mut p, &OptimizerCfg::adamw_default()));
}
```
Property tests: (a) clipping is norm-idempotent (`clip(clip(g)) == clip(g)`), (b) AGC never increases `‖G‖/‖W‖` above `λ`, (c) loss-scale protocol never lets `S` leave `[2^-8, 2^24]`, (d) `ReversibleResidualBlock` reconstruction error `< 1e-5` relative in fp32 over `1000` random blocks, (e) checkpointed VJP equals non-checkpointed VJP bit-for-bit under `deterministic = true`, (f) DFA/FA updates keep `δ_FA · δ_BP > 0` on average after warmup (alignment angle `< 90°`).

## 10.8 10.8 Migration Table: PyTorch / JAX / TensorFlow to Vetra

| Task | PyTorch | JAX / Optax | TensorFlow / Keras | Vetra |
| :--- | :--- | :--- | :--- | :--- |
| Compute gradients | `loss.backward()` | `jax.grad(f)(params)` | `tape.gradient(loss, vars)` | `$await wube_backward(&mut g, loss)?` |
| Clip global norm | `clip_grad_norm_(p, 1.0)` | `optax.clip_by_global_norm(1.0)` | `clipnorm=1.0` | `wube_clip_grads(&mut p, ClipPolicy::GlobalNorm(1.0))` |
| AdamW | `torch.optim.AdamW(p, lr, weight_decay)` | `optax.adamw(lr, weight_decay=wd)` | `keras.optimizers.AdamW` | `AdamW::new(&params, lr, ..)` |
| Cosine schedule with warmup | `get_cosine_schedule_with_warmup` | `optax.warmup_cosine_decay_schedule` | `CosineDecay` | `Schedule::cosine(warmup, total)` (Section 4A.2) |
| AMP | `torch.autocast` + `GradScaler` | dtype policy | `mixed_precision.set_global_policy` | `MixedPrecision::{Bf16, Fp16, Fp8}` (Section 4A.3) |
| Gradient checkpointing | `torch.utils.checkpoint` | `jax.checkpoint` | `tf.recompute_grad` | `SelectiveCheckpointPlan` |
| Custom autograd function | `torch.autograd.Function` | `jax.custom_vjp` | `tf.custom_gradient` | `$trait: CustomVjp` (Section 3A.2) |
| Per-sample gradients | `torch.func.vmap(grad(f))` | `jax.vmap(jax.grad(f))` | `tf.vectorized_map` | `vmap(grad(f))` |
| Freeze layers | `p.requires_grad_(False)` | `optax.masked` / `stop_gradient` | `layer.trainable = False` | quantised/frozen bases in `$pbuf`; frozen `$param` excluded from `ParamGroup` |
| EMA of weights | `torch.optim.swa_utils.AveragedModel` | `optax.ema` | `ExponentialMovingAverage` | `EmaWeights` (Section 4A.1) |
| DDP / FSDP | `DistributedDataParallel`, `FSDP` | `pjit` / `shard_map` | `MirroredStrategy` | `$pshard`/`$pslice` (Section 4A.5) |
| Checkpoint/resume | `torch.save(state_dict)` | `orbax` | `Checkpoint` | `wube_state_dict` + `vmem_checkpoint` |
| Detect NaN origin | `autograd.detect_anomaly()` | `jax_debug_nans` | `enable_check_numerics` | `AnomalyGuard` |

## 10.9 10.9 Performance, Platform & Test Guidance

- **Performance notes**: Enable the Phase-0 JIT table (`__wube_jit__` / `__wube_jit_kernel_table__`) to fuse backward VJP + `@param.chg` optimizer updates into a single HBM3 pass; use `PagedAdamW8bit` to offload cold optimizer states to `$vmem.$tier2_dram` / `$tier3_cxl`. Target numbers on a modern accelerator: fused AdamW `>= 70%` of HBM bandwidth (`~12-16 B/param` traffic), checkpointed training `<= 1.33x` step time for `<= 0.2x` activation memory, optimizer step overlapped with the last backward bucket (`>= 90%` hidden).
- **Platform notes**: NVIDIA Hopper/Blackwell uses FP8 `wgmma` + NVLink P2P all-reduce; AMD CDNA3 uses `MFMA`; Intel Xe/Gaudi use `XMX`/`MME`; CPU fallback uses AMX/AVX-512 (x86-64) and SVE2/SME (ARM64). bf16/fp16 dot products accumulate in fp32 on every target; NaN/Inf handling is IEEE (no fast-math in the engine kernels).
- **Test & benchmark guidance**: Run finite-difference gradient checks (`eps = 1e-4` for fp32 evaluation, `1e-6` for fp64) in `$test` for every custom `@param` op; benchmark tokens/sec and HBM3 peak bytes with `$bench` + `$std::profiler`; hardware-dependent kernels (FP8, NVLink, RDMA) are skipped, not failed, on hosts without the device.

## 10.10 10.10 Cross-Links
[`tensor-engine.md`](tensor-engine.md) · [`memory-safety.md`](memory-safety.md) · [`compilation-engine.md`](compilation-engine.md) · [`networking-and-distributed.md`](networking-and-distributed.md) · [`../conventions/dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md) · [`../conventions/error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md)


---

## ADDENDUM (add-only): UNIFIED COMPUTE AND MEMORY

Autograd on the unified scheduler (doc 32 Section 10): forward on device, tape metadata on host `$tier2_dram`, saved activations resident where produced, recompute-versus-spill by cost, backward graph mirrored from the gradient shadow tree and placed by locality, gradient accumulation buffers device-owned with versioned writes, optimizer state co-located with parameters and the update kernel fused, mixed-precision master weights beside the optimizer. Error `E9927` if a saved activation is lost and cannot be recomputed. Worked example: doc 34.

Set: [`30`](../platform/vvm/30-unified-compute-and-memory-backend-targets.md) targets · [`31`](../platform/vvm/31-unified-compute-and-memory-model.md) memory · [`32`](../platform/vvm/32-unified-compute-and-memory-scheduler.md) scheduler · [`33`](../platform/vvm/33-unified-compute-and-memory-command-routing.md) commands, state machines, errors `E9900..E9979` (PENDING owner confirmation) · [`34`](../platform/vvm/34-unified-compute-and-memory-worked-example.md) example · [`35`](../platform/vvm/35-unified-compute-and-memory-gaps.md) gaps. Status: DESIGN.
