# STANDARD DATALOADER & TENSORDATA PACKAGE ($std::data / $std::tensordata / $std::torch::data / $std::tf::data / pkg: std-data)

- **NOTE**: This specification defines the exhaustive **`std-data` (`$std::data`, aliased as `$std::tensordata`, `$std::torch::data`, and `$std::tf::data`) Standard Library Package**, registered natively inside Vetra's **`$default`** standard library prelude (`at $env:$path::$default <- "std.data" get .` or `"std.tensordata"`).
- **NOTE**: Pure tensor math primitives (`TorchTensor`, `TensorDevice`, `TensorDType`) are reused from [`$std::linalg`](../math/std-matrix-tensor-library.md), tabular `DataFrame` bridges from [`$std::dataframe`](../db/std-dataframe-library.md), columnar Parquet/Arrow/Feather/ORC readers from [`std-file-parquet-arrow-library.md`](../file/std-file-parquet-arrow-library.md), HDF5/Safetensors/TFRecord/Npy binary formats from [`std-file-sqlite-hdf5-binary-library.md`](../file/std-file-sqlite-hdf5-binary-library.md), and async worker pools from [`std-concurrency-library.md`](../core/std-concurrency-library.md) without duplication.
- **NOTE**: All DataLoader batches and TensorData stores operate strictly over **Vetra's unified logical `$vmem` array** (`memory-safety.md`)—using asynchronous `io_uring` `SQPOLL` + `$tc` `$p1` prefetching, `Origin ± Delta` physical deduplication across epochs/tasks, barrier-free `CPU + GPU + MPU` staging, hardware ECC scrubbing (`E8312`), `PWR_FAIL` flush (`E8313`), and exact-batch resumability via the task's single-slot backend-encrypted hot checkpoint (`$boot_hot_ckpt_zone`, `E8314`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax (`__xxx`) is strictly forbidden. In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

---

# 1. PACKAGE MANIFEST (`$pkg`), NAMESPACES & ARCHITECTURE

```vetra
$pkg: ($name <- "std-data"; $version <- "1.0.0"; $prelude <- "$default") {
    $aliases: [ "$std::data", "$std::tensordata", "$std::torch::data", "$std::tf::data", "$std::dl::data" ];
    $depends: [ "std-linalg", "std-dataframe", "std-file-columnar", "std-file-binaryfmt", "std-concurrency", "std-memops", "std-dl" ];
}
```

```text
+---------------------------------------------------------------------------------------------------+
|                   $std::data / $std::tensordata Architecture ($vmem Zero-Copy)                    |
+---------------------------------------------------------------------------------------------------+
|  Storage Sources        |  Composition & Samplers     |  Async Engine         |  Compute Targets  |
|  - TensorDataset        |  - Sequential/RandomSampler |  - DataLoader[T]      |  - $tier1_vram    |
|  - Parquet/Arrow/ORC    |  - WeightedRandomSampler    |  - TfDataset[T]       |  - $tier2_dram    |
|  - Safetensors/HDF5/Npy |  - DistributedSampler       |  - IterDataPipe[T]    |  - $tier3_cxl     |
|  - WebDataset (.tar)    |  - DistributedDynamicBatch  |  - io_uring SQPOLL    |  - CPU/GPU/MPU    |
|  - TFRecord / LMDB/mmap |  - EpochResumeSampler       |  - Origin +- Delta    |  - $boot_hot_ckpt |
+---------------------------------------------------------------------------------------------------+
```

---

# 2. CORE DATASET TRAITS & MAP-/ITERABLE-STYLE CONTAINERS (`torch.utils.data`)

```vetra
$trait: Dataset[T] {
    $fn:"len"($self_ref) -> usize;
    $fn:"get_item"($self_ref, usize index) -> T;
}

$trait: IterableDataset[T] {
    $fn:"iter_stream"($self_ref) -> $iter[T];
}

$trait: SizedIterableDataset[T] {
    $fn:"len"($self_ref) -> usize;
    $fn:"iter_stream"($self_ref) -> $iter[T];
}

$trait: TensorDataSource[T] {
    $fn:"tensor_schema"($self_ref) -> $dict[String, TensorDType];
    $fn:"vmem_tier_hint"($self_ref) -> VmemTier;
}

$trait: ShardableDataset[T] {
    $fn:"shard"($self_ref, usize num_shards, usize shard_index) -> Self;
}

$trait: StatefulDataComponent {
    $fn:"state_dict"($self_ref) -> $dict[String, AnyValue];
    $fn:"load_state_dict"($mut self, &$dict[String, AnyValue] state) -> Result[void, AnyError];
}

$cls: "TensorDataset" {
    $field: $arr[TorchTensor[Any]] tensors;
    $mtd: "new"(&$arr[TorchTensor[Any]] tensors) -> TensorDataset;
    $mtd: "len"($self_ref) -> usize;
    $mtd: "get_item"($self_ref, usize index) -> $tuple[TorchTensor[Any], ...];
    $mtd: "pin_to_vmem_tier"($mut self, VmemTier tier) -> Result[void, AnyError];
}

$cls: "NamedTensorDataset" {
    $field: $dict[String, TorchTensor[Any]] columns;
    $mtd: "new"(&$dict[String, TorchTensor[Any]] columns) -> NamedTensorDataset;
    $mtd: "len"($self_ref) -> usize;
    $mtd: "get_item"($self_ref, usize index) -> $dict[String, TorchTensor[Any]];
    $mtd: "select_columns"($self_ref, &$arr[String] keys) -> NamedTensorDataset;
}

$cls: "StackDataset" {
    $mtd: "new"(&$dict[String, Dataset[Any]] datasets) -> StackDataset;
    $mtd: "len"($self_ref) -> usize;
    $mtd: "get_item"($self_ref, usize index) -> $dict[String, AnyValue];
}

$cls: "ConcatDataset"[T] {
    $field: $arr[Dataset[T]] datasets;
    $field: $arr[usize] cumulative_sizes;
    $mtd: "new"(&$arr[Dataset[T]] datasets) -> ConcatDataset[T];
    $mtd: "len"($self_ref) -> usize;
    $mtd: "get_item"($self_ref, usize index) -> T;
}

$cls: "ChainDataset"[T] {
    $field: $arr[IterableDataset[T]] datasets;
    $mtd: "new"(&$arr[IterableDataset[T]] datasets) -> ChainDataset[T];
    $mtd: "iter_stream"($self_ref) -> $iter[T];
}

$cls: "Subset"[T] {
    $field: Dataset[T] dataset;
    $field: $arr[usize] indices;
    $mtd: "new"(Dataset[T] dataset, &$arr[usize] indices) -> Subset[T];
    $mtd: "len"($self_ref) -> usize;
    $mtd: "get_item"($self_ref, usize index) -> T;
}

$cls: "SplitDataset"[T] {
    $field: $arr[Subset[T]] splits;
    $mtd: "get"($self_ref, usize split_idx) -> Subset[T];
}

$cls: "CachedRamDataset"[T] {
    $mtd: "new"(Dataset[T] source, VmemTier cache_tier <- VmemTier::Tier2Dram, bool enable_origin_delta <- true) -> CachedRamDataset[T];
    $mtd: "len"($self_ref) -> usize;
    $mtd: "get_item"($self_ref, usize index) -> T;
    $mtd: "evict_cold_to_zram"($mut self) -> uint64;
}

$cls: "MappedDataset"[T, U] {
    $mtd: "new"(Dataset[T] source, Fn[U(T)] transform) -> MappedDataset[T, U];
    $mtd: "len"($self_ref) -> usize;
    $mtd: "get_item"($self_ref, usize index) -> U;
}

$cls: "BufferedShuffleDataset"[T] {
    $mtd: "new"(IterableDataset[T] source, usize buffer_size, Option[u64] seed <- None) -> BufferedShuffleDataset[T];
    $mtd: "iter_stream"($self_ref) -> $iter[T];
}

$cls: "CycleDataset"[T] {
    $mtd: "new"(IterableDataset[T] source, Option[u64] max_epochs <- None) -> CycleDataset[T];
    $mtd: "iter_stream"($self_ref) -> $iter[T];
}

$fn:"random_split"[T](Dataset[T] dataset, &$arr[float64] lengths, Option[u64] generator_seed <- None) -> $arr[Subset[T]];
$fn:"concat_datasets"[T](&$arr[Dataset[T]] datasets) -> ConcatDataset[T];
$fn:"chain_datasets"[T](&$arr[IterableDataset[T]] datasets) -> ChainDataset[T];
$fn:"subset_slice"[T](Dataset[T] dataset, usize start, usize stop, usize step <- 1u) -> Subset[T];
```

---

# 3. COMPLETE SAMPLERS & DYNAMIC TOKEN/LENGTH-BUCKETED BATCHING

```vetra
$trait: Sampler[Idx] {
    $fn:"iter_indices"($self_ref) -> $iter[Idx];
    $fn:"len"($self_ref) -> usize;
}

$cls: "SequentialSampler" {
    $mtd: "new"(usize data_source_len) -> SequentialSampler;
    $mtd: "iter_indices"($self_ref) -> $iter[usize];
    $mtd: "len"($self_ref) -> usize;
}

$cls: "RandomSampler" {
    $mtd: "new"(usize data_source_len, bool replacement <- false, Option[usize] num_samples <- None, Option[u64] seed <- None) -> RandomSampler;
    $mtd: "iter_indices"($self_ref) -> $iter[usize];
    $mtd: "len"($self_ref) -> usize;
}

$cls: "SubsetRandomSampler" {
    $mtd: "new"(&$arr[usize] indices, Option[u64] seed <- None) -> SubsetRandomSampler;
    $mtd: "iter_indices"($self_ref) -> $iter[usize];
    $mtd: "len"($self_ref) -> usize;
}

$cls: "WeightedRandomSampler" {
    $mtd: "new"(&$arr[float64] weights, usize num_samples, bool replacement <- true, Option[u64] seed <- None) -> WeightedRandomSampler;
    $mtd: "iter_indices"($self_ref) -> $iter[usize];
    $mtd: "len"($self_ref) -> usize;
}

$cls: "BatchSampler" {
    $mtd: "new"(Sampler[usize] sampler, usize batch_size, bool drop_last <- false) -> BatchSampler;
    $mtd: "iter_indices"($self_ref) -> $iter[$arr[usize]];
    $mtd: "len"($self_ref) -> usize;
}

$cls: "DistributedSampler" {
    $mtd: "new"(usize dataset_len, Option[i32] num_replicas <- None, Option[i32] rank <- None, bool shuffle <- true, u64 seed <- 0u, bool drop_last <- false) -> DistributedSampler;
    $mtd: "set_epoch"($mut self, u32 epoch) -> void;
    $mtd: "iter_indices"($self_ref) -> $iter[usize];
    $mtd: "len"($self_ref) -> usize;
}

# Dynamic token-budget / sequence-length bucket sampler for LLM/Transformer training
$cls: "DistributedDynamicBatchSampler" {
    $mtd: "new"(&$arr[usize] sample_lengths, usize max_tokens_per_batch, usize max_batch_size <- 256u, usize num_buckets <- 32u, u32 num_replicas <- 1u, u32 rank <- 0u, u64 seed <- 0u) -> DistributedDynamicBatchSampler;
    $mtd: "set_epoch"($mut self, u32 epoch) -> void;
    $mtd: "iter_indices"($self_ref) -> $iter[$arr[usize]];
    $mtd: "len"($self_ref) -> usize;
}

$cls: "StratifiedBatchSampler" {
    $mtd: "new"(&$arr[i64] class_labels, usize batch_size, bool drop_last <- false, Option[u64] seed <- None) -> StratifiedBatchSampler;
    $mtd: "iter_indices"($self_ref) -> $iter[$arr[usize]];
    $mtd: "len"($self_ref) -> usize;
}

$cls: "InfiniteSampler" {
    $mtd: "new"(usize dataset_len, bool shuffle <- true, u64 seed <- 0u) -> InfiniteSampler;
    $mtd: "iter_indices"($self_ref) -> $iter[usize];
}

# Resumable sampler persisted inside Vetra's single-slot hot checkpoint ($boot_hot_ckpt_zone)
$cls: "EpochResumeSampler" {
    $mtd: "new"(Sampler[usize] inner_sampler) -> EpochResumeSampler;
    $mtd: "cursor_position"($self_ref) -> $tuple[u32, usize];
    $mtd: "advance_to"($mut self, u32 epoch, usize sample_offset) -> void;
    $mtd: "state_dict"($self_ref) -> $dict[String, AnyValue];
    $mtd: "load_state_dict"($mut self, &$dict[String, AnyValue] state) -> Result[void, AnyError];
}
```

---

# 4. `DataLoader[T]`, WORKERS, COLLATION & `$vmem` ZERO-COPY PREFETCHING

Unlike Python's `multiprocessing` pickle serialization and host-to-device copy stalls, Vetra `DataLoader[T]` workers write directly into logical `$vmem` slabs (`$tier2_dram` / `$tier1_vram` / `$tier3_cxl`) via `io_uring` `SQPOLL` + `$tc` `$p1` async prefetch, deduplicate repeated sequences/prefixes via `Origin ± Delta`, and pass invariant `$vmem` tensor handles across **CPU + GPU + MPU** with zero copy barriers:

```vetra
$struct: WorkerInfo {
    $field: u32  id;
    $field: u32  num_workers;
    $field: u64  seed;
    $field: bool is_persistent;
}

$struct: DataLoaderConfig {
    $field: usize    batch_size <- 1u;
    $field: bool     shuffle <- false;
    $field: u32      num_workers <- 0u;
    $field: bool     pin_memory <- false;
    $field: str      pin_memory_device <- "cuda:0";
    $field: bool     drop_last <- false;
    $field: float64  timeout_sec <- 0.0;
    $field: usize    prefetch_factor <- 2u;
    $field: bool     persistent_workers <- false;
    $field: bool     in_order <- true;
    $field: bool     non_blocking_h2d <- true;
    $field: VmemTier vmem_tier_target <- VmemTier::Tier1Vram;
    $field: bool     enable_origin_delta_batch_dedup <- true;
}

$cls: "DataLoader"[T] {
    $field: DataLoaderConfig config;

    $mtd: "new"(Dataset[T] dataset, DataLoaderConfig config <- DataLoaderConfig(), Option[Sampler[usize]] sampler <- None, Option[BatchSampler] batch_sampler <- None, Option[Fn[AnyValue(&$arr[T])]] collate_fn <- None, Option[Fn[void(u32)]] worker_init_fn <- None, Option[u64] generator_seed <- None) -> DataLoader[T];
    $mtd: "from_iterable"(IterableDataset[T] dataset, DataLoaderConfig config <- DataLoaderConfig(), Option[Fn[AnyValue(&$arr[T])]] collate_fn <- None) -> DataLoader[T];
    $mtd: "iter_batches"($self_ref) -> $iter[T];
    $mtd: "len"($self_ref) -> usize;
    $mtd: "prefetch_stats"($self_ref) -> $tuple[usize, usize, uint64];
    $mtd: "state_dict"($self_ref) -> $dict[String, AnyValue];
    $mtd: "load_state_dict"($mut self, &$dict[String, AnyValue] state) -> Result[void, AnyError];
    $mtd: "shutdown_workers"($mut self) -> void;
}

$fn:"get_worker_info"() -> Option[WorkerInfo];
$fn:"default_collate"[T](&$arr[T] batch) -> TorchTensor[Any];
$fn:"default_convert"[T](T data) -> AnyValue;
$fn:"pad_sequence_collate"(&$arr[TorchTensor[Any]] batch, float64 padding_value <- 0.0, bool batch_first <- true) -> $tuple[TorchTensor[Any], TorchTensor[bool]];
$fn:"dict_collate"(&$arr[$dict[String, TorchTensor[Any]]] batch) -> $dict[String, TorchTensor[Any]];
$fn:"ragged_nested_collate"(&$arr[TorchTensor[Any]] batch) -> NestedTensor;
$fn:"packed_llm_sequence_collate"(&$arr[TorchTensor[int64]] sequences, usize max_seq_len) -> $tuple[TorchTensor[int64], TorchTensor[int32], usize];
```

---

# 5. TENSORFLOW `tf.data.Dataset` & `DatasetOptions` PARITY (`$std::tf::data`)

```vetra
$const: i64 AUTOTUNE <- -1;

$enum: DeterministicMode : uint8 { Default = 0, Deterministic = 1, NonDeterministic = 2 }

$struct: ThreadingOptions {
    $field: usize max_intra_op_parallelism <- 0u;
    $field: usize private_threadpool_size <- 0u;
}

$struct: AutotuneOptions {
    $field: bool   enabled <- true;
    $field: uint64 ram_budget_bytes <- 0u;
    $field: u32    cpu_budget <- 0u;
}

$struct: OptimizationOptions {
    $field: bool apply_default_optimizations <- true;
    $field: bool map_and_batch_fusion <- true;
    $field: bool map_parallelization <- true;
    $field: bool noop_elimination <- true;
    $field: bool vmem_zero_copy_bypass <- true;
}

$struct: DatasetOptions {
    $field: DeterministicMode   deterministic <- DeterministicMode::Default;
    $field: ThreadingOptions    threading;
    $field: AutotuneOptions     autotune;
    $field: OptimizationOptions experimental_optimization;
}

$cls: "TfDataset"[T] {
    $static $method: "from_tensors"[U](U tensors) -> TfDataset[U];
    $static $method: "from_tensor_slices"[U](U tensors) -> TfDataset[U];
    $static $method: "from_generator"[U](Fn[$iter[U]()] generator) -> TfDataset[U];
    $static $method: "range"(i64 start, i64 stop, i64 step <- 1) -> TfDataset[i64];
    $static $method: "list_files"(str file_pattern, bool shuffle <- true, Option[u64] seed <- None) -> TfDataset[str];
    $static $method: "tfrecord_dataset"(&$arr[str] filenames, Option[str] compression_type <- None, i64 num_parallel_reads <- -1) -> TfDataset[$arr[uint8]];
    $static $method: "text_line_dataset"(&$arr[str] filenames, Option[str] compression_type <- None, i64 num_parallel_reads <- -1) -> TfDataset[str];
    $static $method: "fixed_length_record_dataset"(&$arr[str] filenames, usize record_bytes, usize header_bytes <- 0u, usize footer_bytes <- 0u) -> TfDataset[$arr[uint8]];
    $static $method: "csv_dataset"(&$arr[str] filenames, &$arr[str] record_defaults, bool header <- true, str field_delim <- ",") -> TfDataset[$arr[AnyValue]];

    $mtd: "map"[O]($self_ref, Fn[O(T)] map_func, i64 num_parallel_calls <- -1, Option[bool] deterministic <- None) -> TfDataset[O];
    $mtd: "flat_map"[O]($self_ref, Fn[TfDataset[O](T)] map_func) -> TfDataset[O];
    $mtd: "interleave"[O]($self_ref, Fn[TfDataset[O](T)] map_func, i64 cycle_length <- -1, usize block_length <- 1u, i64 num_parallel_calls <- -1) -> TfDataset[O];
    $mtd: "filter"($self_ref, Fn[bool(T)] predicate) -> TfDataset[T];
    $mtd: "batch"($self_ref, usize batch_size, bool drop_remainder <- false, i64 num_parallel_calls <- -1) -> TfDataset[T];
    $mtd: "padded_batch"($self_ref, usize batch_size, &$arr[i64] padded_shapes, float64 padding_value <- 0.0, bool drop_remainder <- false) -> TfDataset[T];
    $mtd: "sparse_batch"($self_ref, usize batch_size, &$arr[i64] row_shape) -> TfDataset[T];
    $mtd: "unbatch"($self_ref) -> TfDataset[T];
    $mtd: "window"($self_ref, usize size, Option[usize] shift <- None, usize stride <- 1u, bool drop_remainder <- false) -> TfDataset[TfDataset[T]];
    $mtd: "group_by_window"($self_ref, Fn[i64(T)] key_func, Fn[TfDataset[T](i64, TfDataset[T])] reduce_func, usize window_size) -> TfDataset[T];
    $mtd: "shuffle"($self_ref, usize buffer_size, Option[u64] seed <- None, bool reshuffle_each_iteration <- true) -> TfDataset[T];
    $mtd: "repeat"($self_ref, Option[i64] count <- None) -> TfDataset[T];
    $mtd: "take"($self_ref, i64 count) -> TfDataset[T];
    $mtd: "skip"($self_ref, i64 count) -> TfDataset[T];
    $mtd: "shard"($self_ref, usize num_shards, usize index) -> TfDataset[T];
    $mtd: "cache"($self_ref, str filename <- "") -> TfDataset[T];
    $mtd: "prefetch"($self_ref, i64 buffer_size <- -1) -> TfDataset[T];
    $mtd: "with_options"($self_ref, DatasetOptions options) -> TfDataset[T];
    $mtd: "apply"[O]($self_ref, Fn[TfDataset[O](TfDataset[T])] transformation_func) -> TfDataset[O];
    $mtd: "enumerate"($self_ref, i64 start <- 0) -> TfDataset[$tuple[i64, T]];
    $static $method: "zip"[A, B](TfDataset[A] a, TfDataset[B] b) -> TfDataset[$tuple[A, B]];
    $mtd: "concatenate"($self_ref, TfDataset[T] other) -> TfDataset[T];
    $static $method: "sample_from_datasets"[U](&$arr[TfDataset[U]] datasets, Option[&$arr[float64]] weights <- None, Option[u64] seed <- None) -> TfDataset[U];
    $static $method: "choose_from_datasets"[U](&$arr[TfDataset[U]] datasets, TfDataset[i64] choice_dataset) -> TfDataset[U];
    $mtd: "rejection_resample"($self_ref, Fn[usize(T)] class_func, &$arr[float64] target_dist, Option[u64] seed <- None) -> TfDataset[$tuple[usize, T]];
    $mtd: "reduce"[S]($self_ref, S initial_state, Fn[S(S, T)] reduce_func) -> S;
    $mtd: "scan"[S, O]($self_ref, S initial_state, Fn[$tuple[S, O](S, T)] scan_func) -> TfDataset[O];
    $mtd: "snapshot"($self_ref, str path, str compression <- "AUTO") -> TfDataset[T];
    $mtd: "save"($self_ref, str path, str compression <- "AUTO") -> Result[void, AnyError];
    $static $method: "load"[U](str path) -> TfDataset[U];
    $mtd: "as_vmem_tensor_iterator"($self_ref) -> $iter[T];
}
```

---

# 6. TENSORDATA STORAGE BACKENDS, `DataPipe` STREAMING & MULTI-MODAL DATASETS

```vetra
# Zero-copy O_DIRECT / mmap / io_uring storage-backed TensorData adapters
$cls: "MemoryMappedTensorStore" {
    $mtd: "open"(str path, TensorDType dtype, &$arr[usize] sample_shape, bool read_only <- true, VmemTier stage_tier <- VmemTier::Tier5Storage) -> Result[MemoryMappedTensorStore, AnyError];
    $mtd: "len"($self_ref) -> usize;
    $mtd: "get_item"($self_ref, usize index) -> TorchTensor[Any];
    $mtd: "prefetch_range"($self_ref, usize start_idx, usize count) -> void;
}

$cls: "TokenizedMemmapDataset" {
    $mtd: "open"(str bin_path, usize context_len, TensorDType token_dtype <- TensorDType::UInt16, usize stride <- 0u) -> Result[TokenizedMemmapDataset, AnyError];
    $mtd: "len"($self_ref) -> usize;
    $mtd: "get_item"($self_ref, usize index) -> $tuple[TorchTensor[int64], TorchTensor[int64]];
}

$cls: "ParquetTensorDataset" {
    $mtd: "open"(&$arr[str] paths, &$arr[String] feature_columns, Option[str] label_column <- None, usize row_group_prefetch <- 4u) -> Result[ParquetTensorDataset, AnyError];
    $mtd: "iter_stream"($self_ref) -> $iter[$dict[String, TorchTensor[Any]]];
}

$cls: "ArrowIpcTensorDataset" {
    $mtd: "open"(str path, bool zero_copy_vmem <- true) -> Result[ArrowIpcTensorDataset, AnyError];
    $mtd: "len"($self_ref) -> usize;
    $mtd: "get_item"($self_ref, usize index) -> $dict[String, TorchTensor[Any]];
}

$cls: "SafetensorsShardDataset" {
    $mtd: "open"(&$arr[str] shard_paths, bool verify_crc <- true) -> Result[SafetensorsShardDataset, AnyError];
    $mtd: "len"($self_ref) -> usize;
    $mtd: "get_tensor_record"($self_ref, usize index) -> $dict[String, TorchTensor[Any]];
}

$cls: "Hdf5TensorDataset" {
    $mtd: "open"(str h5_path, str dataset_key, Option[str] label_key <- None) -> Result[Hdf5TensorDataset, AnyError];
    $mtd: "len"($self_ref) -> usize;
    $mtd: "get_item"($self_ref, usize index) -> $tuple[TorchTensor[Any], Option[TorchTensor[Any]]];
}

$cls: "LmdbKvDataset" {
    $mtd: "open"(str env_dir, bool read_only <- true, bool lock <- false) -> Result[LmdbKvDataset, AnyError];
    $mtd: "len"($self_ref) -> usize;
    $mtd: "get_item"($self_ref, usize index) -> $arr[uint8];
}

$cls: "WebDatasetTarStream" {
    $mtd: "open"(&$arr[str] tar_or_zst_urls, bool verify_crc <- true, Option[u64] shuffle_buffer <- None) -> WebDatasetTarStream;
    $mtd: "iter_stream"($self_ref) -> $iter[$dict[String, $arr[uint8]]];
}

$cls: "TfRecordShardStream" {
    $mtd: "open"(&$arr[str] paths, Option[str] compression <- None, bool verify_crc32c <- true) -> TfRecordShardStream;
    $mtd: "iter_stream"($self_ref) -> $iter[$arr[uint8]];
}

$cls: "NumpyNpyMemmapDataset" {
    $mtd: "open"(str npy_path) -> Result[NumpyNpyMemmapDataset, AnyError];
    $mtd: "len"($self_ref) -> usize;
    $mtd: "get_item"($self_ref, usize index) -> TorchTensor[Any];
}

$cls: "ImageFolderDataset" {
    $mtd: "open"(str root_dir, Option[Fn[TorchTensor[float32]($arr[uint8])]] transform <- None) -> Result[ImageFolderDataset, AnyError];
    $mtd: "len"($self_ref) -> usize;
    $mtd: "get_item"($self_ref, usize index) -> $tuple[TorchTensor[float32], int64];
}

$cls: "AudioClipDataset" {
    $mtd: "open"(str manifest_path, u32 sample_rate <- 16000u, Option[usize] clip_samples <- None) -> Result[AudioClipDataset, AnyError];
    $mtd: "len"($self_ref) -> usize;
    $mtd: "get_item"($self_ref, usize index) -> $tuple[TorchTensor[float32], int64];
}

$cls: "TabularTensorDataset" {
    $mtd: "from_dataframe"(&DataFrame df, &$arr[String] feature_cols, Option[String] label_col <- None, TensorDType dtype <- TensorDType::Float32) -> Result[TabularTensorDataset, AnyError];
    $mtd: "len"($self_ref) -> usize;
    $mtd: "get_item"($self_ref, usize index) -> $tuple[TorchTensor[float32], Option[TorchTensor[Any]]];
}

# Composable TorchData-style DataPipes (paired cleanly with Vetra |> pipe operator)
$trait: IterDataPipe[T] { $fn:"iter_pipe"($self_ref) -> $iter[T]; }
$trait: MapDataPipe[T]  { $fn:"len"($self_ref) -> usize; $fn:"get_item"($self_ref, usize index) -> T; }

$cls: "FileLister"    { $mtd: "new"(str root_or_glob, bool recursive <- true) -> FileLister; }
$cls: "FileOpener"    { $mtd: "new"(IterDataPipe[str] paths, str mode <- "rb") -> FileOpener; }
$cls: "ShufflerPipe"[T] { $mtd: "new"(IterDataPipe[T] src, usize buffer_size <- 10000u, Option[u64] seed <- None) -> ShufflerPipe[T]; }
$cls: "ShardingFilter"[T] { $mtd: "new"(IterDataPipe[T] src, usize num_shards, usize rank) -> ShardingFilter[T]; }
$cls: "MapperPipe"[T, U] { $mtd: "new"(IterDataPipe[T] src, Fn[U(T)] fn_map) -> MapperPipe[T, U]; }
$cls: "BatcherPipe"[T]   { $mtd: "new"(IterDataPipe[T] src, usize batch_size, bool drop_last <- false) -> BatcherPipe[T]; }
$cls: "CollatorPipe"[T]  { $mtd: "new"(IterDataPipe[$arr[T]] src, Option[Fn[AnyValue(&$arr[T])]] collate_fn <- None) -> CollatorPipe[T]; }
$cls: "VmemPrefetcherPipe"[T] { $mtd: "new"(IterDataPipe[T] src, usize buffer_batches <- 4u, VmemTier tier <- VmemTier::Tier1Vram) -> VmemPrefetcherPipe[T]; }
```

---

# 7. LIFECYCLE STATE MACHINE (`$stmac`), RESUMABLE HOT CHECKPOINTS & TYPED ERRORS

- **Strict Invariant**: Every state below is strictly an individual `$struct: $state_dl_*`.

```vetra
$struct: $state_dl_idle            { $id: 0; $name: "DL_IDLE"; $cursor_idx: usize; }
$struct: $state_dl_prefetching     { $id: 1; $name: "DL_ASYNC_IO_URING_PREFETCH"; $queued_batches: usize; }
$struct: $state_dl_collating       { $id: 2; $name: "DL_COLLATING_AND_ORIGIN_DEDUP"; $dedup_saved_bytes: uint64; }
$struct: $state_dl_gpu_dma_staging { $id: 3; $name: "DL_VMEM_CROSS_FETCH_STAGING"; $tier_id: uint8; }
$struct: $state_dl_epoch_exhausted { $id: 4; $name: "DL_EPOCH_EXHAUSTED"; $epoch_num: u32; }
$struct: $state_dl_ckpt_saved      { $id: 5; $name: "DL_SINGLE_SLOT_CKPT_SAVED"; $sample_cursor: usize; }
$struct: $state_dl_fault_contained { $id: 6; $name: "DL_FAULT_OR_ECC_CONTAINED"; $err_code: uint32; }

$stmac: ($name <- "dataloader_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_dl_idle;

    $transition: ($from <- &$state_dl_idle, $to <- &$state_dl_prefetching, $guard <- (epoch_started == true)) {
        $current_state <- &$state_dl_prefetching;
    }
    $transition: ($from <- &$state_dl_prefetching, $to <- &$state_dl_collating, $guard <- (worker_batch_ready == true)) {
        $current_state <- &$state_dl_collating;
    }
    $transition: ($from <- &$state_dl_collating, $to <- &$state_dl_gpu_dma_staging, $guard <- (collate_ok == true)) {
        $current_state <- &$state_dl_gpu_dma_staging;
    }
    $transition: ($from <- &$state_dl_gpu_dma_staging, $to <- &$state_dl_prefetching, $guard <- (more_batches == true)) {
        $current_state <- &$state_dl_prefetching;
    }
    $transition: ($from <- &$state_dl_gpu_dma_staging, $to <- &$state_dl_epoch_exhausted, $guard <- (more_batches == false)) {
        $current_state <- &$state_dl_epoch_exhausted;
    }
    $transition: ($from <- &$state_dl_prefetching, $to <- &$state_dl_ckpt_saved, $guard <- (hot_ckpt_or_pwr_fail == true)) {
        $current_state <- &$state_dl_ckpt_saved;
    }
    $transition: ($from <- &$state_dl_ckpt_saved, $to <- &$state_dl_prefetching, $guard <- (resumed_from_cursor == true)) {
        $current_state <- &$state_dl_prefetching;
    }
    $transition: ($from <- &$state_dl_prefetching, $to <- &$state_dl_fault_contained, $guard <- (shard_crc_or_worker_fault == true)) {
        $current_state <- &$state_dl_fault_contained;
    }
}
```

## Typed DataLoader & TensorData Errors (`E8401..E8408`)

```vetra
$struct: DatasetIndexOutOfBoundsError   { u32 code <- 8401u; str error_id <- "E8401"; usize index; usize len; str message; }
$struct: CollateShapeMismatchError      { u32 code <- 8402u; str error_id <- "E8402"; usize batch_idx; str expected_shape; str actual_shape; str message; }
$struct: WorkerTimeoutOrCrashError      { u32 code <- 8403u; str error_id <- "E8403"; u32 worker_id; float64 timeout_sec; str message; }
$struct: SamplerWeightInvalidError      { u32 code <- 8404u; str error_id <- "E8404"; usize weight_idx; float64 weight_val; str message; }
$struct: DataPipeEmptyStreamError       { u32 code <- 8405u; str error_id <- "E8405"; str pipe_name; str message; }
$struct: CorruptShardRecordError        { u32 code <- 8406u; str error_id <- "E8406"; str shard_path; u64 record_offset; str message; }
$struct: TfRecordCrcMismatchError       { u32 code <- 8407u; str error_id <- "E8407"; str file_path; u32 expected_crc32c; u32 actual_crc32c; str message; }
$struct: DataLoaderCheckpointResumeError { u32 code <- 8408u; str error_id <- "E8408"; u64 task_namespace_id; u32 saved_epoch; str message; }
```

---

# 8. END-TO-END WORKED `.vtra` EXAMPLES

```vetra
# Example 1: Resumable PyTorch-Style DataLoader with DistributedSampler & $vmem Zero-Copy Staging
$fn:"train_epoch_loader"(Dataset[AnyValue] ds, u32 epoch, u32 rank, u32 world) -> void {
    $var: DistributedSampler dist_sampler <- DistributedSampler(ds.len(), num_replicas <- Some(world), rank <- Some(rank), shuffle <- true);
    dist_sampler.set_epoch(epoch);
    $var: EpochResumeSampler res_sampler <- EpochResumeSampler(dist_sampler);
    $var: DataLoader[AnyValue] loader <- DataLoader(
        ds,
        config <- DataLoaderConfig(
            batch_size <- 64u,
            num_workers <- 8u,
            pin_memory <- true,
            prefetch_factor <- 4u,
            persistent_workers <- true,
            vmem_tier_target <- VmemTier::Tier1Vram
        ),
        sampler <- Some(res_sampler)
    );
    for (batch in loader.iter_batches()) {
        # Runs directly on unified $vmem ($tier1_vram / CPU+GPU+MPU barrier-free cross-fetch)
        step_forward_backward(batch);
    }
}

# Example 2: TensorFlow tf.data AUTOTUNE Pipeline + Parquet / WebDataset Streaming
$fn:"build_tf_stream"(&$arr[str] tfrec_files) -> TfDataset[$arr[uint8]] {
    $ret TfDataset::tfrecord_dataset(tfrec_files, num_parallel_reads <- AUTOTUNE)
        .shuffle(buffer_size <- 10000u, seed <- Some(42u))
        .batch(batch_size <- 128u, drop_remainder <- true)
        .prefetch(buffer_size <- AUTOTUNE);
}
```

---

# 9. COMPLETE EXPORT DECLARATIONS (`$export`)

```vetra
$export: {
    $const:  { AUTOTUNE },
    $enum:   { DeterministicMode },
    $trait:  { Dataset, IterableDataset, SizedIterableDataset, TensorDataSource, ShardableDataset, StatefulDataComponent, Sampler, IterDataPipe, MapDataPipe },
    $struct: { WorkerInfo, DataLoaderConfig, ThreadingOptions, AutotuneOptions, OptimizationOptions, DatasetOptions, $state_dl_idle, $state_dl_prefetching, $state_dl_collating, $state_dl_gpu_dma_staging, $state_dl_epoch_exhausted, $state_dl_ckpt_saved, $state_dl_fault_contained, DatasetIndexOutOfBoundsError, CollateShapeMismatchError, WorkerTimeoutOrCrashError, SamplerWeightInvalidError, DataPipeEmptyStreamError, CorruptShardRecordError, TfRecordCrcMismatchError, DataLoaderCheckpointResumeError },
    $cls:    { TensorDataset, NamedTensorDataset, StackDataset, ConcatDataset, ChainDataset, Subset, SplitDataset, CachedRamDataset, MappedDataset, BufferedShuffleDataset, CycleDataset, SequentialSampler, RandomSampler, SubsetRandomSampler, WeightedRandomSampler, BatchSampler, DistributedSampler, DistributedDynamicBatchSampler, StratifiedBatchSampler, InfiniteSampler, EpochResumeSampler, DataLoader, TfDataset, MemoryMappedTensorStore, TokenizedMemmapDataset, ParquetTensorDataset, ArrowIpcTensorDataset, SafetensorsShardDataset, Hdf5TensorDataset, LmdbKvDataset, WebDatasetTarStream, TfRecordShardStream, NumpyNpyMemmapDataset, ImageFolderDataset, AudioClipDataset, TabularTensorDataset, FileLister, FileOpener, ShufflerPipe, ShardingFilter, MapperPipe, BatcherPipe, CollatorPipe, VmemPrefetcherPipe },
    $fn:     { random_split, concat_datasets, chain_datasets, subset_slice, get_worker_info, default_collate, default_convert, pad_sequence_collate, dict_collate, ragged_nested_collate, packed_llm_sequence_collate },
    $stmac:  { dataloader_lifecycle_fsm }
}
```


---

# 10. REFERENCE ADDENDUM: API CONTRACTS, PARITY MAP, EDGE CASES & TEST GUIDANCE

## 10.1 Cross-Language Parity Map

| Capability | C / C++ | Python | Rust | Java | Vetra `$std::data` |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Indexed dataset | user array / `std::vector` | `torch.utils.data.Dataset` | `burn::data::dataset::Dataset` | `java.util.List` | `Dataset[T]` trait (`len`, `get`) |
| Streaming dataset | `std::istream` iterator | `IterableDataset`, generators | `Iterator` | `java.util.stream.Stream` | `IterableDataset[T]`, `SizedIterableDataset[T]` |
| Worker pool | `std::thread` / TBB | `DataLoader(num_workers=...)` | `rayon`, `crossbeam` | `ExecutorService` | `DataLoader` workers on `$tc` `$p1`, `WorkerInfo` |
| Batch collation | manual | `default_collate` | manual | manual | `default_collate`, `pad_sequence_collate`, `ragged_nested_collate`, `packed_llm_sequence_collate` |
| Memory-mapped data | `mmap` | `numpy.memmap` | `memmap2` | `MappedByteBuffer` | `MemoryMappedTensorStore`, `NumpyNpyMemmapDataset` |
| tf.data options | n/a | `tf.data.Options` | n/a | n/a | `DatasetOptions`, `AutotuneOptions`, `ThreadingOptions` |

## 10.2 Contract Matrix

| Component | Complexity | Ownership | Thread-safety | Errors |
| :--- | :--- | :--- | :--- | :--- |
| `Dataset::get(i)` | `O(1)` for in-memory / mmap, `O(read)` for file-backed | Returns an owned sample; large buffers may be borrowed `$vmem` views if `zero_copy: true` | Must be safe for concurrent `get` from all workers (trait requirement) | `DatasetIndexOutOfBoundsError` |
| `RandomSampler` | `O(n)` per epoch (Fisher–Yates), `O(1)` per index | Owns permutation buffer | Single consumer (the loader's main thread) | — |
| `WeightedRandomSampler` | `O(log n)` per draw (alias table build `O(n)`) | Owns alias table | Single consumer | `SamplerWeightInvalidError` |
| `DistributedSampler` | `O(n / world_size)` | Owns index slice | One per rank | rank/world mismatch ⇒ construction error |
| `DataLoader::next()` | `O(batch · sample_cost / workers)` | Batch is owned by the caller; staging buffers are recycled | `next()` must be called from one thread | `WorkerTimeoutOrCrashError`, `CollateShapeMismatchError` |
| `EpochResumeSampler` | `O(1)` state | State is serialized in the hot checkpoint | Snapshot while quiescent | `DataLoaderCheckpointResumeError` |
| Shard readers (TFRecord/WebDataset/Parquet) | `O(record)` | Record buffers owned per reader | One reader per shard per worker | `CorruptShardRecordError`, `TfRecordCrcMismatchError` |

## 10.3 Edge Cases

1. **`drop_last = false` with a short final batch**: the final batch has `len < batch_size`; downstream code must not assume a fixed leading dimension (this is the most common source of shape errors under `torch.compile`-style tracing).
2. **`num_workers = 0`**: sampling, loading and collation run inline in the caller; `WorkerInfo` is `None` and `get_worker_info()` returns the absent value.
3. **Worker death**: a crashed worker is detected by heartbeat timeout and surfaces `WorkerTimeoutOrCrashError`; with `restart_workers: true` the loader re-issues only the lost batch indices so no sample is duplicated or skipped.
4. **Iterable datasets and sharding**: without `ShardableDataset` support every worker would yield the same stream; the loader refuses `num_workers > 1` on an unsharded `IterableDataset` instead of silently duplicating.
5. **Zero-length dataset**: `DataLoader` constructs but yields zero batches; `len(loader)` is `0`.
6. **Determinism**: with `DeterministicMode::Strict`, sample order, augmentation seeds (derived per `(epoch, index)`) and worker scheduling are reproducible regardless of worker count.
7. **Collation of ragged inputs**: `default_collate` fails with `CollateShapeMismatchError` and reports the first mismatching key and shapes; use `pad_sequence_collate` or `ragged_nested_collate` explicitly.
8. **Resume after `PWR_FAIL`**: sampler cursor, shuffle seed and the in-flight batch index are part of the hot checkpoint, so the first batch after restore equals the first unconsumed batch.
9. **Epoch boundary with `InfiniteSampler`**: epoch counter increments on wrap; reshuffle happens with `seed + epoch`.

## 10.4 Worked Example — Deterministic Weighted Loader With Resume

```vetra
$import: { $std::data; }

$fn: build_loader(&Dataset[Sample] ds, &$arr[f64] weights, u64 seed) -> Result[DataLoader[Batch], DataLoaderCheckpointResumeError] {
    $var: WeightedRandomSampler sampler <- WeightedRandomSampler::new(weights, num_samples: ds.len(), replacement: true, seed: seed);
    $var: DataLoaderConfig cfg <- DataLoaderConfig {
        batch_size: 64u, num_workers: 4u, prefetch_factor: 2u,
        drop_last: true, pin_to_vmem: true, deterministic: DeterministicMode::Strict
    };
    $ret Ok(DataLoader::new(ds, sampler, cfg));
}

$test: "loader_is_deterministic_across_worker_counts" {
    $var: loader_a <- build_loader(&ds, &w, 7u)?;
    $var: loader_b <- build_loader_with_workers(&ds, &w, 7u, 1u)?;
    $for: (a, b) $in loader_a.iter().zip(loader_b.iter()) {
        assert_eq(a.indices, b.indices);
    }
}
```

## 10.5 Test & Benchmark Guidance

- **Correctness**: every sampler gets a test that the multiset of yielded indices per epoch matches expectation (`permutation` for `RandomSampler`, disjoint cover for `DistributedSampler` across ranks).
- **Fault injection**: kill a worker mid-epoch, truncate a shard, flip a TFRecord CRC; assert the corresponding typed error (`E8401..E8408` family) and that resume yields no duplicates.
- **Benchmarks**: samples/s versus `num_workers`, `prefetch_factor` and storage backend; report p50/p99 batch latency and GPU idle fraction; compare mmap vs `io_uring` vs buffered reads.
- **Cross-links**: [`std-dl-data-amp-distributions-library.md`](std-dl-data-amp-distributions-library.md), [`std-model-format-and-serialization-library.md`](std-model-format-and-serialization-library.md) (`.vckpt` carries loader offsets).

> **Convention (`ERR-RANGE`)**: DataLoader/TensorData typed errors occupy `E8401`–`E8408` (reserved struct set in band `E8400`–`E8499`); `$ppl` ML/DL compile diagnostics `E6004`/`E6005`, ML runtime `$enum` band `E9600`–`E9699`; see [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.
