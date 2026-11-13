# STANDARD DEEP LEARNING, NEURAL NETWORKS & OPTIMIZERS PACKAGE ($std::dl / $std::tf / $std::keras / pkg: std-dl)

- **NOTE**: This specification defines the **`std-dl` (`$std::dl`, aliased as `$std::torch::dl`, `$std::tf`, and `$std::keras`) Standard Library Package**, registered natively inside Vetra's **`$default`** standard library prelude (`at $env:$path::$default <- "std.dl" get .`, `at $env:$path::$default <- "std.tf" get .`, or `at $env:$path::$default <- "std.keras" get .`).
- **NOTE**: Pure matrix, tensor, device, storage, sparse-matrix, and mathematical autograd primitives (`TorchTensor`, `UntypedStorage`, `TensorDevice`, `TensorDType`, `AcceleratorStream`, `TensorAutograd`, `TorchMatrixOps`, `TorchSparseTensorOps`, `TorchLinAlg`, `TorchTensorOps`, `NestedTensor`, `MaskedTensor`, `NamedTensor`, `TensorQuantOps`) are defined in [`$std::linalg`](../math/std-matrix-tensor-library.md) and reused directly without duplication. For Vetra-native model, tensor, pipeline, and checkpoint formats (`.vts`, `.vtm`, `.vtg`, `.vckpt`, `.vtd`, `.vpl`), see [`std-model-format-and-serialization-library.md`](std-model-format-and-serialization-library.md); for exhaustive low-bit quantization (`torchao`, `bitsandbytes`, `AWQ`, `GPTQ`, `EXL2`, `GGUF`, `PEFT`/QLoRA, `Optimum`/`Quanto`, `INC`, `ModelOpt`, `ORT`), see [`std-quantization-compression-library.md`](std-quantization-compression-library.md) (`$std::quant`).
- **NOTE**: Every learnable weight, state buffer, gradient register, module collection, sharded parameter, sparse slice, differentiable loop array, and differentiable model pipeline in `$std::dl` uses Vetra's **9-Container Parametric Family (`$param`, `$pbuf`, `$preg`, `$plist`, `$pdict`, `$pshard`, `$pslice`, `$parray`, `$ppl` / `$parampipeline`)**. Computing gradients for backpropagation or applying optimizer updates to non-parametric containers (`$var`, `$buf`, `$reg`, `$arr`, `$list`, `$dict`, `$set`, raw tensors) raises **`ERR_NON_PARAMETRIC_GRAD_CONTAINER` (`NonParametricContainerError`)**, and inside **`$ppl` / `$parampipeline`** all non-parametric containers are forced **`$static`** (`ERR_PPL_NON_STATIC_CONTAINER` / `PplStaticViolationError`) so zero gradients cut off.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax (`__xxx`) is strictly forbidden and converted to the `$xxx` form. On every host/VPS, all concurrent `.vtra` training and inference jobs attach cleanly to the **single `$vetra_host_ctrl` backend controller and unified `$vmem` array** (`task_namespace_id` + `PKEY` isolated, `E8310` split-brain blocked)—eliminating cross-script collisions while enabling cross-job `Origin ± Delta` weight sharing. Every `$param`, `$preg`, `$pbuf`, and `$pshard` pointer across CPU, GPU, and MPU/NPU operates **strictly over Vetra's logical `$vmem` array** (never direct/indirect raw physical RAM/VRAM/Storage addresses), resolved lock-free (`< 1 ns`, `$hw_fastpath_no_syscall: true`) through Ring-0-sealed, asynchronously EBR-rotated [`__vetragot__`](../../conventions/dunder-variables-and-special-identifiers.md) (`$zero_stw_ebr: true`, `memory-safety.md`). Under exponential request/training surges, `__vetragot__`, `$tc`, and `__stackpointer__` spawn `2^k` asynchronous shard clones and gracefully despawn them back to solo when traffic subsides (`E8311` failover protected), paired with `bg_bw_cap_pct <= 15%` anti-thrash stability, **hardware bit-flip/ECC `CE`/`DUE` parity failover (`E8312`)**, **`PWR_FAIL` `IST1`/`IST2` emergency flush (`E8313`)**, **single-slot lossless hypercompressed backend-AEAD checkpoints in `$boot_hot_ckpt_zone` (deleted immediately on clean exit; `30m..7d` TTL on fault before auto-reap, `E8314`)**, and **L1–L5 catastrophic crash fallback (`E8309`)** so training and inference resume seamlessly on rebooted or heterogeneous hardware.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

---

# 1. PACKAGE MANIFEST (`$pkg`), MEMBER COLLECTION & `$default` REGISTRATION

```text
+----------------------------------------------------------------------------------------------------------+
|  std-dl Package Architecture ($default Scope -> Parametric Family, $std::linalg, AMX/WMMA, NCCL, $pl)    |
|                                                                                                          |
|  [std-dl-library.md]                            Umbrella $pkg: "std-dl", 8 Parametric Containers, FSM    |
|   ├── std-dl-layers-functional-library.md       ::nn, ::functional, ::init, ::utils, ::keras::layers     |
|   ├── std-dl-optimizers-schedules-library.md    ::optim, ::lr_scheduler, ::swa, ::callbacks, ::metrics   |
|   ├── std-dl-data-amp-distributions-library.md  ::data, ::tf_data, ::amp, ::checkpoint, ::distributions  |
|   ├── std-dl-distributed-compiler-deploy-library::distributed ($pshard), ::compile/fx/export, ::ao/tflite|
|   └── std-dl-domains-vision-text-audio-library  ::vision, ::audio, ::text, ::applications, ::trainer     |
+----------------------------------------------------------------------------------------------------------+
```

| # | Member Spec File | PyTorch / TensorFlow Sub-Namespaces | Primary Domain Coverage |
| :-: | :--- | :--- | :--- |
| **1** | [`std-dl-library.md`](std-dl-library.md) | Package Umbrella (`$std::dl` / `$std::tf` / `$std::keras`), `containers`, `autograd`, `nn.Module`, `tf.GradientTape`, `keras.Model` | `$pkg: "std-dl"`, 9 parametric wrappers (`$param`..`$parray`, `$ppl`/`$parampipeline`), `ParametricGradGuard`, `PplStaticCoercionGuard`, `AutogradFunction`/`vjp`/`jvp`/`NoGradGuard`, `Module`/`Sequential`/`KerasModel`/`GradientTape`, `$stmac`, `$ppl` |
| **2** | [`std-dl-layers-functional-library.md`](std-dl-layers-functional-library.md) | `nn`, `nn.functional`, `nn.init`, `nn.utils`, `keras.layers`, `keras.losses`, `keras.initializers`, `keras.regularizers`, `keras.constraints` | Every PyTorch & Keras layer (Linear, Conv1d..3d, Pool, Norm, RNN/LSTM/GRU, MultiheadAttention/Transformer, Embedding, Dropout), all activations, all 41 losses, initializers, regularizers, constraints, clipping & pruning |
| **3** | [`std-dl-optimizers-schedules-library.md`](std-dl-optimizers-schedules-library.md) | `torch.optim`, `lr_scheduler`, `swa_utils`, `keras.optimizers`, `schedules`, `callbacks`, `metrics` | All PyTorch optimizers + 15 LR schedulers + SWA/EMA + all Keras optimizers/schedules + all 16 callbacks + all 23 stateful streaming metrics |
| **4** | [`std-dl-data-amp-distributions-library.md`](std-dl-data-amp-distributions-library.md) | `torch.utils.data`, `tf.data`, `torch.amp`, `keras.mixed_precision`, `torch.utils.checkpoint`, `torch.distributions` | `DataLoader`/`Dataset`/Samplers, complete `tf.data.Dataset` pipeline, `AutocastGuard`/`GradScaler`/`PrecisionPolicy`, `checkpoint`, and reparameterized neural distributions |
| **5** | [`std-dl-distributed-compiler-deploy-library.md`](std-dl-distributed-compiler-deploy-library.md) | `torch.distributed` (`DDP`/`FSDP`/`DTensor`/`TP`/`PP`), `tf.distribute`, `torch.compile`/`fx`/`export`/`jit`, `torch.ao.quantization`, `onnx`, `saved_model`, `tflite` | Distributed training on `$pshard`, `CUDAGraph`, `FxTracer`/`ExportedProgram`, `TfFunctionXla`, PTQ/QAT/PT2E quantization, ONNX, `SavedModel`, and `TFLite` |
| **6** | [`std-dl-domains-vision-text-audio-library.md`](std-dl-domains-vision-text-audio-library.md) | `torchvision`, `torchaudio`, `torchtext`, `keras.applications`, `DlTrainer` | Vision transforms v2 & detection ops (`nms`/`roi_align`/`focal_loss`), Audio spectrograms/MFCC/Resample, Text tokenization/BPE/RoPE, Backbones (`ResNet`/`ViT`/`ConvNeXt`), high-level `DlTrainer` |

```vetra
$pkg: {
    $name: "std-dl",
    $version: "1.0.0",
    $edition: "2026",
    $scope: "$default",
    $authors: ["Core Language & Deep Learning Systems Group"],
    $license: "Apache-2.0",

    $workspace: {
        $members: [
            "std-dl-layers-functional-library.md",
            "std-dl-optimizers-schedules-library.md",
            "std-dl-data-amp-distributions-library.md",
            "std-dl-distributed-compiler-deploy-library.md",
            "std-dl-domains-vision-text-audio-library.md"
        ]
    },

    $dependencies: {
        "std-linalg":          "$default",  # TorchTensor, TensorDevice, TensorDType, AcceleratorStream, TensorAutograd (NO duplicate tensor ops)
        "std-advmath":         "$default",  # FirstOrderDlOptimizerKernels, LrScheduleMathKernels, TorchDistributionEngine
        "std-profiler":        "$default",  # DlTraceProfiler, FlopCounterMode, SummaryWriter
        "std-concurrency":     "$default",  # CollectiveCommBackend, AsyncPrefetchWorkerPool
        "std-file-binaryfmt":  "$default",  # SafeTensorsFile, ModelCheckpointIo, TfRecordWriter/Reader
        "std-ml":              "$default",  # SklearnDlBridge
        "std-transforms":      "$default",  # STFT/Spectrogram/FFT audio kernels
        "std-flowchart":       "$default"   # $stmac training FSM & $pl stage execution
    },

    $features: {
        "default":   ["containers", "nn", "keras", "optim", "data", "amp", "distributions", "distributed", "compile", "deploy", "domains", "hetero_mesh_coexec"],
        "gpu_accel": ["$tier1_vram", "flash_sdpa", "nccl_fsdp", "xla_inductor_cudagraphs", "barrier_free_vmem_cross_fetch"]
    }
}

at $env:$path::$default <- "std.dl" get .
at $env:$path::$default <- "std.tf" get { "TfVariable", "GradientTape", "TfFunction", "TfDataset", "SavedModelExporter" }
at $env:$path::$default <- "std.keras" get { "KerasLayer", "KerasModel", "KerasSequential", "KerasInput", "KerasAdamW" }
```

---

# 2. THE 8 PARAMETRIC CONTAINERS & STRICT GRADIENT EXCLUSIVITY (`$std::dl::containers`)

```vetra
@error_band("E6001..E6099")
$enum: DlError {
    ERR_NON_PARAMETRIC_GRAD_CONTAINER, # Attempted gradient computation or optimizer update on $var/$buf/$reg/$arr/$list/$dict
    ERR_PPL_NON_STATIC_CONTAINER,      # Attempted dynamic mutation of non-parametric container inside $ppl / $parampipeline
    ERR_PPL_GRADIENT_PATH_CUT,         # Detected severed VJP/tape path inside $ppl / $parampipeline graph
    ERR_PPL_ML_DL_LANE_COLLISION,      # Overlapping ml::* and dl::* expert slots, $pdict keys, or $pl/$ppl schedulers (E6004)
    ERR_PPL_UNFROZEN_ML_ESTIMATOR,     # Unfitted/mutable $std::ml estimator entered a $ppl stage without freeze (E6005)
    ERR_GRAD_OVERFLOW_NAN,             # Exploding/FP16-overflow NaN/Inf gradient quarantine fault (E6006)
    ERR_SYNTHETIC_GRAD_DIVERGENCE,     # Unlocked DNI synthetic gradient critic MSE divergence fault (E6007)
    # E6008..E6012: legacy PascalCase variants, numbered sequentially after ERR_SYNTHETIC_GRAD_DIVERGENCE (E6007)
    UninitializedLazyParameterError,
    StateDictKeyMismatchError,
    GradientTapeAlreadyConsumedError,
    NanOrInfGradientOverflowError,
    ShapeMismatchForwardError
}

$enum: BackpropMode {
    ReverseAutodiffVJP, ForwardAD_JVP, CheckpointedVJP, ReversibleO1,
    SyntheticGradientDNI, FeedbackAlignmentFA, DirectFeedbackAlignmentDFA,
    ForwardForwardFF, PredictiveCodingPC, EquilibriumPropEP
}

$cls: "NonParametricContainerError" {
    $field: str container_kind;
    $field: str symbol_name;
    $mtd: "code"($self_ref) -> DlError;
    $mtd: "message"($self_ref) -> str;
}

$cls: "PplStaticViolationError" {
    $field: str pipeline_name;
    $field: str non_static_symbol;
    $mtd: "code"($self_ref) -> DlError;
    $mtd: "message"($self_ref) -> str;
}

$cls: "GradientPathCutError" {
    $field: str stage_name;
    $field: str reason;
    $mtd: "code"($self_ref) -> DlError;
    $mtd: "message"($self_ref) -> str;
}

$cls: "PplMlDlCollisionError" {
    $field: str ml_symbol;
    $field: str dl_symbol;
    $mtd: "code"($self_ref) -> DlError;
    $mtd: "message"($self_ref) -> str;
}

$cls: "UnfrozenMlInPplError" {
    $field: str estimator_name;
    $field: str state_name;
    $mtd: "code"($self_ref) -> DlError;
    $mtd: "message"($self_ref) -> str;
}

$cls: "GradientOverflowNanError" {
    $field: str layer_name;
    $field: float64 grad_scale;
    $mtd: "code"($self_ref) -> DlError;
    $mtd: "message"($self_ref) -> str;
}

$cls: "SyntheticGradDivergenceError" {
    $field: str critic_stage_id;
    $field: float64 critic_mse;
    $mtd: "code"($self_ref) -> DlError;
    $mtd: "message"($self_ref) -> str;
}

# Weights Update & Backpropagation Engine Integration Surface (backed by weights-update-and-backpropagation-engine.md)
$cls: "GradientFlowAuditor" {
    $field: float64 vanish_floor;
    $field: float64 explode_ceiling;
    $mtd: "new"(float64 vanish_floor <- 1e-7, float64 explode_ceiling <- 1e3) -> GradientFlowAuditor;
    $mtd: "mean_gradient_snr"($self_ref, &$plist[$preg[float32]] grads) -> float64;
}

$cls: "ReversibleResidualBlock" {
    $mtd: "new"(Any f_branch, Any g_branch) -> ReversibleResidualBlock;
    $mtd: "forward"($mut self, &$preg[float32] x1, &$preg[float32] x2) -> ($preg[float32], $preg[float32]);
    $mtd: "reconstruct_and_vjp"($mut self, &$preg[float32] y1, &$preg[float32] y2, &$preg[float32] dy1, &$preg[float32] dy2) -> ($preg[float32], $preg[float32]);
}

$cls: "SyntheticGradientCritic" {
    $field: str stage_id;
    $field: u32 warmup_vjp_steps;
    $mtd: "new"(str stage_id, usize hidden_dim, Option[usize] num_classes <- None, u32 warmup_vjp_steps <- 200u, float64 max_mse_threshold <- 50.0) -> SyntheticGradientCritic;
    $mtd: "predict_grad"($self_ref, &$preg[float32] h_out) -> $preg[float32];
}

$cls: "FeedbackAlignmentBridge" {
    $field: $pbuf[float32] fixed_feedback_b;
    $mtd: "new"(usize in_err_dim, usize layer_dim, float64 std_scale <- 0.05) -> FeedbackAlignmentBridge;
    $mtd: "propagate_error"($self_ref, &$preg[float32] error_signal, &$preg[float32] act_deriv) -> $preg[float32];
}

$cls: "ForwardForwardTrainer" {
    $field: float64 threshold_theta;
    $mtd: "new"(&$arr[usize] layer_dims, float64 threshold_theta <- 2.0) -> ForwardForwardTrainer;
    $mtd: "train_batch"($mut self, &TorchTensor[float32] x_real, &TorchTensor[i64] y_real, usize num_classes <- 10u, float64 lr <- 0.03) -> float64;
    $mtd: "predict"($self_ref, &TorchTensor[float32] x, usize num_classes <- 10u) -> TorchTensor[i64];
}

# 1. $param (Learnable Weight Container — nn.Parameter / tf.Variable(trainable=true))
$cls: "ParamContainer"[T] {
    $field: $param[T] storage;
    $field: bool requires_grad;
    $field: Option[$preg[T]] grad;

    $mtd: "new"(TorchTensor[T] data, bool requires_grad <- true) -> ParamContainer[T];
    $mtd: "uninitialized"(Option[TensorDevice] device <- None, Option[TensorDType] dtype <- None) -> ParamContainer[T];
    $mtd: "materialize"($mut self, &$arr[usize] shape) -> void;
    $mtd: "zero_grad"($mut self, bool set_to_none <- true) -> void;
    $mtd: "detach"($self_ref) -> TorchTensor[T];
    $mtd: "freeze"($mut self) -> void;
    $mtd: "unfreeze"($mut self) -> void;
    $mtd: "register_hook"($mut self, Fn[$preg[T](&$preg[T])] hook) -> RemovableHandle;
    $mtd: "register_post_accumulate_grad_hook"($mut self, Fn[void(&$param[T])] hook) -> RemovableHandle;
}

# 2. $pbuf (Parametric State Buffer — nn.Buffer / register_buffer / tf.Variable(trainable=false))
$cls: "ParamBufferContainer"[T] {
    $field: $pbuf[T] storage;
    $field: bool persistent;

    $mtd: "new"(TorchTensor[T] data, bool persistent <- true) -> ParamBufferContainer[T];
    $mtd: "ema_update"($mut self, &$param[T] weight, float64 decay <- 0.999) -> void;
    $mtd: "copy_from"($mut self, &TorchTensor[T] src) -> void;
}

# 3. $preg (Parametric Hardware Register — GradientTape activations, save_for_backward, .grad, m_t/v_t, AMP master weights)
$cls: "ParamRegisterContainer"[T] {
    $field: $preg[T] register_slot;
    $field: bool is_master_fp32;

    $mtd: "alloc_grad_slot"(const &$param[T] target) -> ParamRegisterContainer[T];
    $mtd: "alloc_moment_pair"(const &$param[T] target) -> (ParamRegisterContainer[T] m1, ParamRegisterContainer[T] m2);
    $mtd: "zero_register"($mut self) -> void;
}

# 4 & 5. $plist & $pdict (Trackable Parameter/Module List & Dict — nn.ParameterList / nn.ParameterDict / ModuleList / ModuleDict)
$cls: "ParamListContainer"[T] {
    $field: $plist[T] items;
    $mtd: "new"(&$arr[T] values) -> ParamListContainer[T];
    $mtd: "append"($mut self, T item) -> &mut Self;
    $mtd: "extend"($mut self, &$arr[T] values) -> &mut Self;
    $mtd: "insert"($mut self, usize index, T item) -> void;
    $mtd: "len"($self_ref) -> usize;
}

$cls: "ParamDictContainer"[V] {
    $field: $pdict[str, V] entries;
    $mtd: "new"() -> ParamDictContainer[V];
    $mtd: "update"($mut self, &$pdict[str, V] other) -> void;
    $mtd: "keys"($self_ref) -> $arr[str];
    $mtd: "values"($self_ref) -> $arr[V];
    $mtd: "items"($self_ref) -> $arr[(str, V)];
    $mtd: "pop"($mut self, str key) -> Result[V, DlError];
}

# 6. $pshard (Distributed Sharded Parameter — DTensor / FSDP FlatParameter / TF MirroredVariable & ShardedVariable)
$enum: VariableSynchronization { AUTO, NONE, ON_WRITE, ON_READ }
$enum: VariableAggregation     { NONE, SUM, MEAN, ONLY_FIRST_REPLICA }

$cls: "ShardedParamContainer"[T] {
    $field: $pshard[T] shard;
    $field: VariableSynchronization synchronization;
    $field: VariableAggregation aggregation;

    $mtd: "redistribute"($self_ref, &$arr[str] placements) -> ShardedParamContainer[T];
    $mtd: "to_local"($self_ref) -> $param[T];
    $mtd: "full_tensor"($self_ref) -> TorchTensor[T];
}

# 7. $pslice (Sparse Indexed-Slice Parametric Container — tf.IndexedSlices / PyTorch sparse Embedding grad)
$cls: "SparseSliceContainer"[T] {
    $field: $pslice[T] slice;
    $mtd: "new"(&TorchTensor[T] values, &TorchTensor[i64] indices, &$arr[usize] dense_shape) -> SparseSliceContainer[T];
    $mtd: "coalesce"($self_ref) -> SparseSliceContainer[T];
    $mtd: "scatter_into_param"($self_ref, $mut $param[T] target_weight, float64 lr) -> void;
}

# 8. $parray (Differentiable Loop Sequence Container — tf.TensorArray / compiled scan step tape)
$cls: "DiffTensorArray"[T] {
    $field: $parray[T] trace;
    $mtd: "new"(TensorDType dtype, usize size <- 0u, bool dynamic_size <- false, bool clear_after_read <- true, Option[$arr[usize]] element_shape <- None) -> DiffTensorArray[T];
    $mtd: "write"($mut self, usize index, &$preg[T] value) -> &mut Self;
    $mtd: "read"($self_ref, usize index) -> $preg[T];
    $mtd: "stack"($self_ref) -> $preg[T];
    $mtd: "concat"($self_ref) -> $preg[T];
}

$cls: "ParametricGradGuard" {
    # Enforces compiler + runtime guarantee: ONLY the 9 $p* parametric containers may compute gradients for updation
    $mtd: "assert_parametric_target"(Any target) -> Result[void, NonParametricContainerError];
    $mtd: "verify_optimizer_group"(Any container) -> Result[void, NonParametricContainerError];
}

# 9. $ppl / $parampipeline (Differentiable Parametric Model Pipeline Container for LLMs, Transformers, MoE & 1F1B)
$cls: "PplStaticCoercionGuard" {
    $mtd: "freeze_non_parametric_captures"($mut $ppl[Any] pipeline) -> Result[void, PplStaticViolationError];
    $mtd: "verify_zero_gradient_cutoff"(const &$ppl[Any] pipeline) -> Result[void, GradientPathCutError];
}

$cls: "ParamPipelineContainer"[T] {
    $field: $ppl[T] pipeline_graph;
    $field: str schedule_kind; # "gpipe" | "1f1b" | "interleaved_1f1b" | "zero_bubble"
    $field: $static $dict[str, Any] static_config_metadata;
    $mtd: "compile_from_flowchart"(str name, Any flowchart_ir, str schedule_kind <- "1f1b") -> Result[ParamPipelineContainer[T], PplStaticViolationError];
    $mtd: "forward_backward_step"($mut self, &$preg[Any] inputs, &TorchTensor[Any] targets) -> Result[float64, DlError];
    $mtd: "parameters"($self_ref) -> $plist[$param[Any]];
    $mtd: "buffers"($self_ref) -> $plist[$pbuf[Any]];
}

# Hybrid ML ($std::ml) + DL ($std::dl) Disjoint Lane Types inside $ppl / $parampipeline
$enum: PplLaneKind { DlDifferentiable, MlStaticFrozen, HybridBridge }
$enum: HybridGradPolicy { StraightThrough, GumbelSoftmaxRouter, ParametricLift, FeatureConditionerStopGrad }

$cls: "MlStaticExpertAdapter" {
    $field: str lane_key; # Must start with "ml::"
    $field: $static Any frozen_estimator;
    $field: HybridGradPolicy grad_policy;
    $mtd: "new"(str lane_key, &$static Any frozen_estimator, HybridGradPolicy grad_policy <- HybridGradPolicy::StraightThrough) -> Result[MlStaticExpertAdapter, UnfrozenMlInPplError];
    $mtd: "eval_static_host"($self_ref, &$static Mat[float64] x_tab) -> $static Mat[float64];
}

$cls: "ExpertSlotRegistry" {
    $mtd: "reserve_ml_range"($mut self, usize start_idx, usize end_idx, &$arr[str] ml_keys) -> Result[void, PplMlDlCollisionError];
    $mtd: "reserve_dl_range"($mut self, usize start_idx, usize end_idx, &$arr[str] dl_keys) -> Result[void, PplMlDlCollisionError];
    $mtd: "verify_disjoint"($self_ref) -> Result[void, PplMlDlCollisionError];
}

$cls: "HybridPipelineRegistry" {
    $field: ExpertSlotRegistry slot_registry;
    $mtd: "register_dl_module"($mut self, str key, Module module) -> Result[void, PplMlDlCollisionError]; # Enforces "dl::*" prefix
    $mtd: "register_frozen_ml"($mut self, str key, MlStaticExpertAdapter ml_adapter) -> Result[void, DlError]; # Enforces "ml::*" prefix & frozen $static state
    $mtd: "assert_no_overlap_or_cutoff"($self_ref) -> Result[void, DlError];
}

# PyTorch torch.autograd Guards, Custom Functions & Functional AD ($std::dl::autograd)
$cls: "AutogradContext" {
    $field: $parray[Any] saved_tensors;
    $mtd: "save_for_backward"($mut self, &$arr[$preg[Any]] tensors) -> void;
    $mtd: "mark_non_differentiable"($mut self, &$arr[$preg[Any]] outputs) -> void;
    $mtd: "set_materialize_grads"($mut self, bool value) -> void;
}
$trait: AutogradFunction {
    $fn:"forward"($mut AutogradContext ctx, &$arr[$preg[Any]] inputs) -> $preg[Any];
    $fn:"backward"(&AutogradContext ctx, &$preg[Any] grad_output) -> $arr[Option[$preg[Any]]];
}
$cls: "NoGradGuard"        { $mtd: "enter"() -> NoGradGuard; $mtd: "$exit"($mut self) -> void; }
$cls: "EnableGradGuard"    { $mtd: "enter"() -> EnableGradGuard; $mtd: "$exit"($mut self) -> void; }
$cls: "InferenceModeGuard" { $mtd: "enter"(bool mode <- true) -> InferenceModeGuard; $mtd: "$exit"($mut self) -> void; }
$cls: "SetGradEnabled"     { $mtd: "enter"(bool mode) -> SetGradEnabled; $mtd: "$exit"($mut self) -> void; }
$cls: "DetectAnomalyGuard" { $mtd: "enter"(bool check_nan <- true) -> DetectAnomalyGuard; $mtd: "$exit"($mut self) -> void; }
$cls: "AutogradFunctional" {
    $mtd: "vjp"(Fn[$preg[float32](&$preg[float32])] func, &$preg[float32] inputs, Option[&$preg[float32]] v <- None, bool create_graph <- false) -> ($preg[float32] out, $preg[float32] vjp_out);
    $mtd: "jvp"(Fn[$preg[float32](&$preg[float32])] func, &$preg[float32] inputs, Option[&$preg[float32]] v <- None, bool create_graph <- false) -> ($preg[float32] out, $preg[float32] jvp_out);
    $mtd: "jacobian"(Fn[$preg[float32](&$preg[float32])] func, &$preg[float32] inputs, bool vectorize <- true) -> $preg[float32];
    $mtd: "hessian"(Fn[$preg[float32](&$preg[float32])] func, &$preg[float32] inputs, bool vectorize <- true) -> $preg[float32];
    $mtd: "hvp"(Fn[$preg[float32](&$preg[float32])] func, &$preg[float32] inputs, &$preg[float32] v) -> ($preg[float32] out, $preg[float32] hvp_out);
    $mtd: "vhp"(Fn[$preg[float32](&$preg[float32])] func, &$preg[float32] inputs, &$preg[float32] v) -> ($preg[float32] out, $preg[float32] vhp_out);
}
```

---

# 3. PYTORCH `nn.Module` & TENSORFLOW / KERAS `TfVariable` / `GradientTape` / `Model` CORE (`$std::dl::nn`, `tf`, `keras`)

```vetra
$cls: "RemovableHandle" { $mtd: "remove"($mut self) -> void; }

$trait: Module {
    $fn:"forward"($self_ref, const &$arr[TorchTensor[Any]] inputs) -> TorchTensor[Any];
    $fn:"parameters"($self_ref, bool recurse <- true) -> $arr[&$param[Any]];
    $fn:"named_parameters"($self_ref, str prefix <- "", bool recurse <- true) -> $arr[(str, &$param[Any])];
    $fn:"buffers"($self_ref, bool recurse <- true) -> $arr[&$pbuf[Any]];
    $fn:"named_buffers"($self_ref, str prefix <- "", bool recurse <- true) -> $arr[(str, &$pbuf[Any])];
    $fn:"named_registers"($self_ref) -> $arr[(str, &$preg[Any])];
    $fn:"children"($self_ref) -> $arr[&Module];
    $fn:"modules"($self_ref) -> $arr[&Module];
    $fn:"named_modules"($self_ref) -> $arr[(str, &Module)];
    $fn:"register_parameter"($mut self, str name, Option[$param[Any]] param) -> Result[void, NonParametricContainerError];
    $fn:"register_buffer"($mut self, str name, Option[$pbuf[Any]] tensor, bool persistent <- true) -> Result[void, NonParametricContainerError];
    $fn:"register_forward_pre_hook"($mut self, Fn[Option[Any](&Module, &$arr[TorchTensor[Any]])] hook, bool prepend <- false, bool with_kwargs <- false) -> RemovableHandle;
    $fn:"register_forward_hook"($mut self, Fn[Option[Any](&Module, &$arr[TorchTensor[Any]], &TorchTensor[Any])] hook, bool prepend <- false, bool with_kwargs <- false, bool always_call <- false) -> RemovableHandle;
    $fn:"register_full_backward_pre_hook"($mut self, Fn[Option[$arr[$preg[Any]]](&Module, &$arr[$preg[Any]])] hook, bool prepend <- false) -> RemovableHandle;
    $fn:"register_full_backward_hook"($mut self, Fn[Option[$arr[$preg[Any]]](&Module, &$arr[$preg[Any]], &$arr[$preg[Any]])] hook, bool prepend <- false) -> RemovableHandle;
    $fn:"register_state_dict_pre_hook"($mut self, Fn[void(&Module, str, bool)] hook) -> RemovableHandle;
    $fn:"register_state_dict_post_hook"($mut self, Fn[void(&Module, &$pdict[str, Any], str, &Any)] hook) -> RemovableHandle;
    $fn:"register_load_state_dict_pre_hook"($mut self, Fn[void(&Module, &$pdict[str, Any], str, bool, bool, &$arr[str], &$arr[str])] hook) -> RemovableHandle;
    $fn:"register_load_state_dict_post_hook"($mut self, Fn[void(&Module, &Any)] hook) -> RemovableHandle;
    $fn:"state_dict"($self_ref, bool keep_vars <- false) -> $pdict[str, Any];
    $fn:"load_state_dict"($mut self, &$pdict[str, Any] state_dict, bool strict <- true, bool assign <- false) -> ($arr[str] missing_keys, $arr[str] unexpected_keys);
    $fn:"train"($mut self, bool mode <- true) -> &mut Self;
    $fn:"eval"($mut self) -> &mut Self;
    $fn:"requires_grad_"($mut self, bool requires_grad <- true) -> &mut Self;
    $fn:"zero_grad"($mut self, bool set_to_none <- true) -> void;
    $fn:"to"($mut self, Option[TensorDevice] device <- None, Option[TensorDType] dtype <- None) -> &mut Self;
    $fn:"apply"($mut self, Fn[void(&mut Module)] fn_init) -> &mut Self;
    $fn:"share_memory"($mut self) -> &mut Self;
}

$cls: "Sequential" {
    $field: $plist[Module] layers;
    $mtd: "new"(&$arr[Module] modules) -> Sequential;
    $mtd: "append"($mut self, Module m) -> &mut Self;
    $mtd: "forward"($self_ref, &TorchTensor[Any] x) -> TorchTensor[Any];
}
$cls: "ModuleList"    { $field: $plist[Module] modules; $mtd: "new"(&$arr[Module] modules) -> ModuleList; $mtd: "append"($mut self, Module m) -> &mut Self; $mtd: "extend"($mut self, &$arr[Module] ms) -> &mut Self; }
$cls: "ModuleDict"    { $field: $pdict[str, Module] modules; $mtd: "new"() -> ModuleDict; $mtd: "update"($mut self, &$pdict[str, Module] ms) -> void; }
$cls: "ParameterList" { $field: $plist[$param[Any]] params; $mtd: "new"(&$arr[$param[Any]] ps) -> ParameterList; $mtd: "append"($mut self, $param[Any] p) -> &mut Self; }
$cls: "ParameterDict" { $field: $pdict[str, $param[Any]] params; $mtd: "new"() -> ParameterDict; $mtd: "update"($mut self, &$pdict[str, $param[Any]] ps) -> void; }
$trait: LazyModuleMixin { $fn:"initialize_parameters"($mut self, &TorchTensor[Any] input) -> void; $fn:"has_uninitialized_params"($self_ref) -> bool; }

# TensorFlow Core ($std::dl::tf) — TfVariable, GradientTape, TfFunction, TfModule
$cls: "TfVariable"[T] {
    $field: Option[$param[T]] trainable_slot;
    $field: Option[$pbuf[T]] non_trainable_slot;
    $field: bool trainable;
    $mtd: "new"(TorchTensor[T] initial_value, bool trainable <- true, Option[str] name <- None, VariableSynchronization synchronization <- VariableSynchronization::AUTO, VariableAggregation aggregation <- VariableAggregation::NONE) -> TfVariable[T];
    $mtd: "assign"($mut self, &TorchTensor[T] value) -> void;
    $mtd: "assign_add"($mut self, &TorchTensor[T] delta) -> void;
    $mtd: "assign_sub"($mut self, &TorchTensor[T] delta) -> void;
    $mtd: "read_value"($self_ref) -> TorchTensor[T];
}

$cls: "GradientTape" {
    $field: bool persistent;
    $field: bool watch_accessed_variables;
    $field: $plist[Any] watched_parametric_slots;

    $mtd: "new"(bool persistent <- false, bool watch_accessed_variables <- true) -> GradientTape;
    $mtd: "watch"($mut self, Any parametric_tensor) -> Result[void, NonParametricContainerError]; # ONLY $param/$pbuf/$preg/$plist/$pdict/$pshard/$pslice/$parray/$ppl allowed!
    $mtd: "stop_recording"($mut self) -> void;
    $mtd: "gradient"($mut self, &$preg[Any] target, &$arr[Any] sources, Option[&$preg[Any]] output_gradients <- None) -> Result[$arr[Option[$preg[Any]]], NonParametricContainerError];
    $mtd: "jacobian"($mut self, &$preg[Any] target, Any source, bool experimental_use_pfor <- true) -> $preg[Any];
    $mtd: "batch_jacobian"($mut self, &$preg[Any] target, Any source) -> $preg[Any];
}

$struct: InputSpec { $arr[Option[i64]] shape; Option[TensorDType] dtype <- None; Option[str] name <- None; }
$cls: "ConcreteFunction" { $mtd: "call"(&$arr[TorchTensor[Any]] args) -> $arr[TorchTensor[Any]]; $mtd: "structured_input_signature"() -> $arr[InputSpec]; }
$cls: "TfFunction" { $mtd: "trace"(Fn[Any(&$arr[TorchTensor[Any]])] func, &$arr[InputSpec] input_signature <- [], bool jit_compile <- false, bool reduce_retracing <- false) -> ConcreteFunction; }
$trait: TfModule { $fn:"trainable_variables"($self_ref) -> $arr[&$param[Any]]; $fn:"variables"($self_ref) -> $arr[Any]; $fn:"submodules"($self_ref) -> $arr[&TfModule]; }

# Keras Core ($std::dl::keras) — Input, KerasTensor, Layer, Model, Sequential
$struct: KerasTensor { $arr[Option[i64]] shape; TensorDType dtype; str name; }
$cls: "KerasInput" { $static $method: "input"(&$arr[Option[i64]] shape, Option[usize] batch_size <- None, TensorDType dtype <- TensorDType::Float32, bool ragged <- false, bool sparse <- false) -> KerasTensor; }

$trait: KerasLayer {
    $fn:"build"($mut self, &$arr[Option[i64]] input_shape) -> void;
    $fn:"call"($self_ref, &TorchTensor[Any] inputs, bool training <- false, Option[&TorchTensor[bool]] mask <- None) -> TorchTensor[Any];
    $fn:"compute_output_shape"($self_ref, &$arr[Option[i64]] input_shape) -> $arr[Option[i64]];
    $fn:"add_weight"($mut self, &$arr[usize] shape, str initializer <- "glorot_uniform", Option[str] regularizer <- None, Option[str] constraint <- None, bool trainable <- true) -> Any; # $param if trainable else $pbuf
    $fn:"add_loss"($mut self, &$preg[float32] loss_val) -> void;
    $fn:"add_metric"($mut self, &$preg[float32] value, str name) -> void;
    $fn:"trainable_weights"($self_ref) -> $arr[&$param[Any]];
    $fn:"non_trainable_weights"($self_ref) -> $arr[&$pbuf[Any]];
    $fn:"get_config"($self_ref) -> $dict;
}

$cls: "KerasModel" {
    $field: $plist[KerasLayer] layers;
    $mtd: "new"(&$arr[KerasTensor] inputs, &$arr[KerasTensor] outputs, Option[str] name <- None) -> KerasModel;
    $mtd: "compile"($mut self, Any optimizer, Any loss, Option[$arr[Any]] metrics <- None, bool run_eagerly <- false, bool jit_compile <- true) -> void;
    $mtd: "fit"($mut self, Any x, Option[Any] y <- None, usize batch_size <- 32u, u32 epochs <- 1u, Option[$arr[Any]] callbacks <- None, float64 validation_split <- 0.0, Option[Any] validation_data <- None) -> Any;
    $mtd: "evaluate"($self_ref, Any x, Option[Any] y <- None, usize batch_size <- 32u) -> $dict;
    $mtd: "predict"($self_ref, Any x, usize batch_size <- 32u) -> TorchTensor[Any];
    $mtd: "train_on_batch"($mut self, Any x, Any y) -> $dict;
    $mtd: "test_on_batch"($self_ref, Any x, Any y) -> $dict;
    $mtd: "predict_on_batch"($self_ref, Any x) -> TorchTensor[Any];
    $mtd: "save"($self_ref, str filepath) -> Result[void, DlError];
    $mtd: "save_weights"($self_ref, str filepath) -> Result[void, DlError];
    $mtd: "load_weights"($mut self, str filepath, bool skip_mismatch <- false) -> Result[void, DlError];
    $mtd: "summary"($self_ref) -> str;
    $mtd: "get_layer"($self_ref, Option[str] name <- None, Option[usize] index <- None) -> &KerasLayer;
    $mtd: "clone_model"(&KerasModel model) -> KerasModel;
}

$cls: "KerasSequential" {
    $mtd: "new"(&$arr[KerasLayer] layers, Option[str] name <- None) -> KerasSequential;
    $mtd: "add"($mut self, KerasLayer layer) -> void;
    $mtd: "pop"($mut self) -> KerasLayer;
    $mtd: "as_model"($self_ref) -> KerasModel;
}
```

---

# 4. FORMAL `$stmac: DlTrainingLifecycleStateMachine` & PARALLEL STEP PIPELINE (`$pl`)

```vetra
$struct: $state_dl_uncompiled        { u64 model_id; }
$struct: $state_dl_graph_tracing     { u32 traced_ops; bool jit_xla; }
$struct: $state_dl_forward_pass      { u64 global_step; bool training_mode; }
$struct: $state_dl_loss_eval         { float64 loss_value; }
$struct: $state_dl_backward_tape     { u32 active_preg_grads; }
$struct: $state_dl_grad_clip_unscale { float64 total_grad_norm; float64 grad_scale; }
$struct: $state_dl_optimizer_step    { u64 updated_param_count; float64 current_lr; }
$struct: $state_dl_validation_eval   { float64 val_metric; }
$struct: $state_dl_nan_overflow_fault{ DlError error_code; }

$stmac: ($name <- "DlTrainingLifecycleStateMachine"; $model <- "finite-state-machines") {
    $current_state: &$state_dl_uncompiled;
    $transition: ($from <- &$state_dl_uncompiled, $to <- &$state_dl_graph_tracing, $guard <- (compile_or_trace == true)) { $current_state <- &$state_dl_graph_tracing; }
    $transition: ($from <- &$state_dl_graph_tracing, $to <- &$state_dl_forward_pass, $guard <- (parametric_containers_verified == true)) { $current_state <- &$state_dl_forward_pass; }
    $transition: ($from <- &$state_dl_graph_tracing, $to <- &$state_dl_nan_overflow_fault, $guard <- (parametric_containers_verified == false)) { $current_state <- &$state_dl_nan_overflow_fault; }
    $transition: ($from <- &$state_dl_forward_pass, $to <- &$state_dl_loss_eval, $guard <- (forward_done == true)) { $current_state <- &$state_dl_loss_eval; }
    $transition: ($from <- &$state_dl_loss_eval, $to <- &$state_dl_backward_tape, $guard <- (loss_finite == true)) { $current_state <- &$state_dl_backward_tape; }
    $transition: ($from <- &$state_dl_loss_eval, $to <- &$state_dl_nan_overflow_fault, $guard <- (loss_finite == false)) { $current_state <- &$state_dl_nan_overflow_fault; }
    $transition: ($from <- &$state_dl_backward_tape, $to <- &$state_dl_grad_clip_unscale, $guard <- (backward_done == true)) { $current_state <- &$state_dl_grad_clip_unscale; }
    $transition: ($from <- &$state_dl_grad_clip_unscale, $to <- &$state_dl_optimizer_step, $guard <- (grads_finite == true)) { $current_state <- &$state_dl_optimizer_step; }
    $transition: ($from <- &$state_dl_grad_clip_unscale, $to <- &$state_dl_nan_overflow_fault, $guard <- (grads_finite == false)) { $current_state <- &$state_dl_nan_overflow_fault; }
    $transition: ($from <- &$state_dl_optimizer_step, $to <- &$state_dl_validation_eval, $guard <- (eval_epoch == true)) { $current_state <- &$state_dl_validation_eval; }
}

$cls: "HeteroComputeCoordinator" {
    # Simultaneously co-executes training & inference across CPU (AVX/AMX) + GPU (SMs/TensorCores) + MPU/NPU over barrier-free $vmem cross-fetch
    $field: bool enable_cpu_cores;
    $field: bool enable_gpu_cores;
    $field: bool enable_mpu_npu_tiles;
    $field: bool barrier_free_vmem_cross_fetch;
    $mtd: "new"(bool enable_cpu_cores <- true, bool enable_gpu_cores <- true, bool enable_mpu_npu_tiles <- true) -> HeteroComputeCoordinator;
    $mtd: "partition_model_across_all_silicon"($mut self, Module model, float64 cpu_ratio <- 0.25, float64 gpu_ratio <- 0.55, float64 mpu_ratio <- 0.20) -> void;
}

$@Hod: "vmem_tier"($tier1_vram)
$fn: "execute_dl_training_epoch"[M: Module](
    $mut M model, &$arr[$param[float32]] params, $mut $plist[$preg[float32]] grad_slots, float64 lr
) -> Result[float64, DlError] {
    $pl: (parallel, MIME) {
        $stage: "verify_parametric_only_containers" { # Rejects any non-$p* container via ParametricGradGuard
        }
        $stage: "forward_and_loss_eval" {             # Combined CPU + GPU + MPU forward using barrier-free $vmem cross-fetch across DDR5/HBM3
        }
        $stage: "backward_vjp_and_clip_preg" {        # Computes dL/d($param) strictly into $preg / $pslice slots across CPU + GPU + MPU
        }
        $stage: "optimizer_param_updation" {          # Applies @param.chg simultaneously across CPU AMX & GPU SMs with zero host-device copy barrier
        }
    }
    $ret Ok(0.0);
}
```

---

# 5. COMPLETE PACKAGE `$export` & END-TO-END WORKED EXAMPLE

```vetra
$export: {
    DlError, BackpropMode, NonParametricContainerError, PplStaticViolationError, GradientPathCutError,
    PplMlDlCollisionError, UnfrozenMlInPplError, GradientOverflowNanError, SyntheticGradDivergenceError,
    GradientFlowAuditor, ReversibleResidualBlock, SyntheticGradientCritic, FeedbackAlignmentBridge, ForwardForwardTrainer,
    HeteroComputeCoordinator,
    ParamContainer, ParamBufferContainer, ParamRegisterContainer,
    ParamListContainer, ParamDictContainer, VariableSynchronization, VariableAggregation,
    ShardedParamContainer, SparseSliceContainer, DiffTensorArray, ParametricGradGuard,
    PplStaticCoercionGuard, ParamPipelineContainer,
    PplLaneKind, HybridGradPolicy, MlStaticExpertAdapter, ExpertSlotRegistry, HybridPipelineRegistry,
    AutogradContext, AutogradFunction, NoGradGuard, EnableGradGuard, InferenceModeGuard,
    SetGradEnabled, DetectAnomalyGuard, AutogradFunctional,
    RemovableHandle, Module, Sequential, ModuleList, ModuleDict, ParameterList, ParameterDict, LazyModuleMixin,
    TfVariable, GradientTape, InputSpec, ConcreteFunction, TfFunction, TfModule,
    KerasTensor, KerasInput, KerasLayer, KerasModel, KerasSequential,
    $state_dl_uncompiled, $state_dl_graph_tracing, $state_dl_forward_pass, $state_dl_loss_eval,
    $state_dl_backward_tape, $state_dl_grad_clip_unscale, $state_dl_optimizer_step,
    $state_dl_validation_eval, $state_dl_nan_overflow_fault,
    DlTrainingLifecycleStateMachine, execute_dl_training_epoch
};
```

```vetra
at $env:$path::$default <- "std.dl" get .

# End-to-End Example: Explicit $param/$pbuf/$preg Model + AdamW + OneCycleLR
$var: Sequential net <- Sequential::new([
    Linear::new(784u, 256u, true),
    BatchNorm1d::new(256u),  # Weight/bias in $param; running_mean/var in $pbuf
    GELU::new("tanh"),
    Linear::new(256u, 10u, true)
]);
$var: CrossEntropyLoss criterion <- CrossEntropyLoss::new();
$var: AdamW opt <- AdamW::new(net.parameters(true), 1e-3, (0.9, 0.999), 1e-8, 0.01);

$var: $preg[float32] logits <- net.forward(x_batch);
$var: $preg[float32] loss   <- criterion.call(logits, y_batch);
opt.zero_grad(true);
loss.backward();            # Populates $preg .grad slots for net.$param leaves ONLY
opt.step();                 # Mutates $param weights in-place; $pbuf stats stay non-grad
```

---

# 6. REFERENCE ADDENDUM: API CONTRACTS, PARITY MAP, EDGE CASES & TEST GUIDANCE

## 6.1 Cross-Language Parity Map

| Capability | C / C++ (LibTorch / ONNX Runtime) | Python (PyTorch / TF / Keras) | Rust (`burn` / `candle`) | Java (DL4J / DJL) | Vetra `$std::dl` |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Trainable parameter | `torch::Tensor` (`requires_grad=true`) | `nn.Parameter`, `tf.Variable(trainable=True)` | `Param<Tensor>` | `INDArray` + `ParameterServer` | `$param[T]` (`ParamContainer[T]`) |
| Non-trainable state buffer | `register_buffer` | `nn.Module.register_buffer`, `tf.Variable(trainable=False)` | `Ignored<Tensor>` / `RunningState` | `Layer` state map | `$pbuf[T]` (`ParamBufferContainer[T]`) |
| Gradient / activation tape slot | `AutogradMeta` | `.grad`, `tf.GradientTape` | `Gradients` map | `Gradient` workspace | `$preg[T]` (`ParamRegisterContainer[T]`) |
| Parameter collections | `ModuleList` / `ModuleDict` | `nn.ParameterList` / `ParameterDict` | `Vec<Module>` | `ComputationGraph` | `$plist[T]`, `$pdict[str, V]` |
| Sharded / sparse / loop tape | `DTensor` / `DistributedDataParallel` | `DTensor`, `tf.IndexedSlices`, `tf.TensorArray` | `ShardedParam` | `ParallelWrapper` | `$pshard[T]`, `$pslice[T]`, `$parray[T]` |
| Differentiable pipeline | `torch::distributed::pipeline` | `GPipe` / `1F1B` / `keras.Model` | `Pipeline` | `MultiLayerNetwork` | `$ppl[T]` / `$parampipeline[T]` |
| Functional AD | `torch::autograd::grad` | `torch.func.vjp` / `jvp` / `jacrev` | `AutodiffBackend` | `SameDiff` | `AutogradFunctional::vjp`, `jvp`, `jacobian`, `hessian`, `hvp`, `vhp` |
| Grad context guards | `torch::NoGradGuard`, `InferenceMode` | `with torch.no_grad():`, `tf.stop_gradient` | `Autodiff::inner()` | `Nd4j.getExecutioner()` | `NoGradGuard`, `EnableGradGuard`, `InferenceModeGuard`, `SetGradEnabled`, `DetectAnomalyGuard` |

## 6.2 Parametric Container & Module Contract Matrix

| Component | Complexity | Memory Ownership (`$vmem`) | Thread-Safety | Primary Errors |
| :--- | :--- | :--- | :--- | :--- |
| `$param[T]` / `ParamContainer` | `O(1)` metadata; `O(N)` materialize/zero | Owns logical `$vmem` weight slab via `__vetragot__` | Concurrent reads safe; optimizer `step` requires exclusive `$mut self` | `NonParametricContainerError`, `UninitializedLazyParameterError` |
| `$pbuf[T]` / `ParamBufferContainer` | `O(N)` `ema_update` / `copy_from` | Owns non-grad `$vmem` buffer; excluded from VJP tape | Concurrent reads safe in `eval()`; `train()` mutates running stats | `NonParametricContainerError` |
| `$preg[T]` / `ParamRegisterContainer` | `O(1)` slot bind; `O(N)` zero | Ephemeral `$vmem` register/HBM3 slot; freed after `step()` | Thread/stream-local during backward; reduction across ranks | `GradientOverflowNanError` (`E6006`) |
| `$pshard[T]` / `ShardedParamContainer` | `O(N / world_size)` local; `O(N)` `full_tensor()` | Owns local shard; `full_tensor()` allocates temporary gather | Collective sync via `VariableSynchronization` | `StateDictKeyMismatchError` |
| `$pslice[T]` / `SparseSliceContainer` | `O(nnz log nnz)` `coalesce()`; `O(nnz)` scatter | Owns sparse `(values, indices)` | Immutable once built; `scatter_into_param` mutates target `$param` | `ShapeMismatchForwardError` |
| `$parray[T]` / `DiffTensorArray` | `O(1)` read/write; `O(T · N)` `stack()`/`concat()` | Owns step slots; `clear_after_read: true` frees on VJP consume | Single-stream sequential scan | `GradientPathCutError` |
| `$ppl[T]` / `ParamPipelineContainer` | `O(microbatches · stages)` | Owns stage activations + `$static` frozen non-`$p*` captures | Stage-parallel (`1f1b` / `zero_bubble`); disjoint `ml::`/`dl::` lanes | `PplStaticViolationError`, `PplMlDlCollisionError` (`E6004`), `UnfrozenMlInPplError` (`E6005`) |
| `GradientTape` | `O(ops)` record; `O(ops)` reverse | Holds `$plist` references to watched `$p*` slots | Single-tape thread; `persistent: true` allows multiple `gradient()` calls | `GradientTapeAlreadyConsumedError`, `NonParametricContainerError` |
| `Module::load_state_dict` | `O(params + buffers)` | Copies tensors or assigns `$vmem` handles (`assign: true`) | Exclusive `&mut self` required | `StateDictKeyMismatchError` |

## 6.3 Error Code & Diagnostic Matrix

| Code / Variant | Condition | Recovery / Prevention |
| :--- | :--- | :--- |
| `ERR_NON_PARAMETRIC_GRAD_CONTAINER` | Gradient or optimizer update targeted `$var`, `$buf`, `$reg`, `$arr`, or raw `TorchTensor`. | Wrap weights in `$param[T]` and state in `$pbuf[T]`; validate with `ParametricGradGuard`. |
| `ERR_PPL_NON_STATIC_CONTAINER` | Mutable non-parametric container captured inside `$ppl` / `$parampipeline`. | Mark non-trainable metadata `$static` or freeze with `PplStaticCoercionGuard::freeze_non_parametric_captures`. |
| `ERR_PPL_GRADIENT_PATH_CUT` | Severed VJP/tape path inside `$ppl` stage graph. | Avoid `detach()` or non-differentiable casts inside differentiable stages; audit with `verify_zero_gradient_cutoff`. |
| `ERR_PPL_ML_DL_LANE_COLLISION` (`E6004`) | Overlapping `ml::*` and `dl::*` keys or expert slot indices in `HybridPipelineRegistry`. | Reserve disjoint ranges via `ExpertSlotRegistry::reserve_ml_range` / `reserve_dl_range`. |
| `ERR_PPL_UNFROZEN_ML_ESTIMATOR` (`E6005`) | Unfitted or unfrozen `$std::ml` estimator entered a `$ppl` stage. | Fit and freeze into `$static` via `MlStaticExpertAdapter::new` before pipeline registration. |
| `ERR_GRAD_OVERFLOW_NAN` (`E6006`) | `NaN` or `Inf` detected in `$preg` gradient or loss during `DlTrainingLifecycleStateMachine`. | Enable `DetectAnomalyGuard`, use `GradScaler` dynamic backoff, or clip gradients. |
| `ERR_SYNTHETIC_GRAD_DIVERGENCE` (`E6007`) | Unlocked `SyntheticGradientCritic` MSE exceeded `max_mse_threshold`. | Increase `warmup_vjp_steps` or fall back to `BackpropMode::CheckpointedVJP`. |
| `E8309`–`E8314` | Host `$vmem` L1–L5 crash fallback (`E8309`), split-brain (`E8310`), shard failover (`E8311`), ECC `CE`/`DUE` (`E8312`), `PWR_FAIL` flush (`E8313`), `$boot_hot_ckpt_zone` (`E8314`). | Handled transparently by `$vetra_host_ctrl` + `__vetragot__` + `__stackpointer__`. |

## 6.4 Edge Cases & Behavioral Invariants

1. **Lazy parameter materialization**: `ParamContainer::uninitialized` leaves storage unallocated until `materialize(shape)` or `LazyModuleMixin::initialize_parameters(input)`. Calling `parameters()` or `state_dict()` before materialization raises `UninitializedLazyParameterError`.
2. **Non-persistent `GradientTape`**: calling `tape.gradient(...)` a second time when `persistent == false` raises `GradientTapeAlreadyConsumedError`; set `persistent: true` for higher-order or multi-target differentiation.
3. **`zero_grad(set_to_none: true)` vs `false`**: `set_to_none: true` releases `$preg` slots back to the `$vmem` slab immediately; `false` zeroes existing `$preg` memory in-place.
4. **Hook ordering**: `prepend: true` inserts the hook at the front of the hook list; backward hooks on a `Module` receive `$preg` gradients in reverse topological order and may return `Some(modified_grads)` to replace them.
5. **Hybrid ML+DL `ml::` / `dl::` isolation**: `HybridPipelineRegistry` enforces `ml::*` prefixes for frozen `$std::ml` adapters and `dl::*` prefixes for differentiable `Module` stages; any key collision fails at registration with `PplMlDlCollisionError`.
6. **Inference mode vs NoGrad**: `InferenceModeGuard` disables both autograd tape recording and version-counter tracking, yielding lower overhead than `NoGradGuard`, but tensors created under `InferenceModeGuard` cannot later participate in autograd even inside `EnableGradGuard`.

## 6.5 Worked Example — Custom `AutogradFunction` & `GradientTape` With Parametric Guard

```vetra
$import: { $std::dl; }

$cls: "ScaleAndShiftFn" implements AutogradFunction {
    $fn:"forward"($mut AutogradContext ctx, &$arr[$preg[Any]] inputs) -> $preg[Any] {
        $var: &$preg[Any] x <- inputs[0];
        $var: &$preg[Any] scale <- inputs[1];
        ctx.save_for_backward([x, scale]);
        $ret x * scale;
    }

    $fn:"backward"(&AutogradContext ctx, &$preg[Any] grad_output) -> $arr[Option[$preg[Any]]] {
        $var: &$preg[Any] x <- ctx.saved_tensors.read(0u);
        $var: &$preg[Any] scale <- ctx.saved_tensors.read(1u);
        $ret [Some(grad_output * scale), Some(grad_output * x)];
    }
}

$fn: verify_parametric_tape(&$param[float32] w, &TorchTensor[float32] x) -> Result[void, DlError] {
    $var: GradientTape tape <- GradientTape::new(persistent: false, watch_accessed_variables: true);
    tape.watch(w)?;

    # Non-parametric $var / TorchTensor must be rejected by ParametricGradGuard:
    $var: $arr[float32] raw <- [1.0f32, 2.0f32];
    $match: ParametricGradGuard::assert_parametric_target(raw) {
        Err(e) => assert_eq(e.code(), DlError::ERR_NON_PARAMETRIC_GRAD_CONTAINER),
        Ok(_)  => $fail("non-parametric container must not accept gradients"),
    }

    $var: $preg[float32] y <- x @ w;
    $var: $preg[float32] loss <- (y * y).sum();
    $var: $arr[Option[$preg[Any]]] grads <- tape.gradient(loss, [w])?;
    assert_true(grads[0].is_some());
    $ret Ok(());
}
```

## 6.6 Performance, Platform & Test Guidance

- **Heterogeneous Silicon Mesh (`HeteroComputeCoordinator`)**: `partition_model_across_all_silicon` splits layers across CPU AVX-512/AMX, GPU TensorCores/WMMA, and MPU/NPU tiles over barrier-free `$vmem` cross-fetch without explicit host-device copies.
- **Platform Notes**: On GPU-only targets (`feature: "gpu_accel"`), `$preg` slots default to `$tier1_vram` HBM3; on CPU-only or MPU-constrained hosts, `__stackpointer__` transparently spills cold `$preg` activations to `$tier2_dram` or `$tier3_cxl`.
- **Testing & Benchmarks**:
  - **Finite-difference gradcheck**: verify custom `AutogradFunction` implementations against central finite differences (`eps = 1e-4` for `f64`, `1e-2` for `f32`) via `AutogradFunctional::vjp` / `jvp`.
  - **Guardrail tests**: verify `ERR_NON_PARAMETRIC_GRAD_CONTAINER`, `ERR_PPL_NON_STATIC_CONTAINER`, `E6004`, `E6005`, and `E6006` trigger deterministically.
  - **Benchmarks**: measure forward+backward step latency, peak `$vmem` `$preg` allocation, and `GradientFlowAuditor::mean_gradient_snr` across `ReverseAutodiffVJP`, `CheckpointedVJP`, and `ReversibleO1`.
- **Cross-links**: [`std-dl-layers-functional-library.md`](std-dl-layers-functional-library.md), [`std-dl-optimizers-schedules-library.md`](std-dl-optimizers-schedules-library.md), [`std-dl-data-amp-distributions-library.md`](std-dl-data-amp-distributions-library.md), [`std-dl-distributed-compiler-deploy-library.md`](std-dl-distributed-compiler-deploy-library.md), [`std-dl-domains-vision-text-audio-library.md`](std-dl-domains-vision-text-audio-library.md).
