# STANDARD DEEP LEARNING, NEURAL NETWORKS & OPTIMIZERS PACKAGE ($std::dl / $std::tf / $std::keras / pkg: std-dl)

- **NOTE**: This specification defines the **`std-dl` (`$std::dl`, aliased as `$std::torch::dl`, `$std::tf`, and `$std::keras`) Standard Library Package**, registered natively inside Vetra's **`$default`** standard library prelude (`at $env:$path::$default <- "std.dl" get .`, `at $env:$path::$default <- "std.tf" get .`, or `at $env:$path::$default <- "std.keras" get .`).
- **NOTE**: Pure matrix, tensor, device, storage, sparse-matrix, and mathematical autograd primitives (`TorchTensor`, `UntypedStorage`, `TensorDevice`, `TensorDType`, `AcceleratorStream`, `TensorAutograd`, `TorchMatrixOps`, `TorchSparseTensorOps`, `TorchLinAlg`, `TorchTensorOps`, `NestedTensor`, `MaskedTensor`, `NamedTensor`, `TensorQuantOps`) are defined in [`$std::linalg`](../math/std-matrix-tensor-library.md) and reused directly without duplication. For Vetra-native model, tensor, pipeline, and checkpoint formats (`.vts`, `.vtm`, `.vtg`, `.vckpt`, `.vtd`, `.vpl`), see [`std-model-format-and-serialization-library.md`](std-model-format-and-serialization-library.md); for exhaustive low-bit quantization (`torchao`, `bitsandbytes`, `AWQ`, `GPTQ`, `EXL2`, `GGUF`, `PEFT`/QLoRA, `Optimum`/`Quanto`, `INC`, `ModelOpt`, `ORT`), see [`std-quantization-compression-library.md`](std-quantization-compression-library.md) (`$std::quant`).
- **NOTE**: Every learnable weight, state buffer, gradient register, module collection, sharded parameter, sparse slice, differentiable loop array, and differentiable model pipeline in `$std::dl` uses Vetra's **9-Container Parametric Family (`$param`, `$pbuf`, `$preg`, `$plist`, `$pdict`, `$pshard`, `$pslice`, `$parray`, `$ppl` / `$parampipeline`)**. Computing gradients for backpropagation or applying optimizer updates to non-parametric containers (`$var`, `$buf`, `$reg`, `$arr`, `$list`, `$dict`, `$set`, raw tensors) raises **`ERR_NON_PARAMETRIC_GRAD_CONTAINER` (`NonParametricContainerError`)**, and inside **`$ppl` / `$parampipeline`** all non-parametric containers are forced **`$static`** (`ERR_PPL_NON_STATIC_CONTAINER` / `PplStaticViolationError`) so zero gradients cut off.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax (`__xxx`) is strictly forbidden and converted to the `$xxx` form. On every host/VPS, all concurrent `.vtra` training and inference jobs attach cleanly to the **single `$vetra_host_ctrl` backend controller and unified `$vmem` array** (`task_namespace_id` + `PKEY` isolated, `E8310` split-brain blocked)—eliminating cross-script collisions while enabling cross-job `Origin ± Delta` weight sharing. Every `$param`, `$preg`, `$pbuf`, and `$pshard` pointer across CPU, GPU, and MPU/NPU operates **strictly over Vetra's logical `$vmem` array** (never direct/indirect raw physical RAM/VRAM/Storage addresses), resolved lock-free (`< 1 ns`, `$hw_fastpath_no_syscall: true`) through Ring-0-sealed, asynchronously EBR-rotated [`__vetragot__`](../../conventions/dunder-variables-and-special-identifiers.md) (`$zero_stw_ebr: true`, `memory-safety.md`). Under exponential request/training surges, `__vetragot__`, `$tc`, and `__stackpointer__` spawn `2^k` asynchronous shard clones and gracefully despawn them back to solo when traffic subsides (`E8311` failover protected), paired with `bg_bw_cap_pct <= 15%` anti-thrash stability, **hardware bit-flip/ECC `CE`/`DUE` parity failover (`E8312`)**, **`PWR_FAIL` `IST1`/`IST2` emergency flush (`E8313`)**, **single-slot lossless hypercompressed backend-AEAD checkpoints in `$boot_hot_ckpt_zone` (deleted immediately on clean exit; `30m..7d` TTL on fault before auto-reap, `E8314`)**, and **L1–L5 catastrophic crash fallback (`E8309`)** so training and inference resume seamlessly on rebooted or heterogeneous hardware.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.


## TABLE OF CONTENTS

0. Foundations: execution classes of the autograd and training APIs
1. Package manifest, member collection, `$default` registration
2. The 9 parametric containers, gradient exclusivity, autograd guards (2.1 engine API, 2.2 functional transforms)
3. `nn.Module`, TensorFlow/Keras core (3.1 module extras, parametrizations, Keras training hooks; 3.2 the `$fw` special method; 3.3 the `$eval` mode switch)
4. `$stmac: DlTrainingLifecycleStateMachine` and the `$pl` step pipeline
5. `$export` and end-to-end example
6. Reference addendum: parity map, contract matrix, errors, edge cases, worked examples, migration table, tests

---

# 0. FOUNDATIONS

## 0.1 Execution classes

| API | Class | Why |
| :--- | :--- | :--- |
| Tensor/container ops on resident `$vmem` data (`$fw`, `x @ w`, `$preg` arithmetic) | `COMPUTE` on the caller routine; accelerator launches are enqueued (`ASYNC` stream semantics: the op returns a lazy `$preg` whose readiness is tracked, never a host wait) | kernels are enqueued on the `$tc` accelerator lane; data dependencies are tracked by the engine |
| `backward`, `GradientTape::gradient`, `AutogradFunctional::*`, `vjp`/`jvp`/`jacobian`/`hessian` | `ASYNC` (`*_async -> $handle[...]`; the plain form is `.$await`) when the graph has `> 2^12` nodes or touches `$tier1_vram`; `COMPUTE` otherwise | reverse sweep is chunked into `$tc` tasks per topological level |
| `Optimizer::step`, `zero_grad` | `COMPUTE` + fused multi-tensor `@param.chg` kernel launch (`ASYNC` stream) | exclusive `$mut` access to `$param` slabs |
| `Module::to(device)`, `share_memory`, tier migration of `$param` | `ASYNC` | `$vmem` tier migration is a DMA, never a blocking copy |
| `Module::state_dict`, `load_state_dict` | `COMPUTE` for metadata; tensor copies `ASYNC` | zero-copy handle assignment when `assign <- true` |
| `KerasModel::fit`, `evaluate`, `predict` | `ASYNC` (`$handle[...]`, steps yield between batches) | data loader + step pipeline |
| `save`, `save_weights`, `load_weights` | `ASYNC` | file I/O via [`std-model-format-and-serialization-library.md`](std-model-format-and-serialization-library.md) |
| `NoGradGuard::enter`, `$exit` and the other guards | `COMPUTE` (thread/routine-local flag flip) | no gate |
| Hot-checkpoint of optimizer/module state at step boundary | `SYNC-GATE` (strict durability fence, single-slot commit) | `$boot_hot_ckpt_zone`, `E8314` |
| Tape slot / `$preg` slab commit into the `__vetragot__` table | `SYNC-GATE` (TLB/page-table commit) | Ring-0 sealed; sub-ns lock-free |

Cancellation: dropping the `$handle` of an async step rolls the parameters back to the last committed optimizer state (`ERR_DL_STEP_CANCELLED`); partial gradient accumulation is discarded, never applied.

---

# 1. PACKAGE MANIFEST (`$pkg`), MEMBER COLLECTION & `$default` REGISTRATION

```text
+----------------------------------------------------------------------------------------------------------+
|  std-dl Package Architecture ($default Scope -> Parametric Family, $std::linalg, AMX/WMMA, NCCL, $pl)    |
|                                                                                                          |
|  [std-dl-library.md]                            Umbrella $pkg: "std-dl", 9 Parametric Containers, FSM    |
|   ├── std-dl-layers-functional-library.md       ::nn, ::functional, ::init, ::utils, ::keras::layers     |
|   ├── std-dl-optimizers-schedules-library.md    ::optim, ::lr_scheduler, ::swa, ::callbacks, ::metrics   |
|   ├── std-dl-data-amp-distributions-library.md  ::data, ::tf_data, ::amp, ::checkpoint, ::distributions  |
|   ├── std-dl-distributed-compiler-deploy-library::distributed ($pshard), ::compile/fx/export, ::ao/tflite|
|   ├── std-dl-domains-vision-text-audio-library  ::vision, ::audio, ::text, ::applications, ::trainer     |
|   ├── std-langchain-and-langgraph-library.md    $std::langchain, $std::langgraph (Agentic RAG & Pregel)  |
|   ├── std-agent-orchestrators-rewoo-codeact-library.md $std::agent_orch / ::rewoo / ::codeact / ::hybrid|
|   ├── std-dl-training-library.md                $std::dl::training, $std::mactf, $std::vpu_train        |
|   ├── std-dl-pipeline-utils-library.md          $std::dl::pipeline_utils ($pl / $ppl / Sentinel VPU)   |
|   ├── std-dl-airllm-library.md                  $std::dl::airllm (6-tier $vmem layer-streamed inference)|
|   └── std-dl-vllm-library.md                    $std::dl::vllm / ::mactf (PagedKV / Continuous Batching) |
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
| **7** | [`std-langchain-and-langgraph-library.md`](std-langchain-and-langgraph-library.md) | `$std::langchain`, `$std::langgraph` (`langchain`, `langgraph`, `langgraph_supervisor`, `langgraph_swarm`) | LCEL `Runnable` pipe fusion, Messages/Prompts/Structured Outputs, Tools/HITL, Hybrid RAG (`HNSW`+`BM25`+`RRF`), Pregel `StateGraph`, Channels/Reducers, `Send`, `Command`, `interrupt()`, Time-Travel Checkpointers, `BaseStore`, `ToolNode`, ReAct, Supervisor & Swarm |
| **8** | [`std-agent-orchestrators-rewoo-codeact-library.md`](std-agent-orchestrators-rewoo-codeact-library.md) | `$std::agent_orch`, `$std::rewoo`, `$std::codeact`, `$std::smolagents` | Plan-and-Execute / `ReWOO` & `LLMCompiler` topological DAG waves (`#E1..#Ek`), `CodeAct` AST/WASM/`E2B`-MicroVM sandbox execution, Native Interleaved `<think>` tool runners, Event-Driven Actor handoffs, and 3-Layer Hybrid `LangGraph + ReWOO + CodeAct` Skeleton+Brain agents |
| **9** | [`std-dl-training-library.md`](std-dl-training-library.md) | `$std::dl::training`, `$std::mactf`, `$std::vpu_train` | Exhaustive training algorithms/losses/constraints/optimizers/VPU opcodes (Sentinel) + multi-agent coopetition training (`MACTF`) |
| **10** | [`std-dl-pipeline-utils-library.md`](std-dl-pipeline-utils-library.md) | `$std::dl::pipeline_utils` | Native `$pl`/`$ppl`/`$sig`/`$cl`/`$log` extrapolation + Sentinel backend pipeline utility library |
| **11** | [`std-dl-airllm-library.md`](std-dl-airllm-library.md) | `$std::dl::airllm` | Ultra-low-VRAM 6-tier `$vmem` layer-streamed inference, sparse MoE selective DMA, tiered KV state & QLoRA/FF fine-tuning |
| **12** | [`std-dl-vllm-library.md`](std-dl-vllm-library.md) | `$std::dl::vllm`, `$std::dl::vllm::mactf` | vLLM PagedAttention KV, continuous batching, speculative decoding, multi-LoRA Punica/S-LoRA, VPU inference ISA & MACTF rollouts |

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
            "std-dl-domains-vision-text-audio-library.md",
            "std-langchain-and-langgraph-library.md",
            "std-agent-orchestrators-rewoo-codeact-library.md",
            "std-dl-training-library.md",
            "std-dl-pipeline-utils-library.md",
            "std-dl-airllm-library.md",
            "std-dl-vllm-library.md"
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
        "std-flowchart":       "$default",  # $stmac training FSM & $pl stage execution
        "std-cache":           "$default"   # CacheBackedEmbeddings & ModelStateCache prefix reuse
    },

    $features: {
        "default":   ["containers", "nn", "keras", "optim", "data", "amp", "distributions", "distributed", "compile", "deploy", "domains", "agentic_chains_graphs", "agent_orchestrators", "hetero_mesh_coexec"],
        "gpu_accel": ["$tier1_vram", "flash_sdpa", "nccl_fsdp", "xla_inductor_cudagraphs", "barrier_free_vmem_cross_fetch"]
    }
}

at $env:$path::$default <- "std.dl" get .
at $env:$path::$default <- "std.tf" get { "TfVariable", "GradientTape", "TfFunction", "TfDataset", "SavedModelExporter" }
at $env:$path::$default <- "std.keras" get { "KerasLayer", "KerasModel", "KerasSequential", "KerasInput", "KerasAdamW" }
at $env:$path::$default <- "std.langchain" get .
at $env:$path::$default <- "std.langgraph" get .
at $env:$path::$default <- "std.agent_orch" get .
at $env:$path::$default <- "std.rewoo" get .
at $env:$path::$default <- "std.codeact" get .
```

---

# 2. THE 9 PARAMETRIC CONTAINERS & STRICT GRADIENT EXCLUSIVITY (`$std::dl::containers`)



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
    ShapeMismatchForwardError,
    # New members (ERR_DL_*), numbered sequentially after the twelve legacy variants (E6013..)
    ERR_DL_BACKWARD_TWICE,             # E6013 backward()/gradient() on a graph already freed (retain_graph == false)
    ERR_DL_GRAD_SHAPE_MISMATCH,        # E6014 grad_output shape != output shape, or implicit grad of a non-scalar
    ERR_DL_INPLACE_VERSION_CONFLICT,   # E6015 saved tensor modified in place after save_for_backward (version counter mismatch)
    ERR_DL_GRADCHECK_FAILED,           # E6016 gradcheck/gradgradcheck numeric vs analytic mismatch beyond tolerance
    ERR_DL_UNCONNECTED_GRADIENT,       # E6017 source not reachable from target with UnconnectedGradients::Raise
    ERR_DL_VMAP_UNSUPPORTED_OP,        # E6018 op has no batching rule inside vmap
    ERR_DL_FUNCTIONAL_CALL_KEYS,       # E6019 functional_call parameter dict does not match module names/shapes
    ERR_DL_CUSTOM_RULE_MISSING,        # E6020 custom_vjp/custom_jvp function called under a transform lacking its rule
    ERR_DL_MODULE_NOT_BUILT,           # E6021 calling a KerasLayer (`$fw`) before build / input_shape unknown
    ERR_DL_PARAMETRIZATION_INVALID,    # E6022 parametrize right_inverse/`$fw` shape or dtype mismatch
    ERR_DL_MODEL_STATE_MISMATCH,       # E6023 save/load_weights topology or shape mismatch with skip_mismatch == false
    ERR_DL_HOOK_ERROR,                 # E6024 hook returned an error or modified a non-modifiable value
    ERR_DL_DEVICE_MISMATCH,            # E6025 operands on different devices without an explicit transfer
    ERR_DL_DTYPE_MISMATCH,             # E6026 operands/params of incompatible dtypes under no autocast
    ERR_DL_STEP_CANCELLED,             # E6027 train/eval step $handle dropped; step rolled back to the last committed state
    ERR_DL_TAPE_MEMORY_BUDGET,         # E6028 tape/$preg working set exceeds the $vmem grant (suggest CheckpointedVJP)
    ERR_DL_FW_MISSING                  # E6029 object call on an instance whose class (and parents) defines no `$fw`
}

# Execution classes (full table in Section 0.1). ERR_DL_* codes (E6013..E6029) are numbered E6013 + declaration order (absolute discriminants);
# legacy PascalCase variants keep E6008..E6012.

$enum: BackpropMode {
    ReverseAutodiffVJP, ForwardAD_JVP, CheckpointedVJP, ReversibleO1,
    SyntheticGradientDNI, FeedbackAlignmentFA, DirectFeedbackAlignmentDFA,
    ForwardForwardFF, PredictiveCodingPC, EquilibriumPropEP
}

$cls: "NonParametricContainerError" {
    $field: str container_kind;
    $field: str symbol_name;
    $mtd: "code"() -> DlError;
    $mtd: "message"() -> str;
}

$cls: "PplStaticViolationError" {
    $field: str pipeline_name;
    $field: str non_static_symbol;
    $mtd: "code"() -> DlError;
    $mtd: "message"() -> str;
}

$cls: "GradientPathCutError" {
    $field: str stage_name;
    $field: str reason;
    $mtd: "code"() -> DlError;
    $mtd: "message"() -> str;
}

$cls: "PplMlDlCollisionError" {
    $field: str ml_symbol;
    $field: str dl_symbol;
    $mtd: "code"() -> DlError;
    $mtd: "message"() -> str;
}

$cls: "UnfrozenMlInPplError" {
    $field: str estimator_name;
    $field: str state_name;
    $mtd: "code"() -> DlError;
    $mtd: "message"() -> str;
}

$cls: "GradientOverflowNanError" {
    $field: str layer_name;
    $field: float64 grad_scale;
    $mtd: "code"() -> DlError;
    $mtd: "message"() -> str;
}

$cls: "SyntheticGradDivergenceError" {
    $field: str critic_stage_id;
    $field: float64 critic_mse;
    $mtd: "code"() -> DlError;
    $mtd: "message"() -> str;
}

# Weights Update & Backpropagation Engine Integration Surface (backed by weights-update-and-backpropagation-engine.md)
$cls: "GradientFlowAuditor" {
    $field: float64 vanish_floor;
    $field: float64 explode_ceiling;
    $mtd: "new"(float64 vanish_floor <- 1e-7, float64 explode_ceiling <- 1e3) -> GradientFlowAuditor;
    $mtd: "mean_gradient_snr"(&$plist[$preg[float32]] grads) -> float64;
}

$cls: "ReversibleResidualBlock" {
    $mtd: "new"(Any f_branch, Any g_branch) -> ReversibleResidualBlock;
    $mtd: $fw(&$preg[float32] x1, &$preg[float32] x2) -> ($preg[float32], $preg[float32]);
    $mtd: "reconstruct_and_vjp"(&$preg[float32] y1, &$preg[float32] y2, &$preg[float32] dy1, &$preg[float32] dy2) -> ($preg[float32], $preg[float32]);
}

$cls: "SyntheticGradientCritic" {
    $field: str stage_id;
    $field: u32 warmup_vjp_steps;
    $mtd: "new"(str stage_id, usize hidden_dim, Option[usize] num_classes <- None, u32 warmup_vjp_steps <- 200u, float64 max_mse_threshold <- 50.0) -> SyntheticGradientCritic;
    $mtd: "predict_grad"(&$preg[float32] h_out) -> $preg[float32];
}

$cls: "FeedbackAlignmentBridge" {
    $field: $pbuf[float32] fixed_feedback_b;
    $mtd: "new"(usize in_err_dim, usize layer_dim, float64 std_scale <- 0.05) -> FeedbackAlignmentBridge;
    $mtd: "propagate_error"(&$preg[float32] error_signal, &$preg[float32] act_deriv) -> $preg[float32];
}

$cls: "ForwardForwardTrainer" {
    $field: float64 threshold_theta;
    $mtd: "new"(&$arr[usize] layer_dims, float64 threshold_theta <- 2.0) -> ForwardForwardTrainer;
    $mtd: "train_batch"(&TorchTensor[float32] x_real, &TorchTensor[i64] y_real, usize num_classes <- 10u, float64 lr <- 0.03) -> float64;
    $mtd: "predict"(&TorchTensor[float32] x, usize num_classes <- 10u) -> TorchTensor[i64];
}

# 1. $param (Learnable Weight Container — nn.Parameter / tf.Variable(trainable=true))
$cls: "ParamContainer"[T] {
    $field: $param[T] storage;
    $field: bool requires_grad;
    $field: Option[$preg[T]] grad;

    $mtd: "new"(TorchTensor[T] data, bool requires_grad <- true) -> ParamContainer[T];
    $mtd: "uninitialized"(Option[TensorDevice] device <- None, Option[TensorDType] dtype <- None) -> ParamContainer[T];
    $mtd: "materialize"(&$arr[usize] shape) -> void;
    $mtd: "zero_grad"(bool set_to_none <- true) -> void;
    $mtd: "detach"() -> TorchTensor[T];
    $mtd: "freeze"() -> void;
    $mtd: "unfreeze"() -> void;
    $mtd: "register_hook"(Fn[$preg[T](&$preg[T])] hook) -> RemovableHandle;
    $mtd: "register_post_accumulate_grad_hook"(Fn[void(&$param[T])] hook) -> RemovableHandle;
}

# 2. $pbuf (Parametric State Buffer — nn.Buffer / register_buffer / tf.Variable(trainable=false))
$cls: "ParamBufferContainer"[T] {
    $field: $pbuf[T] storage;
    $field: bool persistent;

    $mtd: "new"(TorchTensor[T] data, bool persistent <- true) -> ParamBufferContainer[T];
    $mtd: "ema_update"(&$param[T] weight, float64 decay <- 0.999) -> void;
    $mtd: "copy_from"(&TorchTensor[T] src) -> void;
}

# 3. $preg (Parametric Hardware Register — GradientTape activations, save_for_backward, .grad, m_t/v_t, AMP master weights)
$cls: "ParamRegisterContainer"[T] {
    $field: $preg[T] register_slot;
    $field: bool is_master_fp32;

    $mtd: "alloc_grad_slot"(const &$param[T] target) -> ParamRegisterContainer[T];
    $mtd: "alloc_moment_pair"(const &$param[T] target) -> (ParamRegisterContainer[T] m1, ParamRegisterContainer[T] m2);
    $mtd: "zero_register"() -> void;
}

# 4 & 5. $plist & $pdict (Trackable Parameter/Module List & Dict — nn.ParameterList / nn.ParameterDict / ModuleList / ModuleDict)
$cls: "ParamListContainer"[T] {
    $field: $plist[T] items;
    $mtd: "new"(&$arr[T] values) -> ParamListContainer[T];
    $mtd: "append"(T item) -> &$cslf;
    $mtd: "extend"(&$arr[T] values) -> &$cslf;
    $mtd: "insert"(usize index, T item) -> void;
    $mtd: "len"() -> usize;
}

$cls: "ParamDictContainer"[V] {
    $field: $pdict[str, V] entries;
    $mtd: "new"() -> ParamDictContainer[V];
    $mtd: "update"(&$pdict[str, V] other) -> void;
    $mtd: "keys"() -> $arr[str];
    $mtd: "values"() -> $arr[V];
    $mtd: "items"() -> $arr[(str, V)];
    $mtd: "pop"(str key) -> Result[V, DlError];
}

# 6. $pshard (Distributed Sharded Parameter — DTensor / FSDP FlatParameter / TF MirroredVariable & ShardedVariable)
$enum: VariableSynchronization { AUTO, NONE, ON_WRITE, ON_READ }
$enum: VariableAggregation     { NONE, SUM, MEAN, ONLY_FIRST_REPLICA }

$cls: "ShardedParamContainer"[T] {
    $field: $pshard[T] shard;
    $field: VariableSynchronization synchronization;
    $field: VariableAggregation aggregation;

    $mtd: "redistribute"(&$arr[str] placements) -> ShardedParamContainer[T];
    $mtd: "to_local"() -> $param[T];
    $mtd: "full_tensor"() -> TorchTensor[T];
}

# 7. $pslice (Sparse Indexed-Slice Parametric Container — tf.IndexedSlices / PyTorch sparse Embedding grad)
$cls: "SparseSliceContainer"[T] {
    $field: $pslice[T] slice;
    $mtd: "new"(&TorchTensor[T] values, &TorchTensor[i64] indices, &$arr[usize] dense_shape) -> SparseSliceContainer[T];
    $mtd: "coalesce"() -> SparseSliceContainer[T];
    $mtd: "scatter_into_param"($mut $param[T] target_weight, float64 lr) -> void;
}

# 8. $parray (Differentiable Loop Sequence Container — tf.TensorArray / compiled scan step tape)
$cls: "DiffTensorArray"[T] {
    $field: $parray[T] trace;
    $mtd: "new"(TensorDType dtype, usize size <- 0u, bool dynamic_size <- false, bool clear_after_read <- true, Option[$arr[usize]] element_shape <- None) -> DiffTensorArray[T];
    $mtd: "write"(usize index, &$preg[T] value) -> &$cslf;
    $mtd: "read"(usize index) -> $preg[T];
    $mtd: "stack"() -> $preg[T];
    $mtd: "concat"() -> $preg[T];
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
    $mtd: "forward_backward_step"(&$preg[Any] inputs, &TorchTensor[Any] targets) -> Result[float64, DlError];
    $mtd: "parameters"() -> $plist[$param[Any]];
    $mtd: "buffers"() -> $plist[$pbuf[Any]];
}

# Hybrid ML ($std::ml) + DL ($std::dl) Disjoint Lane Types inside $ppl / $parampipeline
$enum: PplLaneKind { DlDifferentiable, MlStaticFrozen, HybridBridge }
$enum: HybridGradPolicy { StraightThrough, GumbelSoftmaxRouter, ParametricLift, FeatureConditionerStopGrad }

$cls: "MlStaticExpertAdapter" {
    $field: str lane_key; # Must start with "ml::"
    $field: $static Any frozen_estimator;
    $field: HybridGradPolicy grad_policy;
    $mtd: "new"(str lane_key, &$static Any frozen_estimator, HybridGradPolicy grad_policy <- HybridGradPolicy::StraightThrough) -> Result[MlStaticExpertAdapter, UnfrozenMlInPplError];
    $mtd: "eval_static_host"(&$static Mat[float64] x_tab) -> $static Mat[float64];
}

$cls: "ExpertSlotRegistry" {
    $mtd: "reserve_ml_range"(usize start_idx, usize end_idx, &$arr[str] ml_keys) -> Result[void, PplMlDlCollisionError];
    $mtd: "reserve_dl_range"(usize start_idx, usize end_idx, &$arr[str] dl_keys) -> Result[void, PplMlDlCollisionError];
    $mtd: "verify_disjoint"() -> Result[void, PplMlDlCollisionError];
}

$cls: "HybridPipelineRegistry" {
    $field: ExpertSlotRegistry slot_registry;
    $mtd: "register_dl_module"(str key, Module module) -> Result[void, PplMlDlCollisionError]; # Enforces "dl::*" prefix
    $mtd: "register_frozen_ml"(str key, MlStaticExpertAdapter ml_adapter) -> Result[void, DlError]; # Enforces "ml::*" prefix & frozen $static state
    $mtd: "assert_no_overlap_or_cutoff"() -> Result[void, DlError];
}

# PyTorch torch.autograd Guards, Custom Functions & Functional AD ($std::dl::autograd)
$cls: "AutogradContext" {
    $field: $parray[Any] saved_tensors;
    $mtd: "save_for_backward"(&$arr[$preg[Any]] tensors) -> void;
    $mtd: "mark_non_differentiable"(&$arr[$preg[Any]] outputs) -> void;
    $mtd: "set_materialize_grads"(bool value) -> void;
}
$trait: AutogradFunction {
    $mtd: $fw($mut AutogradContext ctx, &$arr[$preg[Any]] inputs) -> $preg[Any];
    $fn:"backward"(&AutogradContext ctx, &$preg[Any] grad_output) -> $arr[Option[$preg[Any]]];
}
$cls: "NoGradGuard"        { $mtd: "enter"() -> NoGradGuard; $mtd: "$exit"() -> void; }
$cls: "EnableGradGuard"    { $mtd: "enter"() -> EnableGradGuard; $mtd: "$exit"() -> void; }
$cls: "InferenceModeGuard" { $mtd: "enter"(bool mode <- true) -> InferenceModeGuard; $mtd: "$exit"() -> void; }
$cls: "SetGradEnabled"     { $mtd: "enter"(bool mode) -> SetGradEnabled; $mtd: "$exit"() -> void; }
$cls: "DetectAnomalyGuard" { $mtd: "enter"(bool check_nan <- true) -> DetectAnomalyGuard; $mtd: "$exit"() -> void; }
$cls: "AutogradFunctional" {
    $mtd: "vjp"(Fn[$preg[float32](&$preg[float32])] func, &$preg[float32] inputs, Option[&$preg[float32]] v <- None, bool create_graph <- false) -> ($preg[float32] out, $preg[float32] vjp_out);
    $mtd: "jvp"(Fn[$preg[float32](&$preg[float32])] func, &$preg[float32] inputs, Option[&$preg[float32]] v <- None, bool create_graph <- false) -> ($preg[float32] out, $preg[float32] jvp_out);
    $mtd: "jacobian"(Fn[$preg[float32](&$preg[float32])] func, &$preg[float32] inputs, bool vectorize <- true) -> $preg[float32];
    $mtd: "hessian"(Fn[$preg[float32](&$preg[float32])] func, &$preg[float32] inputs, bool vectorize <- true) -> $preg[float32];
    $mtd: "hvp"(Fn[$preg[float32](&$preg[float32])] func, &$preg[float32] inputs, &$preg[float32] v) -> ($preg[float32] out, $preg[float32] hvp_out);
    $mtd: "vhp"(Fn[$preg[float32](&$preg[float32])] func, &$preg[float32] inputs, &$preg[float32] v) -> ($preg[float32] out, $preg[float32] vhp_out);
}
```

## 2.1 Autograd engine API (`torch.autograd`, `tf.GradientTape` internals, `tf.custom_gradient`)

```vetra
$enum: UnconnectedGradients { NoGradient, Zero, Raise }   # tf.UnconnectedGradients (NONE renamed NoGradient: `None` would shadow Option::None)

$cls: "AutogradEngine" {
    $mtd: "backward"(&$arr[$preg[float32]] tensors, Option[&$arr[$preg[float32]]] grad_tensors <- None, bool retain_graph <- false, bool create_graph <- false, Option[&$arr[$param[float32]]] inputs <- None) -> $handle[Result[void, DlError]];
    $mtd: "grad"(&$arr[$preg[float32]] outputs, &$arr[$param[float32]] inputs, Option[&$arr[$preg[float32]]] grad_outputs <- None, bool retain_graph <- false, bool create_graph <- false, bool allow_unused <- false, bool is_grads_batched <- false) -> $handle[Result[$arr[Option[$preg[float32]]], DlError]];
    $mtd: "is_grad_enabled"() -> bool;
    $mtd: "is_inference_mode_enabled"() -> bool;
    $mtd: "is_anomaly_enabled"() -> bool;
}

# Tensor-level hooks and graph introspection (Tensor.register_hook, retain_grad, grad_fn, saved_tensors_hooks)
$cls: "PregHandle"[T] {                                    # methods available on every $preg[T] with a tape node
    $mtd: "register_hook"(Fn[Option[$preg[T]](&$preg[T])] hook) -> RemovableHandle;     # may return a replacement gradient
    $mtd: "retain_grad"() -> void;                # keep .grad for a non-leaf
    $mtd: "grad_fn_name"() -> Option[str];
    $mtd: "next_functions"() -> $arr[(Option[str], usize)];
    $mtd: "version"() -> u64;                     # in-place version counter checked by save_for_backward (ERR_DL_INPLACE_VERSION_CONFLICT)
    $mtd: "detach"() -> TorchTensor[T];
    $mtd: "requires_grad_"(bool flag <- true) -> void;
}
$cls: "SavedTensorsHooks" {                                # torch.autograd.graph.saved_tensors_hooks (e.g. offload to $tier3_cxl / $tier5_storage)
    $mtd: "enter"(Fn[Any(&TorchTensor[Any])] pack_hook, Fn[TorchTensor[Any](&Any)] unpack_hook) -> SavedTensorsHooks;
    $mtd: "$exit"() -> void;
}
$cls: "SaveOnCpuHooks" { $mtd: "enter"(VmemTier offload_tier <- VmemTier::Tier3Cxl, bool pin_memory <- true) -> SaveOnCpuHooks; $mtd: "$exit"() -> void; }   # torch.autograd.graph.save_on_cpu

# Forward-mode AD with dual numbers (torch.autograd.forward_ad, tf.autodiff.ForwardAccumulator)
$cls: "ForwardAdLevel" {
    $mtd: "enter"() -> ForwardAdLevel;
    $mtd: "make_dual"(&TorchTensor[float32] primal, &TorchTensor[float32] tangent) -> TorchTensor[float32];
    $mtd: "unpack_dual"(&TorchTensor[float32] dual) -> (TorchTensor[float32] primal, Option[TorchTensor[float32]] tangent);
    $mtd: "$exit"() -> void;
}
$cls: "ForwardAccumulator" {                               # tf.autodiff.ForwardAccumulator
    $mtd: "new"(Any primals, Any tangents) -> ForwardAccumulator;
    $mtd: "jvp"(Any primals, UnconnectedGradients unconnected_gradients <- UnconnectedGradients::NoGradient) -> Any;
}

# Numerical gradient verification (torch.autograd.gradcheck / gradgradcheck)
$cls: "GradCheck" {
    $mtd: "gradcheck"(Fn[$preg[float64](&$arr[$preg[float64]])] func, &$arr[$preg[float64]] inputs, float64 eps <- 1e-6, float64 atol <- 1e-5, float64 rtol <- 1e-3, bool raise_exception <- true, bool check_forward_ad <- false, bool check_backward_ad <- true, bool fast_mode <- false) -> Result[bool, DlError];
    $mtd: "gradgradcheck"(Fn[$preg[float64](&$arr[$preg[float64]])] func, &$arr[$preg[float64]] inputs, float64 eps <- 1e-6, float64 atol <- 1e-5, float64 rtol <- 1e-3) -> Result[bool, DlError];
}

# tf.custom_gradient / tf.stop_gradient / tf.recompute_grad / @once_differentiable
$fn:"custom_gradient"[T](Fn[$tuple[$preg[T], Fn[$arr[$preg[T]](&$preg[T])]](&$arr[$preg[T]])] f) -> Fn[$preg[T](&$arr[$preg[T]])];
$fn:"stop_gradient"[T](&$preg[T] x) -> $preg[T];
$fn:"recompute_grad"[T](Fn[$preg[T](&$arr[$preg[T]])] f) -> Fn[$preg[T](&$arr[$preg[T]])];
$fn:"checkpoint"[T](Fn[$preg[T](&$arr[$preg[T]])] f, &$arr[$preg[T]] inputs, bool use_reentrant <- false, bool preserve_rng_state <- true) -> $preg[T];   # torch.utils.checkpoint; BackpropMode::CheckpointedVJP
$fn:"checkpoint_sequential"[T](&$arr[Module] segments, usize num_segments, &$preg[T] input) -> $preg[T];
```

Semantics: `backward` accumulates into `.grad` of leaf `$param`s only (non-leaf grads only with `retain_grad`); a second `backward` on a freed graph is `ERR_DL_BACKWARD_TWICE`; `grad` returns `None` for unreachable inputs when `allow_unused` (else `ERR_DL_UNCONNECTED_GRADIENT`); implicit `grad_tensors` exists only for scalar outputs (`ERR_DL_GRAD_SHAPE_MISMATCH` otherwise). `register_hook` on a leaf runs before accumulation; the returned tensor replaces the gradient. Saved-tensor hooks let the engine move saved activations to `$tier3_cxl`/`$tier5_storage` (pack) and back (unpack) without touching user code; with `SaveOnCpuHooks` the DMA overlaps the next layer's forward (ASYNC). `checkpoint(use_reentrant <- false)` re-runs `f` during backward with the saved RNG state so dropout masks agree bit-for-bit; non-reentrant checkpointing supports nested checkpoints and `create_graph`. `gradcheck` compares central differences against the analytic Jacobian in `float64`; `fast_mode` projects onto random vectors (`O(1)` backward passes instead of `O(outputs)`).

## 2.2 Functional transforms (`torch.func`, JAX `grad`/`vmap`/`jit`)

```vetra
$cls: "FuncTransforms" {
    $mtd: "grad"[T](Fn[$preg[T](&$arr[$preg[T]])] f, &$arr[usize] argnums <- [0u], bool has_aux <- false) -> Fn[$arr[$preg[T]](&$arr[$preg[T]])];
    $mtd: "value_and_grad"[T](Fn[$preg[T](&$arr[$preg[T]])] f, &$arr[usize] argnums <- [0u]) -> Fn[$tuple[$preg[T], $arr[$preg[T]]](&$arr[$preg[T]])];
    $mtd: "vjp"[T](Fn[$preg[T](&$arr[$preg[T]])] f, &$arr[$preg[T]] primals) -> $tuple[$preg[T], Fn[$arr[$preg[T]](&$preg[T])]];
    $mtd: "jvp"[T](Fn[$preg[T](&$arr[$preg[T]])] f, &$arr[$preg[T]] primals, &$arr[$preg[T]] tangents) -> $tuple[$preg[T], $preg[T]];
    $mtd: "linearize"[T](Fn[$preg[T](&$arr[$preg[T]])] f, &$arr[$preg[T]] primals) -> $tuple[$preg[T], Fn[$preg[T](&$arr[$preg[T]])]];
    $mtd: "jacrev"[T](Fn[$preg[T](&$arr[$preg[T]])] f, usize argnum <- 0u) -> Fn[$preg[T](&$arr[$preg[T]])];        # reverse-mode Jacobian (rows)
    $mtd: "jacfwd"[T](Fn[$preg[T](&$arr[$preg[T]])] f, usize argnum <- 0u) -> Fn[$preg[T](&$arr[$preg[T]])];        # forward-mode Jacobian (columns)
    $mtd: "hessian"[T](Fn[$preg[T](&$arr[$preg[T]])] f, usize argnum <- 0u) -> Fn[$preg[T](&$arr[$preg[T]])];       # jacfwd(jacrev(f))
    $mtd: "vmap"[T](Fn[$preg[T](&$arr[$preg[T]])] f, &$arr[Option[i32]] in_dims, Option[i32] out_dims <- Some(0), str randomness <- "error", Option[usize] chunk_size <- None) -> Fn[$preg[T](&$arr[$preg[T]])];
    $mtd: "functional_call"(&Module m, &$pdict[str, $preg[float32]] params_and_buffers, &$arr[TorchTensor[Any]] args, bool strict <- false) -> Result[TorchTensor[Any], DlError];
    $mtd: "stack_module_state"(&$arr[Module] models) -> ($pdict[str, $preg[float32]] params, $pdict[str, $preg[float32]] buffers);   # model ensembling with vmap
    $mtd: "custom_vjp"[T](Fn[$preg[T](&$arr[$preg[T]])] f, Fn[$tuple[$preg[T], Any](&$arr[$preg[T]])] fwd, Fn[$arr[$preg[T]](&Any, &$preg[T])] bwd) -> Fn[$preg[T](&$arr[$preg[T]])];
    $mtd: "custom_jvp"[T](Fn[$preg[T](&$arr[$preg[T]])] f, Fn[$tuple[$preg[T], $preg[T]](&$arr[$preg[T]], &$arr[$preg[T]])] jvp_rule) -> Fn[$preg[T](&$arr[$preg[T]])];
    $mtd: "eval_shape"[T](Fn[$preg[T](&$arr[$preg[T]])] f, &$arr[TensorSpec] specs) -> Result[TensorSpec, DlError];       # shape/dtype inference without running
    $mtd: "jit"[T](Fn[$preg[T](&$arr[$preg[T]])] f, bool static_shapes <- false) -> Fn[$preg[T](&$arr[$preg[T]])];           # lowers via the compile pipeline of std-dl-distributed-compiler-deploy-library.md
}
```

Notes: transforms compose (`vmap(grad(f))` gives per-sample gradients; `jacfwd(jacrev(f))` = Hessian); `vmap` uses per-op batching rules and raises `ERR_DL_VMAP_UNSUPPORTED_OP` otherwise instead of silently looping (`randomness <- "different"|"same"|"error"` controls RNG ops); `functional_call` evaluates a module with substituted parameters without mutating it (`ERR_DL_FUNCTIONAL_CALL_KEYS` on a key/shape mismatch), which is the bridge to Flax/JAX-style `apply(params, x)`; `custom_vjp`/`custom_jvp` under a transform that lacks the rule is `ERR_DL_CUSTOM_RULE_MISSING`. These are compile-time-composable: `jit(grad(f))` lowers to one fused forward+backward graph.

---

# 3. PYTORCH `nn.Module` & TENSORFLOW / KERAS `TfVariable` / `GradientTape` / `Model` CORE (`$std::dl::nn`, `tf`, `keras`)

```vetra
$cls: "RemovableHandle" { $mtd: "remove"() -> void; }

$trait: Module {
    $mtd: $fw(const &$arr[TorchTensor[Any]] inputs) -> TorchTensor[Any];
    $fn:"parameters"(bool recurse <- true) -> $arr[&$param[Any]];
    $fn:"named_parameters"(str prefix <- "", bool recurse <- true) -> $arr[(str, &$param[Any])];
    $fn:"buffers"(bool recurse <- true) -> $arr[&$pbuf[Any]];
    $fn:"named_buffers"(str prefix <- "", bool recurse <- true) -> $arr[(str, &$pbuf[Any])];
    $fn:"named_registers"() -> $arr[(str, &$preg[Any])];
    $fn:"children"() -> $arr[&Module];
    $fn:"modules"() -> $arr[&Module];
    $fn:"named_modules"() -> $arr[(str, &Module)];
    $fn:"register_parameter"(str name, Option[$param[Any]] param) -> Result[void, NonParametricContainerError];
    $fn:"register_buffer"(str name, Option[$pbuf[Any]] tensor, bool persistent <- true) -> Result[void, NonParametricContainerError];
    $fn:"register_forward_pre_hook"(Fn[Option[Any](&Module, &$arr[TorchTensor[Any]])] hook, bool prepend <- false, bool with_kwargs <- false) -> RemovableHandle;
    $fn:"register_forward_hook"(Fn[Option[Any](&Module, &$arr[TorchTensor[Any]], &TorchTensor[Any])] hook, bool prepend <- false, bool with_kwargs <- false, bool always_call <- false) -> RemovableHandle;
    $fn:"register_full_backward_pre_hook"(Fn[Option[$arr[$preg[Any]]](&Module, &$arr[$preg[Any]])] hook, bool prepend <- false) -> RemovableHandle;
    $fn:"register_full_backward_hook"(Fn[Option[$arr[$preg[Any]]](&Module, &$arr[$preg[Any]], &$arr[$preg[Any]])] hook, bool prepend <- false) -> RemovableHandle;
    $fn:"register_state_dict_pre_hook"(Fn[void(&Module, str, bool)] hook) -> RemovableHandle;
    $fn:"register_state_dict_post_hook"(Fn[void(&Module, &$pdict[str, Any], str, &Any)] hook) -> RemovableHandle;
    $fn:"register_load_state_dict_pre_hook"(Fn[void(&Module, &$pdict[str, Any], str, bool, bool, &$arr[str], &$arr[str])] hook) -> RemovableHandle;
    $fn:"register_load_state_dict_post_hook"(Fn[void(&Module, &Any)] hook) -> RemovableHandle;
    $fn:"state_dict"(bool keep_vars <- false) -> $pdict[str, Any];
    $fn:"load_state_dict"(&$pdict[str, Any] state_dict, bool strict <- true, bool assign <- false) -> ($arr[str] missing_keys, $arr[str] unexpected_keys);
    $fn:"train"(bool mode <- true) -> &$cslf;
    $mtd: $eval() -> &$cslf;
    $fn:"requires_grad_"(bool requires_grad <- true) -> &$cslf;
    $fn:"zero_grad"(bool set_to_none <- true) -> void;
    $fn:"to"(Option[TensorDevice] device <- None, Option[TensorDType] dtype <- None) -> &$cslf;
    $fn:"apply"(Fn[void(&mut Module)] fn_init) -> &$cslf;
    $fn:"share_memory"() -> &$cslf;
}

$cls: "Sequential" {
    $field: $plist[Module] layers;
    $mtd: "new"(&$arr[Module] modules) -> Sequential;
    $mtd: "append"(Module m) -> &$cslf;
    $mtd: $fw(&TorchTensor[Any] x) -> TorchTensor[Any];
}
$cls: "ModuleList"    { $field: $plist[Module] modules; $mtd: "new"(&$arr[Module] modules) -> ModuleList; $mtd: "append"(Module m) -> &$cslf; $mtd: "extend"(&$arr[Module] ms) -> &$cslf; }
$cls: "ModuleDict"    { $field: $pdict[str, Module] modules; $mtd: "new"() -> ModuleDict; $mtd: "update"(&$pdict[str, Module] ms) -> void; }
$cls: "ParameterList" { $field: $plist[$param[Any]] params; $mtd: "new"(&$arr[$param[Any]] ps) -> ParameterList; $mtd: "append"($param[Any] p) -> &$cslf; }
$cls: "ParameterDict" { $field: $pdict[str, $param[Any]] params; $mtd: "new"() -> ParameterDict; $mtd: "update"(&$pdict[str, $param[Any]] ps) -> void; }
$trait: LazyModuleMixin { $fn:"initialize_parameters"(&TorchTensor[Any] input) -> void; $fn:"has_uninitialized_params"() -> bool; }

# TensorFlow Core ($std::dl::tf) — TfVariable, GradientTape, TfFunction, TfModule
$cls: "TfVariable"[T] {
    $field: Option[$param[T]] trainable_slot;
    $field: Option[$pbuf[T]] non_trainable_slot;
    $field: bool trainable;
    $mtd: "new"(TorchTensor[T] initial_value, bool trainable <- true, Option[str] name <- None, VariableSynchronization synchronization <- VariableSynchronization::AUTO, VariableAggregation aggregation <- VariableAggregation::NONE) -> TfVariable[T];
    $mtd: "assign"(&TorchTensor[T] value) -> void;
    $mtd: "assign_add"(&TorchTensor[T] delta) -> void;
    $mtd: "assign_sub"(&TorchTensor[T] delta) -> void;
    $mtd: "read_value"() -> TorchTensor[T];
}

$cls: "GradientTape" {
    $field: bool persistent;
    $field: bool watch_accessed_variables;
    $field: $plist[Any] watched_parametric_slots;

    $mtd: "new"(bool persistent <- false, bool watch_accessed_variables <- true) -> GradientTape;
    $mtd: "watch"(Any parametric_tensor) -> Result[void, NonParametricContainerError]; # ONLY $param/$pbuf/$preg/$plist/$pdict/$pshard/$pslice/$parray/$ppl allowed!
    $mtd: "stop_recording"() -> void;
    $mtd: "gradient"(&$preg[Any] target, &$arr[Any] sources, Option[&$preg[Any]] output_gradients <- None) -> Result[$arr[Option[$preg[Any]]], NonParametricContainerError];
    $mtd: "jacobian"(&$preg[Any] target, Any source, bool experimental_use_pfor <- true) -> $preg[Any];
    $mtd: "batch_jacobian"(&$preg[Any] target, Any source) -> $preg[Any];
}

$struct: InputSpec { $arr[Option[i64]] shape; Option[TensorDType] dtype <- None; Option[str] name <- None; }
$cls: "ConcreteFunction" { $mtd: "call"(&$arr[TorchTensor[Any]] args) -> $arr[TorchTensor[Any]]; $mtd: "structured_input_signature"() -> $arr[InputSpec]; }
$cls: "TfFunction" { $mtd: "trace"(Fn[Any(&$arr[TorchTensor[Any]])] func, &$arr[InputSpec] input_signature <- [], bool jit_compile <- false, bool reduce_retracing <- false) -> ConcreteFunction; }
$trait: TfModule { $fn:"trainable_variables"() -> $arr[&$param[Any]]; $fn:"variables"() -> $arr[Any]; $fn:"submodules"() -> $arr[&TfModule]; }

# Keras Core ($std::dl::keras) — Input, KerasTensor, Layer, Model, Sequential
$struct: KerasTensor { $arr[Option[i64]] shape; TensorDType dtype; str name; }
$cls: "KerasInput" { $static $method: "input"(&$arr[Option[i64]] shape, Option[usize] batch_size <- None, TensorDType dtype <- TensorDType::Float32, bool ragged <- false, bool sparse <- false) -> KerasTensor; }

$trait: KerasLayer {
    $fn:"build"(&$arr[Option[i64]] input_shape) -> void;
    $mtd: $fw(&TorchTensor[Any] inputs, bool training <- false, Option[&TorchTensor[bool]] mask <- None) -> TorchTensor[Any];
    $fn:"compute_output_shape"(&$arr[Option[i64]] input_shape) -> $arr[Option[i64]];
    $fn:"add_weight"(&$arr[usize] shape, str initializer <- "glorot_uniform", Option[str] regularizer <- None, Option[str] constraint <- None, bool trainable <- true) -> Any; # $param if trainable else $pbuf
    $fn:"add_loss"(&$preg[float32] loss_val) -> void;
    $fn:"add_metric"(&$preg[float32] value, str name) -> void;
    $fn:"trainable_weights"() -> $arr[&$param[Any]];
    $fn:"non_trainable_weights"() -> $arr[&$pbuf[Any]];
    $fn:"get_config"() -> $dict;
}

$cls: "KerasModel" {
    $field: $plist[KerasLayer] layers;
    $mtd: "new"(&$arr[KerasTensor] inputs, &$arr[KerasTensor] outputs, Option[str] name <- None) -> KerasModel;
    $mtd: "compile"(Any optimizer, Any loss, Option[$arr[Any]] metrics <- None, bool run_eagerly <- false, bool jit_compile <- true) -> void;
    $mtd: "fit"(Any x, Option[Any] y <- None, usize batch_size <- 32u, u32 epochs <- 1u, Option[$arr[Any]] callbacks <- None, float64 validation_split <- 0.0, Option[Any] validation_data <- None) -> Any;
    $mtd: "evaluate"(Any x, Option[Any] y <- None, usize batch_size <- 32u) -> $dict;
    $mtd: "predict"(Any x, usize batch_size <- 32u) -> TorchTensor[Any];
    $mtd: "train_on_batch"(Any x, Any y) -> $dict;
    $mtd: "test_on_batch"(Any x, Any y) -> $dict;
    $mtd: "predict_on_batch"(Any x) -> TorchTensor[Any];
    $mtd: "save"(str filepath) -> Result[void, DlError];
    $mtd: "save_weights"(str filepath) -> Result[void, DlError];
    $mtd: "load_weights"(str filepath, bool skip_mismatch <- false) -> Result[void, DlError];
    $mtd: "summary"() -> str;
    $mtd: "get_layer"(Option[str] name <- None, Option[usize] index <- None) -> &KerasLayer;
    $mtd: "clone_model"(&KerasModel model) -> KerasModel;
}

$cls: "KerasSequential" {
    $mtd: "new"(&$arr[KerasLayer] layers, Option[str] name <- None) -> KerasSequential;
    $mtd: "add"(KerasLayer layer) -> void;
    $mtd: "pop"() -> KerasLayer;
    $mtd: "as_model"() -> KerasModel;
}
```

## 3.1 Module extras, parametrizations, mixed precision casts, Keras training hooks, framework mapping

```vetra
$cls: "ModuleExtras" {                                                  # remaining torch.nn.Module surface
    $mtd: "named_children"(&Module m) -> $arr[(str, &Module)];
    $mtd: "get_submodule"(&Module m, str target) -> Result[&Module, DlError];
    $mtd: "get_parameter"(&Module m, str target) -> Result[&$param[Any], DlError];
    $mtd: "get_buffer"(&Module m, str target) -> Result[&$pbuf[Any], DlError];
    $mtd: "add_module"($mut Module m, str name, Module child) -> void;
    $mtd: "register_module"($mut Module m, str name, Module child) -> void;
    $mtd: "float"($mut Module m) -> void;  $mtd: "double"($mut Module m) -> void;  $mtd: "half"($mut Module m) -> void;  $mtd: "bfloat16"($mut Module m) -> void;
    $mtd: "to_empty"($mut Module m, TensorDevice device, bool recurse <- true) -> void;       # allocate uninitialized storage on a device (meta -> real)
    $mtd: "type_name"(&Module m) -> str;
    $mtd: "extra_repr"(&Module m) -> str;
    $mtd: "get_extra_state"(&Module m) -> Any;   $mtd: "set_extra_state"($mut Module m, Any state) -> void;
    $mtd: "compile"($mut Module m, Option[str] mode <- None, bool fullgraph <- false, bool dynamic <- false) -> void;   # in-place torch.compile
    $mtd: "cpu_tier"($mut Module m, VmemTier tier <- VmemTier::Tier2Dram) -> $handle[void];   # Module.cpu(); cuda() is to(device)
}

# torch.nn.utils.parametrize: re-express a parameter as a differentiable function of an underlying tensor (orthogonal, spectral-norm, weight-norm)
$trait: Parametrization {
    $mtd: $fw(&$preg[float32] x) -> $preg[float32];
    $fn:"right_inverse"(&$preg[float32] w) -> $preg[float32];
}
$cls: "Parametrize" {
    $mtd: "register_parametrization"($mut Module m, str tensor_name, Parametrization p, bool unsafe_ <- false) -> Result[void, DlError];     # ERR_DL_PARAMETRIZATION_INVALID
    $mtd: "remove_parametrizations"($mut Module m, str tensor_name, bool leave_parametrized <- true) -> Result[void, DlError];
    $mtd: "is_parametrized"(&Module m, Option[str] tensor_name <- None) -> bool;
    $mtd: "cached"() -> ParametrizeCacheGuard;                          # compute each parametrization once inside the scope
}

# Lazy/uninitialized and meta parameters (UninitializedParameter, UninitializedBuffer, torch.device("meta"))
$cls: "MetaInit" { $mtd: "enter"() -> MetaInit; $mtd: "$exit"() -> void; }   # modules built inside have shape/dtype but no storage

# Keras training-loop customization points (Model.train_step / test_step / compute_loss / metrics)
$trait: KerasTrainable {
    $fn:"train_step"(Any data) -> $dict;                  # default: forward, compute_loss, backward, optimizer.apply_gradients, update compiled metrics
    $fn:"test_step"(Any data) -> $dict;
    $fn:"predict_step"(Any data) -> TorchTensor[Any];
    $fn:"compute_loss"(Option[Any] x, Any y, Any y_pred, Option[Any] sample_weight) -> $preg[float32];
    $fn:"metrics"() -> $arr[&Any];
    $fn:"reset_metrics"() -> void;
}
$cls: "KerasModelExt" {
    $mtd: "get_weights"(&KerasModel m) -> $arr[TorchTensor[Any]];
    $mtd: "set_weights"($mut KerasModel m, &$arr[TorchTensor[Any]] w) -> Result[void, DlError];
    $mtd: "to_json"(&KerasModel m) -> str;
    $mtd: "from_json"(str json) -> Result[KerasModel, DlError];
    $mtd: "trainable"(&KerasModel m) -> bool;  $mtd: "set_trainable"($mut KerasModel m, bool v) -> void;
    $mtd: "count_params"(&KerasModel m) -> usize;
    $mtd: "make_train_function"($mut KerasModel m, bool force <- false) -> Fn[$dict(Any)];
    $mtd: "fit_async"($mut KerasModel m, Any x, Option[Any] y, usize batch_size, u32 epochs, Option[$arr[Any]] callbacks) -> $handle[Result[$dict, DlError]];
}

# Functional-module style (Flax `init`/`apply`, burn `Module` derive, candle `VarBuilder`): pure parameter pytrees
$cls: "FunctionalModule" {
    $mtd: "init"(&Module m, u64 rng_seed, &$arr[TorchTensor[Any]] sample_inputs) -> $pdict[str, $param[float32]];
    $mtd: "apply"(&Module m, &$pdict[str, $param[float32]] params, &$arr[TorchTensor[Any]] inputs, bool training <- false) -> TorchTensor[Any];
}
```

Framework mapping used throughout: a **burn** `Module` with `Param<Tensor<B>>` fields is a `Module` whose weights are `$param`; `Autodiff<B>` is the tape (`GradientTape` / `AutogradEngine`) and `GradientsParams` is `$pdict[str, $preg]`; a **candle** `Var` is a `$param`, `VarMap` a `$pdict`, `backward()` returns `GradStore` = `$pdict`; **DL4J** `SameDiff` variables map to `TfVariable`, `MultiLayerNetwork`/`ComputationGraph` to `Sequential`/`KerasModel`; **JAX** pytrees of arrays are `$pdict`/`$plist` of `$param`, `jax.grad` is `FuncTransforms::grad`.

## 3.2 `$fw` — the forward-pass special method (normative)

`$fw` is the single canonical forward-pass special method of every machine-learning / deep-learning model class and of `$pl` / `$ppl` pipelines written in the `$std::dl` / `$std::ml` libraries. It plays the role of PyTorch `nn.Module.forward` / `__call__`, Keras `Layer.call` / `__call__`, Flax `__call__` / `apply`, burn `Module::forward` and DL4J `output`. Declaration uses the same special-method style as `$init`:

```vetra
$cls: "TinyNet" {
    $field: Linear fc1;
    $field: Linear fc2;
    $mtd: $init(usize d_in, usize d_hidden, usize d_out) {      # 1st call: instantiation passes the class args to $init
        $cslf.fc1 <- Linear::new(d_in, d_hidden, true);
        $cslf.fc2 <- Linear::new(d_hidden, d_out, true);
    }
    $mtd: $fw(&$preg[float32] x) -> $preg[float32] {            # 2nd call: calling the object triggers $fw
        $ret $cslf.fc2(relu($cslf.fc1(x)));
    }
}
$var: TinyNet net <- TinyNet(784u, 128u, 10u);                  # instantiation -> $init
$var: $preg[float32] logits <- net(x_batch);                    # direct call, no dot operator -> $fw
```

Rules:

1. **Two-stage call protocol.** Instantiating the class (`TinyNet(args)`) passes the class arguments to `$init`. Calling the resulting object (`net(x)`) triggers the class's `$fw`; `$fw` is the only special method that is callable directly on an object without a dot operator. `net.forward(x)` is not a Vetra form; `forward` is only prose for the operation ("forward pass").
2. **Receiver.** Like every method, `$fw` declares no explicit receiver; the instance is `$cslf` in the body.
3. **Hooks.** `register_forward_pre_hook` runs before `$fw` on every object call, `register_forward_hook` after it; the hooks attach to the call, not to the `$fw` body, so a direct call to the body is not possible. `register_full_backward_*` hooks attach to the gradient of that call.
4. **Autograd.** Under grad mode a call records the tape: reads of `$param` / `$pbuf` leaves and every `$preg` produced by `$fw` are entered on the tape (the nine-container rules of Section 2 apply unchanged); under `NoGradGuard` / `InferenceModeGuard` or after `.eval()` + a guard, no tape is recorded. Inside a `$ppl` the call records into the pipeline tape and the static-capture rules (`PplStaticCoercionGuard`) apply to everything `$fw` captures.
5. **`$pl` / `$ppl` stages.** A pipeline class may define its own `$fw` (whole-pipeline forward over the stages, micro-batch aware) and each `$stage` may call a sub-module by object call; a stage that is itself a module runs that module's `$fw`. Pipeline-schedule helpers such as `forward_backward_step` are ordinary methods, not special methods.
6. **Overloads.** A class has at most one `$fw` signature (use `Option`/default args or `$enum` inputs for variants); a second `$mtd: $fw` is a duplicate-method compile error.
7. **Missing `$fw`.** Calling an object whose class (and parents) defines no `$fw` is a compile-time error when the type is known and a run-time error otherwise; both report `ERR_DL_FW_MISSING` (`E6029`, `DlError`).
8. **Autograd functions.** `AutogradFunction` implementations (Section 2) also use `$fw` for the forward half (with the explicit `ctx` argument) and `backward` for the other half; they are invoked through `AutogradFunction::apply`, which is the only call shape for them.

## 3.3 `$eval` / `.eval()` — evaluation (inference) mode switch (normative)

`$eval` is the standard-library mode switch that freezes the parametric state for evaluation or inference; it behaves like PyTorch `nn.Module.eval()`. (The global keyword that used to be spelled `$eval` is now `$cmplreval` (compile time) and `$inptreval` (interpreter); neither is related to this switch.) `train(mode <- true)` is its counterpart and is unchanged; `.eval()` is `train(false)`.

Spellings (both are normative):

- `$eval` as the special-method name declared or inherited by a class or pipeline (`$mtd: $eval() -> &$cslf;`), in the same keyword style as `$fw`, `$init`;
- `.eval()` as the call on an instance, e.g. `net.eval();`. Functions and `$pl`/`$ppl` pipelines, containers and types of the ml-dl libraries expose the same two spellings.

Effects (PyTorch `.eval()` semantics, applied to the nine parametric containers of Section 2; nothing new is invented):

| Target | Effect of `.eval()` |
| :--- | :--- |
| `$param` | values frozen against the optimiser for the evaluation scope: no `step`; `requires_grad` flags are NOT changed (as in PyTorch; use `requires_grad_(false)` or a no-grad guard to stop tape recording) |
| `$pbuf` | read-only: running statistics (BatchNorm `running_mean`/`running_var`) are used and not updated |
| `$preg` | unchanged by `.eval()` alone; saved-for-backward slots are skipped only together with a no-grad guard |
| `$plist` / `$pdict` / `$parray` / `$pshard` / `$pslice` | the flag propagates recursively to every contained module |
| `$ppl` / `$pl` | stage-level mode flag set on every stage module; schedules keep running |
| Layers with mode-dependent behaviour | Dropout becomes identity, BatchNorm uses running stats, RReLU uses the mean slope, stochastic augmentation layers become deterministic |

`.eval()` returns the module itself (`&$cslf`, in-place builder return, see struct doc 4.5). It is idempotent, and it does not change the device, dtype or the vmem tier. Exporting, fusing (`fuse_conv_bn_eval`) and quantisation-prepare steps require `.eval()` mode.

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
    $mtd: "partition_model_across_all_silicon"(Module model, float64 cpu_ratio <- 0.25, float64 gpu_ratio <- 0.55, float64 mpu_ratio <- 0.20) -> void;
}

# vmem tier placement: $tier1_vram (decorator form removed; not defined by conventions, R2-D5-02)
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

## 4.1 Parallel training step: execution detail and gradient accumulation

`execute_dl_training_epoch` is an `ASYNC` routine: each `$stage` is a `$tc` task; stages overlap across micro-batches (stage `k+1` of micro-batch `i` runs while stage `k` of micro-batch `i+1` runs), and cross-device gradient reduction (`$pshard`, see [`std-dl-distributed-compiler-deploy-library.md`](std-dl-distributed-compiler-deploy-library.md)) overlaps the remainder of backward by bucketed all-reduce. Gradient accumulation over `accum_steps` micro-batches scales each loss by `1 / accum_steps`, keeps the `$preg` slots alive across micro-batches (no `zero_grad` in between) and applies `optimizer.step` once; `ERR_DL_TAPE_MEMORY_BUDGET` suggests `BackpropMode::CheckpointedVJP` when `$preg` activations exceed the granted tier. The FSM guard `grads_finite` is evaluated after unscaling (see `GradScaler` in [`std-dl-data-amp-distributions-library.md`](std-dl-data-amp-distributions-library.md)); an unscaled non-finite gradient skips `optimizer_step` and lowers the loss scale rather than corrupting `$param` (`ERR_GRAD_OVERFLOW_NAN` is raised only when scaling is off or the scale hit its floor).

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
    DlTrainingLifecycleStateMachine, execute_dl_training_epoch,
    UnconnectedGradients, AutogradEngine, PregHandle, SavedTensorsHooks, SaveOnCpuHooks, ForwardAdLevel, ForwardAccumulator, GradCheck,
    custom_gradient, stop_gradient, recompute_grad, checkpoint, checkpoint_sequential, FuncTransforms,
    ModuleExtras, Parametrization, Parametrize, MetaInit, KerasTrainable, KerasModelExt, FunctionalModule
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

$var: $preg[float32] logits <- net(x_batch);
$var: $preg[float32] loss   <- criterion(logits, y_batch);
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
| Function transforms | `torch::func` (C++ partial) | `torch.func.grad/vmap/jacrev`, `jax.grad/vmap/jit` | `burn` autodiff only | `SameDiff` | `FuncTransforms::grad/vmap/jacrev/jacfwd/hessian/jit` |
| Forward-mode AD | `torch::autograd::forward_ad` | `torch.autograd.forward_ad`, `tf.autodiff.ForwardAccumulator`, `jax.jvp` | n/a | n/a | `ForwardAdLevel`, `ForwardAccumulator`, `AutogradFunctional::jvp` |
| Gradient checkpointing | `torch::utils::checkpoint` | `torch.utils.checkpoint`, `tf.recompute_grad`, `jax.checkpoint` | `Checkpointing` strategy | n/a | `checkpoint`, `BackpropMode::CheckpointedVJP`, `SaveOnCpuHooks` |
| Gradient verification | `torch::autograd::gradcheck` | `torch.autograd.gradcheck`, `tf.test.compute_gradient` | n/a | `GradientCheckUtil` | `GradCheck::gradcheck/gradgradcheck` |
| Custom gradient | `torch::autograd::Function` | `torch.autograd.Function`, `tf.custom_gradient`, `jax.custom_vjp` | `Backward` trait | `SameDiffOp` | `AutogradFunction`, `custom_gradient`, `FuncTransforms::custom_vjp/custom_jvp` |
| Parametrizations | n/a | `torch.nn.utils.parametrize` | n/a | n/a | `Parametrization`, `Parametrize` |
| Forward pass | `module->forward(x)` | `nn.Module.forward` / `__call__`, `keras.Layer.call`, Flax `__call__`/`apply` | `Module::forward` (burn) | DL4J `output` | `$mtd: $fw(...)`, invoked as `obj(x)` (Section 3.2) |
| Inference mode switch | `module->eval()` | `module.eval()` | `Module::valid` (burn) | `setTrain(false)` | `$eval` / `obj.eval()` (Section 3.3) |
| Functional modules | n/a | `torch.func.functional_call`, `flax.linen.Module.apply` | `Module` derive | n/a | `functional_call`, `FunctionalModule` |
| Process-based multiprocessing for training | `fork` | `torch.multiprocessing`, `DataParallel` | n/a | n/a | Not provided (routines + `$pshard`; `DataParallel` single-process multi-GPU is `$pshard` replication) |
| GIL / Python tape overhead | n/a | present | n/a | n/a | Not applicable (compiled tape) |

## 6.2 Parametric Container & Module Contract Matrix

| Component | Complexity | Memory Ownership (`$vmem`) | Thread-Safety | Primary Errors |
| :--- | :--- | :--- | :--- | :--- |
| `$param[T]` / `ParamContainer` | `O(1)` metadata; `O(N)` materialize/zero | Owns logical `$vmem` weight slab via `__vetragot__` | Concurrent reads safe; optimizer `step` is a mutating operation and requires exclusive access | `NonParametricContainerError`, `UninitializedLazyParameterError` |
| `$pbuf[T]` / `ParamBufferContainer` | `O(N)` `ema_update` / `copy_from` | Owns non-grad `$vmem` buffer; excluded from VJP tape | Concurrent reads safe in `.eval()`; `train()` mutates running stats | `NonParametricContainerError` |
| `$preg[T]` / `ParamRegisterContainer` | `O(1)` slot bind; `O(N)` zero | Ephemeral `$vmem` register/HBM3 slot; freed after `step()` | Thread/stream-local during backward; reduction across ranks | `GradientOverflowNanError` (`E6006`) |
| `$pshard[T]` / `ShardedParamContainer` | `O(N / world_size)` local; `O(N)` `full_tensor()` | Owns local shard; `full_tensor()` allocates temporary gather | Collective sync via `VariableSynchronization` | `StateDictKeyMismatchError` |
| `$pslice[T]` / `SparseSliceContainer` | `O(nnz log nnz)` `coalesce()`; `O(nnz)` scatter | Owns sparse `(values, indices)` | Immutable once built; `scatter_into_param` mutates target `$param` | `ShapeMismatchForwardError` |
| `$parray[T]` / `DiffTensorArray` | `O(1)` read/write; `O(T · N)` `stack()`/`concat()` | Owns step slots; `clear_after_read: true` frees on VJP consume | Single-stream sequential scan | `GradientPathCutError` |
| `$ppl[T]` / `ParamPipelineContainer` | `O(microbatches · stages)` | Owns stage activations + `$static` frozen non-`$p*` captures | Stage-parallel (`1f1b` / `zero_bubble`); disjoint `ml::`/`dl::` lanes | `PplStaticViolationError`, `PplMlDlCollisionError` (`E6004`), `UnfrozenMlInPplError` (`E6005`) |
| `GradientTape` | `O(ops)` record; `O(ops)` reverse | Holds `$plist` references to watched `$p*` slots | Single-tape thread; `persistent: true` allows multiple `gradient()` calls | `GradientTapeAlreadyConsumedError`, `NonParametricContainerError` |
| `Module::load_state_dict` | `O(params + buffers)` | Copies tensors or assigns `$vmem` handles (`assign: true`) | Exclusive access required (mutating operation) | `StateDictKeyMismatchError` |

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
| `ERR_DL_BACKWARD_TWICE` (`E6013`) | `backward` on a freed graph. | `retain_graph <- true` or recompute the forward. |
| `ERR_DL_GRAD_SHAPE_MISMATCH` (`E6014`) | Non-scalar output without `grad_tensors`, or wrong `grad_output` shape. | Pass `grad_tensors` or reduce first. |
| `ERR_DL_INPLACE_VERSION_CONFLICT` (`E6015`) | Saved tensor modified in place before backward. | Clone before mutation or avoid in-place ops on saved tensors. |
| `ERR_DL_GRADCHECK_FAILED` (`E6016`) | Analytic gradient disagrees with finite differences. | Fix the backward rule; use `float64`; lower `eps`. |
| `ERR_DL_UNCONNECTED_GRADIENT` (`E6017`) | Requested source not on any path to the target. | `allow_unused` or `UnconnectedGradients::Zero`. |
| `ERR_DL_VMAP_UNSUPPORTED_OP` (`E6018`) | Op without a batching rule inside `vmap`. | Register a rule or rewrite with supported ops. |
| `ERR_DL_FUNCTIONAL_CALL_KEYS` (`E6019`) | `functional_call` dict keys/shapes differ from the module. | Build the dict from `named_parameters()`. |
| `ERR_DL_CUSTOM_RULE_MISSING` (`E6020`) | `custom_vjp`/`custom_jvp` lacks the rule for the active transform. | Provide both rules when mixing forward and reverse mode. |
| `ERR_DL_MODULE_NOT_BUILT` (`E6021`) | Calling a `KerasLayer` (`$fw`) before `build`. | Call `build` / provide `input_shape`. |
| `ERR_DL_PARAMETRIZATION_INVALID` (`E6022`) | `right_inverse`/`$fw` shape or dtype mismatch. | Make `$fw(right_inverse(w))` shape-preserving. |
| `ERR_DL_MODEL_STATE_MISMATCH` (`E6023`) | `load_weights` topology/shape mismatch. | `skip_mismatch <- true` or rebuild the model. |
| `ERR_DL_HOOK_ERROR` (`E6024`) | A hook failed or mutated a read-only value. | Return `Option` replacements only where allowed. |
| `ERR_DL_DEVICE_MISMATCH` / `ERR_DL_DTYPE_MISMATCH` (`E6025`/`E6026`) | Operands on different devices / dtypes. | `Module::to(...)` or wrap in `AutocastGuard`. |
| `ERR_DL_STEP_CANCELLED` (`E6027`) | Async step handle dropped. | Parameters roll back to the last committed state. |
| `ERR_DL_TAPE_MEMORY_BUDGET` (`E6028`) | `$preg` working set beyond the tier grant. | `checkpoint`, `SaveOnCpuHooks`, smaller micro-batch. |
| `ERR_DL_FW_MISSING` (`E6029`) | Object call on an instance whose class defines no `$fw`. | Define `$mtd: $fw(...)` on the class or a parent. |
| `E8309`–`E8314` | Host `$vmem` L1–L5 crash fallback (`E8309`), split-brain (`E8310`), shard failover (`E8311`), ECC `CE`/`DUE` (`E8312`), `PWR_FAIL` flush (`E8313`), `$boot_hot_ckpt_zone` (`E8314`). | Handled transparently by `$vetra_host_ctrl` + `__vetragot__` + `__stackpointer__`. |

## 6.4 Edge Cases & Behavioral Invariants

1. **Lazy parameter materialization**: `ParamContainer::uninitialized` leaves storage unallocated until `materialize(shape)` or `LazyModuleMixin::initialize_parameters(input)`. Calling `parameters()` or `state_dict()` before materialization raises `UninitializedLazyParameterError`.
2. **Non-persistent `GradientTape`**: calling `tape.gradient(...)` a second time when `persistent == false` raises `GradientTapeAlreadyConsumedError`; set `persistent: true` for higher-order or multi-target differentiation.
3. **`zero_grad(set_to_none: true)` vs `false`**: `set_to_none: true` releases `$preg` slots back to the `$vmem` slab immediately; `false` zeroes existing `$preg` memory in-place.
4. **Hook ordering**: `prepend: true` inserts the hook at the front of the hook list; backward hooks on a `Module` receive `$preg` gradients in reverse topological order and may return `Some(modified_grads)` to replace them.
5. **Hybrid ML+DL `ml::` / `dl::` isolation**: `HybridPipelineRegistry` enforces `ml::*` prefixes for frozen `$std::ml` adapters and `dl::*` prefixes for differentiable `Module` stages; any key collision fails at registration with `PplMlDlCollisionError`.
6. **Inference mode vs NoGrad**: `InferenceModeGuard` disables both autograd tape recording and version-counter tracking, yielding lower overhead than `NoGradGuard`, but tensors created under `InferenceModeGuard` cannot later participate in autograd even inside `EnableGradGuard`.
7. **Higher-order gradients**: `create_graph <- true` keeps the backward graph differentiable (cost `O(ops)` extra memory); mixing it with `InferenceModeGuard` is a no-op (inference tensors cannot join a graph).
8. **`vmap` and in-place ops**: in-place mutation of a batched tensor by an unbatched one is rejected (`ERR_DL_VMAP_UNSUPPORTED_OP`), matching `torch.func` semantics; use out-of-place forms.
9. **Hook re-entrancy**: a hook that triggers `backward` on the same graph is rejected with `ERR_DL_HOOK_ERROR` (no re-entrant engine).
10. **Determinism**: with `deterministic: true` in `ComputeOptions`, backward reductions (embedding bag, `scatter_add`) use segmented reductions instead of atomics, so gradients are bit-identical run to run on the same hardware; across x86-64/ARM64/GPU they are identical only for kernels marked `portable_fp`.
11. **Meta/lazy init**: modules built under `MetaInit` have no storage; `to_empty` allocates uninitialized storage, `load_state_dict(assign <- true)` binds checkpoint tensors without a copy.

## 6.5 Worked Example — Custom `AutogradFunction` & `GradientTape` With Parametric Guard

```vetra
$import: { $std::dl; }

$cls: "ScaleAndShiftFn" implements AutogradFunction {
    $mtd: $fw($mut AutogradContext ctx, &$arr[$preg[Any]] inputs) -> $preg[Any] {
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

### 6.5.1 Per-sample gradients with `vmap(grad(...))`, `functional_call`, and a gradcheck test

```vetra
$import: { $std::dl; }

$fn: per_sample_grads(&Module model, &$pdict[str, $preg[float32]] params, &TorchTensor[float32] xs, &TorchTensor[i64] ys) -> Result[$pdict[str, $preg[float32]], DlError] {
    $fn: sample_loss(&$arr[$preg[float32]] args) -> $preg[float32] {
        $var: TorchTensor[float32] logits <- FuncTransforms::functional_call(model, params, [args[0]], false)?;
        $ret cross_entropy(logits, args[1]);
    }
    $var: Fn[$preg[float32](&$arr[$preg[float32]])] loss_fn <- sample_loss;
    $var: Fn[$arr[$preg[float32]](&$arr[$preg[float32]])] g <- FuncTransforms::grad(loss_fn, [0u], false);
    $var: Fn[$preg[float32](&$arr[$preg[float32]])] batched <- FuncTransforms::vmap(g, [Some(0), Some(0)], Some(0), "error", None);
    $ret Ok(batched([xs, ys]));        # one gradient per sample, never a Python-style loop
}

$test: "custom_fn_gradcheck" {
    $var: $arr[$preg[float64]] inputs <- [rand_preg_f64(3u, 4u), rand_preg_f64(3u, 4u)];
    assert_true(GradCheck::gradcheck(scale_and_shift_f64, &inputs, 1e-6, 1e-5, 1e-3, true, false, true, false)?);
}
```

> **NOTE (closures)**: the multi-statement loss body is defined as a `$fn` (`sample_loss`) and bound to the `Fn[...]` variable, per the lambda best practice (conventions struct,classes-and-functions Section 30.1).

### 6.5.2 Migration table (PyTorch / TensorFlow / JAX -> Vetra)

| Python | Vetra |
| :--- | :--- |
| `loss.backward()` | `loss.backward()` / `AutogradEngine::backward(&[loss], ..).$await?` |
| `torch.autograd.grad(y, x, create_graph=True)` | `AutogradEngine::grad(&[y], &[x], None, false, true, false, false).$await?` |
| `with torch.no_grad():` | `$with NoGradGuard::enter() { ... }` |
| `x.register_hook(fn)` | `x.register_hook(fn)` (`PregHandle`) |
| `torch.utils.checkpoint.checkpoint(f, x, use_reentrant=False)` | `checkpoint(f, &[x], false, true)` |
| `torch.func.vmap(torch.func.grad(f))` | `FuncTransforms::vmap(FuncTransforms::grad(f, ..), ..)` |
| `torch.func.functional_call(m, params, x)` | `FuncTransforms::functional_call(&m, &params, &[x], false)?` |
| `tf.GradientTape(persistent=True)` | `GradientTape::new(true, true)` |
| `@tf.custom_gradient` | `custom_gradient(f)` |
| `tf.stop_gradient(x)` | `stop_gradient(&x)` |
| `jax.value_and_grad(f)(params, x)` | `FuncTransforms::value_and_grad(f, [0u])(..)` |
| `y = model(x)` (PyTorch `forward`/`__call__`), `y = layer(x)` (Keras `call`), `model.apply(params, x)` (Flax/JAX) | `$var: $preg[float32] y <- model(x);` (runs the class `$fw`) |
| `model.eval()` / `model.train()` | `model.eval();` / `model.train(true);` |
| `model.fit(x, y, epochs=3)` | `model.fit_async(x, Some(y), 32u, 3u, None).$await?` |
| `nn.utils.parametrizations.orthogonal(layer)` | `Parametrize::register_parametrization(&mut layer, "weight", Orthogonal::new())?` |
| `model.to("cuda")` | `model.to(Some(TensorDevice::Gpu(0u)), None)` |

## 6.6 Performance, Platform & Test Guidance

- **Heterogeneous Silicon Mesh (`HeteroComputeCoordinator`)**: `partition_model_across_all_silicon` splits layers across CPU AVX-512/AMX, GPU TensorCores/WMMA, and MPU/NPU tiles over barrier-free `$vmem` cross-fetch without explicit host-device copies.
- **Platform Notes**: On GPU-only targets (`feature: "gpu_accel"`), `$preg` slots default to `$tier1_vram` HBM3; on CPU-only or MPU-constrained hosts, `__stackpointer__` transparently spills cold `$preg` activations to `$tier2_dram` or `$tier3_cxl`.
- **Testing & Benchmarks**:
  - **Finite-difference gradcheck**: verify custom `AutogradFunction` implementations against central finite differences (`eps = 1e-4` for `f64`, `1e-2` for `f32`) via `AutogradFunctional::vjp` / `jvp`.
  - **Gradcheck suite**: every `AutogradFunction`, `custom_gradient`, and fused kernel in the package ships a `GradCheck::gradcheck` test in `float64`; `gradgradcheck` for ops claiming second-order support.
  - **Transform identities**: `vmap(grad(f))` equals the loop of `grad(f)`; `jacfwd(f) == jacrev(f)` within `1e-6`; `hessian(f)` symmetric.
  - **Checkpoint equivalence**: `checkpoint(f)` and plain `f` give bit-identical gradients (same RNG state replay).
  - **Guardrail tests**: verify `ERR_NON_PARAMETRIC_GRAD_CONTAINER`, `ERR_PPL_NON_STATIC_CONTAINER`, `E6004`, `E6005`, and `E6006` trigger deterministically.
  - **Benchmarks** (`$bench: "dl_step" { $sweep: { mode: ["ReverseAutodiffVJP", "CheckpointedVJP", "ReversibleO1"] }; }`): measure forward+backward step latency, peak `$vmem` `$preg` allocation, and `GradientFlowAuditor::mean_gradient_snr` across `ReverseAutodiffVJP`, `CheckpointedVJP`, and `ReversibleO1`.
- **Cross-links**: [`std-dl-layers-functional-library.md`](std-dl-layers-functional-library.md), [`std-dl-optimizers-schedules-library.md`](std-dl-optimizers-schedules-library.md), [`std-dl-data-amp-distributions-library.md`](std-dl-data-amp-distributions-library.md), [`std-dl-distributed-compiler-deploy-library.md`](std-dl-distributed-compiler-deploy-library.md), [`std-dl-domains-vision-text-audio-library.md`](std-dl-domains-vision-text-audio-library.md).


## Additional source libraries: deep learning (add-only mapping rows)

Libraries of the same function that were not yet named in this document. Each maps to the existing public names of this module family; no new module is created.

| Source library | What it does | Vetra equivalent |
| :--- | :--- | :--- |
| `equinox` | neural networks as pytrees on jax | layers of the dl layers module (modules as values) |
| `haiku` | neural network modules for jax | layers module |
| `fastai` | high level training api | training module (learner, callbacks) |
| `torch-geometric` | graph neural networks | graph layers of the dl layers module with the graphs modules |
| `monai` | medical imaging pipelines | vision domain module (transforms, networks) |
| `timm` | collection of vision backbones | vision domain module (model zoo entries) |
| `ultralytics` | object detection models | vision domain module (detection heads) |
| `kornia` | differentiable image operations | vision domain module (augmentation and geometry ops) |
| `captum` | attribution methods for models | interpretability hooks of the training module (gradients, integrated gradients) |


## Additional source libraries: gpu arrays (add-only mapping rows)

Libraries of the same function that were not yet named in this document. Each maps to the existing public names of this module family; no new module is created.

| Source library | What it does | Vetra equivalent |
| :--- | :--- | :--- |
| `jaxlib` | compiled backend of jax | device array and compile paths of the dl distributed compiler deploy module |
