# VETRA NATIVE MODEL, PIPELINE (`$pl`/`$ppl`/`$flowchart`), GRAPH/TREE & `$stmac` FORMAT & SERIALIZATION LIBRARY ($std::model)

- **NOTE**: This specification defines **`std-model`** (`$std::model` / `$std::model::io` / `$std::model::bridge`, registered in `$default` scope), Vetra's native, memory-safe, zero-copy, `$vmem`-backed binary storage, transfer, and access standard for:
  1. **ML / DL / Hybrid Models & Weights**: `.vts` (Tensor Safe), `.vtm` (Trained Model), `.vml` (ML Artifact), `.vtg` (Traced Graph), `.vckpt` (Checkpoint), `.vtd` (`Origin ± Delta` LoRA/PEFT).
  2. **Pipeline Containers (`$pl`, `$ppl`, & Complex `$flowchart`-Compiled Pipelines)**: **`.vpl`**.
  3. **Graphs & Trees (`$graph`, `$trees`)**: **`.vgr` / `.vtr`** (bridging [`std-graph-tree-library.md`](../graphs/std-graph-tree-library.md)).
  4. **State Machines (`$stmac` & `$struct: $state_*` Payloads)**: **`.vsm`**.
- **NOTE**: Unlike legacy formats (`.pkl`/`.joblib`/`.pt` pickle streams), **all Vetra native formats strictly forbid arbitrary bytecode/opcode execution on load**. Every file is schema-validated, 64-byte / 4 KiB page-aligned for zero-copy `$vmem` `mmap` / `io_uring`, checksummed (`CRC32C` + `SHA-256` + optional `SECDED`), and optionally `AEAD`-encrypted (`AES-256-GCM` / `XChaCha20-Poly1305`). For general-purpose Vetra object graph serialization (`.vobj`), VM/bytecode marshaling (`.vmar`), zero-copy relocatable arenas (`.vzbuf`), and wire codecs (`VBW`/CBOR/MsgPack/Protobuf), see [`std-serialization-and-marshal-library.md`](../core/std-serialization-and-marshal-library.md) (`$std::serialize` / `$std::marshal`). For exhaustive external store support (`.pt`/`.pth`, sharded `.safetensors`, `.joblib`, `.gguf`, `.onnx`, `.keras`/`.tflite`, `.pb`/`.avro`), see [`std-file-external-store-formats-library.md`](../file/std-file-external-store-formats-library.md) (`$std:$file:stores`). For inline polyglot language blocks inside `.vtra` accessing these stores directly via `$vmem`/`DLPack`, see [`translational-engine.md`](../../engines/translational-engine.md).
- **NOTE (execution & errors)**: every storage/network function is `ASYNC` (`*_async` twin returning `$handle[Result[T, MdlError]]`); the sole `SYNC-GATE` is the optional strict durability fence of `SaveOptions.durable` (Section 3.3). All errors are the `MdlError` enum (`@error_band("E8870..E8889")`, Section 4); the old `ERR_MDL_001`..`ERR_MDL_024` ids are kept as the *legacy-id* column. Dtype spellings follow `float8-4e3m`/`float4-2e1m`; `float16-8e7m` (bfloat16) and `float8-5e2m` (E5M2) are `PENDING R2-A6-07`.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`E0801`–`E0810`, `ERR_MOD_501`). Every `$stmac` state MUST strictly be declared as an individual `$struct: $state_*` (`E4001`).

---

# 1. UNIVERSAL 64-BYTE CONTAINER HEADER & SECURITY MODEL

Every Vetra native artifact begins at byte `0x00` with a fixed, little-endian, 64-byte cache-line-aligned `VetraArtifactHeader`:

| Offset | Size | Field | Type | Description |
| :--- | :-: | :--- | :--- | :--- |
| `0x00` | `8 B` | `magic` | `uint8[8]` | `"VTRA_VTS"`, `"VTRA_VTM"`, `"VTRA_VML"`, `"VTRA_VTG"`, `"VTRA_CKP"`, `"VTRA_VTD"`, `"VTRA_VPL"`, `"VTRA_VGR"`, `"VTRA_VTR"`, `"VTRA_VSM"` |
| `0x08` | `2 B` | `format_ver` | `uint16` | Major/minor wire format version (`0x0100` = v1.0) |
| `0x0A` | `2 B` | `flags` | `uint16` | Bits `[1:0]` Compress (`0=None, 1=LZ4, 2=Zstd, 3=Hyper4`); `[3:2]` AEAD (`0=None, 1=AES256GCM, 2=XChaCha20`); `[5:4]` ECC (`0=CRC32C, 1=SECDED+CRC32C`); `[6]` Sharded |
| `0x0C` | `4 B` | `header_crc32c` | `uint32` | CRC32C of bytes `0x00..0x0B` + `0x10..0x3F` |
| `0x10` | `8 B` | `metadata_offset` | `uint64` | 64-byte aligned byte offset of typed binary metadata section |
| `0x18` | `8 B` | `metadata_len` | `uint64` | Byte length of metadata section |
| `0x20` | `8 B` | `payload_offset` | `uint64` | **4 KiB (4096 B) page-aligned** offset of primary payload for zero-copy `mmap` |
| `0x28` | `8 B` | `payload_len` | `uint64` | Byte length of payload (compressed/encrypted if flagged) |
| `0x30` | `16 B` | `payload_sha256_prefix` | `uint8[16]` | First 128 bits of payload SHA-256 (full 32-byte SHA-256 + optional AEAD 16-byte tag in 48-byte trailer) |

---

# 2. EXHAUSTIVE PER-FORMAT DATA STORAGE & METADATA SPECIFICATIONS

## 2.1 `.vts` — Vetra Tensor Safe (Equivalent to `.safetensors` / `.gguf`)
- **Purpose**: Pure declarative, zero-copy weight container for `$param`, `$pbuf`, and `$pshard` tensors.
- **Metadata Section (`VtsMetadata`)**:
  - `model_id` (`string`), `vetra_abi` (`string`), `vmem_tier_hint` (`uint8`: `$tier1_vram`..`$tier5_storage`), `tensor_count` (`uint64`), `shard_index` (`uint32`), `shard_total` (`uint32`), `custom_kv` (`$dict[str, str]`).
  - Followed by `tensor_count` fixed-stride `VtsTensorEntry` records (`name`, `dtype_code` covering `float4-2e1m`, `float8-3e4m`, `float8-4e3m`, `float16`, `bfloat16`, `float32`, `float64`, `int4`, `int8`, `int16`, `int32`, `int64`, `q4_k`, `q8_0`, `ndim`, `shape[8]`, `data_rel_offset`, `data_nbytes`, `vmem_tier_hint`, `slab_crc32c`).
- **Data Storage**: Contiguous **64-byte / 4 KiB aligned** raw little-endian tensor slabs starting at `payload_offset`. Supports zero-copy `mmap_vts()` directly into `$vmem.$tier1_vram` / `$tier2_dram` via `io_uring` `SQPOLL`. Sharded large models (70B–1T+) emit `model-00001-of-N.vts` + `model.vts.index.vjson`.

## 2.2 `.vtm` — Vetra Trained Model (Equivalent to `.pt` / `.pth` / `.h5` / `.keras`)
- **Purpose**: Complete deep learning checkpoint/artifact storing architecture + weights + optimizer + scaler + sampler state.
- **Metadata Section (`VtmMetadata`)**:
  - `module_fqn` (`string`: e.g., `HybridMoETransformerLM`, `KerasModel`, `Sequential`), `hyperparams` (`$dict[str, Any]`), `pshard_topology` (`tp_degree`, `pp_stages`, `dp_size`, `fsdp_wrap`), `optimizer_kind` (`AdamW`, `Muon`, `SophiaG`, `SAMOptimizer`, `SGD`), `grad_scaler_state` (`scale: float64`, `growth_tracker: int64`), `epoch_cursor` (`uint64`).
- **Data Storage (Chunked Binary Sections)**:
  - `[SEC_PPL_GRAPH]`: Serialized `$ppl` / `$parampipeline` topological IR and layer connectivity.
  - `[SEC_PARAMS]`: 4 KiB-aligned `$param` & `$pbuf` weight slabs (identical alignment to `.vts` for zero-copy tensor mapping).
  - `[SEC_OPTIM]`: Optimizer state `$preg` moment tensors ($m_t, v_t, h_t$) keyed by parameter ID.
  - `[SEC_RNG]`: Philox / Threefry PRNG counter seeds and `EpochResumeSampler` state.

## 2.3 `.vml` — Vetra ML Artifact (Equivalent to `.pkl` / `.joblib`)
- **Purpose**: Schema-validated, exploit-free binary store for all [`$std::ml`](std-ml-library.md) & `HybridMlDlPipeline` estimators.
- **Metadata Section (`VmlMetadata`)**:
  - `estimator_registry_id` (`string`, must exist in closed `$std::ml` registry — rejects arbitrary callables with `ERR_MDL_UNTRUSTED_CALLABLE`), `vml_schema_ver` (`uint32`), `n_features_in` (`uint64`), `feature_names` (`$list[str]`), `classes` (`$list[Any]`), `is_fitted` (`bool`), `hybrid_lanes` (`ml::*`, `dl::*`, `bridge::*`).
- **Data Storage**: Columnar Structure-of-Arrays (`SoA`) tables and native `$tree` / `$trees` / `$graph` / `$stmac` container slabs (`[SEC_TREE_NODES]` / `[SEC_ROW_PTR]` / `[SEC_ACTIVE_STATE]`) for `DecisionTree*` / `RandomForest*` / `HistGradientBoosting*` / `Birch` / `NearestNeighbors` / `LabelPropagation`, `StandardScaler` mean/scale arrays, `PCA` singular vectors, and `ColumnTransformer` routing specs — compressed via `LZ4`/`Zstd` + `Origin ± Delta`.

## 2.4 `.vtg` — Vetra Traced Graph (Equivalent to `.onnx` / `.tflite` / `SavedModel`)
- **Purpose**: Compiled, portable AOT/edge inference graph + quantized weights.
- **Metadata Section (`VtgMetadata`)**:
  - `target_isas` (`$list[str]`: `x86_64`, `aarch64`, `nvptx64`, `spirv64`, `vetra-mpu-v1`), `quant_recipe` (`PTQ`, `QAT`, `PT2E`, per-channel `scale`/`zero_point`), `input_specs` & `output_specs` (`name`, `dtype`, `dynamic_axes`).
- **Data Storage**: `[SEC_VIR_GRAPH]` (lowered Vetra SSA VIR / FX graph opcodes) + `[SEC_CONST_WEIGHTS]` (packed quantized `INT4`/`FP8`/`FP4`/`INT8` slabs from [`$std::quant`](std-quantization-compression-library.md)) + `[SEC_KERNEL_CACHE]` (optional pre-compiled PTX/SPIR-V/x86/ARM64 kernels).

## 2.5 `.vckpt` — Vetra Training Checkpoint (Cold Archival Export of `E8314`)
- **Purpose**: Portable, lossless hypercompressed, backend-AEAD-encrypted execution & training snapshot bridging `$boot_hot_ckpt_zone` (`E8314`).
- **Metadata Section (`VckptMetadata`)**:
  - `task_namespace_id` (`uint64`), `slot_epoch` (`uint64`), `ttl_seconds` (`uint64`: `1800..604800`, i.e., `30m..7d`), `src_arch` (`x86_64` | `aarch64`), `device_topology` (`gpus`, `mpus`, `vram_bytes`), `aead_alg` (`AES-256-GCM` | `XChaCha20-Poly1305`), `key_id` (`uint64`), `nonce[24]`.
- **Data Storage**: 4-stage lossless hypercompressed (`stack-pointer pre-trim -> zero-RLE -> Origin±Delta -> byte-shuffle + Zstd/FSE`) then AEAD-encrypted payload containing VM frames, `$stmac` states, `$tc` queues, `$process` descriptors, `$vmem` pages, and `DataLoader` offsets.

## 2.6 `.vtd` — Vetra Tensor Delta / LoRA Adapter (`Origin ± Delta`)
- **Purpose**: Compact fine-tuning / PEFT adapter relative to a base `.vts` or `.vtm` model.
- **Metadata Section (`VtdMetadata`)**:
  - `base_origin_sha256[32]`, `adapter_kind` (`LoRA`, `DoRA`, `QLoRA`, `SparseDelta`), `rank` (`uint32`), `lora_alpha` (`float32`), `target_modules` (`$list[str]`).
- **Data Storage**: Either low-rank factor pairs `(lora_A, lora_B)` per target layer or sparse CSR `(row_idx, col_idx, delta_val)` slabs. Verified against `base_origin_sha256` on `apply_vtd`.

## 2.7 `.vpl` — Vetra Pipeline Archive (`$pl`, `$ppl`, & Complex `$flowchart`-Built Pipelines)
- **Purpose**: Saves, loads, transfers, and executes `$pl` and `$ppl` (`$parampipeline`) containers — including complex multi-branch/looping/guarded pipelines compiled from [`$std::flowchart`](../graphics-flow/std-flowchart-library.md).
- **Metadata Section (`VplMetadata`)**:
  - `pipeline_name` (`string`), `pipeline_kind` (`$pl` vs `$ppl`), `flowchart_mode` (`DisplayOnly`, `ExecutablePl`, `ParamPipeline`), `rcu_epoch` (`uint64`), `tc_qos_weights` (`p0`, `p1`, `p2`), `parallelism_mode` (`SIME` | `MIME`), `in_chan_schemas` & `out_chan_schemas`.
- **Data Storage**:
  - `[SEC_FLOWCHART_AST]`: Complete Mermaid v11 / native flowchart node & edge table (`->>`, `=>>`, `-?[guard]->>`, `-!>`, `<<-`, `$if`/`$for`/`$switch`/`$try`, subgraphs).
  - `[SEC_STAGE_IR]`: Lowered executable stage DAG / `$ppl` backward-capable tape.
  - `[SEC_STATIC_CAPTURES]`: `$static`-captured `$param` / `$pbuf` weights and immutable `$var` bindings (`ERR_PPL_NON_STATIC_CONTAINER` enforced on save).
  - `[SEC_CHAN_STATE]`: Optional in-flight `$chan` ring-buffer snapshot for pause/transfer/resume.

## 2.8 `.vgr` / `.vtr` — Vetra Graph & Tree Store (`$graph` & `$trees`)
- **Purpose**: Zero-copy persistence and network transfer for all containers in [`std-graph-tree-library.md`](../graphs/std-graph-tree-library.md) and [`std-trees-containers-library.md`](../graphs/std-trees-containers-library.md).
- **Metadata Section (`VgrMetadata`)**:
  - `structure_kind` (`Graph`, `DiGraph`, `MultiGraph`, `DAG`, `PropertyGraph`, `StaticCsrGraph`, `PackedMemoryGraph`, `BTree`, `KDTree`, `SuffixTree`, `MerkleTree`), `node_count` (`uint64`), `edge_count` (`uint64`), `directed` (`bool`), `weighted` (`bool`), `vertex_schema`, `edge_schema`, `merkle_root_sha256[32]`.
- **Data Storage**: 64-byte aligned `[SEC_ROW_PTR]` (`uint64` CSR offsets), `[SEC_COL_IDX]` (`uint32`/`uint64`), `[SEC_EDGE_WEIGHTS]`, `[SEC_PROP_COLUMNS]` (columnar node/edge properties), and `[SEC_TREE_NODES]` (packed B+Tree / KD-split / Merkle-proof node arrays) for zero-copy `mmap_graph()`.

## 2.9 `.vsm` — Vetra State Machine Archive (`$stmac` & `$struct: $state_*`)
- **Purpose**: Serializes live [`$stmac`](../../conventions/state-machines.md) FSMs so active state machines can be persisted, transferred across nodes/processes, and resumed deterministically.
- **Metadata Section (`VsmMetadata`)**:
  - `fsm_name` (`string`), `fsm_model` (`finite-state-machines`, `hierarchical`, `concurrent`), `state_count` (`uint32`), `transition_count` (`uint32`), `current_state_id` (`uint32`), `history_ring_cap` (`uint32`).
- **Data Storage**:
  - `[SEC_STATE_SCHEMAS]`: Every individual `$struct: $state_*` type ID, field names, and field types (`E4001` verified).
  - `[SEC_ACTIVE_STATE]`: Serialized live field payload of `$current_state` (plus orthogonal region cursors if concurrent).
  - `[SEC_TRANSITIONS]`: `(from_state_id, to_state_id, guard_ir_ref)` transition matrix.
  - `[SEC_HISTORY_RING]`: Optional TTD transition audit log.

---

# 3. PURE-VETRA `$std::model` API & `model_serialize_fsm`

## 3.1 `model_serialize_fsm` (`$stmac`)

```vetra
$struct: $state_mdl_validating   { $id: 0; str artifact_kind; bool schema_ok; }
$struct: $state_mdl_packing      { $id: 1; u32 section_count; u64 total_bytes; }
$struct: $state_mdl_compressing  { $id: 2; str codec; u32 ratio_x100; }
$struct: $state_mdl_encrypting   { $id: 3; str aead_alg; u64 key_id; }
$struct: $state_mdl_sealed       { $id: 4; str sha256_hex; }
$struct: $state_mdl_loading      { $id: 5; u8 vmem_tier; bool zero_copy_mmap; }
$struct: $state_mdl_transferring { $id: 6; str dest_uri; u64 bytes_sent; }
$struct: $state_mdl_failed       { $id: 7; str err_code; str reason; }

$stmac: ($name <- "model_serialize_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_mdl_validating;

    $transition: ($from <- &$state_mdl_validating,   $to <- &$state_mdl_packing,      $guard <- (op_is_save == true))        { $current_state <- &$state_mdl_packing; }
    $transition: ($from <- &$state_mdl_validating,   $to <- &$state_mdl_loading,      $guard <- (op_is_load == true))        { $current_state <- &$state_mdl_loading; }
    $transition: ($from <- &$state_mdl_packing,      $to <- &$state_mdl_compressing,  $guard <- (sections_built == true))    { $current_state <- &$state_mdl_compressing; }
    $transition: ($from <- &$state_mdl_compressing,  $to <- &$state_mdl_encrypting,   $guard <- (aead_requested == true))    { $current_state <- &$state_mdl_encrypting; }
    $transition: ($from <- &$state_mdl_compressing,  $to <- &$state_mdl_sealed,       $guard <- (aead_requested == false))   { $current_state <- &$state_mdl_sealed; }
    $transition: ($from <- &$state_mdl_encrypting,   $to <- &$state_mdl_sealed,       $guard <- (tag_written == true))       { $current_state <- &$state_mdl_sealed; }
    $transition: ($from <- &$state_mdl_sealed,       $to <- &$state_mdl_transferring, $guard <- (transfer_requested == true)){ $current_state <- &$state_mdl_transferring; }
    $transition: ($from <- &$state_mdl_validating,   $to <- &$state_mdl_failed,       $guard <- (schema_ok == false))        { $current_state <- &$state_mdl_failed; }
    $transition: ($from <- &$state_mdl_loading,      $to <- &$state_mdl_failed,       $guard <- (integrity_ok == false))     { $current_state <- &$state_mdl_failed; }
    $transition: ($from <- &$state_mdl_transferring, $to <- &$state_mdl_failed,       $guard <- (stream_aborted == true))    { $current_state <- &$state_mdl_failed; }
}
```

The FSM instance is per operation (owned by the `$handle` of the async call), so concurrent saves never share state; `$state_mdl_failed.err_code` carries the `MdlError` variant name (Section 4).

## 3.2 Core Save, Load, Zero-Copy `mmap`, Transfer & Legacy Bridge Functions

Overview example (full signatures in Section 3.3; errors propagate with `?` as `MdlError`):

```vetra
$import: { $std::model; $std::dl; $std::ml; $std::flowchart; $std::graph; }

$fn:"artifact_tour"() -> Result[void, MdlError] {
    # 1. Save & zero-copy mmap DL weights (.vts)
    save_vts(model.named_parameters(), "weights/llama_70b.vts", SaveOptions { shard_max_gb: 4.0 })?;
    $var: VtsView weights_view <- mmap_vts("weights/llama_70b.vts", LoadOptions { tier: $vmem.$tier1_vram })?;

    # 2. Save & load classical ML / Hybrid estimator (.vml) without pickle risks
    save_vml(&clf_pipeline, "artifacts/fraud_rf.vml", SaveOptions { compress: CompressCodec::Zstd })?;
    $var: Pipeline loaded_clf <- load_vml[Pipeline]("artifacts/fraud_rf.vml", LoadOptions{})?;

    # 3. Save, load & transfer complex $flowchart-built $ppl pipeline (.vpl)
    save_pipeline(&moe_flowchart_ppl, "pipelines/moe_router.vpl", true, SaveOptions{})?;
    transfer_artifact("pipelines/moe_router.vpl", "quic://node-02:9443/artifacts/moe_router.vpl", TransferOptions{})?;
    $var: PipelineHandle restored_ppl <- load_pipeline("pipelines/moe_router.vpl", "auto", LoadOptions{})?;

    # 4. Save & zero-copy mmap $graph (.vgr) and $stmac (.vsm)
    save_graph(&knowledge_graph, "graphs/kg.vgr", SaveOptions{})?;
    $var: StaticCsrGraph[u64, f32] kg_view <- mmap_graph[u64, f32]("graphs/kg.vgr")?;
    save_stmac(&training_fsm, "states/trainer.vsm", SaveOptions{})?;
    $var: DlTrainingLifecycleStateMachine restored_fsm <- load_stmac[DlTrainingLifecycleStateMachine]("states/trainer.vsm", LoadOptions{})?;
    $ret Ok(());
}
```

## 3.3 Typed Public API (all functions; every I/O function is `ASYNC`)

Execution model: every function below that touches storage, the network or a key store is **`ASYNC`**: the shown signature is the `$await`-ed convenience twin, the `*_async` twin returns `$handle[Result[T, MdlError]]` and completes through `$intr`/`$intr_cycle` (file I/O via `io_uring` completions, mmap first-touch faults via the `$vmem` pager). There is **no SYNC-GATE** in this library except `SaveOptions.durable <- true`, whose final `fdatasync`-class strict durability fence is the one permitted gate (everything before it is async). Pure functions (header encode/decode, dtype tables, `verify_header_bytes`) are in-lane `COMPUTE`.

```vetra
$enum: ArtifactKind : u8 { Vts = 0, Vtm = 1, Vml = 2, Vtg = 3, Vckpt = 4, Vtd = 5, Vpl = 6, Vgr = 7, Vtr = 8, Vsm = 9 }
$enum: CompressCodec : u8 { None = 0, Lz4 = 1, Zstd = 2, Hyper4 = 3 }
$enum: AeadAlg : u8 { None = 0, Aes256Gcm = 1, XChaCha20Poly1305 = 2 }
$enum: EccMode : u8 { Crc32c = 0, SecdedCrc32c = 1 }

$struct: SaveOptions {
    CompressCodec compress <- CompressCodec::None;
    i32 zstd_level <- 3;                       # 1..22; ignored unless Zstd
    AeadAlg aead <- AeadAlg::None;
    Option[u64] key_id <- None;                # required when aead != None, else ERR_MDL_KEY_UNAVAILABLE
    EccMode ecc <- EccMode::Crc32c;
    f64 shard_max_gb <- 0.0;                   # 0 = single file; > 0 splits at tensor boundaries (never inside a tensor)
    bool embed_time <- false;                  # false => byte-deterministic output
    bool durable <- false;                     # true => final strict durability fence (SYNC-GATE)
    u32 page_align <- 4096u;                   # payload alignment, power of two >= 64
}

$struct: LoadOptions {
    $vmem_tier tier <- $vmem.$tier2_dram;      # destination tier for materialized slabs
    bool zero_copy <- true;                    # mmap when file is unencrypted + uncompressed + little-endian host
    u32 max_expansion_ratio <- 64u;            # decompression-bomb bound (payload_len x ratio)
    Option[u64] key_id <- None;
    bool verify_full <- false;                 # also recompute payload SHA-256 (O(bytes)); header CRC is always checked
}

$struct: TensorView {                          # read-only window into an artifact; owns the mapping reference
    str name;
    str dtype;                                 # canonical name, see Section 3.4
    Arr[u64:8] shape;
    u8 ndim;
    u64 nbytes;
    bool is_zero_copy;
    $mtd:"as_span_u8"($self_ref) -> Span[u8];
    $mtd:"to_tensor"($self_ref, $vmem_tier tier) -> Result[Tensor, MdlError];     # materialize into tier (copies if not zero-copy)
}

$cls: "VtsView" {                              # result of mmap_vts; dropping it unmaps
    $mtd:"tensor_count"($self_ref) -> u64;
    $mtd:"names"($self_ref) -> $list[str];
    $mtd:"get"($self_ref, &str name) -> Option[TensorView];                       # O(log n) via sorted name table
    $mtd:"metadata"($self_ref) -> &VtsMetadata;
    $mtd:"prefetch"($self_ref, &$list[str] names, $vmem_tier tier) -> $handle[Result[void, MdlError]];   # madvise(WILLNEED)-class
}

# ---- weights (.vts) ----
$fn:"save_vts"(&$arr[$param] params, str path, SaveOptions opts <- SaveOptions{}) -> Result[ModelArtifactInfo, MdlError];
$fn:"load_vts"(str path, LoadOptions opts <- LoadOptions{}) -> Result[$dict[str, Tensor], MdlError];
$fn:"mmap_vts"(str path, LoadOptions opts <- LoadOptions{}) -> Result[VtsView, MdlError];
$fn:"load_vts_filtered"(str path, &$list[str] names, LoadOptions opts <- LoadOptions{}) -> Result[$dict[str, Tensor], MdlError];   # reads only listed slabs
# ---- trained model / ML / graph / checkpoint / delta ----
$fn:"save_vtm"(&Module m, str path, SaveOptions opts <- SaveOptions{}, bool with_optimizer <- true) -> Result[ModelArtifactInfo, MdlError];
$fn:"load_vtm"(str path, LoadOptions opts <- LoadOptions{}) -> Result[Module, MdlError];
$fn:"save_vml"[T: BaseEstimator](&T est, str path, SaveOptions opts <- SaveOptions{}) -> Result[ModelArtifactInfo, MdlError];
$fn:"load_vml"[T: BaseEstimator](str path, LoadOptions opts <- LoadOptions{}) -> Result[T, MdlError];
$fn:"export_vtg"(&Module m, &$list[TensorSpec] example_inputs, ExportTarget target, SaveOptions opts <- SaveOptions{}) -> Result[ModelArtifactInfo, MdlError];
$fn:"load_vtg"(str path, LoadOptions opts <- LoadOptions{}) -> Result[TracedGraph, MdlError];
$fn:"save_vckpt"(&CkptSnapshot snap, str path, SaveOptions opts) -> Result[ModelArtifactInfo, MdlError];     # opts.aead != None is mandatory
$fn:"load_vckpt"(str path, LoadOptions opts) -> Result[CkptSnapshot, MdlError];
$fn:"save_vtd"(&AdapterDelta d, &str base_path, str path, SaveOptions opts <- SaveOptions{}) -> Result[ModelArtifactInfo, MdlError];
$fn:"apply_vtd"(str base_path, str delta_path, Option[str] out_path <- None) -> Result[void, MdlError];       # None => in place after hash verification
$fn:"merge_vtd"(&$list[str] delta_paths, &$list[f32] weights, str out_path) -> Result[ModelArtifactInfo, MdlError];
# ---- pipelines / graphs / state machines ----
$fn:"save_pipeline"[P: PipelineLike](&P pipe, str path, bool include_flowchart <- true, SaveOptions opts <- SaveOptions{}) -> Result[ModelArtifactInfo, MdlError];
$fn:"load_pipeline"(str path, str device <- "auto", LoadOptions opts <- LoadOptions{}) -> Result[PipelineHandle, MdlError];
$fn:"mmap_pipeline"(str path, LoadOptions opts <- LoadOptions{}) -> Result[PipelineView, MdlError];
$fn:"save_graph"[V, E](&StaticCsrGraph[V, E] g, str path, SaveOptions opts <- SaveOptions{}) -> Result[ModelArtifactInfo, MdlError];
$fn:"load_graph"[V, E](str path, LoadOptions opts <- LoadOptions{}) -> Result[StaticCsrGraph[V, E], MdlError];
$fn:"mmap_graph"[V, E](str path) -> Result[StaticCsrGraph[V, E], MdlError];
$fn:"save_tree"[T](&T tree, str path, SaveOptions opts <- SaveOptions{}) -> Result[ModelArtifactInfo, MdlError];
$fn:"load_tree"[T](str path, LoadOptions opts <- LoadOptions{}) -> Result[T, MdlError];
$fn:"save_stmac"[S](&S fsm, str path, SaveOptions opts <- SaveOptions{}) -> Result[ModelArtifactInfo, MdlError];
$fn:"load_stmac"[S](str path, LoadOptions opts <- LoadOptions{}) -> Result[S, MdlError];
# ---- transfer & integrity ----
$fn:"transfer_artifact"(str src, str uri, TransferOptions opts <- TransferOptions{}) -> Result[TransferReport, MdlError];
$fn:"verify_model_integrity"(str path, bool full <- true) -> Result[ModelArtifactInfo, MdlError];
$fn:"inspect_artifact"(str path) -> Result[ArtifactSummary, MdlError];                 # header + section directory only; O(1) in payload size

$struct: ModelArtifactInfo { ArtifactKind kind; u16 format_ver; u64 file_bytes; u64 payload_bytes; Arr[u8:32] payload_sha256; u32 shard_count; }
$struct: TransferOptions { u32 chunk_mib <- 8u; bool resume <- true; Option[u64] bandwidth_cap_bps <- None; bool verify_remote <- true; }
$struct: TransferReport { u64 bytes_sent; u64 resumed_from; u32 retries; Arr[u8:32] remote_sha256; }
```

`inspect_artifact` never maps payload pages, so it is safe to call on untrusted files of any size (cost: one 64-byte read, the metadata section, and the section directory).

## 3.4 On-Disk Layout Details

### 3.4.1 Section directory and trailer

After the 64-byte header and the 64-byte-aligned metadata section the file carries a **section directory** (fixed-stride, sorted by `offset`):

| Field | Type | Meaning |
| :--- | :-: | :--- |
| `sec_id` | `u32` | `0x0001` `SEC_PARAMS`, `0x0002` `SEC_OPTIM`, `0x0003` `SEC_RNG`, `0x0004` `SEC_PPL_GRAPH`, `0x0005` `SEC_VIR_GRAPH`, `0x0006` `SEC_CONST_WEIGHTS`, `0x0007` `SEC_KERNEL_CACHE`, `0x0008` `SEC_FLOWCHART_AST`, `0x0009` `SEC_STAGE_IR`, `0x000A` `SEC_STATIC_CAPTURES`, `0x000B` `SEC_CHAN_STATE`, `0x000C` `SEC_ROW_PTR`, `0x000D` `SEC_COL_IDX`, `0x000E` `SEC_EDGE_WEIGHTS`, `0x000F` `SEC_PROP_COLUMNS`, `0x0010` `SEC_TREE_NODES`, `0x0011` `SEC_STATE_SCHEMAS`, `0x0012` `SEC_ACTIVE_STATE`, `0x0013` `SEC_TRANSITIONS`, `0x0014` `SEC_HISTORY_RING`; ids `>= 0x8000` are vendor/user sections and are preserved verbatim on re-save |
| `sec_flags` | `u16` | bit0 `required` (loader must understand it or fail `ERR_MDL_VERSION_UNSUPPORTED`), bit1 compressed, bit2 encrypted |
| `align_log2` | `u8` | `6` (64 B) or `12` (4 KiB) |
| `offset` / `len` | `u64` / `u64` | byte range, `offset` aligned per `align_log2` |
| `crc32c` | `u32` | CRC32C of the range exactly as stored on disk (after compression and encryption) |

A 48-byte **trailer** follows the last section: `payload_sha256[32]` + `aead_tag[16]` (zero when `aead = None`). The header's `payload_sha256_prefix` is the first 16 bytes of the same digest, so `inspect_artifact` can compare header and trailer without reading the payload. Padding bytes are always zero (this is what makes writers byte-deterministic).

### 3.4.2 `VtsTensorEntry` fixed stride (96 bytes)

| Offset | Size | Field |
| :--- | :-: | :--- |
| `0x00` | `8` | `name_offset` into the metadata string table |
| `0x08` | `4` | `name_len` |
| `0x0C` | `2` | `dtype_code` (table below) |
| `0x0E` | `1` | `ndim` (`0..8`) |
| `0x0F` | `1` | `vmem_tier_hint` (`1..5`, `0` = unspecified) |
| `0x10` | `64` | `shape[8]` (`u64` each) |
| `0x50` | `8` | `data_rel_offset` (from `payload_offset`, 64-byte aligned) |
| `0x58` | `8` | `data_nbytes` |

`slab_crc32c` (4 B) lives in a parallel `u32` array indexed by entry number so the entry stays 96 bytes (cache-line friendly pair with the 64-byte-aligned slab). Entries are sorted by `name` (bytewise) to allow `O(log n)` lookup without a hash table.

### 3.4.3 `dtype_code` table

| Code | Canonical name | Bits | Interop name (safetensors / GGUF / ONNX / NumPy) |
| :-: | :--- | :-: | :--- |
| `0` | `bool` | 8 | `BOOL` / - / `BOOL` / `bool_` |
| `1`..`4` | `u8`,`i8`,`u16`,`i16` | 8/16 | `U8`,`I8`,`U16`,`I16` / `GGML_TYPE_I8`,`I16` / `UINT8`.. / `uint8`.. |
| `5`..`8` | `i32`,`u32`,`i64`,`u64` | 32/64 | `I32`,`U32`,`I64`,`U64` / `I32`,`I64` |
| `9` | `float16` | 16 | `F16` / `F16` / `FLOAT16` / `float16` |
| `10` | `float16-8e7m` (bfloat16, `PENDING R2-A6-07`) | 16 | `BF16` / `BF16` / `BFLOAT16` / (ml_dtypes) |
| `11` | `float32` | 32 | `F32` / `F32` / `FLOAT` / `float32` |
| `12` | `float64` | 64 | `F64` / `F64` / `DOUBLE` / `float64` |
| `13` | `float8-4e3m` (OCP E4M3) | 8 | `F8_E4M3` / - / `FLOAT8E4M3FN` / (ml_dtypes) |
| `14` | `float8-5e2m` (OCP E5M2, `PENDING R2-A6-07`) | 8 | `F8_E5M2` / - / `FLOAT8E5M2` / (ml_dtypes) |
| `15` | `float8-3e4m` | 8 | - (Vetra-native) |
| `16` | `float4-2e1m` (packed 2 per byte, low nibble first) | 4 | `F4` (MXFP4 element) / - / `FLOAT4E2M1` |
| `17`,`18` | `i4`,`u4` (packed, low nibble first) | 4 | `I4`,`U4` / - / `INT4`,`UINT4` |
| `19` | `c64` (2x float32) | 64 | `C64` / - / `COMPLEX64` / `complex64` |
| `20` | `c128` | 128 | `C128` / - / `COMPLEX128` |
| `32` | `q4_0` (block 32: 1 `f16` scale + 16 B) | 4.5 | - / `Q4_0` |
| `33` | `q4_1` | 5 | - / `Q4_1` |
| `34` | `q5_0`, `35` `q5_1` | 5.5 / 6 | - / `Q5_0`,`Q5_1` |
| `36` | `q8_0` (block 32: `f16` scale + 32 `i8`) | 8.5 | - / `Q8_0` |
| `40`..`45` | `q2_k`,`q3_k`,`q4_k`,`q5_k`,`q6_k`,`q8_k` (256-weight super-blocks) | 2.6..8.5 | - / `Q2_K`..`Q8_K` |
| `48`.. | `iq1_s`,`iq2_xxs`,`iq2_xs`,`iq3_xxs`,`iq4_nl`,`iq4_xs` (importance-matrix codebook formats) | 1.6..4.5 | - / `IQ*` |
| `64` | `mx_e8m0` (shared block-scale exponent of MXFP4/MXFP8) | 8 | - / - / `FLOAT8E8M0` |

`data_nbytes` for packed and block dtypes is `ceil(numel / block) * block_bytes` (block dtypes) or `ceil(numel * bits / 8)` (packed); a loader that sees an unknown `dtype_code` fails with `ERR_MDL_DTYPE_UNSUPPORTED` unless the section is optional. Block and K-quant layouts are defined in [`std-quantization-compression-library.md`](std-quantization-compression-library.md).

### 3.4.4 Shard index (`*.vts.index.vjson`)

```text
{ "format": "vts-index", "version": 1,
  "total_bytes": 140737488355328,
  "weight_map": { "model.embed.weight": "model-00001-of-00031.vts", "...": "..." },
  "shards": [ { "file": "model-00001-of-00031.vts", "bytes": 4294967296, "sha256": "..hex.." } ] }
```

The JSON is parsed by [`$std::$file::json`](../file/std-file-json-jsonl-library.md) with depth limit 8 and a 256 MiB cap; duplicate keys, a `weight_map` entry pointing outside the index directory (`..`, absolute path, symlink escape) or a shard whose `sha256` differs all fail `ERR_MDL_SHARD_INDEX`. Writers emit shards in tensor-name order, never split a tensor, and the greedy fill target is `shard_max_gb` (a single tensor larger than the cap gets its own shard and a warning in `ModelArtifactInfo`).

### 3.4.5 `ModelShardWriter` / `ModelShardReader`

```vetra
$cls: "ModelShardWriter" {
    $static $method: "create"(str dir, str stem, f64 shard_max_gb, SaveOptions opts) -> Result[ModelShardWriter, MdlError];
    $mtd:"add_tensor"(&mut self, str name, &Tensor t) -> Result[void, MdlError];          # ERR_MDL_DUPLICATE_TENSOR on repeat; slab written immediately (streaming)
    $mtd:"finish"(self) -> Result[ModelArtifactInfo, MdlError];                           # writes trailers, index.vjson, renames .tmp files atomically (index last)
}

$cls: "ModelShardReader" {
    $static $method: "open"(str index_or_shard_path, LoadOptions opts) -> Result[ModelShardReader, MdlError];
    $mtd:"tensor_names"($self_ref) -> $list[str];
    $mtd:"read"($self_ref, &str name) -> Result[Tensor, MdlError];                        # ASYNC; opens the owning shard lazily
    $mtd:"shard_of"($self_ref, &str name) -> Option[str];
}
```

`finish` renames shard files first and the index file **last**, so a reader that finds an index always finds every shard it names.

## 3.5 Foreign-Format Bridge (import / export through `$std::model::bridge`)

Parsing of foreign containers is specified in [`std-file-external-store-formats-library.md`](../file/std-file-external-store-formats-library.md); this table is the **mapping from a parsed foreign store to Vetra artifacts**. All bridge functions are `ASYNC`, never execute foreign code, and fail with `ERR_MDL_FOREIGN_UNSUPPORTED` (unsupported opcode/operator/dtype) or `ERR_MDL_UNTRUSTED_CALLABLE` (pickle reduce of a non-allow-listed callable).

| Foreign format | Import | Export | Notes |
| :--- | :--- | :--- | :--- |
| safetensors (`.safetensors`, sharded index) | `from_safetensors` -> `.vts` | `to_safetensors` | JSON header (`dtype`, `shape`, `data_offsets`), `__metadata__` -> `custom_kv`; header size capped 100 MB; offsets must tile the buffer exactly (no gaps/overlaps), else `ERR_MDL_BAD_HEADER` |
| GGUF v2/v3 (`.gguf`, split `-0000N-of-0000M`) | `from_gguf` -> `.vts` + `custom_kv` (all typed KV: `u8..u64`,`i8..i64`,`f32`,`f64`,`bool`,`string`,`array`) | `to_gguf` (alignment `general.alignment`, default 32) | tokenizer KV preserved verbatim under `custom_kv["gguf.*"]`; K/IQ-quants map to codes in 3.4.3 |
| PyTorch `.pt`/`.pth`/`pytorch_model.bin` (zip + pickle) | `from_pt` (tensors only, allow-list: `torch._utils._rebuild_tensor_v2`, `collections.OrderedDict`, storages) | N-A | **no pickle VM**; `weights_only`-equivalent by construction; TorchScript archives (`.pt` with `code/`) and `.pt2` ExportedProgram -> `ERR_MDL_FOREIGN_UNSUPPORTED` (re-export via `export_vtg`) |
| NumPy `.npy` / `.npz` | `from_npz` | `to_npz` | `.npy` header dict parsed with a closed grammar (no `eval`); `object` dtype rejected |
| ONNX (`.onnx`, external-data `.onnx_data`) | `from_onnx` -> `.vtg` | `to_onnx` (opset 17..21) | custom-domain operators need an `OperatorRegistry`; external-data paths must stay inside the model directory |
| TensorFlow SavedModel / checkpoint bundle (`variables.index`/`.data-*`) | `from_tf_bundle` -> `.vts` | N-A | tensors only; the `GraphDef` is not interpreted (use `from_onnx` after `tf2onnx`) |
| Keras 3 `.keras` (zip: `config.json`, `model.weights.h5`) / legacy HDF5 | `from_keras_zip` | N-A | config -> `VtmMetadata.hyperparams`; HDF5 read through [`std-file-sqlite-hdf5-binary-library.md`](../file/std-file-sqlite-hdf5-binary-library.md) |
| TFLite flatbuffer (`.tflite`) | `from_tflite` -> `.vtg` (supported builtin ops only) | `to_tflite` for INT8/FP16 graphs | flatbuffer verifier runs first; offsets bounds-checked |
| OpenVINO IR (`.xml` + `.bin`), Core ML `.mlpackage`, TensorRT plan | `from_openvino_ir` | N-A | TensorRT plans are device-specific binaries: N-A |
| joblib / pickle (`.joblib`, `.pkl`) for scikit-learn | `from_joblib` (closed estimator allow-list) | N-A | numpy arrays via `NumpyArrayWrapper` allow-listed; arbitrary `__reduce__` -> `ERR_MDL_UNTRUSTED_CALLABLE` |
| skops (`.skops`, zip + `schema.json`, trusted-type list) | `from_skops` | `to_skops` | skops' trusted-types model is the same idea as `.vml` `estimator_registry_id` |
| XGBoost JSON/UBJSON, LightGBM text, CatBoost `.cbm`, Treelite | `from_xgboost`, `from_lightgbm`, `from_catboost`, `from_treelite` -> `.vml` tree slabs | `to_xgboost_json`, `to_lightgbm_text` | round-trip predictions equal within `1e-6` (`float32` leaf values exact) |
| PMML / ONNX-ML | `from_pmml` | N-A | schema-validated XML via `$std::$file::markup` (XXE locked) |
| HF `config.json` / `generation_config.json` / `tokenizer.json` | read as `custom_kv` text blobs | written back verbatim | not interpreted here |
| torch.distributed.checkpoint (DCP), Orbax, DeepSpeed ZeRO shards | `from_dcp_dir`, `from_orbax_dir` -> sharded `.vts` + resharding plan (`ReshardPlan`) | N-A | re-sharding to `pshard_topology` of the target |
| MLX `.npz`, Flax msgpack | via `from_npz`; `from_flax_msgpack` | N-A | |

```vetra
$struct: ReshardPlan { u32 src_tp; u32 src_pp; u32 dst_tp; u32 dst_pp; $dict[str, u8] split_axis_by_tensor; }

$fn:"from_safetensors"(&$list[str] paths, str out_vts, SaveOptions opts <- SaveOptions{}) -> Result[ModelArtifactInfo, MdlError];
$fn:"to_safetensors"(str vts_path, str out_dir, f64 shard_max_gb <- 5.0) -> Result[$list[str], MdlError];
$fn:"from_gguf"(&$list[str] paths, str out_vts, SaveOptions opts <- SaveOptions{}) -> Result[ModelArtifactInfo, MdlError];
$fn:"to_gguf"(str vts_path, str out_gguf, u32 version <- 3u, u32 alignment <- 32u) -> Result[ModelArtifactInfo, MdlError];
$fn:"from_pt"(str path, str out_vts, SaveOptions opts <- SaveOptions{}) -> Result[ModelArtifactInfo, MdlError];
$fn:"from_onnx"(str path, Option[&OperatorRegistry] registry <- None, str out_vtg, SaveOptions opts <- SaveOptions{}) -> Result[ModelArtifactInfo, MdlError];
$fn:"to_onnx"(str vtg_path, str out_onnx, u32 opset <- 21u) -> Result[ModelArtifactInfo, MdlError];
$fn:"from_joblib"(str path, str out_vml, SaveOptions opts <- SaveOptions{}) -> Result[ModelArtifactInfo, MdlError];
$fn:"from_npz"(str path, str out_vts) -> Result[ModelArtifactInfo, MdlError];
$fn:"to_npz"(str vts_path, str out_npz, bool compressed <- false) -> Result[ModelArtifactInfo, MdlError];
```

## 3.6 Lazy Loading, Tiering and Partial Reads

- `mmap_vts` maps the whole file read-only but faults pages on demand; `VtsView::get(name).to_tensor($vmem.$tier1_vram)` DMAs only that slab (one `io_uring` read per slab, `O_DIRECT`-class bypass of the page cache when `payload_len > tier2_dram_budget`).
- `VtsView::prefetch` issues the readahead for a layer group while the previous group computes, which is the intended pattern for **layer streaming** (70B+ weights on a 24 GB GPU): `tier5_storage -> tier2_dram (pinned) -> tier1_vram`, double-buffered, one `$handle` per layer.
- `vmem_tier_hint` in each entry is advisory: the loader uses it when the tier is provisioned, otherwise falls back one tier toward `$tier2_dram` and records the fallback in `LoadReport` (never silently fails, never errors for a hint).
- Encrypted or compressed artifacts cannot be mapped zero-copy (Section 5.3 item 10): the loader decrypts/decompresses **slab by slab** into the destination tier so peak extra RAM is one slab, not the file.
- Big-endian hosts take the byte-swap path (Section 5.3 item 5); `is_zero_copy = false` is observable on every `TensorView`.

## 3.7 Versioning, Compatibility and Determinism

| Rule | Definition |
| :--- | :--- |
| `format_ver` | `0xMMmm`; **major** change = incompatible (rejected, `ERR_MDL_VERSION_UNSUPPORTED`), **minor** change = additive (new optional sections / `custom_kv` keys) |
| Required sections | bit0 of `sec_flags`; a reader that does not know a required section id refuses the whole file (never partial load) |
| Forward round-trip | unknown optional sections and unknown `custom_kv` keys are preserved byte-for-byte on re-save |
| Deterministic writes | sorted tensor names, zero padding, no timestamps unless `embed_time`, `compress` frames written with fixed level and no dictionary id, so equal inputs give identical bytes (`sha256(a) == sha256(b)`) |
| Time/PRNG | no wall-clock or RNG is read by any writer; AEAD nonces come from the key service (`$std::crypto`), which is the single non-deterministic input and is excluded from the golden-file test by using `aead = None` |
| Hash domains | payload digest is `SHA-256`; `header_crc32c` is CRC32C (Castagnoli); the Merkle root of `.vgr`/`.vtr` is `SHA-256` over 4 KiB leaves |

```vetra
$import: { $std::model; $std::model::bridge; }

$fn:"convert_hf_checkpoint"(str hf_dir) -> Result[ModelArtifactInfo, MdlError] {
    $var: $list[str] shards <- list_files(hf_dir, "model-*.safetensors")?;
    $var: SaveOptions opts <- SaveOptions { compress: CompressCodec::None, shard_max_gb: 4.0, embed_time: false };
    $var: ModelArtifactInfo info <- from_safetensors(&shards, "out/model.vts", opts)?;
    verify_model_integrity("out/model.vts", true)?;
    $ret Ok(info);
}

$test: "model_safetensors_round_trip_is_byte_identical_tensors" {
    $var: ModelArtifactInfo a <- from_safetensors(&["fixtures/tiny.safetensors"], "tmp/a.vts", SaveOptions{})?;
    $var: $list[str] back <- to_safetensors("tmp/a.vts", "tmp/rt", 5.0)?;
    $var: ModelArtifactInfo b <- from_safetensors(&back, "tmp/b.vts", SaveOptions{})?;
    assert_eq(a.payload_sha256, b.payload_sha256);          # payload digest independent of container
}

$bench: "model_mmap_vts_first_touch_70gb"(iterations: 3, warmup: 1) {
    $var: VtsView v <- mmap_vts("big/llama70b.vts", LoadOptions{})?;
    black_box(v.get("model.layers.0.attn.q_proj.weight").unwrap().as_span_u8()[0]);
}
```

> **PENDING CONVENTION (R2-E3-02)**: the `$vmem_tier` parameter type and the `$vmem.$tierN_*` value spelling are used here as in the rest of this document (`vmem_tier: $vmem.$tier2_dram`); the conventions define the tiers and aliases (containers-and-constants) but no first-class type name for "a tier value". Proposed: `$tier` as the type of `$vmem.$tier*` constants.

---

# 4. ERRORS (`MdlError`, `@error_band("E8870..E8889")`)

The former numbered ids `ERR_MDL_001`..`ERR_MDL_024` were symbolic ordinal names (registry §8.9: names, not numbers). They are now the **legacy-id column** below; the enum members carry descriptive names and absolute registry codes in the `E8600`-`E8899` file-format/serialization block of [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E8870..E8889")
$enum: MdlError : u16 {
    ERR_MDL_BAD_HEADER          = 8870,   # legacy ERR_MDL_001: bad magic, truncated header, malformed metadata/offsets
    ERR_MDL_INTEGRITY           = 8871,   # legacy ERR_MDL_002: header_crc32c / slab CRC / payload SHA-256 mismatch, truncated payload
    ERR_MDL_ALIGNMENT           = 8872,   # legacy ERR_MDL_004: payload_offset not page-aligned for zero-copy mmap
    ERR_MDL_AEAD_TAG            = 8873,   # legacy ERR_MDL_006: AEAD authentication tag mismatch
    ERR_MDL_UNTRUSTED_CALLABLE  = 8874,   # legacy ERR_MDL_007: unregistered/arbitrary callable in .vml / foreign pickle
    ERR_MDL_BASE_MISMATCH       = 8875,   # legacy ERR_MDL_009: .vtd base_origin_sha256 != target
    ERR_MDL_NON_STATIC_CAPTURE  = 8876,   # legacy ERR_MDL_012: non-$static container captured by .vpl ($ppl)
    ERR_MDL_STATE_SCHEMA        = 8877,   # legacy ERR_MDL_015: .vsm $state_* schema mismatch / missing $current_state
    ERR_MDL_GRAPH_VERIFY        = 8878,   # legacy ERR_MDL_018: .vgr/.vtr Merkle root failure or truncated CSR row_ptr
    ERR_MDL_SHARD_INDEX         = 8879,   # legacy ERR_MDL_021: missing shard / corrupted or unsafe model.vts.index.vjson
    ERR_MDL_DUPLICATE_TENSOR    = 8880,   # new: duplicate tensor name inside a shard (was folded into 021)
    ERR_MDL_TRANSFER            = 8881,   # legacy ERR_MDL_024: QUIC/RDMA stream aborted or remote checksum mismatch
    ERR_MDL_VERSION_UNSUPPORTED = 8882,   # new: higher major format_ver or unknown required section
    ERR_MDL_KEY_UNAVAILABLE     = 8883,   # new: AEAD requested/needed but key_id missing or key service refused
    ERR_MDL_DTYPE_UNSUPPORTED   = 8884,   # new: unknown dtype_code in a required section
    ERR_MDL_FOREIGN_UNSUPPORTED = 8885,   # new: foreign opcode/operator/dtype/layout not representable
    ERR_MDL_SHAPE_MISMATCH      = 8886,   # new: apply_vtd / load into module with different shape or rank
    ERR_MDL_RESOURCE_LIMIT      = 8887,   # new: decompression-bomb, header-size, depth or section-count limit exceeded
    ERR_MDL_IO                  = 8888,   # new: underlying file/network error (errno carried in the error payload)
    ERR_MDL_CANCELLED           = 8889    # new: operation cancelled through its $handle
}

$fn:"mdl_legacy_id"(MdlError e) -> Option[str];     # "ERR_MDL_001".."ERR_MDL_024" for members that had one, None for new members
```

| Variant | Legacy id | Condition | Raised by |
| :--- | :--- | :--- | :--- |
| `ERR_MDL_BAD_HEADER` | `ERR_MDL_001` | invalid `VetraArtifactHeader` magic, unsupported header layout, offsets beyond file length | every `load_*`, `mmap_*`, `inspect_artifact` |
| `ERR_MDL_INTEGRITY` | `ERR_MDL_002` | `header_crc32c`, slab CRC32C, or payload `SHA-256` verification failure; truncated payload | `verify_model_integrity`, `load_*` |
| `ERR_MDL_ALIGNMENT` | `ERR_MDL_004` | `payload_offset` not 4 KiB page-aligned for zero-copy `mmap` | `mmap_*` |
| `ERR_MDL_AEAD_TAG` | `ERR_MDL_006` | `AEAD` authentication tag mismatch on encrypted `.vckpt` / `.vtm` / `.vpl` | `load_vckpt`, `load_vtm`, `load_pipeline` |
| `ERR_MDL_UNTRUSTED_CALLABLE` | `ERR_MDL_007` | unregistered or arbitrary callable rejected in `.vml` load or foreign pickle | `load_vml`, `from_pt`, `from_joblib` |
| `ERR_MDL_BASE_MISMATCH` | `ERR_MDL_009` | `.vtd` `base_origin_sha256` mismatch against target `.vts` / `.vtm` model | `apply_vtd` |
| `ERR_MDL_NON_STATIC_CAPTURE` | `ERR_MDL_012` | `.vpl` capture violation: non-`$static` container inside `$ppl` (`ERR_PPL_NON_STATIC_CONTAINER`) | `save_pipeline` |
| `ERR_MDL_STATE_SCHEMA` | `ERR_MDL_015` | `.vsm` `$struct: $state_*` schema mismatch or missing `$current_state` | `load_stmac` |
| `ERR_MDL_GRAPH_VERIFY` | `ERR_MDL_018` | `.vgr` / `.vtr` Merkle root verification failure or truncated CSR `row_ptr` | `load_graph`, `mmap_graph`, `load_tree` |
| `ERR_MDL_SHARD_INDEX` | `ERR_MDL_021` | sharded `.vts` missing shard file, corrupted/unsafe `model.vts.index.vjson` | `load_vts`, `mmap_vts`, `ModelShardReader` |
| `ERR_MDL_DUPLICATE_TENSOR` | - | duplicate tensor name within one shard (index must also be unique across shards) | `save_vts` |
| `ERR_MDL_TRANSFER` | `ERR_MDL_024` | `transfer_artifact` QUIC/RDMA stream aborted or remote checksum mismatch | `transfer_artifact` |
| `ERR_MDL_VERSION_UNSUPPORTED` | - | higher *major* `format_ver`, or unknown section with `required` flag | all loaders |
| `ERR_MDL_KEY_UNAVAILABLE` | - | AEAD key id absent, revoked or key service unreachable | `save_vckpt`, `load_*` of encrypted artifacts |
| `ERR_MDL_DTYPE_UNSUPPORTED` | - | `dtype_code` not in Section 3.4.3 and section is required | `load_vts`, `mmap_vts`, bridges |
| `ERR_MDL_FOREIGN_UNSUPPORTED` | - | foreign operator / opcode / layout cannot be represented (Section 3.5) | `from_*` bridges |
| `ERR_MDL_SHAPE_MISMATCH` | - | delta/adapter shape or rank differs from base tensor | `apply_vtd`, `merge_vtd`, `load_vtm` into a bound module |
| `ERR_MDL_RESOURCE_LIMIT` | - | `max_expansion_ratio`, header/JSON size cap, nesting depth or section-count cap hit | all loaders |
| `ERR_MDL_IO` | - | file/network error from the I/O driver | all |
| `ERR_MDL_CANCELLED` | - | `$handle` cancelled by the caller | all `*_async` |

> **Convention (`ERR-RANGE`)**: `MdlError` carries `@error_band("E8870..E8889")`, claimed in `band-claims.txt` (label `E3`). The file-format block `E8600`-`E8899` of the registry is "packed slots"; `E8820..E8859` is `SerializeErrorKind` (std-serialization), `E8860..E8869` is `CompressError` (std-compress) and `E8870..E8889` is this library. Registry row for §8.12 pending (post-pass).


```vetra
$export: {
    VetraArtifactHeader, VtsMetadata, VtsTensorEntry, VtmMetadata, VmlMetadata,
    VtgMetadata, VckptMetadata, VtdMetadata, VplMetadata, VgrMetadata, VsmMetadata,
    save_vts, load_vts, mmap_vts, save_vtm, load_vtm, save_vml, load_vml,
    export_vtg, load_vtg, save_vckpt, load_vckpt, save_vtd, apply_vtd,
    save_pipeline, load_pipeline, mmap_pipeline,
    save_graph, load_graph, mmap_graph, save_tree, load_tree,
    save_stmac, load_stmac, transfer_artifact, verify_model_integrity, inspect_artifact,
    load_vts_filtered, merge_vtd, ArtifactKind, CompressCodec, AeadAlg, EccMode, SaveOptions, LoadOptions,
    TensorView, VtsView, ModelArtifactInfo, TransferOptions, TransferReport, ReshardPlan, MdlError, mdl_legacy_id,
    to_safetensors, from_gguf, to_gguf, to_onnx, from_npz, to_npz, from_tf_bundle, from_keras_zip, from_tflite,
    from_openvino_ir, from_skops, to_skops, from_xgboost, from_lightgbm, from_catboost, from_treelite,
    from_pmml, from_dcp_dir, from_orbax_dir, from_flax_msgpack, to_xgboost_json, to_lightgbm_text, to_tflite,
    ModelShardWriter, ModelShardReader,
    from_safetensors, from_pt, from_joblib, from_onnx,
    model_serialize_fsm, $state_mdl_validating, $state_mdl_packing, $state_mdl_compressing,
    $state_mdl_encrypting, $state_mdl_sealed, $state_mdl_loading, $state_mdl_transferring, $state_mdl_failed
}
```


---

# 5. REFERENCE ADDENDUM: API CONTRACTS, PARITY MAP, EDGE CASES & TEST GUIDANCE

## 5.1 Cross-Language Parity Map (what each ecosystem offers → Vetra `$std::model`)

| Capability | C / C++ | Python | Rust | Java | Vetra `$std::model` |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Raw tensor blob + header | `fwrite` / `std::ofstream` + hand-rolled struct | `numpy.save`, `safetensors.torch.save_file` | `safetensors` crate, `memmap2` | `java.nio.MappedByteBuffer` | `save_vts` / `mmap_vts` (64-byte header, 4 KiB-aligned payload) |
| Full model pickle | n/a (cereal / Boost.Serialization) | `pickle`, `torch.save`, `joblib.dump` | `serde` + `bincode` | `java.io.ObjectOutputStream` | `save_vtm` / `save_vml` — **no opcode execution on load** (`ERR_MDL_UNTRUSTED_CALLABLE`) |
| Streaming checksum | `crc32c` intrinsics, OpenSSL `SHA256_*` | `hashlib`, `zlib.crc32` | `crc32c`, `sha2` crates | `java.util.zip.CRC32C`, `MessageDigest` | header `CRC32C` + payload `SHA-256` + optional `SECDED` (`verify_model_integrity`) |
| Authenticated encryption | libsodium / OpenSSL EVP | `cryptography.hazmat` | `aes-gcm`, `chacha20poly1305` | `javax.crypto.Cipher` (`AES/GCM`) | header `flags[3:2]` AEAD selector; `ERR_MDL_AEAD_TAG` on tag mismatch |
| Sharded checkpoints | manual | `model-0000x-of-N.safetensors` + index json | manual | manual | `ModelShardWriter` / `ModelShardReader` + `model.vts.index.vjson` |
| Foreign-format import | none | `onnx.load`, `torch.load`, `joblib.load` | `tract-onnx`, `tch` | `onnxruntime-java` | `from_safetensors`, `from_pt`, `from_joblib`, `from_onnx` (sandboxed, see 5.4) |
| Quantized LLM container | `llama.cpp` `gguf` writer (C) | `gguf` package, `llama-cpp-python` | `candle` gguf | `jllama` | `from_gguf` / `to_gguf` + `q*_0`/`q*_k`/`iq*` dtype codes (3.4.3) |
| Trusted-type persistence | n/a | `skops.io` (trusted types) | n/a | n/a | `.vml` registry id + `from_skops`/`to_skops` |
| Distributed checkpoint | MPI-IO collective | `torch.distributed.checkpoint`, Orbax | n/a | n/a | sharded `.vts` + `ReshardPlan` (`from_dcp_dir`, `from_orbax_dir`) |
| Dtype zoo | `_Float16`, `__bf16` | `ml_dtypes`, `torch.float8_*` | `half`, `float8` | n/a | `dtype_code` table 3.4.3 (bf16, E4M3, E5M2, E2M1, packed int4, block quants) |

## 5.2 Per-Function Contract Matrix

| Function | Complexity | Ownership / Memory | Thread-safety | Errors |
| :--- | :--- | :--- | :--- | :--- |
| `save_vts(params, path, opts)` | `O(total_bytes)`, one sequential pass, page-aligned writes | Borrows tensors (`&`); never copies slabs above `$tier2_dram` staging window | Safe concurrently on **distinct** paths; same path ⇒ serialized by an advisory file lock | `ERR_MDL_DUPLICATE_TENSOR`, `ERR_MDL_SHARD_INDEX`, `ERR_MDL_INTEGRITY` |
| `mmap_vts(path, vmem_tier)` | `O(tensor_count)` header parse; payload faulted lazily | Returns a read-only view that **owns the mapping**; dropping the view unmaps | Shared immutable view: any number of readers | `ERR_MDL_BAD_HEADER`, `ERR_MDL_ALIGNMENT`, `ERR_MDL_SHARD_INDEX` |
| `save_vtm` / `load_vtm` | `O(total_bytes)` | `load_vtm` returns owned module; `$param` slabs may alias an mmap if `zero_copy: true` | Not thread-safe on the same module being trained; snapshot via `$ckpt` first | `ERR_MDL_BAD_HEADER`, `ERR_MDL_AEAD_TAG` |
| `save_vml` / `load_vml[T]` | `O(nodes + coefficients)` | Owned result; type tag `T` verified against `estimator_registry_id` | Safe on distinct artifacts | `ERR_MDL_UNTRUSTED_CALLABLE`, `ERR_MDL_INTEGRITY` |
| `export_vtg` / `load_vtg` | `O(graph + weights)` | Kernel cache section is optional and ISA-filtered | Safe | `ERR_MDL_BAD_HEADER`, `ERR_MDL_INTEGRITY` |
| `save_vckpt` / `load_vckpt` | `O(live_pages)` after pre-trim | Key material is wrapped in `Zeroizing`; plaintext pages zeroed after seal | Single writer per `task_namespace_id` | `ERR_MDL_AEAD_TAG`, `ERR_MDL_INTEGRITY` |
| `save_vtd` / `apply_vtd` | `O(rank·(m+n))` per target layer | `apply_vtd` mutates the base in place only after hash verification | Not safe concurrently with inference on the same base | `ERR_MDL_BASE_MISMATCH` |
| `save_pipeline` / `load_pipeline` / `mmap_pipeline` | `O(stages + static captures)` | Static captures are owned by the restored `$ppl` | Restored pipeline is a fresh RCU epoch | `ERR_MDL_NON_STATIC_CAPTURE` |
| `save_graph` / `mmap_graph` / `save_tree` / `load_tree` | `O(V+E)`; mmap `O(1)` | mmap view is read-only | Shared immutable | `ERR_MDL_GRAPH_VERIFY` |
| `save_stmac` / `load_stmac[T]` | `O(states + live payload)` | Owned FSM; history ring optional | Not safe while FSM is stepping | `ERR_MDL_STATE_SCHEMA` |
| `transfer_artifact(src, uri)` | `O(bytes)` streaming, resumable by offset | Does not load the artifact into memory | One transfer per `(src, uri)` pair | `ERR_MDL_TRANSFER` |
| `verify_model_integrity(path)` | `O(bytes)` hashing | Read-only | Safe | `ERR_MDL_INTEGRITY`, `ERR_MDL_AEAD_TAG` |
| `inspect_artifact(path)` | `O(1)` in payload size (64 B + metadata + directory) | Read-only, never maps payload | Safe on untrusted input | `ERR_MDL_BAD_HEADER`, `ERR_MDL_RESOURCE_LIMIT` |
| `load_vts_filtered(path, names)` | `O(sum selected slabs)` + `O(log n)` per lookup | Owned tensors in `opts.tier` | Safe | `ERR_MDL_SHARD_INDEX`, `ERR_MDL_INTEGRITY` |
| `merge_vtd(deltas, weights, out)` | `O(sum rank·(m+n))`, streaming per target layer | Writes new artifact; inputs read-only | Safe on distinct `out` | `ERR_MDL_BASE_MISMATCH`, `ERR_MDL_SHAPE_MISMATCH` |
| `from_safetensors` / `to_safetensors` | `O(bytes)`, one sequential pass | Streams slab by slab; peak RAM = one slab | Safe on distinct outputs | `ERR_MDL_BAD_HEADER`, `ERR_MDL_DTYPE_UNSUPPORTED` |
| `from_gguf` / `to_gguf` | `O(bytes)` | Streams; `custom_kv` held in memory (<= 256 MiB cap) | Safe | `ERR_MDL_FOREIGN_UNSUPPORTED`, `ERR_MDL_RESOURCE_LIMIT` |
| `from_onnx` / `to_onnx` | `O(nodes + weights)` | Weights streamed from external data | Safe | `ERR_MDL_FOREIGN_UNSUPPORTED` |
| `from_pt` / `from_joblib` | `O(bytes)` allow-list opcode scan | No VM; tensors streamed | Safe | `ERR_MDL_UNTRUSTED_CALLABLE`, `ERR_MDL_FOREIGN_UNSUPPORTED` |

## 5.3 Edge Cases & Normative Behavior

1. **Empty containers**: `save_vts` of zero tensors is legal; `tensor_count = 0`, `payload_len = 0`, and `payload_offset` is still 4 KiB aligned (points at end-of-file rounded up). `mmap_vts` of such a file returns an empty view, never an error.
2. **Zero-length tensors** (`shape` contains `0`) occupy `data_nbytes = 0`, keep their `VtsTensorEntry`, and are skipped by the slab CRC.
3. **`ndim > 8`** is rejected at save time (`shape[8]` is fixed-stride); the caller must reshape or flatten first.
4. **Duplicate tensor names** in one `.vts` shard fail at save time with `ERR_MDL_DUPLICATE_TENSOR`; across shards the index file is authoritative and must also be unique.
5. **Endianness**: every multi-byte field is little-endian. On big-endian hosts `mmap_vts` returns a *byte-swapped copy* rather than a zero-copy view and sets the view's `is_zero_copy` to `false`.
6. **Truncated file**: any read whose `payload_offset + payload_len` exceeds file length yields `ERR_MDL_BAD_HEADER` (header) or `ERR_MDL_INTEGRITY` (payload), never a partial load.
7. **Unknown `format_ver`**: a higher *major* is rejected; a higher *minor* is accepted and unknown trailing metadata keys in `custom_kv` are preserved verbatim on re-save (forward-compatible round trip).
8. **Atomic publish**: writers emit `<path>.tmp`, `fsync`, then rename; a crash never leaves a half-written file at the final name.
9. **Decompression bombs**: `load_*` bounds decompressed size by `header.payload_len × max_expansion_ratio` (default `64`); exceeding it fails with `ERR_MDL_RESOURCE_LIMIT`.
10. **Encrypted artifacts and `mmap`**: `mmap_*` of an AEAD artifact is refused for zero-copy; the loader decrypts into `$vmem` pages and returns an owned view.
11. **Path safety**: shard names in an index, zip members in `.keras`/`.skops`/`.pt` and `external_data` locations are resolved against the artifact directory; absolute paths, `..` components and symlinks that escape the root fail (`ERR_MDL_SHARD_INDEX` for indexes, `ERR_MDL_FOREIGN_UNSUPPORTED` for foreign archives): the zip-slip class of bugs is closed by construction.
12. **Resource caps** (all `ERR_MDL_RESOURCE_LIMIT`): metadata section <= 256 MiB, section count <= 4096, `ndim <= 8`, JSON nesting depth <= 8, GGUF KV count <= 1,000,000, string length <= 64 MiB, safetensors header <= 100 MB, decompression ratio `max_expansion_ratio` (default 64).
13. **Overlapping/gapped slabs**: a `.vts` whose `data_rel_offset/data_nbytes` ranges overlap, leave gaps larger than alignment padding, or exceed `payload_len` is rejected as `ERR_MDL_BAD_HEADER` even if every CRC matches (prevents aliasing attacks where two names share bytes).
14. **Non-finite values**: tensors are stored as-is (NaN payloads, `-0.0` preserved bit-exactly); `verify_model_integrity` never normalizes floats.
15. **Cancellation**: dropping or cancelling a `$handle` of `save_*` removes `<path>.tmp` (never publishes) and returns `ERR_MDL_CANCELLED`; `transfer_artifact` keeps the remote partial for `resume`.
16. **Key hygiene**: AEAD keys are fetched by `key_id` from the `$std::crypto` key service, wrapped in `Zeroizing`, and zeroized after the last slab; keys never appear in metadata or error payloads.

## 5.4 Foreign-Format Import Safety

`from_pt` and `from_joblib` never run a pickle VM. They parse the container, accept only the closed set of tensor/array reconstruction opcodes defined by the bridge allow-list, and reject everything else with `ERR_MDL_UNTRUSTED_CALLABLE`. `from_onnx` validates the graph, converts supported operators into `.vtg` VIR, and fails on custom-domain operators unless the caller supplies an explicit `OperatorRegistry`.

## 5.5 Worked Example — Verify, Shard, Apply Adapter, Round-Trip

```vetra
$import: { $std::model; $std::dl; }

$fn: publish_and_restore() -> Result[void, MdlError] {
    $var: $arr[$param] weights <- build_model().named_parameters();

    # 1. Write a sharded .vts, then verify every shard before publishing.
    $std::model::save_vts(weights, "out/base.vts", SaveOptions { shard_max_gb: 2.0 })?;
    $std::model::verify_model_integrity("out/base.vts", true)?;

    # 2. Apply a LoRA delta; `ERR_MDL_BASE_MISMATCH` is raised if the base hash differs.
    $std::model::apply_vtd("out/base.vts", "out/support_bot.vtd", None)?;

    # 3. Read back through a zero-copy view and compare logical shapes.
    $var: view <- $std::model::mmap_vts("out/base.vts", LoadOptions { tier: $vmem.$tier2_dram })?;
    assert_eq(view.tensor_count(), weights.len());
    $ret Ok(());
}

$test: "model_format_roundtrip_detects_bitflip" {
    $var: $arr[u8] bytes <- read_all("out/base.vts")?;
    bytes[bytes.len() - 1u] <- bytes[bytes.len() - 1u] ^ 0x01u8;      # flip one payload bit
    write_all("out/corrupt.vts", bytes)?;
    $match: $std::model::verify_model_integrity("out/corrupt.vts", true) {
        Err(e) => assert_eq(e, MdlError::ERR_MDL_INTEGRITY),
        Ok(_)  => $fail("bit flip was not detected"),
    }
}
```

## 5.6 Test & Benchmark Guidance

- **Golden files**: keep one minimal artifact per format under `tests/golden/` and assert byte-identical output from `save_*` (writers are deterministic: sorted tensor names, zeroed padding, no timestamps unless `embed_time: true`).
- **Fuzzing**: mutate each header byte and each metadata length; the only permitted outcomes are `ERR_MDL_BAD_HEADER`, `ERR_MDL_INTEGRITY`, or `ERR_MDL_ALIGNMENT`—never a crash or an out-of-bounds read.
- **Benchmarks**: report `GB/s` for `save_vts`, `mmap_vts` first-touch latency, and `verify_model_integrity` throughput on cold and warm page cache; compare Zstd levels against `LZ4` at equal payload.
## 5.7 Not Provided (parity table)

| Upstream capability | Reason |
| :--- | :--- |
| `pickle` / `torch.load(weights_only=False)` / `joblib.load` of arbitrary objects | arbitrary code execution on load is forbidden; closed-registry `.vml` instead |
| `torch.jit.save` / TorchScript archives, `torch.export` `.pt2` | executable graph archives from a foreign VM; re-export through `export_vtg` |
| TensorRT engine plans, Core ML compiled models | device/driver-specific binaries, not portable weights |
| `cloudpickle`/`dill` lambdas | closures are not serializable data; use `.vpl` with `$static` captures |
| Java `Serializable` object streams | same reason as pickle |
| HDF5 as the *native* container | HDF5 is import-only (Keras legacy); native format is the 64-byte-header container |

## 5.8 Additional Test Matrix

- **Cross-format conformance**: for each bridge, import a fixture produced by the upstream tool (HF `safetensors`, llama.cpp `gguf`, `onnx` `export`), export back, and compare **tensor bytes** (not container bytes).
- **Hostile inputs**: truncated at every offset, header lengths of `0`, `2^63`, `u64::MAX`, overlapping slabs, duplicate names, zip-slip names, pickle with `os.system` reduce, safetensors with gaps; all must produce the typed error, never a panic or OOB read (run under the fuzzer harness of [`testing-and-benchmarking.md`](../../engines/testing-and-benchmarking.md)).
- **Endianness matrix**: generate on little-endian, load on a big-endian QEMU target; `is_zero_copy` must be `false` and values equal.
- **Determinism**: `save_vts` twice with `embed_time <- false`, `aead <- None` => identical bytes; with `compress <- Zstd` identical bytes for identical `zstd_level`.

- **Cross-links**: [`std-quantization-compression-library.md`](std-quantization-compression-library.md) (packed slabs), [`std-dl-library.md`](std-dl-library.md) (`$param`/`$pbuf`/`$preg`), [`std-flowchart-library.md`](../graphics-flow/std-flowchart-library.md) (`.vpl`).

> **Convention (`GAP-ML-03`)**: `$test` assertion helpers (`assert_eq`, `assert_ne`, `assert_true`, `assert_false`, `$fail`) and `$match` test-arm semantics are normatively specified in [`testing-and-benchmarking.md`](../../engines/testing-and-benchmarking.md).
