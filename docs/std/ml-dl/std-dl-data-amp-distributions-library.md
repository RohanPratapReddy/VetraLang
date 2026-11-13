# DL PACKAGE MEMBER: DATA PIPELINES (`DataLoader` / `tf.data`), AMP, CHECKPOINTING & DISTRIBUTIONS ($std::dl::data, tf_data, amp, distributions)

- **NOTE**: Member #4 of the **`std-dl`** Standard Library Package ([`std-dl-library.md`](std-dl-library.md), `$default` scope). For the exhaustive standalone **DataLoader & TensorData** specification (covering all `torch.utils.data`, `torchdata` DataPipes, `tf.data`, Parquet/Arrow/Safetensors/HDF5/LMDB/WebDataset/mmap streaming, `$vmem` zero-copy prefetching, and resumable single-slot hot checkpointing), see [`std-dataloader-and-tensordata-library.md`](std-dataloader-and-tensordata-library.md) (`$std::data` / `$std::tensordata`). Backed cleanly by [`AsyncPrefetchWorkerPool`](../core/std-concurrency-library.md), [`TfRecordReader`/`Writer`](../file/std-file-sqlite-hdf5-binary-library.md), and [`TorchDistributionEngine`](../math/std-advmath-combinatorics-prob-library.md).
- **NOTE**: Activation checkpointing stages boundary activations cleanly in **`$preg` / `$parray`**, `GradScaler` operates on **`$preg`** gradient registers, and reparameterized distribution samples (`rsample`) return **`$preg`** tensors propagating VJP gradients strictly back to **`$param`** parameters.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax (`__xxx`) is strictly forbidden.
- **NOTE (execution model, Hyper-Async)**: batch production is `ASYNC`: `DataLoader::next_batch_async` / `TfDataset::next_async` return `$handle[Result[T, DlDataError]]` completing via `$intr_cycle`; the `$iter`-returning forms (`iter_batches`, `iter_stream`) are sugar that `.await` each element on the calling routine. `Dataset::get_item` on an in-memory `TensorDataset` is `COMPUTE`; on storage-backed datasets it is `ASYNC` (`get_item_async`). Samplers, `default_collate` (host copy), `AutocastGuard`, `GradScaler::scale`/`unscale_`/`step`/`update`, `ActivationCheckpoint`, `DistributionConstraint::check` and every distribution method are `COMPUTE`. **No call in this document is a `SYNC-GATE`** (the engine-owned gates touched indirectly are the TLB/page-table commit on `$vmem` growth and the atomic `__pipeline__` slot commit when a stage is scheduled on a `$ppl`).
- **NOTE (error band)**: this document owns `DlDataError` (`@error_band("E6370..E6399")`, claimed in `band-claims.txt`, inside the `E6000..E6499` DL band; prefix `ERR_DLD_`). The autograd-container errors it also raises (`NonParametricContainerError` `E6001`, `GradientPathCutError`, `ShapeMismatchForwardError`) stay owned by [`std-dl-library.md`](std-dl-library.md) `DlError`. See Section 3.1.
- **NOTE (receivers)**: the document mixes `$self_ref`, `$self_mut` and `$mut self` receiver spellings inherited from earlier rounds; they are kept as written (gap `R2-A5-02`). Closure literals are anonymous `$fn` (gap `R2-A3-12`). `Vec[uint8]` in earlier text means `$buf[uint8]`.

---

# 1. PYTORCH `torch.utils.data` & TENSORFLOW `tf.data.Dataset` (`$std::dl::data`, `tf_data`)

```vetra
$trait: Dataset[T]         { $fn:"len"($self_ref) -> usize; $fn:"get_item"($self_ref, usize index) -> T; }
$trait: IterableDataset[T] { $fn:"iter_stream"($self_ref) -> $iter[T]; }

$cls: "TensorDataset"  { $mtd: "new"(&$arr[TorchTensor[Any]] tensors) -> TensorDataset; }
$cls: "ConcatDataset"[T] { $mtd: "new"(&$arr[Dataset[T]] datasets) -> ConcatDataset[T]; }
$cls: "ChainDataset"[T]  { $mtd: "new"(&$arr[IterableDataset[T]] datasets) -> ChainDataset[T]; }
$cls: "Subset"[T]      { $mtd: "new"(Dataset[T] dataset, &$arr[usize] indices) -> Subset[T]; }
$cls: "StackDataset"   { $mtd: "new"(&$dict datasets) -> StackDataset; }

$trait: Sampler             { $fn:"iter_indices"($self_ref) -> $iter[usize]; $fn:"len"($self_ref) -> usize; }
$cls: "SequentialSampler"   { $mtd: "new"(usize data_source_len) -> SequentialSampler; }
$cls: "RandomSampler"       { $mtd: "new"(usize data_source_len, bool replacement <- false, Option[usize] num_samples <- None) -> RandomSampler; }
$cls: "SubsetRandomSampler" { $mtd: "new"(&$arr[usize] indices) -> SubsetRandomSampler; }
$cls: "WeightedRandomSampler"{ $mtd: "new"(&$arr[float64] weights, usize num_samples, bool replacement <- true) -> WeightedRandomSampler; }
$cls: "BatchSampler"        { $mtd: "new"(Sampler sampler, usize batch_size, bool drop_last <- false) -> BatchSampler; }
$cls: "DistributedSampler"  { $mtd: "new"(usize dataset_len, Option[i32] num_replicas <- None, Option[i32] rank <- None, bool shuffle <- true, u64 seed <- 0u) -> DistributedSampler; $mtd: "set_epoch"($mut self, u32 epoch) -> void; }

$struct: WorkerInfo { u32 id; u32 num_workers; u64 seed; }

$cls: "DataLoader"[T] {
    $field: usize batch_size; $field: u32 num_workers; $field: bool pin_memory;
    $mtd: "new"(Dataset[T] dataset, usize batch_size <- 1u, bool shuffle <- false, Option[Sampler] sampler <- None, u32 num_workers <- 0u, bool pin_memory <- false, bool drop_last <- false, usize prefetch_factor <- 2u, bool persistent_workers <- false) -> DataLoader[T];
    $static $method: "random_split"[U](Dataset[U] dataset, &$arr[float64] lengths) -> $arr[Subset[U]];
    $static $method: "get_worker_info"() -> Option[WorkerInfo];
    $static $method: "default_collate"[U](&$arr[U] batch) -> TorchTensor[Any];
    $mtd: "iter_batches"($self_ref) -> $iter[T];
}

# TensorFlow tf.data.Dataset Parity ($std::dl::tf_data)
$const: i64 AUTOTUNE <- -1;
$struct: DatasetOptions { bool deterministic <- true; usize max_intra_op_parallelism <- 0u; usize private_threadpool_size <- 0u; }

$cls: "TfDataset"[T] {
    $static $method: "from_tensors"[U](U tensors) -> TfDataset[U];
    $static $method: "from_tensor_slices"[U](U tensors) -> TfDataset[U];
    $static $method: "from_generator"[U](Fn[$iter[U]()] generator) -> TfDataset[U];
    $static $method: "range"(i64 start, i64 stop, i64 step <- 1) -> TfDataset[i64];
    $static $method: "list_files"(str file_pattern, bool shuffle <- true) -> TfDataset[str];
    $static $method: "tfrecord_dataset"(&$arr[str] filenames, Option[str] compression_type <- None, i64 num_parallel_reads <- -1) -> TfDataset[$buf[uint8]];
    $static $method: "text_line_dataset"(&$arr[str] filenames) -> TfDataset[str];
    $static $method: "fixed_length_record_dataset"(&$arr[str] filenames, usize record_bytes) -> TfDataset[$buf[uint8]];
    $mtd: "map"[O]($self_ref, Fn[O(T)] map_func, i64 num_parallel_calls <- -1) -> TfDataset[O];
    $mtd: "flat_map"[O]($self_ref, Fn[TfDataset[O](T)] map_func) -> TfDataset[O];
    $mtd: "interleave"[O]($self_ref, Fn[TfDataset[O](T)] map_func, i64 cycle_length <- -1, i64 num_parallel_calls <- -1) -> TfDataset[O];
    $mtd: "filter"($self_ref, Fn[bool(T)] predicate) -> TfDataset[T];
    $mtd: "batch"($self_ref, usize batch_size, bool drop_remainder <- false) -> TfDataset[T];
    $mtd: "padded_batch"($self_ref, usize batch_size) -> TfDataset[T];
    $mtd: "unbatch"($self_ref) -> TfDataset[T];
    $mtd: "window"($self_ref, usize size, Option[usize] shift <- None) -> TfDataset[TfDataset[T]];
    $mtd: "shuffle"($self_ref, usize buffer_size, Option[u64] seed <- None) -> TfDataset[T];
    $mtd: "repeat"($self_ref, Option[i64] count <- None) -> TfDataset[T];
    $mtd: "take"($self_ref, i64 count) -> TfDataset[T];
    $mtd: "skip"($self_ref, i64 count) -> TfDataset[T];
    $mtd: "shard"($self_ref, usize num_shards, usize index) -> TfDataset[T];
    $mtd: "cache"($self_ref, str filename <- "") -> TfDataset[T];
    $mtd: "prefetch"($self_ref, i64 buffer_size <- -1) -> TfDataset[T];
    $mtd: "snapshot"($self_ref, str path) -> TfDataset[T];
    $mtd: "with_options"($self_ref, &DatasetOptions options) -> TfDataset[T];
}
```

---

# 2. AUTOMATIC MIXED PRECISION (`torch.amp` / `keras.mixed_precision`), ACTIVATION CHECKPOINTING & DISTRIBUTIONS

```vetra
# AMP Mixed Precision & Activation Checkpointing (GradScaler updates $preg; ActivationCheckpoint uses $preg/$parray)
$cls: "AutocastGuard" {
    $field: str device_type; $field: TensorDType dtype; $field: bool enabled;
    $mtd: "enter"(str device_type <- "cuda", TensorDType dtype <- TensorDType::BFloat16, bool enabled <- true) -> AutocastGuard;
    $mtd: "$exit"($mut self) -> void;
}

$cls: "GradScaler" {
    $mtd: "new"(str device <- "cuda", float64 init_scale <- 65536.0, float64 growth_factor <- 2.0, float64 backoff_factor <- 0.5, u32 growth_interval <- 2000u, bool enabled <- true) -> GradScaler;
    $mtd: "scale"($self_ref, &$preg[float32] outputs) -> $preg[float32];
    $mtd: "unscale_"($mut self, Optimizer optimizer) -> Result[void, NonParametricContainerError]; # Unscales $preg grad registers
    $mtd: "step"($mut self, Optimizer optimizer) -> void;
    $mtd: "update"($mut self, Option[float64] new_scale <- None) -> void;
}

$cls: "PrecisionPolicy" {
    $field: str name; $field: TensorDType compute_dtype; $field: TensorDType variable_dtype;
    $static $method: "set_global_policy"(str policy_name) -> void; # "mixed_float16", "mixed_bfloat16", "float32"
    $static $method: "global_policy"() -> PrecisionPolicy;
}

$enum: CheckpointPolicy { PREFER_SPEED, PREFER_SAVE, MUST_SAVE, MUST_RECOMPUTE }

$cls: "ActivationCheckpoint" {
    $static $method: "checkpoint"(Fn[$preg[float32](&$arr[$preg[float32]])] function, &$arr[$preg[float32]] args, bool use_reentrant <- false) -> $preg[float32];
    $static $method: "checkpoint_sequential"(&$plist[Module] functions, usize segments, &$preg[float32] input, bool use_reentrant <- false) -> $preg[float32];
    $static $method: "checkpoint_ppl_stage"(str stage_id, Fn[$preg[float32]($preg[float32])] stage_fn, $preg[float32] x, CheckpointPolicy policy <- CheckpointPolicy::PREFER_SAVE) -> $preg[float32];
    $static $method: "checkpoint_selective"(Fn[$preg[float32]($preg[float32])] fn_block, $preg[float32] x, &$static $arr[str] save_ops <- ["aten.mm", "aten.scaled_dot_product_attention"]) -> $preg[float32];
}

# Selective Rematerialization & O(1) Reversible Checkpointing (backed by weights-update-and-backpropagation-engine.md)
$cls: "SelectiveCheckpointPlan" {
    $field: bool binomial_sqrt_schedule;
    $field: float64 max_vram_fraction;
    $mtd: "new"(bool binomial_sqrt_schedule <- true, float64 max_vram_fraction <- 0.70) -> SelectiveCheckpointPlan;
    $mtd: "add_rule"($mut self, str op_name, CheckpointPolicy policy, u64 approx_bytes <- 0u) -> &mut Self;
    $mtd: "wrap_ppl_stage"($self_ref, str stage_id, Fn[$preg[float32]($preg[float32])] stage_fn, $preg[float32] x) -> $preg[float32];
    $mtd: "estimated_vram_savings_ratio"($self_ref) -> float64;
}

$cls: "ReversibleCheckpoint" {
    $mtd: "new"(Any f_branch, Any g_branch) -> ReversibleCheckpoint;
    $mtd: "forward"($mut self, &$preg[float32] x1, &$preg[float32] x2) -> ($preg[float32], $preg[float32]);
    $mtd: "reconstruct_and_vjp"($mut self, &$preg[float32] y1, &$preg[float32] y2, &$preg[float32] dy1, &$preg[float32] dy2) -> ($preg[float32], $preg[float32]);
}

# $ppl Pipeline-Stage Selective Activation Checkpointing & Mixed-Precision Scope
# Enforces forced-$static non-parametric capture inside $ppl / $parampipeline blocks so saved activations never sever gradients.
$cls: "PplAutocastScope" {
    $static $method: "enter_ppl_amp"(str stage_id, &$static str dtype <- "bfloat16", bool enabled <- true) -> AutocastGuard;
    $static $method: "exit_ppl_amp"(AutocastGuard guard) -> void;
}

# Distribution Constraints (torch.distributions.constraints)
$cls: "DistributionConstraint" {
    $field: str name;
    $field: bool is_discrete;
    $field: usize event_dim;
    $static $method: "real"() -> DistributionConstraint;
    $static $method: "positive"() -> DistributionConstraint;
    $static $method: "greater_than"(float64 lower_bound) -> DistributionConstraint;
    $static $method: "greater_than_eq"(float64 lower_bound) -> DistributionConstraint;
    $static $method: "less_than"(float64 upper_bound) -> DistributionConstraint;
    $static $method: "interval"(float64 lower_bound, float64 upper_bound) -> DistributionConstraint;
    $static $method: "half_open_interval"(float64 lower_bound, float64 upper_bound) -> DistributionConstraint;
    $static $method: "unit_interval"() -> DistributionConstraint;
    $static $method: "simplex"() -> DistributionConstraint;
    $static $method: "lower_triangular"() -> DistributionConstraint;
    $static $method: "lower_cholesky"() -> DistributionConstraint;
    $static $method: "corr_cholesky"() -> DistributionConstraint;
    $static $method: "positive_definite"() -> DistributionConstraint;
    $static $method: "positive_semidefinite"() -> DistributionConstraint;
    $static $method: "integer_interval"(i64 lower_bound, i64 upper_bound) -> DistributionConstraint;
    $static $method: "integer_greater_than"(i64 lower_bound) -> DistributionConstraint;
    $static $method: "boolean"() -> DistributionConstraint;
    $static $method: "nonnegative_integer"() -> DistributionConstraint;
    $mtd: "check"($self_ref, &TorchTensor[float64] value) -> TorchTensor[bool];
}

# Reparameterized Neural Distributions Bridge (wraps $std::advmath::dl_distributions::TorchDistributionEngine)
$cls: "TorchDistribution" {
    $field: str family; $field: $preg[float64] params;
    $mtd: "new"(str family, $preg[float64] params) -> TorchDistribution;
    $mtd: "rsample"($self_ref, &$arr[usize] sample_shape <- []) -> $preg[float64]; # Gradients flow back through $param/$preg!
    $mtd: "sample"($self_ref, &$arr[usize] sample_shape <- []) -> TorchTensor[float64];
    $mtd: "log_prob"($self_ref, &TorchTensor[float64] value) -> $preg[float64];
    $mtd: "entropy"($self_ref) -> $preg[float64];
    $mtd: "cdf"($self_ref, &TorchTensor[float64] value) -> TorchTensor[float64];
    $mtd: "icdf"($self_ref, &TorchTensor[float64] value) -> $preg[float64];
    $mtd: "mean"($self_ref) -> $preg[float64];
    $mtd: "variance"($self_ref) -> $preg[float64];
    $mtd: "stddev"($self_ref) -> $preg[float64];
    $mtd: "support"($self_ref) -> DistributionConstraint;
    $mtd: "expand"($self_ref, &$arr[usize] batch_shape) -> TorchDistribution;
}

# All 37 Explicit PyTorch Distributions (torch.distributions)
$cls: "Bernoulli"                        { $mtd: "new"(Option[TorchTensor[float64]] probs <- None, Option[TorchTensor[float64]] logits <- None) -> Bernoulli; $mtd: "sample"($self_ref, &$arr[usize] sample_shape <- []) -> TorchTensor[float64]; $mtd: "log_prob"($self_ref, &TorchTensor[float64] value) -> $preg[float64]; $mtd: "entropy"($self_ref) -> $preg[float64]; }
$cls: "Beta"                             { $mtd: "new"(&TorchTensor[float64] concentration1, &TorchTensor[float64] concentration0) -> Beta; $mtd: "rsample"($self_ref, &$arr[usize] sample_shape <- []) -> $preg[float64]; $mtd: "log_prob"($self_ref, &TorchTensor[float64] value) -> $preg[float64]; $mtd: "entropy"($self_ref) -> $preg[float64]; }
$cls: "Binomial"                         { $mtd: "new"(u64 total_count <- 1u, Option[TorchTensor[float64]] probs <- None, Option[TorchTensor[float64]] logits <- None) -> Binomial; $mtd: "sample"($self_ref, &$arr[usize] sample_shape <- []) -> TorchTensor[float64]; $mtd: "log_prob"($self_ref, &TorchTensor[float64] value) -> $preg[float64]; }
$cls: "Categorical"                      { $mtd: "new"(Option[TorchTensor[float64]] probs <- None, Option[TorchTensor[float64]] logits <- None) -> Categorical; $mtd: "sample"($self_ref, &$arr[usize] sample_shape <- []) -> TorchTensor[i64]; $mtd: "log_prob"($self_ref, &TorchTensor[i64] value) -> $preg[float64]; $mtd: "entropy"($self_ref) -> $preg[float64]; }
$cls: "Cauchy"                           { $mtd: "new"(&TorchTensor[float64] loc, &TorchTensor[float64] scale) -> Cauchy; $mtd: "rsample"($self_ref, &$arr[usize] sample_shape <- []) -> $preg[float64]; $mtd: "log_prob"($self_ref, &TorchTensor[float64] value) -> $preg[float64]; $mtd: "entropy"($self_ref) -> $preg[float64]; }
$cls: "Chi2"                             { $mtd: "new"(&TorchTensor[float64] df) -> Chi2; $mtd: "rsample"($self_ref, &$arr[usize] sample_shape <- []) -> $preg[float64]; $mtd: "log_prob"($self_ref, &TorchTensor[float64] value) -> $preg[float64]; $mtd: "entropy"($self_ref) -> $preg[float64]; }
$cls: "ContinuousBernoulli"              { $mtd: "new"(Option[TorchTensor[float64]] probs <- None, Option[TorchTensor[float64]] logits <- None) -> ContinuousBernoulli; $mtd: "rsample"($self_ref, &$arr[usize] sample_shape <- []) -> $preg[float64]; $mtd: "log_prob"($self_ref, &TorchTensor[float64] value) -> $preg[float64]; $mtd: "entropy"($self_ref) -> $preg[float64]; }
$cls: "Dirichlet"                        { $mtd: "new"(&TorchTensor[float64] concentration) -> Dirichlet; $mtd: "rsample"($self_ref, &$arr[usize] sample_shape <- []) -> $preg[float64]; $mtd: "log_prob"($self_ref, &TorchTensor[float64] value) -> $preg[float64]; $mtd: "entropy"($self_ref) -> $preg[float64]; }
$cls: "Exponential"                      { $mtd: "new"(&TorchTensor[float64] rate) -> Exponential; $mtd: "rsample"($self_ref, &$arr[usize] sample_shape <- []) -> $preg[float64]; $mtd: "log_prob"($self_ref, &TorchTensor[float64] value) -> $preg[float64]; $mtd: "entropy"($self_ref) -> $preg[float64]; }
$cls: "FisherSnedecor"                   { $mtd: "new"(&TorchTensor[float64] df1, &TorchTensor[float64] df2) -> FisherSnedecor; $mtd: "rsample"($self_ref, &$arr[usize] sample_shape <- []) -> $preg[float64]; $mtd: "log_prob"($self_ref, &TorchTensor[float64] value) -> $preg[float64]; }
$cls: "Gamma"                            { $mtd: "new"(&TorchTensor[float64] concentration, &TorchTensor[float64] rate) -> Gamma; $mtd: "rsample"($self_ref, &$arr[usize] sample_shape <- []) -> $preg[float64]; $mtd: "log_prob"($self_ref, &TorchTensor[float64] value) -> $preg[float64]; $mtd: "entropy"($self_ref) -> $preg[float64]; }
$cls: "Geometric"                        { $mtd: "new"(Option[TorchTensor[float64]] probs <- None, Option[TorchTensor[float64]] logits <- None) -> Geometric; $mtd: "sample"($self_ref, &$arr[usize] sample_shape <- []) -> TorchTensor[float64]; $mtd: "log_prob"($self_ref, &TorchTensor[float64] value) -> $preg[float64]; $mtd: "entropy"($self_ref) -> $preg[float64]; }
$cls: "Gumbel"                           { $mtd: "new"(&TorchTensor[float64] loc, &TorchTensor[float64] scale) -> Gumbel; $mtd: "rsample"($self_ref, &$arr[usize] sample_shape <- []) -> $preg[float64]; $mtd: "log_prob"($self_ref, &TorchTensor[float64] value) -> $preg[float64]; $mtd: "entropy"($self_ref) -> $preg[float64]; }
$cls: "HalfCauchy"                       { $mtd: "new"(&TorchTensor[float64] scale) -> HalfCauchy; $mtd: "rsample"($self_ref, &$arr[usize] sample_shape <- []) -> $preg[float64]; $mtd: "log_prob"($self_ref, &TorchTensor[float64] value) -> $preg[float64]; $mtd: "entropy"($self_ref) -> $preg[float64]; }
$cls: "HalfNormal"                       { $mtd: "new"(&TorchTensor[float64] scale) -> HalfNormal; $mtd: "rsample"($self_ref, &$arr[usize] sample_shape <- []) -> $preg[float64]; $mtd: "log_prob"($self_ref, &TorchTensor[float64] value) -> $preg[float64]; $mtd: "entropy"($self_ref) -> $preg[float64]; }
$cls: "Independent"                      { $mtd: "new"(TorchDistribution base_distribution, usize reinterpreted_batch_ndims) -> Independent; $mtd: "rsample"($self_ref, &$arr[usize] sample_shape <- []) -> $preg[float64]; $mtd: "log_prob"($self_ref, &TorchTensor[float64] value) -> $preg[float64]; $mtd: "entropy"($self_ref) -> $preg[float64]; }
$cls: "Kumaraswamy"                      { $mtd: "new"(&TorchTensor[float64] concentration1, &TorchTensor[float64] concentration0) -> Kumaraswamy; $mtd: "rsample"($self_ref, &$arr[usize] sample_shape <- []) -> $preg[float64]; $mtd: "log_prob"($self_ref, &TorchTensor[float64] value) -> $preg[float64]; $mtd: "entropy"($self_ref) -> $preg[float64]; }
$cls: "Laplace"                          { $mtd: "new"(&TorchTensor[float64] loc, &TorchTensor[float64] scale) -> Laplace; $mtd: "rsample"($self_ref, &$arr[usize] sample_shape <- []) -> $preg[float64]; $mtd: "log_prob"($self_ref, &TorchTensor[float64] value) -> $preg[float64]; $mtd: "entropy"($self_ref) -> $preg[float64]; }
$cls: "LKJCholesky"                      { $mtd: "new"(usize dim, float64 concentration <- 1.0) -> LKJCholesky; $mtd: "sample"($self_ref, &$arr[usize] sample_shape <- []) -> TorchTensor[float64]; $mtd: "log_prob"($self_ref, &TorchTensor[float64] value) -> $preg[float64]; }
$cls: "LogNormal"                        { $mtd: "new"(&TorchTensor[float64] loc, &TorchTensor[float64] scale) -> LogNormal; $mtd: "rsample"($self_ref, &$arr[usize] sample_shape <- []) -> $preg[float64]; $mtd: "log_prob"($self_ref, &TorchTensor[float64] value) -> $preg[float64]; $mtd: "entropy"($self_ref) -> $preg[float64]; }
$cls: "LowRankMultivariateNormal"        { $mtd: "new"(&TorchTensor[float64] loc, &TorchTensor[float64] cov_factor, &TorchTensor[float64] cov_diag) -> LowRankMultivariateNormal; $mtd: "rsample"($self_ref, &$arr[usize] sample_shape <- []) -> $preg[float64]; $mtd: "log_prob"($self_ref, &TorchTensor[float64] value) -> $preg[float64]; $mtd: "entropy"($self_ref) -> $preg[float64]; }
$cls: "MixtureSameFamily"                { $mtd: "new"(TorchDistribution mixture_distribution, TorchDistribution component_distribution) -> MixtureSameFamily; $mtd: "sample"($self_ref, &$arr[usize] sample_shape <- []) -> TorchTensor[float64]; $mtd: "log_prob"($self_ref, &TorchTensor[float64] value) -> $preg[float64]; }
$cls: "Multinomial"                      { $mtd: "new"(u64 total_count <- 1u, Option[TorchTensor[float64]] probs <- None, Option[TorchTensor[float64]] logits <- None) -> Multinomial; $mtd: "sample"($self_ref, &$arr[usize] sample_shape <- []) -> TorchTensor[float64]; $mtd: "log_prob"($self_ref, &TorchTensor[float64] value) -> $preg[float64]; }
$cls: "MultivariateNormal"               { $mtd: "new"(&TorchTensor[float64] loc, Option[TorchTensor[float64]] covariance_matrix <- None, Option[TorchTensor[float64]] precision_matrix <- None, Option[TorchTensor[float64]] scale_tril <- None) -> MultivariateNormal; $mtd: "rsample"($self_ref, &$arr[usize] sample_shape <- []) -> $preg[float64]; $mtd: "log_prob"($self_ref, &TorchTensor[float64] value) -> $preg[float64]; $mtd: "entropy"($self_ref) -> $preg[float64]; }
$cls: "NegativeBinomial"                 { $mtd: "new"(&TorchTensor[float64] total_count, Option[TorchTensor[float64]] probs <- None, Option[TorchTensor[float64]] logits <- None) -> NegativeBinomial; $mtd: "sample"($self_ref, &$arr[usize] sample_shape <- []) -> TorchTensor[float64]; $mtd: "log_prob"($self_ref, &TorchTensor[float64] value) -> $preg[float64]; }
$cls: "Normal"                           { $mtd: "new"(&TorchTensor[float64] loc, &TorchTensor[float64] scale) -> Normal; $mtd: "rsample"($self_ref, &$arr[usize] sample_shape <- []) -> $preg[float64]; $mtd: "log_prob"($self_ref, &TorchTensor[float64] value) -> $preg[float64]; $mtd: "entropy"($self_ref) -> $preg[float64]; }
$cls: "OneHotCategorical"                { $mtd: "new"(Option[TorchTensor[float64]] probs <- None, Option[TorchTensor[float64]] logits <- None) -> OneHotCategorical; $mtd: "sample"($self_ref, &$arr[usize] sample_shape <- []) -> TorchTensor[float64]; $mtd: "log_prob"($self_ref, &TorchTensor[float64] value) -> $preg[float64]; $mtd: "entropy"($self_ref) -> $preg[float64]; }
$cls: "OneHotCategoricalStraightThrough" { $mtd: "new"(Option[TorchTensor[float64]] probs <- None, Option[TorchTensor[float64]] logits <- None) -> OneHotCategoricalStraightThrough; $mtd: "rsample"($self_ref, &$arr[usize] sample_shape <- []) -> $preg[float64]; $mtd: "log_prob"($self_ref, &TorchTensor[float64] value) -> $preg[float64]; }
$cls: "Pareto"                           { $mtd: "new"(&TorchTensor[float64] scale, &TorchTensor[float64] alpha) -> Pareto; $mtd: "rsample"($self_ref, &$arr[usize] sample_shape <- []) -> $preg[float64]; $mtd: "log_prob"($self_ref, &TorchTensor[float64] value) -> $preg[float64]; $mtd: "entropy"($self_ref) -> $preg[float64]; }
$cls: "Poisson"                          { $mtd: "new"(&TorchTensor[float64] rate) -> Poisson; $mtd: "sample"($self_ref, &$arr[usize] sample_shape <- []) -> TorchTensor[float64]; $mtd: "log_prob"($self_ref, &TorchTensor[float64] value) -> $preg[float64]; }
$cls: "RelaxedBernoulli"                 { $mtd: "new"(&TorchTensor[float64] temperature, Option[TorchTensor[float64]] probs <- None, Option[TorchTensor[float64]] logits <- None) -> RelaxedBernoulli; $mtd: "rsample"($self_ref, &$arr[usize] sample_shape <- []) -> $preg[float64]; $mtd: "log_prob"($self_ref, &TorchTensor[float64] value) -> $preg[float64]; }
$cls: "RelaxedOneHotCategorical"         { $mtd: "new"(&TorchTensor[float64] temperature, Option[TorchTensor[float64]] probs <- None, Option[TorchTensor[float64]] logits <- None) -> RelaxedOneHotCategorical; $mtd: "rsample"($self_ref, &$arr[usize] sample_shape <- []) -> $preg[float64]; $mtd: "log_prob"($self_ref, &TorchTensor[float64] value) -> $preg[float64]; }
$cls: "StudentT"                         { $mtd: "new"(&TorchTensor[float64] df, Option[TorchTensor[float64]] loc <- None, Option[TorchTensor[float64]] scale <- None) -> StudentT; $mtd: "rsample"($self_ref, &$arr[usize] sample_shape <- []) -> $preg[float64]; $mtd: "log_prob"($self_ref, &TorchTensor[float64] value) -> $preg[float64]; $mtd: "entropy"($self_ref) -> $preg[float64]; }
$cls: "Uniform"                          { $mtd: "new"(&TorchTensor[float64] low, &TorchTensor[float64] high) -> Uniform; $mtd: "rsample"($self_ref, &$arr[usize] sample_shape <- []) -> $preg[float64]; $mtd: "log_prob"($self_ref, &TorchTensor[float64] value) -> $preg[float64]; $mtd: "entropy"($self_ref) -> $preg[float64]; }
$cls: "VonMises"                         { $mtd: "new"(&TorchTensor[float64] loc, &TorchTensor[float64] concentration) -> VonMises; $mtd: "sample"($self_ref, &$arr[usize] sample_shape <- []) -> TorchTensor[float64]; $mtd: "log_prob"($self_ref, &TorchTensor[float64] value) -> $preg[float64]; }
$cls: "Weibull"                          { $mtd: "new"(&TorchTensor[float64] scale, &TorchTensor[float64] concentration) -> Weibull; $mtd: "rsample"($self_ref, &$arr[usize] sample_shape <- []) -> $preg[float64]; $mtd: "log_prob"($self_ref, &TorchTensor[float64] value) -> $preg[float64]; $mtd: "entropy"($self_ref) -> $preg[float64]; }
$cls: "Wishart"                          { $mtd: "new"(&TorchTensor[float64] df, Option[TorchTensor[float64]] covariance_matrix <- None, Option[TorchTensor[float64]] scale_tril <- None) -> Wishart; $mtd: "rsample"($self_ref, &$arr[usize] sample_shape <- []) -> $preg[float64]; $mtd: "log_prob"($self_ref, &TorchTensor[float64] value) -> $preg[float64]; $mtd: "entropy"($self_ref) -> $preg[float64]; }

# All 19 Bijector Transforms (torch.distributions.transforms / tfp.bijectors)
$cls: "Transform" {
    $mtd: "call"($self_ref, &TorchTensor[float64] x) -> $preg[float64];
    $mtd: "inv"($self_ref) -> Transform;
    $mtd: "log_abs_det_jacobian"($self_ref, &TorchTensor[float64] x, &TorchTensor[float64] y) -> $preg[float64];
    $mtd: "with_cache"($self_ref, usize cache_size <- 1u) -> Transform;
}
$cls: "ComposeTransform"                { $mtd: "new"(&$arr[Transform] parts, usize cache_size <- 0u) -> ComposeTransform; $mtd: "call"($self_ref, &TorchTensor[float64] x) -> $preg[float64]; $mtd: "log_abs_det_jacobian"($self_ref, &TorchTensor[float64] x, &TorchTensor[float64] y) -> $preg[float64]; }
$cls: "ExpTransform"                    { $mtd: "new"(usize cache_size <- 0u) -> ExpTransform; }
$cls: "PowerTransform"                  { $mtd: "new"(&TorchTensor[float64] exponent, usize cache_size <- 0u) -> PowerTransform; }
$cls: "SigmoidTransform"                { $mtd: "new"(usize cache_size <- 0u) -> SigmoidTransform; }
$cls: "SoftplusTransform"               { $mtd: "new"(usize cache_size <- 0u) -> SoftplusTransform; }
$cls: "TanhTransform"                   { $mtd: "new"(usize cache_size <- 0u) -> TanhTransform; }
$cls: "AbsTransform"                    { $mtd: "new"(usize cache_size <- 0u) -> AbsTransform; }
$cls: "AffineTransform"                 { $mtd: "new"(&TorchTensor[float64] loc, &TorchTensor[float64] scale, usize event_dim <- 0u, usize cache_size <- 0u) -> AffineTransform; }
$cls: "SoftmaxTransform"                { $mtd: "new"(usize cache_size <- 0u) -> SoftmaxTransform; }
$cls: "StickBreakingTransform"          { $mtd: "new"(usize cache_size <- 0u) -> StickBreakingTransform; }
$cls: "LowerCholeskyTransform"          { $mtd: "new"(usize cache_size <- 0u) -> LowerCholeskyTransform; }
$cls: "CorrCholeskyTransform"           { $mtd: "new"(usize cache_size <- 0u) -> CorrCholeskyTransform; }
$cls: "PositiveDefiniteTransform"       { $mtd: "new"(usize cache_size <- 0u) -> PositiveDefiniteTransform; }
$cls: "IndependentTransform"            { $mtd: "new"(Transform base_transform, usize reinterpreted_batch_ndims, usize cache_size <- 0u) -> IndependentTransform; }
$cls: "ReshapeTransform"                { $mtd: "new"(&$arr[usize] in_shape, &$arr[usize] out_shape, usize cache_size <- 0u) -> ReshapeTransform; }
$cls: "CumulativeDistributionTransform" { $mtd: "new"(TorchDistribution distribution, usize cache_size <- 0u) -> CumulativeDistributionTransform; }
$cls: "CatTransform"                    { $mtd: "new"(&$arr[Transform] transforms, i64 dim <- 0, &$arr[usize] lengths <- [], usize cache_size <- 0u) -> CatTransform; }
$cls: "StackTransform"                  { $mtd: "new"(&$arr[Transform] transforms, i64 dim <- 0, usize cache_size <- 0u) -> StackTransform; }

$cls: "TransformedDistribution" {
    $mtd: "new"(TorchDistribution base_distribution, &$arr[Transform] transforms) -> TransformedDistribution;
    $mtd: "rsample"($self_ref, &$arr[usize] sample_shape <- []) -> $preg[float64];
    $mtd: "log_prob"($self_ref, &TorchTensor[float64] value) -> $preg[float64];
}

$cls: "DistOps" {
    $mtd: "kl_divergence"(&TorchDistribution p, &TorchDistribution q) -> $preg[float64];
    $static $method: "register_kl"(str type_p, str type_q, Fn[$preg[float64](&TorchDistribution, &TorchDistribution)] kl_fn) -> void;
    $mtd: "independent"(TorchDistribution base, usize reinterpreted_batch_ndims) -> TorchDistribution;
    $mtd: "mixture_same_family"(TorchDistribution mixture_dist, TorchDistribution component_dist) -> TorchDistribution;
}

$export: {
    Dataset, IterableDataset, TensorDataset, ConcatDataset, ChainDataset, Subset, StackDataset,
    Sampler, SequentialSampler, RandomSampler, SubsetRandomSampler, WeightedRandomSampler, BatchSampler, DistributedSampler,
    WorkerInfo, DataLoader, AUTOTUNE, DatasetOptions, TfDataset,
    AutocastGuard, GradScaler, PrecisionPolicy, ActivationCheckpoint,
    SelectiveCheckpointPlan, ReversibleCheckpoint,
    CheckpointPolicy, PplAutocastScope, DistributionConstraint,
    TorchDistribution, Bernoulli, Beta, Binomial, Categorical, Cauchy, Chi2, ContinuousBernoulli,
    Dirichlet, Exponential, FisherSnedecor, Gamma, Geometric, Gumbel, HalfCauchy, HalfNormal,
    Independent, Kumaraswamy, Laplace, LKJCholesky, LogNormal, LowRankMultivariateNormal,
    MixtureSameFamily, Multinomial, MultivariateNormal, NegativeBinomial, Normal, OneHotCategorical,
    OneHotCategoricalStraightThrough, Pareto, Poisson, RelaxedBernoulli, RelaxedOneHotCategorical,
    StudentT, Uniform, VonMises, Weibull, Wishart,
    Transform, ComposeTransform, ExpTransform, PowerTransform, SigmoidTransform, SoftplusTransform,
    TanhTransform, AbsTransform, AffineTransform, SoftmaxTransform, StickBreakingTransform,
    LowerCholeskyTransform, CorrCholeskyTransform, PositiveDefiniteTransform, IndependentTransform,
    ReshapeTransform, CumulativeDistributionTransform, CatTransform, StackTransform,
    TransformedDistribution, DistOps,
    DlDataError, DataLoaderOptions, DataLoaderExt, LoaderState, StatefulDataLoader, AsyncDataset,
    TfDatasetExt, ElementSpec, GradScalerExt, LossScaleOptimizer, AutocastPolicy, CheckpointOptions,
    Distribution, ExponentialFamily, ValidationPolicy, DistributionConfig, ConstraintRegistry,
    DistributionConstraintExt, InverseGamma, LogisticNormal, GeneralizedPareto
};
```

---

# 3. ERRORS, EXECUTION CLASSES & EXTENDED SURFACE

## 3.1 Error enum (`DlDataError`, `E6370..E6399`)

```vetra
@error_band("E6370..E6399")
$enum: DlDataError : uint16 {
    ERR_DLD_INVALID_PARAM = 6370,               # batch_size == 0, num_workers/prefetch_factor combination, negative count, unknown policy string
    ERR_DLD_INDEX_OUT_OF_RANGE = 6371,          # Dataset::get_item(i) with i >= len
    ERR_DLD_EMPTY_DATASET = 6372,               # DataLoader / sampler over a zero-length dataset with drop_last
    ERR_DLD_SAMPLER_LEN_MISMATCH = 6373,        # sampler yields an index >= dataset len, or num_samples inconsistent
    ERR_DLD_WEIGHTS_INVALID = 6374,             # WeightedRandomSampler: negative, NaN, or all-zero weights
    ERR_DLD_SPLIT_LENGTHS = 6375,               # random_split lengths do not sum to len (or fractions to 1.0 within 1e-9)
    ERR_DLD_COLLATE_TYPE = 6376,                # default_collate met an unsupported element type
    ERR_DLD_COLLATE_SHAPE = 6377,               # ragged batch: element shapes disagree and no padding collate was given
    ERR_DLD_WORKER_FAILED = 6378,               # a prefetch worker returned Err or trapped; wraps the DataLoaderError ABI error E8401..E8408
    ERR_DLD_WORKER_TIMEOUT = 6379,              # no batch within DataLoaderOptions::timeout_ms
    ERR_DLD_ITERABLE_LEN = 6380,                # len() asked of an IterableDataset
    ERR_DLD_EPOCH_NOT_SET = 6381,               # strict DistributedSampler iterated twice without set_epoch
    ERR_DLD_RANK_RANGE = 6382,                  # rank >= num_replicas
    ERR_DLD_AUTOTUNE_INVALID = 6383,            # AUTOTUNE (-1) given where an explicit count is required
    ERR_DLD_SHUFFLE_BUFFER = 6384,              # shuffle buffer_size == 0
    ERR_DLD_ELEMENT_SPEC_MISMATCH = 6385,       # zip/concatenate/sample_from_datasets over incompatible element specs
    ERR_DLD_CARDINALITY_INFINITE = 6386,        # cache/snapshot/unbatch-to-list on an infinite (repeat(None)) stream
    ERR_DLD_SNAPSHOT_CORRUPT = 6387,            # snapshot shard checksum mismatch or schema drift
    ERR_DLD_AMP_UNSUPPORTED_DTYPE = 6388,       # autocast dtype not supported by the device (e.g. BFloat16 on a device without it)
    ERR_DLD_SCALER_OVERFLOW = 6389,             # GradScaler: scale fell below 1e-30 after repeated inf/NaN backoffs (training diverged)
    ERR_DLD_SCALER_STATE = 6390,                # step() without unscale_()/update() ordering, or load_state_dict with wrong schema
    ERR_DLD_CKPT_NONDETERMINISTIC = 6391,       # recomputed activation differs from saved metadata (determinism check)
    ERR_DLD_CKPT_REENTRANT_UNSUPPORTED = 6392,  # use_reentrant: true with a block that needs hooks/no_grad
    ERR_DLD_REVERSIBLE_NOT_INVERTIBLE = 6393,   # ReversibleCheckpoint reconstruction error above tolerance
    ERR_DLD_DIST_PARAM_DOMAIN = 6394,           # validate_args: parameter outside arg_constraints (scale <= 0, probs outside [0,1], ...)
    ERR_DLD_DIST_NO_RSAMPLE = 6395,             # rsample on a distribution with has_rsample == false
    ERR_DLD_DIST_SUPPORT = 6396,                # log_prob/cdf value outside support() under strict validation
    ERR_DLD_KL_NOT_REGISTERED = 6397,           # kl_divergence(p, q): no registered (type_p, type_q) rule
    ERR_DLD_TRANSFORM_NOT_INVERTIBLE = 6398,    # Transform::inv on a non-bijective transform (AbsTransform) or domain violation
    ERR_DLD_CANCELLED = 6399                    # *_async handle dropped; worker pool drained
}
```

`DlDataError` converts into `DlError` with `?` for the autograd-facing calls (`unscale_`, `checkpoint`, `rsample`). The legacy `NonParametricContainerError` return types in the signatures above are therefore `Result[void, DlError]`, a superset enum of the same family.

## 3.2 Execution classes

| API | Class | Notes | Twin |
| :--- | :--- | :--- | :--- |
| `Dataset::get_item` (in-memory), `Subset`, `ConcatDataset`, `StackDataset` | `COMPUTE` | index arithmetic only | none |
| `Dataset::get_item` (storage/network backed) | `ASYNC` | `$tier5_storage` read, decode on a worker | `get_item_async` |
| `Sampler::iter_indices`, `BatchSampler`, `random_split` | `COMPUTE` | `O(n)` permutation with `splitmix64(seed, epoch)` | none |
| `DataLoader::iter_batches` / `next_batch_async` | `ASYNC` | `num_workers` tasks fill a `prefetch_factor * num_workers` bounded ring of `$vmem.$tier2_dram` (or `$tier1_vram` when `pin_memory`) batches | `next_batch_async` is primary |
| `default_collate` | `COMPUTE` | one `memcpy` per field into a freshly allocated batch tensor | none |
| `TfDataset` transformations (`map`, `batch`, ...) | `COMPUTE` (build lazily; no element is touched) | pure graph construction, `O(1)` | none |
| `TfDataset` iteration, `cache`, `snapshot`, `prefetch`, `interleave` | `ASYNC` | background tasks sized by `AUTOTUNE` (feedback loop on consumer wait time) | `next_async` |
| `AutocastGuard`, `GradScaler::*`, `PrecisionPolicy` | `COMPUTE` | scalar bookkeeping; the `unscale_` inf-check is a fused reduction on the grad slots' device stream | none |
| `ActivationCheckpoint::*`, `Reversible*`, `SelectiveCheckpointPlan` | `COMPUTE` | recompute runs inside backward on the same stream | none |
| distribution `sample` / `rsample` / `log_prob` / `entropy` / `cdf` / `icdf` / `kl_divergence` | `COMPUTE` | elementwise kernels; `ASYNC` only when the parameter tensors live on `$tier1_vram`/`$tier3_cxl` and a transfer is needed (`*_async`) | `sample_async` |

`SYNC-GATE`: none. Cancellation: dropping the `$handle` of `next_batch_async` stops workers at the next batch boundary and releases the ring; in-flight `get_item_async` calls are cancelled at their next I/O boundary.

## 3.3 Extended `torch.utils.data` surface

```vetra
$struct: DataLoaderOptions {
    Option[Fn[Any(&$arr[Any])]] collate_fn <- None;      # default_collate when None
    Option[Sampler] batch_sampler <- None;               # mutually exclusive with batch_size/shuffle/sampler/drop_last (ERR_DLD_INVALID_PARAM)
    u64 timeout_ms <- 0u;                                # 0 == wait forever; ERR_DLD_WORKER_TIMEOUT otherwise
    Option[Fn[void(WorkerInfo)]] worker_init_fn <- None; # runs once per worker, receives WorkerInfo (id, num_workers, seed)
    Option[u64] generator_seed <- None;                  # base seed; worker seed = splitmix64(base, worker_id, epoch)
    Option[str] pin_memory_device <- None;               # target device tier for pinned staging ("$tier1_vram" alias form accepted)
    bool in_order <- true;                               # false lets a fast worker's batch overtake (throughput over reproducibility)
}

$cls: "DataLoaderExt"[T] {
    $static $method: "with_options"(Dataset[T] dataset, usize batch_size, bool shuffle, u32 num_workers, &DataLoaderOptions opts) -> Result[DataLoader[T], DlDataError];
    $mtd: "next_batch_async"(&self) -> $handle[Result[Option[TorchTensor[Any]], DlDataError]];       # None == epoch exhausted
    $mtd: "len"(&self) -> Result[usize, DlDataError];                                                 # ceil/floor(n / batch_size); ERR_DLD_ITERABLE_LEN for iterable datasets
    $static $method: "default_convert"(Any data) -> Any;                                              # recursive ndarray -> tensor, no stacking
}

# torchdata StatefulDataLoader parity: resumable mid-epoch iteration (integrates with the single-slot hot checkpoint of the dataloader doc)
$struct: LoaderState { u32 epoch; u64 batches_yielded; $arr[u64] sampler_rng_state; $arr[u64] worker_rng_states; }
$cls: "StatefulDataLoader"[T] {
    $static $method: "new"(DataLoader[T] inner) -> StatefulDataLoader[T];
    $mtd: "state_dict"(&self) -> LoaderState;
    $mtd: "load_state_dict"(mut &self, LoaderState st) -> Result[void, DlDataError];   # next batch == the batch after the saved one, bit-identical with in_order: true
}

# Sampler/Dataset extras (torch.utils.data): get_item_async default, grouped batching
$trait: AsyncDataset[T]: Dataset[T] { $fn:"get_item_async"(&self, usize index) -> $handle[Result[T, DlDataError]]; $fn:"get_items_async"(&self, &$arr[usize] indices) -> $handle[Result[$arr[T], DlDataError]]; }  # __getitems__ batch read
```

Notes: `random_split` accepts integer lengths (summing to `len`) or fractions (summing to `1.0`, remainders distributed round-robin as in PyTorch >= 1.13), seeded by `generator_seed`. `DistributedSampler` pads (drop_last `false`) by repeating the first indices so every rank gets `ceil(n / num_replicas)` items; with `drop_last: true` it truncates to `floor(n / num_replicas)`. `WeightedRandomSampler(replacement: false)` is Efraimidis-Spirakis (`key = u^(1/w)`), reproducible per `seed`.

## 3.4 Extended `tf.data` surface

```vetra
$cls: "TfDatasetExt"[T] {
    $mtd: "zip"[U](&self, &TfDataset[U] other) -> Result[TfDataset[(T, U)], DlDataError];
    $mtd: "concatenate"(&self, &TfDataset[T] other) -> Result[TfDataset[T], DlDataError];             # ERR_DLD_ELEMENT_SPEC_MISMATCH
    $mtd: "enumerate"(&self, i64 start <- 0) -> TfDataset[(i64, T)];
    $mtd: "reduce"[S](&self, S initial, Fn[S(S, T)] reduce_func) -> $handle[Result[S, DlDataError]];   # ASYNC terminal op
    $mtd: "scan"[S, O](&self, S initial, Fn[(S, O)(S, T)] scan_func) -> TfDataset[O];
    $mtd: "take_while"(&self, Fn[bool(T)] predicate) -> TfDataset[T];
    $mtd: "ignore_errors"(&self, bool log_warning <- false) -> TfDataset[T];                            # drops elements whose map_func returned Err
    $mtd: "ragged_batch"(&self, usize batch_size, bool drop_remainder <- false) -> TfDataset[T];
    $mtd: "bucket_by_sequence_length"(&self, Fn[usize(T)] length_fn, &$arr[usize] boundaries, &$arr[usize] batch_sizes, bool drop_remainder <- false) -> Result[TfDataset[T], DlDataError];
    $mtd: "group_by_window"[K](&self, Fn[K(T)] key_func, Fn[TfDataset[T](K, TfDataset[T])] reduce_func, usize window_size) -> TfDataset[T];
    $mtd: "rebatch"(&self, usize batch_size, bool drop_remainder <- false) -> TfDataset[T];
    $mtd: "apply"[O](&self, Fn[TfDataset[O](TfDataset[T])] transformation_func) -> TfDataset[O];
    $mtd: "cardinality"(&self) -> i64;                           # -1 == UNKNOWN, -2 == INFINITE (tf.data convention)
    $mtd: "element_spec"(&self) -> ElementSpec;
    $mtd: "save"(&self, str path, Option[str] compression <- None) -> $handle[Result[void, DlDataError]];   # ASYNC
    $static $method: "load"(str path, Option[ElementSpec] spec <- None) -> Result[TfDataset[Any], DlDataError];
    $static $method: "random"(Option[u64] seed <- None) -> TfDataset[u64];
    $static $method: "sample_from_datasets"[U](&$arr[TfDataset[U]] datasets, Option[&$arr[float64]] weights <- None, Option[u64] seed <- None, bool stop_on_empty <- false) -> Result[TfDataset[U], DlDataError];
    $static $method: "choose_from_datasets"[U](&$arr[TfDataset[U]] datasets, TfDataset[i64] choice) -> Result[TfDataset[U], DlDataError];
    $static $method: "from_sparse_tensor_slices"(SparseMat[float64] sp) -> TfDataset[SparseMat[float64]];
    $mtd: "as_array_iterator"(&self) -> $iter[Any];              # tf as_numpy_iterator
    $mtd: "distribute"(&self, usize num_input_pipelines, usize input_context_index) -> Result[TfDataset[T], DlDataError];  # shard + per-replica batch split
}

$struct: ElementSpec { $list[(String, TensorDType, $arr[i64])] fields; }   # name, dtype, shape (-1 == dynamic dimension)
```

`TfDataset::shuffle(buffer_size, seed)` uses the reservoir-buffer algorithm: the buffer fills with the first `buffer_size` elements, then each output is a uniformly random buffer slot replaced by the next input; order is reproducible per `seed` and `reshuffle_each_iteration`. `AUTOTUNE` (`-1`) is resolved at run time by a hill-climbing controller that raises `num_parallel_calls` or `prefetch` buffer while consumer-wait time dominates and RAM stays below `0.5 * $tier2_dram` free.

## 3.5 Extended AMP, checkpointing and loss-scaling surface

```vetra
$cls: "GradScalerExt" {
    $mtd: "get_scale"(&self) -> float64;
    $mtd: "get_growth_factor"(&self) -> float64;
    $mtd: "get_backoff_factor"(&self) -> float64;
    $mtd: "get_growth_interval"(&self) -> u32;
    $mtd: "is_enabled"(&self) -> bool;
    $mtd: "state_dict"(&self) -> $dict[String, float64];                        # scale, growth_tracker, ...; round-trips through .vckpt
    $mtd: "load_state_dict"(mut &self, &$dict[String, float64] state) -> Result[void, DlDataError];
}

$cls: "LossScaleOptimizer" {                                                  # keras.mixed_precision.LossScaleOptimizer
    $static $method: "new"(Optimizer inner, bool dynamic <- true, Option[float64] initial_scale <- None, u32 dynamic_growth_steps <- 2000u) -> LossScaleOptimizer;
    $mtd: "get_scaled_loss"(&self, &$preg[float32] loss) -> $preg[float32];
    $mtd: "apply_gradients"(mut &self, &$plist[$preg[float32]] grads_and_vars) -> Result[bool, DlDataError];   # false == step skipped (inf/NaN)
}

$cls: "AutocastPolicy" {                                                      # torch.amp.custom_fwd / custom_bwd
    $static $method: "is_autocast_available"(str device_type) -> bool;
    $static $method: "custom_fwd"(Option[TensorDType] cast_inputs <- None, str device_type <- "cuda") -> AutocastPolicy;   # force fp32 inside a custom autograd function
    $static $method: "custom_bwd"() -> AutocastPolicy;                         # backward replays forward's autocast state
    $static $method: "cache_enabled"() -> bool;                                # weight-cast cache lives for one autocast scope
}

$struct: CheckpointOptions { bool preserve_rng_state <- true; bool determinism_check <- true; Option[$arr[str]] debug_names <- None; bool early_stop <- true; }
```

`GradScaler` dynamics: `scale <- scale * growth_factor` after `growth_interval` consecutive finite steps; on any `Inf`/`NaN` gradient the step is skipped and `scale <- scale * backoff_factor`. Below `1e-30` the scaler raises `ERR_DLD_SCALER_OVERFLOW` instead of looping forever (training has diverged; PyTorch silently keeps halving). `unscale_` is idempotent per step; calling `step` after `update` without a new `scale(...).backward()` is `ERR_DLD_SCALER_STATE`. `bfloat16` shares the `float32` exponent range, so `enabled: false` is the recommended setting. With `determinism_check` on, `ActivationCheckpoint::checkpoint` stores per-op output shapes/dtypes (not values) and verifies the recomputation matches (`ERR_DLD_CKPT_NONDETERMINISTIC`), including the RNG streams captured when `preserve_rng_state` is set (counter-based generator state, 16 bytes per device).

## 3.6 Extended `torch.distributions` / TFP surface

```vetra
$trait: Distribution {
    $fn:"batch_shape"(&self) -> $arr[usize];
    $fn:"event_shape"(&self) -> $arr[usize];
    $fn:"has_rsample"(&self) -> bool;
    $fn:"has_enumerate_support"(&self) -> bool;
    $fn:"mode"(&self) -> $preg[float64];
    $fn:"enumerate_support"(&self, bool expand <- true) -> Result[TorchTensor[float64], DlDataError];   # finite discrete only
    $fn:"perplexity"(&self) -> $preg[float64];                                                           # exp(entropy)
    $fn:"validate_sample"(&self, &TorchTensor[float64] value) -> Result[void, DlDataError];              # ERR_DLD_DIST_SUPPORT
    $fn:"arg_constraints"(&self) -> $dict[String, DistributionConstraint];
}

$trait: ExponentialFamily: Distribution {
    $fn:"natural_params"(&self) -> $arr[$preg[float64]];
    $fn:"log_normalizer"(&self, &$arr[$preg[float64]] natural_params) -> $preg[float64];
    $fn:"mean_carrier_measure"(&self) -> float64;                    # entropy = log_normalizer - <eta, grad A(eta)> - E[carrier], via autograd on A(eta)
}

$struct: ValidationPolicy { bool validate_args <- true; }
$cls: "DistributionConfig" {
    $static $method: "set_default_validate_args"(bool value) -> void;   # global default; per-instance override via constructor option
}

# constraint registry (torch.distributions.constraint_registry): biject_to / transform_to
$cls: "ConstraintRegistry" {
    $static $method: "biject_to"(&DistributionConstraint c) -> Result[Transform, DlDataError];         # bijective, uses the simplest transform (positive -> ExpTransform, simplex -> StickBreaking)
    $static $method: "transform_to"(&DistributionConstraint c) -> Result[Transform, DlDataError];       # any onto map (simplex -> SoftmaxTransform)
    $static $method: "register"(str constraint_name, Fn[Transform(&DistributionConstraint)] factory, bool bijective <- false) -> void;
}

# Additional constraints
$cls: "DistributionConstraintExt" {
    $static $method: "dependent"(bool is_discrete <- false, usize event_dim <- 0u) -> DistributionConstraint;
    $static $method: "nonnegative"() -> DistributionConstraint;
    $static $method: "less_than_eq"(float64 upper_bound) -> DistributionConstraint;
    $static $method: "positive_integer"() -> DistributionConstraint;
    $static $method: "one_hot"() -> DistributionConstraint;
    $static $method: "multinomial"(u64 upper_bound) -> DistributionConstraint;
    $static $method: "real_vector"() -> DistributionConstraint;
    $static $method: "symmetric"() -> DistributionConstraint;
    $static $method: "square"() -> DistributionConstraint;
    $static $method: "independent"(DistributionConstraint base, usize reinterpreted_batch_ndims) -> DistributionConstraint;
    $static $method: "cat"(&$arr[DistributionConstraint] cseq, i64 dim <- 0, &$arr[usize] lengths <- []) -> DistributionConstraint;
    $static $method: "stack"(&$arr[DistributionConstraint] cseq, i64 dim <- 0) -> DistributionConstraint;
}

# Distributions present in current torch.distributions that the 37-class list above omits
$cls: "InverseGamma"     { $mtd: "new"(&TorchTensor[float64] concentration, &TorchTensor[float64] rate) -> InverseGamma; $mtd: "rsample"(&self, &$arr[usize] sample_shape <- []) -> $preg[float64]; $mtd: "log_prob"(&self, &TorchTensor[float64] value) -> $preg[float64]; $mtd: "entropy"(&self) -> $preg[float64]; }       # TransformedDistribution(Gamma, PowerTransform(-1))
$cls: "LogisticNormal"   { $mtd: "new"(&TorchTensor[float64] loc, &TorchTensor[float64] scale) -> LogisticNormal; $mtd: "rsample"(&self, &$arr[usize] sample_shape <- []) -> $preg[float64]; $mtd: "log_prob"(&self, &TorchTensor[float64] value) -> $preg[float64]; }                                                 # simplex-valued, StickBreaking(Normal)
$cls: "GeneralizedPareto"{ $mtd: "new"(&TorchTensor[float64] loc, &TorchTensor[float64] scale, &TorchTensor[float64] concentration) -> GeneralizedPareto; $mtd: "rsample"(&self, &$arr[usize] sample_shape <- []) -> $preg[float64]; $mtd: "log_prob"(&self, &TorchTensor[float64] value) -> $preg[float64]; $mtd: "entropy"(&self) -> $preg[float64]; }
```

Distribution count: the earlier "37 classes" list plus these three is 40 `torch.distributions` concrete families (the base `Distribution`, `ExponentialFamily`, `TransformedDistribution` and `Independent` are structural). TFP-only families (`Zipf`, `PERT`, `Sinh-Arcsinh`, `JohnsonSU`, `Skellam`, `VonMisesFisher`, `PlackettLuce`, `HiddenMarkovModel`, `GaussianProcess`, `Mixture*`) are **not provided**: `MixtureSameFamily` + `TransformedDistribution` cover the composable cases, HMM/GP live in the ML members.

`KL` registry (default rules shipped): Normal-Normal, Bernoulli-Bernoulli, Beta-Beta, Binomial-Binomial, Categorical-Categorical, Dirichlet-Dirichlet, Exponential-Exponential, Gamma-Gamma, Geometric-Geometric, Gumbel-Gumbel, Laplace-Laplace, LowRankMVN-LowRankMVN, MVN-MVN, Pareto-Pareto, Poisson-Poisson, Uniform-Uniform, Weibull-Weibull, Cauchy-Cauchy, Independent-Independent, TransformedDistribution-TransformedDistribution (same transforms), plus the generic `ExponentialFamily` Bregman-divergence fallback. Missing pairs return `ERR_DLD_KL_NOT_REGISTERED` (never a silent Monte-Carlo estimate).

## 3.7 Worked example: deterministic mixed-precision input pipeline with resumable loader

```vetra
$import: { $std::dl; }

$fn: train_epoch(
    StatefulDataLoader[TorchTensor[float32]] loader,
    $mut Sequential model,
    Optimizer opt,
    mut &GradScaler scaler
) -> $handle[Result[float64, DlDataError]] {
    $async $fn: run() -> Result[float64, DlDataError] {
        $var: float64 acc <- 0.0;
        $var: u64 n <- 0u;
        loop {
            $var: Option[TorchTensor[float32]] batch <- loader.inner().next_batch_async().await?;
            $match: batch {
                None => $ret Ok(acc / (n as float64)),
                Some(x) => {
                    $var: AutocastGuard amp <- AutocastGuard::enter("cuda", TensorDType::Float16, true);
                    $var: $preg[float32] loss <- model.forward(&x).mean();
                    amp.$exit();
                    opt.zero_grad(true);
                    scaler.scale(&loss).backward();
                    scaler.unscale_(opt)?;
                    scaler.step(opt);
                    scaler.update(None);
                    acc += loss.item();
                    n += 1u;
                    if (n % 1000u == 0u) { save_state_async(&loader.state_dict()).await?; }   # resumable mid-epoch
                }
            }
        }
    }
    $ret run();
}

$test: "distributed_sampler_pads_to_equal_shards" {
    $var: DistributedSampler s0 <- DistributedSampler::new(10u, Some(4), Some(0), false, 0u);
    $var: DistributedSampler s3 <- DistributedSampler::new(10u, Some(4), Some(3), false, 0u);
    assert_eq(s0.len(), 3u);
    assert_eq(s3.len(), 3u);                       # ceil(10/4); the last rank repeats leading indices
}

$test: "stateful_loader_resumes_bit_identical" {
    $var: LoaderState st <- loader_a.state_dict();                       # after 7 batches
    $var: TorchTensor[float32] expected <- loader_a.inner().next_batch_async().await.unwrap().unwrap();
    loader_b.load_state_dict(st).unwrap();
    assert_eq(loader_b.inner().next_batch_async().await.unwrap().unwrap(), expected);
}

$test: "kl_normal_normal_closed_form" {
    $var: Normal p <- Normal::new(&t0(0.0), &t0(1.0));
    $var: Normal q <- Normal::new(&t0(1.0), &t0(2.0));
    # KL = ln(s2/s1) + (s1^2 + (m1-m2)^2) / (2 s2^2) - 1/2 = ln 2 + 2/8 - 1/2
    assert_close(DistOps::kl_divergence(&p, &q).item(), 2.0_f64.ln() + 0.25 - 0.5, 1e-12, 1e-15);
}

$bench: "dataloader_8_workers_resnet_batch64"(iterations: 20, warmup: 3) {
    black_box(loader_8w.inner().next_batch_async().await.unwrap());
}
```

> **PENDING CONVENTION (R2-E4-02)**: the nested `$async $fn: run()` block and `.await` inside the body reuse the async-block gap logged by E4 (`$async { ... }`); the `|x|` closure literals of Section 4 are gap `R2-A3-12`. `t0(v)` (scalar tensor helper), `save_state_async`, `loader.inner()` and `assert_close` are example-local helpers tracked with `R2-D1-05`.

## 3.8 Numerics and determinism notes

- `Normal::rsample` computes `loc + scale * eps` with `eps` from the counter-based generator (`philox4x32-10`, key = seed, counter = `(draw_index, stream_id)`), so `rsample` is bit-identical across x86-64, ARM64 and GPU for equal seed/shape.
- `Gamma`/`Beta`/`Dirichlet` `rsample` use the Marsaglia-Tsang sampler with implicit-reparameterization gradients (`d x / d concentration` via the CDF derivative); `Categorical.sample` is inverse-CDF on a cumulative sum in `float64`.
- `log_prob` of constrained families evaluates in log space (`log1p`, `lgamma`, `xlogy`); out-of-support values return `-inf` unless `validate_args` is set (then `ERR_DLD_DIST_SUPPORT`).
- `StickBreakingTransform`/`LowerCholeskyTransform` are `O(d^2)`-memory; use `with_cache(1)` when `log_prob(y)` follows `rsample()`.
- `GradScaler::unscale_` multiplies by `1 / scale` in `float32` and checks finiteness in one fused reduction; `float16` gradients are accumulated in `float32` master copies (`$preg` fp32 shadow slots) so `PrecisionPolicy("mixed_float16")` does not lose small updates.

## 3.9 Migration table (PyTorch / TF -> Vetra)

| Python | Vetra | Difference |
| :--- | :--- | :--- |
| `DataLoader(ds, batch_size=64, num_workers=8, pin_memory=True)` | `DataLoader::new(ds, 64u, false, None, 8u, true, false, 2u, false)` | workers are `$worker_pool` tasks sharing `$vmem` slabs; no pickling, no `fork` |
| `for x in loader:` | `loop { loader.next_batch_async().await? ... }` or `$iter` sugar | each `next` is a `$handle` |
| `torch.utils.data.random_split(ds, [0.8, 0.2])` | `DataLoader::random_split(ds, &[0.8, 0.2])` | lengths validated: `ERR_DLD_SPLIT_LENGTHS` |
| `torchdata.stateful_dataloader.StatefulDataLoader` | `StatefulDataLoader` | `LoaderState` serialises into `.vckpt` |
| `tf.data.Dataset.from_tensor_slices(x).shuffle(1000).batch(32).prefetch(AUTOTUNE)` | `TfDataset::from_tensor_slices(x).shuffle(1000u, None).batch(32u, false).prefetch(AUTOTUNE)` | lazily built, `ASYNC` iteration |
| `torch.autocast("cuda", dtype=torch.float16)` | `AutocastGuard::enter("cuda", TensorDType::Float16, true)` | RAII; `$exit` at scope end |
| `scaler.scale(loss).backward(); scaler.step(opt); scaler.update()` | same names on `GradScaler` | divergence raises `ERR_DLD_SCALER_OVERFLOW` |
| `torch.utils.checkpoint.checkpoint(fn, *args, use_reentrant=False)` | `ActivationCheckpoint::checkpoint(fn, &args, false)` | determinism check on by default |
| `torch.distributions.Normal(loc, scale).rsample()` | `Normal::new(&loc, &scale).rsample([])` | returns `$preg` |
| `torch.distributions.kl_divergence(p, q)` | `DistOps::kl_divergence(&p, &q)` | no silent fallback |
| `torch.distributions.biject_to(c)` | `ConstraintRegistry::biject_to(&c)?` | |
| `torch.distributions.constraints.positive` | `DistributionConstraint::positive()` | |
| `tfp.distributions.MixtureSameFamily` | `MixtureSameFamily::new(...)` | |
| `tfp.bijectors.Chain` | `ComposeTransform` | |

---

# 4. REFERENCE ADDENDUM: API CONTRACTS, PARITY MAP, EDGE CASES & TEST GUIDANCE

## 4.1 Cross-Language Parity Map

| Capability | C / C++ (LibTorch / TF C++) | Python (PyTorch / TF / TFP) | Rust (`burn` / `rand_distr`) | Java (DL4J / DJL) | Vetra `$std::dl::data` / `amp` / `distributions` |
| :--- | :--- | :--- | :--- | :--- | :--- |
| DataLoader & Samplers | `torch::data::DataLoader` | `torch.utils.data.DataLoader`, `Sampler` | `burn::data::DataLoader` | `DataSetIterator` | `DataLoader`, `Dataset`, `IterableDataset`, `DistributedSampler` |
| Streaming `tf.data` | `tf::data::Dataset` | `tf.data.Dataset` (`map`, `interleave`, `prefetch`) | `futures::Stream` | `java.util.stream.Stream` | `TfDataset[T]` (`AUTOTUNE`, `DatasetOptions`) |
| Mixed precision (AMP) | `at::autocast` | `torch.amp.autocast`, `GradScaler`, `keras.mixed_precision` | `half::bf16` / `f16` | `Float16` workspace | `AutocastGuard`, `GradScaler`, `PrecisionPolicy`, `PplAutocastScope` |
| Activation checkpointing | `torch::checkpoint` | `torch.utils.checkpoint` | custom | gradient checkpointing | `ActivationCheckpoint`, `SelectiveCheckpointPlan`, `ReversibleCheckpoint` |
| Reparameterized distributions | custom | `torch.distributions.*`, `tfp.distributions.*` | `rand_distr` (non-AD) | `Apache Commons Math` | 40 distribution classes (37 + `InverseGamma`, `LogisticNormal`, `GeneralizedPareto`) + `rsample()` on `$preg` |
| Constraint registry | custom | `constraint_registry.biject_to/transform_to` | none | none | `ConstraintRegistry` |
| Resumable loaders | none | `StatefulDataLoader` | none | none | `StatefulDataLoader`, `LoaderState` |
| Loss scaling (Keras) | none | `LossScaleOptimizer` | none | none | `LossScaleOptimizer` |
| Bijectors & KL | custom | `torch.distributions.transforms`, `kl_divergence` | custom | custom | 19 `Transform` bijectors, `TransformedDistribution`, `DistOps::kl_divergence` |

## 4.2 Contract Matrix

| Component | Complexity | Memory Ownership (`$vmem`) | Thread-Safety | Primary Errors |
| :--- | :--- | :--- | :--- | :--- |
| `AutocastGuard` / `PplAutocastScope` | `O(1)` enter/exit | Thread-local autocast stack; casts activations in `$preg` | Thread-local; safe per stream/worker | — |
| `GradScaler::unscale_` / `step` | `O(P)` unscale + inf check | Reads/scales `$preg` grad slots in-place | Single optimizer thread | `NonParametricContainerError`, `ERR_DLD_SCALER_STATE`, `ERR_DLD_SCALER_OVERFLOW` |
| `ActivationCheckpoint::checkpoint` | `O(ops)` forward + `O(ops)` recompute | Discards intermediate `$preg`; retains inputs in `$parray` | Same stream as model forward/backward | `GradientPathCutError` |
| `ReversibleCheckpoint` | `O(ops)` forward/reconstruct | `O(1)` activation memory across depth | Same stream | `GradientPathCutError` |
| `TorchDistribution::rsample` | `O(sample_shape · event_shape)` | Returns `$preg` sample connected to `$param`/`$preg` | Safe across threads with independent RNG state | `ShapeMismatchForwardError` |
| `Transform::log_abs_det_jacobian` | `O(numel)` (or `O(1)` cached) | Caches `(x, y)` in `$preg` when `cache_size > 0` | Immutable if `cache_size == 0` | `ShapeMismatchForwardError` |
| `DistOps::kl_divergence` | `O(batch_shape)` closed-form | Returns `$preg[float64]` | Pure; thread-safe | `ERR_DLD_KL_NOT_REGISTERED` |
| `DataLoader::next_batch_async` | `O(batch_size)` collate | bounded prefetch ring in `$tier2_dram`/`$tier1_vram` | one consumer; many workers | `ERR_DLD_WORKER_FAILED`, `ERR_DLD_WORKER_TIMEOUT`, `ERR_DLD_COLLATE_SHAPE` |

## 4.3 Edge Cases & Numerical Stability

1. **`GradScaler` with `float16` vs `bfloat16`**: `bfloat16` shares `float32`'s 8-bit exponent range, so `GradScaler` is typically `enabled: false` for `bfloat16`; under `float16`, if `unscale_` detects `Inf`/`NaN` in any `$preg`, `step()` skips the optimizer update and halves the scale (`backoff_factor = 0.5`).
2. **Non-reentrant checkpointing (`use_reentrant: false`)**: preferred over `use_reentrant: true` because it preserves `AutogradContext` hooks, supports `NoGradGuard` inside checkpointed blocks, and avoids hanging on unused inputs.
3. **Distribution support validation**: `DistributionConstraint::check` validates domain invariants (e.g., `positive` for `Gamma`/`Exponential` scale, `simplex` for `Dirichlet`, `corr_cholesky` for `LKJCholesky`); invalid parameters produce `NaN` `log_prob` unless strict validation is enabled.
4. **`rsample` vs `sample`**: `rsample` uses pathwise reparameterization and returns `$preg[float64]` with VJP intact; discrete distributions (`Categorical`, `Bernoulli`, `Poisson`) only support `sample()` (or `Relaxed*` / `OneHotCategoricalStraightThrough` for differentiable approximations).
5. **`Transform::with_cache(1)`**: caching `(x, y)` avoids recomputing expensive bijector inverses (e.g., `StickBreakingTransform`, `LowerCholeskyTransform`) during `log_prob(y)` after `rsample()`.
6. **`TfDataset::shard` & `DistributedSampler`**: always call `DistributedSampler::set_epoch(epoch)` before each epoch so the deterministic permutation seed advances; otherwise every epoch repeats the exact same shard order.

## 4.4 Worked Example — AMP `GradScaler` + `SelectiveCheckpointPlan` + Reparameterized VAE

```vetra
$import: { $std::dl; }

$fn: vae_amp_step(
    $mut Sequential encoder,
    $mut Sequential decoder,
    Optimizer opt,
    &TorchTensor[float32] x
) -> Result[float64, DlError] {
    $var: AutocastGuard amp <- AutocastGuard::enter("cuda", TensorDType::Float16, true);
    $var: GradScaler scaler <- GradScaler::new("cuda", 65536.0, 2.0, 0.5, 2000u, true);
    $var: SelectiveCheckpointPlan ckpt_plan <- SelectiveCheckpointPlan::new(true, 0.70);

    $var: $preg[float32] h <- ckpt_plan.wrap_ppl_stage("enc", |inp| encoder.forward(inp), x);
    $var: Normal prior <- Normal::new(&TorchTensor::zeros_like(&h), &TorchTensor::ones_like(&h));
    $var: Normal post <- Normal::new(&h, &TorchTensor::ones_like(&h) * 0.1);
    $var: $preg[float64] z <- post.rsample([]);
    $var: $preg[float64] kl <- DistOps::kl_divergence(&post, &prior).sum();
    $var: $preg[float32] recon <- decoder.forward(z.to_f32());
    $var: $preg[float32] loss <- ((recon - x) * (recon - x)).mean() + kl.to_f32();

    opt.zero_grad(true);
    scaler.scale(&loss).backward();
    scaler.unscale_(opt)?;
    scaler.step(opt);
    scaler.update(None);
    amp.$exit();
    $ret Ok(loss.item());
}
```

## 4.5 Performance, Platform & Test Guidance

- **Selective Checkpointing**: `SelectiveCheckpointPlan` with `binomial_sqrt_schedule: true` bounds peak `$preg` VRAM to $O(\sqrt{L})$ across $L$ transformer layers while keeping compute overhead under ~25% by saving `CheckpointPolicy::MUST_SAVE` attention outputs.
- **Testing & Benchmarks**:
  - **AMP overflow recovery**: inject `1e5` into a `$preg` gradient slot and verify `GradScaler::step` skips `opt.step()` and halves `scale`.
  - **VAE / reparameterization gradcheck**: verify `Normal::rsample`, `Beta::rsample`, and `TransformedDistribution::rsample` propagate finite gradients to `$param` `loc`/`scale`.
  - **Bijector round-trip**: assert `t.inv().call(t.call(x))` recovers `x` within `1e-6` and `log_abs_det_jacobian` matches numerical Jacobian determinants.
- **Band note**: `ERR_DLD_*` codes live in `E6370..E6399`; the legacy `E8401..E8408` wire errors of the dataloader doc are unchanged.
- **Cross-links**: [`std-dataloader-and-tensordata-library.md`](std-dataloader-and-tensordata-library.md), [`std-dl-library.md`](std-dl-library.md), [`std-dl-optimizers-schedules-library.md`](std-dl-optimizers-schedules-library.md).

