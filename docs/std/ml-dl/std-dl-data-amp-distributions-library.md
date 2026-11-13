# DL PACKAGE MEMBER: DATA PIPELINES (`DataLoader` / `tf.data`), AMP, CHECKPOINTING & DISTRIBUTIONS ($std::dl::data, tf_data, amp, distributions)

- **NOTE**: Member #4 of the **`std-dl`** Standard Library Package ([`std-dl-library.md`](std-dl-library.md), `$default` scope). For the exhaustive standalone **DataLoader & TensorData** specification (covering all `torch.utils.data`, `torchdata` DataPipes, `tf.data`, Parquet/Arrow/Safetensors/HDF5/LMDB/WebDataset/mmap streaming, `$vmem` zero-copy prefetching, and resumable single-slot hot checkpointing), see [`std-dataloader-and-tensordata-library.md`](std-dataloader-and-tensordata-library.md) (`$std::data` / `$std::tensordata`). Backed cleanly by [`AsyncPrefetchWorkerPool`](../core/std-concurrency-library.md), [`TfRecordReader`/`Writer`](../file/std-file-sqlite-hdf5-binary-library.md), and [`TorchDistributionEngine`](../math/std-advmath-combinatorics-prob-library.md).
- **NOTE**: Activation checkpointing stages boundary activations cleanly in **`$preg` / `$parray`**, `GradScaler` operates on **`$preg`** gradient registers, and reparameterized distribution samples (`rsample`) return **`$preg`** tensors propagating VJP gradients strictly back to **`$param`** parameters.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax (`__xxx`) is strictly forbidden.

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
    $static $method: "tfrecord_dataset"(&$arr[str] filenames, Option[str] compression_type <- None, i64 num_parallel_reads <- -1) -> TfDataset[Vec[uint8]];
    $static $method: "text_line_dataset"(&$arr[str] filenames) -> TfDataset[str];
    $static $method: "fixed_length_record_dataset"(&$arr[str] filenames, usize record_bytes) -> TfDataset[Vec[uint8]];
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
    TransformedDistribution, DistOps
};
```

---

# 3. REFERENCE ADDENDUM: API CONTRACTS, PARITY MAP, EDGE CASES & TEST GUIDANCE

## 3.1 Cross-Language Parity Map

| Capability | C / C++ (LibTorch / TF C++) | Python (PyTorch / TF / TFP) | Rust (`burn` / `rand_distr`) | Java (DL4J / DJL) | Vetra `$std::dl::data` / `amp` / `distributions` |
| :--- | :--- | :--- | :--- | :--- | :--- |
| DataLoader & Samplers | `torch::data::DataLoader` | `torch.utils.data.DataLoader`, `Sampler` | `burn::data::DataLoader` | `DataSetIterator` | `DataLoader`, `Dataset`, `IterableDataset`, `DistributedSampler` |
| Streaming `tf.data` | `tf::data::Dataset` | `tf.data.Dataset` (`map`, `interleave`, `prefetch`) | `futures::Stream` | `java.util.stream.Stream` | `TfDataset[T]` (`AUTOTUNE`, `DatasetOptions`) |
| Mixed precision (AMP) | `at::autocast` | `torch.amp.autocast`, `GradScaler`, `keras.mixed_precision` | `half::bf16` / `f16` | `Float16` workspace | `AutocastGuard`, `GradScaler`, `PrecisionPolicy`, `PplAutocastScope` |
| Activation checkpointing | `torch::checkpoint` | `torch.utils.checkpoint` | custom | gradient checkpointing | `ActivationCheckpoint`, `SelectiveCheckpointPlan`, `ReversibleCheckpoint` |
| Reparameterized distributions | custom | `torch.distributions.*`, `tfp.distributions.*` | `rand_distr` (non-AD) | `Apache Commons Math` | 37 `TorchDistribution` classes + `rsample()` on `$preg` |
| Bijectors & KL | custom | `torch.distributions.transforms`, `kl_divergence` | custom | custom | 19 `Transform` bijectors, `TransformedDistribution`, `DistOps::kl_divergence` |

## 3.2 Contract Matrix

| Component | Complexity | Memory Ownership (`$vmem`) | Thread-Safety | Primary Errors |
| :--- | :--- | :--- | :--- | :--- |
| `AutocastGuard` / `PplAutocastScope` | `O(1)` enter/exit | Thread-local autocast stack; casts activations in `$preg` | Thread-local; safe per stream/worker | — |
| `GradScaler::unscale_` / `step` | `O(P)` unscale + inf check | Reads/scales `$preg` grad slots in-place | Single optimizer thread | `NonParametricContainerError` |
| `ActivationCheckpoint::checkpoint` | `O(ops)` forward + `O(ops)` recompute | Discards intermediate `$preg`; retains inputs in `$parray` | Same stream as model forward/backward | `GradientPathCutError` |
| `ReversibleCheckpoint` | `O(ops)` forward/reconstruct | `O(1)` activation memory across depth | Same stream | `GradientPathCutError` |
| `TorchDistribution::rsample` | `O(sample_shape · event_shape)` | Returns `$preg` sample connected to `$param`/`$preg` | Safe across threads with independent RNG state | `ShapeMismatchForwardError` |
| `Transform::log_abs_det_jacobian` | `O(numel)` (or `O(1)` cached) | Caches `(x, y)` in `$preg` when `cache_size > 0` | Immutable if `cache_size == 0` | `ShapeMismatchForwardError` |
| `DistOps::kl_divergence` | `O(batch_shape)` closed-form | Returns `$preg[float64]` | Pure; thread-safe | — |

## 3.3 Edge Cases & Numerical Stability

1. **`GradScaler` with `float16` vs `bfloat16`**: `bfloat16` shares `float32`'s 8-bit exponent range, so `GradScaler` is typically `enabled: false` for `bfloat16`; under `float16`, if `unscale_` detects `Inf`/`NaN` in any `$preg`, `step()` skips the optimizer update and halves the scale (`backoff_factor = 0.5`).
2. **Non-reentrant checkpointing (`use_reentrant: false`)**: preferred over `use_reentrant: true` because it preserves `AutogradContext` hooks, supports `NoGradGuard` inside checkpointed blocks, and avoids hanging on unused inputs.
3. **Distribution support validation**: `DistributionConstraint::check` validates domain invariants (e.g., `positive` for `Gamma`/`Exponential` scale, `simplex` for `Dirichlet`, `corr_cholesky` for `LKJCholesky`); invalid parameters produce `NaN` `log_prob` unless strict validation is enabled.
4. **`rsample` vs `sample`**: `rsample` uses pathwise reparameterization and returns `$preg[float64]` with VJP intact; discrete distributions (`Categorical`, `Bernoulli`, `Poisson`) only support `sample()` (or `Relaxed*` / `OneHotCategoricalStraightThrough` for differentiable approximations).
5. **`Transform::with_cache(1)`**: caching `(x, y)` avoids recomputing expensive bijector inverses (e.g., `StickBreakingTransform`, `LowerCholeskyTransform`) during `log_prob(y)` after `rsample()`.
6. **`TfDataset::shard` & `DistributedSampler`**: always call `DistributedSampler::set_epoch(epoch)` before each epoch so the deterministic permutation seed advances; otherwise every epoch repeats the exact same shard order.

## 3.4 Worked Example — AMP `GradScaler` + `SelectiveCheckpointPlan` + Reparameterized VAE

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

## 3.5 Performance, Platform & Test Guidance

- **Selective Checkpointing**: `SelectiveCheckpointPlan` with `binomial_sqrt_schedule: true` bounds peak `$preg` VRAM to $O(\sqrt{L})$ across $L$ transformer layers while keeping compute overhead under ~25% by saving `CheckpointPolicy::MUST_SAVE` attention outputs.
- **Testing & Benchmarks**:
  - **AMP overflow recovery**: inject `1e5` into a `$preg` gradient slot and verify `GradScaler::step` skips `opt.step()` and halves `scale`.
  - **VAE / reparameterization gradcheck**: verify `Normal::rsample`, `Beta::rsample`, and `TransformedDistribution::rsample` propagate finite gradients to `$param` `loc`/`scale`.
  - **Bijector round-trip**: assert `t.inv().call(t.call(x))` recovers `x` within `1e-6` and `log_abs_det_jacobian` matches numerical Jacobian determinants.
- **Cross-links**: [`std-dataloader-and-tensordata-library.md`](std-dataloader-and-tensordata-library.md), [`std-dl-library.md`](std-dl-library.md), [`std-dl-optimizers-schedules-library.md`](std-dl-optimizers-schedules-library.md).

