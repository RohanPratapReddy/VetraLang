# VETRA NATIVE MODEL, PIPELINE (`$pl`/`$ppl`/`$flowchart`), GRAPH/TREE & `$stmac` FORMAT & SERIALIZATION LIBRARY ($std::model)

- **NOTE**: This specification defines **`std-model`** (`$std::model` / `$std::model::io` / `$std::model::bridge`, registered in `$default` scope), Vetra's native, memory-safe, zero-copy, `$vmem`-backed binary storage, transfer, and access standard for:
  1. **ML / DL / Hybrid Models & Weights**: `.vts` (Tensor Safe), `.vtm` (Trained Model), `.vml` (ML Artifact), `.vtg` (Traced Graph), `.vckpt` (Checkpoint), `.vtd` (`Origin ± Delta` LoRA/PEFT).
  2. **Pipeline Containers (`$pl`, `$ppl`, & Complex `$flowchart`-Compiled Pipelines)**: **`.vpl`**.
  3. **Graphs & Trees (`$graph`, `$trees`)**: **`.vgr` / `.vtr`** (bridging [`std-graph-tree-library.md`](../graphs/std-graph-tree-library.md)).
  4. **State Machines (`$stmac` & `$struct: $state_*` Payloads)**: **`.vsm`**.
- **NOTE**: Unlike legacy formats (`.pkl`/`.joblib`/`.pt` pickle streams), **all Vetra native formats strictly forbid arbitrary bytecode/opcode execution on load**. Every file is schema-validated, 64-byte / 4 KiB page-aligned for zero-copy `$vmem` `mmap` / `io_uring`, checksummed (`CRC32C` + `SHA-256` + optional `SECDED`), and optionally `AEAD`-encrypted (`AES-256-GCM` / `XChaCha20-Poly1305`). For general-purpose Vetra object graph serialization (`.vobj`), VM/bytecode marshaling (`.vmar`), zero-copy relocatable arenas (`.vzbuf`), and wire codecs (`VBW`/CBOR/MsgPack/Protobuf), see [`std-serialization-and-marshal-library.md`](../core/std-serialization-and-marshal-library.md) (`$std::serialize` / `$std::marshal`). For exhaustive external store support (`.pt`/`.pth`, sharded `.safetensors`, `.joblib`, `.gguf`, `.onnx`, `.keras`/`.tflite`, `.pb`/`.avro`), see [`std-file-external-store-formats-library.md`](../file/std-file-external-store-formats-library.md) (`$std:$file:stores`). For inline polyglot language blocks inside `.vtra` accessing these stores directly via `$vmem`/`DLPack`, see [`translational-engine.md`](../../engines/translational-engine.md).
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
  - `model_id` (`string`), `vetra_abi` (`string`), `vmem_tier_hint` (`uint8`: `$tier1_vram`..`$tier5_storage`), `tensor_count` (`uint64`), `shard_index` (`uint32`), `shard_total` (`uint32`), `custom_kv` (`Dict[string, string]`).
  - Followed by `tensor_count` fixed-stride `VtsTensorEntry` records (`name`, `dtype_code` covering `float4-2e1m`, `float8-3e4m`, `float8-4e3m`, `float16`, `bfloat16`, `float32`, `float64`, `int4`, `int8`, `int16`, `int32`, `int64`, `q4_k`, `q8_0`, `ndim`, `shape[8]`, `data_rel_offset`, `data_nbytes`, `vmem_tier_hint`, `slab_crc32c`).
- **Data Storage**: Contiguous **64-byte / 4 KiB aligned** raw little-endian tensor slabs starting at `payload_offset`. Supports zero-copy `mmap_vts()` directly into `$vmem.$tier1_vram` / `$tier2_dram` via `io_uring` `SQPOLL`. Sharded large models (70B–1T+) emit `model-00001-of-N.vts` + `model.vts.index.vjson`.

## 2.2 `.vtm` — Vetra Trained Model (Equivalent to `.pt` / `.pth` / `.h5` / `.keras`)
- **Purpose**: Complete deep learning checkpoint/artifact storing architecture + weights + optimizer + scaler + sampler state.
- **Metadata Section (`VtmMetadata`)**:
  - `module_fqn` (`string`: e.g., `HybridMoETransformerLM`, `KerasModel`, `Sequential`), `hyperparams` (`Dict[string, Any]`), `pshard_topology` (`tp_degree`, `pp_stages`, `dp_size`, `fsdp_wrap`), `optimizer_kind` (`AdamW`, `Muon`, `SophiaG`, `SAMOptimizer`, `SGD`), `grad_scaler_state` (`scale: float64`, `growth_tracker: int64`), `epoch_cursor` (`uint64`).
- **Data Storage (Chunked Binary Sections)**:
  - `[SEC_PPL_GRAPH]`: Serialized `$ppl` / `$parampipeline` topological IR and layer connectivity.
  - `[SEC_PARAMS]`: 4 KiB-aligned `$param` & `$pbuf` weight slabs (identical alignment to `.vts` for zero-copy tensor mapping).
  - `[SEC_OPTIM]`: Optimizer state `$preg` moment tensors ($m_t, v_t, h_t$) keyed by parameter ID.
  - `[SEC_RNG]`: Philox / Threefry PRNG counter seeds and `EpochResumeSampler` state.

## 2.3 `.vml` — Vetra ML Artifact (Equivalent to `.pkl` / `.joblib`)
- **Purpose**: Schema-validated, exploit-free binary store for all [`$std::ml`](std-ml-library.md) & `HybridMlDlPipeline` estimators.
- **Metadata Section (`VmlMetadata`)**:
  - `estimator_registry_id` (`string`, must exist in closed `$std::ml` registry — rejects arbitrary callables with `ERR_MDL_007`), `vml_schema_ver` (`uint32`), `n_features_in` (`uint64`), `feature_names` (`List[string]`), `classes` (`List[Any]`), `is_fitted` (`bool`), `hybrid_lanes` (`ml::*`, `dl::*`, `bridge::*`).
- **Data Storage**: Columnar Structure-of-Arrays (`SoA`) tables and native `$tree` / `$trees` / `$graph` / `$stmac` container slabs (`[SEC_TREE_NODES]` / `[SEC_ROW_PTR]` / `[SEC_ACTIVE_STATE]`) for `DecisionTree*` / `RandomForest*` / `HistGradientBoosting*` / `Birch` / `NearestNeighbors` / `LabelPropagation`, `StandardScaler` mean/scale arrays, `PCA` singular vectors, and `ColumnTransformer` routing specs — compressed via `LZ4`/`Zstd` + `Origin ± Delta`.

## 2.4 `.vtg` — Vetra Traced Graph (Equivalent to `.onnx` / `.tflite` / `SavedModel`)
- **Purpose**: Compiled, portable AOT/edge inference graph + quantized weights.
- **Metadata Section (`VtgMetadata`)**:
  - `target_isas` (`List[string]`: `x86_64`, `aarch64`, `nvptx64`, `spirv64`, `vetra-mpu-v1`), `quant_recipe` (`PTQ`, `QAT`, `PT2E`, per-channel `scale`/`zero_point`), `input_specs` & `output_specs` (`name`, `dtype`, `dynamic_axes`).
- **Data Storage**: `[SEC_VIR_GRAPH]` (lowered Vetra SSA VIR / FX graph opcodes) + `[SEC_CONST_WEIGHTS]` (packed quantized `INT4`/`FP8`/`FP4`/`INT8` slabs from [`$std::quant`](std-quantization-compression-library.md)) + `[SEC_KERNEL_CACHE]` (optional pre-compiled PTX/SPIR-V/x86/ARM64 kernels).

## 2.5 `.vckpt` — Vetra Training Checkpoint (Cold Archival Export of `E8314`)
- **Purpose**: Portable, lossless hypercompressed, backend-AEAD-encrypted execution & training snapshot bridging `$boot_hot_ckpt_zone` (`E8314`).
- **Metadata Section (`VckptMetadata`)**:
  - `task_namespace_id` (`uint64`), `slot_epoch` (`uint64`), `ttl_seconds` (`uint64`: `1800..604800`, i.e., `30m..7d`), `src_arch` (`x86_64` | `aarch64`), `device_topology` (`gpus`, `mpus`, `vram_bytes`), `aead_alg` (`AES-256-GCM` | `XChaCha20-Poly1305`), `key_id` (`uint64`), `nonce[24]`.
- **Data Storage**: 4-stage lossless hypercompressed (`stack-pointer pre-trim -> zero-RLE -> Origin±Delta -> byte-shuffle + Zstd/FSE`) then AEAD-encrypted payload containing VM frames, `$stmac` states, `$tc` queues, `$process` descriptors, `$vmem` pages, and `DataLoader` offsets.

## 2.6 `.vtd` — Vetra Tensor Delta / LoRA Adapter (`Origin ± Delta`)
- **Purpose**: Compact fine-tuning / PEFT adapter relative to a base `.vts` or `.vtm` model.
- **Metadata Section (`VtdMetadata`)**:
  - `base_origin_sha256[32]`, `adapter_kind` (`LoRA`, `DoRA`, `QLoRA`, `SparseDelta`), `rank` (`uint32`), `lora_alpha` (`float32`), `target_modules` (`List[string]`).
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

# 3. PURE-VETRA `$std::model` API & `$ModelSerializeFSM`

## 3.1 `$ModelSerializeFSM` (`$stmac`)
```vetra
$struct: $state_mdl_validating { $var: artifact_kind: string; $var: schema_ok: bool; }
$struct: $state_mdl_packing { $var: section_count: uint32; $var: total_bytes: uint64; }
$struct: $state_mdl_compressing { $var: codec: string; $var: ratio_x100: uint32; }
$struct: $state_mdl_encrypting { $var: aead_alg: string; $var: key_id: uint64; }
$struct: $state_mdl_sealed { $var: sha256_hex: string; }
$struct: $state_mdl_loading { $var: vmem_tier: uint8; $var: zero_copy_mmap: bool; }
$struct: $state_mdl_transferring { $var: dest_uri: string; $var: bytes_sent: uint64; }
$struct: $state_mdl_failed { $var: err_code: string; $var: reason: string; }

$stmac: $ModelSerializeFSM {
    $states: [
        $state_mdl_validating, $state_mdl_packing, $state_mdl_compressing,
        $state_mdl_encrypting, $state_mdl_sealed, $state_mdl_loading,
        $state_mdl_transferring, $state_mdl_failed
    ];
    $initial: $state_mdl_validating;
    $transitions: [
        $state_mdl_validating -> $state_mdl_packing,
        $state_mdl_validating -> $state_mdl_loading,
        $state_mdl_packing -> $state_mdl_compressing,
        $state_mdl_compressing -> $state_mdl_encrypting,
        $state_mdl_compressing -> $state_mdl_sealed,
        $state_mdl_encrypting -> $state_mdl_sealed,
        $state_mdl_sealed -> $state_mdl_transferring,
        $state_mdl_validating -> $state_mdl_failed,
        $state_mdl_loading -> $state_mdl_failed,
        $state_mdl_transferring -> $state_mdl_failed
    ];
}
```

## 3.2 Core Save, Load, Zero-Copy `mmap`, Transfer & Legacy Bridge Functions
```vetra
$import: { $std::model; $std::dl; $std::ml; $std::flowchart; $std::graph; }

$fn: main() -> void {
    # 1. Save & zero-copy mmap DL weights (.vts) and full trained model (.vtm)
    $std::model::save_vts(model.named_parameters(), "weights/llama_70b.vts", shard_max_gb: 4.0);
    $var: weights_view = $std::model::mmap_vts("weights/llama_70b.vts", vmem_tier: $vmem.$tier1_vram);

    # 2. Save & load classical ML / Hybrid estimator (.vml) without pickle risks
    $std::model::save_vml(clf_pipeline, "artifacts/fraud_rf.vml", compress: "zstd");
    $var: loaded_clf = $std::model::load_vml[Pipeline]("artifacts/fraud_rf.vml");

    # 3. Save, load & transfer complex $flowchart-built $ppl pipeline (.vpl)
    $std::model::save_pipeline(moe_flowchart_ppl, "pipelines/moe_router.vpl", include_flowchart: true);
    $std::model::transfer_artifact("pipelines/moe_router.vpl", "quic://node-02:9443/artifacts/moe_router.vpl");
    $var: restored_ppl = $std::model::load_pipeline("pipelines/moe_router.vpl", device: "auto");

    # 4. Save & zero-copy mmap $graph / $trees (.vgr/.vtr) and $stmac (.vsm)
    $std::model::save_graph(knowledge_graph, "graphs/kg.vgr");
    $var: kg_view = $std::model::mmap_graph("graphs/kg.vgr");
    $std::model::save_stmac(training_fsm, "states/trainer.vsm");
    $var: restored_fsm = $std::model::load_stmac[DlTrainingLifecycleStateMachine]("states/trainer.vsm");
}
```

---

# 4. ERROR CODES (`ERR_MDL_001`–`ERR_MDL_024`)

| Error Code | Condition |
| :--- | :--- |
| `ERR_MDL_001` | Invalid `VetraArtifactHeader` magic bytes or unsupported `format_ver` |
| `ERR_MDL_002` | `header_crc32c` or payload `SHA-256` integrity verification failure |
| `ERR_MDL_004` | `payload_offset` not 4 KiB page-aligned for zero-copy `mmap` |
| `ERR_MDL_006` | `AEAD` authentication tag mismatch on encrypted `.vckpt` / `.vtm` / `.vpl` |
| `ERR_MDL_007` | Security violation: unregistered or arbitrary callable rejected in `.vml` load |
| `ERR_MDL_009` | `.vtd` `base_origin_sha256` mismatch against target `.vts` / `.vtm` model |
| `ERR_MDL_012` | `.vpl` capture violation: non-`$static` container inside `$ppl` (`ERR_PPL_NON_STATIC_CONTAINER`) |
| `ERR_MDL_015` | `.vsm` `$struct: $state_*` schema mismatch or missing `$current_state` |
| `ERR_MDL_018` | `.vgr` / `.vtr` Merkle root verification failure or truncated CSR `row_ptr` |
| `ERR_MDL_021` | Sharded `.vts` missing shard file or corrupted `model.vts.index.vjson` |
| `ERR_MDL_024` | `transfer_artifact` QUIC/RDMA stream aborted or remote checksum mismatch |

```vetra
$export: {
    VetraArtifactHeader, VtsMetadata, VtsTensorEntry, VtmMetadata, VmlMetadata,
    VtgMetadata, VckptMetadata, VtdMetadata, VplMetadata, VgrMetadata, VsmMetadata,
    save_vts, load_vts, mmap_vts, save_vtm, load_vtm, save_vml, load_vml,
    export_vtg, load_vtg, save_vckpt, load_vckpt, save_vtd, apply_vtd,
    save_pipeline, load_pipeline, mmap_pipeline,
    save_graph, load_graph, mmap_graph, save_tree, load_tree,
    save_stmac, load_stmac, transfer_artifact, verify_model_integrity,
    ModelShardWriter, ModelShardReader,
    from_safetensors, from_pt, from_joblib, from_onnx,
    $ModelSerializeFSM, $state_mdl_validating, $state_mdl_packing, $state_mdl_compressing,
    $state_mdl_encrypting, $state_mdl_sealed, $state_mdl_loading, $state_mdl_transferring, $state_mdl_failed
}
```

