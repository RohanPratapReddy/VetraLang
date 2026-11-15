# QUANTIZATION, LOW-BIT LLM COMPRESSION & HARDWARE OPTIMIZATION STANDARD LIBRARY ($std::quant)

- **NOTE (forward pass and eval mode, R3)**: the forward pass of every model class, layer, transform and `$pl`/`$ppl` stage in this document is the `$fw` special method, invoked as the direct object call `obj(x)` (never `obj.forward(x)`); the evaluation mode switch is `$eval` / `.eval()` (counterpart `train()`). Normative definition: [`std-dl-library.md` Sections 3.2 and 3.3](std-dl-library.md).
- **NOTE**: This specification defines **`std-quant`** (`$std::quant` + sub-namespaces `torchao`, `bnb`, `awq`, `gptq`, `exl2`, `gguf`, `peft`, `optimum`, `quanto`, `inc`, `modelopt`, `ort`, `hqq`, `autoround`, `prune`, `wcodec`, registered in `$default` scope), Vetra's complete, memory-safe, `$vmem`-accelerated standard library for **model quantization, low-bit LLM compression, QLoRA adapter fine-tuning, KV-cache quantization, sparsity, lossless weight compression, and hardware-accelerated export**.
- **NOTE**: Core `torch.ao.quantization` PTQ/QAT/PT2E stubs & observers (`QuantStub`, `DeQuantStub`, `FakeQuantize`, `MinMaxObserver`, `AoQuantization`) live in [`std-dl-distributed-compiler-deploy-library.md`](std-dl-distributed-compiler-deploy-library.md), tensor quant ops (`TensorQuantOps`) live in [`std-matrix-tensor-library.md`](../math/std-matrix-tensor-library.md), Vetra-native quantized persistence (`.vts`, `.vtm`, `.vtg`, `.vtd`) lives in [`std-model-format-and-serialization-library.md`](std-model-format-and-serialization-library.md), and external `.gguf` / `.onnx` / `.safetensors` stores live in [`std-file-external-store-formats-library.md`](../file/std-file-external-store-formats-library.md). General lossless codecs (`ZstdCodec`, `Lz4Codec`) live in [`std-compress-library.md`](../core/std-compress-library.md); Section 9 only adds the *weight-aware* framing on top of them.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`E0801`–`E0810`, `ERR_MOD_501`). Every `$stmac` state MUST strictly be declared as an individual `$struct: $state_*` (`E4001`).
- **NOTE (execution model, Hyper-Async)**: every calibration/solving API (`quantize`, `quantize_`, `autoquant`, `measure_and_quantize`, `fit`, `merge_and_unload`, export and save functions) is class **`ASYNC`**: it iterates layers and calibration batches, so the sync-looking signatures in Sections 2-5 are sugar for `<name>_async(...).await?`, and every one of them has a `*_async` twin returning `$handle[Result[T, QuantError]]` that completes via `$intr_cycle` and yields to the `$tc` between layers. The pure numeric kernels (`quantize`, `dequantize`, `pack`, `unpack`, observer `update`, `merge`) are class **`COMPUTE`** on host-resident tensors and `ASYNC` (kernel enqueue, `$handle[...]`) when the operands live on `$tier1_vram`/`$tier5_storage`. Layer `$fw` of quantized modules is `COMPUTE` on the host and `ASYNC` on accelerators. **No call in this document is a `SYNC-GATE`**; cancelling a `$handle` stops at the next layer boundary and leaves the source model untouched (quantization writes into new buffers until the final atomic swap at `$state_qnt_ready`).
- **NOTE (error band)**: this document owns `QuantError` (`@error_band("E9640..E9659")`, ML/DL-runtime band `E9600..E9699`, Section 8). The legacy ordinal names `ERR_QNT_001`..`ERR_QNT_024` are symbolic ordinal *names* (registry rule 8.9), each mapped to one enum variant in Section 8.1.

> **Round-2 coverage**: `torchao` (config classes, `quantize_`, `autoquant`, float8, `UIntx`, 2:4 sparsity), `bitsandbytes` (LLM.int8, NF4/FP4, double quant, 8-bit optimizers), AutoAWQ, AutoGPTQ, ExLlamaV2 EXL2, llama.cpp GGUF k-/i-quants and `imatrix`, PEFT (LoRA/AdaLoRA/DoRA/QLoRA/IA3), Optimum / Optimum-Quanto, Intel Neural Compressor, NVIDIA ModelOpt, ONNX Runtime quantization, SmoothQuant, SpinQuant/QuaRot rotations, HQQ, AutoRound, SparseGPT/Wanda pruning, OCP Microscaling (MX) and NVFP4 block formats, KV-cache quantization, lossless weight codecs (ZipNN / DFloat11-style byte planes).

## TABLE OF CONTENTS

1. Sub-namespace architecture, dtypes, bit-packing and format reference
2. Core quantization primitives: `QParams`, `RoundMode`, `quantize`/`dequantize`, observers, block formats
3. Native framework quantization (`torchao` and PT2E)
4. LLM and low-bit quantization (`bnb`, `awq`, `gptq`, `exl2`, `gguf`, `hqq`, `autoround`)
5. Hugging Face ecosystem and enterprise toolkits (`peft`, `optimum`, `quanto`, `inc`, `modelopt`, `ort`)
6. Outlier suppression, rotations, KV-cache quantization, sparsity and pruning
7. `$QuantLifecycleFSM`, worked end-to-end example
8. Errors (`QuantError`), `$export`
9. Lossless weight compression (`wcodec`)
10. Reference addendum: parity, contracts, edge cases, examples, tests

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
| **`$std::quant::hqq`** | `hqq` (Half-Quadratic Quantization) | calibration-free 1-8 bit weight quantization via half-quadratic zero-point optimisation |
| **`$std::quant::autoround`** | `auto-round` (Intel) | sign-gradient-descent rounding optimisation of weights, exports to GPTQ/AWQ/GGUF layouts |
| **`$std::quant::prune`** | `torch.ao.pruning`, SparseGPT, Wanda | unstructured / N:M / structured pruning with one-shot LLM pruners |
| **`$std::quant::wcodec`** | ZipNN, DFloat11, `safetensors` + zstd | lossless weight compression (byte-plane split + entropy coding) |

```vetra
$enum: QuantDType : uint16 {
    QInt2 = 0, QInt3 = 1, QInt4 = 2, QUInt4 = 3, NF4 = 4, FP4_E2M1 = 5, NVFP4 = 6, MXFP4 = 7, MXFP6 = 8,
    QInt8 = 9, QUInt8 = 10, FP8_E4M3FN = 11, FP8_E5M2 = 12,
    GGUF_Q2_K = 13, GGUF_Q3_K_M = 14, GGUF_Q4_0 = 15, GGUF_Q4_K_M = 16, GGUF_Q5_K_M = 17,
    GGUF_Q6_K = 18, GGUF_Q8_0 = 19, GGUF_IQ2_XXS = 20, GGUF_IQ3_XXS = 21, GGUF_IQ4_XS = 22,
    EXL2_MixedBpw = 23,
    QInt1 = 24, QInt6 = 25, MXFP8 = 26, MXINT8 = 27, GGUF_Q4_1 = 28, GGUF_Q5_0 = 29, GGUF_Q5_1 = 30, GGUF_Q3_K_S = 31, GGUF_Q4_K_S = 32, GGUF_Q5_K_S = 33,
    GGUF_IQ1_S = 34, GGUF_IQ2_XS = 35, GGUF_IQ3_S = 36, GGUF_IQ4_NL = 37
}

$enum: QuantGranularity : uint8 { PerTensor = 0, PerChannel = 1, PerGroup = 2, MicroscalingBlock32 = 3, PerToken = 4, PerBlock16 = 5 }
$enum: QuantScheme : uint8 { Symmetric = 0, Asymmetric = 1, Dynamic = 2, StaticCalibrated = 3 }
```

## 1.1 Mapping of `QuantDType` labels to Vetra scalar types

| `QuantDType` | Scalar spelling in the conventions | Range / values | Notes |
| :--- | :--- | :--- | :--- |
| `QInt8` / `QUInt8` | `int8` / `uint8` | `[-128,127]` (symmetric restricted `[-127,127]`) / `[0,255]` | zero-point `int32` |
| `QInt4` / `QUInt4` | `int4` / `uint4` | `[-8,7]` (symmetric restricted `[-7,7]`) / `[0,15]` | two per byte, low nibble first |
| `FP4_E2M1` | `float4-2e1m` | `{0, 0.5, 1, 1.5, 2, 3, 4, 6}` and negatives | OCP MXFP4 element; no `Inf`/`NaN` |
| `FP8_E4M3FN` | `float8-4e3m` | max `448`, no `Inf`, one `NaN` | forward activations / weights |
| `FP8_E5M2` | `float8-5e2m` (proposed spelling, `R2-A6-07`) | max `57344`, IEEE-style `Inf`/`NaN` | gradients; the conventions name the pattern `floatN-XeYm` |
| `NF4` | 16-entry lookup into `float32` | see Section 2.5 | normal-float code book |
| `NVFP4` | `float4-2e1m` elements + `float8-4e3m` block scale (16 elements) + `float32` tensor scale | | 4.5 bits per weight |
| `MXFP4` / `MXFP6` / `MXFP8` / `MXINT8` | element format + shared 8-bit exponent scale (`E8M0`, power of two) per 32 elements | | OCP Microscaling v1.0 |

> **PENDING CONVENTION (R2-A6-07, shared with `gaps/A6.md`)**: `bfloat16` and OCP `E5M2` have no named scalar type in the conventions; this library uses the proposed `float16-8e7m` / `float8-5e2m` spellings only in prose and the enum labels `FP8_E5M2` in code.

## 1.2 Packed-format reference (bits per weight, block geometry)

| Format | Block (weights) | Bytes / block | Bits per weight | Layout summary |
| :--- | :---: | :---: | :---: | :--- |
| `QInt8` per-channel | channel | `n` + 4 | `8 + 32/n` | `int8` + `float32` scale per output channel |
| GGUF `Q4_0` | 32 | 18 | 4.5 | `float16` scale `d` + 16 bytes of nibbles; `w = d * (q - 8)` |
| GGUF `Q4_1` | 32 | 20 | 5.0 | `d`, `m` (`float16`) + nibbles; `w = d*q + m` |
| GGUF `Q5_0` / `Q5_1` | 32 | 22 / 24 | 5.5 / 6.0 | 4 low bits + 1 high-bit plane |
| GGUF `Q8_0` | 32 | 34 | 8.5 | `float16` scale + 32 `int8` |
| GGUF `Q2_K` | 256 (16 sub-blocks x 16) | 84 | 2.625 | 4-bit packed scales/mins per sub-block + 2-bit weights + `float16` super-scale/min |
| GGUF `Q3_K` | 256 | 110 | 3.4375 | 6-bit scales, 3-bit weights (2 low + 1 high plane) |
| GGUF `Q4_K` (`_S`,`_M`) | 256 (8 x 32) | 144 | 4.5 | 6-bit scales/mins per 32-weight sub-block, 4-bit weights |
| GGUF `Q5_K` | 256 | 176 | 5.5 | as `Q4_K` + 1 high-bit plane |
| GGUF `Q6_K` | 256 (16 x 16) | 210 | 6.5625 | 8-bit scales, 6-bit weights |
| GGUF `IQ2_XXS` | 256 | 66 | 2.0625 | E8-lattice codebook indices + sign bits |
| GGUF `IQ3_XXS` | 256 | 98 | 3.0625 | 4-entry-grid codebook |
| GGUF `IQ4_NL` | 32 | 18 | 4.5 | non-linear 16-entry table, `float16` scale |
| GGUF `IQ4_XS` | 256 | 136 | 4.25 | `IQ4_NL` table + 6-bit sub-scales |
| `NF4` (bnb) | 64 (absmax block) | 32 + absmax | 4.5 (4.127 with double quant) | 4-bit index into the NF4 table; `absmax` `float32` per block |
| `MXFP4` | 32 | 17 | 4.25 | 32 x `FP4_E2M1` + 1 byte `E8M0` scale |
| `NVFP4` | 16 | 9 | 4.5 | 16 x `FP4_E2M1` + 1 byte `float8-4e3m` scale (+ global `float32`) |
| AWQ/GPTQ 4-bit | `group_size` (128) | `g/2` + 2 (scale `float16`) + 0.5 (zero) | `4.16` at `g = 128` (scale + 4-bit zero) | weights packed 8 per `int32` (`qweight`), zeros packed (`qzeros`) |

Bits per weight above are exact packed sizes; the *effective* bpw reported by `QuantReport::effective_bpw` adds un-quantized tensors (embeddings, norms, lm_head).

---

# 2. CORE QUANTIZATION PRIMITIVES (`$std::quant`)

This section defines the numeric core that the worked example, the observers of [`std-dl-distributed-compiler-deploy-library.md`](std-dl-distributed-compiler-deploy-library.md), `AffineQuantizedTensor` and every sub-namespace share.

```vetra
$enum: RoundMode : uint8 { NearestEven = 0, NearestAway = 1, Floor = 2, Ceil = 3, TowardZero = 4, Stochastic = 5 }

$struct: QParams {
    scale: $arr[float32];                 # len 1 (per-tensor) | out_channels | n_groups
    zero_point: Option[$arr[int32]];      # None => symmetric
    dtype: QuantDType;
    granularity: QuantGranularity;
    axis: Option[u32];                    # channel axis for PerChannel
    group_size: Option[usize];
    qmin: int32;
    qmax: int32;
    $mtd: "max_scale"() -> float32;
}

$struct: QuantReport {
    layers_quantized: usize;
    layers_skipped: usize;
    original_bytes: u64;
    packed_bytes: u64;
    effective_bpw: float64;
    max_abs_error: float64;               # worst per-tensor dequantization error
    perplexity_delta: Option[float64];
}

# Pure kernels: COMPUTE on host tensors; ASYNC ($handle) when operands are on $tier1_vram / $tier5_storage
$fn: "choose_qparams"(const &Tensor[f32] x, QuantDType dtype, QuantGranularity gran <- QuantGranularity::PerTensor, QuantScheme scheme <- QuantScheme::Symmetric, Option[u32] axis <- None, Option[usize] group_size <- None) -> Result[QParams, QuantError];
$fn: "quantize"[T](const &Tensor[f32] x, const &QParams qp, RoundMode mode <- RoundMode::NearestEven, Option[u64] seed <- None) -> Result[Tensor[T], QuantError];
$fn: "dequantize"[T](const &Tensor[T] q, const &QParams qp) -> Result[Tensor[f32], QuantError];
$fn: "quantize_blockwise"(const &Tensor[f32] x, QuantDType dtype, usize block <- 32u) -> Result[BlockQuantTensor, QuantError];
$fn: "dequantize_blockwise"(const &BlockQuantTensor q) -> Result[Tensor[f32], QuantError];
$fn: "pack_nibbles"(const &Tensor[i8] q4) -> Tensor[u8];       # two int4 per byte, low nibble first
$fn: "unpack_nibbles"(const &Tensor[u8] packed, bool signed <- true) -> Tensor[i8];
$fn: "fake_quantize"(const &Tensor[f32] x, const &QParams qp) -> Tensor[f32];      # quantize + dequantize, straight-through gradient for $ppl / QAT

$struct: BlockQuantTensor {
    packed: $pbuf[uint8];                 # element codes, 64-byte aligned slab
    scales: $pbuf[uint8];                 # E8M0 (MX) or float8-4e3m (NVFP4) or float16 (GGUF) bytes
    tensor_scale: Option[float32];        # NVFP4 global scale
    dtype: QuantDType;
    block: usize;
    shape: $arr[usize];
}
```

## 2.1 Affine and symmetric mapping (normative formulas)

- **Asymmetric (affine)**: `scale = (max - min) / (qmax - qmin)`, `zero_point = clamp(round(qmin - min/scale), qmin, qmax)`, `q = clamp(round(x/scale) + zero_point, qmin, qmax)`, `x_hat = scale * (q - zero_point)`. The range `[min, max]` is first widened to include `0` so that exact zero is representable (padding / ReLU).
- **Symmetric**: `scale = max(|min|, |max|) / qmax_restricted` with `qmax_restricted = 2^(b-1) - 1` (`127` for int8, `7` for int4; the code `-128`/`-8` is reserved), `zero_point = 0`.
- **Per-group**: `scale` computed over contiguous `group_size` elements along the reduction (input-feature) axis; `group_size` must be a power of two in `[16, 1024]` (`ERR_QNT_GROUP_SIZE_INVALID`); a ragged last group gets its own scale.
- **Round trip bound**: with `NearestEven`, `|x - dequantize(quantize(x))| <= scale/2` for every in-range element (testable invariant); out-of-range values saturate to `qmin`/`qmax` (never wrap, never UB).
- **NaN/Inf**: `quantize` maps `NaN` to `zero_point` and `+-Inf` to `qmax`/`qmin`; observers skip non-finite values and count them in `nonfinite_seen`.
- **Constant tensor** (`max == min`): `scale = 1.0` (or `|max|/qmax` when `max != 0` so the constant is exact), `zero_point` chosen so the value dequantizes exactly; no division by zero.
- **Stochastic rounding** (`RoundMode::Stochastic`) needs an explicit `seed` (`ERR_QNT_ROUND_SEED_REQUIRED` otherwise); uses a counter-based generator keyed by `(seed, flat_index)` so results are independent of tile size and thread count.

## 2.2 Observers (re-exported from the DL deploy library) and calibration

The observer classes `MinMaxObserver`, `MovingAverageMinMaxObserver`, `PerChannelMinMaxObserver`, `HistogramObserver` are specified in [`std-dl-distributed-compiler-deploy-library.md`](std-dl-distributed-compiler-deploy-library.md); this library adds the `Observer` trait they satisfy and two more:

```vetra
$trait: Observer {
    $mtd: "update"(const &Tensor[f32] x) -> void;               # COMPUTE; O(n) SIMD min/max
    $mtd: "merge"(Observer other) -> void;                     # O(channels); both quiescent
    $mtd: "calculate_qparams"() -> Result[QParams, QuantError];
    $mtd: "nonfinite_seen"() -> u64;
    $mtd: "reset"() -> void;
}

$cls: "PercentileObserver" { $mtd: "new"(float64 percentile <- 99.99, usize bins <- 2048u) -> PercentileObserver; }     # clips outliers: range = [p_lo, p_hi] of the histogram
$cls: "MseObserver"        { $mtd: "new"(usize bins <- 2048u, usize search_steps <- 100u) -> MseObserver; }          # picks the clipping range minimizing quantization MSE (TensorRT "entropy"/MSE calibrators)
```

| Calibrator | Chooses range by | Typical use | Cost |
| :--- | :--- | :--- | :--- |
| `MinMaxObserver` | exact running min/max | weights, well-behaved activations | `O(n)` |
| `MovingAverageMinMaxObserver` | EMA of per-batch min/max (`averaging_constant`) | QAT | `O(n)` |
| `HistogramObserver` | KL / L2-norm search over a 2048-bin histogram (PyTorch default) | activations (PTQ) | `O(n + bins^2)` |
| `PercentileObserver` | percentile clipping | heavy-tailed LLM activations | `O(n + bins)` |
| `MseObserver` | direct MSE minimisation of the clipped range | weights at 4 bit | `O(steps * n)` |
| `PerChannelMinMaxObserver` | per-output-channel min/max | weights | `O(n)` |

## 2.3 Weight-only vs weight-activation schemes

| Scheme | Weights | Activations | Where it wins | Where it fails |
| :--- | :--- | :--- | :--- | :--- |
| W8A8 (INT8 / FP8) | 8 bit | 8 bit (dynamic per-token or static) | compute-bound prefill, tensor cores | activation outliers (needs SmoothQuant) |
| W4A16 (AWQ, GPTQ, NF4, Q4_K) | 4 bit | `float16`/`bfloat16` | memory-bound decode (4x smaller) | compute-bound prefill (dequant overhead) |
| W4A8 (QoQ, `W4A8_AWQ_BETA_CFG`) | 4 bit | 8 bit | both phases on FP8/INT8 tensor cores | kernel availability |
| W4A4 (NVFP4, MXFP4 on Blackwell, QuaRot/SpinQuant) | 4 bit | 4 bit | highest throughput | needs rotations + block scaling |
| KV-cache only | -- | KV 8/6/4 bit | long contexts | none at 8 bit |

## 2.4 Block-scaled (Microscaling, NVFP4) formats

- **MX (OCP Microscaling v1.0)**: block of 32 elements share one `E8M0` scale (`2^(e-127)`, `e` in `0..254`, `255` = `NaN`); elements are `FP4_E2M1`, `FP6` (`E3M2` or `E2M3`), `FP8` (`E4M3`/`E5M2`) or `INT8`. Scale selection: `shared_exp = floor(log2(max|x|)) - emax_elem` (`emax` is the exponent of the largest finite element value: `2` for E2M1 and `E2M3`, `4` for E3M2, `8` for E4M3, `15` for E5M2, `0` for `MXINT8`'s 2-bit-integer-part scale convention) so the largest magnitude lands in the top binade; elements above the representable max saturate.
- **NVFP4**: block of 16 `FP4_E2M1` elements with a `float8-4e3m` block scale (finer granularity than MX) and a per-tensor `float32` scale so block scales fit E4M3's range: `x_hat = e2m1 * block_scale_e4m3 * tensor_scale`. 4.5 bits per weight.
- Hardware mapping: Blackwell tensor cores consume both natively; elsewhere the dequantizer is a fused unpack-scale in the GEMM prologue (`COMPUTE` on x86-64 AVX-512 / ARM64 SVE2 via the table lookup `vpshufb` / `tbl`).

## 2.5 NF4 and FP4 code books

NF4 (QLoRA) is the 16-quantile normal-float code book normalised to `[-1, 1]`:
`[-1.0, -0.6961928009986877, -0.5250730514526367, -0.39491748809814453, -0.28444138169288635, -0.18477343022823334, -0.09105003625154495, 0.0, 0.07958029955625534, 0.16093020141124725, 0.24611230194568634, 0.33791524171829224, 0.44070982933044434, 0.5626170039176941, 0.7229568362236023, 1.0]`. A weight block is divided by its `absmax`, mapped to the nearest code, and stored as a 4-bit index (exactly representable zero). Double quantization quantizes the `float32` `absmax` values (block 64) to 8 bits in blocks of 256 with a `float32` second-level scale and mean-offset, saving about `0.373` bits per parameter (`32/64 = 0.5` -> `8/64 + 32/(64*256) ~ 0.127`).

## 2.6 Kernel-Side Rules: In-Register Dequantization of Packed Weights

Normative kernel rules live in [`../../engines/tensor-engine.md`](../../engines/tensor-engine.md) Section 9.9; the summary a format implementer needs:

| Rule | Statement |
| :--- | :--- |
| Layout is part of the format | `Q4_0` packs weights `0..15` in the low nibbles and `16..31` in the high nibbles of the 16 payload bytes; AWQ/GPTQ pack 8 weights per `int32`; Marlin-class layouts are *offline permuted* so that a bitwise unpack produces MMA fragment order. A kernel that expects another layout must be refused at load time (`ERR_TENSOR_KERNEL_UNAVAILABLE`; layout tags are PENDING `R5-KERN-05`) |
| Exact 4-bit unpack | `half(0x6400 \| q) = 1024 + q` for `0 <= q < 1024`, `- 1032` gives `q - 8` exactly (symmetric zero point 8); the scale multiply is the only rounding; verified exhaustively (binary16 model) and executed on x86 (`vpternlogd` imm `0xEA`, `vcvtph2ps`) with 0 mismatches over 2 M words |
| Integer paths are exact | `u8 x s8` dot with `VPDPBUSD`: `dot - zp * wsum` is exact in `int32` while `n * 255 * 128 < 2^31`; 20 000 randomized and extreme cases bit-identical; the AVX2 `vpmaddubsw` route saturates (`255*127 + 255*127 -> 32767`) and is only exact for 7-bit activations |
| Accumulate wide | MMA/FMA accumulators are `float32` (or `int32`) regardless of the weight code width; per-group scales are stored in `float16`/`bfloat16` |

---

# 3. NATIVE FRAMEWORK QUANTIZATION (`$std::quant::torchao` & PT2E)

```vetra
$enum: AoLayout : uint8 { Plain = 0, TensorCoreTiledLayout = 1, MarlinQQQLayout = 2, SemiStructuredSparse24Layout = 3 }

$struct: Int8DynamicActivationInt8WeightConfig { $var: layout: AoLayout <- AoLayout::Plain; }
$struct: Int8WeightOnlyConfig { $var: group_size: Option[usize] <- None; }
$struct: Int4WeightOnlyConfig { $var: group_size: usize <- 128u; $var: inner_k_tiles: u32 <- 8u; $var: layout: AoLayout <- AoLayout::TensorCoreTiledLayout; }
$struct: Float8DynamicActivationFloat8WeightConfig { $var: granularity: QuantGranularity <- QuantGranularity::PerTensor; }
$struct: Float8WeightOnlyConfig { $var: fp8_dtype: QuantDType <- QuantDType::FP8_E4M3FN; }
$struct: UIntxWeightOnlyConfig { $var: bit_width: u8 <- 4u; $var: group_size: usize <- 64u; }
$struct: Int8DynamicActivationInt4WeightConfig { $var: group_size: usize <- 32u; $var: layout: AoLayout <- AoLayout::Plain; }

$cls: "AffineQuantizedTensor" {
    $field: $pbuf[uint8] packed_data;
    $field: $pbuf[float32] scale;
    $field: Option[$pbuf[int32]] zero_point;
    $field: QuantDType dtype;
    $field: usize group_size;
    $mtd: "dequantize"() -> TorchTensor[float32];
    $mtd: "from_float"(const &TorchTensor[float32] w, const &QParams qp, AoLayout layout <- AoLayout::Plain) -> Result[AffineQuantizedTensor, QuantError];
}

$cls: "TorchAoOps" {
    $static $method: "quantize_"[M: Module, C](mut &M model, const &C config, Option[$fn(str, &M) -> bool] filter_fn <- None) -> Result[QuantReport, QuantError];      # ASYNC; in-place on the Module's weights after the atomic swap
    $static $method: "quantize_async"[M: Module, C](mut &M model, const &C config, Option[$fn(str, &M) -> bool] filter_fn <- None) -> $handle[Result[QuantReport, QuantError]];
    $static $method: "autoquant"[M: Module](mut &M model, TorchTensor[Any] example_input, bool error_on_unseen <- false) -> Result[M, QuantError];       # benchmarks candidate kernels per layer shape, keeps the fastest
    $static $method: "sparsify_24"[M: Module](mut &M model) -> Result[void, QuantError];                                                                   # 2:4 semi-structured (see Section 6.4)
}
```
- **PT2E Edge Quantizers**: `XNNPACKQuantizer`, `QNNPACKQuantizer`, `CoreMLQuantizer` integrate with `AoQuantization::prepare_pt2e()` / `convert_pt2e()` ([`std-dl-distributed-compiler-deploy-library.md`](std-dl-distributed-compiler-deploy-library.md)).
- **`autoquant`**: for every distinct `(m, k, n, dtype)` linear shape it times the candidate set `{float16 baseline, int8 weight-only, int8 dynamic, int4 weight-only (if group divides k), float8}` on the target device and records the winner in a per-model `QuantPlan`; `error_on_unseen` makes an un-benchmarked shape at inference an error instead of a fallback. Complexity `O(distinct_shapes * candidates * bench_iters)`.
- **`filter_fn`** receives `(fully_qualified_name, module)`; the default skips layers whose `in_features` is not divisible by `group_size` (counted in `QuantReport::layers_skipped`) and never touches `Embedding`, `LayerNorm`, `RMSNorm`.

---

# 4. LLM & LOW-BIT QUANTIZATION (`bnb`, `awq`, `gptq`, `exl2`, `gguf`, `hqq`, `autoround`)

```vetra
# 1. bitsandbytes ($std::quant::bnb) — LLM.int8() + NF4/FP4 + Double Quant + Paged 8-bit Optimizers
$struct: BitsAndBytesConfig {
    $var: load_in_8bit: bool <- false;
    $var: load_in_4bit: bool <- true;
    $var: llm_int8_threshold: float32 <- 6.0f;
    $var: llm_int8_skip_modules: $list[str];
    $var: bnb_4bit_quant_type: str <- "nf4";     # "nf4" | "fp4"
    $var: bnb_4bit_use_double_quant: bool <- true;
    $var: bnb_4bit_compute_dtype: str <- "bfloat16";
    $var: bnb_4bit_block_size: usize <- 64u;
}

$cls: "Params4bit" {
    $field: $pbuf[uint8] packed_4bit; $field: $pbuf[float32] absmax; $field: Option[$pbuf[uint8]] nested_absmax;
    $mtd: "new"(&TorchTensor[float32] data, bool requires_grad <- false, str quant_type <- "nf4", bool compress_statistics <- true) -> Result[Params4bit, QuantError];
}
$cls: "Linear8bitLt" { $field: $pbuf[int8] weight_i8; $field: float32 threshold; $mtd: $fw(&TorchTensor[float16] x) -> TorchTensor[float16]; }
$cls: "Linear4bit"   { $field: Params4bit weight; $mtd: $fw(&TorchTensor[bfloat16] x) -> TorchTensor[bfloat16]; }
$cls: "PagedAdamW8bit" {
    $mtd: "new"(&$plist[$param[Any]] params, float64 lr <- 2e-4, float64 weight_decay <- 0.01) -> PagedAdamW8bit;
    $mtd: "step"() -> void;           # Pages 8-bit states cleanly between $tier1_vram & $tier2_dram
}
$cls: "AdamW8bit"      { $mtd: "new"(&$plist[$param[Any]] params, float64 lr <- 1e-3, float64 weight_decay <- 0.01, usize block <- 2048u) -> AdamW8bit; $mtd: "step"() -> void; }   # blockwise dynamic-quantized moments
$cls: "Lion8bit"       { $mtd: "new"(&$plist[$param[Any]] params, float64 lr <- 1e-4) -> Lion8bit; $mtd: "step"() -> void; }

# 2. AutoAWQ ($std::quant::awq) — Activation-Aware Salient Weight Scaling
$struct: AwqConfig { $var: w_bit: u8 <- 4u; $var: q_group_size: usize <- 128u; $var: zero_point: bool <- true; $var: version: str <- "GEMM"; $var: n_grid: u32 <- 20u; }
$cls: "AwqQuantizer" {
    $static $method: "quantize"[M: Module](mut &M model, const &AwqConfig cfg, &$list[TorchTensor[Any]] calib_samples) -> Result[QuantReport, QuantError];
    $static $method: "save_quantized"[M: Module](const &M model, str out_dir, bool safetensors <- true) -> Result[void, QuantError];
}
$cls: "WQLinear_GEMM"   { $field: $pbuf[int32] qweight; $field: $pbuf[int32] qzeros; $field: $pbuf[float16] scales; $mtd: $fw(&TorchTensor[float16] x) -> TorchTensor[float16]; }
$cls: "WQLinear_GEMV"   { $field: $pbuf[int32] qweight; $field: $pbuf[int32] qzeros; $field: $pbuf[float16] scales; $mtd: $fw(&TorchTensor[float16] x) -> TorchTensor[float16]; }
$cls: "WQLinear_Marlin" { $field: $pbuf[int32] qweight; $field: $pbuf[float16] scales; $mtd: $fw(&TorchTensor[float16] x) -> TorchTensor[float16]; }

# 3. AutoGPTQ ($std::quant::gptq) — Inverse-Hessian Layer-by-Layer Quantization
$struct: GptqConfig { $var: bits: u8 <- 4u; $var: group_size: usize <- 128u; $var: damp_percent: float64 <- 0.01; $var: desc_act: bool <- true; $var: sym: bool <- true; $var: true_sequential: bool <- true; $var: block_size: usize <- 128u; }
$cls: "GptqQuantizer" {
    $static $method: "quantize"[M: Module](mut &M model, const &GptqConfig cfg, &$list[TorchTensor[Any]] calib_dataset) -> Result[QuantReport, QuantError];
}
$cls: "QuantLinearGptq" { $field: $pbuf[int32] qweight; $field: $pbuf[int32] qzeros; $field: $pbuf[float16] scales; $field: Option[$pbuf[int32]] g_idx; $mtd: $fw(&TorchTensor[float16] x) -> TorchTensor[float16]; }

# 4. ExLlamaV2 ($std::quant::exl2) — Variable-Bitrate Mixed-Layer EXL2 & Quantized KV-Cache
$struct: Exl2Config { $var: target_bpw: float32 <- 4.0f; $var: head_bits: u8 <- 6u; $var: calib_rows: usize <- 100u; }
$cls: "Exl2Quantizer" {
    $static $method: "measure_and_quantize"[M: Module](mut &M model, const &Exl2Config cfg, &$list[TorchTensor[Any]] calib_tokens) -> Result[QuantReport, QuantError];
}
$cls: "Exl2CacheQ4" { $field: $pbuf[uint8] k_q4; $field: $pbuf[uint8] v_q4; $mtd: "new"(usize max_seq_len, usize n_layers, usize n_kv_heads, usize head_dim) -> Exl2CacheQ4; }
$cls: "Exl2CacheQ6" { $field: $pbuf[uint8] k_q6; $field: $pbuf[uint8] v_q6; $mtd: "new"(usize max_seq_len, usize n_layers, usize n_kv_heads, usize head_dim) -> Exl2CacheQ6; }
$cls: "Exl2CacheQ8" { $field: $pbuf[int8]  k_q8; $field: $pbuf[int8]  v_q8; $mtd: "new"(usize max_seq_len, usize n_layers, usize n_kv_heads, usize head_dim) -> Exl2CacheQ8; }

# 5. llama.cpp / llama-cpp-python ($std::quant::gguf) — K-Quants, I-Quants & Importance Matrix
$cls: "ImportanceMatrixBuilder" {
    $mtd: "new"() -> ImportanceMatrixBuilder;
    $mtd: "collect_activations"(str layer_name, &TorchTensor[float32] acts) -> void;
    $mtd: "save_imatrix"(str path) -> Result[void, QuantError];
    $mtd: "load_imatrix"(str path) -> Result[ImportanceMatrixBuilder, QuantError];
}
$cls: "LlamaQuantizer" {
    $static $method: "quantize_gguf"(str src_gguf, str dst_gguf, QuantDType qtype <- QuantDType::GGUF_Q4_K_M, Option[str] imatrix_path <- None, u32 n_threads <- 8u, bool allow_requantize <- false, Option[$dict[str, QuantDType]] tensor_type_overrides <- None) -> Result[QuantReport, QuantError];
    $static $method: "inspect_gguf"(str path) -> Result[GgufSummary, QuantError];
}
$struct: GgufSummary { version: u32; tensor_count: u64; metadata_kv_count: u64; arch: str; ftype: str; by_dtype: $dict[str, u64]; total_bytes: u64; }

# 6. HQQ ($std::quant::hqq) — calibration-free half-quadratic quantization
$struct: HqqConfig { $var: nbits: u8 <- 4u; $var: group_size: usize <- 64u; $var: axis: u8 <- 1u; $var: iters: u32 <- 20u; $var: lp_norm: float32 <- 0.7f; $var: beta: float32 <- 1.0f; $var: kappa: float32 <- 1.01f; }
$cls: "HqqQuantizer" { $static $method: "quantize"[M: Module](mut &M model, const &HqqConfig cfg) -> Result[QuantReport, QuantError]; }

# 7. AutoRound ($std::quant::autoround) — signed-gradient rounding optimisation
$struct: AutoRoundConfig { $var: bits: u8 <- 4u; $var: group_size: usize <- 128u; $var: iters: u32 <- 200u; $var: lr: float64 <- 0.005; $var: nsamples: usize <- 128u; $var: seqlen: usize <- 2048u; $var: sym: bool <- true; }
$cls: "AutoRoundQuantizer" {
    $static $method: "quantize"[M: Module](mut &M model, const &AutoRoundConfig cfg, &$list[TorchTensor[Any]] calib_samples) -> Result[QuantReport, QuantError];
    $static $method: "export"[M: Module](const &M model, str out_dir, str layout <- "gptq") -> Result[void, QuantError];     # layout: "gptq" | "awq" | "gguf"
}
```

## 4.1 Algorithms (normative summaries)

| Method | Objective / procedure | Cost | Key invariants |
| :--- | :--- | :--- | :--- |
| **LLM.int8()** | per-row vector-wise absmax quantization of activations and per-column of weights; feature columns with any `|x| > threshold` (6.0) form the outlier set and run in `float16`; remainder in INT8 GEMM with `int32` accumulation | `O(m k n)` int8 + outlier slice | outlier columns are whole columns (a mixed-precision decomposition), never single elements |
| **AWQ** | per-input-channel scale `s_j = (mean|X_j|)^alpha`, `alpha` grid-searched over `n_grid` points to minimise `||Q(W diag(s)) (diag(s)^-1 X) - W X||`; scales folded into the previous op (norm / linear) | `O(layers * n_grid * calib)` | no back-propagation, no weight update; equivalence transform is exact before rounding |
| **GPTQ** | for each layer, `H = 2 X X^T`, damp `H += percdamp * mean(diag H) I`, Cholesky of `H^-1`; quantize columns in blocks of `block_size`, propagating the rounding error `(w_j - q_j)/[H^-1]_jj` into not-yet-quantized columns (Optimal Brain Quantization); `act_order` quantizes columns in decreasing `diag(H)` order, `g_idx` records the permutation | `O(layers * d_col^3)` worst case | `H` must be positive definite after damping, else `ERR_QNT_HESSIAN_NOT_PD` (raise `damp_percent`) |
| **EXL2** | per layer, measure error of candidate `(bits, group)` options on calibration activations, then solve a knapsack to hit exactly `target_bpw` across layers (mixed 2-8 bit per matrix) | `O(layers * options * calib)` | `target_bpw` must lie between the all-min and all-max configurations, else `ERR_QNT_BPW_INFEASIBLE` |
| **GGUF k-quants** | per super-block: iterative scale/min search minimising weighted squared error `sum w_i (x_i - x_hat_i)^2` where `w_i` comes from the `imatrix` (activation energy) or is uniform | `O(n)` | an `imatrix` improves quality at `<= 4` bpw; absent, `IQ*` types are rejected (`ERR_QNT_DTYPE_UNSUPPORTED`) |
| **HQQ** | alternating closed-form updates of zero-point under an `l_p` (`p < 1`) loss via half-quadratic splitting | `O(iters * n)` | no calibration data; deterministic |
| **AutoRound** | learn a rounding offset `v in [-0.5, 0.5]` and a clipping scale per group by signed gradient descent on the block output error | `O(iters * blocks * calib)` | initial `v = 0` reproduces round-to-nearest, so the result is never worse than RTN on the calibration set |

---

# 5. HUGGING FACE ECOSYSTEM (`peft`, `optimum`, `quanto`) & ENTERPRISE TOOLKITS (`inc`, `modelopt`, `ort`)

```vetra
# 1. PEFT + QLoRA ($std::quant::peft) — Trainable $param Adapters over Frozen Quantized Base + .vtd Export
$struct: LoraConfig { $var: r: u32 <- 16u; $var: lora_alpha: u32 <- 32u; $var: lora_dropout: float32 <- 0.05f; $var: target_modules: $list[str]; $var: use_dora: bool <- false; $var: use_rslora: bool <- false; $var: bias: str <- "none"; $var: init_lora_weights: str <- "gaussian"; }
$struct: AdaLoraConfig { $var: init_r: u32 <- 12u; $var: target_r: u32 <- 8u; $var: tinit: u32 <- 200u; $var: tfinal: u32 <- 1000u; $var: delta_t: u32 <- 10u; }
$struct: Ia3Config { $var: target_modules: $list[str]; $var: feedforward_modules: $list[str]; }

$cls: "PeftModel" {
    $field: $pdict[str, $param[bfloat16]] lora_adapters;
    $static $method: "prepare_model_for_kbit_training"[M: Module](mut &M model, bool use_gradient_checkpointing <- true) -> Result[M, QuantError];
    $static $method: "get_peft_model"[M: Module](M base_model, const &LoraConfig cfg) -> Result[PeftModel, QuantError];
    $method: "merge_and_unload"() -> Result[Module, QuantError];
    $method: "save_vtd_adapter"(str path, str base_vts_path) -> Result[void, QuantError];
    $method: "load_vtd_adapter"(str path, str adapter_name <- "default") -> Result[void, QuantError];
    $method: "set_adapter"(str adapter_name) -> Result[void, QuantError];
}

# 2. Optimum & Optimum Quanto ($std::quant::optimum, quanto)
$cls: "OrtModelForCausalLM" { $static $method: "from_pretrained"(str model_id_or_path, bool export <- true, str provider <- "CUDAExecutionProvider") -> Result[OrtModelForCausalLM, QuantError]; }
$cls: "OvModelForCausalLM"  { $static $method: "from_pretrained"(str model_id_or_path, bool export <- true, str device <- "CPU") -> Result[OvModelForCausalLM, QuantError]; }
$cls: "QuantoQuantizer" {
    $static $method: "quantize"[M: Module](mut &M model, QuantDType weights <- QuantDType::QInt4, Option[QuantDType] activations <- None) -> Result[void, QuantError];
    $static $method: "freeze"[M: Module](mut &M model) -> Result[void, QuantError];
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
    $static $method: "quantize"[M: Module](mut &M model, ModelOptPreset cfg, $fn(&M) -> void forward_loop) -> Result[QuantReport, QuantError];
    $static $method: "export_tensorrt_llm"[M: Module](const &M model, str out_dir, str dtype <- "float16") -> Result[void, QuantError];
    $static $method: "export_vtg"[M: Module](const &M model, str out_vtg_path) -> Result[void, QuantError];
}

# 5. ONNX Runtime Quantization ($std::quant::ort)
$enum: OrtQuantFormat : uint8 { QDQ = 0, QOperator = 1 }
$cls: "OrtQuantizer" {
    $static $method: "quantize_dynamic"(str model_input, str model_output, QuantDType weight_type <- QuantDType::QUInt8) -> Result[void, QuantError];
    $static $method: "quantize_static"(str model_input, str model_output, &$list[TorchTensor[Any]] calib_reader, OrtQuantFormat quant_format <- OrtQuantFormat::QDQ, QuantDType activation_type <- QuantDType::QInt8, QuantDType weight_type <- QuantDType::QInt8) -> Result[void, QuantError];
    $static $method: "matmul_4bits_quantizer"(str model_input, str model_output, usize block_size <- 32u, bool is_symmetric <- true) -> Result[void, QuantError];
    $static $method: "preprocess"(str model_input, str model_output, bool skip_symbolic_shape <- false) -> Result[void, QuantError];     # shape inference + constant folding before static quantization
}
```

- **QLoRA contract**: `prepare_model_for_kbit_training` freezes every base parameter, casts norms/`lm_head` to `float32`, enables input-require-grad and (default) gradient checkpointing; adapters are `$param[bfloat16]` in `lora_adapters`; forward is `y = W_q x + (alpha/r) B (A x)` (`rslora`: `alpha/sqrt(r)`). `get_peft_model` on a base that still has trainable parameters is `ERR_QNT_BASE_NOT_FROZEN` (`E6001` when the adapter container is not a `$param` family container).
- **`merge_and_unload`** on a 4-bit base dequantizes the touched blocks, adds `(alpha/r) B A`, and re-quantizes with the *original* `QParams` plan; the result differs from the `float16` merged model by at most `scale/2` per element (documented rounding loss).
- **`.vtd` adapters** record the SHA-256 of the base `.vts`; loading against a different base raises `ERR_QNT_ADAPTER_MISMATCH`.
- **ModelOpt export**: `export_tensorrt_llm` writes engine-ready checkpoints with per-tensor scales; `export_vtg` writes a Vetra traced graph with quantize/dequantize nodes (`QDQ`). Unsupported operators raise `ERR_QNT_QDQ_UNSUPPORTED_OP`.
- **INC `fit`** tunes per-op quantization recipes (maximum `max_trials`), accepting the first config whose `eval_fn` metric stays within `tolerable_loss` (`relative` or `absolute`); else `ERR_QNT_TUNING_EXHAUSTED`.

---

# 6. OUTLIER SUPPRESSION, ROTATIONS, KV-CACHE, SPARSITY & PRUNING

```vetra
# SOTA Outlier Suppression & KV-Cache Quantization ($std::quant)
$cls: "SmoothQuantTransform" { $static $method: "apply"[M: Module](mut &M model, float32 alpha <- 0.5f, &$list[TorchTensor[Any]] calib_samples) -> Result[void, QuantError]; }
$cls: "SpinQuantHadamard"    { $static $method: "rotate_weights"[M: Module](mut &M model, usize head_dim) -> Result[void, QuantError]; }
$cls: "KvCacheQuantizer"     { $static $method: "quantize_kv"(const &TorchTensor[bfloat16] k, const &TorchTensor[bfloat16] v, QuantDType dtype <- QuantDType::FP8_E4M3FN) -> Result[($pbuf[uint8] k_q, $pbuf[uint8] v_q), QuantError]; }

$struct: KvCacheConfig { $var: dtype: QuantDType <- QuantDType::FP8_E4M3FN; $var: granularity: QuantGranularity <- QuantGranularity::PerToken; $var: residual_len: usize <- 128u; $var: group_size: usize <- 64u; }
$cls: "QuantizedKvCache" {
    $mtd: "new"(usize n_layers, usize n_kv_heads, usize head_dim, usize max_seq_len, const &KvCacheConfig cfg) -> Result[QuantizedKvCache, QuantError];
    $mtd: "append"(u32 layer, const &TorchTensor[bfloat16] k, const &TorchTensor[bfloat16] v) -> Result[void, QuantError];
    $mtd: "read"(u32 layer, usize start, usize len) -> Result[(TorchTensor[bfloat16], TorchTensor[bfloat16]), QuantError];
    $mtd: "bytes"() -> u64;
}

# Pruning ($std::quant::prune)
$enum: SparsityPattern : uint8 { Unstructured = 0, Nm2of4 = 1, Nm1of4 = 2, Nm4of8 = 3, StructuredRows = 4, StructuredHeads = 5 }
$struct: PruneConfig { $var: pattern: SparsityPattern <- SparsityPattern::Nm2of4; $var: target_sparsity: float64 <- 0.5; $var: method: str <- "wanda"; }  # "magnitude" | "wanda" | "sparsegpt"
$cls: "Pruner" {
    $static $method: "prune"[M: Module](mut &M model, const &PruneConfig cfg, &$list[TorchTensor[Any]] calib_samples) -> Result[QuantReport, QuantError];
    $static $method: "verify_pattern"[M: Module](const &M model, SparsityPattern pattern) -> Result[bool, QuantError];
}
```

## 6.1 SmoothQuant and rotations

- **SmoothQuant**: migrate quantization difficulty from activations to weights with a per-input-channel scale `s_j = max|X_j|^alpha / max|W_j|^(1-alpha)` (`alpha` in `[0,1]`, default `0.5`), `Y = (X diag(s)^-1)(diag(s) W)`; `diag(s)^-1` is folded into the preceding LayerNorm/RMSNorm weight so inference cost is unchanged. `alpha` larger => harder weights, easier activations.
- **Hadamard rotations (QuaRot / SpinQuant)**: multiply residual-stream activations and the weights that read/write it by an orthogonal (Walsh-Hadamard, optionally learned/Cayley-optimised) matrix `R`; `R R^T = I` keeps the function identical in exact arithmetic while spreading outliers; online Hadamards at `o_proj`/`down_proj` inputs use the fast `O(n log n)` transform. Applying a rotation to a model that has a non-foldable pre-norm with affine weights first fuses the norm scale into adjacent weights.

## 6.2 KV-cache quantization

Per-token (K) / per-channel or per-token (V) scales; the most recent `residual_len` tokens stay in `bfloat16` (a sliding "residual" window) so decode quality at the sequence tail is unaffected, and are quantized in blocks of `group_size` tokens when they leave the window. Memory per token per layer: `2 * n_kv_heads * head_dim * bits/8` plus scales; at `FP8`, `half` of `bfloat16`. EXL2's `Q4`/`Q6`/`Q8` caches are the group-wise integer analogues. `append` is `COMPUTE` (one fused kernel per layer), `read` dequantizes on the fly inside the attention kernel when called from `$std::dl`.

## 6.3 `$vmem` placement of quantization state

| Object | Default tier | Reason |
| :--- | :--- | :--- |
| calibration activations / Hessians | `$tier2_dram` (spill to `$tier3_cxl`) | `d_col^2 * 4 B` per layer (e.g. `64 MiB` for `d_col = 4096`) |
| packed weight slabs | `$tier1_vram` for serving; `$tier5_storage` mmap for loading | 64-byte aligned, zero-copy `mmap` from `.vts` |
| scales / zeros | with the slab (same tier), `$tier0_cache`-resident during GEMM tiles | read every tile |
| optimizer states (`PagedAdamW8bit`) | `$tier1_vram` <-> `$tier2_dram` paged | out-of-memory spikes |
| imatrix / observer stats | `$tier2_dram` | small |

An allocation failure on any tier is `ERR_QNT_VMEM_TIER_ALLOC` with the tier name in the message; the engine never silently falls back to a lower tier for packed slabs.

## 6.4 Sparsity

- **2:4 semi-structured**: in every group of 4 contiguous weights along the reduction axis exactly 2 are zero; stored as the 2 kept values plus 2-bit metadata per pair (`1/2` memory + metadata), consumed by sparse tensor cores (`mma.sp` on NVIDIA Ampere+). `verify_pattern(Nm2of4)` returns `false` and `ERR_QNT_SPARSITY_PATTERN` is raised by kernels when the pattern is violated.
- **Wanda** keeps weights with the largest `|W_ij| * ||X_j||_2`; **SparseGPT** uses the same OBS update as GPTQ to compensate pruned weights; **magnitude** keeps the largest `|W_ij|` per row (or globally). Structured pruning removes whole rows/heads and shrinks the tensor shapes (changes `config` dimensions; recorded in `QuantReport`).

---

# 7. `$QuantLifecycleFSM` (`$stmac`) & WORKED END-TO-END EXAMPLE

```vetra
$struct: $state_qnt_unquantized { $var: model_fqn: string; }
$struct: $state_qnt_observing   { $var: calib_batches: u32; }
$struct: $state_qnt_solving     { $var: algorithm: string; $var: layer_idx: u32; } # AWQ/GPTQ/EXL2/SmoothQuant
$struct: $state_qnt_packing     { $var: target_dtype: QuantDType; $var: group_size: usize; }
$struct: $state_qnt_tuning      { $var: trial_idx: u32; $var: eval_delta: float64; }
$struct: $state_qnt_ready       { $var: compression_ratio: float32; }
$struct: $state_qnt_failed      { $var: err_code: string; $var: reason: string; }

$stmac: ($name <- "QuantLifecycleFSM"; $model <- finite-state-machines) {
    $states: [$struct:$state_qnt_unquantized, $struct:$state_qnt_observing, $struct:$state_qnt_solving, $struct:$state_qnt_packing, $struct:$state_qnt_tuning, $struct:$state_qnt_ready, $struct:$state_qnt_failed];
    $init: $struct:$state_qnt_unquantized;
    $transition: (from: $state_qnt_unquantized, to: $state_qnt_observing, on: trigger);
    $transition: (from: $state_qnt_unquantized, to: $state_qnt_packing, on: trigger);
    $transition: (from: $state_qnt_observing, to: $state_qnt_solving, on: trigger);
    $transition: (from: $state_qnt_solving, to: $state_qnt_packing, on: trigger);
    $transition: (from: $state_qnt_packing, to: $state_qnt_tuning, on: trigger);
    $transition: (from: $state_qnt_packing, to: $state_qnt_ready, on: trigger);
    $transition: (from: $state_qnt_tuning, to: $state_qnt_ready, on: trigger);
    $transition: (from: $state_qnt_observing, to: $state_qnt_failed, on: trigger);
    $transition: (from: $state_qnt_solving, to: $state_qnt_failed, on: trigger);
    $transition: (from: $state_qnt_packing, to: $state_qnt_failed, on: trigger);
    $transition: (from: $state_qnt_tuning, to: $state_qnt_failed, on: trigger);
}
```

A cancelled `*_async` handle returns the machine to `$state_qnt_unquantized` (source model untouched); any `QuantError` moves to `$state_qnt_failed` carrying the symbolic name in `err_code`.

```vetra
$import: { $std::quant; $std::quant::torchao; $std::quant::bnb; $std::quant::peft; $std::quant::modelopt; $std::model; }

$fn: main() -> Result[void, QuantError] {
    # 1. QLoRA 4-bit NF4 + trainable BF16 LoRA adapters + .vtd export
    $var: base = PeftModel::prepare_model_for_kbit_training(llama_4bit_nf4)?;
    $var: qlora = PeftModel::get_peft_model(base, LoraConfig{ r: 16u, lora_alpha: 32u, target_modules: ["q_proj", "v_proj"] })?;
    qlora.save_vtd_adapter("adapters/llama_qlora.vtd", "weights/llama_70b.vts")?;

    # 2. torchao INT4 weight-only + NVIDIA ModelOpt NVFP4 -> .vtg (async, two models quantized concurrently)
    $var: h1 = TorchAoOps::quantize_async(small_lm, Int4WeightOnlyConfig{ group_size: 128u }, None);
    $var: h2 = ModelOptQuantizer::quantize(serving_lm, ModelOptPreset::NVFP4_DEFAULT_CFG, calib_forward_loop);
    $var: QuantReport r1 <- h1.await?;
    ModelOptQuantizer::export_vtg(serving_lm, "deploy/serving_nvfp4.vtg")?;
    assert_true(r1.effective_bpw < 5.0);
    $ret Ok(());
}
```

---

# 8. ERRORS (`QuantError`, `E9640..E9659`) & `$export`

## 8.1 Error enum

```vetra
@error_band("E9640..E9659")
$enum: QuantError : uint16 {
    ERR_QNT_DTYPE_UNSUPPORTED = 9640,       # legacy ordinal ERR_QNT_001: unsupported QuantDType for the algorithm/backend
    ERR_QNT_GROUP_SIZE_INVALID = 9641,      # ERR_QNT_001: group_size not a power of two in [16,1024] or not dividing in_features
    ERR_QNT_CALIB_EMPTY = 9642,             # ERR_QNT_003: calibration set empty
    ERR_QNT_NONFINITE_STATS = 9643,         # ERR_QNT_003: NaN/Inf activation statistics (strict mode)
    ERR_QNT_HESSIAN_NOT_PD = 9644,          # ERR_QNT_006: GPTQ/SparseGPT Cholesky failed; raise damp_percent
    ERR_QNT_BPW_INFEASIBLE = 9645,          # ERR_QNT_009: EXL2 target_bpw outside reachable range
    ERR_QNT_VMEM_TIER_ALLOC = 9646,         # ERR_QNT_012: $vmem tier allocation failure (Params4bit, PagedAdamW8bit, slabs)
    ERR_QNT_TUNING_EXHAUSTED = 9647,        # ERR_QNT_015: INC max_trials without meeting tolerable_loss
    ERR_QNT_BASE_NOT_FROZEN = 9648,         # ERR_QNT_018: PEFT base unfrozen / non-$param adapter container (E6001)
    ERR_QNT_QDQ_UNSUPPORTED_OP = 9649,      # ERR_QNT_021: ORT / ModelOpt unsupported operator in QDQ export
    ERR_QNT_SCALE_SHAPE_MISMATCH = 9650,    # ERR_QNT_024: scale/zero-point shape mismatch on load (.vts/.vtg/.gguf)
    ERR_QNT_ROUND_SEED_REQUIRED = 9651,     # RoundMode::Stochastic without seed
    ERR_QNT_SHAPE_MISMATCH = 9652,          # tensor shape incompatible with block/group/axis
    ERR_QNT_UNSUPPORTED_BACKEND = 9653,     # no kernel for this dtype on the target (e.g. NVFP4 on pre-Blackwell without emulation flag)
    ERR_QNT_ADAPTER_MISMATCH = 9654,        # .vtd base-hash mismatch
    ERR_QNT_FORMAT_VERSION = 9655,          # unsupported GGUF/vts/vtg version or tensor type
    ERR_QNT_SPARSITY_PATTERN = 9656,        # N:M pattern violated
    ERR_QNT_ACCURACY_GATE = 9657,           # post-quantization eval below accuracy_gate
    ERR_QNT_CODEC_CORRUPT = 9658,           # wcodec round-trip/CRC verification failed
    ERR_QNT_IO = 9659                       # file read/write failure wrapped from std::file / std::model
}
```

| Legacy ordinal name (registry rule 8.9) | Variant | Condition |
| :--- | :--- | :--- |
| `ERR_QNT_001` | `ERR_QNT_DTYPE_UNSUPPORTED`, `ERR_QNT_GROUP_SIZE_INVALID` | Unsupported `QuantDType` or incompatible `group_size` (not dividing `in_features`) |
| `ERR_QNT_003` | `ERR_QNT_CALIB_EMPTY`, `ERR_QNT_NONFINITE_STATS` | Calibration dataset empty or non-finite (`NaN`/`Inf`) activation statistics observed |
| `ERR_QNT_006` | `ERR_QNT_HESSIAN_NOT_PD` | `AutoGPTQ` Cholesky Hessian factorization non-positive-definite (increase `damp_percent`) |
| `ERR_QNT_009` | `ERR_QNT_BPW_INFEASIBLE` | `ExLlamaV2` target `bpw` infeasible for given layer bitwidths |
| `ERR_QNT_012` | `ERR_QNT_VMEM_TIER_ALLOC` | `bitsandbytes` `Params4bit` / `PagedAdamW8bit` `$vmem` tier allocation failure |
| `ERR_QNT_015` | `ERR_QNT_TUNING_EXHAUSTED` | `Intel Neural Compressor` accuracy-tuning exceeded `max_trials` without meeting `tolerable_loss` |
| `ERR_QNT_018` | `ERR_QNT_BASE_NOT_FROZEN` | `PEFT` / `QLoRA` base model unfrozen or non-`$param` adapter container (`E6001`) |
| `ERR_QNT_021` | `ERR_QNT_QDQ_UNSUPPORTED_OP` | `ONNX Runtime` / `ModelOpt` unsupported operator in `QDQ` graph export |
| `ERR_QNT_024` | `ERR_QNT_SCALE_SHAPE_MISMATCH` | Quantized `.vts` / `.vtg` / `.gguf` scale/zero-point shape mismatch on load |

Cross-library interplay: `E6001` (`DlError`) stays the compile-time/DL code; `E8301`-`E8317` VMEM codes are surfaced unchanged inside `ERR_QNT_VMEM_TIER_ALLOC` messages.

## 8.2 `$export`

```vetra
$export: {
    QuantDType, QuantGranularity, QuantScheme, AoLayout, RoundMode, QuantError, QParams, QuantReport, BlockQuantTensor, Observer,
    choose_qparams, quantize, dequantize, quantize_blockwise, dequantize_blockwise, pack_nibbles, unpack_nibbles, fake_quantize,
    PercentileObserver, MseObserver,
    Int8DynamicActivationInt8WeightConfig, Int8WeightOnlyConfig, Int4WeightOnlyConfig,
    Float8DynamicActivationFloat8WeightConfig, Float8WeightOnlyConfig, UIntxWeightOnlyConfig, Int8DynamicActivationInt4WeightConfig,
    AffineQuantizedTensor, TorchAoOps,
    BitsAndBytesConfig, Params4bit, Linear8bitLt, Linear4bit, PagedAdamW8bit, AdamW8bit, Lion8bit,
    AwqConfig, AwqQuantizer, WQLinear_GEMM, WQLinear_GEMV, WQLinear_Marlin,
    GptqConfig, GptqQuantizer, QuantLinearGptq,
    Exl2Config, Exl2Quantizer, Exl2CacheQ4, Exl2CacheQ6, Exl2CacheQ8,
    ImportanceMatrixBuilder, LlamaQuantizer, GgufSummary,
    HqqConfig, HqqQuantizer, AutoRoundConfig, AutoRoundQuantizer,
    LoraConfig, AdaLoraConfig, Ia3Config, PeftModel,
    OrtModelForCausalLM, OvModelForCausalLM, QuantoQuantizer,
    TuningCriterion, PostTrainingQuantConfig, IncQuantizer,
    ModelOptPreset, ModelOptQuantizer, OrtQuantFormat, OrtQuantizer,
    SmoothQuantTransform, SpinQuantHadamard, KvCacheQuantizer, KvCacheConfig, QuantizedKvCache,
    SparsityPattern, PruneConfig, Pruner,
    WeightCodecConfig, WeightCodec,
    $QuantLifecycleFSM, $state_qnt_unquantized, $state_qnt_observing, $state_qnt_solving,
    $state_qnt_packing, $state_qnt_tuning, $state_qnt_ready, $state_qnt_failed
}
```

---

# 9. LOSSLESS WEIGHT COMPRESSION (`$std::quant::wcodec`)

Quantized or `bfloat16` checkpoints are further compressible without loss because trained-weight exponents are highly skewed (the exponent byte of `bfloat16` carries roughly `2.6` bits of entropy out of `8`).

```vetra
$enum: WeightCodecKind : uint8 { ByteShuffleZstd = 0, ExponentAns = 1, NibbleAns = 2, Raw = 3 }

$struct: WeightCodecConfig {
    $var: kind: WeightCodecKind <- WeightCodecKind::ByteShuffleZstd;
    $var: zstd_level: i32 <- 3;
    $var: chunk_bytes: usize <- 4194304u;       # 4 MiB independent chunks => random access + parallel decode
    $var: verify: bool <- true;                 # decode-and-compare after encode
}

$cls: "WeightCodec" {
    $static $method: "compress"(const &$pbuf[uint8] raw, QuantDType dtype, const &WeightCodecConfig cfg) -> $handle[Result[$pbuf[uint8], QuantError]];       # ASYNC
    $static $method: "decompress"(const &$pbuf[uint8] packed) -> $handle[Result[$pbuf[uint8], QuantError]];                                                  # ASYNC; chunk-parallel
    $static $method: "ratio_estimate"(const &$pbuf[uint8] raw, QuantDType dtype) -> float64;                                                                 # COMPUTE; 1 MiB sample
}
```

- **Byte-plane split** (`ByteShuffleZstd`): for `bfloat16`/`float16` the high byte plane (sign + exponent bits) and low byte plane (mantissa) are separated, each compressed with `ZstdCodec` ([`std-compress-library.md`](../core/std-compress-library.md)); the high plane compresses to about `0.6` of its size, the low plane is nearly incompressible, giving roughly `0.66-0.70` overall for `bfloat16` LLM weights.
- **`ExponentAns`**: entropy codes only the exponent field with a static ANS table per chunk (DFloat11-style), sign and mantissa stored raw; decode is `O(n)` with a `4 KiB` table in `$tier0_cache`, bit-exact.
- **`NibbleAns`**: for 4-bit packed weights, ANS over nibbles; typical gain `3-8%`.
- All variants are **lossless** (`decompress(compress(x)) == x` bit-exact, verified when `verify`); a mismatch is `ERR_QNT_CODEC_CORRUPT`. Chunking makes decode parallel on the `$worker_pool` and lets the loader decompress straight into `$tier1_vram` through a `$tier2_dram` bounce buffer.
- Container: the codec output is wrapped in a `.vts` tensor entry flagged `compression = "wcodec/<kind>"` ([`std-model-format-and-serialization-library.md`](std-model-format-and-serialization-library.md)).

---

# 10. REFERENCE ADDENDUM: API CONTRACTS, PARITY MAP, EDGE CASES & TEST GUIDANCE

## 10.1 Cross-Language Parity Map

| Capability | C / C++ | Python | Rust | Java | Vetra `$std::quant` |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Integer cast with saturation | `std::clamp` + `static_cast` | `numpy.clip(...).astype` | `i8::saturating_from` / `clamp` | `Math.max/min` + cast | `quantize(x, qp, mode)` saturates to the dtype range |
| Rounding modes | `std::nearbyint`, `fesetround` | `numpy.rint` (half-even) | `f32::round_ties_even` | `Math.rint` | `RoundMode::{NearestEven, NearestAway, Floor, Ceil, TowardZero, Stochastic}` |
| Block-wise 4-bit (GGUF-style) | `ggml` | `bitsandbytes`, `llama.cpp` bindings | `candle` (`candle-core::quantized`) | none in `java.*` | GGUF `Q4_K` etc., NF4/FP4 group-wise packing via `$state_qnt_packing` |
| Post-training calibration | TensorRT calibrator (`IInt8EntropyCalibrator2`) | `torch.ao.quantization`, `onnxruntime.quantization` | `burn` quant | DJL | `MinMaxObserver`, `HistogramObserver`, `PercentileObserver`, `MseObserver`, `PerChannelMinMaxObserver` |
| Weight-only LLM PTQ | `llama.cpp quantize`, `ggml` | `AutoGPTQ`, `AutoAWQ`, `optimum`, `hqq`, `auto-round` | `candle` GGUF | none | `GptqQuantizer`, `AwqQuantizer`, `HqqQuantizer`, `AutoRoundQuantizer`, `LlamaQuantizer` |
| 8-bit/4-bit finetuning | -- | `bitsandbytes` + `peft` | none | none | `BitsAndBytesConfig`, `PeftModel`, `PagedAdamW8bit` |
| FP8 / FP4 block formats | CUTLASS, `cuda_fp8.h`, `cuda_fp4.h` | `torchao.float8`, `transformer_engine`, `modelopt` | none | none | `Float8*Config`, `BlockQuantTensor`, `ModelOptPreset::NVFP4_DEFAULT_CFG` |
| Sparsity | `cuSPARSELt` | `torch.sparse.to_sparse_semi_structured`, `torch.ao.pruning`, SparseGPT, Wanda | none | none | `sparsify_24`, `Pruner` |
| KV-cache quantization | `llama.cpp --cache-type-k q8_0` | `transformers` `QuantizedCache`, vLLM `kv_cache_dtype` | none | none | `QuantizedKvCache`, `Exl2CacheQ*`, `KvCacheQuantizer` |
| Lossless codecs | `zlib`, `zstd`, `lz4` C APIs | `zlib`, `lzma`, `bz2`, `zstandard`, ZipNN | `flate2`, `zstd` | `java.util.zip.Deflater` | `WeightCodec` over `$std::compress` (byte-plane split + Zstd/ANS) |
| Not provided | -- | `torch.ao` eager-mode FX graph-mode `prepare_fx` (replaced by PT2E); `pickle`-based quantized checkpoints | -- | -- | `.pt` quantized state-dict pickles are never loaded (use `.vts`) |

## 10.2 Contract Matrix

| Operation | Exec class | Complexity | Ownership | Thread-safety | Errors |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Observer `update(x)` | `COMPUTE` | `O(n)` per batch, SIMD min/max | Observer owns running `min`/`max` in `$pbuf` | Not thread-safe; use one observer per stream and `merge()` | `ERR_QNT_NONFINITE_STATS` (strict) |
| Observer `merge(other)` | `COMPUTE` | `O(channels)` | Consumes `other` | Safe when both are quiescent | -- |
| `quantize` / `dequantize` | `COMPUTE` (`ASYNC` off-host) | `O(n)` | Output is a new buffer unless `in_place: true` | Pure; safe concurrently | `ERR_QNT_SHAPE_MISMATCH`, `ERR_QNT_DTYPE_UNSUPPORTED` |
| GPTQ/AWQ/SmoothQuant solve | `ASYNC` | `O(layers · d³)` worst case (Hessian solve) | Holds calibration activations in `$vmem`; released at `$state_qnt_ready` | One solver per layer; layers may run in parallel on independent calibration streams | `ERR_QNT_HESSIAN_NOT_PD`, `$state_qnt_failed` |
| Pack / unpack | `COMPUTE` | `O(n)` | Packed slab is 64-byte aligned | Safe | `ERR_QNT_GROUP_SIZE_INVALID` |
| `WeightCodec::compress/decompress` | `ASYNC` | `O(n)`, chunk-parallel | new buffer | chunks independent | `ERR_QNT_CODEC_CORRUPT` |
| `QuantizedKvCache::append/read` | `COMPUTE` (host) / `ASYNC` (kernel) | `O(tokens · heads · head_dim)` | cache owns slab in the configured tier | one writer per layer, concurrent readers | `ERR_QNT_VMEM_TIER_ALLOC`, `ERR_QNT_SHAPE_MISMATCH` |
| `LlamaQuantizer::quantize_gguf` | `ASYNC` | `O(n)` | streams tensors (never maps the full model) | tensors quantized in parallel | `ERR_QNT_FORMAT_VERSION`, `ERR_QNT_DTYPE_UNSUPPORTED` |

## 10.3 Edge Cases

1. **Constant tensor** (`max == min`): scale is set so the constant is represented exactly (Section 2.1); no division by zero.
2. **NaN / Inf inputs**: observers ignore non-finite values and count them in `nonfinite_seen`; `quantize` maps NaN to the zero-point and ±Inf to the dtype extremes (documented, never UB). `strict` mode escalates to `ERR_QNT_NONFINITE_STATS`.
3. **Group size not dividing the last dimension**: the last group is shorter and carries its own scale; `group_size` must be a power of two between `16` and `1024`; GPTQ/AWQ/Marlin kernels additionally require `in_features % group_size == 0` (else `ERR_QNT_GROUP_SIZE_INVALID` and the layer is skipped in `QuantReport` when `skip_incompatible` is set).
4. **Symmetric vs. asymmetric**: symmetric int4 uses range `[-7, 7]` (the value `-8` is reserved), asymmetric uses `[0, 15]` with a zero-point.
5. **Stochastic rounding** requires an explicit seed; without one the call fails rather than silently using a global RNG.
6. **KV-cache quantization** keeps the most recent `residual_len` tokens in higher precision so decode quality does not degrade at the sequence tail.
7. **Round trip**: for every supported dtype, `dequantize(quantize(x))` error is bounded by `scale / 2` (nearest rounding) and this bound is a testable invariant.
8. **Tied embeddings**: `lm_head` tied to `embed_tokens` is quantized once when both are quantizable; mixed configs that quantize only one side break the tie and duplicate the tensor (accounted in `packed_bytes`).
9. **MoE experts**: each expert linear is quantized independently; routers/gates stay `float16` (never quantized by default; override via `filter_fn`).
10. **Re-quantizing a quantized GGUF** is refused unless `allow_requantize` (quality loss compounds); `IQ1_S`/`IQ2_*` without `imatrix` are `ERR_QNT_DTYPE_UNSUPPORTED`.
11. **Hardware gating**: `NVFP4`/`MXFP4` native GEMM needs Blackwell-class tensor cores; elsewhere the library either dequantizes in the prologue (when `allow_emulation` is set) or raises `ERR_QNT_UNSUPPORTED_BACKEND` at plan time (never at the first token).
12. **Accuracy gate**: `QuantReport::perplexity_delta` above `accuracy_gate` makes `quantize` return `ERR_QNT_ACCURACY_GATE` and keeps the original model (no partially quantized model is ever observable).

## 10.4 Worked Examples

### 10.4.1 Per-channel observer, quantize, verify bound

```vetra
$import: { $std::quant; $std::linalg; $std::dl; }

$fn: calibrate_and_check(&Tensor[f32] w) -> Result[void, QuantError] {
    $var: PerChannelMinMaxObserver obs <- PerChannelMinMaxObserver::new(0, "qint8");     # ch_axis, dtype (observer API: deploy library)
    obs.update(w);
    $var: QParams qp <- choose_qparams(w, QuantDType::QInt8, QuantGranularity::PerChannel, QuantScheme::Symmetric, Some(0u), None)?;

    $var: Tensor[i8]  q <- quantize(w, &qp, RoundMode::NearestEven, None)?;
    $var: Tensor[f32] r <- dequantize(&q, &qp)?;

    $var: f32 max_err <- (w - r).abs().max();
    assert_true(max_err <= qp.max_scale() * 0.5f32 + 1e-6f32);
    $ret Ok(());
}
```

### 10.4.2 Block-scaled MXFP4 round trip

```vetra
$fn: mxfp4_round_trip(&Tensor[f32] w) -> Result[float64, QuantError] {
    $var: BlockQuantTensor q <- quantize_blockwise(w, QuantDType::MXFP4, 32u)?;
    assert_eq(q.packed.len(), w.numel() / 2u);              # 4 bits per element
    assert_eq(q.scales.len(), w.numel() / 32u);             # one E8M0 byte per 32 elements
    $var: Tensor[f32] r <- dequantize_blockwise(&q)?;
    $ret Ok((w - r).abs().max() as float64);
}
```

### 10.4.3 GPTQ 4-bit with an accuracy gate and async export

```vetra
$fn: gptq_and_export(mut &Module model, &$list[TorchTensor[Any]] calib) -> Result[QuantReport, QuantError] {
    $var: GptqConfig cfg <- GptqConfig{ bits: 4u, group_size: 128u, desc_act: true, damp_percent: 0.01 };
    $var: QuantReport rep <- GptqQuantizer::quantize(model, &cfg, calib)?;      # sugar for quantize_async(...).await?
    $if (rep.effective_bpw > 4.6) { $ret Err(QuantError::ERR_QNT_ACCURACY_GATE); }
    AwqQuantizer::save_quantized(&model, "out/llama_gptq4", true)?;
    $ret Ok(rep);
}
```

## 10.5 Migration table

| From | Snippet | Vetra |
| :--- | :--- | :--- |
| `bitsandbytes` / `transformers` | `BitsAndBytesConfig(load_in_4bit=True, bnb_4bit_quant_type="nf4", bnb_4bit_use_double_quant=True)` | `BitsAndBytesConfig{ load_in_4bit: true, bnb_4bit_quant_type: "nf4", bnb_4bit_use_double_quant: true }` |
| `torchao` | `quantize_(model, int4_weight_only(group_size=128))` | `TorchAoOps::quantize_(model, Int4WeightOnlyConfig{ group_size: 128u }, None)?` |
| AutoGPTQ | `GPTQConfig(bits=4, group_size=128, desc_act=True)` | `GptqConfig{ bits: 4u, group_size: 128u, desc_act: true }` |
| llama.cpp | `./llama-quantize --imatrix im.dat model.gguf out.gguf Q4_K_M` | `LlamaQuantizer::quantize_gguf("model.gguf", "out.gguf", QuantDType::GGUF_Q4_K_M, Some("im.dat"), 8u, false, None)?` |
| PEFT | `get_peft_model(model, LoraConfig(r=16, target_modules=["q_proj"]))` | `PeftModel::get_peft_model(model, LoraConfig{ r: 16u, target_modules: ["q_proj"] })?` |
| ONNX Runtime | `quantize_dynamic(in, out, weight_type=QuantType.QUInt8)` | `OrtQuantizer::quantize_dynamic(in, out, QuantDType::QUInt8)?` |
| PyTorch | `torch.quantize_per_tensor(x, scale, zp, torch.qint8)` | `quantize(x, &qp, RoundMode::NearestEven, None)?` with per-tensor `qp` |
| C (`ggml`) | `ggml_quantize_chunk(GGML_TYPE_Q4_K, ...)` | `quantize_blockwise(x, QuantDType::GGUF_Q4_K_M, 256u)?` |

## 10.6 Test & Benchmark Guidance

```vetra
$test: "int8_per_channel_roundtrip_bound" {
    $var: Tensor[f32] w <- randn([64u, 256u], 3u64);
    $var: QParams qp <- choose_qparams(&w, QuantDType::QInt8, QuantGranularity::PerChannel, QuantScheme::Symmetric, Some(0u), None)?;
    $var: Tensor[i8] q <- quantize(&w, &qp, RoundMode::NearestEven, None)?;
    assert_true((w - dequantize(&q, &qp)?).abs().max() <= qp.max_scale() * 0.5f32 + 1e-7f32);
}

$test: "pack_unpack_identity_int4" {
    $var: Tensor[i8] q4 <- rand_int([128u], -8i8, 7i8, 5u64);
    assert_eq(unpack_nibbles(&pack_nibbles(&q4), true), q4);
}

$test: "stochastic_rounding_requires_seed" {
    $match (quantize(&w_small, &qp_small, RoundMode::Stochastic, None)) {
        Err(QuantError::ERR_QNT_ROUND_SEED_REQUIRED) => (),
        _ => $fail("seedless stochastic rounding must fail"),
    }
}

$bench: "quantize_int8_pertensor_1gib"(iterations: 5, warmup: 1) {
    black_box(quantize(&w_1gib, &qp_pt, RoundMode::NearestEven, None));
}

$bench: "wcodec_bf16_decode"(iterations: 5, warmup: 1) {
    black_box(WeightCodec::decompress(&packed_bf16).await);
}
```

- **Property tests**: random tensors across dtypes verify the `scale / 2` bound, idempotence (`quantize(dequantize(q)) == q`), and pack/unpack identity; `WeightCodec` round trip is bit-exact; GGUF block sizes match Section 1.2 byte counts exactly.
- **Accuracy gates**: compare task metric (perplexity, top-1) before/after; fail CI on a regression beyond a configured delta (`ERR_QNT_ACCURACY_GATE`).
- **Benchmarks**: GB/s for quantize, pack, unpack; tokens/s for quantized decode; compression ratio and wall time per codec level; calibration wall time vs `calib_rows`.
- **Cross-links**: [`std-model-format-and-serialization-library.md`](std-model-format-and-serialization-library.md) (`.vtg` / `.vts` storage of packed slabs), [`std-dl-distributed-compiler-deploy-library.md`](std-dl-distributed-compiler-deploy-library.md) (`torch.ao` observers), [`std-compress-library.md`](../core/std-compress-library.md), [`std-file-external-store-formats-library.md`](../file/std-file-external-store-formats-library.md), [`std-matrix-tensor-library.md`](../math/std-matrix-tensor-library.md).

> **Convention (`GAP-ML-06`)**: Floating-point tolerance assertions use `assert_close(a, b, rtol, atol)` as normatively specified in [`testing-and-benchmarking.md`](../../engines/testing-and-benchmarking.md).

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `QuantError` -> `@error_band("E9640..E9659")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

> **PENDING CONVENTION (R2-E1-02)**: `RoundMode::Stochastic` seeding by `(seed, flat_index)` counter generator, the `accuracy_gate` / `allow_emulation` / `skip_incompatible` option names, and the `wcodec` container flag `compression = "wcodec/<kind>"` are proposed shapes (no upstream equivalent has identical semantics). Logged in `gaps/E1.md`.
