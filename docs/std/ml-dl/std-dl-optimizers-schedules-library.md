# DL PACKAGE MEMBER: OPTIMIZERS, LR SCHEDULERS, SWA/EMA, CALLBACKS & METRICS ($std::dl::optim, lr_scheduler, keras.callbacks, metrics)

- **NOTE**: Member #3 of the **`std-dl`** Standard Library Package ([`std-dl-library.md`](std-dl-library.md), `$default` scope), backed by numerical step kernels in [`FirstOrderDlOptimizerKernels` / `LrScheduleMathKernels`](../math/std-advmath-roots-optimize-library.md).
- **NOTE**: **Parametric Container Enforcement**: All optimizers validate via `ParametricGradGuard` that weight targets are **`$param`**, **`$pshard`**, **`$plist`**, or **`$pdict`** and gradient/moment slots are **`$preg`** / **`$pslice`**. Passing plain `$var`/`$buf`/`$reg`/`$arr`/`$list`/`$dict` raises **`NonParametricContainerError`**. Stateful EMA/SWA and Keras `Metric` accumulators reside in **`$pbuf`**.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax (`__xxx`) is strictly forbidden.
- **NOTE (error band)**: new errors of this document are members of `DlOptimError` (`@error_band("E6330..E6369")`, prefix `ERR_OPT_`, inside the DL band `E6000..E6499`); `NonParametricContainerError` (`E6001`) and `GradientOverflowNanError` (`E6006`) from [`std-dl-library.md`](std-dl-library.md) keep their meaning.

## TABLE OF CONTENTS

0. Foundations: execution classes, `DlOptimError`, optimizer base state, update rules
1. PyTorch `torch.optim`, LR schedulers, SWA/EMA (1.1 additional optimizers, 1.2 gradient transformations, 1.3 schedule helpers)
2. TensorFlow/Keras optimizers, schedules, callbacks, metrics (2.1 extra callbacks hooks, 2.2 extra metrics)
3. Reference addendum: parity map, contract matrix, update-rule reference, edge cases, worked examples, migration table, tests

---

# 0. FOUNDATIONS

## 0.1 Execution classes

| Operation | Class | Why |
| :--- | :--- | :--- |
| `Optimizer::step` (all optimizers), `zero_grad`, `AdaptiveGradClipper::clip_gradients` | `COMPUTE` on the calling routine + one fused multi-tensor `@param.chg` launch (kernel enqueue is `ASYNC` stream semantics; no host wait) | exclusive `$mut` access to `$param` slabs; the step is a data-parallel update over all slabs |
| `Optimizer::step` with a cross-rank gradient bucket outstanding (`$pshard`/DDP) | `ASYNC` (`step_async -> $handle[...]`): waits only on the bucket's collective completion | overlap of all-reduce and update |
| `LBFGS::step(closure)` | `COMPUTE` (closure runs inline; each closure call is itself a forward/backward step) | sequential line search |
| `LRScheduler::step`, `LearningRateSchedule::call` | `COMPUTE`, `O(num_param_groups)` | scalar math |
| `Optimizer::state_dict`, `load_state_dict` | `COMPUTE` for metadata; moment tensors move `ASYNC` when `$tier` differs | `$vmem` tier migration is a DMA |
| `ModelCheckpoint`, `BackupAndRestore`, `CSVLogger`, `TensorBoard`, `RemoteMonitor` callbacks | `ASYNC` (writes enqueue and complete via `$intr_cycle`; the training loop never blocks on I/O) | file/network I/O |
| `Metric::update_state`, `result`, `reset_state` | `COMPUTE`; cross-rank `result_synced()` is `ASYNC` (one all-reduce of the `$pbuf` accumulators) | accumulators are `$pbuf` |
| Hot-checkpoint of optimizer state at a step boundary | `SYNC-GATE` (strict durability fence, `$boot_hot_ckpt_zone` single-slot commit, `E8314`) | only gate in this document |

## 0.2 Error enum (`DlOptimError`, `E6330..E6369`)

> **PENDING CONVENTION (R2-E4-05)**: constructors in this document keep their infallible `new(...) -> X` signature (invalid hyper-parameters are a `$panic` in `$dev`, as in the other std docs); the checked variants are `try_new(<same args>) -> Result[X, DlOptimError]` on every optimizer, scheduler, and callback. If conventions standardize a different fallible-constructor idiom, follow it.

```vetra
@error_band("E6330..E6369")
$enum: DlOptimError : uint16 {
    ERR_OPT_INVALID_LR = 6330,             # lr < 0 or non-finite (Tensor lr must be a scalar $param/$pbuf)
    ERR_OPT_INVALID_BETA = 6331,           # beta not in [0,1)
    ERR_OPT_INVALID_EPS = 6332,            # eps < 0
    ERR_OPT_INVALID_WEIGHT_DECAY = 6333,   # weight_decay < 0
    ERR_OPT_INVALID_MOMENTUM = 6334,       # momentum < 0, nesterov without momentum > 0 and dampening == 0
    ERR_OPT_EMPTY_PARAM_LIST = 6335,       # optimizer given zero parameters
    ERR_OPT_DUPLICATE_PARAM = 6336,        # the same $param appears twice in one group
    ERR_OPT_PARAM_IN_TWO_GROUPS = 6337,    # add_param_group would put a $param into two groups
    ERR_OPT_STATE_DICT_MISMATCH = 6338,    # load_state_dict: group count / param count / shape mismatch
    ERR_OPT_CLOSURE_REQUIRED = 6339,       # LBFGS.step(None), SAMOptimizer.second_step without closure
    ERR_OPT_SPARSE_GRAD_UNSUPPORTED = 6340,# sparse $pslice gradient given to an optimizer without sparse support
    ERR_OPT_DENSE_GRAD_FOR_SPARSE = 6341,  # SparseAdam received a dense gradient
    ERR_OPT_FUSED_UNSUPPORTED = 6342,      # fused=true on a device/dtype without a fused kernel
    ERR_OPT_FOREACH_MIXED_DEVICE = 6343,   # foreach=true with parameters on different devices
    ERR_OPT_SCHEDULE_EXHAUSTED = 6344,     # OneCycleLR/LinearLR step beyond total_steps (strict mode)
    ERR_OPT_MODE_INVALID = 6345,           # mode not in {"min","max"}, anneal_strategy not in {"cos","linear"}, scale_mode unknown
    ERR_OPT_MILESTONES_UNSORTED = 6346,    # MultiStepLR/SequentialLR milestones not strictly increasing
    ERR_OPT_SCHEDULER_ORDER = 6347,        # scheduler.step() called before optimizer.step() (strict mode; default is a W_DL_SCHEDULER_ORDER warning)
    ERR_OPT_CALLBACK_ABORT = 6348,         # callback requested stop_training (not a failure; carried through fit's result)
    ERR_OPT_MONITOR_NOT_FOUND = 6349,      # EarlyStopping/ModelCheckpoint/ReduceLROnPlateau monitor key missing from logs
    ERR_OPT_CHECKPOINT_WRITE = 6350,       # ModelCheckpoint/BackupAndRestore write failed
    ERR_OPT_METRIC_SHAPE = 6351,           # y_true/y_pred/sample_weight shape disagreement
    ERR_OPT_METRIC_NOT_UPDATED = 6352,     # result() before any update_state for metrics that require data
    ERR_OPT_THRESHOLD_RANGE = 6353,        # threshold/recall/specificity not in [0,1]
    ERR_OPT_EMA_NOT_ENABLED = 6354,        # finalize_variable_values/SwapEMAWeights with use_ema == false
    ERR_OPT_ACCUMULATION_INVALID = 6355,   # gradient_accumulation_steps == 0 or 1 with accumulation callbacks
    ERR_OPT_LOSS_SCALE_FLOOR = 6356,       # dynamic loss scale fell below 1.0 (persistent overflow)
    ERR_OPT_LINE_SEARCH_FAILED = 6357,     # LBFGS strong-Wolfe line search could not satisfy the conditions
    ERR_OPT_CAPTURE_UNSUPPORTED = 6358,    # capturable=true on a device without graph capture
    ERR_OPT_WARMUP_INVALID = 6359,         # warmup_steps > total_steps, or negative
    ERR_OPT_SAM_ORDER = 6360,              # SAM second_step before first_step
    ERR_OPT_GROUP_OPTION_UNKNOWN = 6361,   # param_group option key not in the optimizer's defaults
    ERR_OPT_HESSIAN_STALE = 6362,          # SophiaG.step before any update_hessian
    ERR_OPT_STEP_CANCELLED = 6363          # step_async handle dropped; moments restored to last committed step
}
```

## 0.3 Optimizer base state and hyper-parameter vocabulary

```vetra
$struct: ParamGroupOptions {                       # per-group overrides (torch param_groups[i][key])
    $field: Option[float64] lr;  $field: Option[float64] weight_decay;  $field: Option[float64] momentum;
    $field: Option[(float64, float64)] betas;  $field: Option[float64] eps;
    $field: bool maximize <- false;                # ascend instead of descend
    $field: Option[bool] foreach;                  # None = auto: multi-tensor when >= 2 params on one device
    $field: Option[bool] fused;                    # None = auto: fused kernel when the device/dtype has one
    $field: bool capturable <- false;              # state lives on device so the step can be graph-captured (no host sync, step counter on device)
    $field: bool differentiable <- false;          # step is itself differentiable (meta-learning), disables fused/foreach
}

$struct: OptimizerState {                          # what Optimizer::state_dict serializes
    $field: u64 step_count;
    $field: $pdict[str, $preg[float32]] per_param;     # "exp_avg", "exp_avg_sq", "max_exp_avg_sq", "momentum_buffer", "square_avg", ...
    $field: $arr[ParamGroup] groups;
}
```

Hyper-parameter conventions common to all optimizers (PyTorch parity): `lr` may be a scalar `float64` or a scalar `$pbuf[float32]` (so a scheduler can change it without recompiling a captured step); `weight_decay` is L2 added to the gradient unless the class is decoupled (`AdamW`, `Lion`, `Muon`, `RAdam(decoupled_weight_decay <- true)`, `NAdam(decoupled_weight_decay <- true)`); `eps` is added to the *denominator after* the square root; bias correction uses the step counter `t` stored in `OptimizerState.step_count` (device-resident when `capturable`). State tensors are allocated lazily on the first `step` in the same `$vmem` tier as the parameter (`$tier1_vram` for GPU weights) and are `$preg` (never in `$param`), so `state_dict` size is `2P` floats for Adam-family, `P` for momentum SGD, `0` for plain SGD.


---

# 1. PYTORCH `torch.optim`, `lr_scheduler` & `swa_utils` (`$std::dl::optim`)

```vetra
$trait: Optimizer {
    $fn:"zero_grad"($mut self, bool set_to_none <- true) -> void;
    $fn:"step"($mut self, Option[Fn[$preg[float32]()]] closure <- None) -> Result[Option[float64], NonParametricContainerError];
    $fn:"add_param_group"($mut self, &$pdict[str, Any] param_group) -> Result[void, NonParametricContainerError];
    $fn:"state_dict"($self_ref) -> $pdict[str, Any];
    $fn:"load_state_dict"($mut self, &$pdict[str, Any] state_dict) -> void;
    $fn:"register_step_pre_hook"($mut self, Fn[void(&mut Self)] hook) -> RemovableHandle;
    $fn:"register_step_post_hook"($mut self, Fn[void(&mut Self)] hook) -> RemovableHandle;
}

$cls: "SGD"      { $mtd: "new"(&$plist[$param[float32]] params, float64 lr <- 1e-3, float64 momentum <- 0.0, float64 dampening <- 0.0, float64 weight_decay <- 0.0, bool nesterov <- false) -> SGD; }
$cls: "Adam"     { $mtd: "new"(&$plist[$param[float32]] params, float64 lr <- 1e-3, (float64, float64) betas <- (0.9, 0.999), float64 eps <- 1e-8, float64 weight_decay <- 0.0, bool amsgrad <- false) -> Adam; }
$cls: "AdamW"    { $mtd: "new"(&$plist[$param[float32]] params, float64 lr <- 1e-3, (float64, float64) betas <- (0.9, 0.999), float64 eps <- 1e-8, float64 weight_decay <- 0.01, bool amsgrad <- false) -> AdamW; }
$cls: "SparseAdam"{ $mtd: "new"(&$plist[$param[float32]] params, float64 lr <- 1e-3, (float64, float64) betas <- (0.9, 0.999), float64 eps <- 1e-8) -> SparseAdam; } # Consumes $pslice sparse grads
$cls: "Adamax"   { $mtd: "new"(&$plist[$param[float32]] params, float64 lr <- 2e-3, (float64, float64) betas <- (0.9, 0.999), float64 eps <- 1e-8, float64 weight_decay <- 0.0) -> Adamax; }
$cls: "ASGD"     { $mtd: "new"(&$plist[$param[float32]] params, float64 lr <- 1e-2, float64 lambd <- 1e-4, float64 alpha <- 0.75, float64 t0 <- 1e6, float64 weight_decay <- 0.0) -> ASGD; }
$cls: "LBFGS"    { $mtd: "new"(&$plist[$param[float32]] params, float64 lr <- 1.0, u32 max_iter <- 20u, u32 history_size <- 100u, Option[str] line_search_fn <- Some("strong_wolfe")) -> LBFGS; }
$cls: "NAdam"    { $mtd: "new"(&$plist[$param[float32]] params, float64 lr <- 2e-3, (float64, float64) betas <- (0.9, 0.999), float64 momentum_decay <- 4e-3) -> NAdam; }
$cls: "RAdam"    { $mtd: "new"(&$plist[$param[float32]] params, float64 lr <- 1e-3, (float64, float64) betas <- (0.9, 0.999), float64 weight_decay <- 0.0, bool decoupled_weight_decay <- false) -> RAdam; }
$cls: "RMSprop"  { $mtd: "new"(&$plist[$param[float32]] params, float64 lr <- 1e-2, float64 alpha <- 0.99, float64 eps <- 1e-8, float64 momentum <- 0.0, bool centered <- false) -> RMSprop; }
$cls: "Rprop"    { $mtd: "new"(&$plist[$param[float32]] params, float64 lr <- 1e-2, (float64, float64) etas <- (0.5, 1.2), (float64, float64) step_sizes <- (1e-6, 50.0)) -> Rprop; }
$cls: "Adadelta" { $mtd: "new"(&$plist[$param[float32]] params, float64 lr <- 1.0, float64 rho <- 0.9, float64 eps <- 1e-6) -> Adadelta; }
$cls: "Adagrad"  { $mtd: "new"(&$plist[$param[float32]] params, float64 lr <- 1e-2, float64 lr_decay <- 0.0, float64 weight_decay <- 0.0) -> Adagrad; }
$cls: "Muon"     { $mtd: "new"(&$plist[$param[float32]] params, float64 lr <- 0.02, float64 weight_decay <- 0.01, float64 momentum <- 0.95, bool nesterov <- true, u32 ns_steps <- 5u) -> Muon; }

# Adaptive Gradient Clipping, Curvature-Aware & Strict-Saddle Escape Optimizers (backed by weights-update-and-backpropagation-engine.md)
$cls: "AdaptiveGradClipper" {
    $field: float64 clip_factor;
    $field: float64 eps;
    $mtd: "new"(float64 clip_factor <- 0.01, float64 eps <- 1e-3, bool scale_invariant <- true) -> AdaptiveGradClipper;
    $mtd: "clip_gradients"($self_ref, &$plist[$param[float32]] params, $mut $plist[$preg[float32]] grads) -> float64;
}

$cls: "SAMOptimizer" {
    $field: float64 rho;
    $field: bool adaptive;
    $mtd: "new"(&$plist[$param[float32]] params, float64 rho <- 0.05, bool adaptive <- false) -> SAMOptimizer;
    $mtd: "first_step"($mut self, bool zero_grad <- true) -> void;
    $mtd: "second_step"($mut self, Any base_optimizer, bool zero_grad <- true) -> void;
}

$cls: "SophiaG" {
    $field: float64 lr;
    $field: float64 rho;
    $mtd: "new"(&$plist[$param[float32]] params, float64 lr <- 1e-4, (float64, float64) betas <- (0.965, 0.99), float64 rho <- 0.04, float64 weight_decay <- 0.1, u32 hessian_interval_k <- 10u) -> SophiaG;
    $mtd: "update_hessian"($mut self, &$plist[$preg[float32]] hutchinson_diag) -> void;
    $mtd: "step"($mut self, bool bs_scaled <- true) -> void;
}

$cls: "PerturbedSGD" {
    $field: float64 lr;
    $field: float64 saddle_grad_threshold;
    $field: float64 noise_radius;
    $mtd: "new"(&$plist[$param[float32]] params, float64 lr <- 0.01, float64 momentum <- 0.9, float64 saddle_grad_threshold <- 1e-4, float64 noise_radius <- 1e-2) -> PerturbedSGD;
    $mtd: "step"($mut self) -> bool;
}

# PyTorch Learning Rate Schedulers (torch.optim.lr_scheduler) & SWA / EMA (torch.optim.swa_utils)
$trait: LRScheduler {
    $fn:"step"($mut self, Option[u64] epoch <- None) -> void;
    $fn:"get_last_lr"($self_ref) -> $arr[float64];
    $fn:"state_dict"($self_ref) -> $dict;
    $fn:"load_state_dict"($mut self, &$dict state_dict) -> void;
}

$cls: "LambdaLR"                 { $mtd: "new"(Optimizer opt, Fn[float64(u64)] lr_lambda) -> LambdaLR; }
$cls: "MultiplicativeLR"         { $mtd: "new"(Optimizer opt, Fn[float64(u64)] lr_lambda) -> MultiplicativeLR; }
$cls: "StepLR"                   { $mtd: "new"(Optimizer opt, u64 step_size, float64 gamma <- 0.1) -> StepLR; }
$cls: "MultiStepLR"              { $mtd: "new"(Optimizer opt, &$arr[u64] milestones, float64 gamma <- 0.1) -> MultiStepLR; }
$cls: "ConstantLR"               { $mtd: "new"(Optimizer opt, float64 factor <- 0.333, u64 total_iters <- 5u) -> ConstantLR; }
$cls: "LinearLR"                 { $mtd: "new"(Optimizer opt, float64 start_factor <- 0.333, float64 end_factor <- 1.0, u64 total_iters <- 5u) -> LinearLR; }
$cls: "ExponentialLR"            { $mtd: "new"(Optimizer opt, float64 gamma) -> ExponentialLR; }
$cls: "PolynomialLR"             { $mtd: "new"(Optimizer opt, u64 total_iters <- 5u, float64 power <- 1.0) -> PolynomialLR; }
$cls: "CosineAnnealingLR"        { $mtd: "new"(Optimizer opt, u64 T_max, float64 eta_min <- 0.0) -> CosineAnnealingLR; }
$cls: "CosineAnnealingWarmRestarts"{ $mtd: "new"(Optimizer opt, u64 T_0, u64 T_mult <- 1u, float64 eta_min <- 0.0) -> CosineAnnealingWarmRestarts; }
$cls: "ChainedScheduler"         { $mtd: "new"(&$arr[LRScheduler] schedulers) -> ChainedScheduler; }
$cls: "SequentialLR"             { $mtd: "new"(Optimizer opt, &$arr[LRScheduler] schedulers, &$arr[u64] milestones) -> SequentialLR; }
$cls: "ReduceLROnPlateau"        { $mtd: "new"(Optimizer opt, str mode <- "min", float64 factor <- 0.1, u32 patience <- 10u, float64 threshold <- 1e-4) -> ReduceLROnPlateau; $mtd: "step_metric"($mut self, float64 metrics) -> void; }
$cls: "CyclicLR"                 { $mtd: "new"(Optimizer opt, float64 base_lr, float64 max_lr, u64 step_size_up <- 2000u, str mode <- "triangular") -> CyclicLR; }
$cls: "OneCycleLR"               { $mtd: "new"(Optimizer opt, float64 max_lr, u64 total_steps, float64 pct_start <- 0.3, str anneal_strategy <- "cos") -> OneCycleLR; }

$cls: "AveragedModel" { # SWA / EMA shadow parameters backed by $pbuf containers
    $field: Module module; $field: $pbuf[i64] n_averaged;
    $mtd: "new"(Module model, Option[float64] ema_decay <- None, bool use_buffers <- false) -> AveragedModel;
    $mtd: "update_parameters"($mut self, &Module model) -> void;
    $static $method: "get_ema_multi_avg_fn"(float64 decay <- 0.999) -> Fn[void(&$plist[$mut $pbuf[float32]], &$plist[$param[float32]])];
    $static $method: "get_swa_multi_avg_fn"() -> Fn[void(&$plist[$mut $pbuf[float32]], &$plist[$param[float32]])];
    $static $method: "update_bn"(Any loader, $mut Module model) -> void;
}
$cls: "SWALR"      { $mtd: "new"(Optimizer opt, float64 swa_lr, u64 anneal_epochs <- 10u, str anneal_strategy <- "cos") -> SWALR; }
$cls: "ParamGroup" { $field: $plist[$param[float32]] params; $field: float64 lr; $field: float64 weight_decay; $mtd: "new"(&$plist[$param[float32]] params, &$pdict[str, Any] options) -> ParamGroup; }
```

## 1.1 Additional optimizers (`torch.optim`, `torch-optimizer`, `optax`, `schedule-free`)

```vetra
$cls: "TorchAdafactor"   { $mtd: "new"(&$plist[$param[float32]] params, float64 lr <- 1e-2, (float64, float64) beta2_decay_eps <- (1e-30, 1e-3), float64 d <- 1.0, float64 beta2_decay <- -0.8, float64 weight_decay <- 0.0, bool foreach <- false, bool maximize <- false) -> TorchAdafactor; }   # factored second moment: O(rows+cols) per matrix, no first moment
$cls: "Lamb"             { $mtd: "new"(&$plist[$param[float32]] params, float64 lr <- 1e-3, (float64, float64) betas <- (0.9, 0.999), float64 eps <- 1e-6, float64 weight_decay <- 0.0, bool adam <- false, float64 clamp_value <- 10.0) -> Lamb; }       # layer-wise trust ratio ||w|| / ||update||
$cls: "Lars"             { $mtd: "new"(&$plist[$param[float32]] params, float64 lr <- 0.1, float64 momentum <- 0.9, float64 weight_decay <- 0.0, float64 trust_coefficient <- 0.001, float64 eps <- 1e-8) -> Lars; }
$cls: "AdaBelief"        { $mtd: "new"(&$plist[$param[float32]] params, float64 lr <- 1e-3, (float64, float64) betas <- (0.9, 0.999), float64 eps <- 1e-16, float64 weight_decay <- 0.0, bool rectify <- true) -> AdaBelief; }
$cls: "Adan"             { $mtd: "new"(&$plist[$param[float32]] params, float64 lr <- 1e-3, (float64, float64, float64) betas <- (0.98, 0.92, 0.99), float64 eps <- 1e-8, float64 weight_decay <- 0.0, bool no_prox <- false) -> Adan; }
$cls: "Lookahead"        { $mtd: "new"(Optimizer inner, u32 k <- 5u, float64 alpha <- 0.5) -> Lookahead; }                                         # slow weights every k fast steps
$cls: "ScheduleFreeAdamW"{ $mtd: "new"(&$plist[$param[float32]] params, float64 lr <- 2.5e-3, (float64, float64) betas <- (0.9, 0.999), float64 eps <- 1e-8, float64 weight_decay <- 0.0, u32 warmup_steps <- 0u, float64 r <- 0.0, float64 weight_lr_power <- 2.0) -> ScheduleFreeAdamW;
                           $mtd: "train"($mut self) -> void; $mtd: "eval"($mut self) -> void; }                                                      # must switch to eval() before evaluating (swaps to the averaged x)
$cls: "Shampoo"          { $mtd: "new"(&$plist[$param[float32]] params, float64 lr <- 1e-1, float64 momentum <- 0.0, float64 weight_decay <- 0.0, float64 epsilon <- 1e-4, u32 update_freq <- 1u) -> Shampoo; }       # Kronecker-factored preconditioner
$cls: "Soap"             { $mtd: "new"(&$plist[$param[float32]] params, float64 lr <- 3e-3, (float64, float64) betas <- (0.95, 0.95), float64 weight_decay <- 0.01, u32 precondition_frequency <- 10u, usize max_precond_dim <- 10000u) -> Soap; }
$cls: "Prodigy"          { $mtd: "new"(&$plist[$param[float32]] params, float64 lr <- 1.0, (float64, float64) betas <- (0.9, 0.999), float64 beta3_opt <- 0.0, float64 eps <- 1e-8, float64 weight_decay <- 0.0, float64 d0 <- 1e-6) -> Prodigy; }              # parameter-free LR estimation
$cls: "LionTorch"        { $mtd: "new"(&$plist[$param[float32]] params, float64 lr <- 1e-4, (float64, float64) betas <- (0.9, 0.99), float64 weight_decay <- 0.0) -> LionTorch; }                # sign of interpolated momentum
$cls: "ZeroRedundancyOptimizer" { $mtd: "new"(&$plist[$param[float32]] params, Any optimizer_class, &$pdict[str, Any] defaults) -> ZeroRedundancyOptimizer; $mtd: "consolidate_state_dict"($self_ref, u32 to_rank <- 0u) -> $handle[void]; }  # see distributed doc; optimizer state sharded over ranks via $pshard
```

(`TorchAdafactor` is `torch.optim.Adafactor`; the Keras `Adafactor` of Section 2 keeps its name, so there is no duplicate symbol. `Lion` of Section 2 is the Keras class; `LionTorch` is its `torch-optimizer` twin; the two are numerically identical for equal hyper-parameters.)

## 1.2 Gradient transformations (optax-style composition, `torch.nn.utils.clip_grad_*`)

```vetra
$trait: GradientTransformation {
    $fn:"init"($self_ref, &$plist[$param[float32]] params) -> $pdict[str, $preg[float32]];
    $fn:"update"($self_ref, &$plist[$preg[float32]] grads, $mut $pdict[str, $preg[float32]] state, Option[&$plist[$param[float32]]] params <- None) -> $plist[$preg[float32]];
}
$cls: "ChainTransform"          { $mtd: "new"(&$arr[GradientTransformation] steps) -> ChainTransform; }                            # optax.chain
$cls: "ClipByGlobalNorm"        { $mtd: "new"(float64 max_norm, float64 norm_type <- 2.0, bool error_if_nonfinite <- false) -> ClipByGlobalNorm; }   # clip_grad_norm_
$cls: "ClipByValue"             { $mtd: "new"(float64 clip_value) -> ClipByValue; }                                                  # clip_grad_value_
$cls: "ScaleByAdam"             { $mtd: "new"(float64 b1 <- 0.9, float64 b2 <- 0.999, float64 eps <- 1e-8) -> ScaleByAdam; }
$cls: "AddDecayedWeights"       { $mtd: "new"(float64 weight_decay) -> AddDecayedWeights; }
$cls: "ScaleByLearningRate"     { $mtd: "new"(Any lr_or_schedule) -> ScaleByLearningRate; }
$cls: "ApplyIfFinite"           { $mtd: "new"(GradientTransformation inner, u32 max_consecutive_errors <- 5u) -> ApplyIfFinite; }      # skip non-finite updates
$cls: "MultiSteps"              { $mtd: "new"(GradientTransformation inner, u32 every_k_schedule) -> MultiSteps; }                      # gradient accumulation
$cls: "InjectHyperparams"       { $mtd: "new"(GradientTransformation inner, &$arr[str] hyperparam_names) -> InjectHyperparams; }
$fn:"get_total_norm"(&$plist[$preg[float32]] grads, float64 norm_type <- 2.0, bool error_if_nonfinite <- false, bool foreach <- true) -> $handle[float64];      # torch.nn.utils.get_total_norm (ASYNC when ranks sync)
$fn:"clip_grads_with_norm"($mut $plist[$preg[float32]] grads, float64 max_norm, float64 total_norm, bool foreach <- true) -> void;
$fn:"clip_grad_norm"($mut $plist[$preg[float32]] grads, float64 max_norm, float64 norm_type <- 2.0, bool error_if_nonfinite <- false) -> Result[float64, DlOptimError];
$fn:"clip_grad_value"($mut $plist[$preg[float32]] grads, float64 clip_value) -> void;
$fn:"optimizer_from_chain"(ChainTransform chain, &$plist[$param[float32]] params) -> Optimizer;     # wraps a chain as an Optimizer
```

Clipping scale factor is `min(1, max_norm / (total_norm + 1e-6))`; with `error_if_nonfinite` a NaN/Inf norm raises `ERR_GRAD_OVERFLOW_NAN` (E6006) instead of poisoning the update. Under `$pshard` the total norm is computed with one all-reduce of per-rank partial sums of squares (ASYNC).

## 1.3 Schedule helpers (`transformers.get_*_schedule_with_warmup`, `torch.optim.lr_scheduler` completions)

```vetra
$cls: "WarmupLinearLR"     { $mtd: "new"(Optimizer opt, u64 warmup_steps, u64 total_steps, float64 min_lr_ratio <- 0.0) -> WarmupLinearLR; }
$cls: "WarmupCosineLR"     { $mtd: "new"(Optimizer opt, u64 warmup_steps, u64 total_steps, float64 num_cycles <- 0.5, float64 min_lr_ratio <- 0.0) -> WarmupCosineLR; }
$cls: "WsdSchedule"        { $mtd: "new"(Optimizer opt, u64 warmup_steps, u64 stable_steps, u64 decay_steps, str decay_type <- "cosine", float64 min_lr_ratio <- 0.0) -> WsdSchedule; }   # warmup-stable-decay
$cls: "InverseSqrtLR"      { $mtd: "new"(Optimizer opt, u64 warmup_steps, float64 scale <- 1.0) -> InverseSqrtLR; }                                      # Noam: scale * min(t^-0.5, t * warmup^-1.5)
$cls: "PolynomialWarmupLR" { $mtd: "new"(Optimizer opt, u64 warmup_steps, u64 total_steps, float64 lr_end <- 1e-7, float64 power <- 1.0) -> PolynomialWarmupLR; }

# Completions of the signatures above (all torch parameters)
$struct: PlateauOptions    { str mode <- "min"; float64 factor <- 0.1; u32 patience <- 10u; float64 threshold <- 1e-4; str threshold_mode <- "rel"; u32 cooldown <- 0u; float64 min_lr <- 0.0; float64 eps <- 1e-8; }
$struct: CyclicOptions     { u64 step_size_down <- 0u; str mode <- "triangular"; float64 gamma <- 1.0; bool cycle_momentum <- true; float64 base_momentum <- 0.8; float64 max_momentum <- 0.9; }
$struct: OneCycleOptions   { Option[u64] epochs <- None; Option[u64] steps_per_epoch <- None; float64 div_factor <- 25.0; float64 final_div_factor <- 1e4; bool three_phase <- false; bool cycle_momentum <- true; float64 base_momentum <- 0.85; float64 max_momentum <- 0.95; }
```

`LRScheduler` additional members: `last_epoch: i64` (starts at `-1`; first `step()` sets it to `0`), `get_lr()` (chainable closed form vs recursive form: `ChainedScheduler` uses recursive), `base_lrs`, `optimizer`, `print_lr(is_verbose, group, lr, epoch)`. Closed forms (see Section 3.4 table). `ReduceLROnPlateau` threshold semantics: `rel` improvement means `best * (1 - threshold)` for `min`, `best * (1 + threshold)` for `max`; `abs` means `best - threshold`/`best + threshold`; `cooldown` suppresses patience counting after a reduction; `min_lr` is a floor per group; reductions smaller than `eps` are skipped.

---

# 2. TENSORFLOW / KERAS OPTIMIZERS, LR SCHEDULES, CALLBACKS & STATEFUL METRICS (`$std::dl::keras`)

```vetra
# Learning Rate Schedules (tf.keras.optimizers.schedules)
$trait: LearningRateSchedule { $fn:"call"($self_ref, u64 step) -> float64; $fn:"get_config"($self_ref) -> $dict; }
$cls: "ExponentialDecay"        { $mtd: "new"(float64 initial_learning_rate, u64 decay_steps, float64 decay_rate, bool staircase <- false) -> ExponentialDecay; }
$cls: "PiecewiseConstantDecay"  { $mtd: "new"(&$arr[u64] boundaries, &$arr[float64] values) -> PiecewiseConstantDecay; }
$cls: "PolynomialDecay"         { $mtd: "new"(float64 initial_learning_rate, u64 decay_steps, float64 end_learning_rate <- 0.0001, float64 power <- 1.0, bool cycle <- false) -> PolynomialDecay; }
$cls: "InverseTimeDecay"        { $mtd: "new"(float64 initial_learning_rate, u64 decay_steps, float64 decay_rate, bool staircase <- false) -> InverseTimeDecay; }
$cls: "CosineDecay"             { $mtd: "new"(float64 initial_learning_rate, u64 decay_steps, float64 alpha <- 0.0, Option[float64] warmup_target <- None, u64 warmup_steps <- 0u) -> CosineDecay; }
$cls: "CosineDecayRestarts"     { $mtd: "new"(float64 initial_learning_rate, u64 first_decay_steps, float64 t_mul <- 2.0, float64 m_mul <- 1.0, float64 alpha <- 0.0) -> CosineDecayRestarts; }

# Keras Optimizers (apply_gradients operates strictly on ($preg/$pslice grad, $param var) pairs)
$trait: KerasOptimizer {
    $fn:"apply_gradients"($mut self, &$arr[(Any grad_preg_or_pslice, Any var_param)] grads_and_vars) -> Result[void, NonParametricContainerError];
    $fn:"minimize"($mut self, Fn[$preg[float32]()] loss_fn, &$plist[$param[float32]] var_list, Option[&mut GradientTape] tape <- None) -> Result[void, NonParametricContainerError];
    $fn:"finalize_variable_values"($mut self, &$plist[$mut $param[float32]] var_list) -> void; # Overwrites EMA weights if use_ema=true
}

$cls: "KerasSGD"        { $mtd: "new"(float64 learning_rate <- 0.01, float64 momentum <- 0.0, bool nesterov <- false, Option[float64] clipnorm <- None, Option[float64] global_clipnorm <- None) -> KerasSGD; }
$cls: "KerasRMSprop"    { $mtd: "new"(float64 learning_rate <- 0.001, float64 rho <- 0.9, float64 momentum <- 0.0, bool centered <- false) -> KerasRMSprop; }
$cls: "KerasAdam"       { $mtd: "new"(float64 learning_rate <- 0.001, float64 beta_1 <- 0.9, float64 beta_2 <- 0.999, bool amsgrad <- false, bool use_ema <- false) -> KerasAdam; }
$cls: "KerasAdamW"      { $mtd: "new"(float64 learning_rate <- 0.001, float64 weight_decay <- 0.004, float64 beta_1 <- 0.9, float64 beta_2 <- 0.999, Option[u32] gradient_accumulation_steps <- None) -> KerasAdamW; }
$cls: "KerasAdadelta"   { $mtd: "new"(float64 learning_rate <- 0.001, float64 rho <- 0.95) -> KerasAdadelta; }
$cls: "KerasAdagrad"    { $mtd: "new"(float64 learning_rate <- 0.001, float64 initial_accumulator_value <- 0.1) -> KerasAdagrad; }
$cls: "KerasAdamax"     { $mtd: "new"(float64 learning_rate <- 0.001, float64 beta_1 <- 0.9, float64 beta_2 <- 0.999) -> KerasAdamax; }
$cls: "KerasNadam"      { $mtd: "new"(float64 learning_rate <- 0.001, float64 beta_1 <- 0.9, float64 beta_2 <- 0.999) -> KerasNadam; }
$cls: "Ftrl"            { $mtd: "new"(float64 learning_rate <- 0.001, float64 learning_rate_power <- -0.5, float64 l1_regularization_strength <- 0.0, float64 l2_regularization_strength <- 0.0) -> Ftrl; }
$cls: "Lion"            { $mtd: "new"(float64 learning_rate <- 0.0001, float64 beta_1 <- 0.9, float64 beta_2 <- 0.99, float64 weight_decay <- 0.0) -> Lion; }
$cls: "Adafactor"       { $mtd: "new"(float64 learning_rate <- 0.001, float64 beta_2_decay <- -0.8, float64 epsilon_1 <- 1e-30, float64 epsilon_2 <- 1e-3, Option[float64] clip_threshold <- Some(1.0), bool relative_step <- true) -> Adafactor; }
$cls: "LossScaleOptimizer" { $mtd: "new"(KerasOptimizer inner_optimizer, bool dynamic <- true, float64 initial_scale <- 32768.0) -> LossScaleOptimizer; }

# Keras Callbacks (tf.keras.callbacks)
$trait: Callback {
    $fn:"on_train_begin"($mut self, &$dict logs) -> void;
    $fn:"on_epoch_begin"($mut self, u32 epoch, &$dict logs) -> void;
    $fn:"on_train_batch_end"($mut self, u64 batch, &$dict logs) -> void;
    $fn:"on_epoch_end"($mut self, u32 epoch, &$dict logs) -> void;
    $fn:"on_train_end"($mut self, &$dict logs) -> void;
}
$cls: "CallbackList"              { $mtd: "new"(&$arr[Callback] callbacks) -> CallbackList; }
$cls: "History"                   { $field: $dict history; $field: $arr[u32] epoch; }
$cls: "BaseLogger"                { $mtd: "new"() -> BaseLogger; }
$cls: "ModelCheckpoint"           { $mtd: "new"(str filepath, str monitor <- "val_loss", bool save_best_only <- false, bool save_weights_only <- false, str mode <- "auto") -> ModelCheckpoint; }
$cls: "EarlyStopping"             { $mtd: "new"(str monitor <- "val_loss", float64 min_delta <- 0.0, u32 patience <- 0u, str mode <- "auto", bool restore_best_weights <- false) -> EarlyStopping; }
$cls: "TensorBoard"               { $mtd: "new"(str log_dir <- "logs", u32 histogram_freq <- 0u, bool write_graph <- true, str profile_batch <- "0") -> TensorBoard; }
$cls: "ReduceLROnPlateauCallback" { $mtd: "new"(str monitor <- "val_loss", float64 factor <- 0.1, u32 patience <- 10u, float64 min_lr <- 0.0) -> ReduceLROnPlateauCallback; }
$cls: "LearningRateScheduler"     { $mtd: "new"(Fn[float64(u32, float64)] schedule) -> LearningRateScheduler; }
$cls: "CSVLogger"                 { $mtd: "new"(str filename, str separator <- ",", bool append <- false) -> CSVLogger; }
$cls: "TerminateOnNaN"            { $mtd: "new"() -> TerminateOnNaN; }
$cls: "RemoteMonitor"             { $mtd: "new"(str root <- "http://localhost:9000") -> RemoteMonitor; }
$cls: "ProgbarLogger"             { $mtd: "new"() -> ProgbarLogger; }
$cls: "BackupAndRestore"          { $mtd: "new"(str backup_dir) -> BackupAndRestore; }
$cls: "LambdaCallback"            { $mtd: "new"(Option[Fn[void(u32, &$dict)]] on_epoch_end <- None) -> LambdaCallback; }
$cls: "SwapEMAWeights"            { $mtd: "new"(bool swap_on_epoch <- false) -> SwapEMAWeights; }

# Stateful Streaming Metrics (tf.keras.metrics; accumulator state held in non-grad $pbuf containers)
$trait: Metric {
    $fn:"update_state"($mut self, &TorchTensor[Any] y_true, &TorchTensor[Any] y_pred, Option[&TorchTensor[float32]] sample_weight <- None) -> void;
    $fn:"result"($self_ref) -> TorchTensor[float32];
    $fn:"reset_state"($mut self) -> void;
}
$cls: "MeanMetric"                    { $field: $pbuf[float64] total; $field: $pbuf[float64] count; $mtd: "new"(str name <- "mean") -> MeanMetric; }
$cls: "SumMetric"                     { $field: $pbuf[float64] total; $mtd: "new"(str name <- "sum") -> SumMetric; }
$cls: "Accuracy"                      { $mtd: "new"() -> Accuracy; }
$cls: "BinaryAccuracy"                { $mtd: "new"(float64 threshold <- 0.5) -> BinaryAccuracy; }
$cls: "CategoricalAccuracy"           { $mtd: "new"() -> CategoricalAccuracy; }
$cls: "SparseCategoricalAccuracy"     { $mtd: "new"() -> SparseCategoricalAccuracy; }
$cls: "TopKCategoricalAccuracy"       { $mtd: "new"(u32 k <- 5u) -> TopKCategoricalAccuracy; }
$cls: "SparseTopKCategoricalAccuracy" { $mtd: "new"(u32 k <- 5u) -> SparseTopKCategoricalAccuracy; }
$cls: "AUC"                           { $mtd: "new"(u32 num_thresholds <- 200u, str curve <- "ROC", str summation_method <- "interpolation") -> AUC; }
$cls: "PrecisionMetric"               { $mtd: "new"(float64 thresholds <- 0.5) -> PrecisionMetric; }
$cls: "RecallMetric"                  { $mtd: "new"(float64 thresholds <- 0.5) -> RecallMetric; }
$cls: "F1Score"                       { $mtd: "new"(Option[str] average <- None, Option[float64] threshold <- None) -> F1Score; }
$cls: "FBetaScore"                    { $mtd: "new"(float64 beta <- 1.0, Option[str] average <- None) -> FBetaScore; }
$cls: "PrecisionAtRecall"             { $mtd: "new"(float64 recall) -> PrecisionAtRecall; }
$cls: "SensitivityAtSpecificity"      { $mtd: "new"(float64 specificity) -> SensitivityAtSpecificity; }
$cls: "SpecificityAtSensitivity"      { $mtd: "new"(float64 sensitivity) -> SpecificityAtSensitivity; }
$cls: "TruePositives"                 { $field: $pbuf[float64] accumulator; $mtd: "new"(float64 thresholds <- 0.5) -> TruePositives; }
$cls: "FalsePositives"                { $field: $pbuf[float64] accumulator; $mtd: "new"(float64 thresholds <- 0.5) -> FalsePositives; }
$cls: "TrueNegatives"                 { $field: $pbuf[float64] accumulator; $mtd: "new"(float64 thresholds <- 0.5) -> TrueNegatives; }
$cls: "FalseNegatives"                { $field: $pbuf[float64] accumulator; $mtd: "new"(float64 thresholds <- 0.5) -> FalseNegatives; }
$cls: "IoU"                           { $mtd: "new"(usize num_classes, &$arr[usize] target_class_ids) -> IoU; }
$cls: "BinaryIoU"                     { $mtd: "new"(&$arr[usize] target_class_ids <- [0u, 1u], float64 threshold <- 0.5) -> BinaryIoU; }
$cls: "MeanIoU"                       { $mtd: "new"(usize num_classes) -> MeanIoU; }
$cls: "OneHotIoU"                     { $mtd: "new"(usize num_classes, &$arr[usize] target_class_ids) -> OneHotIoU; }
$cls: "OneHotMeanIoU"                 { $mtd: "new"(usize num_classes) -> OneHotMeanIoU; }
$cls: "RootMeanSquaredError"          { $mtd: "new"() -> RootMeanSquaredError; }
$cls: "MeanAbsoluteErrorMetric"       { $mtd: "new"() -> MeanAbsoluteErrorMetric; }
$cls: "MeanAbsolutePercentageErrorMetric"{ $mtd: "new"() -> MeanAbsolutePercentageErrorMetric; }
$cls: "MeanSquaredErrorMetric"        { $mtd: "new"() -> MeanSquaredErrorMetric; }
$cls: "MeanSquaredLogarithmicErrorMetric"{ $mtd: "new"() -> MeanSquaredLogarithmicErrorMetric; }
$cls: "LogCoshErrorMetric"            { $mtd: "new"() -> LogCoshErrorMetric; }
$cls: "MeanRelativeError"             { $mtd: "new"(&$arr[float64] normalizer) -> MeanRelativeError; }
$cls: "KLDivergenceMetric"            { $mtd: "new"() -> KLDivergenceMetric; }
$cls: "PoissonMetric"                 { $mtd: "new"() -> PoissonMetric; }
$cls: "HingeMetric"                   { $mtd: "new"() -> HingeMetric; }
$cls: "SquaredHingeMetric"            { $mtd: "new"() -> SquaredHingeMetric; }
$cls: "CategoricalHingeMetric"        { $mtd: "new"() -> CategoricalHingeMetric; }
$cls: "CosineSimilarityMetric"        { $mtd: "new"(i32 axis <- -1) -> CosineSimilarityMetric; }
$cls: "R2Score"                       { $mtd: "new"(str class_aggregation <- "uniform_average") -> R2Score; }
$cls: "ConcordanceCorrelation"        { $mtd: "new"() -> ConcordanceCorrelation; }
$cls: "Perplexity"                    { $mtd: "new"(bool from_logits <- false, Option[i64] mask_token_id <- None) -> Perplexity; }

# Optimizer Runtime Hooks ($std::hooks::ml_dl parity)
$cls: "OptimizerHookBridge" {
    $field: bool with_kwargs;
    $mtd: "register_step_pre_hook"($mut self, &mut Optimizer opt, Fn[void(&Optimizer, &Any, &Any)] hook) -> RemovableHandle;
    $mtd: "register_step_post_hook"($mut self, &mut Optimizer opt, Fn[void(&Optimizer, &Any, &Any)] hook) -> RemovableHandle;
    $mtd: "register_state_dict_pre_hook"($mut self, &mut Optimizer opt, Fn[void(&Optimizer)] hook) -> RemovableHandle;
    $mtd: "register_load_state_dict_post_hook"($mut self, &mut Optimizer opt, Fn[void(&Optimizer)] hook) -> RemovableHandle;
}

$export: {
    Optimizer, ParamGroup, SGD, Adam, AdamW, SparseAdam, Adamax, ASGD, LBFGS, NAdam, RAdam, RMSprop, Rprop, Adadelta, Adagrad, Muon,
    AdaptiveGradClipper, SAMOptimizer, SophiaG, PerturbedSGD,
    LRScheduler, LambdaLR, MultiplicativeLR, StepLR, MultiStepLR, ConstantLR, LinearLR, ExponentialLR, PolynomialLR,
    CosineAnnealingLR, CosineAnnealingWarmRestarts, ChainedScheduler, SequentialLR, ReduceLROnPlateau, CyclicLR, OneCycleLR,
    AveragedModel, SWALR,
    LearningRateSchedule, ExponentialDecay, PiecewiseConstantDecay, PolynomialDecay, InverseTimeDecay, CosineDecay, CosineDecayRestarts,
    KerasOptimizer, KerasSGD, KerasRMSprop, KerasAdam, KerasAdamW, KerasAdadelta, KerasAdagrad, KerasAdamax, KerasNadam, Ftrl, Lion, Adafactor, LossScaleOptimizer,
    Callback, CallbackList, History, BaseLogger, ModelCheckpoint, EarlyStopping, TensorBoard, ReduceLROnPlateauCallback,
    LearningRateScheduler, CSVLogger, TerminateOnNaN, RemoteMonitor, ProgbarLogger, BackupAndRestore, LambdaCallback, SwapEMAWeights,
    Metric, MeanMetric, SumMetric, Accuracy, BinaryAccuracy, CategoricalAccuracy, SparseCategoricalAccuracy, TopKCategoricalAccuracy,
    SparseTopKCategoricalAccuracy, AUC, PrecisionMetric, RecallMetric, F1Score, FBetaScore, PrecisionAtRecall,
    SensitivityAtSpecificity, SpecificityAtSensitivity, TruePositives, FalsePositives, TrueNegatives, FalseNegatives,
    IoU, BinaryIoU, MeanIoU, OneHotIoU, OneHotMeanIoU, RootMeanSquaredError, MeanAbsoluteErrorMetric, MeanAbsolutePercentageErrorMetric,
    MeanSquaredErrorMetric, MeanSquaredLogarithmicErrorMetric, LogCoshErrorMetric, MeanRelativeError, KLDivergenceMetric,
    PoissonMetric, HingeMetric, SquaredHingeMetric, CategoricalHingeMetric, CosineSimilarityMetric, R2Score, ConcordanceCorrelation, Perplexity,
    OptimizerHookBridge,
    DlOptimError, ParamGroupOptions, OptimizerState, TorchAdafactor, Lamb, Lars, AdaBelief, Adan, Lookahead, ScheduleFreeAdamW, Shampoo, Soap, Prodigy, LionTorch, ZeroRedundancyOptimizer,
    GradientTransformation, ChainTransform, ClipByGlobalNorm, ClipByValue, ScaleByAdam, AddDecayedWeights, ScaleByLearningRate, ApplyIfFinite, MultiSteps, InjectHyperparams,
    get_total_norm, clip_grads_with_norm, clip_grad_norm, clip_grad_value, optimizer_from_chain,
    WarmupLinearLR, WarmupCosineLR, WsdSchedule, InverseSqrtLR, PolynomialWarmupLR, PlateauOptions, CyclicOptions, OneCycleOptions,
    CallbackFull, KerasOptimizerBase, KerasOptimizerHelpers, KerasMuon,
    BinaryCrossentropyMetric, CategoricalCrossentropyMetric, SparseCategoricalCrossentropyMetric, HuberMetric, PearsonCorrelation, MeanTensor, TopKAccuracyAtK,
    MetricCollection, ClasswiseWrapper, BootstrapWrapper
};
```

## 2.1 Callback hooks and Keras 3 `Optimizer` base arguments

```vetra
$trait: CallbackFull {                                   # complete Callback hook set (extends Callback of the block above)
    $fn:"on_batch_begin"($mut self, u64 batch, &$dict logs) -> void;
    $fn:"on_batch_end"($mut self, u64 batch, &$dict logs) -> void;
    $fn:"on_train_batch_begin"($mut self, u64 batch, &$dict logs) -> void;
    $fn:"on_epoch_begin"($mut self, u32 epoch, &$dict logs) -> void;
    $fn:"on_test_begin"($mut self, &$dict logs) -> void;   $fn:"on_test_end"($mut self, &$dict logs) -> void;
    $fn:"on_test_batch_begin"($mut self, u64 batch, &$dict logs) -> void;   $fn:"on_test_batch_end"($mut self, u64 batch, &$dict logs) -> void;
    $fn:"on_predict_begin"($mut self, &$dict logs) -> void;  $fn:"on_predict_end"($mut self, &$dict logs) -> void;
    $fn:"on_predict_batch_begin"($mut self, u64 batch, &$dict logs) -> void;   $fn:"on_predict_batch_end"($mut self, u64 batch, &$dict logs) -> void;
    $fn:"set_model"($mut self, &KerasModel model) -> void;
    $fn:"set_params"($mut self, &$dict params) -> void;
    $fn:"stop_training"($self_ref) -> bool;
}

$struct: KerasOptimizerBase {
    $field: float64 weight_decay <- 0.0;  $field: Option[float64] clipnorm;  $field: Option[float64] clipvalue;  $field: Option[float64] global_clipnorm;
    $field: bool use_ema <- false;  $field: float64 ema_momentum <- 0.99;  $field: Option[u32] ema_overwrite_frequency;
    $field: Option[float64] loss_scale_factor;  $field: Option[u32] gradient_accumulation_steps;  $field: Option[str] name;
    $field: $pbuf[i64] iterations;                        # step counter, a non-grad $pbuf
}
$cls: "KerasOptimizerHelpers" {
    $mtd: "iterations"(&KerasOptimizer opt) -> i64;
    $mtd: "learning_rate"(&KerasOptimizer opt) -> float64;
    $mtd: "set_learning_rate"($mut KerasOptimizer opt, float64 lr) -> Result[void, DlOptimError];     # error if lr is a LearningRateSchedule
    $mtd: "variables"(&KerasOptimizer opt) -> $arr[&$preg[float32]];
    $mtd: "build"($mut KerasOptimizer opt, &$plist[$param[float32]] var_list) -> void;
    $mtd: "from_config"(&$dict config) -> Result[KerasOptimizer, DlOptimError];
}
$cls: "KerasMuon"      { $mtd: "new"(float64 learning_rate <- 0.001, float64 adam_beta_1 <- 0.9, float64 adam_beta_2 <- 0.999, float64 epsilon <- 1e-7, float64 weight_decay <- 0.1, float64 momentum <- 0.95, bool nesterov <- true, u32 ns_steps <- 5u, bool exclude_embeddings <- true) -> KerasMuon; }   # 2D weights Muon; others AdamW
```

Callback ordering per fit: `on_train_begin`, then per epoch `on_epoch_begin`, per batch `on_train_batch_begin` / `on_train_batch_end`, after validation `on_test_*`, `on_epoch_end`; `EarlyStopping` sets `stop_training` which `fit` observes at the epoch boundary (`ERR_OPT_CALLBACK_ABORT` is carried in the returned `History`, not raised). `monitor` keys not present in `logs` raise `ERR_OPT_MONITOR_NOT_FOUND` at the first `on_epoch_end` (Keras only warns). `ModelCheckpoint(save_best_only <- true)` compares with `mode` (`"auto"` infers `max` for names containing `acc`/`auc`/`f1`, else `min`); `filepath` supports `{epoch}` and any key of `logs`. `ReduceLROnPlateauCallback` writes the new LR through `set_learning_rate`. Large-checkpoint writes are `ASYNC`; training resumes while the write completes and the next epoch's checkpoint waits for it.

## 2.2 Extra metrics

```vetra
$cls: "BinaryCrossentropyMetric"            { $mtd: "new"(bool from_logits <- false, float64 label_smoothing <- 0.0) -> BinaryCrossentropyMetric; }
$cls: "CategoricalCrossentropyMetric"       { $mtd: "new"(bool from_logits <- false, float64 label_smoothing <- 0.0) -> CategoricalCrossentropyMetric; }
$cls: "SparseCategoricalCrossentropyMetric" { $mtd: "new"(bool from_logits <- false, i32 axis <- -1) -> SparseCategoricalCrossentropyMetric; }
$cls: "HuberMetric"                         { $mtd: "new"(float64 delta <- 1.0) -> HuberMetric; }
$cls: "PearsonCorrelation"                  { $mtd: "new"(i32 axis <- -1) -> PearsonCorrelation; }
$cls: "MeanTensor"                          { $field: $pbuf[float64] total; $field: $pbuf[float64] count; $mtd: "new"(Option[$arr[usize]] shape <- None) -> MeanTensor; }
$cls: "TopKAccuracyAtK"                     { $mtd: "new"(u32 k <- 5u, bool sparse <- true) -> TopKAccuracyAtK; }
$cls: "MetricCollection"                    { $mtd: "new"(&$dict[str, Metric] metrics, Option[str] prefix <- None, Option[str] postfix <- None) -> MetricCollection;
                                              $mtd: "update_all"($mut self, &TorchTensor[Any] y_true, &TorchTensor[Any] y_pred) -> void;
                                              $mtd: "compute_all"($self_ref) -> $dict[str, TorchTensor[float32]];
                                              $mtd: "result_synced"($self_ref) -> $handle[$dict[str, TorchTensor[float32]]]; }      # all-reduce of every $pbuf accumulator (ASYNC)
$cls: "ClasswiseWrapper"                    { $mtd: "new"(Metric inner, Option[&$arr[str]] labels <- None) -> ClasswiseWrapper; }
$cls: "BootstrapWrapper"                    { $mtd: "new"(Metric inner, usize num_bootstraps <- 10u, Option[u64] seed <- None) -> BootstrapWrapper; }
```

Metric aggregation contract: every accumulator is a `$pbuf[float64]` (sums, counts, confusion cells) so `update_state` is associative; distributed `result_synced` sums accumulators across ranks and then applies the final formula (so `F1` over shards equals `F1` of the union, never the mean of shard `F1`s). `AUC(num_thresholds)` uses a fixed threshold grid with trapezoid or `interpolation` summation (`ROC`/`PR`); `MeanIoU` accumulates the `num_classes^2` confusion matrix; `Perplexity` is `exp(mean cross-entropy)` with `mask_token_id` excluded.

---

# 3. REFERENCE ADDENDUM: API CONTRACTS, PARITY MAP, EDGE CASES & TEST GUIDANCE

## 3.1 Cross-Language Parity Map

| Capability | C / C++ (LibTorch) | Python (PyTorch / Keras) | Rust (`burn` / `candle-nn`) | Java (DL4J / DJL) | Vetra `$std::dl::optim` |
| :--- | :--- | :--- | :--- | :--- | :--- |
| First-order optimizers | `torch::optim::SGD`, `Adam`, `AdamW` | `torch.optim.*`, `keras.optimizers.*` | `burn::optim::AdamW`, `Sgd` | `Adam`, `Sgd`, `AdaGrad` | `SGD`, `Adam`, `AdamW`, `Muon`, `Lion`, `Adafactor`, `Ftrl` |
| Second-order / curvature | `torch::optim::LBFGS` | `LBFGS`, `SAM`, `SophiaG` | custom | `LBFGS` | `LBFGS`, `SAMOptimizer`, `SophiaG`, `PerturbedSGD` |
| LR schedulers | `StepLR`, `CosineAnnealingLR` | `lr_scheduler.*`, `keras.optimizers.schedules.*` | `LrScheduler` | `ISchedule` | `StepLR`..`OneCycleLR`, `ExponentialDecay`..`CosineDecayRestarts` |
| SWA / EMA | custom | `torch.optim.swa_utils.AveragedModel` | custom | custom | `AveragedModel`, `SWALR`, `SwapEMAWeights` |
| Callbacks & streaming metrics | custom | `keras.callbacks.*`, `keras.metrics.*` | `Metric` trait | `ScoreIterationListener` | `Callback` (16 impls), `Metric` (23+ stateful `$pbuf` impls) |
| Gradient transformation chains | `optax` (C++ none) | `optax.chain`, `torch.nn.utils.clip_grad_norm_` | `burn::optim::GradientClipping` | `GradientNormalization` | `ChainTransform`, `ClipByGlobalNorm`, `MultiSteps`, `ApplyIfFinite` |
| Large-batch / second-order | n/a | `LAMB`, `LARS`, `Shampoo`, `SOAP` (torch-optimizer, distributed-shampoo) | custom | n/a | `Lamb`, `Lars`, `Shampoo`, `Soap` |
| Schedule-free / parameter-free | n/a | `schedulefree`, `prodigyopt` | n/a | n/a | `ScheduleFreeAdamW`, `Prodigy` |
| Warmup helpers | n/a | `transformers.get_*_schedule_with_warmup` | n/a | n/a | `WarmupLinearLR`, `WarmupCosineLR`, `WsdSchedule`, `InverseSqrtLR` |
| Metric collections | n/a | `torchmetrics.MetricCollection`, `ClasswiseWrapper` | n/a | `Evaluation` | `MetricCollection`, `ClasswiseWrapper`, `BootstrapWrapper` |
| `foreach`/`fused`/`capturable` flags | CUDA kernels | `torch.optim.*(foreach, fused, capturable)` | n/a | n/a | `ParamGroupOptions` (`foreach`, `fused`, `capturable`) |
| Not provided | n/a | `torch.optim.Optimizer` Python subclass hooks via monkey-patching; `torch.distributed.optim` RPC optimizers | n/a | n/a | RPC optimizers (use `$pshard` + `ZeroRedundancyOptimizer`); no Python-level monkey patching |

## 3.2 Contract Matrix

| Component | Complexity (per step) | Memory Ownership (`$vmem`) | Thread-Safety | Primary Errors |
| :--- | :--- | :--- | :--- | :--- |
| `SGD` / `Momentum` | `O(P)` | `$param` weights + optional `$preg` momentum buffer | Exclusive `&mut self` | `NonParametricContainerError` |
| `Adam` / `AdamW` / `NAdam` / `RAdam` | `O(P)` | `$param` + 2×`$preg` (`m_t`, `v_t`, optional `v_max`) | Exclusive `&mut self`; fused `@param.chg` kernel | `NonParametricContainerError`, `NanOrInfGradientOverflowError` |
| `SparseAdam` | `O(nnz)` | Consumes `$pslice` sparse grads; updates active rows only | Exclusive `&mut self` | `NonParametricContainerError` |
| `Muon` | `O(P + ns_steps · d²)` | Newton–Schulz orthogonalization scratch in `$preg` | Exclusive `&mut self` | `NonParametricContainerError` |
| `LBFGS` | `O(history_size · P)` | `$preg` history ring `(s_k, y_k)` | Single-thread closure evaluation | `NonParametricContainerError` |
| `LRScheduler::step` | `O(num_param_groups)` | Mutates `ParamGroup::lr` in-place | Same thread as optimizer `step()` | — |
| `AveragedModel::update_parameters` | `O(P)` | Shadow weights in `$pbuf` (non-grad) | Exclusive `&mut self` | — |
| `Metric::update_state` / `result` | `O(batch)` / `O(1)` | Accumulators in `$pbuf` | Thread-local or rank-synchronized | `ShapeMismatchForwardError` |

## 3.3 Edge Cases & Invariants

1. **Decoupled vs L2 weight decay**: `Adam` applies `weight_decay` to the gradient (`g + wd * w`), whereas `AdamW` and `KerasAdamW` apply decoupled decay directly to `$param` (`w *= 1 - lr * wd`), avoiding scaling by adaptive second moments.
2. **Sparse gradients in `SparseAdam`**: passing dense `$preg` gradients or non-`$param` weights raises `NonParametricContainerError`; dense layers should live in a separate `AdamW` optimizer.
3. **`LBFGS` closure requirement**: `LBFGS::step(Some(closure))` evaluates the closure multiple times per step for strong-Wolfe line search; passing `None` is rejected.
4. **`ReduceLROnPlateau`**: unlike epoch-based schedulers, `step_metric(val_loss)` must be called after validation evaluation; `patience` counts consecutive non-improving epochs beyond `threshold`.
5. **`OneCycleLR` total_steps**: calling `step()` more than `total_steps` times clamps or raises a step-budget fault rather than wrapping `lr` negative.
6. **`AveragedModel` BatchNorm refresh**: after SWA weight averaging finishes, `AveragedModel::update_bn(loader, &mut model)` must be run in `train()` mode with `NoGradGuard` so `$pbuf` running statistics match averaged weights.
7. **`Metric::reset_state()`**: stateful metrics accumulate across batches in `$pbuf`; failing to call `reset_state()` at epoch boundaries leaks prior epoch counts into `result()`.
8. **Fused vs foreach vs single-tensor**: all three paths must agree to within `1 ulp` per element for `float32` math (`float64` accumulators for norms); a golden test compares them on every optimizer.
9. **`maximize <- true`** negates the gradient before the update (it does not negate `weight_decay`, which still pulls toward zero).
10. **`param_groups` options** may override `lr`, `weight_decay`, `momentum`, `betas`, `eps`; unknown keys raise `ERR_OPT_GROUP_OPTION_UNKNOWN` (PyTorch silently ignores them, a frequent bug source).
11. **Scheduler/optimizer order**: calling `scheduler.step()` before the first `optimizer.step()` skips the first LR value; Vetra emits `W_DL_SCHEDULER_ORDER` (or `ERR_OPT_SCHEDULER_ORDER` in strict mode).
12. **Resuming**: `Optimizer::load_state_dict` restores moments *and* `step_count`; restoring into a different group layout is `ERR_OPT_STATE_DICT_MISMATCH`. Moment tensors are re-bound to the destination `$param`'s tier.
13. **`lr` as a `$pbuf` scalar**: lets a graph-captured step see schedule updates; with a plain `float64` LR the captured graph would bake in a stale value, so `capturable <- true` requires the `$pbuf` form (`ERR_OPT_CAPTURE_UNSUPPORTED` otherwise).
14. **EMA with `use_ema`**: `ema_momentum` applies to `$pbuf` shadow copies updated each step (`ema = m * ema + (1 - m) * w`); `SwapEMAWeights` swaps shadow and live weights around evaluation and restores them afterwards, so validation uses EMA weights without disturbing training.

## 3.4 Update-rule reference (closed forms used by the golden tests)

| Optimizer | Update (per element, `t` = step, `g` gradient after weight-decay handling) |
| :--- | :--- |
| `SGD` | `v = momentum * v + (1 - dampening) * g`; `w -= lr * (nesterov ? g + momentum * v : v)` (first step: `v = g`) |
| `Adam` | `m = b1 m + (1-b1) g`; `v = b2 v + (1-b2) g^2`; `w -= lr * (m / (1-b1^t)) / (sqrt(v / (1-b2^t)) + eps)`; `amsgrad`: `v_max = max(v_max, v)` replaces `v` |
| `AdamW` | `w *= 1 - lr * wd` then the Adam step with `g` unchanged |
| `Adamax` | `u = max(b2 u, abs(g))`; `w -= lr / (1-b1^t) * m / (u + eps)` |
| `NAdam` | Adam with Nesterov look-ahead and `mu_t = b1 (1 - 0.5 * 0.96^(t * momentum_decay))` |
| `RAdam` | rectification term `rho_t = rho_inf - 2 t b2^t / (1-b2^t)`; if `rho_t > 5` use the variance-rectified step else un-adapted SGD-with-momentum step |
| `RMSprop` | `sq = alpha sq + (1-alpha) g^2`; `centered`: `avg = alpha avg + (1-alpha) g`, denominator `sqrt(sq - avg^2) + eps`; `w -= lr * g / denom` (or via momentum buffer) |
| `Adagrad` | `acc += g^2`; `w -= lr / (1 + (t-1) * lr_decay) * g / (sqrt(acc) + eps)` |
| `Adadelta` | `sq = rho sq + (1-rho) g^2`; `dx = sqrt(acc_delta + eps) / sqrt(sq + eps) * g`; `acc_delta = rho acc_delta + (1-rho) dx^2`; `w -= lr * dx` |
| `Rprop` | per-element step size multiplied by `etaplus` if sign unchanged, `etaminus` if flipped (clamped to `step_sizes`), `w -= sign(g) * step`; gradient zeroed after a flip |
| `ASGD` | SGD with averaged iterate `ax` and `eta = lr / (1 + lambd * lr * t)^alpha`, averaging after `t0` |
| `Lion` | `c = b1 m + (1-b1) g`; `w -= lr * (sign(c) + wd * w)`; `m = b2 m + (1-b2) g` |
| `Lamb` | Adam direction `r = m_hat / (sqrt(v_hat) + eps) + wd w`; trust ratio `phi(||w||) / ||r||`; `w -= lr * ratio * r` |
| `Muon` | momentum `B = mu B + g`; update `O = NewtonSchulz5(B)` (orthogonalized, `ns_steps` iterations of the quintic `a X + b (X X^T) X + c (X X^T)^2 X`, `(a,b,c) = (3.4445, -4.7750, 2.0315)`), `w -= lr * O * max(1, rows/cols)^0.5`; applies only to 2D weights |
| `Adafactor` | factored `R`, `C` second-moment row/column accumulators, update RMS clipped at `d` |
| `SophiaG` | `m = b1 m + (1-b1) g`; every `k` steps `h = b2 h + (1-b2) hessian_diag_estimate`; `w -= lr * clip(m / max(rho * bs * h, eps), 1)` |
| `LBFGS` | two-loop recursion over `history_size` pairs `(s, y)`; strong-Wolfe line search when `line_search_fn = "strong_wolfe"` |

| Scheduler | Closed form for `lr_t` (`t = last_epoch`, base `lr_0`) |
| :--- | :--- |
| `StepLR` | `lr_0 * gamma^floor(t / step_size)` |
| `MultiStepLR` | `lr_0 * gamma^(# milestones <= t)` |
| `ConstantLR` | `lr_0 * (t < total_iters ? factor : 1)` |
| `LinearLR` | `lr_0 * (start + (end - start) * min(t, total_iters) / total_iters)` |
| `ExponentialLR` | `lr_0 * gamma^t` |
| `PolynomialLR` | `lr_0 * (1 - min(t, total_iters) / total_iters)^power` |
| `CosineAnnealingLR` | `eta_min + (lr_0 - eta_min) * (1 + cos(pi t / T_max)) / 2` |
| `CosineAnnealingWarmRestarts` | cosine with `T_cur` reset at cycle boundaries; cycle length `T_i = T_0 * T_mult^i` |
| `OneCycleLR` | warm-up from `max_lr / div_factor` to `max_lr` over `pct_start * total_steps` (cos/linear), then anneal to `max_lr / (div_factor * final_div_factor)`; `three_phase` adds a final linear phase |
| `CyclicLR` | triangular: `base + (max - base) * max(0, 1 - abs(x))` with `x = t / step_size - 2 * cycle + 1`; `triangular2` halves amplitude each cycle; `exp_range` scales by `gamma^t` |
| `ReduceLROnPlateau` | stateful (not closed-form): `lr *= factor` after `patience` non-improving metrics |
| `ExponentialDecay` (Keras) | `lr_0 * decay_rate^(t / decay_steps)` (`floor` when `staircase`) |
| `CosineDecay` (Keras) | `lr_0 * ((1 - alpha) * (1 + cos(pi min(t, decay_steps) / decay_steps)) / 2 + alpha)`; warm-up linear to `warmup_target` over `warmup_steps` |
| `WarmupCosineLR` | `lr_0 * t / warmup` for `t < warmup`, then `0.5 * (1 + cos(pi * num_cycles * 2 * progress))` |
| `InverseSqrtLR` | `scale * min((t+1)^-0.5, (t+1) * warmup^-1.5)` |

## 3.5 Worked Example — `AdamW` + `OneCycleLR` + `AveragedModel` + `EarlyStopping`

```vetra
$import: { $std::dl; }

$fn: run_optimized_step(
    $mut Sequential net,
    &TorchTensor[float32] x,
    &TorchTensor[i64] y,
    u64 total_steps
) -> Result[void, DlError] {
    $var: $plist[$param[float32]] params <- $plist::from(net.parameters(true));
    $var: AdamW opt <- AdamW::new(&params, 3e-4, (0.9, 0.999), 1e-8, 0.01, false);
    $var: OneCycleLR sched <- OneCycleLR::new(opt, 1e-3, total_steps, 0.3, "cos");
    $var: AveragedModel ema <- AveragedModel::new(net, Some(0.999), false);
    $var: CrossEntropyLoss loss_fn <- CrossEntropyLoss::new("mean", 0.0);

    opt.zero_grad(true);
    $var: $preg[float32] logits <- net.forward(x);
    $var: $preg[float32] loss <- loss_fn.call(logits, y);
    loss.backward();

    opt.step(None)?;
    sched.step(None);
    ema.update_parameters(&net);
    $ret Ok(());
}
```

## 3.5.1 Worked Example - Param groups, gradient transformation chain, Keras optimizer with EMA and accumulation, and a plateau callback

```vetra
$import: { $std::dl; }

$fn: build_param_groups(&Module net) -> Result[AdamW, DlOptimError] {
    $var: $plist[$param[float32]] decay <- $plist::new();
    $var: $plist[$param[float32]] no_decay <- $plist::new();
    $for: (name, p) $in net.named_parameters("", true) {
        $if: name.ends_with(".bias") || name.contains("norm") { no_decay.append(p); } $else { decay.append(p); }
    }
    $var: AdamW opt <- AdamW::new(&decay, 3e-4, (0.9, 0.95), 1e-8, 0.1, false);
    opt.add_param_group(&$pdict::from([("params", no_decay), ("weight_decay", 0.0)]))
        .map_err(|e| DlOptimError::ERR_OPT_GROUP_OPTION_UNKNOWN)?;
    $ret Ok(opt);
}

$fn: chained_step(&$plist[$param[float32]] params, $mut $plist[$preg[float32]] grads) -> Result[void, DlOptimError] {
    $var: ChainTransform chain <- ChainTransform::new([
        ClipByGlobalNorm::new(1.0, 2.0, true),
        ScaleByAdam::new(0.9, 0.95, 1e-8),
        AddDecayedWeights::new(0.1),
        ScaleByLearningRate::new(WarmupCosineLR_schedule(2000u, 100000u, 3e-4))
    ]);
    $var: Optimizer opt <- optimizer_from_chain(chain, params);
    opt.step(None).map_err(|e| DlOptimError::ERR_OPT_STATE_DICT_MISMATCH)?;
    $ret Ok(());
}

$fn: keras_fit(KerasModel model, Any x, Any y) -> $handle[Result[$dict, DlError]] {
    $var: KerasAdamW opt <- KerasAdamW::new(1e-3, 0.004, 0.9, 0.999, Some(4u));      # 4-step gradient accumulation
    model.compile(opt, "sparse_categorical_crossentropy", Some([SparseCategoricalAccuracy::new()]), false, true);
    $var: $arr[Any] cbs <- [
        EarlyStopping::new("val_loss", 0.0, 3u, "auto", true),
        ReduceLROnPlateauCallback::new("val_loss", 0.5, 1u, 1e-6),
        ModelCheckpoint::new("ckpt/{epoch}.vtm", "val_loss", true, false, "auto")
    ];
    $ret KerasModelExt::fit_async(model, x, Some(y), 64u, 20u, Some(cbs));
}

$test: "scheduler_golden_curves" {
    $var: SGD opt <- SGD::new(&params, 0.1, 0.0, 0.0, 0.0, false);
    $var: CosineAnnealingLR sched <- CosineAnnealingLR::new(opt, 100u, 0.0);
    $for: t $in 0u..100u { assert_close(sched.get_last_lr()[0], 0.05 * (1.0 + cos(PI * t as float64 / 100.0)), 1e-12, 1e-15); opt.step(None)?; sched.step(None); }
}
```

> **PENDING CONVENTION (R2-E4-06)**: `.map_err(|e| ...)` closure form and `WarmupCosineLR_schedule(..)` as a `LearningRateSchedule` constructor helper are illustrative (see R2-E4-04 for closure syntax); the schedule is a `LearningRateSchedule` implemented by `WarmupCosineLR` for the Keras-style `ScaleByLearningRate`.

### Migration table (PyTorch / Keras / optax -> Vetra)

| Python | Vetra |
| :--- | :--- |
| `torch.optim.AdamW(params, lr=3e-4, weight_decay=0.1)` | `AdamW::new(&params, 3e-4, (0.9, 0.999), 1e-8, 0.1, false)` |
| `opt = Adam(params, fused=True)` | `ParamGroupOptions(fused <- Some(true))` (auto by default) |
| `opt.param_groups[0]["lr"] = x` | `opt.param_groups()[0].lr <- x` |
| `lr_scheduler.OneCycleLR(opt, max_lr, total_steps=n)` | `OneCycleLR::new(opt, max_lr, n, 0.3, "cos")` |
| `clip_grad_norm_(params, 1.0)` | `clip_grad_norm(&mut grads, 1.0, 2.0, false)?` |
| `optax.chain(optax.clip_by_global_norm(1.0), optax.adamw(lr))` | `ChainTransform::new([ClipByGlobalNorm::new(1.0, 2.0, false), ScaleByAdam::new(..), AddDecayedWeights::new(wd), ScaleByLearningRate::new(lr)])` |
| `keras.optimizers.AdamW(use_ema=True)` | `KerasAdamW` + `KerasOptimizerBase.use_ema <- true` |
| `callbacks.EarlyStopping(patience=3, restore_best_weights=True)` | `EarlyStopping::new("val_loss", 0.0, 3u, "auto", true)` |
| `torchmetrics.MetricCollection({...})` | `MetricCollection::new(&metrics, None, None)` |
| `schedulefree.AdamWScheduleFree` | `ScheduleFreeAdamW` (+ `train()`/`eval()`) |

## 3.6 Performance, Platform & Test Guidance

- **Fused Multi-Tensor Kernels**: `SGD`, `Adam`, `AdamW`, and `Lion` dispatch to fused multi-tensor `@param.chg` kernels that update all `$param` slabs in a single launch, reducing kernel-launch overhead on GPU and maximizing AVX-512/AMX cache locality on CPU.
- **Platform notes**: fused kernels exist for x86-64 (AVX2/AVX-512 with non-temporal stores for `P > 2^24`), ARM64 (NEON/SVE2), and GPU/TPU; the optimizer state of `Adam`-family is placed in the same tier as the weights, and `ZeroRedundancyOptimizer` shards it `1/world` per rank over `$pshard`, demoting cold state to `$tier3_cxl` when `$tier1_vram` is tight (`bg_bw_cap_pct <= 15%` migration traffic). Under `PWR_FAIL` the moments are part of the `$boot_hot_ckpt_zone` slot, so a resumed step is bit-exact.
- **Testing & Benchmarks**:
  - **Golden update rules**: each optimizer is checked for 100 steps against the closed forms of Section 3.4 on a fixed `float64` problem (`1e-12` relative) and fused/foreach/single-tensor agreement (Section 3.3, item 8).
  - **State round-trip**: `state_dict` -> `load_state_dict` -> continue equals uninterrupted run, bit for bit.
  - **Fault injection**: NaN gradient with `ApplyIfFinite` skips the step and keeps moments; dropped `step_async` handle restores moments (`ERR_OPT_STEP_CANCELLED`).
  - `$bench: "optimizer_step_throughput" { $sweep: { optimizer: ["SGD", "AdamW", "Lion", "Muon", "Shampoo"], params_millions: [10u, 100u, 1000u], mode: ["foreach", "fused"] }; $metric: ["step_ms", "bytes_moved"]; }`
  - **Quadratic convergence test**: verify `AdamW`, `SGD(nesterov=true)`, `Muon`, and `LBFGS` minimize a convex quadratic $f(w) = \frac{1}{2} \|Aw - b\|^2$ to `< 1e-6` within expected step budgets.
  - **Scheduler golden curves**: compare `CosineAnnealingLR`, `OneCycleLR`, and `CosineDecayRestarts` `get_last_lr()` values against closed-form analytical formulas.
  - **Metric parity**: verify `AUC(ROC)`, `F1Score`, `MeanIoU`, and `Perplexity` against `reset_state()` + multi-batch accumulation vs single-batch evaluation.
- **Cross-links**: [`std-dl-library.md`](std-dl-library.md), [`std-dl-layers-functional-library.md`](std-dl-layers-functional-library.md), [`std-dl-data-amp-distributions-library.md`](std-dl-data-amp-distributions-library.md).

