# DL PACKAGE MEMBER: OPTIMIZERS, LR SCHEDULERS, SWA/EMA, CALLBACKS & METRICS ($std::dl::optim, lr_scheduler, keras.callbacks, metrics)

- **NOTE**: Member #3 of the **`std-dl`** Standard Library Package ([`std-dl-library.md`](std-dl-library.md), `$default` scope), backed by numerical step kernels in [`FirstOrderDlOptimizerKernels` / `LrScheduleMathKernels`](../math/std-advmath-roots-optimize-library.md).
- **NOTE**: **Parametric Container Enforcement**: All optimizers validate via `ParametricGradGuard` that weight targets are **`$param`**, **`$pshard`**, **`$plist`**, or **`$pdict`** and gradient/moment slots are **`$preg`** / **`$pslice`**. Passing plain `$var`/`$buf`/`$reg`/`$arr`/`$list`/`$dict` raises **`NonParametricContainerError`**. Stateful EMA/SWA and Keras `Metric` accumulators reside in **`$pbuf`**.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax (`__xxx`) is strictly forbidden.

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

---

# 2. TENSORFLOW / KERAS OPTIMIZERS, LR SCHEDULES, CALLBACKS & STATEFUL METRICS (`$std::dl::keras`)

```vetra
# Learning Rate Schedules (tf.keras.optimizers.schedules)
$trait: LearningRateSchedule { $fn:"call"(&self, u64 step) -> float64; $fn:"get_config"(&self) -> $dict; }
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
$cls: "Adafactor"       { $mtd: "new"(float64 learning_rate <- 0.001, Option[float64] clip_threshold <- Some(1.0)) -> Adafactor; }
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
    OptimizerHookBridge
};
```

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

## 3.4 Worked Example — `AdamW` + `OneCycleLR` + `AveragedModel` + `EarlyStopping`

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

## 3.5 Performance, Platform & Test Guidance

- **Fused Multi-Tensor Kernels**: `SGD`, `Adam`, `AdamW`, and `Lion` dispatch to fused multi-tensor `@param.chg` kernels that update all `$param` slabs in a single launch, reducing kernel-launch overhead on GPU and maximizing AVX-512/AMX cache locality on CPU.
- **Testing & Benchmarks**:
  - **Quadratic convergence test**: verify `AdamW`, `SGD(nesterov=true)`, `Muon`, and `LBFGS` minimize a convex quadratic $f(w) = \frac{1}{2} \|Aw - b\|^2$ to `< 1e-6` within expected step budgets.
  - **Scheduler golden curves**: compare `CosineAnnealingLR`, `OneCycleLR`, and `CosineDecayRestarts` `get_last_lr()` values against closed-form analytical formulas.
  - **Metric parity**: verify `AUC(ROC)`, `F1Score`, `MeanIoU`, and `Perplexity` against `reset_state()` + multi-batch accumulation vs single-batch evaluation.
- **Cross-links**: [`std-dl-library.md`](std-dl-library.md), [`std-dl-layers-functional-library.md`](std-dl-layers-functional-library.md), [`std-dl-data-amp-distributions-library.md`](std-dl-data-amp-distributions-library.md).

