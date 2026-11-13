# END-TO-END WEIGHTS UPDATE & BACKPROPAGATION ENGINE SPECIFICATION

- **NOTE**: This specification defines Vetra's native **Weights Update & Backpropagation Engine**, spanning automatic differentiation (VJP/JVP), traditional backpropagation drawback mitigations, modern curvature-aware optimizers, gradient clipping, sublinear/O(1) activation checkpointing & reversible blocks, unlocked Synthetic Gradients (`DNI`), weight-symmetry-free Feedback Alignment (`FA`/`DFA`/`DTP`), Hinton's **Forward-Forward (`FF`)** dual-pass algorithm, Predictive Coding, Equilibrium Propagation, Phase-0 `__wube_*__` startup JIT initialization, and **Vetra `$vmem` optimization scenarios**.
- **NOTE**: All tensor/gradient/updation containers enforce Vetra's **9-Member Parametric Training Family** (**`$param`**, **`$pbuf`**, **`$preg`**, **`$plist`**, **`$pdict`**, **`$pshard`**, **`$pslice`**, **`$parray`**, and **`$ppl` / `$parampipeline`**). Computing gradients or applying weight updates on any non-parametric container fails compilation (`E6001` `ERR_NON_PARAMETRIC_GRAD_CONTAINER`), and non-parametric captures inside `$ppl` are forced `$static` (`E6002`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Top-level **Phase-0 engine dunders (`__wube_*__`)** execute **before** AST compilation and runtime step `0` to pre-initialize JIT kernels and `$vmem` arenas per [`dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md) — **100% forbidden inside functions, routines, classes, structs, traits, or `$export`** (`E0801`–`E0808`). Class internal methods/fields strictly use anti-dunder visibility sigils (**`$_`**, **`_$`** , **`$_..._$`**).
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ENGINE ARCHITECTURAL OVERVIEW & PARAMETRIC CONTAINER BINDING

## 1. Engine Position Between SSA/Autograd IR & Hardware Execution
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

## 2. Core Taxonomies & Parametric Container Bindings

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

## 3. Enforced Safety Invariants (`E6001`–`E6007`)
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
    $mtd: "observe"($mut self, &$preg[float32] post_act) -> float64;
    $mtd: "dead_mask"($self_ref) -> TorchTensor[bool];
}

$cls: "VarianceScalingVerifier" {
    # Verifies fan_in/fan_out gain and 1/sqrt(2*L) residual output scaling before step 0
    $mtd: "verify_residual_init"(&$ppl[Any] pipeline, &ResidualHighwayConfig cfg) -> Result[float64, DlError];
    $mtd: "apply_deepnorm_scaling"($self_ref, $mut $plist[$param[float32]] resid_weights, u32 num_layers) -> float64;
}

$cls: "ResidualGradientHighway" {
    $field: ResidualHighwayConfig config;
    $field: $param[float32] gate_alpha;  # Active trainable scalar (ReZero) or vector (LayerScale)
    $mtd: "new"(ResidualHighwayConfig cfg, usize hidden_dim) -> ResidualGradientHighway;
    $mtd: "forward"($mut self, &$preg[float32] residual_x, &$preg[float32] branch_fx) -> $preg[float32];
    $mtd: "guaranteed_min_jacobian_singular_value"($self_ref) -> float64;
}

$cls: "GradientFlowAuditor" {
    $field: $pbuf[float64] layer_norm_ema;
    $field: float64 vanish_floor;
    $field: float64 explode_ceiling;

    $mtd: "new"(float64 vanish_floor <- 1e-7, float64 explode_ceiling <- 1e3) -> GradientFlowAuditor;
    $mtd: "audit_pipeline"($mut self, &$ppl[Any] model, &$plist[$preg[float32]] grads) -> $arr[LayerGradientStats];
    $mtd: "vanishing_layers"($self_ref, &$arr[LayerGradientStats] stats) -> $arr[str];
    $mtd: "exploding_layers"($self_ref, &$arr[LayerGradientStats] stats) -> $arr[str];
    $mtd: "mean_gradient_snr"($self_ref, &$arr[LayerGradientStats] stats) -> float64;
}
```

### Key Mathematical Guarantees Guaranteed by Section 3
1. **Sigmoid / Tanh Saturation Prevention**: `ActivationJacobianAnalyzer::max_derivative` flags `Sigmoid` ($f'(a) \le 0.25$) and `Tanh` ($f'(a) \le 1.0$, saturating exponentially at $|a| > 3$) vs `ReLU`/`GELU`/`SiLU`/`SwiGLU` ($f'(a) \approx 1.0$ across positive activations).
2. **Identity Gradient Conduit**: For $h_{l+1} = h_l + \alpha_l F(h_l)$, the backward VJP is $\frac{\partial \mathcal{L}}{\partial h_l} = \frac{\partial \mathcal{L}}{\partial h_{l+1}} (I + \alpha_l J_F)$, providing a direct unattenuated gradient superhighway from depth $L$ straight to layer $0$.
3. **Pre-Norm Stability & Variance Preservation**: Combining `RMSNorm`/`LayerNorm` (`BatchNorm` / `GroupNorm` / `QKNorm`) on branch inputs with $1/\sqrt{2L}$ output projection scaling keeps forward activation variance $\operatorname{Var}(h_L) = O(1)$ and prevents early-step logit blowup without requiring long warmups.

---

# 4. OPTIMIZER, CURVATURE & EXPLODING-GRADIENT MITIGATION SUBSYSTEM (`WeightsUpdateEngine`)

## 1. Unified `$preg` Preconditioning & Adaptive Update Equations
Unlike vanilla SGD ($W_{t+1} = W_t - \eta g_t$) which shares a scalar $\eta$ globally and stalls on saddles/ravines, **`WeightsUpdateEngine`** maintains per-parameter optimizer state strictly in pre-allocated **`$preg`** slots (never raw user arrays) so tier-2/3 JIT fused `@param.chg` kernels update parameters atomically:

- **Adaptive Per-Coordinate Rates (`AdaGrad`, `RMSprop`, `Adam`/`AdamW`/`NAdam`/`RAdam`, `Adafactor`)**: Track running first moment $m_t = \beta_1 m_{t-1} + (1-\beta_1) g_t$ and second uncentered moment $v_t = \beta_2 v_{t-1} + (1-\beta_2) g_t^2$ in `$preg`, normalizing updates by $1/(\sqrt{\hat{v}_t} + \epsilon)$ to step rapidly along shallow saddle directions and dampen steep ravine oscillations.
- **Matrix-Orthogonalized Momentum (`Muon`)**: Applies $k$-step Newton-Schulz orthogonalization directly on 2D+ `$preg` momentum matrices (`ns_steps = 5`), equalizing singular directions across attention/MLP projections.
- **Second-Order & Sharpness-Aware Saddle Escape**:
  - **`SAMOptimizer`**: Finds flat, wide minima via two-step adversarial ascent-descent: $\hat{\epsilon} = \rho \frac{g_t}{\|g_t\|_2}$, then evaluates $g_{\text{sam}} = \nabla \mathcal{L}(W_t + \hat{\epsilon})$ before committing `@param.chg`.
  - **`SophiaG`**: Tracks a lightweight Gauss-Newton / Hutchinson diagonal Hessian EMA $h_t = \beta_2 h_{t-1} + (1-\beta_2) \hat{H}_k$ in `$preg`, stepping with clipped preconditioning $\operatorname{clip}(m_t / \max(h_t, \epsilon), 1)$ to blast through flat saddle plateaus faster than AdamW.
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
    $mtd: "clip_gradients"($self_ref, &$plist[$param[float32]] params, $mut $plist[$preg[float32]] grads) -> float64;
}

$cls: "SAMOptimizer" {
    $field: $plist[$param[float32]] params;
    $field: float64 rho;
    $field: bool adaptive;  # ASAM elementwise |w|-scaled perturbation
    $field: $plist[$preg[float32]] $_perturbation_scratch; # Non-inheritable $_ internal buffer

    $mtd: "new"(&$plist[$param[float32]] params, float64 rho <- 0.05, bool adaptive <- false) -> SAMOptimizer;
    $mtd: "first_step"($mut self, bool zero_grad <- true) -> void;
    $mtd: "second_step"($mut self, Any base_optimizer, bool zero_grad <- true) -> void;
    $mtd: "commit_preg_inplace_$"($mut self, float64 step_scale) -> void; # Internal _$ non-object-callable helper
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
    $mtd: "update_hessian"($mut self, &$plist[$preg[float32]] hutchinson_diag) -> void;
    $mtd: "step"($mut self, bool bs_scaled <- true) -> Result[void, GradientOverflowNanError];
}

$cls: "PerturbedSGD" {
    $field: $plist[$param[float32]] params;
    $field: float64 lr;
    $field: float64 momentum;
    $field: float64 saddle_grad_threshold;
    $field: float64 noise_radius;

    $mtd: "new"(&$plist[$param[float32]] params, float64 lr <- 0.01, float64 momentum <- 0.9, float64 saddle_grad_threshold <- 1e-4, float64 noise_radius <- 1e-2) -> PerturbedSGD;
    $mtd: "step"($mut self) -> bool; # Returns true when saddle-escape perturbation was injected
}

$cls: "WeightsUpdateEngine" {
    $field: BackpropMode mode;
    $field: LockingSemantics locking;
    $field: float64 max_global_norm;
    $field: Option[float64] value_clip_bound;
    $field: Option[AdaptiveGradClipper] agc;
    $field: bool raise_on_nan;

    $mtd: "new"(BackpropMode mode <- BackpropMode::ReverseAutodiffVJP, float64 max_global_norm <- 1.0, Option[float64] value_clip <- None, Option[AdaptiveGradClipper] agc <- None, bool raise_on_nan <- true) -> WeightsUpdateEngine;
    $mtd: "clip_and_audit_preg"($mut self, &$plist[$param[float32]] params, $mut $plist[$preg[float32]] grads, float64 inv_loss_scale <- 1.0) -> Result[float64, GradientOverflowNanError];
    $mtd: "apply_atomic_param_chg"($mut self, $mut $plist[$param[float32]] params, &$plist[$preg[float32]] deltas) -> Result[u64, NonParametricContainerError];
    $mtd: "$_unscale_preg_slots_$"($mut self, $mut $plist[$preg[float32]] grads, float64 inv_scale) -> bool;
}
```

---

# 5. MEMORY & COMPUTE ALTERNATIVES (SOLVING THE LOCKING PROBLEM & $O(L)$ MEMORY WALL)

## 1. Selective Gradient Checkpointing & $O(1)$ Reversible Networks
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
    $mtd: "add_rule"($mut self, str op_name, CheckpointTierPolicy policy, u64 approx_bytes <- 0u) -> &mut Self;
    $mtd: "wrap_ppl_stage"($self_ref, str stage_id, Fn[$preg[float32]($preg[float32])] stage_fn, $preg[float32] x) -> $preg[float32];
    $mtd: "estimated_vram_savings_ratio"($self_ref) -> float64;
}

$cls: "ReversibleResidualBlock" {
    $field: Any f_branch;
    $field: Any g_branch;

    $mtd: "new"(Any f_branch, Any g_branch) -> ReversibleResidualBlock;
    $mtd: "forward"($mut self, &$preg[float32] x1, &$preg[float32] x2) -> ($preg[float32], $preg[float32]);
    $mtd: "reconstruct_and_vjp"($mut self, &$preg[float32] y1, &$preg[float32] y2, &$preg[float32] dy1, &$preg[float32] dy2) -> ($preg[float32], $preg[float32]);
}
```

## 2. Decoupled Neural Interfaces & Synthetic Gradients (`DNI`)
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
    $mtd: "predict_grad"($self_ref, &$preg[float32] h_out, Option[&TorchTensor[i64]] cond_label <- None) -> $preg[float32];
    $mtd: "update_critic_bootstrap"($mut self, &$preg[float32] h_out, &$preg[float32] bootstrap_target_grad, float64 critic_lr <- 1e-3) -> Result[float64, SyntheticGradDivergenceError];
}

$cls: "SyntheticGradientEngine" {
    $field: $plist[SyntheticGradientCritic] critics;
    $field: LockingSemantics unlock_mode;

    $mtd: "new"(LockingSemantics unlock_mode <- LockingSemantics::UpdateUnlocked) -> SyntheticGradientEngine;
    $mtd: "attach_critic"($mut self, SyntheticGradientCritic critic) -> &mut Self;
    $mtd: "step_unlocked_stage"($mut self, usize stage_idx, $mut Any layer_module, &$preg[float32] h_in, float64 lr) -> Result[$preg[float32], SyntheticGradDivergenceError];
}
```

## 3. Weight-Symmetry-Free Feedback Alignment (`FA`, `DFA`, `DTP`)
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
    $mtd: "propagate_error"($self_ref, &$preg[float32] error_signal, &$preg[float32] act_deriv) -> $preg[float32];
}

$cls: "FeedbackAlignmentEngine" {
    $field: FeedbackAlignmentKind mode;
    $field: $plist[FeedbackAlignmentBridge] bridges;
    $mtd: "new"(FeedbackAlignmentKind mode <- FeedbackAlignmentKind::DFA) -> FeedbackAlignmentEngine;
    $mtd: "backward_local_alignment"($self_ref, &$preg[float32] output_error, &$plist[$preg[float32]] act_derivs) -> $plist[$preg[float32]];
}
```

## 4. Hinton's Forward-Forward (`FF`) Algorithm, Predictive Coding & Equilibrium Propagation
The **Forward-Forward (`FF`) Engine** replaces the forward-backward pair completely with **two strictly local forward passes**:
1. **Positive Pass ($x^+$)**: Feeds real data paired with its true label overlay; each layer pushes its local Goodness $G_l(h^+) = \sum_j (h_{l,j}^+)^2 > \theta$.
2. **Negative Pass ($x^-$)**: Feeds corrupted/hybrid-label data (e.g., mismatched class overlay or interpolated image/mask); each layer pushes Goodness $G_l(h^-) < \theta$.
3. **Symmetry-Free Local Objective**: Optimizes $\mathcal{L}_{\text{FF}}^{(l)} = \log\left(1 + \exp\left(-(G_l(h^+) - \theta)\right)\right) + \log\left(1 + \exp\left(+(G_l(h^-) - \theta)\right)\right)$ locally per layer using its own `@param.chg`, with **zero backward pass across layers**.
4. **L2 Strip Normalization Invariant**: Before passing $h_l$ to layer $l+1$, **`ForwardForwardLayer`** divides by $\|h_l\|_2$ (`strip_norm`), erasing length/goodness information so downstream layers must extract new relational features rather than exploiting upstream magnitude.

```vetra
$cls: "GoodnessMetric" {
    $field: float64 threshold_theta;
    $mtd: "new"(float64 threshold_theta <- 2.0) -> GoodnessMetric;
    $mtd: "compute_goodness"($self_ref, &$preg[float32] hidden_h) -> $preg[float32]; # Mean/Sum h^2
    $mtd: "ff_contrastive_loss"($self_ref, &$preg[float32] g_pos, &$preg[float32] g_neg) -> $preg[float32];
}

$cls: "ForwardForwardLayer" {
    $field: $param[float32] weight;
    $field: $param[float32] bias;
    $field: GoodnessMetric goodness;

    $mtd: "new"(usize in_features, usize out_features, float64 threshold_theta <- 2.0) -> ForwardForwardLayer;
    $mtd: "strip_layer_norm"($self_ref, &$preg[float32] h) -> $preg[float32]; # Passes unit-direction only upward
    $mtd: "train_local_dual_pass"($mut self, &$preg[float32] x_pos, &$preg[float32] x_neg, float64 lr <- 0.03) -> ($preg[float32], $preg[float32], float64);
}

$cls: "ForwardForwardEngine" {
    $field: $plist[ForwardForwardLayer] layers;
    $mtd: "new"(&$plist[ForwardForwardLayer] layers) -> ForwardForwardEngine;
    $mtd: "overlay_label"($self_ref, &TorchTensor[float32] x, &TorchTensor[i64] label_ids, usize num_classes <- 10u) -> TorchTensor[float32];
    $mtd: "train_batch"($mut self, &TorchTensor[float32] x_real, &TorchTensor[i64] y_real, usize num_classes <- 10u, float64 lr <- 0.03) -> float64;
    $mtd: "predict"($self_ref, &TorchTensor[float32] x, usize num_classes <- 10u) -> TorchTensor[i64];
}

$cls: "PredictiveCodingNetwork" {
    # Biologically plausible hierarchical local prediction error eps_l = h_l - f(W_l * h_{l+1})
    $field: $plist[$param[float32]] generative_weights;
    $field: u32 infer_steps;
    $field: float64 infer_rate;
    $mtd: "new"(&$arr[usize] dims, u32 infer_steps <- 20u, float64 infer_rate <- 0.1) -> PredictiveCodingNetwork;
    $mtd: "relax_and_update"($mut self, &TorchTensor[float32] x_obs, &TorchTensor[float32] y_target, float64 weight_lr <- 1e-3) -> float64;
}

$cls: "EquilibriumPropEngine" {
    # Scellier & Bengio Equilibrium Propagation: Free fixed-point vs weakly nudged beta fixed-point
    $field: float64 beta_nudge;
    $field: u32 settle_steps;
    $mtd: "new"(float64 beta_nudge <- 0.1, u32 settle_steps <- 30u) -> EquilibriumPropEngine;
    $mtd: "contrastive_hebbian_step"($mut self, $mut Any energy_model, &TorchTensor[float32] x, &TorchTensor[float32] y, float64 lr <- 1e-3) -> float64;
}
```

---

# 6. PHASE-0 SPECIAL ENGINE-ONLY DUNDER CONTROLS (`__wube_*__`) & STARTUP JIT COMPILATION

Per [`dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md) and [`interpreter-engine.md`](interpreter-engine.md), the weights update engine runs hot nested loops over millions of `$param` / `$preg` scalars. To guarantee zero runtime warmup stutter on Interpreter Tier-2/3 JIT and pre-partitioned `$vmem` arenas before execution step `0`, Vetra registers **8 unique, closed-registry Phase-0 `__wube_*__` singletons**:

| Dunder (`__xxx__`) | Inner Len | SIMD Slot Format | Unique Phase-0 Engine Target |
| :--- | :-: | :-: | :--- |
| **`__wube_mode__`** | `9` | `128-bit` (`<= 12` ch) | Active credit-assignment paradigm (`vjp_ppl`, `ckpt_vjp`, `reversible`, `dni_unlock`, `dfa`, `ff_dual`, `pc`, `ep`) |
| **`__wube_clip__`** | `9` | `128-bit` (`<= 12` ch) | Phase-0 global gradient clipping policy (`l2_norm`, `agc`, `value`, `agc_lambda`) & initial AMP `GradScaler` factor |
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
__wube_clip__             <- { $policy: "agc"; $lambda: 0.01; $init_scale: 65536.0; };
__wube_ckpt__             <- { $strategy: "selective"; $sqrt_segments: true; $offload_tier: $tier2_dram; };
__wube_jit__              <- { $precompile_step0: true; $tier: 3; $osr_bypass: true; $fuse_param_chg: true; };
__wube_preg_slot_map__    <- [ ($slot: "grad", $tier: $tier1_vram), ($slot: "adam_m_v", $tier: $tier2_dram), ($slot: "ckpt_boundary", $tier: $tier3_cxl) ];
__wube_jit_kernel_table__ <- [ "fused_rms_vjp", "fused_swiglu_vjp", "fused_adamw_param_chg", "agc_norm_reduce" ];
```

---

# 7. VETRA `$vmem` OPTIMIZATION SCENARIOS FOR BACKPROP & WEIGHTS UPDATION

Leveraging Vetra's 256-bit Unified Virtual Memory (`$vmem`, [`memory-safety.md`](memory-safety.md)) and custom allocators (`$std::mem`, [`std-mem-library.md`](../std/core/std-mem-library.md)), the engine eliminates traditional PyTorch/CUDA PCIe bounce buffers, HBM3 fragmentation, and OOM stalls across **6 high-impact `$vmem` optimization scenarios**:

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
    $mtd: "configure_step_arena"($mut self, u64 arena_bytes) -> void;
    $mtd: "prefetch_ckpt_tier"($mut self, &$preg[float32] handle, str from_tier, str to_tier) -> void;
    $mtd: "compact_moe_grad_slabs"($mut self, float64 frag_threshold <- 0.25) -> bool;
    $mtd: "enable_elastic_compute_and_storage_routing"($mut self, float64 gpu_high_wm <- 0.85, float64 cpu_high_wm <- 0.85, bool spill_to_storage <- true) -> void;
    $mtd: "configure_hetero_coexec_mesh"($mut self, bool enable_cpu_amx <- true, bool enable_gpu_tensorcore <- true, bool enable_mpu_npu <- true, bool barrier_free_cross_fetch <- true) -> void;
    $mtd: "bind_quantized_base_pbuf"($mut self, u64 slab_id, str quant_format, u32 bits, bool mpk_readonly) -> bool;
    $mtd: "alloc_qlora_adapter_param"($mut self, u64 base_slab_id, u32 rank, str dtype <- "bf16") -> u64;
    $mtd: "page_adamw8bit_async"($mut self, u64 opt_slab_id, str from_tier, str to_tier, u64 tc_target) -> bool;
    $mtd: "advance_tc_shadow_ring"($mut self, u64 tc_step, bool dni_shield, bool ff_speculative) -> u64;
}
```

---

# 7A. QUANTIZED BACKPROPAGATION & COMPRESSION-AWARE WEIGHT UPDATES (`$std::quant` + `$vmem`)

WUBE integrates directly with [`std-quantization-compression-library.md`](../std/ml-dl/std-quantization-compression-library.md) (`$std::quant`) and [`memory-safety.md`](memory-safety.md#111-quantized-low-bit-vmem-slab-packing-mpk-isolation--pagedadamw8bit-tiering) so quantization is not merely an inference post-processing step, but a first-class memory-saving execution mode throughout forward, backward, and optimizer updates:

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

    $mtd: "dequantize_tile_sram"($ref self, u64 tile_idx, bool double_quant <- true) -> &$tier0_cache;
    $mtd: "backward_adapter_only"($mut self, &$pbuf grad_out, u64 tc_coord) -> bool;
}

$cls: "FakeQuantSteKernel" {
    $field: u32 bit_width; # 8u | 4u | 2u
    $field: i64 qmin;
    $field: i64 qmax;
    $field: bool learnable_lsq_scale;

    $mtd: "forward_fake_quant"($ref self, &$pbuf x, float64 scale, i64 zp) -> &$pbuf;
    $mtd: "backward_ste_clamp"($mut self, &$pbuf grad_out, &$pbuf x_saved, float64 scale) -> &$pbuf;
}

$cls: "Fp8DelayedScaleTracker" {
    $field: u32 amax_history_len;
    $field: float64 margin;
    $field: bool nvfp4_micro_scale;

    $mtd: "record_amax_async"($mut self, float64 tile_amax, u64 tc_coord) -> void;
    $mtd: "compute_next_scale"($ref self, str fp8_dtype) -> float64; # "fp8_e4m3" | "fp8_e5m2" | "nvfp4"
}

$cls: "PagedQuantOptimizer" {
    $field: str opt_kind; # "PagedAdamW8bit" | "Lion8bit" | "AdamW4bit"
    $field: u32 block_size;
    $field: float64 lr;
    $field: float64 weight_decay;

    $mtd: "prefetch_opt_tile_async"($mut self, u64 param_slab_id, u64 tc_coord) -> bool;
    $mtd: "step_quantized_update"($mut self, u64 param_slab_id, &$pbuf grad_tile, u64 tc_coord) -> bool;
}

$cls: "QuantActivationCheckpoint" {
    $field: str ckpt_quant_dtype; # "fp8_e4m3" | "int8" | "nf4"
    $field: bool compress_kv_cache;

    $mtd: "compress_and_evict"($mut self, &$pbuf act_tensor, u64 layer_id, u64 tc_coord) -> u64;
    $mtd: "prefetch_and_dequant"($mut self, u64 ckpt_slab_id, u64 tc_coord) -> &$tier0_cache;
}
```

---

# 7B. TIME-ASYNCHRONOUS EXECUTION CONVENTIONS IN WUBE (`$tc`, `$async_shadow_ring`, `got_epoch++` EBR, `Origin ± Delta`, `2^k` Clones & `DNI`/`FF`)

To prevent quantization dequantization, `amax` reduction, and `PagedAdamW8bit` paging from introducing synchronization bubbles, WUBE enforces Vetra's full time-asynchronous execution model:

- **`$tc` Monotonic Time-Coordinate Ordering (`WubeTimeCoordScheduler`)**: Every forward tile, STE backward gradient, `amax` scale update, and optimizer commit carries an explicit `$tc` coordinate. Independent layers and `2^k` worker lanes advance without global barriers.
- **`$async_shadow_ring` & `got_epoch++` EBR (`WubeAsyncShadowRing`)**: Gradient accumulation, `PagedAdamW8bit` CPU↔GPU `page_migrate`, and stale quantized tile reclamation run over wait-free multi-slot `$async_shadow_ring` buffers governed by `got_epoch++` Epoch-Based Reclamation (EBR).
- **`Origin ± Delta` CoW & `2^k` Exponential Clones**: `2^k` data-parallel or speculative training clones share a single deduplicated quantized base (`Origin` registered at Phase-0 in the GOT table), writing only sparse `Origin ± Delta` adapter and scale deltas into private CoW `$param` slabs.
- **Barrier-Free `CPU + GPU + MPU` Cross-Fetch & `DNI`/`FF` Modes**: MPU/NPU SRAM handles sub-byte tile unpacking, GPU TensorCores execute `FP8`/`BF16` GEMMs, and CPU AMX/AVX-512 updates paged 8-bit optimizer slabs concurrently. Unlocked `DNI` (Do-Not-Interrupt) protects active TensorCore micro-kernels while `FF` (Fast-Forward) speculatively advances independent `$tc` lanes.

```vetra
$cls: "WubeTimeCoordScheduler" {
    $field: u64 current_tc;
    $field: u32 active_clone_pow2; # 2^k exponential worker clones
    $field: bool dni_critical_window;
    $field: bool ff_speculative_enabled;

    $mtd: "issue_async_tc_lane"($mut self, u64 layer_id, bool allow_ff) -> u64;
    $mtd: "spawn_exp_clones_pow2"($mut self, u32 k, u64 origin_qbase_slab) -> u32;
    $mtd: "record_origin_delta_cow"($mut self, u64 origin_slab, &$pbuf delta_adapter, u64 tc_coord) -> bool;
}

$cls: "WubeAsyncShadowRing" {
    $field: u32 ring_depth;
    $field: u64 got_epoch;
    $field: float64 bg_bw_cap_pct; # <= 15% background cap for EBR & paging

    $mtd: "enqueue_grad_and_page"($mut self, u64 grad_slab, u64 opt8_slab, u64 tc_coord) -> u32;
    $mtd: "reclaim_stale_quant_ebr"($mut self, u64 safe_epoch) -> u64;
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

```vetra
$cls: "WubeHookDispatcher" {
    $field: HookGuard active_hooks;
    $mtd: "attach_vjp_hook"($mut self, str phase, Fn[void(&HookContext, &$pbuf)] cb) -> RemovableHandle;
    $mtd: "attach_saved_tensors_quant_offload"($mut self, str quant_dtype <- "fp8_e4m3") -> SavedTensorsHooksGuard;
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

## 2. Multi-Paradigm Worked Examples (Checkpointed Transformer, Unlocked DNI, Forward-Forward & Quantized QLoRA Async)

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
vopt.page_adamw8bit_async(201u, "$tier2_dram", "$tier1_vram", tc0);
$var: u64 committed_tc <- vopt.advance_tc_shadow_ring(tc0, true, true);
```



---

# 9. HYPER-ASYNC BACKPROPAGATION WITH MINIMAL SYNC GATES, RING-0 `__pipeline__`, MULTI-STEP LOOKAHEAD, GRADIENT RATE LIMITING & NUMERICAL DIVERGENCE CATASTROPHIC FALLBACK

The Weights Update & Backpropagation Engine ([`weights-update-and-backpropagation-engine.md`](weights-update-and-backpropagation-engine.md)) implements a **Hyper-Async gradient evaluation and parameter optimization pipeline with Minimal Internal/Backend Synchronous Gates** ([`../conventions/containers-vector,matrix,tensor-and-polynomials.md`](../conventions/containers-vector,matrix,tensor-and-polynomials.md)). Only required, necessary, and important Vetra-internal and backend-necessary tasks—gradient-buffer ownership lock acquisition, selective checkpoint boundary commits, and catastrophic `NaN`/`Inf` rollback—run synchronously; **everything else** (forward/backward autograd streams, FP8/INT4/NF4 quantization, AllReduce collectives, and optimizer weight updates) executes asynchronously via `$intr` / `$intr_cycle` interrupts and non-blocking `$async` / `$handle[T]` calls.

## 1. Decoupled Asynchronous Forward & Backward Passes
- **Non-Blocking Gradient Invocations**: Forward activation passes and backward vector-Jacobian products (VJPs) execute as independent, asynchronous streams. Forward passes proceed to subsequent mini-batches without waiting for backward passes of previous batches to complete.
- **Asynchronous Weight Updates**: Optimizers (SGD, AdamW, SAM) apply weight updates asynchronously in background worker pools as gradients become valid.

## 2. Ring-0 `__pipeline__` Gradient Waitlist Coordination
- When backward passes generate massive parallel gradient accumulation tasks across distributed accelerator ranks, pending backpropagation kernels are held in the internal Ring-0 waitlist pipeline: **`__pipeline__`**.
- **Ring-0 Supervisory Isolation**: `__pipeline__` sits strictly in the Ring-0 supervisor domain, distinct from physical GPU warp queues and distinct from user-level `$pl` and `$ppl`.
- **Scheduling Policy**: Dispatched on a **Priority-Based First-Come-First-Executed (PB-FCFE)** discipline as prerequisite forward activations finish checkpointing.

## 3. Asynchronous Multi-Step Lookahead & Optimizer Pre-Staging (`$spec_predict`)
- The backpropagation scheduler anticipates backward computation graphs $K$ steps in advance:
  - **MPU/GPU Pipeline Pre-Arming**: Backward matrix transpose kernels and fused AdamW update tiles are pre-configured on accelerator units.
  - **Optimizer State Pre-Staging**: 8-bit or 16-bit optimizer momentums ($m_t, v_t$) are streamed asynchronously into free `$vmem.$tier1_vram` before gradients finish computing.
  - **Zero-Loss Near-Miss Locality Retention**: In dynamic architectures with conditional routing (e.g. mixture-of-experts), pre-staged optimizer states for adjacent experts remain resident in cache/SRAM and are reused with zero flush penalty.

## 4. Asynchronous Gradient Rate Limiter (`$rate_limiter`)
- An autonomous rate limiter monitors VRAM memory consumption and gradient bus saturation.
- It dynamically meters backward pass launches using a non-blocking token bucket algorithm to prevent CUDA Out-of-Memory (OOM) fragmentation and GPU thermal throttling.

## 5. Catastrophic Numerical Divergence Recovery & Synchronous Fallback
- If exploding gradients, catastrophic numerical instability (`NaN` or `Inf` cascade), or loss divergence occurs:
  1. The gradient supervisor immediately catches the anomaly, halts asynchronous pipeline advancement, and quarantines corrupted gradient buffers.
  2. Initiates **Deterministic Synchronous Fallback**: rolls back parameter weights to the most recent validated synchronous checkpoint.
  3. Executes an emergency synchronous forward-backward step in lock-step mode with extreme precision (FP64 / FP32 clipping), restores numerical stability, and safely returns to asynchronous training.

## 6. Formal Asynchronous Backpropagation State Machine (`$stmac`)

```vetra
# Explicit Structs for Each Backprop State Machine Phase (E4001 compliance)
$struct: $state_abackprop_idle {
    $field: timestamp: u64
}

$struct: $state_abackprop_waitlisted {
    $field: layer_id: u32,
    $field: priority_tier: u8,
    $field: batch_epoch: u64
}

$struct: $state_abackprop_lookahead_prearmed {
    $field: layer_id: u32,
    $field: optimizer_state_bytes_prestaged: u64
}

$struct: $state_abackprop_rate_throttled {
    $field: vram_pressure_level: u8,
    $field: backpressure_tokens: u32
}

$struct: $state_abackprop_async_computing {
    $field: layer_id: u32,
    $field: stream_id: u32
}

$struct: $state_abackprop_near_miss_reused {
    $field: expert_id: u32,
    $field: reused_momentum_bytes: u64
}

$struct: $state_abackprop_catastrophic_nan_fault {
    $field: layer_id: u32,
    $field: nan_count: u32
}

$struct: $state_abackprop_sync_recovery {
    $field: restored_checkpoint_id: u64,
    $field: lock_step_active: bool
}

$stmac: AsyncBackpropCoordinatorFSM {
    $states: [
        $state_abackprop_idle,
        $state_abackprop_waitlisted,
        $state_abackprop_lookahead_prearmed,
        $state_abackprop_rate_throttled,
        $state_abackprop_async_computing,
        $state_abackprop_near_miss_reused,
        $state_abackprop_catastrophic_nan_fault,
        $state_abackprop_sync_recovery
    ]

    $transition: ($state_abackprop_idle -> $state_abackprop_waitlisted) on "backward_pass_surge"
    $transition: ($state_abackprop_waitlisted -> $state_abackprop_lookahead_prearmed) on "lookahead_prearm"
    $transition: ($state_abackprop_lookahead_prearmed -> $state_abackprop_rate_throttled) on "vram_near_exhaustion"
    $transition: ($state_abackprop_lookahead_prearmed -> $state_abackprop_async_computing) on "tokens_available"
    $transition: ($state_abackprop_rate_throttled -> $state_abackprop_async_computing) on "vram_freed"
    $transition: ($state_abackprop_async_computing -> $state_abackprop_near_miss_reused) on "moe_expert_skipped"
    $transition: ($state_abackprop_near_miss_reused -> $state_abackprop_async_computing) on "adjacent_expert_bound"
    $transition: ($state_abackprop_async_computing -> $state_abackprop_catastrophic_nan_fault) on "nan_inf_detected"
    $transition: ($state_abackprop_catastrophic_nan_fault -> $state_abackprop_sync_recovery) on "engage_checkpoint_recovery"
    $transition: ($state_abackprop_sync_recovery -> $state_abackprop_idle) on "synchronous_recovery_complete"
}
```

## 7. Synchronous Gates vs. Asynchronous Interrupt & Call Pipeline

| WUBE Operation | Classification | Mechanism | Purpose & Invariant |
| :--- | :--- | :--- | :--- |
| Gradient-buffer ownership & `$mut_ref` lock acquisition | **Sync Gate (Vetra-Internal)** | `$borrow_checker` + `PinGuard` | Prevents concurrent backward kernels from aliasing or racing the same weight/grad slab |
| Selective checkpoint boundary & `got_epoch++` commit | **Sync Gate (Backend-Necessary)** | Atomic epoch swap + EBR | Ensures activation snapshots are coherent before backward recomputation reads them |
| Catastrophic `NaN` / `Inf` divergence trap & rollback | **Sync Gate (Vetra-Internal)** | `$intr` trap + lock-step restore | Halts async optimizer steps and restores last clean FP64/FP32 checkpoint |
| Forward/backward VJP & DNI synthetic gradient passes | **Async Call (`$async`, `$handle[T]`)** | `$ppl` + `__pipeline__` | Runs layer-parallel forward, backward, and DNI updates without blocking caller |
| `FP8` / `INT4` / `NF4` quantization & dequantization | **Async Call & Interrupt** | `$async` + `$intr_cycle` | Streams quantized activations/weights across `$vmem` tiers asynchronously |
| Distributed AllReduce / collective comms & AdamW step | **Async Call & Interrupt** | `$async` + RDMA `$intr` | Overlaps gradient collectives with backward compute and updates weights on completion |

### Pure-Vetra Sync-Gate + Async-Backward Pipeline Example

```vetra
$fn:"step_layer_backward_hyper_async"(u32 layer_id, $mut_ref Buffer[float32] grad_buf) -> Result[$handle[void], WubeError] {
    # 1. Minimal Internal Sync Gate: acquire exclusive gradient-buffer PinGuard
    PinGuard[float32] grad_pin <- vmem_pin[float32](&grad_buf)?;

    # 2. Everything else runs asynchronously via $async + $intr_cycle completion
    $handle: "h_bwd" <- $async $fn:"async_vjp_and_adamw"(u32 lid, PinGuard[float32] gp) -> void {
        __wube_launch_vjp__(lid, gp.ptr());
        $intr_cycle.await_kernel_irq(lid);
        __wube_launch_adamw_async__(lid, gp.ptr());
    }(layer_id, grad_pin);

    $ret Ok("h_bwd");
}
```

### Failure & Stability Invariants
- **No Unpinned Backward Writes**: Every GPU/MPU backward kernel receives a synchronously pinned `PinGuard[T]` so `__stackpointer__` compaction cannot relocate a gradient slab mid-VJP.
- **Zero Silent Divergence**: `NaN`/`Inf` detection traps synchronously into `$state_abackprop_sync_recovery`, quarantining bad gradients before any optimizer step commits.

---

# 10. REFERENCE SUPPLEMENT: WUBE API CONTRACTS, NUMERICAL STABILITY GUARANTEES, EDGE CASES & CROSS-LANGUAGE PARITY

> **Convention (`ENG-API-SIG`)**: Engine driver APIs are exported under the canonical `$std::compiler`, `$std::vmem`, `$std::runtime`, `$std::debug`, and `$std::testing` module paths defined in [`modules-and-package-manager.md`](../conventions/modules-and-package-manager.md).

## 1. Cross-Language Autograd & Optimizer Parity Matrix

| Capability | C / C++ | Python | Rust | Java | Vetra (`$ppl` + `WeightsUpdateEngine`) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Reverse-mode AD | libtorch `autograd` / Enzyme | PyTorch `autograd` / JAX `grad` | `candle` / `burn` | DJL / DL4J | Compile-time SSA VJP tape + `$ppl` unbroken gradient proof (`E6003`) |
| Activation checkpointing | `torch::utils::checkpoint` | `checkpoint` / `remat` | `burn` checkpointing | manual | `SelectiveCheckpointPlan` (`sqrt_l` / `selective` / `reversible`) |
| Optimizers & clipping | `torch::optim::AdamW` | `AdamW` / `GradScaler` / AGC | `candle_nn::optim` | ND4J updaters | Fused `$preg` AdamW / `PagedAdamW8bit` / SAM / AGC + AMP `GradScaler` |
| Non-backprop alternatives | research C++ | custom PyTorch hooks | experimental | n/a | First-class `DNI`, `FA`/`DFA`, and Hinton Forward-Forward (`FF`) |
| Quantized backprop | `bitsandbytes` | `bitsandbytes` / QLoRA | `candle` Q4/Q8 | n/a | `$std::quant` NF4 + FP8 activations + `$vmem` tier offload |

## 2. `WeightsUpdateEngine` API Reference & Contracts

| Symbol | Signature (Proposed) | Complexity | Thread-Safety | Memory Ownership |
| :--- | :--- | :---: | :--- | :--- |
| `wube_backward` | `$async $fn:"wube_backward"($mut_ref ParamGraph g, $ref Tensor[float32] loss) -> Result[GradStats, WubeError]` | `O(ops)` / `O(sqrt(L))` mem | Exclusive `$mut_ref` on `$preg` gradients | Accumulates grads into `__wube_preg_slot_map__` |
| `wube_clip_grads` | `$fn:"wube_clip_grads"($mut_ref ParamGroup params, ClipPolicy pol) -> Result[float32, WubeError]` | `O(params)` SIMD | Data-parallel reduction | In-place scale on `$preg`; returns pre-clip norm |
| `wube_step` | `$async $fn:"wube_step"($mut_ref ParamGroup params, $ref OptimizerCfg cfg) -> Result[StepTelemetry, WubeError]` | `O(params)` fused | Epoch-synced (`got_epoch++`) | Updates `$param` + `$preg` moments in-place |
| `wube_rollback_ckpt` | `$fn:"wube_rollback_ckpt"($mut_ref ParamGraph g, uint64 ckpt_id) -> Result[void, WubeError]` | `O(dirty_pages)` | Synchronous stop-the-step | Restores `$param` + `$preg` from `$vmem` checkpoint |

## 3. Numerical Stability Invariants, Failure Modes & Edge Cases

1. **Gradient tape cut (`E6003`)**: Any non-differentiable cast or detached `$static` container on a `$param` -> loss edge is rejected statically by `verify_ppl_gradient_continuity`.
2. **NaN / Inf gradient spike**: `GradScaler` / `wube_clip_grads` detects non-finite norms before `wube_step` mutates weights; `AsyncBackpropCoordinatorFSM` skips the update, halves loss scale, or enters `$state_abackprop_sync_recovery` (`wube_rollback_ckpt`).
3. **Zero-gradient / unused parameter**: Unused `$param` slots receive `0` gradient safely without NaN in AdamW `v_t` (`eps` denominator floor enforced).
4. **AMP underflow**: If dynamic `GradScaler` scale drops below `1e-8` consecutively, emits `WubeError::ScaleUnderflow` (`E6006`) instead of silently stalling training.
5. **DNI critic divergence**: If synthetic gradient cosine similarity drops below threshold, `__wube_dni__` falls back to exact `ckpt_vjp` for one warmup window.

## 4. Pure-Vetra Worked Example: Guarded Backward + Clip + Step

```vetra
$struct: $state_step_ready {
    $var: uint64 step_idx;
    $var: float32 loss_scale;
}

$struct: $state_step_applied {
    $var: uint64 step_idx;
    $var: float32 grad_norm;
}

$struct: $state_step_nan_rolled_back {
    $var: uint64 step_idx;
    $var: uint64 ckpt_id;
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
    if (!gs.all_finite) {
        wube_rollback_ckpt(&mut g, gs.last_good_ckpt)?;
        $ret Err(WubeError::NonFiniteGradient);
    }
    float32 norm = wube_clip_grads(&mut p, cfg.clip_policy)?;
    $await wube_step(&mut p, cfg)?;
    $ret Ok(norm);
}
```

## 5. Performance, Platform & Test Guidance

- **Performance notes**: Enable `__wube_jit__` to fuse backward VJP + `@param.chg` optimizer updates into a single HBM3 pass; use `PagedAdamW8bit` to offload cold optimizer states to `$vmem.$tier2_dram` / `$tier3_cxl`.
- **Platform notes**: NVIDIA Hopper/Blackwell uses FP8 `wgmma` + NVLink P2P all-reduce; AMD CDNA3 uses `MFMA`; CPU fallback uses AMX/AVX-512.
- **Test & benchmark guidance**: Run finite-difference gradient checks (`eps = 1e-4`) in `$test` for every custom `@param` op; benchmark tokens/sec and HBM3 peak bytes with `$bench` + `$std::profiler`.

## 6. Cross-Links
[`tensor-engine.md`](tensor-engine.md) · [`memory-safety.md`](memory-safety.md) · [`compilation-engine.md`](compilation-engine.md) · [`../conventions/dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md)

