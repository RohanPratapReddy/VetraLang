# DL PACKAGE MEMBER: DISTRIBUTED TRAINING, COMPILE/FX/EXPORT, QUANTIZATION & DEPLOYMENT ($std::dl::distributed, compile, ao, deploy)

- **NOTE (forward pass and eval mode, R3)**: the forward pass of every model class, layer, transform and `$pl`/`$ppl` stage in this document is the `$fw` special method, invoked as the direct object call `obj(x)` (never `obj.forward(x)`); the evaluation mode switch is `$eval` / `.eval()` (counterpart `train()`). Normative definition: [`std-dl-library.md` Sections 3.2 and 3.3](std-dl-library.md).
- **NOTE**: Member #5 of the **`std-dl`** Standard Library Package ([`std-dl-library.md`](std-dl-library.md), `$default` scope). Coordinates [`CollectiveCommBackend`](../core/std-concurrency-library.md), [`ModelCheckpointIo`](../file/std-file-sqlite-hdf5-binary-library.md), and Vetra's anti-OOM / anti-`cpufull` / anti-`gpufull` backend runtime (`__stackpointer__`, `__addr_trans_table__`, `__addr_ref_table__`, [`$tc`](../../engines/execution-engine.md)).
- **NOTE**: Distributed parameters and gradient reductions operate natively over **`$pshard`** (`DTensor` / `FSDP FlatParameter` / `MirroredVariable`), **`$preg`** gradient buckets, and **`$pbuf`** state buffers. Logical `$vmem` tensor addresses remain **100% invariant** while **CPU cores, GPU SMs, and MPU/NPU tiles execute simultaneously** with barrier-free `$vmem` cross-fetch (`GPU↔CPU DDR5`, `CPU↔GPU VRAM`, `MPU↔DRAM/VRAM`), `KVCacheTierRouter` + [`__vetragot__`](../../conventions/dunder-variables-and-special-identifiers.md) deduplicate shared KV-cache prefixes/base model replicas into 1 physical `Origin` + compact per-tenant `±delta`, and the engine's stack-pointer relocator + `$tc` stream shards across `$tier1_vram ↔ $tier2_dram ↔ $tier4_zram ↔ $tier5_storage`.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax (`__xxx`) is strictly forbidden.

- **NOTE (round 2)**: this member is specified against the hyper-async runtime. Every collective, RPC, export and compile entry point below is **ASYNC** unless Section 0.1 says otherwise: the printed `-> R` is shorthand for the effective type `$handle[Result[R, DlDistError]]` (`$await (h)` yields `Result[R, DlDistError]`; a routine that does not need the value yet simply keeps the handle). Methods carry no explicit receiver parameter; the instance is reached through `$cslf` in bodies. Where the NOTE above names engine internals (`__vetragot__`, `__stackpointer__`) they are *engine-owned* mechanisms; no library signature or example in this file uses a dunder.

> **PENDING CONVENTION (R2-E2-01)**: implicit lifting of a printed `-> R` to `$handle[Result[R, E]]` (ASYNC) or `Result[R, E]` (COMPUTE) per the execution-class table of Section 0.1. C (NCCL `ncclAllReduce` returns `ncclResult_t` and enqueues on a CUDA stream), C++ (`c10d::Work` handle with `wait()`), Java (DJL `NDList` blocking calls, `CompletableFuture` in `ParallelWrapper`), Python (`async_op=True` returns `Work`, default blocks), Rust (`tch`/`burn` return `Result`, blocking). Proposed Vetra form: always write the explicit type; kept as shorthand here to stay diff-able against the upstream API lists in the ledger.

## Table of contents

0. Execution classes, process-group model, errors (`DlDistError`)
1. Distributed training: process groups & collectives, DTensor/DeviceMesh, DDP, FSDP/FSDP2, tensor/pipeline parallel, RPC, ZeRO, `tf.distribute`, elastic launch
2. Graph capture & compilation, FX, export, quantization (PTQ/QAT/PT2E), ONNX/SavedModel/TFLite, KV-cache & heterogeneous offload, hooks
3. Reference: parity map, contract matrix, edge cases, worked examples, performance & testing, migration table

---

# 0. EXECUTION CLASSES, PROCESS-GROUP MODEL & ERRORS

## 0.1 Execution classes

| Class | APIs | Rule |
| :-: | :--- | :--- |
| **COMPUTE** | pure planning/inspection: `DeviceMesh::get_rank`, `get_local_rank`, `Placement::is_*`, `ParallelStyle::apply` (plan rewriting, no communication), `FxGraph::lint`, `eliminate_dead_code`, `FxGraphModule::print_readable`, observers' `calculate_qparams`, `KVCacheTierRouter::pin_hot_kv_window` (bookkeeping), `DistributedCommHooks::fp16_compress_hook` bodies (run on the reducer routine) | runs on the caller; no parking, no lock, no gate. |
| **ASYNC** | every `ProcessGroupOps::*` collective and point-to-point, `init_process_group`, `new_group`, `barrier`, DDP/FSDP forward/backward collectives (inserted automatically), `ScheduleXxx::step`, `RpcBackend::*`, `DlCompiler::torch_compile` (first call compiles in the background), `ExportedProgram::export_model`, `OnnxExporter::export`, `SavedModelExporter::save/load`, `TFLiteConverter::convert`, `KVCacheTierRouter::evict_and_spill_cold_blocks`, `CUDAGraph::replay` | returns `$handle[T]` immediately; completion via `$intr` / `$intr_cycle`; `$await` parks only the awaiting routine, never the OS thread. Collectives are **ordered per process group**: every rank must issue them in the same order (an order mismatch is `ERR_DLDIST_COLLECTIVE_MISMATCH`, not a hang, because the `$tc` collective sequencer tags each op with a per-group sequence number and shape/dtype digest). |
| **SYNC-GATE** | none in the algorithmic surface | the only gates touched are engine-owned: the TLB/page-table commit when a gradient bucket or KV block pool is mapped, the capability trap that validates a `$pshard` remote handle, and the strict durability fence when `ModelCheckpointIo` is asked for `durable: true` (see [`std-file-sqlite-hdf5-binary-library.md`](../file/std-file-sqlite-hdf5-binary-library.md)). None of them is callable from this library. |

## 0.2 Process-group model

- A **process group** is an ordered set of ranks plus a backend. `ProcessGroupOps::init_process_group(backend, init_method, world_size, rank, timeout_sec)` creates the *default* group (`WORLD`); `new_group(ranks, backend)` creates sub-groups (every rank of `WORLD` must call it, members or not, in the same order).
- Backend names: `"nccl"` (NVIDIA GPUs), `"rccl"` (AMD GPUs), `"ccl"` (Intel oneCCL / Xe), `"gloo"` (CPU/TCP), `"mpi"` (CPU/MPI) and `"auto"` (pick the best available for the tensor's device). Backends are thin adapters over [`CollectiveCommBackend`](../core/std-concurrency-library.md) (`CollectiveBackendKind`); the transport (RDMA verbs, TCP, shared memory over `$tier3_cxl`) is selected by the network engine, not here.
- `init_method`: `None` = environment variables (`VETRA_MASTER_ADDR`, `VETRA_MASTER_PORT`, `VETRA_WORLD_SIZE`, `VETRA_RANK`), `Some("tcp://host:port")`, `Some("file://<shared-path>")`, or `Some("env://")`. `timeout_sec <- 1800u` bounds every collective in the group; expiry is `ERR_DLDIST_COLLECTIVE_TIMEOUT` delivered to **every** participating rank (the sequencer aborts the group), never a silent hang.
- Process groups hold device streams and pinned staging buffers in `$tier2_dram`/`$tier1_vram`; `destroy_process_group()` is mandatory before exit and is idempotent.

## 0.3 Errors (`DlDistError`, band `E6200..E6239`)

```vetra
@error_band("E6200..E6239")
$enum: DlDistError {
    ERR_DLDIST_PG_NOT_INITIALIZED,        # collective issued before init_process_group / after destroy_process_group
    ERR_DLDIST_RANK_MISMATCH,             # world_size/rank inconsistent across ranks or rank >= world_size
    ERR_DLDIST_COLLECTIVE_TIMEOUT,        # a collective exceeded timeout_sec; group aborted on all ranks
    ERR_DLDIST_COLLECTIVE_MISMATCH,       # ranks issued different op / shape / dtype / order (sequence-number or digest mismatch)
    ERR_DLDIST_RANK_FAILURE,              # peer rank died or lost transport; elastic agent may restart
    ERR_DLDIST_UNUSED_PARAMETER,          # DDP reducer: a $param received no gradient and find_unused_parameters is false
    ERR_DLDIST_MESH_SHAPE,                # product(mesh_shape) != world_size or mesh_dim_names arity mismatch
    ERR_DLDIST_PLACEMENT_INVALID,         # Shard(dim) out of range, Partial op unsupported, placements arity != mesh ndim
    ERR_DLDIST_SHARD_UNEVEN,              # strict mode: dimension not divisible by the mesh dimension size
    ERR_DLDIST_PIPELINE_SCHEDULE,         # n_microbatches < num_stages (GPipe/1F1B), or stages not divisible by ranks (interleaved/ZBV)
    ERR_DLDIST_RPC_FAILURE,               # remote call failed, worker unknown, or RRef owner gone
    ERR_DLDIST_COMPILE_GRAPH_BREAK,       # fullgraph=true and a graph break was hit (unsupported construct)
    ERR_DLDIST_COMPILE_BACKEND_UNAVAILABLE, # requested backend not available for the target device
    ERR_DLDIST_COMPILE_RECOMPILE_LIMIT,   # guard failures exceeded cache_size_limit with fail_on_recompile
    ERR_DLDIST_EXPORT_UNSUPPORTED_OP,     # operator has no export lowering / decomposition
    ERR_DLDIST_EXPORT_SHAPE_VIOLATION,    # runtime shape outside ExportDynamicDim [min, max] or specialised dim changed
    ERR_DLDIST_FX_INVALID_GRAPH,          # FxGraph::lint failure (dangling node, use-before-def, bad target)
    ERR_DLDIST_CUDAGRAPH_CAPTURE,         # allocation, sync, or host op inside CUDAGraph capture region
    ERR_DLDIST_QUANT_NOT_PREPARED,        # convert() before prepare()/calibration, or observers never saw data
    ERR_DLDIST_QUANT_UNSUPPORTED,         # qscheme/dtype/layer combination not supported by the selected quantizer/backend
    ERR_DLDIST_ONNX_OPSET,                # opset_version unsupported or operator needs a higher opset
    ERR_DLDIST_TFLITE_CONVERT,            # converter failed (unsupported op, missing representative dataset for full-int)
    ERR_DLDIST_DELEGATE_UNAVAILABLE,      # TFLite delegate not available on this device
    ERR_DLDIST_KV_BLOCK_EXHAUSTED,        # paged KV pool full and no cold block can be spilled
    ERR_DLDIST_OFFLOAD_POLICY,            # inconsistent ElasticModelOffloadPolicy (watermarks outside (0,1], high < low)
    ERR_DLDIST_HOOK_REENTRANT,            # comm/FX hook registered or run re-entrantly from inside a collective
    ERR_DLDIST_INVALID_ARGUMENT           # unknown op/backend/mode string, non-positive size, or argument outside its documented range
}
```

Variants are numbered `E6200`..`E6225` in declaration order. Model-structure errors that belong to the parametric-container rules keep using [`DlError`](std-dl-library.md) (`E6001..E6012`: `ERR_NON_PARAMETRIC_GRAD_CONTAINER`, `ERR_PPL_NON_STATIC_CONTAINER`, `ERR_PPL_GRADIENT_PATH_CUT`, `ShapeMismatchForwardError`, ...). Tier faults of the `$vmem` engine (`E8309`-`E8314`) pass through unchanged from `KVCacheTierRouter`.

---


# 1. DISTRIBUTED TRAINING (`torch.distributed` / `DDP` / `FSDP` / `TP` / `PP` & `tf.distribute`)

```vetra
$enum: ShardingStrategy  { FULL_SHARD, SHARD_GRAD_OP, NO_SHARD, HYBRID_SHARD, HYBRID_SHARD_ZERO2 }
$enum: TensorPlacement   { Replicate, Partial, ShardDim0, ShardDim1, ShardDimN }

$cls: "DeviceMesh" {
    $field: str device_type; $field: $arr[usize] mesh_shape; $field: $arr[str] mesh_dim_names;
    $mtd: "init_device_mesh"(str device_type, &$arr[usize] mesh_shape, Option[$arr[str]] mesh_dim_names <- None) -> DeviceMesh;
    $mtd: "get_rank"() -> i32;
    $mtd: "get_local_rank"(i32 mesh_dim <- 0) -> i32;
}

$cls: "DTensorOps" {
    $mtd: "distribute_tensor"(&$param[float32] tensor, &DeviceMesh device_mesh, &$arr[TensorPlacement] placements) -> $pshard[float32];
    $mtd: "distribute_module"(Module module, &DeviceMesh device_mesh, Fn[void(&mut Module, &DeviceMesh)] partition_fn) -> Module;
}

$cls: "DistributedDataParallel" {
    # All-reduces $preg gradient buckets across ranks and broadcasts $pbuf buffers automatically
    $field: Module module; $field: $arr[u32] device_ids; $field: bool find_unused_parameters;
    $mtd: "new"(Module module, Option[$arr[u32]] device_ids <- None, usize bucket_cap_mb <- 25u, bool find_unused_parameters <- false) -> DistributedDataParallel;
    $mtd: "no_sync"() -> void;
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
    $mtd: "is_shard"() -> bool;
    $mtd: "is_replicate"() -> bool;
    $mtd: "is_partial"() -> bool;
}
$cls: "Replicate" { $mtd: "new"() -> Replicate; $mtd: "as_placement"() -> Placement; }
$cls: "Shard"     { $field: i64 dim; $mtd: "new"(i64 dim <- 0) -> Shard; $mtd: "as_placement"() -> Placement; }
$cls: "Partial"   { $field: str reduce_op; $mtd: "new"(str reduce_op <- "sum") -> Partial; $mtd: "as_placement"() -> Placement; }

$cls: "ParallelStyle"        { $field: str style_name; $mtd: "apply"(Module module, &DeviceMesh device_mesh) -> Module; }
$cls: "ColwiseParallel"      { $mtd: "new"(Option[Placement] input_layouts <- None, Option[Placement] output_layouts <- None, bool use_local_output <- true) -> ColwiseParallel; $mtd: "as_style"() -> ParallelStyle; }
$cls: "RowwiseParallel"      { $mtd: "new"(Option[Placement] input_layouts <- None, Option[Placement] output_layouts <- None, bool use_local_output <- true) -> RowwiseParallel; $mtd: "as_style"() -> ParallelStyle; }
$cls: "SequenceParallel"     { $mtd: "new"(i64 sequence_dim <- 1, bool use_local_output <- false) -> SequenceParallel; $mtd: "as_style"() -> ParallelStyle; }
$cls: "PrepareModuleInput"   { $mtd: "new"(&$arr[Placement] input_layouts, &$arr[Placement] desired_input_layouts, bool use_local_output <- false) -> PrepareModuleInput; $mtd: "as_style"() -> ParallelStyle; }
$cls: "PrepareModuleOutput"  { $mtd: "new"(&$arr[Placement] output_layouts, &$arr[Placement] desired_output_layouts, bool use_local_output <- true) -> PrepareModuleOutput; $mtd: "as_style"() -> ParallelStyle; }

$cls: "TensorParallelOps" {
    $static $method: "parallelize_module"(Module module, &DeviceMesh tp_mesh, &$dict parallelize_plan) -> Module;
}

# Explicit Pipeline-Parallel $ppl Schedules (torch.distributed.pipelining + Vetra $ppl / $parampipeline runtime)
# Every non-parametric container inside a $ppl stage is forced-$static so backward microbatch gradients are never severed.
$cls: "PipelineStage" {
    $field: usize stage_index; $field: usize num_stages; $field: usize chunks;
    $mtd: "new"(Module submodule, usize stage_index, usize num_stages, &DeviceMesh pp_mesh, str input_args_shape <- "") -> PipelineStage;
    $mtd: "submod"() -> Module;
    $mtd: "is_first"() -> bool;
    $mtd: "is_last"() -> bool;
}
$cls: "ScheduleGPipe" {
    $mtd: "new"(PipelineStage stage, usize n_microbatches, Option[Fn[$preg[float32]($preg[float32], $preg[float32])]] loss_fn <- None) -> ScheduleGPipe;
    $mtd: "step"(&$arr[TorchTensor[Any]] args, Option[TorchTensor[Any]] target <- None) -> Option[TorchTensor[Any]];
}
$cls: "Schedule1F1B" {
    $mtd: "new"(PipelineStage stage, usize n_microbatches, Option[Fn[$preg[float32]($preg[float32], $preg[float32])]] loss_fn <- None) -> Schedule1F1B;
    $mtd: "step"(&$arr[TorchTensor[Any]] args, Option[TorchTensor[Any]] target <- None) -> Option[TorchTensor[Any]];
}
$cls: "ScheduleInterleaved1F1B" {
    $mtd: "new"(&$arr[PipelineStage] stages, usize n_microbatches, Option[Fn[$preg[float32]($preg[float32], $preg[float32])]] loss_fn <- None) -> ScheduleInterleaved1F1B;
    $mtd: "step"(&$arr[TorchTensor[Any]] args, Option[TorchTensor[Any]] target <- None) -> Option[TorchTensor[Any]];
}
$cls: "ScheduleLoopedBFS" {
    $mtd: "new"(&$arr[PipelineStage] stages, usize n_microbatches, Option[Fn[$preg[float32]($preg[float32], $preg[float32])]] loss_fn <- None) -> ScheduleLoopedBFS;
    $mtd: "step"(&$arr[TorchTensor[Any]] args, Option[TorchTensor[Any]] target <- None) -> Option[TorchTensor[Any]];
}
$cls: "ScheduleZBVZeroBubble" {
    $mtd: "new"(&$arr[PipelineStage] stages, usize n_microbatches, Option[Fn[$preg[float32]($preg[float32], $preg[float32])]] loss_fn <- None) -> ScheduleZBVZeroBubble;
    $mtd: "step"(&$arr[TorchTensor[Any]] args, Option[TorchTensor[Any]] target <- None) -> Option[TorchTensor[Any]];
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
    $mtd: "step"(i64 context_id) -> void;
}

$cls: "ZeroRedundancyOptimizer" {
    $mtd: "new"(&$plist[$pshard[float32]] params, str optimizer_class <- "AdamW", float64 lr <- 1e-3) -> ZeroRedundancyOptimizer;
}

# TensorFlow Distribution Strategies ($std::dl::tf_distribute)
$trait: DistributionStrategy {
    $fn:"scope"() -> void;
    $fn:"run"(Fn[Any()] step_fn, &$arr[Any] args) -> Any;
    $fn:"reduce"(ReduceOp op, Any value, Option[str] axis <- None) -> Any;
    $fn:"experimental_distribute_dataset"(TfDataset[Any] dataset) -> TfDataset[Any];
}
$cls: "MirroredStrategy"            { $mtd: "new"(Option[$arr[str]] devices <- None, str cross_device_ops <- "nccl") -> MirroredStrategy; }
$cls: "MultiWorkerMirroredStrategy" { $mtd: "new"(str communication <- "AUTO") -> MultiWorkerMirroredStrategy; }
$cls: "TPUStrategy"                 { $mtd: "new"(str tpu_resolver_addr <- "") -> TPUStrategy; }
$cls: "ParameterServerStrategy"     { $mtd: "new"(usize num_ps <- 1u) -> ParameterServerStrategy; }
$cls: "CentralStorageStrategy"      { $mtd: "new"(Option[$arr[str]] compute_devices <- None) -> CentralStorageStrategy; }
$cls: "OneDeviceStrategy"           { $mtd: "new"(str device <- "/gpu:0") -> OneDeviceStrategy; }
```


## 1.1 Collectives and point-to-point: complete surface

`ProcessGroupOps` (Section 1) is the PyTorch-parity facade (string reduce ops, `TorchTensor[Any]` arguments); `CollectiveOps` below is the typed primitive layer it delegates to (`ReduceOp` enum instead of `"sum"`/`"max"` strings, `$preg`/`$param` views instead of `TorchTensor`, every call returns a `CollectiveWork` handle). The facade maps `"sum" -> ReduceOp::SUM`, `"prod"`, `"min"`, `"max"`, `"band"`, `"bor"`, `"bxor"`, `"avg"`; an unknown string returns `ERR_DLDIST_INVALID_ARGUMENT`.

```vetra
$enum: ReduceOp { SUM, PRODUCT, MIN, MAX, BAND, BOR, BXOR, AVG, PREMUL_SUM }

$struct: CollectiveWork {        # what every collective's $handle resolves to
    u64 sequence_no; str op_name; u64 bytes; u64 elapsed_ns; bool aborted;
}

$cls: "CollectiveOps" {
    # Tensor collectives (ASYNC; effective return $handle[Result[R, DlDistError]])
    $static $method: "all_reduce"($mut $preg[float32] tensor, ReduceOp op <- ReduceOp::SUM, Option[Any] group <- None) -> CollectiveWork;
    $static $method: "all_gather_into_tensor"($mut $preg[float32] output, &$preg[float32] input, Option[Any] group <- None) -> CollectiveWork;
    $static $method: "reduce_scatter_tensor"($mut $preg[float32] output, &$preg[float32] input, ReduceOp op <- ReduceOp::SUM, Option[Any] group <- None) -> CollectiveWork;
    $static $method: "all_to_all_single"($mut $preg[float32] output, &$preg[float32] input, Option[&$arr[i64]] output_split_sizes <- None, Option[&$arr[i64]] input_split_sizes <- None, Option[Any] group <- None) -> CollectiveWork;
    $static $method: "reduce"($mut $preg[float32] tensor, i64 dst, ReduceOp op <- ReduceOp::SUM, Option[Any] group <- None) -> CollectiveWork;
    $static $method: "gather"(&$preg[float32] tensor, Option[$mut $arr[$preg[float32]]] gather_list, i64 dst <- 0, Option[Any] group <- None) -> CollectiveWork;
    $static $method: "scatter"($mut $preg[float32] tensor, Option[&$arr[$preg[float32]]] scatter_list, i64 src <- 0, Option[Any] group <- None) -> CollectiveWork;
    $static $method: "broadcast_object_list"($mut $arr[Any] objects, i64 src <- 0, Option[Any] group <- None) -> CollectiveWork;   # serialises via $std::serialization; control-plane only, never hot path
    $static $method: "monitored_barrier"(Option[Any] group <- None, u64 timeout_sec <- 300u, bool wait_all_ranks <- false) -> CollectiveWork;   # reports which ranks missed the barrier
    # Point-to-point (ASYNC); isend/irecv are the primitives, send/recv in ProcessGroupOps are their awaited forms
    $static $method: "isend"(&$preg[float32] tensor, i64 dst, i64 tag <- 0, Option[Any] group <- None) -> CollectiveWork;
    $static $method: "irecv"($mut $preg[float32] tensor, i64 src, i64 tag <- 0, Option[Any] group <- None) -> CollectiveWork;
    $static $method: "batch_isend_irecv"(&$arr[P2POp] ops) -> $arr[CollectiveWork];   # fused, deadlock-free ring/halo exchange
    $static $method: "all_reduce_coalesced"($mut $arr[$preg[float32]] tensors, ReduceOp op <- ReduceOp::SUM, Option[Any] group <- None) -> CollectiveWork;
}

$struct: P2POp { str kind; Any tensor_ref; i64 peer; i64 tag <- 0; }      # kind: "isend" | "irecv"
```

- **Reduction semantics**: `SUM`/`PRODUCT`/`MIN`/`MAX` follow the element type; `BAND`/`BOR`/`BXOR` need integral/bool tensors; `AVG` divides by the group size in the reduction dtype (exact for `float32`, `bfloat16` accumulates in `float32`); `PREMUL_SUM` multiplies by a per-call scalar before summing (used by loss-scale-aware gradient reduction). `float` reductions are **not bitwise associative**: the backend's tree/ring order is fixed per `(group, size, algorithm)` so a repeated run on the same topology is reproducible, but a different world size changes the low bits.
- **Algorithms** (selected by size and topology; override with `VETRA_COLL_ALGO`): ring (`2(N-1)/N · P` bytes/rank, bandwidth-optimal, latency `2(N-1)·α`), double binary tree (`O(log N)` latency, same bandwidth for large `P`), recursive halving-doubling (power-of-two `N`), hierarchical (intra-node NVLink/CXL reduce-scatter, inter-node ring, intra-node all-gather). Small messages (`< 64 KiB`) use the LL/LL128 low-latency protocol.
- **Cost model** used by `DeviceMesh` planners: `T(P) = α·steps + β·bytes`; ring all-reduce `T = 2(N-1)α + 2(N-1)/N · P β`; all-gather and reduce-scatter each `(N-1)α + (N-1)/N · P β`.
- **Kernel/transport design rules** (verified step counts, double-tree and all-to-all cost rows, wire-protocol byte accounting, shared-memory ring acknowledgement rule): [`../../engines/tensor-engine.md`](../../engines/tensor-engine.md) Section 9.6; transport facts (NVLink, NVLS, GPUDirect RDMA): [`../../vetra/vetra-bootstrap-arch-gpu-ptx-cdna-xe.md`](../../vetra/vetra-bootstrap-arch-gpu-ptx-cdna-xe.md) Section 1.8.
- **Tensor residency**: collectives take `$preg`/`$param` views; a tensor in `$tier1_vram` uses the NCCL/RCCL/CCL device path, a tensor in `$tier2_dram` uses gloo/MPI; mixing tiers inside one call is `ERR_DLDIST_COLLECTIVE_MISMATCH`.
- **Cancellation**: dropping the returned handle before completion cancels cooperatively only for point-to-point ops that have not matched; a collective already matched on some ranks cannot be cancelled (the group aborts: `ERR_DLDIST_COLLECTIVE_TIMEOUT` or `ERR_DLDIST_RANK_FAILURE`).

## 1.2 `DeviceMesh`, `DTensor` placements and redistribution

- A `DeviceMesh` is an `n`-D array of ranks (`mesh_shape`) with named dimensions (`"dp"`, `"tp"`, `"pp"`, `"cp"`, `"ep"`); `init_device_mesh` validates `product(mesh_shape) == world_size` (`ERR_DLDIST_MESH_SHAPE`) and creates one process group per mesh dimension lazily. `mesh["dp"]` returns a 1-D sub-mesh (a slice sharing the group); `get_group(mesh_dim)` returns its process group. Rank layout is row-major (last dimension fastest) so that the innermost mesh dimension (typically `tp`) maps to the fastest interconnect.
- **Placements** (per mesh dimension): `Replicate` (full copy), `Shard(dim)` (split tensor dim `dim` into `mesh_size` near-equal chunks; uneven splits pad the last shard unless `strict`), `Partial(reduce_op)` (each rank holds an un-reduced contribution; materialising it performs the reduction). `distribute_tensor(t, mesh, [Shard(0), Replicate()])` shards on the first mesh dim and replicates on the second.
- **Redistribution** `redistribute(dtensor, mesh, new_placements)` chooses the cheapest collective sequence: `Shard -> Replicate` = all-gather, `Partial -> Replicate` = all-reduce, `Partial -> Shard` = reduce-scatter, `Shard(a) -> Shard(b)` = all-to-all, `Replicate -> Shard` = local slice (free). Each step is an ASYNC collective on the corresponding mesh-dim group; the planner returns a `RedistributePlan` whose `bytes_on_wire` is checked against `max_redistribute_bytes` when set.
- Operator dispatch on `$pshard` follows **sharding propagation rules** (matmul: `Shard(0) x Replicate -> Shard(0)`; `Shard(1) x Shard(0) -> Partial(sum)`; elementwise: placements must agree or one side is redistributed; softmax/layer-norm reductions over a sharded dim insert an all-reduce).
- `$pshard` carries the **logical `$vmem` address of the global tensor** plus the local shard's physical placement; local views never alias another rank's memory (remote access goes through the capability-checked `$pshard` handle), so a sharded `$param` is safe to read from any routine of the owning rank.

## 1.3 `DistributedDataParallel`: reducer, buckets, hooks

```vetra
$struct: DdpOptions {
    usize bucket_cap_mb <- 25u;               # steady-state bucket size
    usize first_bucket_cap_mb <- 1u;          # first bucket is small so communication starts early
    bool find_unused_parameters <- false;
    bool broadcast_buffers <- true;           # rank-0 $pbuf values are broadcast at the start of each forward
    bool gradient_as_bucket_view <- false;    # $preg gradients alias the bucket (saves one copy per step)
    bool static_graph <- false;               # same set of used params every step: enables bucket rebuild + hook elision
    bool delay_all_reduce_named_params <- false;
    Option[Any] process_group <- None;
}

$enum: DDPCommHookType { ALLREDUCE, FP16_COMPRESS, BF16_COMPRESS, QUANTIZE_PER_TENSOR, QUANTIZE_PER_CHANNEL, POWER_SGD, BATCHED_POWER_SGD, POST_LOCAL_SGD }

$struct: PowerSGDState {
    usize matrix_approximation_rank <- 1u;     # r in the rank-r factorisation  G ~ P Q^T
    usize start_powerSGD_iter <- 1000u;        # plain all-reduce before this step (warm-up)
    bool use_error_feedback <- true;           # carry the residual G - P Q^T into the next step
    bool warm_start <- true;                   # reuse Q across steps (one power iteration per step)
    usize min_compression_rate <- 2u;          # skip compression for tensors that would not shrink at least this much
    u64 random_seed <- 0u;
}

$cls: "DdpJoin" {
    # Handles uneven inputs: ranks that exhaust their data shadow the collectives of the remaining ranks (ASYNC context manager)
    $mtd: "new"(&$arr[DistributedDataParallel] modules, bool enable <- true, bool throw_on_early_termination <- false) -> DdpJoin;
    $mtd: "run"(Fn[void()] training_loop) -> void;
}
```

- **Bucket construction**: gradients are bucketed in **reverse order of parameter registration** (the order backward produces them), by dtype and device; a bucket launches its all-reduce as soon as its last gradient is ready, overlapping with remaining backward compute. After the first iteration (or always with `static_graph`), buckets are **rebuilt in the observed gradient-ready order**.
- **`find_unused_parameters`**: when `true`, the reducer traverses the autograd graph from the outputs after forward and marks unreachable `$param`s ready immediately (extra `O(graph)` per step). With `false`, a parameter that receives no gradient stalls its bucket forever: the sequencer detects the stalled bucket after `timeout_sec` and reports `ERR_DLDIST_UNUSED_PARAMETER` naming the parameter indices instead of hanging.
- **`no_sync()`** is a scope: inside it gradients accumulate locally in `$preg` (no collectives), and the first backward *outside* the scope all-reduces the accumulated sum (gradient accumulation across `k` micro-steps costs one collective, not `k`).
- **Comm-hook contract**: `register_comm_hook(ddp, state, hook)` where `hook(state, bucket) -> $handle[$preg[float32]]` must return the reduced flat bucket. Built-ins: `ALLREDUCE` (default), `FP16_COMPRESS`/`BF16_COMPRESS` (cast, all-reduce in half precision, cast back; bandwidth `/2`, quantisation error `~2^-11` / `2^-8` relative), `QUANTIZE_PER_TENSOR`/`PER_CHANNEL` (8-bit with scale all-reduce), `POWER_SGD` (rank-`r` low-rank compression: `P = G Q`, all-reduce `P`, orthogonalise, `Q = Gᵀ P`, all-reduce `Q`, compression ratio `~ min(m,n)/(2r)`), `BATCHED_POWER_SGD` (one factorisation over the flattened bucket, cheaper but lower quality), `POST_LOCAL_SGD` (switch to periodic model averaging after `start_localSGD_iter`). A hook may be registered **once**; a hook that issues collectives on the DDP group from inside the reducer is `ERR_DLDIST_HOOK_REENTRANT`.
- **Parameter/buffer sync at construction**: rank 0's `$param`/`$pbuf` values are broadcast so all replicas start identical (`sync_module_states`); a `$param` with `requires_grad = false` is excluded from reduction but still broadcast.
- **Determinism**: with identical seeds, data order and topology, DDP is bit-reproducible run-to-run; across world sizes the all-reduce summation order differs, so `1e-5` (`f32`) relative agreement with the single-process loss is the contract (Section 3.5).

## 1.4 FSDP (FlatParameter) and FSDP2 (`fully_shard`)

```vetra
$enum: BackwardPrefetch { BACKWARD_PRE, BACKWARD_POST }
$enum: StateDictType { FULL_STATE_DICT, LOCAL_STATE_DICT, SHARDED_STATE_DICT }

$struct: FsdpMixedPrecision {
    Option[TensorDType] param_dtype <- None;      # dtype of the unsharded (all-gathered) parameters used in forward/backward
    Option[TensorDType] reduce_dtype <- None;     # dtype of gradient reduce-scatter (None = param_dtype)
    Option[TensorDType] buffer_dtype <- None;
    bool cast_forward_inputs <- true;
}

$struct: FsdpWrapPolicy { str kind <- "size_based"; usize min_num_params <- 100000000usize; Option[$arr[str]] transformer_layer_cls <- None; }

$struct: Fsdp2Options {
    Option[bool] reshard_after_forward <- Some(true);   # true: free gathered params after forward (re-gather in backward); false: keep (ZeRO-2 style); integer form `reshard_to_n` = reshard to a smaller group
    Option[FsdpMixedPrecision] mp_policy <- None;
    bool offload_params_to_cpu <- false;                # $tier2_dram offload; pin_memory for overlap
    bool shard_placement_even <- true;
}
```

- **Lifecycle per wrapped unit**: (1) `all_gather` the sharded `FlatParameter` into a transient full `$preg` buffer, (2) run forward, (3) `reshard` (free) when `reshard_after_forward`, (4) backward: re-`all_gather`, compute, then **`reduce_scatter`** the gradient so each rank owns the `1/N` gradient shard matching its `$pshard` parameter shard, (5) the optimizer updates only the local shard (`ZeroRedundancyOptimizer` is implicit). Peak memory per rank ≈ `(P + G + O)/N + (largest unit's unsharded params + activations)`.
- **Strategies**: `FULL_SHARD` (ZeRO-3: params+grads+optimizer states sharded), `SHARD_GRAD_OP` (ZeRO-2: params replicated after forward), `NO_SHARD` (≈ DDP), `HYBRID_SHARD` (shard within a node, replicate across nodes; needs a 2-D `DeviceMesh`), `HYBRID_SHARD_ZERO2`.
- **Prefetch/overlap**: `BACKWARD_PRE` issues the next unit's all-gather before the current unit's gradient computation (more overlap, higher peak memory), `BACKWARD_POST` after it; `forward_prefetch` lets the next forward all-gather start early; `limit_all_gathers <- true` caps in-flight all-gathers to bound memory (rate limiter of 2).
- **`use_orig_params <- true`** keeps original `$param` objects as views into the flat shard so per-parameter optimizer options (no-decay groups, `$pdict` keys) and `requires_grad` mixing work; `false` exposes only the flat parameter.
- **State dicts**: `FULL_STATE_DICT` gathers to rank 0 (`rank0_only`, `offload_to_cpu`), `SHARDED_STATE_DICT` writes each rank's shard (`ModelCheckpointIo` + distributed checkpoint layout with resharding on load to a different world size), `LOCAL_STATE_DICT` is flat-shard-only and not resharding-safe.
- **FSDP2 (`fully_shard`)**: per-parameter `DTensor` sharding on dim 0 (`Shard(0)`), no flattening; composes with TP through a 2-D mesh (`["dp", "tp"]`); `fully_shard(module)` mutates the module type in place to carry both `Module` and `FSDPModule`. Using `FullyShardedDataParallel::new` and `fully_shard` on the same module is rejected (`ERR_DLDIST_PLACEMENT_INVALID`).
- **Stream-overlap design** (unit state machine `Sharded -> Gathering -> Gathered -> Computing -> Resharded`, monotonic timeline counters, per-rank memory `16 B/param/N` for Adam with BF16/FP32 master state, `1.5x` DDP communication volume) and the **MoE dispatch/combine pipeline** (count exchange, rail-aligned forwarding, FP32 combine): [`../../engines/tensor-engine.md`](../../engines/tensor-engine.md) Sections 9.7 and 9.8.

## 1.5 Tensor parallel, sequence/context parallel and pipeline parallel

- **TP plan semantics** (Megatron layout): `ColwiseParallel` shards the `Linear` weight on its output dim (input `Replicate`, output `Shard(-1)`), `RowwiseParallel` on its input dim (input `Shard(-1)`, output `Partial(sum)` -> all-reduce or reduce-scatter when sequence-parallel). A transformer MLP is `[Colwise, Rowwise]` with one all-reduce per block in forward (and one in backward); attention uses Colwise on `q/k/v`, Rowwise on `o_proj` (heads must divide `tp_size`, else `ERR_DLDIST_SHARD_UNEVEN`). `SequenceParallel` shards activations on the sequence dim between TP regions (replacing the all-reduce by reduce-scatter + all-gather, same bytes, `1/tp` activation memory for norm/dropout). `PrepareModuleInput`/`PrepareModuleOutput` convert layouts at module boundaries. `parallelize_module(module, tp_mesh, plan)` matches plan keys by dotted module path with `*` wildcards.
- **Context parallel / loss parallel**: attention over sequences sharded across a `"cp"` mesh dimension uses ring attention (K/V blocks rotated with `isend`/`irecv`, online-softmax combine); `loss_parallel` computes cross-entropy over a vocabulary sharded on `tp` without gathering logits.
- **Pipeline schedules** (`p` stages, `m` microbatches, `v` virtual stages per rank):

| Schedule | Bubble fraction | Peak activations (microbatches) | Requirements |
| :--- | :--- | :--- | :--- |
| `ScheduleGPipe` | `(p-1)/(m+p-1)` | `m` | `m >= p` recommended |
| `Schedule1F1B` | `(p-1)/(m+p-1)` | `p` | `m >= p` |
| `ScheduleInterleaved1F1B` | `(p-1)/(v·m+p-1)` | `~p` | stages = `v · p`, `m % p == 0` |
| `ScheduleLoopedBFS` | `(p-1)/(v·m+p-1)` | `m` | stages = `v · p` |
| `ScheduleZBVZeroBubble` | `~0` (split backward into input-grad `B` and weight-grad `W`; `W` fills the bubbles) | `~2p` | `v = 2`, `V`-shaped stage placement |

  `step(args, target)` splits `args` into `n_microbatches` along dim 0, runs the schedule, and returns the (last stage only) loss; send/recv between stages is `isend`/`irecv` on the `pp` mesh group. An inconsistent `(num_stages, n_microbatches)` pair returns `ERR_DLDIST_PIPELINE_SCHEDULE`. Inside a `$ppl` stage every non-parametric capture is `$static`, so the microbatch gradient path is never severed (`DlError::ERR_PPL_GRADIENT_PATH_CUT` otherwise).

## 1.6 RPC, distributed autograd and ZeRO

- `RpcBackend::rpc_sync` is **not** a blocking call in Vetra: both `rpc_sync` and `rpc_async` return `$handle[Any]`; `rpc_sync` is kept only as the awaited convenience form (`$await (rpc_async(...))`). `remote(to, func, args)` returns an `RRef` (owner-resident value, reference-counted across workers; `to_here()` is ASYNC). A call to an unknown worker or a dead owner is `ERR_DLDIST_RPC_FAILURE`.
- `DistributedOptimizer::step(context_id)` applies each remote parameter's local optimizer on its owner using gradients accumulated in the **distributed autograd context** `context_id` (`dist_autograd.context()` scope; `backward(context_id, roots)` propagates through RPC edges using send/recv autograd functions). Gradients are *not* written to `.grad`; they live in the context until `step`.
- `ZeroRedundancyOptimizer` shards optimizer state (ZeRO-1) across the data-parallel group: each rank updates `1/N` of the parameters (`parameters_as_bucket_view`), then broadcasts updated shards. Effective optimizer memory per rank `= O/N`.

## 1.7 `tf.distribute` strategies: mapping to the Vetra primitives

| Strategy | Vetra mapping | Gradient aggregation | Variable placement |
| :--- | :--- | :--- | :--- |
| `MirroredStrategy` | single-process multi-device DDP | all-reduce (`cross_device_ops`: `"nccl"`, `"hierarchical_copy"`, `"reduction_to_one_device"`) | replicated `$param` per device |
| `MultiWorkerMirroredStrategy` | multi-process DDP; `communication`: `"AUTO"`, `"RING"`, `"NCCL"` | all-reduce, collective ops keyed by group | replicated |
| `TPUStrategy` | `DeviceMesh` over TPU cores, XLA SPMD | XLA all-reduce | replicated or `DTensor`-sharded (`experimental_distribute_values_from_function`) |
| `ParameterServerStrategy` | RPC + `RRef` parameter servers (`num_ps`) | async push/pull (`ClusterCoordinator::schedule` returns `$handle`) | variables sharded across PS tasks |
| `CentralStorageStrategy` | variables on one CPU device, compute on GPUs | gradients reduced to the CPU | single copy in `$tier2_dram` |
| `OneDeviceStrategy` | trivial mesh of size 1 | none | local |

`strategy.scope()` marks variable creation; `strategy.run(step_fn, args)` runs `step_fn` once per replica and returns per-replica values (`PerReplica`); `strategy.reduce(op, value, axis)` all-reduces them. `experimental_distribute_dataset` shards a `TfDataset` by file/element across input pipelines (`AutoShardPolicy`: `AUTO`, `FILE`, `DATA`, `OFF`).

## 1.8 Elastic launch, fault tolerance and checkpoint resume

```vetra
$struct: ElasticLaunchConfig {
    usize min_nodes <- 1usize; usize max_nodes <- 1usize; usize nproc_per_node <- 1usize;
    str rdzv_backend <- "c10d";                 # "c10d" | "etcd" | "static"
    str rdzv_endpoint <- "";                    # host:port of the rendezvous store
    u32 max_restarts <- 3u;                     # whole-group restarts before giving up
    u64 monitor_interval_ms <- 1000u64;
    u64 rdzv_timeout_sec <- 900u64;
}

$cls: "ElasticAgent" {
    $mtd: "new"(ElasticLaunchConfig config, Fn[void()] entrypoint) -> ElasticAgent;
    $mtd: "run"() -> Result[void, DlDistError];     # ASYNC; restarts workers on ERR_DLDIST_RANK_FAILURE up to max_restarts
}
```

On a rank failure the sequencer aborts the group on all ranks (`ERR_DLDIST_RANK_FAILURE`), the agent re-runs rendezvous with the surviving/replacement nodes (world size may change within `[min_nodes, max_nodes]`), workers re-enter `init_process_group` and resume from the latest `SHARDED_STATE_DICT` checkpoint, which reshards to the new world size. Resume must restore optimizer state, `$tc` data-loader position and RNG streams to be step-exact.

---

# 2. GRAPH CAPTURE, COMPILATION (`torch.compile` / `fx` / `export` / `jit` & XLA), QUANTIZATION & DEPLOYMENT



```vetra
$struct: DlCompileConfig  { str mode <- "default"; bool fullgraph <- false; bool dynamic <- false; str backend <- "inductor"; }
$struct: DynamicDim       { str name; Option[i64] min <- None; Option[i64] max <- None; }

$cls: "DlCompiler" {
    $mtd: "torch_compile"(Module model, &DlCompileConfig config) -> Module;
    $mtd: "torch_compile_with"(Module model, &DlCompileConfig config, &DlCompileOptions opts) -> Module;
    $mtd: "warmup"(&Module compiled, &$arr[TorchTensor[Any]] inputs) -> void;
    $mtd: "tf_function_xla"(Fn[Any(&$arr[TorchTensor[Any]])] func, bool jit_compile <- true) -> ConcreteFunction;
}

$cls: "CUDAGraph" {
    $mtd: "new"(bool keep_graph <- false) -> CUDAGraph;
    $mtd: "capture_begin"() -> void;
    $mtd: "capture_end"() -> void;
    $mtd: "replay"() -> void;
}

$cls: "FxNode"        { $field: str op; $field: str name; $field: Any target; }
$cls: "FxGraph"       { $field: $list[FxNode] nodes; $mtd: "lint"() -> void; $mtd: "eliminate_dead_code"() -> bool; }
$cls: "FxGraphModule" { $field: FxGraph graph; $mtd: "recompile"() -> void; $mtd: "print_readable"() -> str; }
$cls: "FxTracer"      { $mtd: "symbolic_trace"(Module root) -> FxGraphModule; }
$cls: "FxInterpreter" { $mtd: "new"(FxGraphModule module) -> FxInterpreter; $mtd: "run"(&$arr[TorchTensor[Any]] args) -> Any; }

$cls: "ExportedProgram" {
    $field: FxGraphModule graph_module; $field: $pdict[str, Any] state_dict;
    $static $method: "export_model"(Module mod, &$arr[TorchTensor[Any]] args, Option[$dict] dynamic_shapes <- None) -> ExportedProgram;
    $mtd: "run_decompositions"() -> ExportedProgram;
}

$cls: "TorchScriptModule" {
    $static $method: "script"(Module obj) -> TorchScriptModule;
    $static $method: "trace"(Module func, &$arr[TorchTensor[Any]] example_inputs) -> TorchScriptModule;
    $mtd: "freeze"() -> TorchScriptModule;
    $mtd: "optimize_for_inference"() -> TorchScriptModule;
    $mtd: "save"(str path) -> void;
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
$trait: Quantizer { $fn:"annotate"($mut FxGraphModule model) -> FxGraphModule; $fn:"name"() -> str; }
$cls: "QuantStub"                 { $mtd: "new"(Option[QConfig] qconfig <- None) -> QuantStub; $mtd: $fw(TorchTensor[float32] x) -> TorchTensor[float32]; }
$cls: "DeQuantStub"               { $mtd: "new"() -> DeQuantStub; $mtd: $fw(TorchTensor[Any] x) -> TorchTensor[float32]; }
$cls: "FakeQuantize"              { $field: $pbuf[float32] scale; $field: $pbuf[i32] zero_point; $mtd: "new"(i64 quant_min <- 0, i64 quant_max <- 255, str observer_kind <- "minmax") -> FakeQuantize; $mtd: $fw(TorchTensor[float32] x) -> TorchTensor[float32]; }
$cls: "MinMaxObserver"            { $field: $pbuf[float32] min_val; $field: $pbuf[float32] max_val; $mtd: "new"(str dtype <- "quint8", str qscheme <- "per_tensor_affine") -> MinMaxObserver; $mtd: "calculate_qparams"() -> $tuple[float32, i32]; }
$cls: "MovingAverageMinMaxObserver" { $field: $pbuf[float32] min_val; $field: $pbuf[float32] max_val; $mtd: "new"(float64 averaging_constant <- 0.01, str dtype <- "quint8") -> MovingAverageMinMaxObserver; $mtd: "calculate_qparams"() -> $tuple[float32, i32]; }
$cls: "PerChannelMinMaxObserver"  { $field: $pbuf[float32] min_vals; $field: $pbuf[float32] max_vals; $mtd: "new"(i64 ch_axis <- 0, str dtype <- "qint8") -> PerChannelMinMaxObserver; $mtd: "calculate_qparams"() -> $tuple[TorchTensor[float32], TorchTensor[i32]]; }
$cls: "HistogramObserver"         { $field: $pbuf[float32] histogram; $mtd: "new"(usize bins <- 2048u, str dtype <- "quint8") -> HistogramObserver; $mtd: "calculate_qparams"() -> $tuple[float32, i32]; }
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
    $mtd: "export"(Module model, &$arr[TorchTensor[Any]] args, str f, u32 opset_version <- 18u, bool dynamo <- true, Option[$dict] dynamic_axes <- None) -> Result[void, DlDistError];
}

$cls: "SavedModelExporter" {
    $mtd: "save"(TfModule obj, str export_dir, Option[$dict] signatures <- None) -> Result[void, DlDistError];
    $mtd: "load"(str export_dir) -> TfModule;
}

$enum: TFLiteOpt { DEFAULT, OPTIMIZE_FOR_SIZE, OPTIMIZE_FOR_LATENCY }
$cls: "TFLiteDelegate" {
    $field: str delegate_kind; # "gpu", "nnapi", "xnnpack", "coreml", "hexagon"
    $mtd: "new"(str delegate_kind <- "xnnpack", &$dict options <- {}) -> TFLiteDelegate;
    $mtd: "apply_to_interpreter"(TFLiteInterpreter interpreter) -> TFLiteInterpreter;
}
$cls: "TFLiteConverter" {
    $static $method: "from_keras_model"(KerasModel model) -> TFLiteConverter;
    $static $method: "from_saved_model"(str saved_model_dir) -> TFLiteConverter;
    $mtd: "set_optimizations"(&$arr[TFLiteOpt] opts) -> &$cslf;
    $mtd: "set_representative_dataset"(Fn[$iter[$arr[TorchTensor[float32]]]()] rep_gen) -> &$cslf;
    $mtd: "convert"() -> Result[$buf[u8], DlDistError];
}

$cls: "TFLiteInterpreter" {
    $mtd: "new"(&$buf[u8] model_content) -> TFLiteInterpreter;
    $mtd: "allocate_tensors"() -> void;
    $mtd: "set_tensor"(i32 tensor_index, &TorchTensor[Any] value) -> void;
    $mtd: "invoke"() -> void;
    $mtd: "get_tensor"(i32 tensor_index) -> TorchTensor[Any];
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
    $mtd: "pin_hot_kv_window"(u64 seq_id, u64 token_start, u64 token_end) -> void;
    $mtd: "evict_and_spill_cold_blocks"(u64 target_free_vram_bytes) -> u64;
    $mtd: "reroute_prefill_to_cpu_or_gpu"(u64 seq_id, str target_compute <- "auto") -> str;
}

$cls: "HeteroMeshPartitioner" {
    # Simultaneously schedules heavy model ops across CPU (AMX/AVX-512) + GPU (TensorCores) + MPU/NPU tiles with zero $vmem copy barriers
    $field: bool enable_simultaneous_cpu_gpu_mpu;
    $field: bool zero_barrier_cross_fetch;
    $mtd: "new"(bool enable_simultaneous_cpu_gpu_mpu <- true, bool zero_barrier_cross_fetch <- true) -> HeteroMeshPartitioner;
    $mtd: "partition_layers_and_experts"(Module model, float64 cpu_pct <- 0.20, float64 gpu_pct <- 0.60, float64 mpu_pct <- 0.20) -> void;
    $mtd: "enable_direct_cross_tier_fetch"(bool gpu_reads_cpu_dram <- true, bool cpu_reads_gpu_vram <- true) -> void;
}

# DDP/FSDP Communication Hooks & FX/Compiler Pass Hooks ($std::hooks)
$cls: "DistributedCommHooks" {
    $mtd: "register_comm_hook"(&mut DistributedDataParallel ddp, Any state, Fn[Any(Any, Any)] hook) -> RemovableHandle;
    $mtd: "fp16_compress_hook"(Any state, Any bucket) -> Any;
    $mtd: "bf16_compress_hook"(Any state, Any bucket) -> Any;
    $mtd: "powerSGD_comm_hook"(Any state, Any bucket) -> Any;
    $mtd: "register_fx_pass_hook"(str pass_name, Fn[void(&FxGraphModule)] hook) -> RemovableHandle;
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
    ElasticModelOffloadPolicy, KVCacheTierRouter, HeteroMeshPartitioner, DistributedCommHooks,
    DlDistError, ReduceOp, CollectiveWork, CollectiveOps, P2POp,
    DdpOptions, DDPCommHookType, PowerSGDState, DdpJoin,
    BackwardPrefetch, StateDictType, FsdpMixedPrecision, FsdpWrapPolicy, Fsdp2Options,
    ElasticLaunchConfig, ElasticAgent,
    DlCompileOptions, DlCompilerTools, DlCompileReport,
    QScheme, QConfigMapping, QuantizerBackend, Quantizer,
    OnnxExportOptions, TFLiteQuantSpec
};
```


## 2.1 Compilation: modes, backends, guards and graph breaks

```vetra
$struct: DlCompileOptions {
    u32 cache_size_limit <- 8u;                 # distinct compiled specialisations per function before falling back to eager
    bool fail_on_recompile <- false;            # true: exceeding cache_size_limit is ERR_DLDIST_COMPILE_RECOMPILE_LIMIT
    bool epilogue_fusion <- true;
    bool max_autotune_gemm <- false;            # benchmark GEMM/conv template candidates (compile-time cost)
    bool cudagraphs <- false;                   # capture the compiled region once; replay with O(1) host cost
    bool shape_padding <- false;                # pad matmul dims to hardware multiples (8/16/64) when profitable
    Option[str] cache_dir <- None;              # on-disk compiled-artifact cache keyed by (graph hash, device, driver)
    Option[$dict] backend_options <- None;
}

$cls: "DlCompilerTools" {
    $mtd: "reset"() -> void;                                                     # clear compiled-code caches and guards
    $mtd: "explain"(Module model, &$arr[TorchTensor[Any]] example_inputs) -> DlCompileReport;   # graphs, breaks, guards, reasons
    $mtd: "mark_dynamic"(&TorchTensor[Any] t, i64 dim, Option[i64] min <- None, Option[i64] max <- None) -> void;
    $mtd: "mark_static"(&TorchTensor[Any] t, i64 dim) -> void;
    $mtd: "allow_in_graph"(Fn[Any(Any)] f) -> void;                              # treat f as an opaque graph node
    $mtd: "disable"(Fn[Any(Any)] f) -> Fn[Any(Any)];                             # run f eagerly, forcing a graph break around it
    $mtd: "cudagraph_mark_step_begin"() -> void;
}

$struct: DlCompileReport { u32 graph_count; u32 graph_break_count; $list[str] break_reasons; $list[str] guards; u32 op_count; }
```

| `mode` | Meaning | Compile cost | Run cost |
| :--- | :--- | :--- | :--- |
| `"default"` | fuse pointwise/reduction chains, template matmul/conv | low | good |
| `"reduce-overhead"` | `default` + `cudagraphs <- true` (small-batch inference, launch-bound) | low | lowest host overhead; requires static shapes/addresses |
| `"max-autotune"` | autotune GEMM/conv tile sizes + cudagraphs | high (minutes) | best |
| `"max-autotune-no-cudagraphs"` | autotune without graph capture | high | best on dynamic-address workloads |

| `backend` | Target | Notes |
| :--- | :--- | :--- |
| `"inductor"` | CPU (vectorised AVX2/AVX-512/NEON/SVE loops), GPU (generated Triton-style kernels), MPU/NPU via the tensor engine | default; fuses and tiles per device |
| `"aot_eager"` | eager ops on the traced graph | debugging: isolates tracing from codegen |
| `"cudagraphs"` | eager kernels + graph capture | no fusion |
| `"onnxrt"` / `"tensorrt"` | hand-off to an ONNX Runtime / TensorRT engine for inference | static shapes preferred |
| `"xla"` | HLO lowering for TPU / XLA devices | used by `tf_function_xla` |
| `"vetra-native"` | lowers through the compilation/tensor engines ([`tensor-engine.md`](../../engines/tensor-engine.md), [`compilation-engine.md`](../../engines/compilation-engine.md)) directly to the target ISA | no external code generator |

- **Guards**: a compiled artifact is valid for a tuple of guards (tensor dtype/device/rank, static dims, symbolic-shape constraints, `$param` identity, Python-level constants, global config). A failed guard triggers recompilation; after `cache_size_limit` specialisations the function runs eagerly (or `ERR_DLDIST_COMPILE_RECOMPILE_LIMIT` when `fail_on_recompile`). `dynamic <- true` (or `mark_dynamic`) makes dims symbolic (`s0`, `s1`, ...) with `0/1` specialisation unless a range excludes them.
- **Graph breaks** come from: data-dependent control flow (`if t.sum() > 0`), `.item()`/`.tolist()` on tensors, unsupported builtins, mutation of non-tracked globals, calls into disabled functions. `fullgraph <- true` turns any break into `ERR_DLDIST_COMPILE_GRAPH_BREAK` whose message names the offending construct and source location; `explain` lists all breaks without failing.
- **Execution class**: `torch_compile` returns the wrapped `Module` immediately; the *first call* compiles on a background `$tc` lane (<= 15% CPU budget, same cap as the WUBE shadow ring) while that call runs the eager path, then installs the compiled artifact with a single atomic pointer store. A caller that needs the compiled code before proceeding awaits `DlCompiler::warmup(&compiled, &inputs)` (ASYNC).
- **`DlCompileConfig` compatibility**: the fields of the original struct (`mode`, `fullgraph`, `dynamic`, `backend`) keep their meaning; the options of this section ride in `DlCompileOptions` passed through `DlCompiler::torch_compile_with(model, &cfg, &opts)`.

## 2.2 FX: graph IR, transformation and interpretation

- **Node kinds**: `placeholder` (graph input), `get_attr` (read a `$param`/`$pbuf`/constant by dotted path), `call_function` (free function target), `call_module` (submodule `$fw`), `call_method` (method on the first argument), `output`. Every node has `args`/`kwargs` (nodes or constants), a unique `name`, `meta` (`val` shape/dtype/device, `stack_trace`, `nn_module_stack`), and a use-def list. The IR is SSA: a node is defined once, before its uses.
- **Graph editing API** (COMPUTE): `create_node(op, target, args, kwargs, name)`, `placeholder`, `call_function`, `call_module`, `get_attr`, `output`, `erase_node`, `inserting_before(node)`, `inserting_after(node)` (scoped insertion points), `node_copy(node, arg_transform)`, `graph_copy(other, val_map)`, `replace_all_uses_with`, `nodes_by_op(op)`, `lint()`, `eliminate_dead_code()` (returns `true` if anything was removed; impure nodes such as in-place ops and collectives are kept), `to_source()` (readable Vetra source of the `$fw`; `FxGraphModule::recompile` regenerates the `$fw`).
- **`FxTracer::symbolic_trace(root)`** records operations on proxy values; it **cannot** follow data-dependent control flow or `.item()`: those raise `ERR_DLDIST_FX_INVALID_GRAPH` with the node and source line; wrap helper functions with `wrap` to keep them as single `call_function` nodes, and use `concrete_args` to specialise on constants.
- **`FxInterpreter::run`** executes nodes one by one (hooks for per-node profiling, shape propagation `ShapeProp`, debugging, quantisation calibration); `FxTransformer` is the interpreter that builds a new graph (a pass = a transformer subclass or an in-place edit).
- **Pattern rewriting**: `FxSubgraphRewriter::replace_pattern(gm, pattern, replacement)` matches the pattern's dataflow subgraph (isomorphism with placeholder wildcards and optional `match_filters`) and splices the replacement, returning the list of `Match` records. `fuse_conv_bn` folds `BatchNorm` statistics into the preceding `Conv` weights/bias for eval mode: `w' = w · γ/√(σ²+ε)`, `b' = (b - μ) · γ/√(σ²+ε) + β` (per output channel).
- `split_module(gm, root, split_callback)` partitions a graph into submodules (the basis of pipeline-stage extraction: `PipelineStage` construction splits a model at user-chosen split points and checks that activations crossing stages are tensors).
- Passes registered with `DistributedCommHooks::register_fx_pass_hook(pass_name, hook)` run in the named compiler pipeline slot (`pre_grad`, `post_grad`, `joint_graph`, `pre_lowering`); a pass hook that mutates the graph must keep `lint()` clean or the compile fails with `ERR_DLDIST_FX_INVALID_GRAPH`.

## 2.3 `ExportedProgram`, dynamic dimensions and TorchScript

- `export_model(mod, args, dynamic_shapes)` traces with symbolic shapes into a **functional, ATen-level, pre-dispatch IR** (`ExportedProgram`): `graph_module` (FX), `graph_signature` (which inputs are user inputs / parameters / buffers / constants; which outputs are user outputs / mutated buffers), `state_dict` (`$pdict[str, Any]`), `range_constraints` (symbol -> `[min, max]`), `example_inputs`. Mutation is made explicit (buffer mutation appears as an extra output). Unsupported constructs raise `ERR_DLDIST_EXPORT_UNSUPPORTED_OP` (no graph breaks are allowed, unlike `torch_compile`).
- `dynamic_shapes` maps input name -> `{dim: ExportDynamicDim}`. `ExportDynamicDim::new(name, min, max)` creates a named symbol (two dims with the same name are asserted equal); `ExportDynamicDim::auto(min, max)` lets the exporter infer relationships. Bounds are enforced as **runtime asserts** inserted in the exported graph (`ERR_DLDIST_EXPORT_SHAPE_VIOLATION`); a dimension that the trace specialises (always `1`, or used in control flow) is rejected if declared dynamic with `strict` set.
- `run_decompositions(table)` lowers to Core ATen (≈ 180 operators) or to a custom decomposition table; `module()` returns an executable `Module`; `save(path)` / `load(path)` write/read the `.vtg` traced-graph format of [`std-model-format-and-serialization-library.md`](std-model-format-and-serialization-library.md) (ASYNC, durable only with `durable <- true`).
- `TorchScriptModule`: `trace` records one execution (control flow is baked in), `script` compiles the Vetra subset (control flow preserved, no dynamic attribute creation); `freeze` inlines parameters/attributes as constants, `optimize_for_inference` applies conv-bn folding, op fusion and removes dropout; `save` writes the `.vtg`-compatible archive. TorchScript is **maintenance-mode** (new work targets `ExportedProgram`).
- **`CUDAGraph`** (`capture_begin`/`capture_end`/`replay`): during capture, allocation must come from the graph's private pool (`ERR_DLDIST_CUDAGRAPH_CAPTURE` on a fresh allocation, sync, host callback or RNG consumption without a registered graph-safe generator). Replay launches the whole captured kernel sequence with one host call; inputs are updated by copying into the captured **static input buffers** (their `$vmem` addresses are pinned for the graph's lifetime).

## 2.4 Quantization: observers, schemes, QAT and PT2E

```vetra
$enum: QScheme { PER_TENSOR_AFFINE, PER_TENSOR_SYMMETRIC, PER_CHANNEL_AFFINE, PER_CHANNEL_SYMMETRIC, PER_CHANNEL_AFFINE_FLOAT_QPARAMS }
# Quantized dtypes are members of the single `TensorDType` enum (std-matrix-tensor-library.md): QInt8, QUInt8, QInt32 (+ Float16 for fp16 quantization).
# There is no separate quantized-dtype enum; `quint4x2` is the packed two-nibbles-per-UInt8 storage form requested with `bits <- 4` on a QConfig/observer, not a TensorDType member.

$struct: QConfigMapping { Option[QConfig] global_config <- None; $dict[str, QConfig] module_type_configs <- {}; $dict[str, QConfig] module_name_configs <- {}; $dict[str, QConfig] object_type_configs <- {}; }

$cls: "QuantizerBackend" {
    # PT2E quantizers (each annotates an FxGraphModule with target-specific QDQ rules)
    $static $method: "xnnpack"(bool is_per_channel <- true, bool is_dynamic <- false, bool is_qat <- false) -> Quantizer;
    $static $method: "x86_inductor"(bool is_qat <- false) -> Quantizer;
    $static $method: "arm_ethos_u"(str config <- "u55") -> Quantizer;
    $static $method: "hexagon"() -> Quantizer;
    $static $method: "vetra_native"(TensorDType weight_dtype <- TensorDType::QInt8, TensorDType activation_dtype <- TensorDType::QUInt8) -> Quantizer;
}
```

- **Affine mapping**: `q = clamp(round(x/s) + z, qmin, qmax)`, `x ≈ s(q - z)`. For min/max `[a, b]` (forced to include `0`): `s = (b - a)/(qmax - qmin)`, `z = qmin - round(a/s)`; symmetric schemes fix `z = 0` (`qint8`: `s = max(|a|,|b|)/127`, restricted range `[-127, 127]` for weights). Range tables: `quint8 [0,255]`, `qint8 [-128,127]`, `quint4x2 [0,15]`, `qint32` used for bias (`s_bias = s_act · s_w`, `z = 0`).
- **Observers**: `MinMaxObserver` (global min/max), `MovingAverageMinMaxObserver` (EMA with `averaging_constant <- 0.01`; for QAT activations), `PerChannelMinMaxObserver` (`ch_axis` = output channel for weights), `HistogramObserver` (`bins <- 2048`, minimises L2 quantisation error over clipping thresholds; `O(bins²)` per `calculate_qparams`), `PlaceholderObserver` (records dtype only; dynamic quantization computes qparams at runtime per batch). Observer state lives in `$pbuf` so it is checkpointed and replicated like any buffer; `calculate_qparams` is COMPUTE.
- **Eager flow**: `fuse_modules` (conv+bn+relu, linear+relu) -> `prepare(model, qconfig)` inserts observers -> **calibration**: run representative batches -> `convert(model)` swaps float modules for quantized ones (`DeQuantStub` at the output). `prepare` without calibration followed by `convert` is `ERR_DLDIST_QUANT_NOT_PREPARED`. **QAT**: `prepare_qat` inserts `FakeQuantize` (forward: quantise-dequantise; backward: straight-through estimator masked to the clipping range), observers are frozen after `disable_observer` (typically after epoch ~3) and BN statistics after `freeze_bn_stats`.
- **PT2E flow**: `export_model` -> `prepare_pt2e(gm, quantizer)` (annotate, insert observers on the exported graph) -> calibrate -> `convert_pt2e` (lower QDQ pairs) -> `torch_compile` or lower through a delegate. The quantizer decides which op patterns are quantizable (conv/linear/add/cat/pooling); unsupported combinations return `ERR_DLDIST_QUANT_UNSUPPORTED`.
- **Dynamic quantization** (`quantize_dynamic`): weights `qint8` per-tensor/per-channel, activations quantised per batch at runtime; supported for `Linear`, `LSTM`, `GRU`, `Embedding(Bag)`; needs no calibration data. **Weight-only** low-bit schemes (int4/NF4/AWQ/GPTQ/GGUF) are in [`std-quantization-compression-library.md`](std-quantization-compression-library.md).
- Numerical contract: integer matmul accumulates in `i32`, requantisation multiplies by the fixed-point scale `M = s_x s_w / s_y` (`M = M0 · 2^-n`, `M0` a `Q31` mantissa) with round-half-away-from-zero; `convert` + `fuse_conv_bn_eval` outputs match a float reference to within `1` quantum of the output scale on calibration data.

## 2.5 Interchange and edge export: ONNX, SavedModel, TFLite

```vetra
$struct: OnnxExportOptions {
    u32 opset_version <- 18u;                 # supported range 14..21; higher opset needed for an op -> ERR_DLDIST_ONNX_OPSET
    bool do_constant_folding <- true;
    bool dynamo <- true;                      # export through ExportedProgram (true) or the legacy tracer (false)
    Option[$dict] dynamic_axes <- None;       # name -> {axis: symbolic name}
    bool training <- false;                   # true keeps dropout/BN in training mode
    u64 external_data_threshold_bytes <- 2147483648u64;   # tensors above this go to sidecar files (protobuf 2 GiB limit)
    bool verify <- false;                     # re-run with the reference runtime and compare (atol 1e-5, rtol 1e-3)
    Option[$dict] custom_opsets <- None;
}

$struct: TFLiteQuantSpec {
    str mode <- "dynamic_range";              # "dynamic_range" | "float16" | "full_integer" | "int16_activations"
    Option[str] inference_input_type <- None; # "int8" | "uint8" | "float32"
    Option[str] inference_output_type <- None;
    bool allow_float_fallback <- false;       # full_integer: keep unsupported ops in float instead of failing
}
```

- **ONNX**: `OnnxExporter::export(model, args, f, opset_version, dynamo, dynamic_axes)` is ASYNC (graph capture on a `$tc` lane, serialisation streamed); the file is created atomically (temp + rename; `fsync` only with `durable`). With `dynamo <- true` it runs `export_model` + `run_decompositions` then maps Core ATen to ONNX operators; operators without a lowering produce `ERR_DLDIST_EXPORT_UNSUPPORTED_OP` listing every missing op at once (not just the first). Initializers larger than `external_data_threshold_bytes` are written next to the model as raw files referenced by relative path.
- **SavedModel**: `save(obj, export_dir, signatures)` traces each `tf.function`-style entry point into a concrete function (fixed input signature), stores weights as a checkpoint plus the graph; `load` restores callable signatures (default `serving_default`). Retracing on a new shape signature is a recompile (guarded like Section 2.1).
- **TFLite**: `from_keras_model`/`from_saved_model` -> `set_optimizations` -> optional `set_representative_dataset` -> `convert`. Modes: `dynamic_range` (weights int8, activations float; no data), `float16` (weights fp16), `full_integer` (all int8 using calibration over `~100-500` representative samples; missing generator -> `ERR_DLDIST_TFLITE_CONVERT`), `int16_activations` (16x8). `TFLiteInterpreter` exposes `get_input_details`/`get_output_details` (shape, dtype, `quantization = (scale, zero_point)`), `resize_tensor_input`, `allocate_tensors` (must follow every resize), `invoke`; delegates (`gpu`, `nnapi`, `xnnpack`, `coreml`, `hexagon`) that are unavailable return `ERR_DLDIST_DELEGATE_UNAVAILABLE` at `apply_to_interpreter` (not a silent CPU fallback unless `allow_fallback <- true` in `options`).
- **Execution class**: `convert`/`export`/`save`/`load` are ASYNC (CPU-heavy, optionally file I/O); `allocate_tensors`/`set_tensor`/`get_tensor` are COMPUTE; `invoke` is ASYNC when the delegate is an accelerator, COMPUTE on the CPU kernel path.

## 2.6 Paged KV cache, offload watermarks and heterogeneous partitioning

- **Block geometry**: the pool is divided into fixed-size blocks of `block_size <- 16` tokens; one block stores K and V for all layers: `block_bytes = 2 · n_layers · n_kv_heads · head_dim · block_size · sizeof(dtype)`. Example: 32 layers, 8 KV heads, `head_dim` 128, `float16`: `2·32·8·128·16·2 = 2,097,152 B` = **2 MiB per block** (128 KiB per token). A sequence owns a **block table** (`seq_id -> [physical block ids]`); logical token `t` lives in block `t / block_size` at offset `t % block_size`.
- **Prefix sharing**: each full block is hashed (`chain hash = H(parent hash, token ids)`); an identical prefix maps to the same physical block (reference-counted, copy-on-write on divergence). Deduplicated blocks are stored once as an `Origin`, and per-tenant adapters add a compact `delta` (engine-owned mechanism; the library only sees the block ids).
- **Eviction/spill** (`evict_and_spill_cold_blocks(target_free_vram_bytes)`): candidates are blocks with refcount `0` or owned by parked sequences; policy is LRU by last-attended step with *hot-window pinning* (`pin_hot_kv_window` protects `[token_start, token_end)` of a sequence, e.g. the attention-sink + recent window). Victims move `$tier1_vram -> $tier2_dram -> $tier3_cxl -> $tier5_storage` (compressed on the way down when `$tier4_zram` is enabled); logical block ids never change, only the residency recorded in the block table. Returns the number of bytes freed; if even after spilling every tier is full the call fails with `ERR_DLDIST_KV_BLOCK_EXHAUSTED` and the scheduler must preempt a sequence (recompute or swap-out).
- **Watermarks**: `gpu_high_watermark`/`cpu_high_watermark` in `(0, 1]` (default `0.85`); the router starts spilling when device occupancy exceeds the high mark and stops at `high - 0.05`. `high <= 0`, `> 1`, or a CPU mark below the GPU mark with `allow_cpu_gpu_kernel_spill` disabled is `ERR_DLDIST_OFFLOAD_POLICY`.
- **`reroute_prefill_to_cpu_or_gpu`** chooses where a prefill runs (`"auto"` compares estimated TTFT: `tokens · flops_per_token / device_flops` plus KV transfer time) and returns `"cpu"` or `"gpu"`.
- **`HeteroMeshPartitioner::partition_layers_and_experts`** assigns contiguous layer ranges (dense) and whole experts (MoE) so that the percentages are met in *time*, not parameter count: it profiles each device class (`AMX/AVX-512`, tensor cores, NPU tiles) with a short microbenchmark, then solves a min-makespan partition (`O(L·D)` DP over `L` layers, `D` devices) with the cross-device activation transfer cost added at each boundary. `cpu_pct + gpu_pct + mpu_pct` must equal `1.0 ± 1e-6` (`ERR_DLDIST_OFFLOAD_POLICY` otherwise). `enable_direct_cross_tier_fetch` lets a kernel read another device's tier directly (no staging copy) when the interconnect supports it (PCIe P2P, NVLink, CXL.mem); otherwise it is a no-op reported through the return status.

## 2.7 Hooks (`$std::hooks`)

`RemovableHandle` (from [`std-hooks-library.md`](../core/std-hooks-library.md)) is returned by every registration; `remove()` is idempotent and COMPUTE. Comm hooks run on the reducer routine once per bucket; FX pass hooks run at compile time in the pass slot named in Section 2.2. Registration from inside a running hook of the same family is `ERR_DLDIST_HOOK_REENTRANT`. Hooks must not allocate from the gradient bucket's arena and must not `$await` a handle created outside the hook.

---

# 3. REFERENCE: PARITY MAP, CONTRACTS, EDGE CASES, EXAMPLES, PERFORMANCE & MIGRATION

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
| `DistributedDataParallel` | `2(N-1)/N · P` ring all-reduce per step | Replicated `$param` + bucketed `$preg` | One process/rank per GPU; `no_sync()` skips collective | `DlDistError` |
| `FullyShardedDataParallel` (`fully_shard`) | `3P · (N-1)/N` (all-gather + reduce-scatter) | `$pshard` local shard (`1/N` `$param`); temporary unshard in `$preg` | Rank-synchronized; `reshard_after_forward` frees gathered weights | `DlDistError` |
| `Schedule1F1B` / `ScheduleZBVZeroBubble` | `O(microbatches + stages)` | Stage-local `$param` + `$static` non-`$p*` captures in `$ppl` | Rank-synchronized send/recv across `pp_mesh` | `PplStaticViolationError` |
| `CUDAGraph::capture_begin` / `replay` | `O(ops)` capture; `O(1)` host launch on replay | Static `$vmem` addresses required during capture | Single stream; no dynamic allocation inside capture | `DlDistError` |
| `ExportedProgram::export_model` | `O(graph_nodes)` | Bundles `FxGraphModule` + `$pdict` `state_dict` | Pure export; model should be in `.eval()` | `DlDistError` |
| `OnnxExporter::export` / `TFLiteConverter::convert` | `O(graph_nodes + weights)` | Serializes weights to disk or `$buf[u8]` | Exclusive read of model | `DlDistError` |
| `CollectiveOps::*` | ring `2(N-1)/N · P` bytes/rank (all-reduce) | caller's `$preg`/`$param` view; pinned staging in `$tier2_dram` | ordered per group; ASYNC | `DlDistError` (`ERR_DLDIST_COLLECTIVE_*`) |
| `DeviceMesh` / `DTensorOps` | planning `O(mesh)`; redistribute per 1.2 | `$pshard` = global logical address + local shard | COMPUTE planning, ASYNC data movement | `DlDistError` (`ERR_DLDIST_MESH_SHAPE`, `ERR_DLDIST_PLACEMENT_INVALID`) |
| `AoQuantization::*` / observers | `O(calibration · graph)` | observer state in `$pbuf`; converted weights new `$param` | calibration single-threaded per module | `DlDistError` (`ERR_DLDIST_QUANT_*`) |
| `DlCompiler::torch_compile_with` | `O(graph)` compile on background lane | compiled artifact cached in `$tier2_dram`/disk | atomic pointer install | `DlDistError` (`ERR_DLDIST_COMPILE_*`) |
| `KVCacheTierRouter` | `O(blocks)` | Deduplicates prefix blocks (engine `Origin ± delta` mechanism) | Lock-free EBR read; `$mut` on eviction/spill | `DlDistError` (`ERR_DLDIST_KV_BLOCK_EXHAUSTED`, `ERR_DLDIST_OFFLOAD_POLICY`); `$vmem` tier faults `E8309`–`E8314` |

## 3.3 Edge Cases & Collective Semantics

1. **`ProcessGroupOps::init_process_group` & cleanup**: every rank must call `init_process_group` with matching `world_size` and distinct `rank` before collectives; always call `destroy_process_group()` before exit to avoid NCCL/TCP hangs.
2. **Deadlocks in `DDP` (`find_unused_parameters`)**: if conditional control flow skips a `$param` during `$fw()`, `DDP` with `find_unused_parameters: false` hangs waiting for its gradient bucket; set `find_unused_parameters: true` only when branches are genuinely dynamic.
3. **`CUDAGraph` address invariance**: the `$vmem` relocator must not move buffers captured inside a `CUDAGraph` region; `capture_begin()` pins the graph's `$vmem` arena for the graph's lifetime (a relocation attempt is refused, not deferred).
4. **`ExportDynamicDim` bounds**: `ExportedProgram::export_model` enforces `min_val <= dim <= max_val` at runtime; `0/1` specialization occurs automatically if `min_val == max_val == 1`.
5. **TFLite integer quantization**: `TFLiteConverter::convert` with `OPTIMIZE_FOR_SIZE` and a `set_representative_dataset` generator calibrates activation ranges; omitting the representative dataset falls back to dynamic-range (weights-only) quantization.
6. **Elastic KV-cache spill (`KVCacheTierRouter`)**: when `gpu_high_watermark` (`0.85`) is exceeded, cold KV blocks spill to `$tier2_dram` or `$tier5_storage` without changing logical `$vmem` pointers.
7. **Uneven shards**: `Shard(dim)` on a dimension not divisible by the mesh size pads the last shard in non-strict mode; `all_gather_into_tensor` then returns padded length and the `DTensor` records `global_shape` to trim; `strict` mode fails with `ERR_DLDIST_SHARD_UNEVEN`.
8. **Mixed precision reductions**: with `reduce_dtype <- bfloat16`, gradients accumulate across ranks in bf16 (about `3` decimal digits); keep `float32` for the reduce dtype when training to a tight loss tolerance.
9. **`init_process_group` ordering**: `new_group` must be called by all `WORLD` ranks in the same order; a rank that skips it makes the sequencer report `ERR_DLDIST_COLLECTIVE_MISMATCH` at the next collective.
10. **Export in `train()` mode**: exporting a model with active dropout/BN-training bakes random/stat-update ops into the graph; call `.eval()` first (`OnnxExportOptions.training <- false`).
11. **Quantised BatchNorm**: BN must be folded into the preceding conv (`fuse_conv_bn_eval`) before PTQ/QAT conversion; unfused BN after a quantised conv is `ERR_DLDIST_QUANT_UNSUPPORTED` for integer-only backends.
12. **TFLite `allocate_tensors`**: must be called after `resize_tensor_input` and before `set_tensor`; calling `set_tensor` first returns `ERR_DLDIST_TFLITE_CONVERT` (invalid interpreter state).

## 3.4 Worked Example — 2D Mesh (`FSDP2` + `TP`) & `ExportedProgram` / `OnnxExporter`

```vetra
$import: { $std::dl; }

$fn: train_fsdp_and_export($mut Module model, &TorchTensor[float32] sample_x) -> Result[void, DlDistError] {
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
  - **Export numerical parity**: compare `ExportedProgram`, `OnnxExporter`, and `TFLiteInterpreter` outputs against eager `Module::$fw` across dynamic batch sizes.
  - **Benchmarks**: measure scaling efficiency (`tokens/s` across 1..8 GPUs), `CUDAGraph` replay speedup on small-batch inference, and `KVCacheTierRouter` spill/recall latency.
- **Cross-links**: [`std-dl-library.md`](std-dl-library.md), [`std-quantization-compression-library.md`](std-quantization-compression-library.md), [`std-model-format-and-serialization-library.md`](std-model-format-and-serialization-library.md).


## 3.6 Collective Step and Traffic Counts (verified by simulation)

Method: a pure-Python message-level simulation of ring all-reduce (reduce-scatter then all-gather, each step every rank sends one chunk of `n/p` elements to its right neighbour), of recursive-doubling all-reduce, and of the alpha-beta cost formulas; results checked against an independent element-wise sum for `p` in {2, 3, 4, 8, 16} (ring) and {2, 4, 8, 16} (recursive doubling). This confirms the formulas of Section 1.1 and adds the exact step counts.

| Algorithm (`p` ranks, `n` bytes) | Steps | Bytes sent per rank | Verified |
| :--- | :--- | :--- | :--- |
| Ring all-reduce | `2(p-1)` (`p-1` reduce-scatter + `p-1` all-gather): 2, 4, 6, 14, 30 for p = 2, 3, 4, 8, 16 | `2(p-1)/p * n`: 1.0n, 1.333n, 1.5n, 1.75n, 1.875n (identical on every rank) | simulation, exact |
| Recursive doubling (power-of-two `p`) | `log2 p` | `log2 p * n` (full vector each step) | simulation, exact |
| Recursive halving + doubling (Rabenseifner) | `2 log2 p` | `2(p-1)/p * n` | formula only (cost model) |
| Reduce-to-root then broadcast (binary tree) | `2 floor(log2 p)` for a balanced binary tree | up to `n` per link per direction | formula only |
| Gather to one rank | 1 round | root receives and sends `(p-1)n` each | the link bottleneck that motivates ring/tree |

Cost model `T = alpha*steps + beta*bytes` with `alpha = 1 us`, `1/beta = 25 GB/s` (illustrative constants, not measurements), `p = 64`: for `n = 1 KB` recursive doubling `6.2 us` vs ring `126 us`; for `n = 1 MB` Rabenseifner `91 us` < ring `205 us` < recursive doubling `246 us`; for `n = 1 GB` ring `78.9 ms` ~ Rabenseifner `78.8 ms` << recursive doubling `240 ms`. This is why `VETRA_COLL_ALGO` selection (Section 1.1) switches from latency-optimal to bandwidth-optimal algorithms as `n` grows. The ring bandwidth term is `< 2n` for every `p` and tends to `2n`, independent of `p`; its latency term grows linearly (`2(p-1)` steps: 8190 at p = 4096), which is the reason for tree algorithms at large scale.

Not verified (documentation-level only): NCCL's protocol thresholds, double-binary-tree channel layout (from the Sanders et al. construction; NCCL publishes only a description), NVLS (NVLink SHARP) `multimem` reductions, Gloo `shm`/`tcp` transports and their syscall sequences (`epoll_wait`, `sendmsg`/`recvmsg`: standard Linux calls, numbers 232/46/47 on x86-64, not run), and any assembly attributed to `c10d::Reducer` or `ProcessGroupGloo` in informal sources (not derived from the real source; `Reducer` is C++ using `std::atomic`/mutex and a 25 MB default bucket cap `bucket_cap_mb=25`, which is documented PyTorch behaviour).


---

## ADDENDUM (add-only): UNIFIED COMPUTE AND MEMORY

Multi-device sharding and collectives are scheduled by the unified scheduler (doc 32 Section 5): shards by relative peak and load, peer copies preferred, all-reduce inserted after gradient accumulation (doc 32 Section 10); deploy images carry `required_caps`/`preferred_caps` and fat binaries (doc 30 Section 7).

Set: [`30`](../../platform/vvm/30-unified-compute-and-memory-backend-targets.md) targets · [`31`](../../platform/vvm/31-unified-compute-and-memory-model.md) memory · [`32`](../../platform/vvm/32-unified-compute-and-memory-scheduler.md) scheduler · [`33`](../../platform/vvm/33-unified-compute-and-memory-command-routing.md) commands, state machines, errors `E9900..E9979` (PENDING owner confirmation) · [`34`](../../platform/vvm/34-unified-compute-and-memory-worked-example.md) example · [`35`](../../platform/vvm/35-unified-compute-and-memory-gaps.md) gaps. Status: DESIGN.


## Additional source libraries: model serving (add-only mapping rows)

Libraries of the same function that were not yet named in this document. Each maps to the existing public names of this module family; no new module is created.

| Source library | What it does | Vetra equivalent |
| :--- | :--- | :--- |
| `bentoml` | packages models as services | dl deploy module (service wrapper) with the backend api module |
| `tritonclient` | client of a model inference server | http client module with tensor serialization |
| `ctransformers` | runs quantized language models on cpu | quantization compression module runtimes |
