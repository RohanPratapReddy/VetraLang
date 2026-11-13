# QUANTIZATION, LOW-BIT LLM COMPRESSION & HARDWARE OPTIMIZATION STANDARD LIBRARY ($std::quant)

- **NOTE**: This specification defines **`std-quant`** (`$std::quant` + sub-namespaces `torchao`, `bnb`, `awq`, `gptq`, `exl2`, `gguf`, `peft`, `optimum`, `quanto`, `inc`, `modelopt`, `ort`, registered in `$default` scope), Vetra's complete, memory-safe, `$vmem`-accelerated standard library for **model quantization, low-bit LLM compression, QLoRA adapter fine-tuning, KV-cache quantization, sparsity, and hardware-accelerated export**.
- **NOTE**: Core `torch.ao.quantization` PTQ/QAT/PT2E stubs & observers (`QuantStub`, `DeQuantStub`, `FakeQuantize`, `MinMaxObserver`, `AoQuantization`) live in [`std-dl-distributed-compiler-deploy-library.md`](std-dl-distributed-compiler-deploy-library.md), tensor quant ops (`TensorQuantOps`) live in [`std-matrix-tensor-library.md`](../math/std-matrix-tensor-library.md), Vetra-native quantized persistence (`.vts`, `.vtm`, `.vtg`, `.vtd`) lives in [`std-model-format-and-serialization-library.md`](std-model-format-and-serialization-library.md), and external `.gguf` / `.onnx` / `.safetensors` stores live in [`std-file-external-store-formats-library.md`](../file/std-file-external-store-formats-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`E0801`–`E0810`, `ERR_MOD_501`). Every `$stmac` state MUST strictly be declared as an individual `$struct: $state_*` (`E4001`).

---

# 1. SUB-NAMESPACE ARCHITECTURE, DTYPES & `$vmem` BIT-PACKING

| Sub-Namespace | Python Ecosystem Parity | Core Capabilities & Target Hardware |
| :--- | :--- | :--- |
| **`$std::quant::torchao`** | `torchao` + `torch.ao` PT2E | `quantize_()`, `autoquant()`, INT8/INT4/FP8/UIntx, 2:4 semi-structured sparsity, `vetrac` fusion |
| **`$std::quant::bnb`** | `bitsandbytes` | `LLM.int8()` mixed-precision outlier decomposition, `NF4`/`FP4` double quant, `PagedAdamW8bit` |
| **`$std::quant::awq`** | `AutoAWQ` | Activation-aware salient channel scaling (`WQLinear_GEMM`/`GEMV`/`Marlin`) |
| **`$std::quant::gptq`** | `AutoGPTQ` | Cholesky-damped inverse-Hessian layer-by-layer 2/3/4/8-bit quantization (`act_order`) |
| **`$std::quant::exl2`** | `ExLlamaV2` (`exllamav2`) | Variable-bitrate EXL2 (2–8 bit mixed layers targeting exact `bpw`) + `Q4`/`Q6`/`Q8` KV-cache |
| **`$std::quant::gguf`** | `llama.cpp` / `llama-cpp-python` | GGUF `Q2_K`..`Q8_0` & `IQ2_XXS`..`IQ4_XS` k-quants/i-quants + `imatrix` calibration |
| **`$std::quant::peft`** | `PEFT` + `QLoRA` | `LoraConfig`/`AdaLoraConfig`/`DoraConfig`/`QloraConfig`, `prepare_model_for_kbit_training`, `.vtd` export |
| **`$std::quant::optimum`** | Hugging Face `Optimum` | Hardware dispatch & export (`ORTModel*`, `OVModel*` OpenVINO, `IncModel*`, `BetterTransformer`) |
| **`$std::quant::quanto`** | `Optimum Quanto` | Zero-setup linear quantization (`qfloat8`, `qint8`, `qint4`, `qint2`, `QTensor`, `freeze`) |
| **`$std::quant::inc`** | `Intel Neural Compressor` | Accuracy-aware auto-tuning `fit()`, `SmoothQuant`, weight-only & pruning recipes |
| **`$std::quant::modelopt`** | `NVIDIA ModelOpt` | `FP8_DEFAULT_CFG`, `NVFP4_DEFAULT_CFG`, `INT4_AWQ_CFG`, `W4A8_AWQ_BETA_CFG`, TensorRT/vLLM export |
| **`$std::quant::ort`** | `onnxruntime.quantization` | `quantize_dynamic`, `quantize_static`, `QDQ`/`QOperator`, `matmul_4bits_quantizer` |

```vetra
$enum: QuantDType : uint16 {
    QInt2 = 0, QInt3 = 1, QInt4 = 2, QUInt4 = 3, NF4 = 4, FP4_E2M1 = 5, NVFP4 = 6, MXFP4 = 7, MXFP6 = 8,
    QInt8 = 9, QUInt8 = 10, FP8_E4M3FN = 11, FP8_E5M2 = 12,
    GGUF_Q2_K = 13, GGUF_Q3_K_M = 14, GGUF_Q4_0 = 15, GGUF_Q4_K_M = 16, GGUF_Q5_K_M = 17,
    GGUF_Q6_K = 18, GGUF_Q8_0 = 19, GGUF_IQ2_XXS = 20, GGUF_IQ3_XXS = 21, GGUF_IQ4_XS = 22,
    EXL2_MixedBpw = 23
}

$enum: QuantGranularity : uint8 { PerTensor = 0, PerChannel = 1, PerGroup = 2, MicroscalingBlock32 = 3 }
$enum: QuantScheme : uint8 { Symmetric = 0, Asymmetric = 1, Dynamic = 2, StaticCalibrated = 3 }
```

---

# 2. NATIVE FRAMEWORK QUANTIZATION (`$std::quant::torchao` & PT2E)

```vetra
$enum: AoLayout : uint8 { Plain = 0, TensorCoreTiledLayout = 1, MarlinQQQLayout = 2, SemiStructuredSparse24Layout = 3 }

$struct: Int8DynamicActivationInt8WeightConfig { $var: layout: AoLayout <- AoLayout::Plain; }
$struct: Int8WeightOnlyConfig { $var: group_size: Option[usize] <- None; }
$struct: Int4WeightOnlyConfig { $var: group_size: usize <- 128u; $var: inner_k_tiles: u32 <- 8u; $var: layout: AoLayout <- AoLayout::TensorCoreTiledLayout; }
$struct: Float8DynamicActivationFloat8WeightConfig { $var: granularity: QuantGranularity <- QuantGranularity::PerTensor; }
$struct: Float8WeightOnlyConfig { $var: fp8_dtype: QuantDType <- QuantDType::FP8_E4M3FN; }
$struct: UIntxWeightOnlyConfig { $var: bit_width: u8 <- 4u; $var: group_size: usize <- 64u; }

$cls: "AffineQuantizedTensor" {
    $field: $pbuf[uint8] packed_data;
    $field: $pbuf[float32] scale;
    $field: Option[$pbuf[int32]] zero_point;
    $field: QuantDType dtype;
    $field: usize group_size;
    $mtd: "dequantize"($self_ref) -> TorchTensor[float32];
}

$cls: "TorchAoOps" {
    $static $method: "quantize_"[M: Module, C](mut &M model, const &C config, Option[$fn(str, &M) -> bool] filter_fn <- None) -> void;
    $static $method: "autoquant"[M: Module](mut &M model, TorchTensor[Any] example_input, bool error_on_unseen <- false) -> M;
    $static $method: "sparsify_24"[M: Module](mut &M model) -> void;
}
```
- **PT2E Edge Quantizers**: `XNNPACKQuantizer`, `QNNPACKQuantizer`, `CoreMLQuantizer` integrate with `AoQuantization::prepare_pt2e()` / `convert_pt2e()` ([`std-dl-distributed-compiler-deploy-library.md`](std-dl-distributed-compiler-deploy-library.md)).

---

# 3. LLM & LOW-BIT QUANTIZATION (`bnb`, `awq`, `gptq`, `exl2`, `gguf`)

```vetra
# 1. bitsandbytes ($std::quant::bnb) — LLM.int8() + NF4/FP4 + Double Quant + Paged 8-bit Optimizers
$struct: BitsAndBytesConfig {
    $var: load_in_8bit: bool <- false;
    $var: load_in_4bit: bool <- true;
    $var: llm_int8_threshold: float32 <- 6.0f;
    $var: bnb_4bit_quant_type: str <- "nf4";     # "nf4" | "fp4"
    $var: bnb_4bit_use_double_quant: bool <- true;
    $var: bnb_4bit_compute_dtype: str <- "bfloat16";
}

$cls: "Params4bit" {
    $field: $pbuf[uint8] packed_4bit; $field: $pbuf[float32] absmax; $field: Option[$pbuf[uint8]] nested_absmax;
    $mtd: "new"(&TorchTensor[float32] data, bool requires_grad <- false, str quant_type <- "nf4", bool compress_statistics <- true) -> Params4bit;
}
$cls: "Linear8bitLt" { $field: $pbuf[int8] weight_i8; $field: float32 threshold; $mtd: "forward"($self_ref, &TorchTensor[float16] x) -> TorchTensor[float16]; }
$cls: "Linear4bit"   { $field: Params4bit weight; $mtd: "forward"($self_ref, &TorchTensor[bfloat16] x) -> TorchTensor[bfloat16]; }
$cls: "PagedAdamW8bit" {
    $mtd: "new"(&$plist[$param[Any]] params, float64 lr <- 2e-4, float64 weight_decay <- 0.01) -> PagedAdamW8bit;
    $mtd: "step"($self_mut) -> void;           # Pages 8-bit states cleanly between $tier1_vram & $tier2_dram
}

# 2. AutoAWQ ($std::quant::awq) — Activation-Aware Salient Weight Scaling
$struct: AwqConfig { $var: w_bit: u8 <- 4u; $var: q_group_size: usize <- 128u; $var: zero_point: bool <- true; $var: version: str <- "GEMM"; }
$cls: "AwqQuantizer" {
    $static $method: "quantize"[M: Module](mut &M model, const &AwqConfig cfg, &$list[TorchTensor[Any]] calib_samples) -> Result[void, QuantError];
    $static $method: "save_quantized"[M: Module](const &M model, str out_dir, bool safetensors <- true) -> Result[void, QuantError];
}
$cls: "WQLinear_GEMM"   { $field: $pbuf[int32] qweight; $field: $pbuf[int32] qzeros; $field: $pbuf[float16] scales; $mtd: "forward"($self_ref, &TorchTensor[float16] x) -> TorchTensor[float16]; }
$cls: "WQLinear_GEMV"   { $field: $pbuf[int32] qweight; $field: $pbuf[int32] qzeros; $field: $pbuf[float16] scales; $mtd: "forward"($self_ref, &TorchTensor[float16] x) -> TorchTensor[float16]; }
$cls: "WQLinear_Marlin" { $field: $pbuf[int32] qweight; $field: $pbuf[float16] scales; $mtd: "forward"($self_ref, &TorchTensor[float16] x) -> TorchTensor[float16]; }

# 3. AutoGPTQ ($std::quant::gptq) — Inverse-Hessian Layer-by-Layer Quantization
$struct: GptqConfig { $var: bits: u8 <- 4u; $var: group_size: usize <- 128u; $var: damp_percent: float64 <- 0.01; $var: desc_act: bool <- true; $var: sym: bool <- true; $var: true_sequential: bool <- true; }
$cls: "GptqQuantizer" {
    $static $method: "quantize"[M: Module](mut &M model, const &GptqConfig cfg, &$list[TorchTensor[Any]] calib_dataset) -> Result[void, QuantError];
}
$cls: "QuantLinearGptq" { $field: $pbuf[int32] qweight; $field: $pbuf[int32] qzeros; $field: $pbuf[float16] scales; $field: Option[$pbuf[int32]] g_idx; $mtd: "forward"($self_ref, &TorchTensor[float16] x) -> TorchTensor[float16]; }

# 4. ExLlamaV2 ($std::quant::exl2) — Variable-Bitrate Mixed-Layer EXL2 & Quantized KV-Cache
$struct: Exl2Config { $var: target_bpw: float32 <- 4.0f; $var: head_bits: u8 <- 6u; $var: calib_rows: usize <- 100u; }
$cls: "Exl2Quantizer" {
    $static $method: "measure_and_quantize"[M: Module](mut &M model, const &Exl2Config cfg, &$list[TorchTensor[Any]] calib_tokens) -> Result[void, QuantError];
}
$cls: "Exl2CacheQ4" { $field: $pbuf[uint8] k_q4; $field: $pbuf[uint8] v_q4; $mtd: "new"(usize max_seq_len, usize n_layers, usize n_kv_heads, usize head_dim) -> Exl2CacheQ4; }
$cls: "Exl2CacheQ6" { $field: $pbuf[uint8] k_q6; $field: $pbuf[uint8] v_q6; $mtd: "new"(usize max_seq_len, usize n_layers, usize n_kv_heads, usize head_dim) -> Exl2CacheQ6; }
$cls: "Exl2CacheQ8" { $field: $pbuf[int8]  k_q8; $field: $pbuf[int8]  v_q8; $mtd: "new"(usize max_seq_len, usize n_layers, usize n_kv_heads, usize head_dim) -> Exl2CacheQ8; }

# 5. llama.cpp / llama-cpp-python ($std::quant::gguf) — K-Quants, I-Quants & Importance Matrix
$cls: "ImportanceMatrixBuilder" {
    $mtd: "new"() -> ImportanceMatrixBuilder;
    $mtd: "collect_activations"($self_mut, str layer_name, &TorchTensor[float32] acts) -> void;
    $mtd: "save_imatrix"($self_ref, str path) -> Result[void, QuantError];
}
$cls: "LlamaQuantizer" {
    $static $method: "quantize_gguf"(str src_gguf, str dst_gguf, QuantDType qtype <- QuantDType::GGUF_Q4_K_M, Option[str] imatrix_path <- None, u32 n_threads <- 8u) -> Result[void, QuantError];
}
```

---

# 4. HUGGING FACE ECOSYSTEM (`peft`, `optimum`, `quanto`) & ENTERPRISE TOOLKITS (`inc`, `modelopt`, `ort`)

```vetra
# 1. PEFT + QLoRA ($std::quant::peft) — Trainable $param Adapters over Frozen Quantized Base + .vtd Export
$struct: LoraConfig { $var: r: u32 <- 16u; $var: lora_alpha: u32 <- 32u; $var: lora_dropout: float32 <- 0.05f; $var: target_modules: $list[str]; $var: use_dora: bool <- false; }
$struct: AdaLoraConfig { $var: init_r: u32 <- 12u; $var: target_r: u32 <- 8u; $var: tinit: u32 <- 200u; $var: tfinal: u32 <- 1000u; }

$cls: "PeftModel" {
    $field: $pdict[str, $param[bfloat16]] lora_adapters;
    $static $method: "prepare_model_for_kbit_training"[M: Module](mut &M model, bool use_gradient_checkpointing <- true) -> M;
    $static $method: "get_peft_model"[M: Module](M base_model, const &LoraConfig cfg) -> PeftModel;
    $method: "merge_and_unload"($self_mut) -> Module;
    $method: "save_vtd_adapter"($self_ref, str path, str base_vts_path) -> Result[void, QuantError];
}

# 2. Optimum & Optimum Quanto ($std::quant::optimum, quanto)
$cls: "OrtModelForCausalLM" { $static $method: "from_pretrained"(str model_id_or_path, bool export <- true, str provider <- "CUDAExecutionProvider") -> Result[OrtModelForCausalLM, QuantError]; }
$cls: "OvModelForCausalLM"  { $static $method: "from_pretrained"(str model_id_or_path, bool export <- true, str device <- "CPU") -> Result[OvModelForCausalLM, QuantError]; }
$cls: "QuantoQuantizer" {
    $static $method: "quantize"[M: Module](mut &M model, QuantDType weights <- QuantDType::QInt4, Option[QuantDType] activations <- None) -> void;
    $static $method: "freeze"[M: Module](mut &M model) -> void;
}

# 3. Intel Neural Compressor ($std::quant::inc)
$struct: TuningCriterion { $var: max_trials: u32 <- 100u; $var: tol_criterion: str <- "relative"; $var: tolerable_loss: float64 <- 0.01; }
$struct: PostTrainingQuantConfig { $var: approach: str <- "static"; $var: tuning_criterion: TuningCriterion <- TuningCriterion{}; }
$cls: "IncQuantizer" {
    $static $method: "fit"[M: Module](M model, const &PostTrainingQuantConfig cfg, &$list[TorchTensor[Any]] calib_dataloader, $fn(&M) -> float64 eval_fn) -> Result[M, QuantError];
}

# 4. NVIDIA ModelOpt ($std::quant::modelopt)
$enum: ModelOptPreset : uint8 { FP8_DEFAULT_CFG = 0, NVFP4_DEFAULT_CFG = 1, INT4_AWQ_CFG = 2, W4A8_AWQ_BETA_CFG = 3, INT8_SMOOTHQUANT_CFG = 4 }
$cls: "ModelOptQuantizer" {
    $static $method: "quantize"[M: Module](mut &M model, ModelOptPreset cfg, $fn(&M) -> void forward_loop) -> Result[void, QuantError];
    $static $method: "export_tensorrt_llm"[M: Module](const &M model, str out_dir, str dtype <- "float16") -> Result[void, QuantError];
    $static $method: "export_vtg"[M: Module](const &M model, str out_vtg_path) -> Result[void, QuantError];
}

# 5. ONNX Runtime Quantization ($std::quant::ort)
$enum: OrtQuantFormat : uint8 { QDQ = 0, QOperator = 1 }
$cls: "OrtQuantizer" {
    $static $method: "quantize_dynamic"(str model_input, str model_output, QuantDType weight_type <- QuantDType::QUInt8) -> Result[void, QuantError];
    $static $method: "quantize_static"(str model_input, str model_output, &$list[TorchTensor[Any]] calib_reader, OrtQuantFormat quant_format <- OrtQuantFormat::QDQ, QuantDType activation_type <- QuantDType::QInt8, QuantDType weight_type <- QuantDType::QInt8) -> Result[void, QuantError];
    $static $method: "matmul_4bits_quantizer"(str model_input, str model_output, usize block_size <- 32u, bool is_symmetric <- true) -> Result[void, QuantError];
}

# 6. SOTA Outlier Suppression & KV-Cache Quantization ($std::quant)
$cls: "SmoothQuantTransform" { $static $method: "apply"[M: Module](mut &M model, float32 alpha <- 0.5f, &$list[TorchTensor[Any]] calib_samples) -> Result[void, QuantError]; }
$cls: "SpinQuantHadamard"    { $static $method: "rotate_weights"[M: Module](mut &M model, usize head_dim) -> Result[void, QuantError]; }
$cls: "KvCacheQuantizer"     { $static $method: "quantize_kv"(const &TorchTensor[bfloat16] k, const &TorchTensor[bfloat16] v, QuantDType dtype <- QuantDType::FP8_E4M3FN) -> ($pbuf[uint8] k_q, $pbuf[uint8] v_q); }
```

---

# 5. `$QuantLifecycleFSM` (`$stmac`), ERROR CODES (`ERR_QNT_001`–`ERR_QNT_024`) & `$export`

```vetra
$struct: $state_qnt_unquantized { $var: model_fqn: string; }
$struct: $state_qnt_observing   { $var: calib_batches: u32; }
$struct: $state_qnt_solving     { $var: algorithm: string; $var: layer_idx: u32; } # AWQ/GPTQ/EXL2/SmoothQuant
$struct: $state_qnt_packing     { $var: target_dtype: QuantDType; $var: group_size: usize; }
$struct: $state_qnt_tuning      { $var: trial_idx: u32; $var: eval_delta: float64; }
$struct: $state_qnt_ready       { $var: compression_ratio: float32; }
$struct: $state_qnt_failed      { $var: err_code: string; $var: reason: string; }

$stmac: $QuantLifecycleFSM {
    $states: [
        $state_qnt_unquantized, $state_qnt_observing, $state_qnt_solving,
        $state_qnt_packing, $state_qnt_tuning, $state_qnt_ready, $state_qnt_failed
    ];
    $initial: $state_qnt_unquantized;
    $transitions: [
        $state_qnt_unquantized -> $state_qnt_observing,
        $state_qnt_unquantized -> $state_qnt_packing,
        $state_qnt_observing -> $state_qnt_solving,
        $state_qnt_solving -> $state_qnt_packing,
        $state_qnt_packing -> $state_qnt_tuning,
        $state_qnt_packing -> $state_qnt_ready,
        $state_qnt_tuning -> $state_qnt_ready,
        $state_qnt_observing -> $state_qnt_failed,
        $state_qnt_solving -> $state_qnt_failed,
        $state_qnt_tuning -> $state_qnt_failed
    ];
}
```

```vetra
$import: { $std::quant; $std::quant::torchao; $std::quant::bnb; $std::quant::peft; $std::quant::modelopt; $std::model; }

$fn: main() -> void {
    # 1. QLoRA 4-bit NF4 + trainable BF16 LoRA adapters + .vtd export
    $var: base = PeftModel::prepare_model_for_kbit_training(llama_4bit_nf4);
    $var: qlora = PeftModel::get_peft_model(base, LoraConfig{ r: 16u, lora_alpha: 32u, target_modules: ["q_proj", "v_proj"] });
    qlora.save_vtd_adapter("adapters/llama_qlora.vtd", "weights/llama_70b.vts");

    # 2. torchao INT4 weight-only + NVIDIA ModelOpt NVFP4 -> .vtg
    TorchAoOps::quantize_(small_lm, Int4WeightOnlyConfig{ group_size: 128u });
    ModelOptQuantizer::quantize(serving_lm, ModelOptPreset::NVFP4_DEFAULT_CFG, calib_forward_loop);
    ModelOptQuantizer::export_vtg(serving_lm, "deploy/serving_nvfp4.vtg");
}
```

| Error Code | Condition |
| :--- | :--- |
| `ERR_QNT_001` | Unsupported `QuantDType` or incompatible `group_size` (not dividing `in_features`) |
| `ERR_QNT_003` | Calibration dataset empty or non-finite (`NaN`/`Inf`) activation statistics observed |
| `ERR_QNT_006` | `AutoGPTQ` Cholesky Hessian factorization non-positive-definite (increase `damp_percent`) |
| `ERR_QNT_009` | `ExLlamaV2` target `bpw` infeasible for given layer bitwidths |
| `ERR_QNT_012` | `bitsandbytes` `Params4bit` / `PagedAdamW8bit` `$vmem` tier allocation failure |
| `ERR_QNT_015` | `Intel Neural Compressor` accuracy-tuning exceeded `max_trials` without meeting `tolerable_loss` |
| `ERR_QNT_018` | `PEFT` / `QLoRA` base model unfrozen or non-`$param` adapter container (`E6001`) |
| `ERR_QNT_021` | `ONNX Runtime` / `ModelOpt` unsupported operator in `QDQ` graph export |
| `ERR_QNT_024` | Quantized `.vts` / `.vtg` / `.gguf` scale/zero-point shape mismatch on load |

```vetra
$export: {
    QuantDType, QuantGranularity, QuantScheme, AoLayout,
    Int8DynamicActivationInt8WeightConfig, Int8WeightOnlyConfig, Int4WeightOnlyConfig,
    Float8DynamicActivationFloat8WeightConfig, Float8WeightOnlyConfig, UIntxWeightOnlyConfig,
    AffineQuantizedTensor, TorchAoOps,
    BitsAndBytesConfig, Params4bit, Linear8bitLt, Linear4bit, PagedAdamW8bit,
    AwqConfig, AwqQuantizer, WQLinear_GEMM, WQLinear_GEMV, WQLinear_Marlin,
    GptqConfig, GptqQuantizer, QuantLinearGptq,
    Exl2Config, Exl2Quantizer, Exl2CacheQ4, Exl2CacheQ6, Exl2CacheQ8,
    ImportanceMatrixBuilder, LlamaQuantizer,
    LoraConfig, AdaLoraConfig, PeftModel,
    OrtModelForCausalLM, OvModelForCausalLM, QuantoQuantizer,
    TuningCriterion, PostTrainingQuantConfig, IncQuantizer,
    ModelOptPreset, ModelOptQuantizer, OrtQuantFormat, OrtQuantizer,
    SmoothQuantTransform, SpinQuantHadamard, KvCacheQuantizer,
    $QuantLifecycleFSM, $state_qnt_unquantized, $state_qnt_observing, $state_qnt_solving,
    $state_qnt_packing, $state_qnt_tuning, $state_qnt_ready, $state_qnt_failed
}
```


---

# 7. REFERENCE ADDENDUM: API CONTRACTS, PARITY MAP, EDGE CASES & TEST GUIDANCE

## 7.1 Cross-Language Parity Map

| Capability | C / C++ | Python | Rust | Java | Vetra `$std::quant` |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Integer cast with saturation | `std::clamp` + `static_cast` | `numpy.clip(...).astype` | `i8::saturating_from` / `clamp` | `Math.max/min` + cast | `quantize(x, scale, zero_point, dtype)` saturates to the dtype range |
| Rounding modes | `std::nearbyint`, `fesetround` | `numpy.rint` (half-even) | `f32::round_ties_even` | `Math.rint` | `RoundMode::{NearestEven, NearestAway, Floor, Ceil, Stochastic}` |
| Block-wise 4-bit (GGUF-style) | `ggml` | `bitsandbytes`, `llama.cpp` bindings | `candle` | none in `java.*` | `q4_k`, `q8_0`, NF4/FP4 group-wise packing via `$state_qnt_packing` |
| Post-training calibration | TensorRT calibrator | `torch.ao.quantization`, `onnxruntime.quantization` | `burn` quant | DJL | `MinMaxObserver`, `HistogramObserver`, `PerChannelMinMaxObserver` |
| Lossless codecs | `zlib`, `zstd`, `lz4` C APIs | `zlib`, `lzma`, `bz2`, `zstandard` | `flate2`, `zstd` | `java.util.zip.Deflater` | `$std::compress` bridge with `Origin ± Delta`, byte-shuffle + Zstd/FSE |

## 7.2 Contract Matrix

| Operation | Complexity | Ownership | Thread-safety | Errors |
| :--- | :--- | :--- | :--- | :--- |
| Observer `update(x)` | `O(n)` per batch, SIMD min/max | Observer owns running `min`/`max` in `$pbuf` | Not thread-safe; use one observer per stream and `merge()` | `ERR_QNT_*` (see section 5 table) |
| Observer `merge(other)` | `O(channels)` | Consumes `other` | Safe when both are quiescent | — |
| `quantize` / `dequantize` | `O(n)` | Output is a new buffer unless `in_place: true` | Pure; safe concurrently | dtype/shape errors |
| GPTQ/AWQ/SmoothQuant solve | `O(layers · d³)` worst case (Hessian solve) | Holds calibration activations in `$vmem`; released at `$state_qnt_ready` | One solver per layer; layers may run in parallel | solver divergence ⇒ `$state_qnt_failed` |
| Pack / unpack | `O(n)` | Packed slab is 64-byte aligned | Safe | misaligned group size |

## 7.3 Edge Cases

1. **Constant tensor** (`max == min`): scale is set to `1.0` and zero-point to the constant's quantized value so dequantization is exact; no division by zero.
2. **NaN / Inf inputs**: observers ignore non-finite values and count them in `nonfinite_seen`; `quantize` maps NaN to the zero-point and ±Inf to the dtype extremes (documented, never UB).
3. **Group size not dividing the last dimension**: the last group is shorter and carries its own scale; `group_size` must be a power of two between `16` and `1024`.
4. **Symmetric vs. asymmetric**: symmetric int4 uses range `[-7, 7]` (the value `-8` is reserved), asymmetric uses `[0, 15]` with a zero-point.
5. **Stochastic rounding** requires an explicit seed; without one the call fails rather than silently using a global RNG.
6. **KV-cache quantization** keeps the most recent `residual_len` tokens in higher precision so decode quality does not degrade at the sequence tail.
7. **Round trip**: for every supported dtype, `dequantize(quantize(x))` error is bounded by `scale / 2` (nearest rounding) and this bound is a testable invariant.

## 7.4 Worked Example — Per-Channel Observer, Quantize, Verify Bound

```vetra
$import: { $std::quant; $std::linalg; }

$fn: calibrate_and_check(&Tensor[f32] w) -> Result[void, QuantError] {
    $var: PerChannelMinMaxObserver obs <- PerChannelMinMaxObserver::new(axis: 0u, dtype: QuantDType::Int8);
    obs.update(w);
    $var: QParams qp <- obs.calculate_qparams()?;

    $var: Tensor[i8]  q <- quantize(w, qp, RoundMode::NearestEven);
    $var: Tensor[f32] r <- dequantize(q, qp);

    $var: f32 max_err <- (w - r).abs().max();
    assert_true(max_err <= qp.max_scale() * 0.5f32 + 1e-6f32);
    $ret Ok(());
}
```

## 7.5 Test & Benchmark Guidance

- **Property tests**: random tensors across dtypes verify the `scale / 2` bound, idempotence (`quantize(dequantize(q)) == q`), and pack/unpack identity.
- **Accuracy gates**: compare task metric (perplexity, top-1) before/after; fail CI on a regression beyond a configured delta.
- **Benchmarks**: GB/s for quantize, pack, unpack; tokens/s for quantized decode; compression ratio and wall time per codec level.
- **Cross-links**: [`std-model-format-and-serialization-library.md`](std-model-format-and-serialization-library.md) (`.vtg` / `.vts` storage of packed slabs), [`std-dl-distributed-compiler-deploy-library.md`](std-dl-distributed-compiler-deploy-library.md) (`torch.ao` observers).

> **Convention (`GAP-ML-06`)**: Floating-point tolerance assertions use `assert_close(a, b, rtol, atol)` as normatively specified in [`testing-and-benchmarking.md`](../../engines/testing-and-benchmarking.md).
