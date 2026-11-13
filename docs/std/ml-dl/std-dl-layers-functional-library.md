# DL PACKAGE MEMBER: LAYERS, `nn.functional`, INIT, LOSSES & KERAS LAYERS ($std::dl::nn, functional, keras.layers)

- **NOTE (forward pass and eval mode, R3)**: the forward pass of every model class, layer, transform and `$pl`/`$ppl` stage in this document is the `$fw` special method, invoked as the direct object call `obj(x)` (never `obj.forward(x)`); the evaluation mode switch is `$eval` / `.eval()` (counterpart `train()`). Normative definition: [`std-dl-library.md` Sections 3.2 and 3.3](std-dl-library.md).
- **NOTE**: Member #2 of the **`std-dl`** Standard Library Package ([`std-dl-library.md`](std-dl-library.md), `$default` scope). Covers complete **PyTorch (`torch.nn`, `torch.nn.functional`, `torch.nn.init`, `torch.nn.utils`)** and **TensorFlow / Keras (`tf.keras.layers`, `tf.keras.losses`, `tf.keras.activations`, `tf.keras.initializers`, `tf.keras.regularizers`, `tf.keras.constraints`)** parity—strictly excluding raw matrix/tensor math already defined in [`$std::linalg`](../math/std-matrix-tensor-library.md).
- **NOTE**: All trainable layer weights live in **`$param`**, running stats & masks live in **`$pbuf`**, sub-layer collections live in **`$plist` / `$pdict`**, sparse embeddings emit **`$pslice`**, sequence unrolls use **`$parray`**, and intermediate activations/gradients live in **`$preg`**.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax (`__xxx`) is strictly forbidden.

- **NOTE (round 2)**: printed `-> R` constructors and `$fw` methods are shorthand; the effective type of `new` and `$fw` is `Result[R, DlLayerError]` (`PENDING CONVENTION R2-E2-01`, defined in [`std-dl-distributed-compiler-deploy-library.md`](std-dl-distributed-compiler-deploy-library.md)). Methods carry no explicit receiver parameter; the instance is reached through `$cslf` in bodies. Layers whose constructor lists only the first few arguments of the upstream signature (`Conv2d`, `MaxPool2d`, ...) accept the remaining upstream options through the option structs of Sections 1.1 and 3.2.

## Table of contents

0. Execution classes, parameter/buffer model, errors (`DlLayerError`)
1. Linear, convolution, pooling, padding & normalization (1.1 shape/arithmetic rules, 1.2 normalization semantics, 1.3 initialisation defaults)
2. Recurrent, attention, transformers, embeddings, dropout (2.1 recurrent cells, 2.2 attention & positions, 2.3 FFN/MoE/SSM, 2.4 embeddings & dropout)
3. Activations, functional kernels, losses, init, regularizers, `nn.utils` (3.1 activation formulas, 3.2 loss semantics, 3.3 init math, 3.4 utils)
4. Reference: parity map, contract matrix, edge cases, examples, tests, migration

---

# 0. EXECUTION CLASSES, PARAMETER MODEL & ERRORS

## 0.1 Execution classes and containers

| Class | APIs | Rule |
| :-: | :--- | :--- |
| **COMPUTE** | every layer `new`, `$fw`, functional kernel, loss `$fw`, `NNInit::*`, `NNUtils::*` | runs on the calling `$routine`; device kernels are enqueued on the tensor engine's stream and the output tensor carries its own readiness, so the call never parks an OS thread. |
| **ASYNC** | `SyncBatchNorm` statistics all-reduce (inside `$fw`, transparent), `*Lookup::adapt`/`NormalizationLayer::adapt` over a stream, `LazyLinear/LazyConv*` shape inference is COMPUTE (first forward) | returns/awaits `$handle` only where a collective or stream is involved; `adapt(data)` is ASYNC when `data` is a `TfDataset`. |
| **SYNC-GATE** | none | no layer owns a top-half ISR, page-table commit or durability fence. |

Container rules (from [`std-dl-library.md`](std-dl-library.md)): trainable weights are `$param`, running statistics/masks/caches are `$pbuf` (checkpointed, not optimised), activations/gradients are `$preg`. `$fw` takes `&$preg` (borrowed) and returns a new `$preg` that is connected to the tape; `.eval()` mode makes `$fw` pure and safe to call concurrently from many routines; `train()` mode mutates `$pbuf` (BatchNorm running stats, RNG state of dropout) and is exclusive per module instance.

## 0.2 Errors (`DlLayerError`, band `E6270..E6329`)

```vetra
@error_band("E6270..E6329")
$enum: DlLayerError {
    ERR_DLLAYER_INVALID_CONFIG,        # in_channels % groups != 0, kernel_size == 0, stride == 0, negative padding
    ERR_DLLAYER_OUTPUT_SIZE,           # computed output spatial size <= 0 (kernel larger than padded input)
    ERR_DLLAYER_PADDING_MODE,          # unknown padding mode/string, reflection pad >= input size, "same" with even kernel and stride > 1
    ERR_DLLAYER_BATCH_TOO_SMALL,       # BatchNorm/InstanceNorm train-mode with one value per channel (variance undefined)
    ERR_DLLAYER_NORM_SHAPE,            # normalized_shape / num_features / num_channels does not match the input
    ERR_DLLAYER_GROUPS_INDIVISIBLE,    # GroupNorm: num_channels % num_groups != 0
    ERR_DLLAYER_MASK_SHAPE,            # attention mask not broadcastable to [B, H, Sq, Sk]
    ERR_DLLAYER_HEAD_DIM,              # embed_dim % num_heads != 0, or num_heads % num_kv_heads != 0
    ERR_DLLAYER_SDPA_BACKEND,          # requested SdpaBackend unavailable for dtype/head_dim/device
    ERR_DLLAYER_KV_CACHE_FULL,         # StaticKVCache update beyond max_seq_len
    ERR_DLLAYER_PACKED_ORDER,          # pack_padded_sequence(enforce_sorted=true) with non-descending lengths
    ERR_DLLAYER_SEQUENCE_LENGTH,       # length 0 or longer than the padded dimension
    ERR_DLLAYER_INDEX_RANGE,           # embedding index / class target outside [0, n) and not padding_idx / ignore_index
    ERR_DLLAYER_REDUCTION,             # reduction not in {"none","mean","sum","batchmean"}
    ERR_DLLAYER_CTC_FEASIBILITY,       # CTC target cannot be aligned (input_length < target_length + repeats) with zero_infinity=false
    ERR_DLLAYER_INIT_FAN,              # fan_in/fan_out computes to 0 (tensor with < 2 dims for xavier/kaiming)
    ERR_DLLAYER_INIT_NONLINEARITY,     # unknown nonlinearity for calculate_gain / kaiming
    ERR_DLLAYER_PROBABILITY,           # dropout p / drop rate outside [0, 1]
    ERR_DLLAYER_INPLACE_ON_LEAF,       # inplace=true on a tensor that requires grad and is a leaf, or whose value the tape still needs
    ERR_DLLAYER_PRUNE_AMOUNT,          # prune amount outside [0, 1] (fraction) or > numel (count)
    ERR_DLLAYER_PARAMETRIZATION,       # conflicting/missing parametrization on a tensor
    ERR_DLLAYER_ROUTER_TOPK,           # top_k > num_experts
    ERR_DLLAYER_MOE_CAPACITY,          # expert capacity overflow with drop policy "error"
    ERR_DLLAYER_NONFINITE_NORM,        # clip_grad_norm_ with error_if_nonfinite and total norm NaN/Inf
    ERR_DLLAYER_LAZY_UNINITIALIZED     # Lazy* module used (state_dict, optimizer, parameters()) before its first forward
}
```

Numbered `E6270`..`E6293` in declaration order. `DlError::ShapeMismatchForwardError` (`E6012`) stays the error for a forward whose input rank/feature dimension disagrees with the layer; `DlLayerError` covers configuration, numerical-domain and layer-specific failures.

---


# 1. LINEAR, CONVOLUTION, POOLING, PADDING & NORMALIZATION LAYERS (`$std::dl::nn`, `keras.layers`)

```vetra
# Linear, Bilinear, Identity & Merge Layers
$cls: "Identity"     { $mtd: "new"() -> Identity; $mtd: $fw(&$preg[float32] x) -> $preg[float32]; }
$cls: "Linear"       { $field: $param[float32] weight; $field: Option[$param[float32]] bias; $mtd: "new"(usize in_features, usize out_features, bool bias <- true) -> Linear; $mtd: $fw(&$preg[float32] x) -> $preg[float32]; }
$cls: "LazyLinear"   { $mtd: "new"(usize out_features, bool bias <- true) -> LazyLinear; }
$cls: "Bilinear"     { $field: $param[float32] weight; $field: Option[$param[float32]] bias; $mtd: "new"(usize in1, usize in2, usize out_features, bool bias <- true) -> Bilinear; }
$cls: "Dense"        { $field: $param[float32] kernel; $field: Option[$param[float32]] bias; $mtd: "new"(usize units, Option[str] activation <- None, bool use_bias <- true) -> Dense; }
$cls: "EinsumDense"  { $field: $param[float32] kernel; $mtd: "new"(str equation, &$arr[Option[usize]] output_shape, Option[str] bias_axes <- None) -> EinsumDense; }
$cls: "Concatenate"  { $mtd: "new"(i32 axis <- -1) -> Concatenate; }
$cls: "AddLayer"     { $mtd: "new"() -> AddLayer; }
$cls: "SubtractLayer"{ $mtd: "new"() -> SubtractLayer; }
$cls: "MultiplyLayer"{ $mtd: "new"() -> MultiplyLayer; }
$cls: "AverageLayer" { $mtd: "new"() -> AverageLayer; }
$cls: "MaximumLayer" { $mtd: "new"() -> MaximumLayer; }
$cls: "MinimumLayer" { $mtd: "new"() -> MinimumLayer; }
$cls: "DotLayer"     { $mtd: "new"(i32 axes <- -1, bool normalize <- false) -> DotLayer; }

# Convolution & Transpose Convolution (PyTorch Conv1d..3d / Lazy / Transpose / Unfold / Fold + Keras Conv / Separable / Depthwise)
$cls: "Conv1d"           { $field: $param[float32] weight; $field: Option[$param[float32]] bias; $mtd: "new"(usize in_c, usize out_c, usize kernel_size, usize stride <- 1u, str padding <- "0", usize dilation <- 1u, usize groups <- 1u, bool bias <- true) -> Conv1d; }
$cls: "Conv2d"           { $field: $param[float32] weight; $field: Option[$param[float32]] bias; $mtd: "new"(usize in_c, usize out_c, (usize, usize) kernel_size, (usize, usize) stride <- (1u, 1u), (usize, usize) padding <- (0u, 0u), usize groups <- 1u, bool bias <- true) -> Conv2d; }
$cls: "Conv3d"           { $field: $param[float32] weight; $field: Option[$param[float32]] bias; $mtd: "new"(usize in_c, usize out_c, (usize, usize, usize) kernel_size, (usize, usize, usize) stride <- (1u, 1u, 1u)) -> Conv3d; }
$cls: "LazyConv1d"       { $mtd: "new"(usize out_c, usize kernel_size) -> LazyConv1d; }
$cls: "LazyConv2d"       { $mtd: "new"(usize out_c, (usize, usize) kernel_size) -> LazyConv2d; }
$cls: "LazyConv3d"       { $mtd: "new"(usize out_c, (usize, usize, usize) kernel_size) -> LazyConv3d; }
$cls: "ConvTranspose1d"  { $field: $param[float32] weight; $mtd: "new"(usize in_c, usize out_c, usize kernel_size, usize stride <- 1u) -> ConvTranspose1d; }
$cls: "ConvTranspose2d"  { $field: $param[float32] weight; $mtd: "new"(usize in_c, usize out_c, (usize, usize) kernel_size, (usize, usize) stride <- (1u, 1u)) -> ConvTranspose2d; }
$cls: "ConvTranspose3d"  { $field: $param[float32] weight; $mtd: "new"(usize in_c, usize out_c, (usize, usize, usize) kernel_size) -> ConvTranspose3d; }
$cls: "SeparableConv1D"  { $field: $param[float32] depthwise_kernel; $field: $param[float32] pointwise_kernel; $mtd: "new"(usize filters, usize kernel_size) -> SeparableConv1D; }
$cls: "SeparableConv2D"  { $field: $param[float32] depthwise_kernel; $field: $param[float32] pointwise_kernel; $mtd: "new"(usize filters, (usize, usize) kernel_size) -> SeparableConv2D; }
$cls: "DepthwiseConv1D"  { $field: $param[float32] depthwise_kernel; $mtd: "new"(usize kernel_size, usize depth_multiplier <- 1u) -> DepthwiseConv1D; }
$cls: "DepthwiseConv2D"  { $field: $param[float32] depthwise_kernel; $mtd: "new"((usize, usize) kernel_size, usize depth_multiplier <- 1u) -> DepthwiseConv2D; }
$cls: "Unfold"           { $mtd: "new"((usize, usize) kernel_size, (usize, usize) dilation <- (1u, 1u), (usize, usize) padding <- (0u, 0u), (usize, usize) stride <- (1u, 1u)) -> Unfold; }
$cls: "Fold"             { $mtd: "new"((usize, usize) output_size, (usize, usize) kernel_size) -> Fold; }

# Pooling, Adaptive Pooling, Upsampling, Padding & Image Preprocessing Layers
$cls: "MaxPool1d"           { $mtd: "new"(usize kernel_size, Option[usize] stride <- None, bool return_indices <- false) -> MaxPool1d; }
$cls: "MaxPool2d"           { $mtd: "new"((usize, usize) kernel_size, Option[(usize, usize)] stride <- None, bool return_indices <- false) -> MaxPool2d; }
$cls: "MaxPool3d"           { $mtd: "new"((usize, usize, usize) kernel_size) -> MaxPool3d; }
$cls: "MaxUnpool1d"         { $mtd: "new"(usize kernel_size) -> MaxUnpool1d; }
$cls: "MaxUnpool2d"         { $mtd: "new"((usize, usize) kernel_size) -> MaxUnpool2d; }
$cls: "MaxUnpool3d"         { $mtd: "new"((usize, usize, usize) kernel_size) -> MaxUnpool3d; }
$cls: "AvgPool1d"           { $mtd: "new"(usize kernel_size) -> AvgPool1d; }
$cls: "AvgPool2d"           { $mtd: "new"((usize, usize) kernel_size) -> AvgPool2d; }
$cls: "AvgPool3d"           { $mtd: "new"((usize, usize, usize) kernel_size) -> AvgPool3d; }
$cls: "FractionalMaxPool2d" { $mtd: "new"((usize, usize) kernel_size, Option[(float64, float64)] output_ratio <- None) -> FractionalMaxPool2d; }
$cls: "LPPool1d"            { $mtd: "new"(float64 norm_type, usize kernel_size) -> LPPool1d; }
$cls: "LPPool2d"            { $mtd: "new"(float64 norm_type, (usize, usize) kernel_size) -> LPPool2d; }
$cls: "AdaptiveMaxPool1d"   { $mtd: "new"(usize output_size) -> AdaptiveMaxPool1d; }
$cls: "AdaptiveMaxPool2d"   { $mtd: "new"((usize, usize) output_size) -> AdaptiveMaxPool2d; }
$cls: "AdaptiveMaxPool3d"   { $mtd: "new"((usize, usize, usize) output_size) -> AdaptiveMaxPool3d; }
$cls: "AdaptiveAvgPool1d"   { $mtd: "new"(usize output_size) -> AdaptiveAvgPool1d; }
$cls: "AdaptiveAvgPool2d"   { $mtd: "new"((usize, usize) output_size) -> AdaptiveAvgPool2d; }
$cls: "AdaptiveAvgPool3d"   { $mtd: "new"((usize, usize, usize) output_size) -> AdaptiveAvgPool3d; }
$cls: "GlobalMaxPooling1D"  { $mtd: "new"() -> GlobalMaxPooling1D; }
$cls: "GlobalMaxPooling2D"  { $mtd: "new"() -> GlobalMaxPooling2D; }
$cls: "GlobalAveragePooling1D" { $mtd: "new"() -> GlobalAveragePooling1D; }
$cls: "GlobalAveragePooling2D" { $mtd: "new"() -> GlobalAveragePooling2D; }
$cls: "PixelShuffle"        { $mtd: "new"(usize upscale_factor) -> PixelShuffle; }
$cls: "PixelUnshuffle"      { $mtd: "new"(usize downscale_factor) -> PixelUnshuffle; }
$cls: "Upsample"            { $mtd: "new"(Option[float64] scale_factor <- None, str mode <- "nearest", bool align_corners <- false) -> Upsample; }
# Exhaustive PyTorch Padding Layers (ZeroPad1d..3d, ReflectionPad1d..3d, ReplicationPad1d..3d, ConstantPad1d..3d, CircularPad1d..3d)
$cls: "ZeroPad1d"        { $mtd: "new"((usize, usize) padding) -> ZeroPad1d; }
$cls: "ZeroPad2d"        { $mtd: "new"((usize, usize, usize, usize) padding) -> ZeroPad2d; }
$cls: "ZeroPad3d"        { $mtd: "new"(&$arr[usize] padding) -> ZeroPad3d; }
$cls: "ReflectionPad1d"  { $mtd: "new"((usize, usize) padding) -> ReflectionPad1d; }
$cls: "ReflectionPad2d"  { $mtd: "new"((usize, usize, usize, usize) padding) -> ReflectionPad2d; }
$cls: "ReflectionPad3d"  { $mtd: "new"(&$arr[usize] padding) -> ReflectionPad3d; }
$cls: "ReplicationPad1d" { $mtd: "new"((usize, usize) padding) -> ReplicationPad1d; }
$cls: "ReplicationPad2d" { $mtd: "new"((usize, usize, usize, usize) padding) -> ReplicationPad2d; }
$cls: "ReplicationPad3d" { $mtd: "new"(&$arr[usize] padding) -> ReplicationPad3d; }
$cls: "ConstantPad1d"    { $mtd: "new"((usize, usize) padding, float64 value) -> ConstantPad1d; }
$cls: "ConstantPad2d"    { $mtd: "new"((usize, usize, usize, usize) padding, float64 value) -> ConstantPad2d; }
$cls: "ConstantPad3d"    { $mtd: "new"(&$arr[usize] padding, float64 value) -> ConstantPad3d; }
$cls: "CircularPad1d"    { $mtd: "new"((usize, usize) padding) -> CircularPad1d; }
$cls: "CircularPad2d"    { $mtd: "new"((usize, usize, usize, usize) padding) -> CircularPad2d; }
$cls: "CircularPad3d"    { $mtd: "new"(&$arr[usize] padding) -> CircularPad3d; }
$cls: "PaddingLayers"    { $mtd: "pad_nd"(&$preg[float32] input, &$arr[i64] pad, str mode <- "constant", float64 value <- 0.0) -> $preg[float32]; }

# Keras Pooling, Normalization, Wrapper, Preprocessing & Image Augmentation Layers
$cls: "MaxPooling1D"         { $mtd: "new"(usize pool_size <- 2u) -> MaxPooling1D; }
$cls: "MaxPooling2D"         { $mtd: "new"((usize, usize) pool_size <- (2u, 2u)) -> MaxPooling2D; }
$cls: "MaxPooling3D"         { $mtd: "new"((usize, usize, usize) pool_size <- (2u, 2u, 2u)) -> MaxPooling3D; }
$cls: "AveragePooling1D"     { $mtd: "new"(usize pool_size <- 2u) -> AveragePooling1D; }
$cls: "AveragePooling2D"     { $mtd: "new"((usize, usize) pool_size <- (2u, 2u)) -> AveragePooling2D; }
$cls: "AveragePooling3D"     { $mtd: "new"((usize, usize, usize) pool_size <- (2u, 2u, 2u)) -> AveragePooling3D; }
$cls: "GlobalMaxPooling3D"   { $mtd: "new"() -> GlobalMaxPooling3D; }
$cls: "GlobalAveragePooling3D"{ $mtd: "new"() -> GlobalAveragePooling3D; }
$cls: "Conv1DTranspose"      { $field: $param[float32] kernel; $mtd: "new"(usize filters, usize kernel_size, usize strides <- 1u) -> Conv1DTranspose; }
$cls: "Conv2DTranspose"      { $field: $param[float32] kernel; $mtd: "new"(usize filters, (usize, usize) kernel_size, (usize, usize) strides <- (1u, 1u)) -> Conv2DTranspose; }
$cls: "Conv3DTranspose"      { $field: $param[float32] kernel; $mtd: "new"(usize filters, (usize, usize, usize) kernel_size) -> Conv3DTranspose; }
$cls: "BatchNormalization"   { $field: $param[float32] gamma; $field: $param[float32] beta; $field: $pbuf[float32] moving_mean; $field: $pbuf[float32] moving_variance; $mtd: "new"(i32 axis <- -1, float64 momentum <- 0.99, float64 epsilon <- 1e-3) -> BatchNormalization; }
$cls: "LayerNormalization"   { $field: $param[float32] gamma; $field: $param[float32] beta; $mtd: "new"(i32 axis <- -1, float64 epsilon <- 1e-3) -> LayerNormalization; }
$cls: "GroupNormalization"   { $field: $param[float32] gamma; $field: $param[float32] beta; $mtd: "new"(usize groups <- 32u, i32 axis <- -1) -> GroupNormalization; }
$cls: "SpectralNormalization"{ $mtd: "new"(KerasLayer layer, usize power_iterations <- 1u) -> SpectralNormalization; }
$cls: "WeightNormalization"  { $mtd: "new"(KerasLayer layer, i32 data_init_axis <- -1) -> WeightNormalization; }
$cls: "CategoryEncoding"     { $mtd: "new"(usize num_tokens, str output_mode <- "multi_hot") -> CategoryEncoding; }
$cls: "Discretization"       { $field: $pbuf[float64] bin_boundaries; $mtd: "new"(&$arr[float64] bin_boundaries) -> Discretization; }
$cls: "Hashing"              { $mtd: "new"(usize num_bins) -> Hashing; }
$cls: "IntegerLookup"        { $field: $pbuf[i64] vocab; $mtd: "new"(Option[usize] max_tokens <- None) -> IntegerLookup; $mtd: "adapt"(Any data) -> void; }
$cls: "StringLookup"         { $field: $pbuf[str] vocab; $mtd: "new"(Option[usize] max_tokens <- None) -> StringLookup; $mtd: "adapt"(Any data) -> void; }
$cls: "NormalizationLayer"   { $field: $pbuf[float32] mean; $field: $pbuf[float32] variance; $mtd: "new"(i32 axis <- -1) -> NormalizationLayer; $mtd: "adapt"(Any data) -> void; }
$cls: "RandomFlip"           { $mtd: "new"(str mode <- "horizontal_and_vertical") -> RandomFlip; }
$cls: "RandomRotation"       { $mtd: "new"(float64 factor) -> RandomRotation; }
$cls: "RandomZoom"           { $mtd: "new"(float64 height_factor) -> RandomZoom; }
$cls: "RandomContrast"       { $mtd: "new"(float64 factor) -> RandomContrast; }
$cls: "RandomCrop"           { $mtd: "new"(usize height, usize width) -> RandomCrop; }
$cls: "RandomBrightness"     { $mtd: "new"(float64 factor) -> RandomBrightness; }
$cls: "ActivityRegularization"{ $mtd: "new"(float64 l1 <- 0.0, float64 l2 <- 0.0) -> ActivityRegularization; }
$cls: "LambdaLayer"          { $mtd: "new"(Fn[$preg[float32](&$preg[float32])] function) -> LambdaLayer; }
$cls: "WrapperLayer"         { $field: KerasLayer layer; $mtd: "new"(KerasLayer layer) -> WrapperLayer; }
$cls: "Flatten"             { $mtd: "new"(i32 start_dim <- 1, i32 end_dim <- -1) -> Flatten; }
$cls: "Unflatten"           { $mtd: "new"(i32 dim, &$arr[usize] unflattened_size) -> Unflatten; }
$cls: "ReshapeLayer"        { $mtd: "new"(&$arr[i64] target_shape) -> ReshapeLayer; }
$cls: "PermuteLayer"        { $mtd: "new"(&$arr[usize] dims) -> PermuteLayer; }
$cls: "RepeatVector"        { $mtd: "new"(usize n) -> RepeatVector; }
$cls: "Cropping2D"          { $mtd: "new"(((usize, usize), (usize, usize)) cropping) -> Cropping2D; }
$cls: "MaskingLayer"        { $mtd: "new"(float64 mask_value <- 0.0) -> MaskingLayer; }
$cls: "Resizing"            { $mtd: "new"(usize height, usize width, str interpolation <- "bilinear") -> Resizing; }
$cls: "Rescaling"           { $mtd: "new"(float64 scale, float64 offset <- 0.0) -> Rescaling; }
$cls: "CenterCrop"          { $mtd: "new"(usize height, usize width) -> CenterCrop; }

# Normalization Layers ($param gamma/beta + $pbuf running_mean/running_var/num_batches_tracked)
$cls: "BatchNorm1d"       { $field: $param[float32] weight; $field: $param[float32] bias; $field: $pbuf[float32] running_mean; $field: $pbuf[float32] running_var; $field: $pbuf[i64] num_batches_tracked; $mtd: "new"(usize num_features, float64 eps <- 1e-5, float64 momentum <- 0.1, bool affine <- true, bool track_running_stats <- true) -> BatchNorm1d; }
$cls: "BatchNorm2d"       { $field: $param[float32] weight; $field: $param[float32] bias; $field: $pbuf[float32] running_mean; $field: $pbuf[float32] running_var; $mtd: "new"(usize num_features, float64 eps <- 1e-5, float64 momentum <- 0.1) -> BatchNorm2d; }
$cls: "BatchNorm3d"       { $field: $param[float32] weight; $field: $param[float32] bias; $field: $pbuf[float32] running_mean; $field: $pbuf[float32] running_var; $mtd: "new"(usize num_features, float64 eps <- 1e-5, float64 momentum <- 0.1) -> BatchNorm3d; }
$cls: "SyncBatchNorm"     { $mtd: "new"(usize num_features, float64 eps <- 1e-5) -> SyncBatchNorm; $static $method: "convert_sync_batchnorm"(Module module) -> Module; }
$cls: "GroupNorm"         { $field: $param[float32] weight; $field: $param[float32] bias; $mtd: "new"(usize num_groups, usize num_channels, float64 eps <- 1e-5, bool affine <- true) -> GroupNorm; }
$cls: "InstanceNorm1d"    { $mtd: "new"(usize num_features, float64 eps <- 1e-5, bool affine <- false) -> InstanceNorm1d; }
$cls: "InstanceNorm2d"    { $mtd: "new"(usize num_features, float64 eps <- 1e-5, bool affine <- false) -> InstanceNorm2d; }
$cls: "InstanceNorm3d"    { $mtd: "new"(usize num_features, float64 eps <- 1e-5, bool affine <- false) -> InstanceNorm3d; }
$cls: "LayerNorm"         { $field: $param[float32] weight; $field: $param[float32] bias; $mtd: "new"(&$arr[usize] normalized_shape, float64 eps <- 1e-5, bool elementwise_affine <- true) -> LayerNorm; }
$cls: "RMSNorm"           { $field: $param[float32] weight; $mtd: "new"(&$arr[usize] normalized_shape, Option[float64] eps <- None, bool elementwise_affine <- true) -> RMSNorm; }
$cls: "LocalResponseNorm" { $mtd: "new"(usize size, float64 alpha <- 1e-4, float64 beta <- 0.75, float64 k <- 1.0) -> LocalResponseNorm; }
$cls: "UnitNormalization" { $mtd: "new"(i32 axis <- -1) -> UnitNormalization; }
```


## 1.1 Shape arithmetic, option structs and parameter counts

```vetra
$struct: ConvOptions {
    (usize, usize, usize) dilation <- (1usize, 1usize, 1usize);     # unused trailing dims ignored for 1d/2d
    str padding_mode <- "zeros";                                     # "zeros" | "reflect" | "replicate" | "circular"
    str padding <- "valid";                                          # "valid" | "same" | numeric via the tuple form of the constructor
    (usize, usize, usize) output_padding <- (0usize, 0usize, 0usize);# transposed convs only
    bool channels_last <- false;                                     # NHWC memory layout (logical shape unchanged)
}

$struct: PoolOptions {
    Option[(usize, usize, usize)] padding <- None;
    (usize, usize, usize) dilation <- (1usize, 1usize, 1usize);
    bool ceil_mode <- false;
    bool count_include_pad <- true;                                  # AvgPool
    Option[usize] divisor_override <- None;                          # AvgPool
}

$fn:"with_conv_options"(Module conv, &ConvOptions o) -> Result[Module, DlLayerError];     # applies upstream options not in the short constructor
$fn:"with_pool_options"(Module pool, &PoolOptions o) -> Result[Module, DlLayerError];
$fn:"count_parameters"(&Module m, bool trainable_only <- true) -> usize;
```

| Layer | Output size (per spatial dim `i`) | Parameters |
| :--- | :--- | :--- |
| `Conv{1,2,3}d` | `floor((I + 2P - D(K-1) - 1)/S) + 1` | `C_out · (C_in/g) · ΠK (+ C_out)` |
| `ConvTranspose{1,2,3}d` | `(I-1)S - 2P + D(K-1) + output_padding + 1` | `C_in · (C_out/g) · ΠK (+ C_out)` |
| `SeparableConv` | depthwise then pointwise | `C_in·K + C_in·filters` (+ bias) |
| `DepthwiseConv` | `groups = C_in` | `C_in · depth_multiplier · K` |
| `MaxPool/AvgPool` | `floor((I + 2P - D(K-1) - 1)/S) + 1` (`ceil` with `ceil_mode`; the last window must start inside the input or padding) | 0 |
| `AdaptiveAvg/MaxPool` | exactly `output_size`; window `i` spans `[floor(i·I/O), ceil((i+1)·I/O))` | 0 |
| `Upsample` | `floor(I · scale)` (or `size`) | 0 |
| `Linear` / `Dense` | last dim `in -> out`, leading dims preserved | `in·out (+ out)` |
| `Embedding` | `indices` shape `+ [dim]` | `num_embeddings · dim` |

- `padding <- "same"` yields output size `ceil(I/S)` (only `S = 1` guarantees `O = I`); total padding `D(K-1)` is split with the extra element on the **end** side when odd. Transposed convolution with `groups > 1` requires `C_in % g == 0`. `padding_mode != "zeros"` pads explicitly before the convolution (reflection padding requires `pad < I`, else `ERR_DLLAYER_PADDING_MODE`).
- `in_channels % groups == 0 && out_channels % groups == 0` is checked at construction (`ERR_DLLAYER_INVALID_CONFIG`); a computed output size `<= 0` is `ERR_DLLAYER_OUTPUT_SIZE` at the first `$fw`.
- `MaxPool(return_indices <- true)` returns flat per-plane argmax indices consumed by `MaxUnpool`; `MaxUnpool` zero-fills non-maximum positions. `FractionalMaxPool2d` draws pseudo-random window boundaries per forward (`_random_samples` reproducible from the module RNG).
- `Fold`/`Unfold` are im2col/col2im: `Unfold` output `[B, C·ΠK, L]`, `L = Π output_size`; `Fold(Unfold(x))` equals `x` multiplied by the per-position overlap count.
- `PixelShuffle(r)`: `[B, C·r², H, W] -> [B, C, H·r, W·r]` (depth-to-space); `PixelUnshuffle` is the inverse.
- Lazy layers (`LazyLinear`, `LazyConv*`) infer `in_features`/`in_channels` from the first `$fw` input; before that, parameters are *uninitialised placeholders*: calling `parameters()`, an optimizer constructor or `state_dict()` on them is `ERR_DLLAYER_LAZY_UNINITIALIZED` (the legacy `DlError::UninitializedLazyParameterError` is raised by the container layer; this error is the layer-level report). Run one dummy forward before constructing the optimizer.
- Keras-style layers use `channels_last` (`data_format <- "channels_last"`) and `padding <- "valid"|"same"`; `Dense(units, activation)` applies the named activation after the affine map; merge layers (`Concatenate`, `AddLayer`, ...) require equal shapes (except along the concat axis), else `ShapeMismatchForwardError`.
- `ReshapeLayer(target_shape)` allows one `-1` (inferred); `Cropping2D`, `RepeatVector(n)` (`[B, F] -> [B, n, F]`), `MaskingLayer(mask_value)` (produces a boolean mask propagated to downstream recurrent/attention layers, skipping timesteps where all features equal `mask_value`).
- Preprocessing layers (`Resizing`, `Rescaling`, `CenterCrop`, `Discretization`, `Hashing`, `*Lookup`, `NormalizationLayer`) are **stateful-at-adapt, stateless-at-run**: `adapt` computes `$pbuf` statistics/vocab once; `$fw` is a pure function; `Random*` augmentation layers are identity in `.eval()`.

## 1.2 Normalization semantics

| Layer | Statistics over | Training output | Eval output | Running-stat update |
| :--- | :--- | :--- | :--- | :--- |
| `BatchNorm{1,2,3}d` | `(N, spatial)` per channel | `γ (x-μ_B)/√(σ²_B+ε) + β` (biased `σ²_B`) | uses `running_mean/var` | `r <- (1-m) r + m · stat`, **unbiased** variance for `running_var`, `m <- 0.1` (momentum is the weight of the new batch); `momentum <- None` = cumulative average via `num_batches_tracked` |
| `BatchNormalization` (Keras) | same | same | same | `r <- m r + (1-m) stat`, `m <- 0.99` (momentum is the weight of the *old* value), `ε <- 1e-3` |
| `SyncBatchNorm` | `(N, spatial)` across **all ranks** of the process group | all-reduce of `Σx`, `Σx²`, `count` (one fused ASYNC all-reduce per layer) | as BN | as BN |
| `GroupNorm(G, C)` | `(C/G, spatial)` per sample per group | `γ (x-μ)/√(σ²+ε) + β` | same (no running stats) | none |
| `InstanceNorm` | spatial per sample per channel (= GroupNorm with `G = C`) | optional affine | optional `track_running_stats` | optional |
| `LayerNorm(shape)` | last `len(shape)` dims per sample | `γ (x-μ)/√(σ²+ε) + β` (biased) | same | none |
| `RMSNorm` | last dims | `γ · x / √(mean(x²) + ε)` (`ε <- eps_of_dtype` when `None`: `1.19e-7` f32, `7.8e-3` bf16) | same | none |
| `LocalResponseNorm` | `size` neighbouring channels | `x / (k + α/size · Σ x²)^β` | same | none |
| `UnitNormalization` | axis | `x / max(‖x‖₂, ε)` | same | none |

- BatchNorm in train mode with exactly one element per channel (`N·spatial == 1`) has undefined variance: `ERR_DLLAYER_BATCH_TOO_SMALL`. `.eval()` never fails this way. `track_running_stats <- false` uses batch statistics in eval too.
- All reductions accumulate in `float32` even for `float16`/`bfloat16` activations; `RMSNorm`/`LayerNorm` compute the statistics in `float32` and cast back (matching reference models' numerics).
- `SyncBatchNorm::convert_sync_batchnorm(module)` walks the module tree replacing every `BatchNorm*` with `SyncBatchNorm` (statistics/affine copied) and keeps the process group; with a single rank it is numerically identical to `BatchNorm`.
- Weight reparametrisations: `SpectralNormalization`/`spectral_norm` divide `W` by its largest singular value estimated by `n_power_iterations` of power iteration with persistent `u`,`v` in `$pbuf`; `WeightNormalization`/`weight_norm` write `W = g · v/‖v‖` with `$param` `g` and `v`.

## 1.3 Default initialisation of layers

| Layer | Weight | Bias |
| :--- | :--- | :--- |
| `Linear`, `Bilinear` | `kaiming_uniform(a=√5)` = `U(-1/√fan_in, 1/√fan_in)` | `U(-1/√fan_in, 1/√fan_in)` |
| `Conv*d` / `ConvTranspose*d` | same as `Linear` with `fan_in = (C_in/g)·ΠK` | same |
| `Dense`, `Conv*D` (Keras) | `GlorotUniform` | zeros |
| `Embedding` | `N(0, 1)` (row `padding_idx` zero) | - |
| `BatchNorm`, `LayerNorm`, `GroupNorm`, `RMSNorm` | `γ = 1` | `β = 0`; `running_mean = 0`, `running_var = 1` |
| `RNN/LSTM/GRU` | `U(-1/√hidden, 1/√hidden)` for all weights and biases; LSTM forget-gate bias conventionally `+1` via `unit_forget_bias` (Keras) | |
| `MultiheadAttention` | `xavier_uniform` for `in_proj_weight`, `out_proj` `Linear` default; `in_proj_bias = 0` | |
| `PReLU` | `init <- 0.25` | - |

`NNInit` (Section 3.3) re-initialises any of these; initialisation is COMPUTE, deterministic given the module RNG seed, and draws from a per-parameter stream `splitmix64(seed + parameter_index)` so that adding/removing an unrelated layer does not perturb other layers' initial values.

---

# 2. RECURRENT, ATTENTION, TRANSFORMERS, EMBEDDINGS & DROPOUT (`$parray`, `$pslice`, `$param`)

```vetra
# Recurrent Neural Networks (use $parray for unrolled differentiable sequence states)
$cls: "RNN"          { $field: $plist[$param[float32]] all_weights; $mtd: "new"(usize input_size, usize hidden_size, usize num_layers <- 1u, str nonlinearity <- "tanh", bool bias <- true, bool batch_first <- false, float64 dropout <- 0.0, bool bidirectional <- false) -> RNN; $mtd: $fw(&$preg[float32] input, Option[&$preg[float32]] hx <- None) -> ($preg[float32] output, $preg[float32] h_n); }
$cls: "LSTM"         { $field: $plist[$param[float32]] all_weights; $mtd: "new"(usize input_size, usize hidden_size, usize num_layers <- 1u, bool bias <- true, bool batch_first <- false, float64 dropout <- 0.0, bool bidirectional <- false, usize proj_size <- 0u) -> LSTM; $mtd: $fw(&$preg[float32] input, Option[(&$preg[float32], &$preg[float32])] hx <- None) -> ($preg[float32] output, ($preg[float32] h_n, $preg[float32] c_n)); }
$cls: "GRU"          { $field: $plist[$param[float32]] all_weights; $mtd: "new"(usize input_size, usize hidden_size, usize num_layers <- 1u, bool bias <- true, bool batch_first <- false, float64 dropout <- 0.0, bool bidirectional <- false) -> GRU; $mtd: $fw(&$preg[float32] input, Option[&$preg[float32]] hx <- None) -> ($preg[float32] output, $preg[float32] h_n); }
$cls: "RNNCell"      { $mtd: "new"(usize input_size, usize hidden_size, str nonlinearity <- "tanh") -> RNNCell; }
$cls: "LSTMCell"     { $mtd: "new"(usize input_size, usize hidden_size) -> LSTMCell; }
$cls: "GRUCell"      { $mtd: "new"(usize input_size, usize hidden_size) -> GRUCell; }
$cls: "SimpleRNN"    { $mtd: "new"(usize units, str activation <- "tanh", bool return_sequences <- false, bool return_state <- false) -> SimpleRNN; }
$cls: "SimpleRNNCell"{ $mtd: "new"(usize units, str activation <- "tanh") -> SimpleRNNCell; }
$cls: "StackedRNNCells"{ $field: $plist[KerasLayer] cells; $mtd: "new"(&$arr[KerasLayer] cells) -> StackedRNNCells; }
$cls: "Bidirectional"{ $mtd: "new"(KerasLayer layer, str merge_mode <- "concat") -> Bidirectional; }
$cls: "TimeDistributed"{ $mtd: "new"(KerasLayer layer) -> TimeDistributed; }
$cls: "PackedSequence"{ $field: $preg[float32] data; $field: $arr[i64] batch_sizes; $mtd: "pack_padded_sequence"(&$preg[float32] input, &$arr[i64] lengths, bool batch_first <- false, bool enforce_sorted <- true) -> PackedSequence; $mtd: "pad_packed_sequence"(bool batch_first <- false, float64 padding_value <- 0.0) -> ($preg[float32] padded, $arr[i64] lengths); }

# Attention, Flash SDPA, Transformers & $ppl LLM / Mixture-of-Experts (MoE) / SSM Building Blocks
$enum: SdpaBackend { MATH, FLASH_ATTENTION, EFFICIENT_ATTENTION, CUDNN_ATTENTION }
$cls: "MultiheadAttention" {
    $field: $param[float32] in_proj_weight; $field: Option[$param[float32]] in_proj_bias; $field: Linear out_proj;
    $mtd: "new"(usize embed_dim, usize num_heads, float64 dropout <- 0.0, bool bias <- true, Option[usize] kdim <- None, Option[usize] vdim <- None, bool batch_first <- false) -> MultiheadAttention;
    $mtd: $fw(&$preg[float32] query, &$preg[float32] key, &$preg[float32] value, Option[&$pbuf[bool]] attn_mask <- None, bool need_weights <- true, bool is_causal <- false) -> ($preg[float32] attn_out, Option[$preg[float32]] attn_weights);
}
$cls: "KerasMultiHeadAttention"{ $mtd: "new"(usize num_heads, usize key_dim, Option[usize] value_dim <- None, float64 dropout <- 0.0) -> KerasMultiHeadAttention; }
$cls: "KerasAttention"         { $mtd: "new"(bool use_scale <- false, str score_mode <- "dot") -> KerasAttention; }
$cls: "TransformerEncoderLayer"{ $mtd: "new"(usize d_model, usize nhead, usize dim_feedforward <- 2048u, float64 dropout <- 0.1, str activation <- "relu", bool norm_first <- false) -> TransformerEncoderLayer; }
$cls: "TransformerEncoder"     { $field: $plist[TransformerEncoderLayer] layers; $mtd: "new"(TransformerEncoderLayer encoder_layer, usize num_layers) -> TransformerEncoder; }
$cls: "TransformerDecoderLayer"{ $mtd: "new"(usize d_model, usize nhead, usize dim_feedforward <- 2048u, float64 dropout <- 0.1, str activation <- "relu", bool norm_first <- false) -> TransformerDecoderLayer; }
$cls: "TransformerDecoder"     { $field: $plist[TransformerDecoderLayer] layers; $mtd: "new"(TransformerDecoderLayer decoder_layer, usize num_layers) -> TransformerDecoder; }
$cls: "Transformer"            { $mtd: "new"(usize d_model <- 512u, usize nhead <- 8u, usize num_encoder_layers <- 6u, usize num_decoder_layers <- 6u) -> Transformer; }
$cls: "AdditiveAttention"      { $mtd: "new"(bool use_scale <- true) -> AdditiveAttention; }
$cls: "RotaryPositionEmbedding"{ $field: $pbuf[float32] cos_cached; $field: $pbuf[float32] sin_cached; $mtd: "new"(usize dim, usize max_seq_len <- 4096u, float64 base <- 10000.0) -> RotaryPositionEmbedding; }
$cls: "RotaryEmbeddingYaRN"    { $field: $pbuf[float32] cos_cached; $field: $pbuf[float32] sin_cached; $mtd: "new"(usize dim, usize original_max_position_embeddings <- 4096u, float64 factor <- 8.0, float64 base <- 10000.0) -> RotaryEmbeddingYaRN; }
$cls: "StaticKVCache"          { $field: $pbuf[float16] k_cache; $field: $pbuf[float16] v_cache; $mtd: "new"(usize max_batch, usize num_kv_heads, usize max_seq_len, usize head_dim) -> StaticKVCache; $mtd: "update"(usize cache_pos, &$preg[float16] k_val, &$preg[float16] v_val) -> ($pbuf[float16] keys, $pbuf[float16] values); }
$cls: "SlidingWindowMask"      { $field: $pbuf[bool] mask; $mtd: "new"(usize seq_len, usize window_size) -> SlidingWindowMask; }
$cls: "GroupedQueryAttention"  { $field: Linear q_proj; $field: Linear k_proj; $field: Linear v_proj; $field: Linear o_proj; $mtd: "new"(usize d_model, usize num_heads, usize num_kv_heads, bool qkv_bias <- false) -> GroupedQueryAttention; $mtd: $fw(&$preg[float16] x, Option[&mut StaticKVCache] kv_cache <- None) -> $preg[float16]; }
$cls: "MultiHeadLatentAttention"{ $field: Linear kv_a_proj; $field: Linear kv_b_proj; $field: Linear q_proj; $field: Linear o_proj; $mtd: "new"(usize d_model, usize num_heads, usize kv_lora_rank, usize q_lora_rank) -> MultiHeadLatentAttention; }
$cls: "SwiGLUFFN"              { $field: Linear gate_proj; $field: Linear up_proj; $field: Linear down_proj; $mtd: "new"(usize d_model, usize hidden_dim) -> SwiGLUFFN; $mtd: $fw(&$preg[float16] x) -> $preg[float16]; }
$cls: "GeGLUFFN"               { $field: Linear gate_proj; $field: Linear up_proj; $field: Linear down_proj; $mtd: "new"(usize d_model, usize hidden_dim) -> GeGLUFFN; }
$cls: "TopKRouter"             { $field: $param[float32] gate_weight; $mtd: "new"(usize d_model, usize num_experts, usize top_k <- 2u, bool norm_topk_prob <- true) -> TopKRouter; $mtd: $fw(&$preg[float16] hidden) -> ($pslice[float16] dispatch, $preg[float32] aux_load_balance_loss); }
$cls: "MoEExpertGroup"         { $field: $plist[SwiGLUFFN] experts; $mtd: "new"(usize num_experts, usize d_model, usize hidden_dim) -> MoEExpertGroup; }
$cls: "MixtureOfExpertsLayer"  { $field: TopKRouter router; $field: MoEExpertGroup expert_group; $field: Option[SwiGLUFFN] shared_expert; $mtd: "new"(usize d_model, usize hidden_dim, usize num_experts, usize top_k <- 2u, float64 capacity_factor <- 1.25) -> MixtureOfExpertsLayer; $mtd: $fw(&$preg[float16] x) -> ($preg[float16] out, $preg[float32] aux_loss); }
$cls: "DlDiffExpertSlot"       { $field: str slot_key; $field: Module expert_module; $mtd: "new"(str slot_key, Module expert_module) -> DlDiffExpertSlot; $mtd: $fw(&$preg[float32] x) -> $preg[float32]; }
$cls: "MlStaticExpertSlot"     { $field: str slot_key; $field: $static Any frozen_ml_estimator; $field: str bridge_policy; $mtd: "new"(str slot_key, &$static Any frozen_ml_estimator, str bridge_policy <- "StraightThrough") -> MlStaticExpertSlot; $mtd: "forward_ste"(&$preg[float32] x) -> $preg[float32]; }
$cls: "StraightThroughBridge"  { $mtd: "combine"(&$preg[float32] router_probs, &$static Any frozen_ml_expert, &$plist[SwiGLUFFN] dl_experts, &$pslice[float32] dispatch) -> $preg[float32]; }
$cls: "HybridResidualSpine"    { $field: Linear dl_proj; $mtd: "new"(usize ml_out_dim, usize d_model) -> HybridResidualSpine; $mtd: $fw(&$preg[float32] x_dl, &$static Mat[float64] ml_static_feat) -> $preg[float32]; }
$cls: "HybridExpertRouter"     { $field: $param[float32] w_gate; $field: usize num_ml_slots; $field: usize num_dl_slots; $mtd: "new"(usize d_model, usize num_ml_slots, usize num_dl_slots, usize top_k <- 2u) -> HybridExpertRouter; $mtd: "route"(&$preg[float32] x) -> ($pslice[float32] dispatch_indices, $preg[float32] gate_probs); }
$cls: "HybridMixtureOfExpertsLayer" {
    $field: HybridExpertRouter router;
    $field: $pdict[str, DlDiffExpertSlot] dl_lane_experts;    # Prefixed "dl::*" — trainable via optimizer
    $field: $static $dict ml_lane_experts;                    # Prefixed "ml::*" — frozen $static, excluded from named_parameters()
    $field: HybridResidualSpine residual_bridge;
    $mtd: "new"(HybridExpertRouter router, &$arr[DlDiffExpertSlot] dl_experts, &$static $arr[MlStaticExpertSlot] ml_experts, HybridResidualSpine residual_bridge) -> HybridMixtureOfExpertsLayer;
    $mtd: $fw(&$preg[float32] x_dl, &$static Mat[float64] x_tab) -> ($preg[float32] out, $preg[float32] aux_loss);
}
$cls: "MambaSSMBlock"          { $field: $param[float32] a_log; $field: $param[float32] d_skip; $field: Linear in_proj; $field: Linear out_proj; $mtd: "new"(usize d_model, usize d_state <- 16u, usize d_conv <- 4u, usize expand <- 2u) -> MambaSSMBlock; }

# Embeddings ($pslice sparse gradients), Dropout & Noise
$cls: "Embedding"        { $field: $param[float32] weight; $mtd: "new"(usize num_embeddings, usize embedding_dim, Option[usize] padding_idx <- None, bool sparse <- false) -> Embedding; $mtd: $fw(&TorchTensor[i64] indices) -> $preg[float32]; }
$cls: "EmbeddingBag"     { $field: $param[float32] weight; $mtd: "new"(usize num_embeddings, usize embedding_dim, str mode <- "mean", bool sparse <- false) -> EmbeddingBag; }
$cls: "Dropout"          { $mtd: "new"(float64 p <- 0.5, bool inplace <- false) -> Dropout; }
$cls: "Dropout1d"        { $mtd: "new"(float64 p <- 0.5) -> Dropout1d; }
$cls: "Dropout2d"        { $mtd: "new"(float64 p <- 0.5) -> Dropout2d; }
$cls: "Dropout3d"        { $mtd: "new"(float64 p <- 0.5) -> Dropout3d; }
$cls: "SpatialDropout1D" { $mtd: "new"(float64 rate) -> SpatialDropout1D; }
$cls: "SpatialDropout2D" { $mtd: "new"(float64 rate) -> SpatialDropout2D; }
$cls: "SpatialDropout3D" { $mtd: "new"(float64 rate) -> SpatialDropout3D; }
$cls: "AlphaDropout"    { $mtd: "new"(float64 p <- 0.5) -> AlphaDropout; }
$cls: "FeatureAlphaDropout"{ $mtd: "new"(float64 p <- 0.5) -> FeatureAlphaDropout; }
$cls: "GaussianDropout" { $mtd: "new"(float64 rate) -> GaussianDropout; }
$cls: "GaussianNoise"   { $mtd: "new"(float64 stddev) -> GaussianNoise; }
```


## 2.1 Recurrent layers: equations and packing

```text
RNN   h_t = act(W_ih x_t + b_ih + W_hh h_{t-1} + b_hh)                          act in {tanh, relu}
LSTM  i = σ(W_ii x + W_hi h + b_i)   f = σ(W_if x + W_hf h + b_f)
      g = tanh(W_ig x + W_hg h + b_g) o = σ(W_io x + W_ho h + b_o)
      c_t = f ⊙ c_{t-1} + i ⊙ g      h_t = W_hr (o ⊙ tanh(c_t))   (W_hr only when proj_size > 0; h has size proj_size)
GRU   r = σ(W_ir x + b_ir + W_hr h + b_hr)   z = σ(W_iz x + b_iz + W_hz h + b_hz)
      n = tanh(W_in x + b_in + r ⊙ (W_hn h + b_hn))   h_t = (1 - z) ⊙ n + z ⊙ h_{t-1}
```

- Weight layout: `all_weights` is a `$plist` ordered `[layer][direction] -> (w_ih, w_hh, b_ih, b_hh)`; gate rows are stacked `(i, f, g, o)` for LSTM, `(r, z, n)` for GRU. `bidirectional <- true` doubles the output feature size (`2·hidden`) and runs the reverse direction on the time-reversed sequence; `batch_first` only changes the input/output axis order. Inter-layer `dropout` applies to every layer output except the last, in `train()` only.
- **Unrolling and `$parray`**: during training the time loop is unrolled into a `$parray` of per-step states so the tape records each step; for sequences longer than `bptt_chunk <- 512` the layer uses chunked checkpointing (recompute activations per chunk) to bound memory to `O(T/chunk + chunk)`. Inference (`.eval()`) keeps only `h`/`c` (`O(1)` in `T`).
- **Packed sequences**: `pack_padded_sequence(input, lengths, enforce_sorted)` produces `data` (time-major concatenation of valid steps) and `batch_sizes[t]` (active sequences at step `t`). `enforce_sorted <- true` requires descending `lengths` (`ERR_DLLAYER_PACKED_ORDER`); `false` sorts internally and records `sorted_indices` for restoration. Any length `0` or `> T` is `ERR_DLLAYER_SEQUENCE_LENGTH`. `pad_packed_sequence` restores `[T, B, F]` filled with `padding_value`.
- Keras `SimpleRNN/LSTM/GRU` map `return_sequences`, `return_state`, `go_backwards`, `stateful` (state kept in `$pbuf` across calls until `reset_states`), `unroll`; `recurrent_activation <- "sigmoid"`; `Bidirectional(layer, merge_mode)` with `merge_mode` in `concat`, `sum`, `mul`, `ave`, `None`; `TimeDistributed(layer)` folds time into batch, applies the layer, unfolds.
- Cells (`RNNCell/LSTMCell/GRUCell`, `SimpleRNNCell`, `StackedRNNCells`) expose a single step `$fw(x, state) -> state'` with `state` a `$preg` (tuple for LSTM) and are the building block for custom unrolls.

## 2.2 Attention, positions and the SDPA kernel

- **SDPA**: `Attn(Q,K,V) = softmax(Q Kᵀ · s + M) V`, `s = scale ?? 1/√d_k`, mask `M` additive (`-inf` for blocked) or boolean (`true` = allowed); `is_causal <- true` applies the lower-triangular mask without materialising it (and must not be combined with an explicit `attn_mask`, `ERR_DLLAYER_MASK_SHAPE`). Mask must broadcast to `[B, H, S_q, S_k]`. A fully masked row yields zeros (not NaN) because the softmax denominator is floored.
- **Backends** (`SdpaBackend`): `MATH` (materialises `S_q × S_k` scores, `O(S²)` memory, any dtype/head_dim), `FLASH_ATTENTION` (tiled online softmax, `O(S)` extra memory, needs `float16`/`bfloat16`, `head_dim <= 256`, no arbitrary additive mask), `EFFICIENT_ATTENTION` (memory-efficient kernels, supports additive masks, `float32` ok), `CUDNN_ATTENTION` (vendor kernel). Auto-selection falls back in that order; forcing an unavailable backend is `ERR_DLLAYER_SDPA_BACKEND` (no silent fallback when forced). FlashAttention tile sizes are chosen so the `Q` tile, `K/V` tile and the running `(m, l)` statistics fit the `$tier0_cache` / shared-memory budget of the device.
- **Online softmax** (per query row): maintain running max `m` and denominator `l`; for each K/V tile `m' = max(m, rowmax(S_t))`, `l <- l·e^{m-m'} + Σ e^{S_t - m'}`, `O <- O·e^{m-m'} + e^{S_t-m'} V_t`; final `O / l`. Result equals the reference softmax up to float reassociation (`<= 2^-10` relative in `f16` accumulate-in-`f32`).
- **Head layouts**: `MultiheadAttention` requires `embed_dim % num_heads == 0` (`ERR_DLLAYER_HEAD_DIM`), `head_dim = embed_dim/num_heads`; its `kdim`/`vdim` arguments are `Option[usize]` feature sizes of key/value inputs (when `None`, equal to `embed_dim`; the printed `bool` form is the legacy shorthand: `true` means "different from `embed_dim`, taken from the `key`/`value` tensors"). **GQA**: `num_heads % num_kv_heads == 0`, each KV head shared by `num_heads/num_kv_heads` query heads; KV-cache size shrinks by that ratio (MQA = 1 KV head). **MLA**: keys/values are reconstructed from a low-rank latent of rank `kv_lora_rank`; cache stores only the latent (`kv_lora_rank + rope_dim` per token instead of `2·H·head_dim`).
- **Positions**: `RotaryPositionEmbedding`: for each pair `(x_{2i}, x_{2i+1})` rotate by angle `m·θ_i`, `θ_i = base^{-2i/dim}` (`base <- 10000`), tables `cos_cached/sin_cached` of shape `[max_seq_len, dim/2]` in `$pbuf`; position beyond `max_seq_len` extends the table (COMPUTE) unless the cache is frozen (`ERR_DLLAYER_KV_CACHE_FULL`). `RotaryEmbeddingYaRN` rescales frequencies by interpolation factor `factor` per wavelength band (high-frequency dimensions unchanged, low-frequency divided by `factor`, linear ramp between) and multiplies attention logits by `mscale = 0.1 ln(factor) + 1`. `SlidingWindowMask(seq_len, window)`: position `i` attends to `[i-window+1, i]`.
- **`StaticKVCache.update(cache_pos, k, v)`** writes at absolute positions and returns the full-capacity buffers (attention masks positions `>= current length`); shape per layer `[B, H_kv, max_seq_len, head_dim]`; updating past `max_seq_len` is `ERR_DLLAYER_KV_CACHE_FULL`. The cache is `$pbuf` (no gradient), fixed address (compilable/graph-capturable).
- Transformers: `norm_first <- false` is post-LN (original), `true` is pre-LN (stable for deep stacks); `activation` in `relu`, `gelu`, `silu`; `dim_feedforward <- 2048`. `TransformerDecoderLayer` has masked self-attention then cross-attention over `memory`; `Transformer` composes encoder/decoder stacks with `generate_square_subsequent_mask(n)`.

## 2.3 Feed-forward blocks, MoE and state-space layers

- `SwiGLUFFN(x) = W_down (silu(W_gate x) ⊙ W_up x)`; `GeGLUFFN` uses `gelu(W_gate x)`. To keep parameters equal to a classic 4x FFN, `hidden_dim ≈ 8/3 · d_model` rounded up to a multiple of 64 (the caller chooses; the layer does not round). No biases by default.
- **`TopKRouter`**: logits `x W_g`, `softmax`, top-`k` (`ERR_DLLAYER_ROUTER_TOPK` if `k > num_experts`); returns the sparse `dispatch` as a `$pslice` and `aux_load_balance_loss = N · Σ f_i P_i` (see [`std-dl-domains-vision-text-audio-library.md`](std-dl-domains-vision-text-audio-library.md) Section 2.4 for definitions). `MixtureOfExpertsLayer`: `capacity = ceil(capacity_factor · k · tokens/N)` tokens per expert; overflow policy per `DlLayerError::ERR_DLLAYER_MOE_CAPACITY`; `shared_expert` (if present) is applied to every token and added.
- **Hybrid ML/DL layers** follow the lane rules: `dl::*` experts live in `$pdict` and are trainable; `ml::*` experts are `$static`, frozen and excluded from `named_parameters()`; `StraightThroughBridge` forwards the frozen expert's value and passes the router's gradient straight through; `ERR_PPL_ML_DL_LANE_COLLISION` (`E6004`) if the keys collide.
- **`MambaSSMBlock`**: selective SSM `h_t = Ā_t h_{t-1} + B̄_t x_t`, `y_t = C_t h_t + D x_t` with discretisation `Ā = exp(Δ A)`, `B̄ = Δ B` (`A = -exp(a_log)`, input-dependent `Δ, B, C` from `in_proj`), preceded by a causal depthwise conv of width `d_conv`; training uses a parallel associative scan (`O(T log T)` work, `O(T)` depth), inference a constant-memory recurrence (state `[B, d_inner, d_state]`).

## 2.4 Embeddings and dropout

- `Embedding(indices)`: index outside `[0, num_embeddings)` is `ERR_DLLAYER_INDEX_RANGE`; `padding_idx` rows output zeros and receive **no gradient**; `max_norm` renormalises accessed rows in place (training only); `sparse <- true` makes the gradient a `$pslice` touching only accessed rows (use with optimizers that support sparse updates: SGD, SparseAdam, Adagrad). `EmbeddingBag(mode)` reduces bags by `sum`/`mean`/`max` with `offsets` or 2-D input; `per_sample_weights` only with `sum`.
- **Dropout** (`train()` only): element mask `Bernoulli(1-p)`, output scaled by `1/(1-p)` (inverted dropout) so eval is identity; `p` outside `[0,1]` is `ERR_DLLAYER_PROBABILITY`; `p = 1` outputs zeros. `Dropout{1,2,3}d`/`SpatialDropout*` drop whole channels (feature maps). `AlphaDropout` keeps the self-normalising property of SELU (drops to `α' = -λα`, then affine-corrects mean/variance); `FeatureAlphaDropout` per channel. `GaussianDropout(rate)` multiplies by `N(1, rate/(1-rate))`; `GaussianNoise(σ)` adds `N(0, σ²)`. The RNG is the module's counter-based stream (Philox-style: `(seed, module_id, step)`), so masks are reproducible and independent of thread scheduling; recomputation under activation checkpointing reuses the same counter.

---

# 3. ACTIVATIONS, `torch.nn.functional`, ALL PYTORCH + KERAS LOSSES, `nn.init`, REGULARIZERS & `nn.utils`

```vetra
# All 29 PyTorch Activation Modules (explicitly declared)
$cls: "Threshold"   { $mtd: "new"(float64 threshold, float64 value, bool inplace <- false) -> Threshold; }
$cls: "ReLU"        { $mtd: "new"(bool inplace <- false) -> ReLU; }
$cls: "RReLU"       { $mtd: "new"(float64 lower <- 0.125, float64 upper <- 0.333, bool inplace <- false) -> RReLU; }
$cls: "Hardtanh"    { $mtd: "new"(float64 min_val <- -1.0, float64 max_val <- 1.0, bool inplace <- false) -> Hardtanh; }
$cls: "ReLU6"       { $mtd: "new"(bool inplace <- false) -> ReLU6; }
$cls: "Sigmoid"     { $mtd: "new"() -> Sigmoid; }
$cls: "Hardsigmoid" { $mtd: "new"(bool inplace <- false) -> Hardsigmoid; }
$cls: "Tanh"        { $mtd: "new"() -> Tanh; }
$cls: "SiLU"        { $mtd: "new"(bool inplace <- false) -> SiLU; }
$cls: "Mish"        { $mtd: "new"(bool inplace <- false) -> Mish; }
$cls: "Hardswish"   { $mtd: "new"(bool inplace <- false) -> Hardswish; }
$cls: "ELU"         { $mtd: "new"(float64 alpha <- 1.0, bool inplace <- false) -> ELU; }
$cls: "CELU"        { $mtd: "new"(float64 alpha <- 1.0, bool inplace <- false) -> CELU; }
$cls: "SELU"        { $mtd: "new"(bool inplace <- false) -> SELU; }
$cls: "GLU"         { $mtd: "new"(i32 dim <- -1) -> GLU; }
$cls: "GELU"        { $mtd: "new"(str approximate <- "none") -> GELU; }
$cls: "Hardshrink"  { $mtd: "new"(float64 lambd <- 0.5) -> Hardshrink; }
$cls: "LeakyReLU"   { $mtd: "new"(float64 negative_slope <- 0.01, bool inplace <- false) -> LeakyReLU; }
$cls: "LogSigmoid"  { $mtd: "new"() -> LogSigmoid; }
$cls: "Softplus"    { $mtd: "new"(float64 beta <- 1.0, float64 threshold <- 20.0) -> Softplus; }
$cls: "Softshrink"  { $mtd: "new"(float64 lambd <- 0.5) -> Softshrink; }
$cls: "PReLU"       { $field: $param[float32] weight; $mtd: "new"(usize num_parameters <- 1u, float64 init <- 0.25) -> PReLU; }
$cls: "Softsign"    { $mtd: "new"() -> Softsign; }
$cls: "Tanhshrink"  { $mtd: "new"() -> Tanhshrink; }
$cls: "Softmin"     { $mtd: "new"(i32 dim <- -1) -> Softmin; }
$cls: "Softmax"     { $mtd: "new"(i32 dim <- -1) -> Softmax; }
$cls: "Softmax2d"   { $mtd: "new"() -> Softmax2d; }
$cls: "LogSoftmax"  { $mtd: "new"(i32 dim <- -1) -> LogSoftmax; }
$cls: "AdaptiveLogSoftmaxWithLoss" { $mtd: "new"(usize in_features, usize n_classes, &$arr[usize] cutoffs, float64 div_value <- 4.0) -> AdaptiveLogSoftmaxWithLoss; }

# Stateless Functional Kernels (torch.nn.functional + tf.keras.activations)
$cls: "NNFunctional" {
    $mtd: "linear"(&$preg[float32] input, &$param[float32] weight, Option[&$param[float32]] bias <- None) -> $preg[float32];
    $mtd: "conv1d"(&$preg[float32] input, &$param[float32] weight, Option[&$param[float32]] bias <- None, usize stride <- 1u, usize padding <- 0u) -> $preg[float32];
    $mtd: "conv2d"(&$preg[float32] input, &$param[float32] weight, Option[&$param[float32]] bias <- None, (usize, usize) stride <- (1u, 1u), (usize, usize) padding <- (0u, 0u)) -> $preg[float32];
    $mtd: "conv3d"(&$preg[float32] input, &$param[float32] weight, Option[&$param[float32]] bias <- None) -> $preg[float32];
    $mtd: "conv_transpose2d"(&$preg[float32] input, &$param[float32] weight, Option[&$param[float32]] bias <- None) -> $preg[float32];
    $mtd: "max_pool2d"(&$preg[float32] input, (usize, usize) kernel_size) -> $preg[float32];
    $mtd: "avg_pool2d"(&$preg[float32] input, (usize, usize) kernel_size) -> $preg[float32];
    $mtd: "adaptive_avg_pool2d"(&$preg[float32] input, (usize, usize) output_size) -> $preg[float32];
    $mtd: "batch_norm"(&$preg[float32] input, Option[&$pbuf[float32]] running_mean, Option[&$pbuf[float32]] running_var, Option[&$param[float32]] weight <- None, Option[&$param[float32]] bias <- None, bool training <- false, float64 momentum <- 0.1, float64 eps <- 1e-5) -> $preg[float32];
    $mtd: "layer_norm"(&$preg[float32] input, &$arr[usize] normalized_shape, Option[&$param[float32]] weight <- None, Option[&$param[float32]] bias <- None, float64 eps <- 1e-5) -> $preg[float32];
    $mtd: "rms_norm"(&$preg[float32] input, &$arr[usize] normalized_shape, Option[&$param[float32]] weight <- None, float64 eps <- 1e-6) -> $preg[float32];
    $mtd: "relu"(&$preg[float32] input) -> $preg[float32];
    $mtd: "gelu"(&$preg[float32] input, str approximate <- "none") -> $preg[float32];
    $mtd: "silu"(&$preg[float32] input) -> $preg[float32];
    $mtd: "dropout"(&$preg[float32] input, float64 p <- 0.5, bool training <- true) -> $preg[float32];
    $mtd: "normalize"(&$preg[float32] input, float64 p <- 2.0, i32 dim <- 1, float64 eps <- 1e-12) -> $preg[float32];
    $mtd: "cosine_similarity"(&$preg[float32] x1, &$preg[float32] x2, i32 dim <- 1, float64 eps <- 1e-8) -> $preg[float32];
    $mtd: "pairwise_distance"(&$preg[float32] x1, &$preg[float32] x2, float64 p <- 2.0) -> $preg[float32];
    $mtd: "scaled_dot_product_attention"(&$preg[float32] query, &$preg[float32] key, &$preg[float32] value, Option[&$pbuf[bool]] attn_mask <- None, float64 dropout_p <- 0.0, bool is_causal <- false, Option[float64] scale <- None) -> $preg[float32];
    $mtd: "interpolate"(&$preg[float32] input, Option[&$arr[usize]] size <- None, Option[&$arr[float64]] scale_factor <- None, str mode <- "nearest", bool align_corners <- false) -> $preg[float32];
    $mtd: "grid_sample"(&$preg[float32] input, &$preg[float32] grid, str mode <- "bilinear", str padding_mode <- "zeros", bool align_corners <- false) -> $preg[float32];
    $mtd: "affine_grid"(&$preg[float32] theta, &$arr[usize] size, bool align_corners <- false) -> $preg[float32];
    $mtd: "gumbel_softmax"(&$preg[float32] logits, float64 tau <- 1.0, bool hard <- false, i32 dim <- -1) -> $preg[float32];
    $mtd: "softmax"(&$preg[float32] input, i32 dim <- -1) -> $preg[float32];
    $mtd: "log_softmax"(&$preg[float32] input, i32 dim <- -1) -> $preg[float32];
    $mtd: "one_hot"(&TorchTensor[i64] tensor, i64 num_classes <- -1) -> TorchTensor[i64];
    $mtd: "cross_entropy"(&$preg[float32] input, &TorchTensor[i64] target, str reduction <- "mean", float64 label_smoothing <- 0.0) -> $preg[float32];
    $mtd: "mse_loss"(&$preg[float32] input, &TorchTensor[float32] target, str reduction <- "mean") -> $preg[float32];
    $mtd: "l1_loss"(&$preg[float32] input, &TorchTensor[float32] target, str reduction <- "mean") -> $preg[float32];
    $mtd: "binary_cross_entropy_with_logits"(&$preg[float32] input, &TorchTensor[float32] target, Option[&$pbuf[float32]] pos_weight <- None, str reduction <- "mean") -> $preg[float32];
    $mtd: "ctc_loss"(&$preg[float32] log_probs, &TorchTensor[i64] targets, &TorchTensor[i64] input_lengths, &TorchTensor[i64] target_lengths, i64 blank <- 0) -> $preg[float32];
    $mtd: "kl_div"(&$preg[float32] input, &TorchTensor[float32] target, str reduction <- "mean", bool log_target <- false) -> $preg[float32];
}

# All 22 PyTorch Losses + All 19 Keras Losses (explicitly declared)
$cls: "L1Loss"                        { $mtd: "new"(str reduction <- "mean") -> L1Loss; $mtd: $fw(&$preg[float32] input, &TorchTensor[float32] target) -> $preg[float32]; }
$cls: "MSELoss"                       { $mtd: "new"(str reduction <- "mean") -> MSELoss; $mtd: $fw(&$preg[float32] input, &TorchTensor[float32] target) -> $preg[float32]; }
$cls: "CrossEntropyLoss"              { $mtd: "new"(str reduction <- "mean", float64 label_smoothing <- 0.0) -> CrossEntropyLoss; $mtd: $fw(&$preg[float32] input, &TorchTensor[i64] target) -> $preg[float32]; }
$cls: "CTCLoss"                       { $mtd: "new"(i64 blank <- 0, str reduction <- "mean", bool zero_infinity <- false) -> CTCLoss; }
$cls: "NLLLoss"                       { $mtd: "new"(str reduction <- "mean") -> NLLLoss; }
$cls: "PoissonNLLLoss"                { $mtd: "new"(bool log_input <- true) -> PoissonNLLLoss; }
$cls: "GaussianNLLLoss"               { $mtd: "new"(bool full <- false, float64 eps <- 1e-6) -> GaussianNLLLoss; }
$cls: "KLDivLoss"                     { $mtd: "new"(str reduction <- "mean", bool log_target <- false) -> KLDivLoss; }
$cls: "BCELoss"                       { $mtd: "new"(str reduction <- "mean") -> BCELoss; }
$cls: "BCEWithLogitsLoss"             { $mtd: "new"(str reduction <- "mean") -> BCEWithLogitsLoss; }
$cls: "HuberLoss"                     { $mtd: "new"(str reduction <- "mean", float64 delta <- 1.0) -> HuberLoss; }
$cls: "SmoothL1Loss"                  { $mtd: "new"(str reduction <- "mean", float64 beta <- 1.0) -> SmoothL1Loss; }
$cls: "SoftMarginLoss"                { $mtd: "new"(str reduction <- "mean") -> SoftMarginLoss; }
$cls: "MultiLabelSoftMarginLoss"      { $mtd: "new"(str reduction <- "mean") -> MultiLabelSoftMarginLoss; }
$cls: "MultiMarginLoss"               { $mtd: "new"(usize p <- 1u, float64 margin <- 1.0, str reduction <- "mean") -> MultiMarginLoss; }
$cls: "MultiLabelMarginLoss"          { $mtd: "new"(str reduction <- "mean") -> MultiLabelMarginLoss; }
$cls: "HingeEmbeddingLoss"            { $mtd: "new"(float64 margin <- 1.0, str reduction <- "mean") -> HingeEmbeddingLoss; }
$cls: "MarginRankingLoss"             { $mtd: "new"(float64 margin <- 0.0, str reduction <- "mean") -> MarginRankingLoss; }
$cls: "TripletMarginLoss"             { $mtd: "new"(float64 margin <- 1.0, float64 p <- 2.0) -> TripletMarginLoss; }
$cls: "TripletMarginWithDistanceLoss" { $mtd: "new"(float64 margin <- 1.0, bool swap <- false) -> TripletMarginWithDistanceLoss; }
$cls: "CosineEmbeddingLoss"           { $mtd: "new"(float64 margin <- 0.0) -> CosineEmbeddingLoss; }
$cls: "BinaryFocalCrossentropy"       { $mtd: "new"(bool from_logits <- false, float64 gamma <- 2.0) -> BinaryFocalCrossentropy; }
$cls: "CategoricalFocalCrossentropy"  { $mtd: "new"(bool from_logits <- false, float64 gamma <- 2.0) -> CategoricalFocalCrossentropy; }
$cls: "BinaryCrossentropy"            { $mtd: "new"(bool from_logits <- false, float64 label_smoothing <- 0.0) -> BinaryCrossentropy; }
$cls: "CategoricalCrossentropy"       { $mtd: "new"(bool from_logits <- false, float64 label_smoothing <- 0.0) -> CategoricalCrossentropy; }
$cls: "SparseCategoricalCrossentropy" { $mtd: "new"(bool from_logits <- false) -> SparseCategoricalCrossentropy; }
$cls: "CategoricalHinge"              { $mtd: "new"() -> CategoricalHinge; }
$cls: "Hinge"                         { $mtd: "new"() -> Hinge; }
$cls: "SquaredHinge"                  { $mtd: "new"() -> SquaredHinge; }
$cls: "PoissonLoss"                   { $mtd: "new"() -> PoissonLoss; }
$cls: "CosineSimilarityLoss"          { $mtd: "new"(i32 axis <- -1) -> CosineSimilarityLoss; }
$cls: "MeanAbsoluteError"             { $mtd: "new"() -> MeanAbsoluteError; }
$cls: "MeanAbsolutePercentageError"   { $mtd: "new"() -> MeanAbsolutePercentageError; }
$cls: "MeanSquaredLogarithmicError"   { $mtd: "new"() -> MeanSquaredLogarithmicError; }
$cls: "LogCoshLoss"                   { $mtd: "new"() -> LogCoshLoss; }
$cls: "DiceLoss"                      { $mtd: "new"(float64 axis <- -1.0) -> DiceLoss; }
$cls: "TverskyLoss"                   { $mtd: "new"(float64 alpha <- 0.5, float64 beta <- 0.5) -> TverskyLoss; }
$cls: "KLDivergenceKeras"             { $mtd: "new"() -> KLDivergenceKeras; }
$cls: "HuberKeras"                    { $mtd: "new"(float64 delta <- 1.0) -> HuberKeras; }

# Weight Initialization (torch.nn.init + all 15 tf.keras.initializers), Regularizers, Constraints & nn.utils
$cls: "NNInit" {
    # Operating strictly over $mut $param[float32] weight targets
    $mtd: "uniform_"($mut $param[float32] tensor, float64 a <- 0.0, float64 b <- 1.0) -> void;
    $mtd: "normal_"($mut $param[float32] tensor, float64 mean <- 0.0, float64 std <- 1.0) -> void;
    $mtd: "constant_"($mut $param[float32] tensor, float64 val) -> void;
    $mtd: "zeros_"($mut $param[float32] tensor) -> void;
    $mtd: "ones_"($mut $param[float32] tensor) -> void;
    $mtd: "eye_"($mut $param[float32] tensor) -> void;
    $mtd: "dirac_"($mut $param[float32] tensor, usize groups <- 1u) -> void;
    $mtd: "xavier_uniform_"($mut $param[float32] tensor, float64 gain <- 1.0) -> void;
    $mtd: "xavier_normal_"($mut $param[float32] tensor, float64 gain <- 1.0) -> void;
    $mtd: "kaiming_uniform_"($mut $param[float32] tensor, float64 a <- 0.0, str mode <- "fan_in", str nonlinearity <- "leaky_relu") -> void;
    $mtd: "kaiming_normal_"($mut $param[float32] tensor, float64 a <- 0.0, str mode <- "fan_in", str nonlinearity <- "leaky_relu") -> void;
    $mtd: "trunc_normal_"($mut $param[float32] tensor, float64 mean <- 0.0, float64 std <- 1.0, float64 a <- -2.0, float64 b <- 2.0) -> void;
    $mtd: "orthogonal_"($mut $param[float32] tensor, float64 gain <- 1.0) -> void;
    $mtd: "sparse_"($mut $param[float32] tensor, float64 sparsity, float64 std <- 0.01) -> void;
    $mtd: "calculate_gain"(str nonlinearity, Option[float64] param <- None) -> float64;
}

$trait: KerasInitializer { $fn:"call"(&$arr[usize] shape, TensorDType dtype <- TensorDType::Float32) -> $param[float32]; }
$cls: "GlorotUniform"    { $mtd: "new"(Option[u64] seed <- None) -> GlorotUniform; }
$cls: "GlorotNormal"     { $mtd: "new"(Option[u64] seed <- None) -> GlorotNormal; }
$cls: "HeUniform"        { $mtd: "new"(Option[u64] seed <- None) -> HeUniform; }
$cls: "HeNormal"         { $mtd: "new"(Option[u64] seed <- None) -> HeNormal; }
$cls: "LecunUniform"     { $mtd: "new"(Option[u64] seed <- None) -> LecunUniform; }
$cls: "LecunNormal"      { $mtd: "new"(Option[u64] seed <- None) -> LecunNormal; }
$cls: "RandomNormal"     { $mtd: "new"(float64 mean <- 0.0, float64 stddev <- 0.05) -> RandomNormal; }
$cls: "RandomUniform"    { $mtd: "new"(float64 minval <- -0.05, float64 maxval <- 0.05) -> RandomUniform; }
$cls: "TruncatedNormal"  { $mtd: "new"(float64 mean <- 0.0, float64 stddev <- 0.05) -> TruncatedNormal; }
$cls: "VarianceScaling"  { $mtd: "new"(float64 scale <- 1.0, str mode <- "fan_in", str distribution <- "truncated_normal") -> VarianceScaling; }
$cls: "OrthogonalInit"   { $mtd: "new"(float64 gain <- 1.0) -> OrthogonalInit; }
$cls: "ConstantInit"     { $mtd: "new"(float64 value <- 0.0) -> ConstantInit; }
$cls: "ZerosInit"        { $mtd: "new"() -> ZerosInit; }
$cls: "OnesInit"         { $mtd: "new"() -> OnesInit; }
$cls: "IdentityInit"     { $mtd: "new"(float64 gain <- 1.0) -> IdentityInit; }

$trait: KerasRegularizer      { $fn:"call"(&$param[float32] x) -> $preg[float32]; }
$cls: "L1Regularizer"         { $mtd: "new"(float64 l1 <- 0.01) -> L1Regularizer; }
$cls: "L2Regularizer"         { $mtd: "new"(float64 l2 <- 0.01) -> L2Regularizer; }
$cls: "L1L2Regularizer"       { $mtd: "new"(float64 l1 <- 0.0, float64 l2 <- 0.0) -> L1L2Regularizer; }
$cls: "OrthogonalRegularizer" { $mtd: "new"(float64 factor <- 0.01, str mode <- "rows") -> OrthogonalRegularizer; }

$trait: KerasConstraint  { $fn:"call"(&$param[float32] w) -> $param[float32]; }
$cls: "MaxNormConstraint"    { $mtd: "new"(float64 max_value <- 2.0, i32 axis <- 0) -> MaxNormConstraint; }
$cls: "MinMaxNormConstraint" { $mtd: "new"(float64 min_value <- 0.0, float64 max_value <- 1.0, float64 rate <- 1.0, i32 axis <- 0) -> MinMaxNormConstraint; }
$cls: "NonNegConstraint"     { $mtd: "new"() -> NonNegConstraint; }
$cls: "UnitNormConstraint"   { $mtd: "new"(i32 axis <- 0) -> UnitNormConstraint; }

$cls: "NNUtils" {
    $mtd: "clip_grad_norm_"(&$plist[$mut $param[float32]] parameters, float64 max_norm, float64 norm_type <- 2.0, bool error_if_nonfinite <- false) -> Result[float64, DlLayerError];
    $mtd: "clip_grad_value_"(&$plist[$mut $param[float32]] parameters, float64 clip_value) -> Result[void, DlLayerError];
    $mtd: "parameters_to_vector"(&$plist[$param[float32]] parameters) -> $preg[float32];
    $mtd: "vector_to_parameters"(&$preg[float32] vec, &$plist[$mut $param[float32]] parameters) -> void;
    $mtd: "spectral_norm"(Module module, str name <- "weight", u32 n_power_iterations <- 1u) -> Module;
    $mtd: "weight_norm"(Module module, str name <- "weight", i32 dim <- 0) -> Module;
    $mtd: "register_parametrization"(Module module, str tensor_name, Module parametrization) -> Module;
    $mtd: "remove_parametrizations"(Module module, str tensor_name, bool leave_parametrized <- true) -> Module;
    $mtd: "fuse_conv_bn_eval"(Conv2d conv, BatchNorm2d bn) -> Conv2d;
    $mtd: "prune_l1_unstructured"(Module module, str name, float64 amount) -> Module;
    $mtd: "prune_ln_structured"(Module module, str name, float64 amount, float64 n, i32 dim) -> Module;
    $mtd: "prune_remove"(Module module, str name) -> Module;
}

$export: {
    Identity, Linear, LazyLinear, Bilinear, Dense, EinsumDense,
    Concatenate, AddLayer, SubtractLayer, MultiplyLayer, AverageLayer, MaximumLayer, MinimumLayer, DotLayer,
    Conv1d, Conv2d, Conv3d, LazyConv1d, LazyConv2d, LazyConv3d, ConvTranspose1d, ConvTranspose2d, ConvTranspose3d,
    Conv1DTranspose, Conv2DTranspose, Conv3DTranspose, SeparableConv1D, SeparableConv2D, DepthwiseConv1D, DepthwiseConv2D, Unfold, Fold,
    MaxPool1d, MaxPool2d, MaxPool3d, MaxUnpool1d, MaxUnpool2d, MaxUnpool3d, AvgPool1d, AvgPool2d, AvgPool3d,
    FractionalMaxPool2d, LPPool1d, LPPool2d, AdaptiveMaxPool1d, AdaptiveMaxPool2d, AdaptiveMaxPool3d,
    AdaptiveAvgPool1d, AdaptiveAvgPool2d, AdaptiveAvgPool3d, MaxPooling1D, MaxPooling2D, MaxPooling3D,
    AveragePooling1D, AveragePooling2D, AveragePooling3D, GlobalMaxPooling1D, GlobalMaxPooling2D, GlobalMaxPooling3D,
    GlobalAveragePooling1D, GlobalAveragePooling2D, GlobalAveragePooling3D, PixelShuffle, PixelUnshuffle, Upsample,
    ZeroPad1d, ZeroPad2d, ZeroPad3d, ReflectionPad1d, ReflectionPad2d, ReflectionPad3d, ReplicationPad1d, ReplicationPad2d, ReplicationPad3d,
    ConstantPad1d, ConstantPad2d, ConstantPad3d, CircularPad1d, CircularPad2d, CircularPad3d, PaddingLayers,
    Flatten, Unflatten, ReshapeLayer, PermuteLayer, RepeatVector, Cropping2D, MaskingLayer, Resizing, Rescaling, CenterCrop,
    CategoryEncoding, Discretization, Hashing, IntegerLookup, StringLookup, NormalizationLayer,
    RandomFlip, RandomRotation, RandomZoom, RandomContrast, RandomCrop, RandomBrightness, ActivityRegularization, LambdaLayer, WrapperLayer,
    BatchNorm1d, BatchNorm2d, BatchNorm3d, SyncBatchNorm, GroupNorm, InstanceNorm1d, InstanceNorm2d, InstanceNorm3d,
    LayerNorm, RMSNorm, LocalResponseNorm, UnitNormalization, BatchNormalization, LayerNormalization, GroupNormalization, SpectralNormalization, WeightNormalization,
    RNN, LSTM, GRU, RNNCell, LSTMCell, GRUCell, SimpleRNN, SimpleRNNCell, StackedRNNCells, Bidirectional, TimeDistributed, PackedSequence,
    SdpaBackend, MultiheadAttention, KerasMultiHeadAttention, KerasAttention, TransformerEncoderLayer, TransformerEncoder, TransformerDecoderLayer, TransformerDecoder, Transformer,
    AdditiveAttention, RotaryPositionEmbedding, RotaryEmbeddingYaRN, StaticKVCache, SlidingWindowMask,
    GroupedQueryAttention, MultiHeadLatentAttention, SwiGLUFFN, GeGLUFFN, TopKRouter, MoEExpertGroup, MixtureOfExpertsLayer,
    DlDiffExpertSlot, MlStaticExpertSlot, StraightThroughBridge, HybridResidualSpine, HybridExpertRouter, HybridMixtureOfExpertsLayer, MambaSSMBlock,
    Embedding, EmbeddingBag, Dropout, Dropout1d, Dropout2d, Dropout3d, SpatialDropout1D, SpatialDropout2D, SpatialDropout3D,
    AlphaDropout, FeatureAlphaDropout, GaussianDropout, GaussianNoise,
    Threshold, ReLU, RReLU, Hardtanh, ReLU6, Sigmoid, Hardsigmoid, Tanh, SiLU, Mish, Hardswish, ELU, CELU, SELU,
    GLU, GELU, Hardshrink, LeakyReLU, LogSigmoid, Softplus, Softshrink, PReLU, Softsign, Tanhshrink, Softmin, Softmax, Softmax2d, LogSoftmax, AdaptiveLogSoftmaxWithLoss,
    NNFunctional, L1Loss, MSELoss, CrossEntropyLoss, CTCLoss, NLLLoss, PoissonNLLLoss, GaussianNLLLoss, KLDivLoss,
    BCELoss, BCEWithLogitsLoss, HuberLoss, SmoothL1Loss, SoftMarginLoss, MultiLabelSoftMarginLoss, MultiMarginLoss, MultiLabelMarginLoss,
    HingeEmbeddingLoss, MarginRankingLoss, TripletMarginLoss, TripletMarginWithDistanceLoss, CosineEmbeddingLoss,
    BinaryFocalCrossentropy, CategoricalFocalCrossentropy, BinaryCrossentropy, CategoricalCrossentropy, SparseCategoricalCrossentropy,
    CategoricalHinge, Hinge, SquaredHinge, PoissonLoss, CosineSimilarityLoss, MeanAbsoluteError, MeanAbsolutePercentageError, MeanSquaredLogarithmicError,
    LogCoshLoss, DiceLoss, TverskyLoss, KLDivergenceKeras, HuberKeras,
    NNInit, KerasInitializer, GlorotUniform, GlorotNormal, HeUniform, HeNormal, LecunUniform, LecunNormal, RandomNormal, RandomUniform, TruncatedNormal, VarianceScaling, OrthogonalInit, ConstantInit, ZerosInit, OnesInit, IdentityInit,
    KerasRegularizer, L1Regularizer, L2Regularizer, L1L2Regularizer, OrthogonalRegularizer,
    KerasConstraint, MaxNormConstraint, MinMaxNormConstraint, NonNegConstraint, UnitNormConstraint, NNUtils,
    DlLayerError, ConvOptions, PoolOptions, LossOptions, with_conv_options, with_pool_options, loss_with_options, count_parameters
};
```


## 3.1 Activation formulas and numerical notes

| Module | `f(x)` | Notes |
| :--- | :--- | :--- |
| `ReLU` / `ReLU6` / `LeakyReLU(s)` | `max(0,x)` / `min(max(0,x),6)` / `x` if `x>0` else `s·x` | subgradient at `0` is `0` |
| `RReLU(l,u)` | training: slope `a ~ U(l,u)` per element; eval: `(l+u)/2` | |
| `PReLU` | `max(0,x) + a·min(0,x)`, `a` learned (`num_parameters` 1 or `C`) | excluded from weight decay by convention |
| `ELU(α)` / `CELU(α)` / `SELU` | `x` or `α(eˣ-1)` / `max(0,x)+min(0,α(e^{x/α}-1))` / `λ·ELU(x; α)` with `λ=1.0507009873554805`, `α=1.6732632423543772` | |
| `GELU` | `x Φ(x)`; `approximate <- "tanh"`: `0.5x(1+tanh(√(2/π)(x+0.044715x³)))` | exact form uses `erf` |
| `SiLU` / `Mish` | `x σ(x)` / `x tanh(softplus(x))` | |
| `Sigmoid` / `Tanh` / `LogSigmoid` | `1/(1+e^{-x})` / `tanh` / `-softplus(-x)` | stable branches for `|x|` large |
| `Hardsigmoid` / `Hardswish` / `Hardtanh(a,b)` | `relu6(x+3)/6` / `x·relu6(x+3)/6` / `clamp(x,a,b)` | |
| `Softplus(β, th)` | `log(1+e^{βx})/β`, linear for `βx > th` | |
| `Softshrink(λ)` / `Hardshrink(λ)` / `Tanhshrink` / `Softsign` | `sign(x)max(|x|-λ,0)` / `x·[|x|>λ]` / `x - tanh x` / `x/(1+|x|)` | |
| `GLU(dim)` | `a ⊙ σ(b)` on the two halves of `dim` (size must be even) | |
| `Softmax(dim)` / `Softmin` / `LogSoftmax` | `e^{x-max}/Σ` (max-shifted) / `Softmax(-x)` / `x - max - log Σ e^{x-max}` | `Softmax2d` = softmax over channels |
| `AdaptiveLogSoftmaxWithLoss` | head over `cutoffs[0]` frequent classes + tail clusters with projections of size `in/div_value^i`; cost `O(in·(shortlist+clusters))` | `cutoffs` strictly increasing, `< n_classes`, else `ERR_DLLAYER_INVALID_CONFIG` |

`inplace <- true` reuses the input buffer; it is rejected (`ERR_DLLAYER_INPLACE_ON_LEAF`) when the input is a leaf requiring grad or when the tape still needs the pre-activation value (the check uses the tensor version counter).

## 3.2 Loss semantics

```vetra
$struct: LossOptions {
    Option[$arr[float64]] weight <- None;          # per-class weight (CrossEntropy/NLL/BCE: per-element or per-class as upstream)
    i64 ignore_index <- -100i64;                   # targets equal to this contribute 0 and are excluded from the mean's denominator
    str reduction <- "mean";                       # "none" | "mean" | "sum" | "batchmean" (KLDiv only)
    float64 label_smoothing <- 0.0;
}
$fn:"loss_with_options"(Module loss, &LossOptions o) -> Result[Module, DlLayerError];
```

| Loss | Definition (per sample) | Reduction detail |
| :--- | :--- | :--- |
| `CrossEntropyLoss` | `-log softmax(z)_y`; with label smoothing `ε`: `(1-ε)(-log p_y) + ε/K Σ_k (-log p_k)` | `mean` divides by the **weighted count of non-ignored targets** (`Σ w_{y_i}`), not by `N`; class-probability targets also accepted (float `[N,K]`) |
| `NLLLoss` | `-x_y` on log-probabilities | same weighting as above |
| `BCELoss` / `BCEWithLogitsLoss` | `-[y log p + (1-y) log(1-p)]`; logits form `max(z,0) - z y + log(1+e^{-|z|})`, `pos_weight` multiplies the positive term | `BCELoss` clamps `log` to `>= -100` |
| `MSELoss` / `L1Loss` | `(x-y)²` / `|x-y|` | `mean` over **all elements** |
| `HuberLoss(δ)` | `½r²` if `|r|<=δ` else `δ(|r|-½δ)` | |
| `SmoothL1Loss(β)` | `½r²/β` if `|r|<β` else `|r|-½β` | `β = 0` is `L1` |
| `KLDivLoss` | `y(log y - x)` with `x` log-probabilities (`log_target <- true`: `e^y(y - x)`) | `batchmean` divides by batch size (the mathematically correct KL); `mean` divides by all elements |
| `PoissonNLLLoss` / `GaussianNLLLoss` | `e^x - y x` (`log_input`) / `½(log max(var,ε) + (x-y)²/max(var,ε))` | `full` adds Stirling / `½log 2π` terms |
| `CTCLoss` / `NNFunctional::ctc_loss` | `-log Σ_{π ∈ B⁻¹(y)} Π_t p_t(π_t)` via forward-backward on the blank-extended target (`2U+1` states), log-space, `O(T·U)` per sample | needs `T >= U + #repeats`; infeasible sample -> `+inf` loss, or `0` with `zero_infinity <- true`; without it `ERR_DLLAYER_CTC_FEASIBILITY` is raised in checked mode; `mean` divides each loss by its target length first |
| `Margin*`, `Hinge*`, `Triplet*`, `CosineEmbedding` | standard margin formulations (`max(0, margin - ...)`) | `swap <- true` (triplet) uses the harder of the two negative distances |
| `BinaryFocalCrossentropy` / `CategoricalFocalCrossentropy` | `-α(1-p_t)^γ log p_t` | `from_logits` computes in log space |
| `DiceLoss` / `TverskyLoss` | `1 - (2TP + s)/(2TP + FP + FN + s)` / `1 - TP/(TP + αFP + βFN)` | smoothing `s <- 1.0`; `α+β` need not be 1 |
| Keras `*Crossentropy`, `Hinge`, `Poisson`, `LogCosh`, `MeanAbsolutePercentageError`, `MeanSquaredLogarithmicError`, `KLDivergenceKeras`, `HuberKeras` | as Keras definitions | Keras reduction is `sum_over_batch_size` (= `mean`) by default |

- Target index outside `[0, K)` and not `ignore_index` is `ERR_DLLAYER_INDEX_RANGE` (never undefined memory access); unknown reduction is `ERR_DLLAYER_REDUCTION`.
- Numerics: all softmax/log-sum-exp losses run in `float32` accumulation; `reduction <- "none"` returns a `[N]` (or elementwise) tensor and the caller reduces; losses are differentiable w.r.t. `input` only (targets are plain tensors) except `KLDivLoss` with probability targets when requested.
- `LossOptions` applies to every loss that has the corresponding upstream argument; arguments a loss does not have are `ERR_DLLAYER_INVALID_CONFIG`.

## 3.3 Initialisation math and gains

```text
fan_in  = size(1) · Π size(2..)      fan_out = size(0) · Π size(2..)         (tensors with < 2 dims: ERR_DLLAYER_INIT_FAN)
xavier_uniform   U(-a, a),  a = gain · √(6 / (fan_in + fan_out))            xavier_normal  N(0, gain² · 2/(fan_in + fan_out))
kaiming_uniform  U(-b, b),  b = gain · √(3 / fan)                            kaiming_normal N(0, gain² / fan)      gain = calculate_gain(nonlinearity, a)
trunc_normal     N(mean, std²) resampled into [a, b]
orthogonal       QR of a Gaussian matrix (sign-corrected), scaled by gain; rows or columns orthonormal
sparse           per column, a fraction `sparsity` of entries set to 0, rest N(0, std²)
dirac            identity convolution (channel i -> i, centre tap 1) per group
gains            linear/sigmoid/conv: 1;  tanh: 5/3;  relu: √2;  leaky_relu(a): √(2/(1+a²));  selu: 3/4
```

Keras initialisers: `GlorotUniform/Normal` = Xavier with gain 1, `HeUniform/Normal` = Kaiming `fan_in` + `relu` gain, `LecunUniform/Normal` = `√(1/fan_in)` variance scaling, `VarianceScaling(scale, mode, distribution)` general (`mode` in `fan_in/fan_out/fan_avg`; `distribution` in `truncated_normal`/`untruncated_normal`/`uniform`), `TruncatedNormal` (std corrected by `0.87962566103423978` so the post-truncation std is the requested one), `OrthogonalInit`, `IdentityInit` (2-D only). An unknown nonlinearity string is `ERR_DLLAYER_INIT_NONLINEARITY`. All initialisers write in place to a `$mut $param` and are COMPUTE.

## 3.4 Regularizers, constraints and `nn.utils`

- Regularisers add `l1·Σ|w|`, `l2·Σw²` (Keras: no ½) or `OrthogonalRegularizer`: `factor · ‖WWᵀ - I‖` (rows) to the loss through the layer's `$preg` loss list; they do not alter optimizer weight decay (decoupled decay is the optimizer's `weight_decay`). Constraints are applied **after each optimizer step** (`MaxNorm`: rescale rows whose norm exceeds `max_value`; `UnitNorm`; `NonNeg`: clamp at 0; `MinMaxNorm` with `rate` interpolation).
- `clip_grad_norm_(params, max_norm, norm_type)`: `total = ‖[‖g_i‖_p]‖_p`; `coef = min(1, max_norm/(total + 1e-6))`; every gradient is multiplied by `coef` (so a norm below `max_norm` is untouched); returns `total`. With `error_if_nonfinite <- true` a NaN/Inf total is `ERR_DLLAYER_NONFINITE_NORM` instead of poisoning all gradients. `clip_grad_value_` clamps each element to `[-c, c]`.
- `parameters_to_vector` / `vector_to_parameters` flatten/restore in `parameters()` order (length mismatch is `ShapeMismatchForwardError`). `fuse_conv_bn_eval` requires both modules in eval mode and `bn.num_features == conv.out_channels`.
- **Pruning**: `prune_l1_unstructured(module, name, amount)` masks the `amount` fraction (float in `[0,1]`) or count (integer) of smallest-magnitude weights; `prune_ln_structured(..., n, dim)` removes whole slices along `dim` with smallest `L_n` norm. Pruning stores `weight_orig` (`$param`) and `weight_mask` (`$pbuf`) and recomputes `weight = weight_orig ⊙ weight_mask` on each forward (via a parametrization); `prune_remove` makes the sparsity permanent (deletes `weight_orig`/mask). Repeated pruning composes masks (iterative magnitude pruning). Invalid amount is `ERR_DLLAYER_PRUNE_AMOUNT`.
- **Parametrizations**: `register_parametrization(module, name, p)` makes `module.name` a computed tensor `p(original)`; cached within a `with cached()` scope; registering twice on the same tensor appends to a chain, a parametrization whose `right_inverse` is missing blocks assignment of the tensor (`ERR_DLLAYER_PARAMETRIZATION`). `remove_parametrizations(.., leave_parametrized)` keeps either the computed value or the original.

---

# 4. REFERENCE: PARITY MAP, CONTRACTS, EDGE CASES, EXAMPLES, TESTS & MIGRATION

## 4.1 Cross-Language Parity Map

| Capability | C / C++ (LibTorch / cuDNN) | Python (PyTorch / Keras) | Rust (`burn` / `candle`) | Java (DL4J / DJL) | Vetra `$std::dl::nn` |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Linear / Conv layers | `torch::nn::Linear`, `Conv2d` | `nn.Linear`, `nn.Conv2d`, `keras.layers.Dense` | `burn::nn::Linear`, `Conv2d` | `DenseLayer`, `ConvolutionLayer` | `Linear`, `Dense`, `Conv1d`–`Conv3d`, `LazyConv*` |
| Normalization | `BatchNorm2d`, `LayerNorm` | `nn.BatchNorm2d`, `nn.RMSNorm` | `BatchNorm`, `LayerNorm` | `BatchNormalization` | `BatchNorm1d`–`3d`, `SyncBatchNorm`, `LayerNorm`, `RMSNorm`, `GroupNorm` |
| Attention & Transformers | `nn::MultiheadAttention`, FlashAttn | `nn.MultiheadAttention`, `F.scaled_dot_product_attention` | `MultiHeadAttention` | `MultiHeadAttentionLayer` | `MultiheadAttention`, `GroupedQueryAttention`, `MultiHeadLatentAttention`, `NNFunctional::scaled_dot_product_attention` |
| MoE & Hybrid ML/DL | Megatron-Core MoE | `MixtralSparseMoeBlock` | custom | custom | `MixtureOfExpertsLayer`, `HybridMixtureOfExpertsLayer` (`dl::*` + `ml::*`) |
| Losses | `CrossEntropyLoss`, `MSELoss` | `nn.CrossEntropyLoss`, `keras.losses.*` | `CrossEntropyLoss`, `MseLoss` | `LossMCXENT`, `LossMSE` | All 22 PyTorch + 19 Keras losses (`CrossEntropyLoss`, `CTCLoss`, `DiceLoss`, etc.) |
| Init / Utils / Pruning | `torch::nn::init`, `clip_grad_norm_` | `nn.init.*`, `nn.utils.*` | `Initializer` | `WeightInit` | `NNInit`, `KerasInitializer`, `NNUtils` |

## 4.2 Layer & Functional Contract Matrix

| Component | Complexity | Memory Ownership (`$vmem`) | Thread-Safety | Primary Errors |
| :--- | :--- | :--- | :--- | :--- |
| `Linear` / `Dense` | `O(B · in · out)` | `weight` / `kernel` & `bias` in `$param` | Concurrent `$fw` safe; `init` mutates `$param` | `ShapeMismatchForwardError` |
| `Conv1d`–`Conv3d` / `SeparableConv*` | `O(B · C_out · C_in/g · K · spatial)` | `$param` weights; `$preg` im2col/Winograd scratch | Concurrent `$fw` safe | `ShapeMismatchForwardError` |
| `BatchNorm*` / `SyncBatchNorm` | `O(N)` per forward/backward | `$param` (`gamma`/`beta`) + `$pbuf` (`running_mean`/`var`) | `.eval()` thread-safe; `train()` mutates `$pbuf`; `SyncBatchNorm` all-reduces across ranks | `ShapeMismatchForwardError` |
| `MultiheadAttention` / `GroupedQueryAttention` | `O(B · H · S² · D)` (Flash SDPA `O(S)` memory) | `$param` projections; optional `StaticKVCache` in `$pbuf` | `$fw` safe without KV cache; `&mut StaticKVCache` requires exclusive stream | `ShapeMismatchForwardError` |
| `Embedding` / `EmbeddingBag` | `O(B · L · D)` | `$param` table; `sparse: true` emits `$pslice` gradients | Concurrent `$fw` safe; sparse scatter mutates `$param` | `ShapeMismatchForwardError` |
| `NNInit::*` | `O(numel(tensor))` | Mutates `$mut $param[float32]` in-place | Exclusive `&mut` required | `NonParametricContainerError` |
| `NNUtils::clip_grad_norm_` | `O(total_params)` | Reads/scales `$preg` slots of `$plist[$mut $param]` | Exclusive optimizer/step thread | `DlLayerError` (`ERR_DLLAYER_NONFINITE_NORM`), `NonParametricContainerError` |
| `NNUtils::fuse_conv_bn_eval` | `O(C_out · C_in · K)` | Produces a new `Conv2d` with folded `$param` | Requires `.eval()` mode; not concurrent with `train()` | `ShapeMismatchForwardError` |

## 4.3 Edge Cases & Numerical Stability

1. **`Conv*` padding modes & groups**: `in_channels % groups == 0` and `out_channels % groups == 0` are checked at construction; invalid `padding` strings other than `"valid"` / `"same"` / numeric tuples fail immediately.
2. **`BatchNorm*` in `.eval()` vs `train()` with `batch_size == 1`**: during `train()`, `BatchNorm*` with `batch_size == 1` cannot compute unbiased variance (`N - 1 = 0`) and raises a shape/stat error unless `.eval()` is active.
3. **`scaled_dot_product_attention` backend selection**: `SdpaBackend::FLASH_ATTENTION` requires `float16`/`bfloat16` and `head_dim <= 256`; otherwise it falls back to `EFFICIENT_ATTENTION` or `MATH` without changing numerical semantics.
4. **`CrossEntropyLoss` & `BCEWithLogitsLoss` log-sum-exp stability**: both compute log-sum-exp in `float32` accumulation internally even when activations are `float16`/`bfloat16`, preventing underflow/overflow.
5. **`CTCLoss` with `zero_infinity: true`**: sequences where `input_length < target_length` produce `+inf` loss; `zero_infinity: true` zeroes both the infinite loss and its gradients instead of propagating `NaN`.
6. **`clip_grad_norm_` with `error_if_nonfinite: true`**: if total norm is `NaN` or `Inf`, returns `Err` instead of scaling parameters by `NaN`.
7. **Hybrid MoE (`HybridMixtureOfExpertsLayer`)**: `ml::*` expert slots are `$static` and excluded from `named_parameters()`; gradients flow only through `dl::*` experts and `HybridExpertRouter` via `StraightThroughBridge`.

## 4.4 Worked Example — GQA + SwiGLU Transformer Block With Init & Grad Clipping

```vetra
$import: { $std::dl; }

$cls: "TransformerBlock" implements Module {
    $field: RMSNorm attn_norm;
    $field: GroupedQueryAttention attn;
    $field: RMSNorm ffn_norm;
    $field: SwiGLUFFN ffn;

    $mtd: "new"(usize d_model, usize n_heads, usize n_kv_heads, usize hidden_dim) -> TransformerBlock {
        $var: TransformerBlock blk <- TransformerBlock {
            attn_norm: RMSNorm::new([d_model], Some(1e-6)),
            attn: GroupedQueryAttention::new(d_model, n_heads, n_kv_heads, false),
            ffn_norm: RMSNorm::new([d_model], Some(1e-6)),
            ffn: SwiGLUFFN::new(d_model, hidden_dim)
        };
        NNInit::kaiming_uniform_(blk.ffn.gate_proj.weight, 0.0, "fan_in", "silu");
        $ret blk;
    }

    $mtd: $fw(&$preg[float16] x, Option[&mut StaticKVCache] kv_cache <- None) -> $preg[float16] {
        $var: $preg[float16] h <- x + $cslf.attn($cslf.attn_norm(x), kv_cache);
        $ret h + $cslf.ffn($cslf.ffn_norm(h));
    }
}

$fn: clip_and_check(&$plist[$mut $param[float32]] params) -> Result[float64, DlLayerError] {
    $var: float64 norm <- NNUtils::clip_grad_norm_(params, 1.0, 2.0, true)?;
    $ret Ok(norm);
}
```

## 4.5 Performance, Platform & Test Guidance

- **Flash SDPA & TensorCore Fusion**: `GroupedQueryAttention`, `MultiHeadLatentAttention`, and `NNFunctional::scaled_dot_product_attention` dispatch to fused FlashAttention-style kernels (tiles held in on-chip shared memory / `$tier0_cache`) on GPU and tiled AMX/AVX-512 on CPU.
- **Conv-BN Folding**: call `NNUtils::fuse_conv_bn_eval(conv, bn)` before exporting to `.vts`/ONNX/TFLite to eliminate batch-norm memory traffic during inference.
- **Testing & Benchmarks**:
  - **Shape & parity tests**: test every `Conv*`/`Pool*`/`Pad*` layer on boundary kernel sizes, dilations, and odd spatial dimensions; verify `fuse_conv_bn_eval` output matches `conv -> bn` within `1e-5` (`f32`).
  - **Gradient checks**: verify `SwiGLUFFN`, `RMSNorm`, `HuberLoss`, and `CTCLoss` backward passes via `AutogradFunctional::vjp`.
  - **Benchmarks**: report TFLOP/s for `Linear`/`Conv2d`/`scaled_dot_product_attention` across `f32`, `bf16`, and `f16` on target CPU/GPU/MPU backends.
- **Cross-links**: [`std-dl-library.md`](std-dl-library.md), [`std-dl-optimizers-schedules-library.md`](std-dl-optimizers-schedules-library.md), [`std-dl-distributed-compiler-deploy-library.md`](std-dl-distributed-compiler-deploy-library.md).

## 4.6 Additional edge cases (continues 4.3)

8. **BatchNorm momentum convention**: PyTorch `momentum <- 0.1` weights the new batch; Keras `momentum <- 0.99` weights the old value. Porting `m_keras = 1 - m_torch`; both classes keep their own default.
9. **`CrossEntropyLoss` ignore_index and the mean**: a batch whose targets are all `ignore_index` yields `NaN` under `mean` upstream; here it yields `0` with a diagnostic (denominator floored at 1) and `reduction <- "none"` gives all zeros.
10. **Attention with fully-masked rows** returns zeros (see 2.2), so left-padding with an all-`false` mask is safe; with `is_causal` and `S_q != S_k` the causal diagonal is aligned to the bottom-right (decoding with a KV cache), not the top-left.
11. **Dropout under `$ppl`/checkpointing**: masks are a pure function of `(seed, module_id, step)`, so recomputation in backward reproduces the forward mask exactly; `.eval()` removes all stochastic layers including `RReLU`.
12. **Weight tying** (`lm_head.weight = embed.weight`): the shared `$param` appears once in `named_parameters()`; the sparse-gradient `Embedding` and a dense `Linear` head producing a dense gradient on the same tensor force a dense accumulation (sparse flag is ignored with a note).
13. **`LazyLinear` and checkpoint loading**: loading a state dict into an uninitialised lazy module materialises it from the saved shape; `StateDictKeyMismatchError` (`E6009`) if keys differ.
14. **`float16` overflow in `Softmax`/`LayerNorm`** is avoided by `float32` internal math; a `NaN` that still reaches `clip_grad_norm_` is reported by `ERR_DLLAYER_NONFINITE_NORM` (when requested) or quarantined by the engine (`E6006`).

## 4.7 Worked example — ResNet basic block, loss with `ignore_index`, QAT-ready fold

```vetra
$import: { $std::dl; }

$cls: "BasicBlock" implements Module {
    $field: Conv2d conv1; $field: BatchNorm2d bn1; $field: Conv2d conv2; $field: BatchNorm2d bn2; $field: ReLU act;
    $mtd: "new"(usize c) -> Result[BasicBlock, DlLayerError] {
        $ret Ok(BasicBlock {
            conv1: Conv2d::new(c, c, (3usize, 3usize), (1usize, 1usize), (1usize, 1usize), 1usize, false)?, bn1: BatchNorm2d::new(c, 1e-5, 0.1)?,
            conv2: Conv2d::new(c, c, (3usize, 3usize), (1usize, 1usize), (1usize, 1usize), 1usize, false)?, bn2: BatchNorm2d::new(c, 1e-5, 0.1)?,
            act: ReLU::new(false)?
        });
    }
    $mtd: $fw(&$preg[float32] x) -> Result[$preg[float32], DlLayerError] {
        $var: $preg[float32] h <- $cslf.act(&$cslf.bn1(&$cslf.conv1(x)?)?)?;
        h <- $cslf.bn2(&$cslf.conv2(&h)?)?;
        $ret $cslf.act(&(h + x));
    }
}

$fn:"segmentation_loss"(&$preg[float32] logits, &TorchTensor[i64] target) -> Result[$preg[float32], DlLayerError] {
    $var: LossOptions o <- LossOptions { ignore_index: 255i64, label_smoothing: 0.05, reduction: "mean" };
    $var: CrossEntropyLoss ce <- loss_with_options(CrossEntropyLoss::new("mean", 0.05)?, &o)?;
    $ret ce(logits, target);
}

$test: "conv_output_size_rules" {
    $var: Conv2d c <- Conv2d::new(3usize, 8usize, (3usize, 3usize), (2usize, 2usize), (1usize, 1usize), 1usize, true).unwrap();
    assert_eq(c(&zeros_preg(&[1usize, 3usize, 32usize, 32usize])).unwrap().shape(), [1usize, 8usize, 16usize, 16usize]);   # floor((32+2-2-1)/2)+1
}

$test: "batchnorm_single_value_train_is_an_error" {
    $var: BatchNorm1d bn <- BatchNorm1d::new(4usize, 1e-5, 0.1, true, true).unwrap();
    bn.train();
    assert_eq(bn(&zeros_preg(&[1usize, 4usize])), Err(DlLayerError::ERR_DLLAYER_BATCH_TOO_SMALL));
}

$test: "ce_ignore_index_excluded_from_denominator" {
    $var: $preg[float32] z <- preg2d([[2.0, 0.0], [0.0, 2.0], [9.0, 9.0]]);
    $var: TorchTensor[i64] t <- tensor1d_i64([0, 1, 255]);
    $var: float64 got <- segmentation_loss_plain(&z, &t).unwrap().item();     # label_smoothing 0, ignore_index 255
    assert(abs(got - 0.126928) < 1e-5);                                       # mean of two samples, each -log(e^2/(e^2+1))
}

$bench: "scaled_dot_product_attention_b8_h16_s2048_d64_bf16"(iterations: 20, warmup: 3) {
    $var: $preg[bfloat16] q <- randn_preg(&[8usize, 16usize, 2048usize, 64usize], 1u64);
    black_box(NNFunctional::scaled_dot_product_attention(&q, &q, &q, None, 0.0, true, None));
}
```

`zeros_preg`, `randn_preg`, `preg2d`, `tensor1d_i64`, `segmentation_loss_plain` are `$std::testing` helpers (the last is `CrossEntropyLoss` with `label_smoothing <- 0`).

## 4.8 Migration table: C / C++ / Java / Python / Rust -> Vetra

| Upstream | Vetra | Differences |
| :--- | :--- | :--- |
| `torch.nn.Conv2d(in, out, k, stride, padding, dilation, groups, bias, padding_mode)` | `Conv2d::new` + `ConvOptions`/`with_conv_options` | `padding <- "same"` supported for all strides |
| `torch.nn.BatchNorm2d`, `SyncBatchNorm.convert_sync_batchnorm` | `BatchNorm2d`, `SyncBatchNorm` | statistics all-reduce is ASYNC and fused |
| `tf.keras.layers.BatchNormalization(momentum=0.99)` | `BatchNormalization` | momentum convention inverted vs PyTorch (4.6 #8) |
| `torch.nn.MultiheadAttention`, `F.scaled_dot_product_attention` | `MultiheadAttention`, `NNFunctional::scaled_dot_product_attention` | forced unavailable backend is an error, auto never silent-falls-back below `MATH` without a note |
| `torch.nn.LSTM(proj_size=...)`, `pack_padded_sequence` | `LSTM`, `PackedSequence` | `enforce_sorted` violation is typed |
| `torch.nn.CrossEntropyLoss(ignore_index, label_smoothing, weight)` | `CrossEntropyLoss` + `LossOptions` | same denominator rule |
| `torch.nn.init.*`, `tf.keras.initializers.*` | `NNInit`, `Glorot*`/`He*`/... | per-parameter RNG streams |
| `torch.nn.utils.clip_grad_norm_`, `prune.*`, `parametrize.*` | `NNUtils::*` | `error_if_nonfinite` typed |
| LibTorch `torch::nn::Conv2dOptions`, cuDNN descriptors (C++/C) | `Conv2d`, `ConvOptions` | descriptor management internal |
| DL4J `ConvolutionLayer`, `LSTM`, `LossMCXENT` (Java) | `Conv2d`, `LSTM`, `CrossEntropyLoss` | |
| PyTorch `forward` / `__call__`, Keras `call` / `__call__`, burn `forward`, DL4J `output` (inference pass), Flax `__call__` | `$mtd: $fw(...)`; invoked as the direct object call `layer(x)` | no dot operator; see `std-dl-library.md` Section 3.2 |
| PyTorch `model.eval()` / `model.train()` | `model.eval()` (`$eval`) / `model.train()` | see `std-dl-library.md` Section 3.3 |
| Rust `burn::nn::*`, `candle_nn::*` | same layer names | `Result` everywhere in both |
