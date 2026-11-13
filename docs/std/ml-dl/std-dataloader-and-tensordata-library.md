# STANDARD DATALOADER & TENSORDATA PACKAGE ($std::data / $std::tensordata / $std::torch::data / $std::tf::data / pkg: std-data)

- **NOTE**: This specification defines the exhaustive **`std-data` (`$std::data`, aliased as `$std::tensordata`, `$std::torch::data`, and `$std::tf::data`) Standard Library Package**, registered natively inside Vetra's **`$default`** standard library prelude (`at $env:$path::$default <- "std.data" get .` or `"std.tensordata"`).
- **NOTE**: Pure tensor math primitives (`TorchTensor`, `TensorDevice`, `TensorDType`) are reused from [`$std::linalg`](../math/std-matrix-tensor-library.md), tabular `DataFrame` bridges from [`$std::dataframe`](../db/std-dataframe-library.md), columnar Parquet/Arrow/Feather/ORC readers from [`std-file-parquet-arrow-library.md`](../file/std-file-parquet-arrow-library.md), HDF5/Safetensors/TFRecord/Npy binary formats from [`std-file-sqlite-hdf5-binary-library.md`](../file/std-file-sqlite-hdf5-binary-library.md), and async worker pools from [`std-concurrency-library.md`](../core/std-concurrency-library.md) without duplication.
- **NOTE**: All DataLoader batches and TensorData stores operate strictly over **Vetra's unified logical `$vmem` array** (`memory-safety.md`)—using asynchronous `io_uring` `SQPOLL` + `$tc` `$p1` prefetching, `Origin ± Delta` physical deduplication across epochs/tasks, barrier-free `CPU + GPU + MPU` staging, hardware ECC scrubbing (`E8312`), `PWR_FAIL` flush (`E8313`), and exact-batch resumability via the task's single-slot backend-encrypted hot checkpoint (`$boot_hot_ckpt_zone`, `E8314`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax (`__xxx`) is strictly forbidden. In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

- **NOTE (error band)**: the legacy struct-style set `E8401..E8408` is kept verbatim (Section 7); every *new* typed error of this package is a member of the enum `DataLoaderError` (`@error_band("E8410..E8449")`, prefix `ERR_DATA_`), inside the registry band `E8400..E8499`.
- **NOTE (execution model)**: Hyper-Async. A `DataLoader` is a producer actor (workers are `$routine`s on `$tc` `$p1`, never OS processes, so there is no `multiprocessing_context`, no pickling, no fork-safety problem). Every call that can wait on storage, a network, a collective or a worker returns a `$handle[T]` (class `ASYNC`); the blocking-looking `for batch in loader.iter_batches()` form is sugar over `next_batch_async().$await`. `SYNC-GATE` appears only in the three places listed in Section 0.1.

## TABLE OF CONTENTS

0. Foundations: execution classes, error enum, determinism and resume contract
1. Package manifest, namespaces and architecture
2. Core dataset traits and containers (`torch.utils.data`, HF `datasets`)
3. Samplers and dynamic token/length-bucketed batching
4. `DataLoader[T]`, workers, collation and `$vmem` zero-copy prefetching
5. TensorFlow `tf.data` and `DatasetOptions` parity
6. TensorData storage backends, `DataPipe` / `torchdata.nodes` streaming and multi-modal datasets
7. Lifecycle state machine, resumable hot checkpoints and typed errors
8. End-to-end worked examples
9. Complete exports
10. Reference addendum: parity map, contract matrix, edge cases, worked examples, migration table, tests and benchmarks

---

# 0. FOUNDATIONS

## 0.1 Execution classes

| Operation | Class | Why | Notes |
| :--- | :--- | :--- | :--- |
| `Dataset::get_item` on in-memory / `$tier2_dram` / `$tier1_vram` data | `COMPUTE` (no wait; runs on the calling worker) | pointer arithmetic over `$vmem` | `O(1)` |
| `Dataset::get_item` on file/object/network backed data (`MemoryMappedTensorStore` cold page, `ParquetTensorDataset`, `HttpReader`, `LmdbKvDataset` miss) | `ASYNC` (`get_item_async -> $handle[T]`; the sync-looking form awaits it) | `io_uring` `SQPOLL` read, page-in from `$tier5_storage` | never blocks a worker thread; the worker `$yield`s |
| `Sampler::iter_indices` | `COMPUTE` | index math, permutation generation `O(n)` per epoch | |
| `DataLoader::next_batch_async` | `ASYNC` | batch assembled by workers, staged to `vmem_tier_target` | completes via `$intr_cycle` when the DMA/`io_uring` CQE lands |
| `DataLoader::iter_batches` | `ASYNC` (sugar) | one `next_batch_async` in flight per prefetch slot | |
| `DataLoader::state_dict` / `load_state_dict` | `COMPUTE` | pure metadata (cursor, seeds, epoch) | |
| `DataLoader::shutdown_workers` | `ASYNC` | joins workers, drains queues, releases staging slabs | `$handle[void]` |
| `collate` functions | `COMPUTE` | one fused kernel into a destination `$vmem` slab | GPU collate for `$tier1_vram` targets |
| `TfDataset` graph construction (`map`, `batch`, `shuffle`, ...) | `COMPUTE` (lazy; builds a node) | nothing runs until iteration | |
| `TfDataset::reduce`, `get_single_element`, `save`, `snapshot` writer | `ASYNC` | drive the whole pipeline / write files | |
| Hot-checkpoint commit of the sampler cursor | `SYNC-GATE` (strict durability fence) | `$boot_hot_ckpt_zone` single-slot commit must be durable before `PWR_FAIL` flush completes | one atomic slot write |
| `$intr` completion top half for `io_uring` CQE / DMA done | `SYNC-GATE` (top-half ISR ack only) | bottom half runs as a routine | |
| ECC `CE`/`DUE` trap while a batch slab is read | `SYNC-GATE` (capability/ECC trap) | `E8312` handling | |

## 0.2 Error enum (`DataLoaderError`, `E8410..E8449`)

```vetra
@error_band("E8410..E8449")
$enum: DataLoaderError : uint16 {
    ERR_DATA_INVALID_CONFIG = 8410,         # batch_size == 0, prefetch_factor == 0 with workers > 0, shuffle with a user sampler, drop_last conflicts
    ERR_DATA_SAMPLER_CONFLICT = 8411,       # sampler and batch_sampler both set; batch_size set together with batch_sampler
    ERR_DATA_UNSHARDED_ITERABLE = 8412,     # num_workers > 1 on an IterableDataset that does not implement ShardableDataset
    ERR_DATA_SPLIT_LENGTHS = 8413,          # random_split lengths do not sum to len(dataset) (or fractions to 1.0)
    ERR_DATA_SCHEMA_MISMATCH = 8414,        # StackDataset/ConcatDataset members disagree in length/schema/dtype
    ERR_DATA_COLLATE_UNSUPPORTED_TYPE = 8415, # default_collate met a type without a registered collate_fn_map entry
    ERR_DATA_PIN_FAILED = 8416,             # pin_memory / non-blocking H2D registration failed (tier unavailable)
    ERR_DATA_TIER_UNAVAILABLE = 8417,       # vmem_tier_target not present on this host (e.g. $tier1_vram without GPU)
    ERR_DATA_STATE_INCOMPATIBLE = 8418,     # load_state_dict from a different dataset length/sampler kind/world size
    ERR_DATA_NOT_SEEKABLE = 8419,           # skip_batches / advance_to on a non-seekable stream without replay enabled
    ERR_DATA_WORKER_INIT_FAILED = 8420,     # worker_init_fn returned an error
    ERR_DATA_STREAM_EXHAUSTED = 8421,       # next_batch after epoch end without a new epoch
    ERR_DATA_SHARD_MISSING = 8422,          # shard path/URL not found, or manifest lists unreadable shard
    ERR_DATA_DECODE_FAILED = 8423,          # image/audio/record decode error (strict mode; lenient mode skips and counts)
    ERR_DATA_ROW_GROUP_MISMATCH = 8424,     # parquet row-group schema differs across files
    ERR_DATA_OPTIONS_INVALID = 8425,        # DatasetOptions combination rejected (e.g. deterministic + autotune.cpu_budget)
    ERR_DATA_CARDINALITY_ASSERT = 8426,     # assert_cardinality violated
    ERR_DATA_SERVICE_UNREACHABLE = 8427,    # tf.data service dispatcher/worker address unreachable
    ERR_DATA_DEADLINE = 8428,               # timeout_sec expired waiting for a batch (non-fatal; retryable)
    ERR_DATA_CANCELLED = 8429,              # $handle dropped / loader shut down while a batch was in flight
    ERR_DATA_BUDGET_EXCEEDED = 8430,        # prefetch + cache would exceed the tier budget granted by $tc
    ERR_DATA_IGNORED_ERRORS_LIMIT = 8431,   # ignore_errors dropped more than max_ignored elements
    ERR_DATA_CACHE_CORRUPT = 8432           # on-disk cache / snapshot fingerprint mismatch
}
```

The eight legacy struct errors of Section 7 stay the *wire/ABI* errors raised across worker boundaries (they carry structured payloads); `DataLoaderError` is the configuration/lifecycle enum returned in `Result` by constructors and control methods. `E8401` and friends never change meaning.

## 0.3 Determinism and resume contract

1. Per-epoch order is a pure function of `(seed, epoch, world_size, rank)` (counter-based generator `philox(seed, epoch, index)`); worker count and scheduling never change sample *order*; with `DeterministicMode::Deterministic` (and `in_order <- true`) they also never change batch *contents*.
2. Per-sample augmentation RNG is `philox(seed, epoch, global_index)`; `worker_init_fn` receives the same derivation as `WorkerInfo::seed`.
3. Exact-batch resume: the hot checkpoint stores `(epoch, sample_offset, sampler_kind, seed, world_size, prefetched_but_unconsumed)`; after restore the first batch equals the first unconsumed batch.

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
    $fn:"get_item_checked"($self_ref, usize index) -> Result[T, DatasetIndexOutOfBoundsError];   # E8401 instead of a $panic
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

## 2.1 Batched fetch, worker splitting, HuggingFace-style column datasets, interleaving

```vetra
# Optional fast path (PyTorch __getitems__): fetch a whole index list in one call (one io_uring submission, one collate)
$trait: BatchedDataset[T] {
    $fn:"get_items"($self_ref, &$arr[usize] indices) -> $handle[$arr[T]];      # ASYNC
}

# IterableDataset helpers: split a stream across DataLoader workers and distributed ranks
$fn:"split_by_worker"[T](IterableDataset[T] ds) -> IterableDataset[T];          # reads get_worker_info(): yields items where (i % num_workers) == worker.id
$fn:"split_by_rank"[T](IterableDataset[T] ds, u32 rank, u32 world) -> IterableDataset[T];

$trait: StatefulIterableDataset[T] {                                           # torchdata StatefulDataLoader contract
    $fn:"state_dict"($self_ref) -> $dict[String, AnyValue];
    $fn:"load_state_dict"($mut self, &$dict[String, AnyValue] state) -> Result[void, DataLoaderError];
}

# Column-oriented Arrow-backed dataset (huggingface `datasets.Dataset`), memory-mapped, zero-copy slices
$cls: "ColumnarDataset" {
    $mtd: "from_arrow_file"(str path, bool memory_map <- true) -> Result[ColumnarDataset, DataLoaderError];
    $mtd: "from_dict"(&$dict[String, TorchTensor[Any]] columns) -> ColumnarDataset;
    $mtd: "len"($self_ref) -> usize;
    $mtd: "get_item"($self_ref, usize index) -> $dict[String, TorchTensor[Any]];
    $mtd: "column_names"($self_ref) -> $arr[String];
    $mtd: "select"($self_ref, &$arr[usize] indices) -> ColumnarDataset;                           # view, no copy
    $mtd: "select_columns"($self_ref, &$arr[String] names) -> ColumnarDataset;
    $mtd: "rename_column"($self_ref, str old_name, str new_name) -> ColumnarDataset;
    $mtd: "map"($self_ref, Fn[$dict[String, TorchTensor[Any]]($dict[String, TorchTensor[Any]])] f, bool batched <- false, usize batch_size <- 1000u, Option[str] cache_file <- None) -> $handle[ColumnarDataset]; # ASYNC; fingerprinted cache
    $mtd: "filter"($self_ref, Fn[bool($dict[String, TorchTensor[Any]])] pred) -> $handle[ColumnarDataset];
    $mtd: "shuffle"($self_ref, Option[u64] seed <- None) -> ColumnarDataset;                      # index permutation view
    $mtd: "train_test_split"($self_ref, float64 test_size <- 0.25, Option[u64] seed <- None, bool shuffle <- true) -> Result[$tuple[ColumnarDataset, ColumnarDataset], DataLoaderError];
    $mtd: "shard"($self_ref, usize num_shards, usize index, bool contiguous <- false) -> ColumnarDataset;
    $mtd: "with_transform"($self_ref, Fn[$dict[String, TorchTensor[Any]]($dict[String, TorchTensor[Any]])] f) -> ColumnarDataset; # on-the-fly, uncached
    $mtd: "to_iterable"($self_ref, usize num_shards <- 1u) -> IterableDataset[$dict[String, TorchTensor[Any]]];
    $mtd: "save_to_disk"($self_ref, str path) -> $handle[Result[void, DataLoaderError]];
}

# interleave_datasets / concatenate_datasets (HF), sample_from_datasets analogue for torch-style iterables
$cls: "InterleaveDataset"[T] {
    $mtd: "new"(&$arr[IterableDataset[T]] datasets, Option[&$arr[float64]] probabilities <- None, Option[u64] seed <- None, str stopping_strategy <- "first_exhausted") -> Result[InterleaveDataset[T], DataLoaderError];
    $mtd: "iter_stream"($self_ref) -> $iter[T];          # stopping_strategy: "first_exhausted" | "all_exhausted"
}
$fn:"interleave_datasets"[T](&$arr[IterableDataset[T]] datasets, Option[&$arr[float64]] probabilities <- None, Option[u64] seed <- None, str stopping_strategy <- "first_exhausted") -> Result[InterleaveDataset[T], DataLoaderError];
$fn:"concatenate_datasets"[T](&$arr[Dataset[T]] datasets, u8 axis <- 0u) -> Result[ConcatDataset[T], DataLoaderError];   # axis 1 = column-wise stack (needs equal len)
```

Contract notes: `ConcatDataset::get_item(i)` finds the member by binary search over `cumulative_sizes` (`O(log m)`); `Subset` composes (a `Subset` of a `Subset` flattens to a single index array); `random_split` accepts absolute lengths or fractions (fractions are converted with largest-remainder rounding so the lengths always sum to `len`; mismatch is `ERR_DATA_SPLIT_LENGTHS`); `StackDataset` members must have equal `len` (`ERR_DATA_SCHEMA_MISMATCH`). All dataset objects are `Send + Sync` (read-only after construction), so one dataset is shared by all workers by reference into `$vmem`, never copied.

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

## 3.1 Additional samplers

```vetra
# tf.data.bucket_by_sequence_length: batches of similar-length samples, one bucket per length range
$cls: "BucketBySequenceLengthSampler" {
    $mtd: "new"(&$arr[usize] sample_lengths, &$arr[usize] bucket_boundaries, &$arr[usize] bucket_batch_sizes, bool drop_remainder <- false, bool pad_to_bucket_boundary <- false, Option[u64] seed <- None) -> Result[BucketBySequenceLengthSampler, DataLoaderError];
    $mtd: "iter_indices"($self_ref) -> $iter[$arr[usize]];
    $mtd: "len"($self_ref) -> usize;
}
# torchvision/detectron2 style grouping (e.g. by image aspect ratio) so each batch comes from one group
$cls: "GroupedBatchSampler" {
    $mtd: "new"(Sampler[usize] sampler, &$arr[u32] group_ids, usize batch_size) -> GroupedBatchSampler;
    $mtd: "iter_indices"($self_ref) -> $iter[$arr[usize]];
    $mtd: "len"($self_ref) -> usize;
}
# Repeat-factor sampling for long-tail data (LVIS): repeat image i ceil(r_i) times with stochastic rounding, r_i = max over its classes of max(1, sqrt(t / f_c))
$cls: "RepeatFactorSampler" {
    $mtd: "new"(&$arr[float64] repeat_factors, bool shuffle <- true, u64 seed <- 0u) -> RepeatFactorSampler;
    $mtd: "iter_indices"($self_ref) -> $iter[usize];
    $mtd: "len"($self_ref) -> usize;
}
# Contiguous chunk sampler: rank r reads one contiguous slice (best for mmap/sequential storage locality)
$cls: "ChunkSampler" {
    $mtd: "new"(usize dataset_len, u32 rank, u32 world, usize chunk_size <- 0u, bool shuffle_chunks <- true, u64 seed <- 0u) -> ChunkSampler;
    $mtd: "iter_indices"($self_ref) -> $iter[usize];
    $mtd: "len"($self_ref) -> usize;
}
```

`DistributedSampler` semantics (PyTorch parity): `num_replicas`/`rank` default from the process group (`$std::dl::distributed`); with `drop_last <- false` indices are padded by wrapping to `ceil(n / world) * world` so every rank yields the same count (required so collectives never deadlock); with `drop_last <- true` the tail `n mod world` samples are dropped. `set_epoch` must be called before each epoch for a fresh shuffle (the loader calls it automatically when it owns the sampler). `DistributedDynamicBatchSampler` guarantees the *same number of batches on every rank* by trimming to the minimum across ranks (one `all_reduce(min)` at epoch start, ASYNC).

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

## 4.1 Collation registry, pinning, worker errors, resumable loader controls

```vetra
$struct: TensorBatch {                      # what iter_batches yields for tensor datasets
    $field: $dict[String, TorchTensor[Any]] tensors;
    $field: Option[TorchTensor[bool]]       padding_mask;
    $field: $arr[usize]                     sample_indices;     # source indices (determinism audits, hard-example mining)
    $field: VmemTier                        resident_tier;
}

# torch.utils.data._utils.collate: type-dispatched collation with an extensible map
$cls: "CollateRegistry" {
    $mtd: "default_map"() -> CollateRegistry;                                         # tensor, f64/i64/bool scalar, str, bytes, $dict, $arr, $tuple, struct
    $mtd: "register"($mut self, str type_name, Fn[AnyValue(&$arr[AnyValue])] collate) -> void;
    $mtd: "collate"($self_ref, &$arr[AnyValue] batch) -> Result[AnyValue, DataLoaderError];   # ERR_DATA_COLLATE_UNSUPPORTED_TYPE on unknown type
}
$fn:"collate"[T](&$arr[T] batch, Option[&CollateRegistry] collate_fn_map <- None) -> Result[AnyValue, DataLoaderError];

$fn:"pin_memory"(TorchTensor[Any] t, Option[str] device <- None) -> Result[TorchTensor[Any], DataLoaderError];
```

`DataLoader` additions (all methods of the existing class gain these siblings):

```vetra
$cls: "DataLoaderControl"[T] {              # methods mixed into DataLoader[T]
    $mtd: "next_batch_async"($mut self) -> $handle[Result[Option[T], DataLoaderError]];   # None at epoch end
    $mtd: "set_epoch"($mut self, u32 epoch) -> void;
    $mtd: "skip_batches"($mut self, usize n) -> Result[void, DataLoaderError];             # fast-forward by index, no sample is loaded
    $mtd: "snapshot_every_n_steps"($mut self, usize n) -> void;                            # StatefulDataLoader: periodic in-memory state snapshots
    $mtd: "dataset"($self_ref) -> Dataset[T];
    $mtd: "sampler"($self_ref) -> Sampler[usize];
    $mtd: "batch_sampler"($self_ref) -> Option[BatchSampler];
    $mtd: "pending_batches"($self_ref) -> usize;
    $mtd: "builder"() -> DataLoaderBuilder[T];
}
$cls: "DataLoaderBuilder"[T] {              # replaces the 7-argument constructor in long call sites
    $mtd: "dataset"($mut self, Dataset[T] ds) -> &Self;
    $mtd: "config"($mut self, DataLoaderConfig cfg) -> &Self;
    $mtd: "sampler"($mut self, Sampler[usize] s) -> &Self;
    $mtd: "batch_sampler"($mut self, BatchSampler s) -> &Self;
    $mtd: "collate_fn"($mut self, Fn[AnyValue(&$arr[T])] f) -> &Self;
    $mtd: "worker_init_fn"($mut self, Fn[void(u32)] f) -> &Self;
    $mtd: "generator_seed"($mut self, u64 seed) -> &Self;
    $mtd: "build"($self_ref) -> Result[DataLoader[T], DataLoaderError];
}
```

Validation performed by `new`/`build` (`ERR_DATA_INVALID_CONFIG`/`ERR_DATA_SAMPLER_CONFLICT`): `batch_size > 0` unless `batch_sampler` is given; `shuffle` is incompatible with a user `sampler`; `sampler` and `batch_sampler` are mutually exclusive, and `batch_size`, `shuffle`, `drop_last` must be at defaults when `batch_sampler` is given; `prefetch_factor`/`persistent_workers` require `num_workers > 0`; `timeout_sec >= 0`; `vmem_tier_target` must exist on the host (`ERR_DATA_TIER_UNAVAILABLE`).

`DataLoaderConfig` fields and their `torch.utils.data.DataLoader` counterparts: `batch_size`, `shuffle`, `num_workers`, `pin_memory`, `drop_last`, `timeout_sec` (`timeout`), `prefetch_factor`, `persistent_workers`, `in_order`; `multiprocessing_context` is not provided (workers are routines); `pin_memory_device` maps to `pin_memory_device`; `generator` is `generator_seed`; `worker_init_fn`/`collate_fn`/`sampler`/`batch_sampler` are constructor arguments. Worker prefetch depth = `num_workers * prefetch_factor` batches; each in-flight batch holds one staging slab granted by the `$tc`, so memory use is bounded by that product times the batch bytes (`ERR_DATA_BUDGET_EXCEEDED` if the grant is refused).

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

## 5.1 Remaining `tf.data` surface

```vetra
$const: i64 INFINITE_CARDINALITY <- -1;
$const: i64 UNKNOWN_CARDINALITY  <- -2;

$struct: DistributeOptions { $field: str auto_shard_policy <- "AUTO"; $field: Option[i64] num_devices <- None; }  # "OFF" | "AUTO" | "FILE" | "DATA" | "HINT"

# Extra DatasetOptions members (tf.data.Options)
$struct: DatasetOptionsExtra {
    $field: Option[bool]       slack;                     # extra prefetch slack to hide step-time jitter
    $field: Option[bool]       warm_start;                # start background threads at iterator creation
    $field: Option[bool]       symbolic_checkpoint;       # iterator checkpoints store a small symbolic state, not buffers
    $field: DistributeOptions  experimental_distribute;
    $field: str                experimental_external_state_policy <- "WARN";   # "WARN" | "IGNORE" | "FAIL"
    $field: bool               filter_fusion <- true;
    $field: bool               map_fusion <- true;
    $field: bool               shuffle_and_repeat_fusion <- true;
    $field: bool               inject_prefetch <- true;
}

$cls: "TfOptional"[T] { $mtd: "has_value"($self_ref) -> bool; $mtd: "get_value"($self_ref) -> T; $mtd: "empty"() -> TfOptional[T]; $mtd: "from_value"(T v) -> TfOptional[T]; }

$cls: "TfIterator"[T] {                                 # tf.data.Iterator
    $mtd: "get_next"($mut self) -> $handle[Result[T, DataLoaderError]];                  # ASYNC; ERR_DATA_STREAM_EXHAUSTED at end
    $mtd: "get_next_as_optional"($mut self) -> $handle[TfOptional[T]];
    $mtd: "element_spec"($self_ref) -> $dict[String, TensorSpec];
    $mtd: "save_checkpoint"($self_ref, str path) -> $handle[Result[void, DataLoaderError]];
    $mtd: "restore_checkpoint"($mut self, str path) -> $handle[Result[void, DataLoaderError]];
}

# Additional Dataset methods / constructors (extension block of TfDataset[T])
$cls: "TfDatasetExt"[T] {
    $static $method: "from_sparse_tensor_slices"(SparseTensor st) -> TfDataset[SparseTensor];
    $static $method: "counter"(i64 start <- 0, i64 step <- 1) -> TfDataset[i64];
    $static $method: "random"(Option[u64] seed <- None, Option[bool] rerandomize_each_iteration <- None) -> TfDataset[i64];
    $static $method: "sql_dataset"(str driver_name, str data_source_name, str query, &$arr[TensorDType] output_types) -> TfDataset[$arr[AnyValue]];
    $static $method: "make_csv_dataset"(&$arr[str] file_pattern, usize batch_size, Option[&$arr[str]] column_names <- None, Option[str] label_name <- None, usize num_epochs <- 0u, bool shuffle <- true, usize shuffle_buffer_size <- 10000u, i64 num_parallel_reads <- -1, bool ignore_errors <- false) -> TfDataset[$dict[String, TorchTensor[Any]]];
    $mtd: "cardinality"($self_ref) -> i64;
    $mtd: "element_spec"($self_ref) -> $dict[String, TensorSpec];
    $mtd: "options"($self_ref) -> DatasetOptions;
    $mtd: "get_single_element"($self_ref) -> $handle[Result[T, DataLoaderError]];
    $mtd: "ignore_errors"($self_ref, bool log_warning <- false, Option[usize] max_ignored <- None) -> TfDataset[T];
    $mtd: "unique"($self_ref) -> TfDataset[T];
    $mtd: "take_while"($self_ref, Fn[bool(T)] predicate) -> TfDataset[T];
    $mtd: "rebatch"($self_ref, usize batch_size, bool drop_remainder <- false) -> TfDataset[T];
    $mtd: "bucket_by_sequence_length"($self_ref, Fn[usize(T)] element_length_func, &$arr[usize] bucket_boundaries, &$arr[usize] bucket_batch_sizes, bool pad_to_bucket_boundary <- false, bool drop_remainder <- false) -> TfDataset[T];
    $mtd: "shuffle_and_repeat"($self_ref, usize buffer_size, Option[i64] count <- None, Option[u64] seed <- None) -> TfDataset[T];
    $mtd: "group_by_reducer"[S]($self_ref, Fn[i64(T)] key_func, Fn[S(S, T)] reducer, S initial) -> TfDataset[$tuple[i64, S]];
    $mtd: "parallel_interleave"[O]($self_ref, Fn[TfDataset[O](T)] map_func, usize cycle_length, bool sloppy <- false, usize buffer_output_elements <- 1u, usize prefetch_input_elements <- 1u) -> TfDataset[O];
    $mtd: "prefetch_to_device"($self_ref, str device, Option[usize] buffer_size <- None) -> TfDataset[T];   # lands batches in $tier1_vram
    $mtd: "copy_to_device"($self_ref, str target_device) -> TfDataset[T];
    $mtd: "assert_cardinality"($self_ref, i64 expected) -> TfDataset[T];                                     # ERR_DATA_CARDINALITY_ASSERT at violation
    $mtd: "distribute_service"($self_ref, str processing_mode, str service_address, Option[str] job_name <- None, Option[usize] max_outstanding_requests <- None) -> TfDataset[T];
    $mtd: "iter"($self_ref) -> TfIterator[T];
}

# tf.data service (dispatcher + workers): distributed preprocessing
$cls: "DataServiceDispatcher" {
    $mtd: "start"(str bind_addr, str work_dir <- "", bool fault_tolerant_mode <- false) -> $handle[Result[DataServiceDispatcher, DataLoaderError]];
    $mtd: "target"($self_ref) -> str;
    $mtd: "stop"($mut self) -> $handle[void];
}
$cls: "DataServiceWorker" {
    $mtd: "start"(str dispatcher_address, str bind_addr, u32 heartbeat_ms <- 1000u) -> $handle[Result[DataServiceWorker, DataLoaderError]];
    $mtd: "stop"($mut self) -> $handle[void];
}
$cls: "TfRecordWriter" {
    $mtd: "open"(str path, Option[str] compression <- None) -> Result[TfRecordWriter, DataLoaderError];
    $mtd: "write"($mut self, &$arr[uint8] record) -> $handle[Result[void, DataLoaderError]];   # appends length, masked CRC32C(length), data, masked CRC32C(data)
    $mtd: "close"($mut self) -> $handle[Result[void, DataLoaderError]];
}
$fn:"parse_example"(&$arr[uint8] serialized, &$dict[String, FeatureSpec] features) -> Result[$dict[String, TorchTensor[Any]], DataLoaderError];
```

Semantics worth stating precisely: `map(num_parallel_calls <- AUTOTUNE)` lets the autotuner choose the parallelism from measured per-element latency within `autotune.cpu_budget`/`ram_budget_bytes`; `deterministic <- Some(false)` allows out-of-order completion (higher throughput) and `DeterministicMode::NonDeterministic` allows it globally; `shuffle(reshuffle_each_iteration <- true)` derives a new permutation per epoch from `(seed, epoch)`; `cache(filename)` writes a fingerprinted cache and refuses a stale one (`ERR_DATA_CACHE_CORRUPT`); `snapshot` is `save` with auto-load when the fingerprint matches; `repeat(None)` makes `cardinality()` return `INFINITE_CARDINALITY`; `filter`/`flat_map`/`interleave` make it `UNKNOWN_CARDINALITY`. `window(size, shift, stride, drop_remainder)` yields a nested `TfDataset` per window; `padded_batch` pads each component to the max in batch (or to `padded_shapes`).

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

## 6.1 More storage adapters, DataPipes and `torchdata.nodes`

```vetra
$cls: "JsonlStream"      { $mtd: "open"(&$arr[str] paths, Option[str] compression <- None, bool skip_malformed <- false) -> Result[JsonlStream, DataLoaderError]; $mtd: "iter_stream"($self_ref) -> $iter[$dict[String, AnyValue]]; }
$cls: "CsvStream"        { $mtd: "open"(&$arr[str] paths, str delimiter <- ",", bool header <- true, Option[&$arr[TensorDType]] dtypes <- None) -> Result[CsvStream, DataLoaderError]; $mtd: "iter_stream"($self_ref) -> $iter[$dict[String, AnyValue]]; }
$cls: "SqlTableDataset"  { $mtd: "open"(str connection, str query, usize fetch_size <- 4096u) -> Result[SqlTableDataset, DataLoaderError]; $mtd: "len"($self_ref) -> usize; $mtd: "get_item"($self_ref, usize index) -> $dict[String, AnyValue]; }
$cls: "ZipArchiveDataset"{ $mtd: "open"(str path) -> Result[ZipArchiveDataset, DataLoaderError]; $mtd: "len"($self_ref) -> usize; $mtd: "get_item"($self_ref, usize index) -> $arr[uint8]; }
# Vetra-native shard format (.vtd), see std-model-format-and-serialization-library.md: fixed-offset index, per-record CRC, optional AEAD
$cls: "VtdShardDataset"  { $mtd: "open"(&$arr[str] shard_paths, bool verify_crc <- true) -> Result[VtdShardDataset, DataLoaderError]; $mtd: "len"($self_ref) -> usize; $mtd: "get_item"($self_ref, usize index) -> $dict[String, TorchTensor[Any]]; }
# MosaicML Streaming (MDS): remote shards downloaded on demand into a local $tier5_storage cache with deterministic mixing
$cls: "MdsStreamingDataset" {
    $mtd: "open"(&$arr[str] remote_urls, str local_cache_dir, usize shuffle_block_size <- 262144u, Option[u64] seed <- None, usize predownload <- 64u) -> Result[MdsStreamingDataset, DataLoaderError];
    $mtd: "iter_stream"($self_ref) -> $iter[$dict[String, AnyValue]];
    $mtd: "state_dict"($self_ref) -> $dict[String, AnyValue];
    $mtd: "load_state_dict"($mut self, &$dict[String, AnyValue] state) -> Result[void, DataLoaderError];
}
# GPU decode (NVIDIA DALI-style): JPEG/video decode and resize on the accelerator, output lands in $tier1_vram
$cls: "GpuDecodePipe" { $mtd: "new"(IterDataPipe[$arr[uint8]] encoded, str codec <- "jpeg", $arr[usize] out_hw <- [224u, 224u], bool mixed_decode <- true) -> GpuDecodePipe; }

# Additional DataPipes (torchdata.datapipes.iter / map)
$cls: "ZipperPipe"[T]       { $mtd: "new"(&$arr[IterDataPipe[T]] pipes) -> ZipperPipe[T]; }
$cls: "ConcaterPipe"[T]     { $mtd: "new"(&$arr[IterDataPipe[T]] pipes) -> ConcaterPipe[T]; }
$cls: "MultiplexerPipe"[T]  { $mtd: "new"(&$arr[IterDataPipe[T]] pipes) -> MultiplexerPipe[T]; }
$cls: "SampleMultiplexerPipe"[T] { $mtd: "new"(&$dict[usize, float64] weighted_pipes_by_index, &$arr[IterDataPipe[T]] pipes, Option[u64] seed <- None) -> SampleMultiplexerPipe[T]; }
$cls: "DemultiplexerPipe"[T]{ $mtd: "new"(IterDataPipe[T] src, usize num_instances, Fn[usize(T)] classifier_fn, usize buffer_size <- 1000u) -> $arr[IterDataPipe[T]]; }
$cls: "ForkerPipe"[T]       { $mtd: "new"(IterDataPipe[T] src, usize num_instances, usize buffer_size <- 1000u) -> $arr[IterDataPipe[T]]; }
$cls: "FilterPipe"[T]       { $mtd: "new"(IterDataPipe[T] src, Fn[bool(T)] predicate) -> FilterPipe[T]; }
$cls: "HeaderPipe"[T]       { $mtd: "new"(IterDataPipe[T] src, usize limit) -> HeaderPipe[T]; }
$cls: "GrouperPipe"[T]      { $mtd: "new"(IterDataPipe[T] src, Fn[AnyValue(T)] group_key_fn, usize buffer_size <- 10000u, usize group_size <- 0u, bool drop_remaining <- false) -> GrouperPipe[T]; }
$cls: "UnBatcherPipe"[T]    { $mtd: "new"(IterDataPipe[$arr[T]] src, i32 unbatch_level <- 1) -> UnBatcherPipe[T]; }
$cls: "InMemoryCachePipe"[T]{ $mtd: "new"(IterDataPipe[T] src, Option[usize] size <- None) -> InMemoryCachePipe[T]; }
$cls: "OnDiskCachePipe"[T]  { $mtd: "new"(IterDataPipe[T] src, str filepath_fn_template, str mode <- "wb") -> OnDiskCachePipe[T]; }
$cls: "DecompressorPipe"    { $mtd: "new"(IterDataPipe[$arr[uint8]] src, Option[str] file_type <- None) -> DecompressorPipe; }      # gzip, bz2, xz, zstd, zip, tar via std-compress
$cls: "HttpReaderPipe"      { $mtd: "new"(IterDataPipe[str] urls, float64 timeout_sec <- 30.0, u32 max_retries <- 3u) -> HttpReaderPipe; }  # ASYNC element fetch; retries with jittered backoff
$cls: "MapToIterPipe"[T]    { $mtd: "new"(MapDataPipe[T] src, Option[Sampler[usize]] indices <- None) -> MapToIterPipe[T]; }
$cls: "IterToMapPipe"[T]    { $mtd: "new"(IterDataPipe[$tuple[AnyValue, T]] src, Option[usize] derive_len <- None) -> IterToMapPipe[T]; }

# torchdata.nodes (composable, individually-stateful node graph): each node is a stateful iterator with state_dict()
$trait: DataNode[T] {
    $fn:"next_async"($mut self) -> $handle[Result[Option[T], DataLoaderError]];
    $fn:"reset"($mut self, Option[$dict[String, AnyValue]] initial_state <- None) -> void;
    $fn:"get_state"($self_ref) -> $dict[String, AnyValue];
}
$cls: "SamplerNode"[T]      { $mtd: "new"(Sampler[usize] sampler) -> SamplerNode[usize]; }
$cls: "MapStyleNode"[T]     { $mtd: "new"(Dataset[T] ds, DataNode[usize] indices) -> MapStyleNode[T]; }
$cls: "ParallelMapperNode"[T, U] { $mtd: "new"(DataNode[T] src, Fn[U(T)] map_fn, usize num_workers, str method <- "thread", bool in_order <- true, usize prebatch <- 0u) -> ParallelMapperNode[T, U]; }
$cls: "BatcherNode"[T]      { $mtd: "new"(DataNode[T] src, usize batch_size, bool drop_last <- true) -> BatcherNode[T]; }
$cls: "PrefetcherNode"[T]   { $mtd: "new"(DataNode[T] src, usize prefetch_factor) -> PrefetcherNode[T]; }
$cls: "PinMemoryNode"[T]    { $mtd: "new"(DataNode[T] src, Option[str] device <- None) -> PinMemoryNode[T]; }
$cls: "CyclerNode"[T]       { $mtd: "new"(DataNode[T] src, Option[u64] max_epochs <- None) -> CyclerNode[T]; }
$cls: "WeightedSamplerNode"[T] { $mtd: "new"(&$dict[String, DataNode[T]] sources, &$dict[String, float64] weights, Option[u64] seed <- None, str stop_criterion <- "CYCLE_UNTIL_ALL_DATASETS_EXHAUSTED") -> WeightedSamplerNode[T]; }
$cls: "NodeLoader"[T]       { $mtd: "new"(DataNode[T] root, bool restart_on_stop_iteration <- true) -> NodeLoader[T]; $mtd: "iter_batches"($self_ref) -> $iter[T]; $mtd: "state_dict"($self_ref) -> $dict[String, AnyValue]; $mtd: "load_state_dict"($mut self, &$dict[String, AnyValue] s) -> Result[void, DataLoaderError]; }
```

Backend behaviour: `TfRecordShardStream`/`TfRecordWriter` use the TFRecord frame `u64 length | u32 masked_crc32c(length) | data | u32 masked_crc32c(data)` with `masked_crc = ((crc >> 15) | (crc << 17)) + 0xa282ead8`; a mismatch is `E8407` (strict) or a counted skip (lenient, `ERR_DATA_DECODE_FAILED` only in strict mode). `WebDatasetTarStream` groups tar members by basename prefix (`0001.jpg`, `0001.cls` -> one sample keyed `__key__`). `ParquetTensorDataset` reads one row group per prefetch slot and converts columns to tensors in place (`zero_copy_vmem` when the Arrow buffer is 64-byte aligned); schema drift between files is `ERR_DATA_ROW_GROUP_MISMATCH`. `LmdbKvDataset` and `MemoryMappedTensorStore` return borrowed `$vmem` views (valid until the next `get_item` on the same worker unless `.to_owned()` is called). Every storage-backed `get_item` is `ASYNC` per Section 0.1.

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

## Typed DataLoader & TensorData Errors (legacy struct set `E8401..E8408`; enum `DataLoaderError` in Section 0.2)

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

Mapping of the legacy structs to the enum for `Result`-returning APIs: `E8401` (index out of range) -> returned as the struct inside `Result[T, DatasetIndexOutOfBoundsError]` by `Dataset::get_item_checked`; `E8402` <-> `ERR_DATA_COLLATE_UNSUPPORTED_TYPE` (type) / struct (shape); `E8403` <-> `ERR_DATA_DEADLINE` (deadline only) / struct (crash); `E8408` <-> `ERR_DATA_STATE_INCOMPATIBLE` (cross-config) / struct (corrupt slot). Both families coexist; the struct carries the payload, the enum code is the stable discriminant.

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

```vetra
# Example 3: Token-budget batching over a tokenized memmap corpus, GPU-staged, with periodic state snapshots
$fn:"llm_loader"(str bin_path, &$arr[usize] doc_lengths, u32 rank, u32 world) -> Result[DataLoader[$tuple[TorchTensor[int64], TorchTensor[int64]]], DataLoaderError] {
    $var: TokenizedMemmapDataset ds <- TokenizedMemmapDataset::open(bin_path, 4096u, TensorDType::UInt16, 0u)?;
    $var: DistributedDynamicBatchSampler bs <- DistributedDynamicBatchSampler::new(doc_lengths, 262144u, 256u, 32u, world, rank, 1234u);
    $var: DataLoader[$tuple[TorchTensor[int64], TorchTensor[int64]]] loader <- DataLoaderBuilder::builder()
        .dataset(ds)
        .config(DataLoaderConfig(num_workers <- 6u, prefetch_factor <- 4u, persistent_workers <- true, vmem_tier_target <- VmemTier::Tier1Vram))
        .batch_sampler(BatchSampler::from_dynamic(bs))
        .build()?;
    loader.snapshot_every_n_steps(100u);
    $ret Ok(loader);
}

# Example 4: Async consumption with a deadline and cancellation (ASYNC next_batch_async, no blocking gate)
$fn:"consume_with_deadline"(DataLoader[TensorBatch] loader, float64 per_batch_sec) -> $handle[Result[u64, DataLoaderError]] {
    $async $fn:
        $var: u64 seen <- 0u;
        $loop {
            $var: Result[Option[TensorBatch], DataLoaderError] r <- loader.next_batch_async().$await;
            $match: r {
                Ok(Some(b)) => { seen <- seen + b.sample_indices.len(); },
                Ok(None) => { $ret Ok(seen); },
                Err(DataLoaderError::ERR_DATA_DEADLINE) => { $continue; },     # retryable
                Err(e) => { loader.shutdown_workers().$await; $ret Err(e); },
            }
        }
}
```

> **PENDING CONVENTION (R2-E4-03)**: Example 4 uses `$async $fn:` followed by an indented body (the `$async $fn` form is cited by other std docs, see `followups.md` A5) and `$loop`/`$continue`; if the conventions fix a different spelling the example follows it.

---

# 9. COMPLETE EXPORT DECLARATIONS (`$export`)

```vetra
$export: {
    $const:  { AUTOTUNE, INFINITE_CARDINALITY, UNKNOWN_CARDINALITY },
    $enum:   { DeterministicMode, DataLoaderError },
    $trait:  { Dataset, IterableDataset, SizedIterableDataset, TensorDataSource, ShardableDataset, StatefulDataComponent, Sampler, IterDataPipe, MapDataPipe, BatchedDataset, StatefulIterableDataset, DataNode },
    $struct: { TensorBatch, DistributeOptions, DatasetOptionsExtra, WorkerInfo, DataLoaderConfig, ThreadingOptions, AutotuneOptions, OptimizationOptions, DatasetOptions, $state_dl_idle, $state_dl_prefetching, $state_dl_collating, $state_dl_gpu_dma_staging, $state_dl_epoch_exhausted, $state_dl_ckpt_saved, $state_dl_fault_contained, DatasetIndexOutOfBoundsError, CollateShapeMismatchError, WorkerTimeoutOrCrashError, SamplerWeightInvalidError, DataPipeEmptyStreamError, CorruptShardRecordError, TfRecordCrcMismatchError, DataLoaderCheckpointResumeError },
    $cls:    { ColumnarDataset, InterleaveDataset, BucketBySequenceLengthSampler, GroupedBatchSampler, RepeatFactorSampler, ChunkSampler, CollateRegistry, DataLoaderControl, DataLoaderBuilder, TfOptional, TfIterator, TfDatasetExt, DataServiceDispatcher, DataServiceWorker, TfRecordWriter, JsonlStream, CsvStream, SqlTableDataset, ZipArchiveDataset, VtdShardDataset, MdsStreamingDataset, GpuDecodePipe, ZipperPipe, ConcaterPipe, MultiplexerPipe, SampleMultiplexerPipe, DemultiplexerPipe, ForkerPipe, FilterPipe, HeaderPipe, GrouperPipe, UnBatcherPipe, InMemoryCachePipe, OnDiskCachePipe, DecompressorPipe, HttpReaderPipe, MapToIterPipe, IterToMapPipe, SamplerNode, MapStyleNode, ParallelMapperNode, BatcherNode, PrefetcherNode, PinMemoryNode, CyclerNode, WeightedSamplerNode, NodeLoader, TensorDataset, NamedTensorDataset, StackDataset, ConcatDataset, ChainDataset, Subset, SplitDataset, CachedRamDataset, MappedDataset, BufferedShuffleDataset, CycleDataset, SequentialSampler, RandomSampler, SubsetRandomSampler, WeightedRandomSampler, BatchSampler, DistributedSampler, DistributedDynamicBatchSampler, StratifiedBatchSampler, InfiniteSampler, EpochResumeSampler, DataLoader, TfDataset, MemoryMappedTensorStore, TokenizedMemmapDataset, ParquetTensorDataset, ArrowIpcTensorDataset, SafetensorsShardDataset, Hdf5TensorDataset, LmdbKvDataset, WebDatasetTarStream, TfRecordShardStream, NumpyNpyMemmapDataset, ImageFolderDataset, AudioClipDataset, TabularTensorDataset, FileLister, FileOpener, ShufflerPipe, ShardingFilter, MapperPipe, BatcherPipe, CollatorPipe, VmemPrefetcherPipe },
    $fn:     { interleave_datasets, concatenate_datasets, split_by_worker, split_by_rank, collate, pin_memory, parse_example, random_split, concat_datasets, chain_datasets, subset_slice, get_worker_info, default_collate, default_convert, pad_sequence_collate, dict_collate, ragged_nested_collate, packed_llm_sequence_collate },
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
| Distributed sharding | `MPI_Scatter` | `DistributedSampler`, `datasets.split_dataset_by_node` | `burn` partial datasets | Spark partitions | `DistributedSampler`, `ChunkSampler`, `ShardableDataset` |
| Stateful/resumable loader | custom | `torchdata.StatefulDataLoader`, `tf.data` iterator checkpoints | custom | custom | `state_dict`/`load_state_dict`, `$boot_hot_ckpt_zone` |
| Streaming remote shards | custom | `webdataset`, MosaicML `streaming`, `datasets` streaming | custom | custom | `WebDatasetTarStream`, `MdsStreamingDataset`, `HttpReaderPipe` |
| GPU data loading | NVIDIA DALI | DALI, `torchvision.io.decode_jpeg(device="cuda")` | custom | custom | `GpuDecodePipe`, `prefetch_to_device` |
| Multiprocessing context | `fork`/`spawn` | `multiprocessing_context` | threads | threads | Not provided (workers are routines; no pickling, no fork-safety issues) |
| `pin_memory` | `cudaHostRegister` | `pin_memory=True` | n/a | n/a | `pin_memory` / `vmem_tier_target` (the slab is already DMA-visible in `$vmem`) |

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

## 10.2.1 Migration table (Python/TF -> Vetra)

| Python / TF | Vetra |
| :--- | :--- |
| `DataLoader(ds, batch_size=64, shuffle=True, num_workers=8, pin_memory=True)` | `DataLoader::new(ds, DataLoaderConfig(batch_size <- 64u, shuffle <- true, num_workers <- 8u, pin_memory <- true), ..)` |
| `for x, y in loader:` | `for (batch in loader.iter_batches())` (ASYNC sugar) |
| `collate_fn=my_collate` | `collate_fn <- Some(my_collate)`; extensible via `CollateRegistry::register` |
| `worker_init_fn=seed_fn` | `worker_init_fn <- Some(f)`; `get_worker_info()` returns `WorkerInfo` |
| `torch.utils.data.random_split(ds, [0.8, 0.2])` | `random_split(ds, &[0.8, 0.2], Some(seed))` |
| `DistributedSampler(ds, num_replicas, rank)` + `set_epoch` | identical; loader calls `set_epoch` automatically |
| `StatefulDataLoader.state_dict()` | `DataLoader::state_dict()` |
| `tf.data.Dataset.from_tensor_slices(x).shuffle(1000).batch(32).prefetch(tf.data.AUTOTUNE)` | `TfDataset::from_tensor_slices(x).shuffle(1000u, None, true).batch(32u, false, -1).prefetch(AUTOTUNE)` |
| `tf.data.Options().deterministic = False` | `DatasetOptions(deterministic <- DeterministicMode::NonDeterministic)` |
| `datasets.load_dataset(..., streaming=True)` | `ColumnarDataset::from_arrow_file(..).to_iterable(n)` / `MdsStreamingDataset` |
| `webdataset.WebDataset(urls).shuffle(1000)` | `WebDatasetTarStream::open(urls, true, Some(1000u))` |
| `multiprocessing_context="spawn"` | not provided; workers are `$routine`s |

## 10.3 Edge Cases

1. **`drop_last = false` with a short final batch**: the final batch has `len < batch_size`; downstream code must not assume a fixed leading dimension (this is the most common source of shape errors under `torch.compile`-style tracing).
2. **`num_workers = 0`**: sampling, loading and collation run inline in the caller; `WorkerInfo` is `None` and `get_worker_info()` returns the absent value.
3. **Worker death**: a crashed worker is detected by heartbeat timeout and surfaces `WorkerTimeoutOrCrashError`; with `restart_workers: true` the loader re-issues only the lost batch indices so no sample is duplicated or skipped.
4. **Iterable datasets and sharding**: without `ShardableDataset` support every worker would yield the same stream; the loader refuses `num_workers > 1` on an unsharded `IterableDataset` instead of silently duplicating.
5. **Zero-length dataset**: `DataLoader` constructs but yields zero batches; `len(loader)` is `0`.
6. **Determinism**: with `DeterministicMode::Deterministic`, sample order, augmentation seeds (derived per `(epoch, index)`) and worker scheduling are reproducible regardless of worker count.
7. **Collation of ragged inputs**: `default_collate` fails with `CollateShapeMismatchError` and reports the first mismatching key and shapes; use `pad_sequence_collate` or `ragged_nested_collate` explicitly.
8. **Resume after `PWR_FAIL`**: sampler cursor, shuffle seed and the in-flight batch index are part of the hot checkpoint, so the first batch after restore equals the first unconsumed batch.
9. **Epoch boundary with `InfiniteSampler`**: epoch counter increments on wrap; reshuffle happens with `seed + epoch`.
10. **Different batch counts per rank**: with a plain `BatchSampler` over `DistributedSampler(drop_last <- false)` all ranks yield equal batch counts; with variable-length bucketing the loader trims to the cross-rank minimum (one async `all_reduce(min)`), otherwise a collective would hang.
11. **`timeout_sec` expiry**: `ERR_DATA_DEADLINE` is retryable and does *not* discard the in-flight batch; `ERR_DATA_CANCELLED` is raised only when the `$handle` is dropped.
12. **`skip_batches` on non-seekable streams** (`WebDatasetTarStream`, `HttpReaderPipe`): rejected with `ERR_DATA_NOT_SEEKABLE` unless replay-from-shard-start is enabled (then it discards samples without decoding them).
13. **`ignore_errors`/lenient decode** counts skipped records in `prefetch_stats`; exceeding `max_ignored` raises `ERR_DATA_IGNORED_ERRORS_LIMIT` so silent data loss cannot go unnoticed.
14. **Tier fallback**: if `vmem_tier_target` is `$tier1_vram` and VRAM pressure revokes the grant, batches are staged in `$tier2_dram` and promoted on use (a `W_DATA_TIER_FALLBACK` diagnostic, no error).
15. **Shuffle buffers** (`BufferedShuffleDataset`, `TfDataset::shuffle`) are bounded by `buffer_size` elements and charged to the loader's `$vmem` grant; a buffer larger than the grant is `ERR_DATA_BUDGET_EXCEEDED`.

## 10.4 Worked Example - Deterministic weighted loader with exact resume

```vetra
$import: { $std::data; }

$fn: build_loader(Dataset[Sample] ds, &$arr[float64] weights, u64 seed, u32 workers) -> Result[DataLoader[Sample], DataLoaderError] {
    $var: WeightedRandomSampler sampler <- WeightedRandomSampler::new(weights, ds.len(), true, Some(seed));
    $var: DataLoaderConfig cfg <- DataLoaderConfig(
        batch_size <- 64u, num_workers <- workers, prefetch_factor <- 2u,
        drop_last <- true, in_order <- true, vmem_tier_target <- VmemTier::Tier1Vram
    );
    $ret DataLoader::new(ds, cfg, Some(sampler), None, None, None, Some(seed));
}

$test: "loader_is_deterministic_across_worker_counts" {
    $var: DataLoader[Sample] loader_a <- build_loader(ds, w, 7u, 4u)?;
    $var: DataLoader[Sample] loader_b <- build_loader(ds, w, 7u, 1u)?;
    $var: $arr[Sample] ba <- loader_a.iter_batches().collect();
    $var: $arr[Sample] bb <- loader_b.iter_batches().collect();
    assert_eq(ba, bb);
}

$test: "resume_yields_first_unconsumed_batch" {
    $var: DataLoader[Sample] l1 <- build_loader(ds, w, 7u, 2u)?;
    $var: $arr[Sample] first <- l1.iter_batches().take(10u).collect();
    $var: $dict[String, AnyValue] st <- l1.state_dict();
    $var: DataLoader[Sample] l2 <- build_loader(ds, w, 7u, 2u)?;
    l2.load_state_dict(&st)?;
    $var: $arr[Sample] ref_all <- build_loader(ds, w, 7u, 2u)?.iter_batches().take(11u).collect();
    assert_eq(l2.iter_batches().next(), ref_all[10]);
}

$test: "unsharded_iterable_rejects_multiworker" {
    $var: Result[DataLoader[Sample], DataLoaderError] r <- DataLoader::from_iterable(unsharded_stream, DataLoaderConfig(num_workers <- 4u), None);
    assert_eq(r.err(), Some(DataLoaderError::ERR_DATA_UNSHARDED_ITERABLE));
}
```

## 10.5 Test & Benchmark Guidance

- **Correctness**: every sampler gets a test that the multiset of yielded indices per epoch matches expectation (`permutation` for `RandomSampler`, disjoint cover for `DistributedSampler` across ranks).
- **Fault injection**: kill a worker mid-epoch, truncate a shard, flip a TFRecord CRC; assert the corresponding typed error (`E8401..E8408` family) and that resume yields no duplicates.
- **Benchmarks**: samples/s versus `num_workers`, `prefetch_factor` and storage backend; report p50/p99 batch latency and GPU idle fraction; compare mmap vs `io_uring` vs buffered reads.
- **Benchmarks (`$bench`)**: `$bench: "loader_throughput" { $sweep: { num_workers: [0u, 2u, 8u, 16u], prefetch_factor: [2u, 4u], backend: ["mmap", "io_uring", "buffered"] }; $metric: ["samples_per_s", "p99_batch_ms", "gpu_idle_frac"]; }`; `$bench: "collate_pad_vs_nested"`; `$bench: "dynamic_batch_padding_waste"` (padding fraction of `DistributedDynamicBatchSampler` vs fixed batches).
- **Cross-links**: [`std-dl-data-amp-distributions-library.md`](std-dl-data-amp-distributions-library.md), [`std-model-format-and-serialization-library.md`](std-model-format-and-serialization-library.md) (`.vckpt` carries loader offsets).

> **Convention (`ERR-RANGE`)**: DataLoader/TensorData typed errors occupy the legacy struct set `E8401`–`E8408` plus the enum `DataLoaderError` (`@error_band("E8410..E8449")`, `ERR_DATA_*`) inside band `E8400`–`E8499`; `$ppl` ML/DL compile diagnostics `E6004`/`E6005`, ML runtime `$enum` band `E9600`–`E9699`; see [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.
