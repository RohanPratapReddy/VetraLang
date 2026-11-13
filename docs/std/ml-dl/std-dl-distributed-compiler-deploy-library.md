# DL PACKAGE MEMBER: DISTRIBUTED TRAINING, COMPILE/FX/EXPORT, QUANTIZATION & DEPLOYMENT ($std::dl::distributed, compile, ao, deploy)

- **NOTE**: Member #5 of the **`std-dl`** Standard Library Package ([`std-dl-library.md`](std-dl-library.md), `$default` scope). Coordinates [`CollectiveCommBackend`](../core/std-concurrency-library.md), [`ModelCheckpointIo`](../file/std-file-sqlite-hdf5-binary-library.md), and Vetra's anti-OOM / anti-`cpufull` / anti-`gpufull` backend runtime (`__stackpointer__`, `__addr_trans_table__`, `__addr_ref_table__`, [`$tc`](../../engines/execution-engine.md)).
- **NOTE**: Distributed parameters and gradient reductions operate natively over **`$pshard`** (`DTensor` / `FSDP FlatParameter` / `MirroredVariable`), **`$preg`** gradient buckets, and **`$pbuf`** state buffers. Logical `$vmem` tensor addresses remain **100% invariant** while **CPU cores, GPU SMs, and MPU/NPU tiles execute simultaneously** with barrier-free `$vmem` cross-fetch (`GPU↔CPU DDR5`, `CPU↔GPU VRAM`, `MPU↔DRAM/VRAM`), `KVCacheTierRouter` + [`__vetragot__`](../../conventions/dunder-variables-and-special-identifiers.md) deduplicate shared KV-cache prefixes/base model replicas into 1 physical `Origin` + compact per-tenant `±delta`, and `__stackpointer__` + `$tc` stream shards across `VRAM ↔ DRAM ↔ ZRAM ↔ Storage`.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax (`__xxx`) is strictly forbidden.

---

# 1. DISTRIBUTED TRAINING (`torch.distributed` / `DDP` / `FSDP` / `TP` / `PP` & `tf.distribute`)

```vetra
$enum: ShardingStrategy  { FULL_SHARD, SHARD_GRAD_OP, NO_SHARD, HYBRID_SHARD, HYBRID_SHARD_ZERO2 }
$enum: TensorPlacement   { Replicate, Partial, ShardDim0, ShardDim1, ShardDimN }

$cls: "DeviceMesh" {
    $field: str device_type; $field: $arr[usize] mesh_shape; $field: $arr[str] mesh_dim_names;
    $mtd: "init_device_mesh"(str device_type, &$arr[usize] mesh_shape, Option[$arr[str]] mesh_dim_names <- None) -> DeviceMesh;
    $mtd: "get_rank"($self_ref) -> i32;
    $mtd: "get_local_rank"($self_ref, i32 mesh_dim <- 0) -> i32;
}

$cls: "DTensorOps" {
    $mtd: "distribute_tensor"(&$param[float32] tensor, &DeviceMesh device_mesh, &$arr[TensorPlacement] placements) -> $pshard[float32];
    $mtd: "distribute_module"(Module module, &DeviceMesh device_mesh, Fn[void(&mut Module, &DeviceMesh)] partition_fn) -> Module;
}

$cls: "DistributedDataParallel" {
    # All-reduces $preg gradient buckets across ranks and broadcasts $pbuf buffers automatically
    $field: Module module; $field: $arr[u32] device_ids; $field: bool find_unused_parameters;
    $mtd: "new"(Module module, Option[$arr[u32]] device_ids <- None, usize bucket_cap_mb <- 25u, bool find_unused_parameters <- false) -> DistributedDataParallel;
    $mtd: "no_sync"($self_ref) -> void;
}

$cls: "FullyShardedDataParallel" {
    # Shards $param/$preg/$pbuf into FlatParameter $pshard shards with all-gather & reduce-scatter
    $field: ShardingStrategy sharding_strategy;
    $mtd: "new"(Module module, ShardingStrategy sharding_strategy <- ShardingStrategy::FULL_SHARD, bool cpu_offload <- false, bool use_orig_params <- true) -> FullyShardedDataParallel;
    $static $method: "fully_shard"($mut Module module, &DeviceMesh mesh, bool reshard_after_forward <- true) -> void; # FSDP2 per-parameter $pshard API
}

# Distributed Process Groups, Placements & Parallel Styles
$cls: "ProcessGroupOps" {
    $static $method: "init_process_group"(str backend <- "nccl", Option[str] init_method <- None, i64 world_size <- -1, i64 rank <- -1, u64 timeout_sec <- 1800u) -> void;
    $static $method: "destroy_process_group"() -> void;
    $static $method: "get_rank"() -> i64;
    $static $method: "get_world_size"() -> i64;
    $static $method: "new_group"(&$arr[i64] ranks, str backend <- "nccl") -> Any;
    $static $method: "barrier"(Option[Any] group <- None) -> void;
    $static $method: "all_reduce"(TorchTensor[Any] tensor, str op <- "sum", Option[Any] group <- None) -> TorchTensor[Any];
    $static $method: "all_gather"(&$arr[TorchTensor[Any]] tensor_list, TorchTensor[Any] tensor, Option[Any] group <- None) -> void;
    $static $method: "reduce_scatter"(TorchTensor[Any] output, &$arr[TorchTensor[Any]] input_list, str op <- "sum", Option[Any] group <- None) -> void;
    $static $method: "broadcast"(TorchTensor[Any] tensor, i64 src <- 0, Option[Any] group <- None) -> TorchTensor[Any];
    $static $method: "send"(TorchTensor[Any] tensor, i64 dst, i64 tag <- 0) -> void;
    $static $method: "recv"(TorchTensor[Any] tensor, i64 src, i64 tag <- 0) -> TorchTensor[Any];
}

$cls: "Placement" {
    $field: str kind; # "replicate", "shard", "partial"
    $mtd: "is_shard"($self_ref) -> bool;
    $mtd: "is_replicate"($self_ref) -> bool;
    $mtd: "is_partial"($self_ref) -> bool;
}
$cls: "Replicate" { $mtd: "new"() -> Replicate; $mtd: "as_placement"($self_ref) -> Placement; }
$cls: "Shard"     { $field: i64 dim; $mtd: "new"(i64 dim <- 0) -> Shard; $mtd: "as_placement"($self_ref) -> Placement; }
$cls: "Partial"   { $field: str reduce_op; $mtd: "new"(str reduce_op <- "sum") -> Partial; $mtd: "as_placement"($self_ref) -> Placement; }

$cls: "ParallelStyle"        { $field: str style_name; $mtd: "apply"($self_ref, Module module, &DeviceMesh device_mesh) -> Module; }
$cls: "ColwiseParallel"      { $mtd: "new"(Option[Placement] input_layouts <- None, Option[Placement] output_layouts <- None, bool use_local_output <- true) -> ColwiseParallel; $mtd: "as_style"($self_ref) -> ParallelStyle; }
$cls: "RowwiseParallel"      { $mtd: "new"(Option[Placement] input_layouts <- None, Option[Placement] output_layouts <- None, bool use_local_output <- true) -> RowwiseParallel; $mtd: "as_style"($self_ref) -> ParallelStyle; }
$cls: "SequenceParallel"     { $mtd: "new"(i64 sequence_dim <- 1, bool use_local_output <- false) -> SequenceParallel; $mtd: "as_style"($self_ref) -> ParallelStyle; }
$cls: "PrepareModuleInput"   { $mtd: "new"(&$arr[Placement] input_layouts, &$arr[Placement] desired_input_layouts, bool use_local_output <- false) -> PrepareModuleInput; $mtd: "as_style"($self_ref) -> ParallelStyle; }
$cls: "PrepareModuleOutput"  { $mtd: "new"(&$arr[Placement] output_layouts, &$arr[Placement] desired_output_layouts, bool use_local_output <- true) -> PrepareModuleOutput; $mtd: "as_style"($self_ref) -> ParallelStyle; }

$cls: "TensorParallelOps" {
    $static $method: "parallelize_module"(Module module, &DeviceMesh tp_mesh, &$dict parallelize_plan) -> Module;
}

# Explicit Pipeline-Parallel $ppl Schedules (torch.distributed.pipelining + Vetra $ppl / $parampipeline runtime)
# Every non-parametric container inside a $ppl stage is forced-$static so backward microbatch gradients are never severed.
$cls: "PipelineStage" {
    $field: usize stage_index; $field: usize num_stages; $field: usize chunks;
    $mtd: "new"(Module submodule, usize stage_index, usize num_stages, &DeviceMesh pp_mesh, str input_args_shape <- "") -> PipelineStage;
    $mtd: "submod"($self_ref) -> Module;
    $mtd: "is_first"($self_ref) -> bool;
    $mtd: "is_last"($self_ref) -> bool;
}
$cls: "ScheduleGPipe" {
    $mtd: "new"(PipelineStage stage, usize n_microbatches, Option[Fn[$preg[float32]($preg[float32], $preg[float32])]] loss_fn <- None) -> ScheduleGPipe;
    $mtd: "step"($mut self, &$arr[TorchTensor[Any]] args, Option[TorchTensor[Any]] target <- None) -> Option[TorchTensor[Any]];
}
$cls: "Schedule1F1B" {
    $mtd: "new"(PipelineStage stage, usize n_microbatches, Option[Fn[$preg[float32]($preg[float32], $preg[float32])]] loss_fn <- None) -> Schedule1F1B;
    $mtd: "step"($mut self, &$arr[TorchTensor[Any]] args, Option[TorchTensor[Any]] target <- None) -> Option[TorchTensor[Any]];
}
$cls: "ScheduleInterleaved1F1B" {
    $mtd: "new"(&$arr[PipelineStage] stages, usize n_microbatches, Option[Fn[$preg[float32]($preg[float32], $preg[float32])]] loss_fn <- None) -> ScheduleInterleaved1F1B;
    $mtd: "step"($mut self, &$arr[TorchTensor[Any]] args, Option[TorchTensor[Any]] target <- None) -> Option[TorchTensor[Any]];
}
$cls: "ScheduleLoopedBFS" {
    $mtd: "new"(&$arr[PipelineStage] stages, usize n_microbatches, Option[Fn[$preg[float32]($preg[float32], $preg[float32])]] loss_fn <- None) -> ScheduleLoopedBFS;
    $mtd: "step"($mut self, &$arr[TorchTensor[Any]] args, Option[TorchTensor[Any]] target <- None) -> Option[TorchTensor[Any]];
}
$cls: "ScheduleZBVZeroBubble" {
    $mtd: "new"(&$arr[PipelineStage] stages, usize n_microbatches, Option[Fn[$preg[float32]($preg[float32], $preg[float32])]] loss_fn <- None) -> ScheduleZBVZeroBubble;
    $mtd: "step"($mut self, &$arr[TorchTensor[Any]] args, Option[TorchTensor[Any]] target <- None) -> Option[TorchTensor[Any]];
}

$cls: "PipelineParallelOps" {
    $static $method: "pipeline_stage"(Module submodule, usize stage_index, usize num_stages, &DeviceMesh pp_mesh) -> PipelineStage;
    $static $method: "step_schedule"(Any schedule, &$arr[TorchTensor[Any]] microbatches) -> TorchTensor[Any];
    $static $method: "bind_parampipeline"(&$ppl[Any] pipeline_container, str schedule_kind <- "1F1B", usize microbatches <- 4u) -> Schedule1F1B;
}

# RPC & Distributed Autograd Optimizer (torch.distributed.rpc & torch.distributed.optim)
$cls: "RpcBackend" {
    $static $method: "init_rpc"(str name, i64 rank, i64 world_size) -> void;
    $static $method: "rpc_sync"(str to, str func_name, &$arr[Any] args) -> Any;
    $static $method: "rpc_async"(str to, str func_name, &$arr[Any] args) -> Any;
    $static $method: "shutdown"(bool graceful <- true) -> void;
}
$cls: "DistributedOptimizer" {
    $mtd: "new"(str optimizer_class, &$arr[Any] params_rref, float64 lr <- 0.001) -> DistributedOptimizer;
    $mtd: "step"($mut self, i64 context_id) -> void;
}

$cls: "ZeroRedundancyOptimizer" {
    $mtd: "new"(&$plist[$pshard[float32]] params, str optimizer_class <- "AdamW", float64 lr <- 1e-3) -> ZeroRedundancyOptimizer;
}

# TensorFlow Distribution Strategies ($std::dl::tf_distribute)
$trait: DistributionStrategy {
    $fn:"scope"($self_ref) -> void;
    $fn:"run"($self_ref, Fn[Any()] step_fn, &$arr[Any] args) -> Any;
    $fn:"reduce"($self_ref, ReduceOp op, Any value, Option[str] axis <- None) -> Any;
    $fn:"experimental_distribute_dataset"($self_ref, TfDataset[Any] dataset) -> TfDataset[Any];
}
$cls: "MirroredStrategy"            { $mtd: "new"(Option[$arr[str]] devices <- None, str cross_device_ops <- "nccl") -> MirroredStrategy; }
$cls: "MultiWorkerMirroredStrategy" { $mtd: "new"(str communication <- "AUTO") -> MultiWorkerMirroredStrategy; }
$cls: "TPUStrategy"                 { $mtd: "new"(str tpu_resolver_addr <- "") -> TPUStrategy; }
$cls: "ParameterServerStrategy"     { $mtd: "new"(usize num_ps <- 1u) -> ParameterServerStrategy; }
$cls: "CentralStorageStrategy"      { $mtd: "new"(Option[$arr[str]] compute_devices <- None) -> CentralStorageStrategy; }
$cls: "OneDeviceStrategy"           { $mtd: "new"(str device <- "/gpu:0") -> OneDeviceStrategy; }
```

---

# 2. GRAPH CAPTURE, COMPILATION (`torch.compile` / `fx` / `export` / `jit` & XLA), QUANTIZATION & DEPLOYMENT

```vetra
$struct: DlCompileConfig  { str mode <- "default"; bool fullgraph <- false; bool dynamic <- false; str backend <- "inductor"; }
$struct: DynamicDim       { str name; Option[i64] min <- None; Option[i64] max <- None; }

$cls: "DlCompiler" {
    $mtd: "torch_compile"(Module model, &DlCompileConfig config) -> Module;
    $mtd: "tf_function_xla"(Fn[Any(&$arr[TorchTensor[Any]])] func, bool jit_compile <- true) -> ConcreteFunction;
}

$cls: "CUDAGraph" {
    $mtd: "new"(bool keep_graph <- false) -> CUDAGraph;
    $mtd: "capture_begin"($mut self) -> void;
    $mtd: "capture_end"($mut self) -> void;
    $mtd: "replay"($self_ref) -> void;
}

$cls: "FxNode"        { $field: str op; $field: str name; $field: Any target; }
$cls: "FxGraph"       { $field: $list[FxNode] nodes; $mtd: "lint"($self_ref) -> void; $mtd: "eliminate_dead_code"($mut self) -> bool; }
$cls: "FxGraphModule" { $field: FxGraph graph; $mtd: "recompile"($mut self) -> void; $mtd: "print_readable"($self_ref) -> str; }
$cls: "FxTracer"      { $mtd: "symbolic_trace"(Module root) -> FxGraphModule; }
$cls: "FxInterpreter" { $mtd: "new"(FxGraphModule module) -> FxInterpreter; $mtd: "run"($mut self, &$arr[TorchTensor[Any]] args) -> Any; }

$cls: "ExportedProgram" {
    $field: FxGraphModule graph_module; $field: $pdict[str, Any] state_dict;
    $static $method: "export_model"(Module mod, &$arr[TorchTensor[Any]] args, Option[$dict] dynamic_shapes <- None) -> ExportedProgram;
    $mtd: "run_decompositions"($self_ref) -> ExportedProgram;
}

$cls: "TorchScriptModule" {
    $static $method: "script"(Module obj) -> TorchScriptModule;
    $static $method: "trace"(Module func, &$arr[TorchTensor[Any]] example_inputs) -> TorchScriptModule;
    $mtd: "freeze"($self_ref) -> TorchScriptModule;
    $mtd: "optimize_for_inference"($self_ref) -> TorchScriptModule;
    $mtd: "save"($self_ref, str path) -> void;
}

# FX Graph Transformation & Export Dynamic Dimensions
$cls: "ExportDynamicDim" {
    $field: str name; $field: i64 min_val; $field: i64 max_val;
    $mtd: "new"(str name, i64 min_val <- 0, i64 max_val <- 2147483647) -> ExportDynamicDim;
    $static $method: "auto"(i64 min_val <- 0, i64 max_val <- 2147483647) -> ExportDynamicDim;
}

$cls: "FxSubgraphRewriter" {
    $mtd: "replace_pattern"(FxGraphModule gm, FxGraphModule pattern, FxGraphModule replacement) -> FxGraphModule;
    $mtd: "eliminate_dead_code"(FxGraphModule gm) -> FxGraphModule;
    $mtd: "fuse_conv_bn"(FxGraphModule gm) -> FxGraphModule;
}

# Quantization (torch.ao.quantization PTQ/QAT/PT2E using $pbuf min/max observers & $param weights; for torchao, bitsandbytes, AutoAWQ, AutoGPTQ, ExLlamaV2, GGUF, PEFT/QLoRA, Optimum/Quanto, Intel Neural Compressor, NVIDIA ModelOpt & ORT Quantization, see std-quantization-compression-library.md)
$cls: "QuantStub"                 { $mtd: "new"(Option[QConfig] qconfig <- None) -> QuantStub; $mtd: "forward"($self_ref, TorchTensor[float32] x) -> TorchTensor[float32]; }
$cls: "DeQuantStub"               { $mtd: "new"() -> DeQuantStub; $mtd: "forward"($self_ref, TorchTensor[Any] x) -> TorchTensor[float32]; }
$cls: "FakeQuantize"              { $field: $pbuf[float32] scale; $field: $pbuf[i32] zero_point; $mtd: "new"(i64 quant_min <- 0, i64 quant_max <- 255, str observer_kind <- "minmax") -> FakeQuantize; $mtd: "forward"($self_ref, TorchTensor[float32] x) -> TorchTensor[float32]; }
$cls: "MinMaxObserver"            { $field: $pbuf[float32] min_val; $field: $pbuf[float32] max_val; $mtd: "new"(str dtype <- "quint8", str qscheme <- "per_tensor_affine") -> MinMaxObserver; $mtd: "calculate_qparams"($self_ref) -> $tuple[float32, i32]; }
$cls: "MovingAverageMinMaxObserver" { $field: $pbuf[float32] min_val; $field: $pbuf[float32] max_val; $mtd: "new"(float64 averaging_constant <- 0.01, str dtype <- "quint8") -> MovingAverageMinMaxObserver; $mtd: "calculate_qparams"($self_ref) -> $tuple[float32, i32]; }
$cls: "PerChannelMinMaxObserver"  { $field: $pbuf[float32] min_vals; $field: $pbuf[float32] max_vals; $mtd: "new"(i64 ch_axis <- 0, str dtype <- "qint8") -> PerChannelMinMaxObserver; $mtd: "calculate_qparams"($self_ref) -> $tuple[TorchTensor[float32], TorchTensor[i32]]; }
$cls: "HistogramObserver"         { $field: $pbuf[float32] histogram; $mtd: "new"(usize bins <- 2048u, str dtype <- "quint8") -> HistogramObserver; $mtd: "calculate_qparams"($self_ref) -> $tuple[float32, i32]; }
$cls: "PlaceholderObserver"       { $mtd: "new"(str dtype <- "float32") -> PlaceholderObserver; }

$struct: QConfig { str activation_observer <- "histogram"; str weight_observer <- "per_channel_minmax"; bool qat_fake_quant <- false; }

$cls: "AoQuantization" {
    $mtd: "quantize_dynamic"(Module model, &$arr[str] qconfig_spec_layers, TensorDType dtype <- TensorDType::QInt8) -> Module;
    $mtd: "fuse_modules"(Module model, &$arr[$arr[str]] modules_to_fuse) -> Module;
    $mtd: "prepare"(Module model, &QConfig qconfig) -> Module;
    $mtd: "prepare_qat"(Module model, &QConfig qconfig) -> Module;
    $mtd: "convert"(Module model) -> Module;
    $mtd: "prepare_pt2e"(FxGraphModule model, str quantizer <- "XNNPACKQuantizer") -> FxGraphModule;
    $mtd: "convert_pt2e"(FxGraphModule model) -> FxGraphModule;
}

# ONNX, TF SavedModel & TFLite Edge Deployment
$cls: "OnnxExporter" {
    $mtd: "export"(Module model, &$arr[TorchTensor[Any]] args, str f, u32 opset_version <- 18u, bool dynamo <- true, Option[$dict] dynamic_axes <- None) -> Result[void, DlError];
}

$cls: "SavedModelExporter" {
    $mtd: "save"(TfModule obj, str export_dir, Option[$dict] signatures <- None) -> Result[void, DlError];
    $mtd: "load"(str export_dir) -> TfModule;
}

$enum: TFLiteOpt { DEFAULT, OPTIMIZE_FOR_SIZE, OPTIMIZE_FOR_LATENCY }
$cls: "TFLiteDelegate" {
    $field: str delegate_kind; # "gpu", "nnapi", "xnnpack", "coreml", "hexagon"
    $mtd: "new"(str delegate_kind <- "xnnpack", &$dict options <- {}) -> TFLiteDelegate;
    $mtd: "apply_to_interpreter"($self_ref, TFLiteInterpreter interpreter) -> TFLiteInterpreter;
}
$cls: "TFLiteConverter" {
    $static $method: "from_keras_model"(KerasModel model) -> TFLiteConverter;
    $static $method: "from_saved_model"(str saved_model_dir) -> TFLiteConverter;
    $mtd: "set_optimizations"($mut self, &$arr[TFLiteOpt] opts) -> &mut Self;
    $mtd: "set_representative_dataset"($mut self, Fn[$iter[$arr[TorchTensor[float32]]]()] rep_gen) -> &mut Self;
    $mtd: "convert"($self_ref) -> Result[$buf[u8], DlError];
}

$cls: "TFLiteInterpreter" {
    $mtd: "new"(&$buf[u8] model_content) -> TFLiteInterpreter;
    $mtd: "allocate_tensors"($mut self) -> void;
    $mtd: "set_tensor"($mut self, i32 tensor_index, &TorchTensor[Any] value) -> void;
    $mtd: "invoke"($mut self) -> void;
    $mtd: "get_tensor"($self_ref, i32 tensor_index) -> TorchTensor[Any];
}

# Heavy-Parameter Elastic Offload & Paged KV-Cache Routing (Anti-OOM / Anti-gpufull / Anti-cpufull)
$struct: ElasticModelOffloadPolicy {
    bool keep_logical_vmem_invariant <- true;
    float64 gpu_high_watermark <- 0.85;
    float64 cpu_high_watermark <- 0.85;
    bool allow_cpu_gpu_kernel_spill <- true;
    bool allow_nvme_storage_paging <- true;
}

$cls: "KVCacheTierRouter" {
    $field: ElasticModelOffloadPolicy policy;
    $mtd: "new"(ElasticModelOffloadPolicy policy <- ElasticModelOffloadPolicy {}) -> KVCacheTierRouter;
    $mtd: "pin_hot_kv_window"($mut self, u64 seq_id, u64 token_start, u64 token_end) -> void;
    $mtd: "evict_and_spill_cold_blocks"($mut self, u64 target_free_vram_bytes) -> u64;
    $mtd: "reroute_prefill_to_cpu_or_gpu"($mut self, u64 seq_id, str target_compute <- "auto") -> str;
}

$cls: "HeteroMeshPartitioner" {
    # Simultaneously schedules heavy model ops across CPU (AMX/AVX-512) + GPU (TensorCores) + MPU/NPU tiles with zero $vmem copy barriers
    $field: bool enable_simultaneous_cpu_gpu_mpu;
    $field: bool zero_barrier_cross_fetch;
    $mtd: "new"(bool enable_simultaneous_cpu_gpu_mpu <- true, bool zero_barrier_cross_fetch <- true) -> HeteroMeshPartitioner;
    $mtd: "partition_layers_and_experts"($mut self, Module model, float64 cpu_pct <- 0.20, float64 gpu_pct <- 0.60, float64 mpu_pct <- 0.20) -> void;
    $mtd: "enable_direct_cross_tier_fetch"($mut self, bool gpu_reads_cpu_dram <- true, bool cpu_reads_gpu_vram <- true) -> void;
}

# DDP/FSDP Communication Hooks & FX/Compiler Pass Hooks ($std::hooks)
$cls: "DistributedCommHooks" {
    $mtd: "register_comm_hook"($mut self, &mut DistributedDataParallel ddp, Any state, Fn[Any(Any, Any)] hook) -> RemovableHandle;
    $mtd: "fp16_compress_hook"(Any state, Any bucket) -> Any;
    $mtd: "bf16_compress_hook"(Any state, Any bucket) -> Any;
    $mtd: "powerSGD_comm_hook"(Any state, Any bucket) -> Any;
    $mtd: "register_fx_pass_hook"($mut self, str pass_name, Fn[void(&FxGraphModule)] hook) -> RemovableHandle;
}

$export: {
    ShardingStrategy, TensorPlacement, DeviceMesh, DTensorOps, DistributedDataParallel,
    FullyShardedDataParallel, ProcessGroupOps, Placement, Replicate, Shard, Partial,
    ParallelStyle, ColwiseParallel, RowwiseParallel, SequenceParallel, PrepareModuleInput, PrepareModuleOutput,
    TensorParallelOps, PipelineStage, ScheduleGPipe, Schedule1F1B, ScheduleInterleaved1F1B,
    ScheduleLoopedBFS, ScheduleZBVZeroBubble, PipelineParallelOps, RpcBackend, DistributedOptimizer,
    ZeroRedundancyOptimizer, DistributionStrategy, MirroredStrategy, MultiWorkerMirroredStrategy,
    TPUStrategy, ParameterServerStrategy, CentralStorageStrategy, OneDeviceStrategy,
    DlCompileConfig, DynamicDim, ExportDynamicDim, DlCompiler, CUDAGraph, FxNode, FxGraph, FxGraphModule,
    FxTracer, FxInterpreter, FxSubgraphRewriter, ExportedProgram, TorchScriptModule,
    QuantStub, DeQuantStub, FakeQuantize, MinMaxObserver, MovingAverageMinMaxObserver,
    PerChannelMinMaxObserver, HistogramObserver, PlaceholderObserver, QConfig, AoQuantization,
    OnnxExporter, SavedModelExporter, TFLiteOpt, TFLiteDelegate, TFLiteConverter, TFLiteInterpreter,
    ElasticModelOffloadPolicy, KVCacheTierRouter, HeteroMeshPartitioner, DistributedCommHooks
};
```

---

# 3. REFERENCE ADDENDUM: API CONTRACTS, PARITY MAP, EDGE CASES & TEST GUIDANCE

## 3.1 Cross-Language Parity Map

| Capability | C / C++ (c10d / TensorRT / ORT) | Python (PyTorch / TF) | Rust (`burn` / `ort`) | Java (DJL / ONNX Java) | Vetra `$std::dl::distributed` / `compile` / `deploy` |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Data & Sharded Parallel | `c10d::ProcessGroup`, NCCL | `DDP`, `FSDP`, `fully_shard`, `DTensor` | `burn::train` multi-GPU | `ParallelWrapper` | `DistributedDataParallel`, `FullyShardedDataParallel`, `DTensorOps`, `ZeroRedundancyOptimizer` |
| Tensor & Pipeline Parallel | Megatron-LM | `parallelize_module`, `Schedule1F1B`, `ScheduleZBVZeroBubble` | custom | custom | `ColwiseParallel`, `RowwiseParallel`, `SequenceParallel`, `PipelineStage`, `Schedule*` |
| Graph capture & compile | TorchInductor / XLA / CUDA Graphs | `torch.compile`, `torch.fx`, `torch.export`, `tf.function(jit_compile=True)` | `burn-jit` | `SavedModelBundle` | `DlCompiler`, `CUDAGraph`, `FxTracer`, `ExportedProgram`, `TorchScriptModule` |
| PTQ / QAT / PT2E | `torch::ao`, TensorRT INT8 | `torch.ao.quantization`, `prepare_pt2e` | custom | ORT quantization | `AoQuantization`, `FakeQuantize`, `MinMaxObserver`..`HistogramObserver` |
| Edge & interchange export | `onnxruntime`, `tflite` C++ | `torch.onnx.export`, `tf.saved_model`, `TFLiteConverter` | `ort`, `tract` | `OrtSession`, `SavedModel` | `OnnxExporter`, `SavedModelExporter`, `TFLiteConverter`, `TFLiteInterpreter` |

## 3.2 Contract Matrix

| Component | Complexity / Comm Volume | Memory Ownership (`$vmem`) | Thread-Safety | Primary Errors |
| :--- | :--- | :--- | :--- | :--- |
| `DistributedDataParallel` | `2(N-1)/N · P` ring all-reduce per step | Replicated `$param` + bucketed `$preg` | One process/rank per GPU; `no_sync()` skips collective | `DlError` |
| `FullyShardedDataParallel` (`fully_shard`) | `3P · (N-1)/N` (all-gather + reduce-scatter) | `$pshard` local shard (`1/N` `$param`); temporary unshard in `$preg` | Rank-synchronized; `reshard_after_forward` frees gathered weights | `DlError` |
| `Schedule1F1B` / `ScheduleZBVZeroBubble` | `O(microbatches + stages)` | Stage-local `$param` + `$static` non-`$p*` captures in `$ppl` | Rank-synchronized send/recv across `pp_mesh` | `PplStaticViolationError` |
| `CUDAGraph::capture_begin` / `replay` | `O(ops)` capture; `O(1)` host launch on replay | Static `$vmem` addresses required during capture | Single stream; no dynamic allocation inside capture | `DlError` |
| `ExportedProgram::export_model` | `O(graph_nodes)` | Bundles `FxGraphModule` + `$pdict` `state_dict` | Pure export; model should be in `eval()` | `DlError` |
| `OnnxExporter::export` / `TFLiteConverter::convert` | `O(graph_nodes + weights)` | Serializes weights to disk or `$buf[u8]` | Exclusive read of model | `DlError` |
| `KVCacheTierRouter` | `O(blocks)` | Deduplicates prefix blocks via `__vetragot__` `Origin ± delta` | Lock-free EBR read; `$mut` on eviction/spill | `E8309`–`E8314` (tier faults) |

## 3.3 Edge Cases & Collective Semantics

1. **`ProcessGroupOps::init_process_group` & cleanup**: every rank must call `init_process_group` with matching `world_size` and distinct `rank` before collectives; always call `destroy_process_group()` before exit to avoid NCCL/TCP hangs.
2. **Deadlocks in `DDP` (`find_unused_parameters`)**: if conditional control flow skips a `$param` during `forward()`, `DDP` with `find_unused_parameters: false` hangs waiting for its gradient bucket; set `find_unused_parameters: true` only when branches are genuinely dynamic.
3. **`CUDAGraph` address invariance**: `__stackpointer__` must not relocate buffers captured inside a `CUDAGraph` region; pin the graph's `$vmem` arena before `capture_begin()`.
4. **`ExportDynamicDim` bounds**: `ExportedProgram::export_model` enforces `min_val <= dim <= max_val` at runtime; `0/1` specialization occurs automatically if `min_val == max_val == 1`.
5. **TFLite integer quantization**: `TFLiteConverter::convert` with `OPTIMIZE_FOR_SIZE` and a `set_representative_dataset` generator calibrates activation ranges; omitting the representative dataset falls back to dynamic-range (weights-only) quantization.
6. **Elastic KV-cache spill (`KVCacheTierRouter`)**: when `gpu_high_watermark` (`0.85`) is exceeded, cold KV blocks spill to `$tier2_dram` or `$tier5_storage` without changing logical `$vmem` pointers.

## 3.4 Worked Example — 2D Mesh (`FSDP2` + `TP`) & `ExportedProgram` / `OnnxExporter`

```vetra
$import: { $std::dl; }

$fn: train_fsdp_and_export($mut Module model, &TorchTensor[float32] sample_x) -> Result[void, DlError] {
    ProcessGroupOps::init_process_group("nccl", None, -1, -1, 1800u);
    $var: DeviceMesh mesh <- DeviceMesh::init_device_mesh("cuda", [2u, 4u], Some(["dp", "tp"]));

    # Apply FSDP2 per-parameter $pshard sharding across the mesh
    FullyShardedDataParallel::fully_shard(&mut model, &mesh, true);

    # Compile with Inductor + fullgraph
    $var: DlCompileConfig cfg <- DlCompileConfig { mode: "max-autotune", fullgraph: true, dynamic: false, backend: "inductor" };
    $var: Module compiled <- DlCompiler::torch_compile(model, &cfg);

    compiled.eval();
    $var: ExportedProgram ep <- ExportedProgram::export_model(compiled, [sample_x], None);
    OnnxExporter::export(compiled, [sample_x], "artifacts/model.onnx", 18u, true, None)?;
    ProcessGroupOps::destroy_process_group();
    $ret Ok(());
}
```

## 3.5 Performance, Platform & Test Guidance

- **Collective Compression**: attach `DistributedCommHooks::bf16_compress_hook` or `powerSGD_comm_hook` on bandwidth-bound Ethernet/PCIe clusters to cut all-reduce traffic by 2×–16×.
- **Testing & Benchmarks**:
  - **Multi-rank equivalence**: assert single-GPU loss/gradients match 2-rank and 4-rank `DDP` / `FSDP` within `1e-5` (`f32`) when seeded identically.
  - **Export numerical parity**: compare `ExportedProgram`, `OnnxExporter`, and `TFLiteInterpreter` outputs against eager `Module::forward` across dynamic batch sizes.
  - **Benchmarks**: measure scaling efficiency (`tokens/s` across 1..8 GPUs), `CUDAGraph` replay speedup on small-batch inference, and `KVCacheTierRouter` spill/recall latency.
- **Cross-links**: [`std-dl-library.md`](std-dl-library.md), [`std-quantization-compression-library.md`](std-quantization-compression-library.md), [`std-model-format-and-serialization-library.md`](std-model-format-and-serialization-library.md).

