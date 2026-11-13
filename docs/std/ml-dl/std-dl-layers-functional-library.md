# DL PACKAGE MEMBER: LAYERS, `nn.functional`, INIT, LOSSES & KERAS LAYERS ($std::dl::nn, functional, keras.layers)

- **NOTE**: Member #2 of the **`std-dl`** Standard Library Package ([`std-dl-library.md`](std-dl-library.md), `$default` scope). Covers complete **PyTorch (`torch.nn`, `torch.nn.functional`, `torch.nn.init`, `torch.nn.utils`)** and **TensorFlow / Keras (`tf.keras.layers`, `tf.keras.losses`, `tf.keras.activations`, `tf.keras.initializers`, `tf.keras.regularizers`, `tf.keras.constraints`)** parity—strictly excluding raw matrix/tensor math already defined in [`$std::linalg`](../math/std-matrix-tensor-library.md).
- **NOTE**: All trainable layer weights live in **`$param`**, running stats & masks live in **`$pbuf`**, sub-layer collections live in **`$plist` / `$pdict`**, sparse embeddings emit **`$pslice`**, sequence unrolls use **`$parray`**, and intermediate activations/gradients live in **`$preg`**.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax (`__xxx`) is strictly forbidden.

---

# 1. LINEAR, CONVOLUTION, POOLING, PADDING & NORMALIZATION LAYERS (`$std::dl::nn`, `keras.layers`)

```vetra
# Linear, Bilinear, Identity & Merge Layers
$cls: "Identity"     { $mtd: "new"() -> Identity; $mtd: "forward"($self_ref, &$preg[float32] x) -> $preg[float32]; }
$cls: "Linear"       { $field: $param[float32] weight; $field: Option[$param[float32]] bias; $mtd: "new"(usize in_features, usize out_features, bool bias <- true) -> Linear; $mtd: "forward"($self_ref, &$preg[float32] x) -> $preg[float32]; }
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
$cls: "IntegerLookup"        { $field: $pbuf[i64] vocab; $mtd: "new"(Option[usize] max_tokens <- None) -> IntegerLookup; $mtd: "adapt"($mut self, Any data) -> void; }
$cls: "StringLookup"         { $field: $pbuf[str] vocab; $mtd: "new"(Option[usize] max_tokens <- None) -> StringLookup; $mtd: "adapt"($mut self, Any data) -> void; }
$cls: "NormalizationLayer"   { $field: $pbuf[float32] mean; $field: $pbuf[float32] variance; $mtd: "new"(i32 axis <- -1) -> NormalizationLayer; $mtd: "adapt"($mut self, Any data) -> void; }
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

---

# 2. RECURRENT, ATTENTION, TRANSFORMERS, EMBEDDINGS & DROPOUT (`$parray`, `$pslice`, `$param`)

```vetra
# Recurrent Neural Networks (use $parray for unrolled differentiable sequence states)
$cls: "RNN"          { $field: $plist[$param[float32]] all_weights; $mtd: "new"(usize input_size, usize hidden_size, usize num_layers <- 1u, str nonlinearity <- "tanh", bool bias <- true, bool batch_first <- false, float64 dropout <- 0.0, bool bidirectional <- false) -> RNN; $mtd: "forward"($self_ref, &$preg[float32] input, Option[&$preg[float32]] hx <- None) -> ($preg[float32] output, $preg[float32] h_n); }
$cls: "LSTM"         { $field: $plist[$param[float32]] all_weights; $mtd: "new"(usize input_size, usize hidden_size, usize num_layers <- 1u, bool bias <- true, bool batch_first <- false, float64 dropout <- 0.0, bool bidirectional <- false, usize proj_size <- 0u) -> LSTM; $mtd: "forward"($self_ref, &$preg[float32] input, Option[(&$preg[float32], &$preg[float32])] hx <- None) -> ($preg[float32] output, ($preg[float32] h_n, $preg[float32] c_n)); }
$cls: "GRU"          { $field: $plist[$param[float32]] all_weights; $mtd: "new"(usize input_size, usize hidden_size, usize num_layers <- 1u, bool bias <- true, bool batch_first <- false, float64 dropout <- 0.0, bool bidirectional <- false) -> GRU; $mtd: "forward"($self_ref, &$preg[float32] input, Option[&$preg[float32]] hx <- None) -> ($preg[float32] output, $preg[float32] h_n); }
$cls: "RNNCell"      { $mtd: "new"(usize input_size, usize hidden_size, str nonlinearity <- "tanh") -> RNNCell; }
$cls: "LSTMCell"     { $mtd: "new"(usize input_size, usize hidden_size) -> LSTMCell; }
$cls: "GRUCell"      { $mtd: "new"(usize input_size, usize hidden_size) -> GRUCell; }
$cls: "SimpleRNN"    { $mtd: "new"(usize units, str activation <- "tanh", bool return_sequences <- false, bool return_state <- false) -> SimpleRNN; }
$cls: "SimpleRNNCell"{ $mtd: "new"(usize units, str activation <- "tanh") -> SimpleRNNCell; }
$cls: "StackedRNNCells"{ $field: $plist[KerasLayer] cells; $mtd: "new"(&$arr[KerasLayer] cells) -> StackedRNNCells; }
$cls: "Bidirectional"{ $mtd: "new"(KerasLayer layer, str merge_mode <- "concat") -> Bidirectional; }
$cls: "TimeDistributed"{ $mtd: "new"(KerasLayer layer) -> TimeDistributed; }
$cls: "PackedSequence"{ $field: $preg[float32] data; $field: $arr[i64] batch_sizes; $mtd: "pack_padded_sequence"(&$preg[float32] input, &$arr[i64] lengths, bool batch_first <- false, bool enforce_sorted <- true) -> PackedSequence; $mtd: "pad_packed_sequence"(&$self, bool batch_first <- false, float64 padding_value <- 0.0) -> ($preg[float32] padded, $arr[i64] lengths); }

# Attention, Flash SDPA, Transformers & $ppl LLM / Mixture-of-Experts (MoE) / SSM Building Blocks
$enum: SdpaBackend { MATH, FLASH_ATTENTION, EFFICIENT_ATTENTION, CUDNN_ATTENTION }
$cls: "MultiheadAttention" {
    $field: $param[float32] in_proj_weight; $field: Option[$param[float32]] in_proj_bias; $field: Linear out_proj;
    $mtd: "new"(usize embed_dim, usize num_heads, float64 dropout <- 0.0, bool bias <- true, bool kdim <- false, bool vdim <- false, bool batch_first <- false) -> MultiheadAttention;
    $mtd: "forward"($self_ref, &$preg[float32] query, &$preg[float32] key, &$preg[float32] value, Option[&$pbuf[bool]] attn_mask <- None, bool need_weights <- true, bool is_causal <- false) -> ($preg[float32] attn_out, Option[$preg[float32]] attn_weights);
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
$cls: "StaticKVCache"          { $field: $pbuf[float16] k_cache; $field: $pbuf[float16] v_cache; $mtd: "new"(usize max_batch, usize num_kv_heads, usize max_seq_len, usize head_dim) -> StaticKVCache; $mtd: "update"($mut self, usize cache_pos, &$preg[float16] k_val, &$preg[float16] v_val) -> ($pbuf[float16] keys, $pbuf[float16] values); }
$cls: "SlidingWindowMask"      { $field: $pbuf[bool] mask; $mtd: "new"(usize seq_len, usize window_size) -> SlidingWindowMask; }
$cls: "GroupedQueryAttention"  { $field: Linear q_proj; $field: Linear k_proj; $field: Linear v_proj; $field: Linear o_proj; $mtd: "new"(usize d_model, usize num_heads, usize num_kv_heads, bool qkv_bias <- false) -> GroupedQueryAttention; $mtd: "forward"($self_ref, &$preg[float16] x, Option[&mut StaticKVCache] kv_cache <- None) -> $preg[float16]; }
$cls: "MultiHeadLatentAttention"{ $field: Linear kv_a_proj; $field: Linear kv_b_proj; $field: Linear q_proj; $field: Linear o_proj; $mtd: "new"(usize d_model, usize num_heads, usize kv_lora_rank, usize q_lora_rank) -> MultiHeadLatentAttention; }
$cls: "SwiGLUFFN"              { $field: Linear gate_proj; $field: Linear up_proj; $field: Linear down_proj; $mtd: "new"(usize d_model, usize hidden_dim) -> SwiGLUFFN; $mtd: "forward"($self_ref, &$preg[float16] x) -> $preg[float16]; }
$cls: "GeGLUFFN"               { $field: Linear gate_proj; $field: Linear up_proj; $field: Linear down_proj; $mtd: "new"(usize d_model, usize hidden_dim) -> GeGLUFFN; }
$cls: "TopKRouter"             { $field: $param[float32] gate_weight; $mtd: "new"(usize d_model, usize num_experts, usize top_k <- 2u, bool norm_topk_prob <- true) -> TopKRouter; $mtd: "forward"($self_ref, &$preg[float16] hidden) -> ($pslice[float16] dispatch, $preg[float32] aux_load_balance_loss); }
$cls: "MoEExpertGroup"         { $field: $plist[SwiGLUFFN] experts; $mtd: "new"(usize num_experts, usize d_model, usize hidden_dim) -> MoEExpertGroup; }
$cls: "MixtureOfExpertsLayer"  { $field: TopKRouter router; $field: MoEExpertGroup expert_group; $field: Option[SwiGLUFFN] shared_expert; $mtd: "new"(usize d_model, usize hidden_dim, usize num_experts, usize top_k <- 2u, float64 capacity_factor <- 1.25) -> MixtureOfExpertsLayer; $mtd: "forward"($self_ref, &$preg[float16] x) -> ($preg[float16] out, $preg[float32] aux_loss); }
$cls: "DlDiffExpertSlot"       { $field: str slot_key; $field: Module expert_module; $mtd: "new"(str slot_key, Module expert_module) -> DlDiffExpertSlot; $mtd: "forward"($self_ref, &$preg[float32] x) -> $preg[float32]; }
$cls: "MlStaticExpertSlot"     { $field: str slot_key; $field: $static Any frozen_ml_estimator; $field: str bridge_policy; $mtd: "new"(str slot_key, &$static Any frozen_ml_estimator, str bridge_policy <- "StraightThrough") -> MlStaticExpertSlot; $mtd: "forward_ste"($self_ref, &$preg[float32] x) -> $preg[float32]; }
$cls: "StraightThroughBridge"  { $mtd: "combine"(&$preg[float32] router_probs, &$static Any frozen_ml_expert, &$plist[SwiGLUFFN] dl_experts, &$pslice[float32] dispatch) -> $preg[float32]; }
$cls: "HybridResidualSpine"    { $field: Linear dl_proj; $mtd: "new"(usize ml_out_dim, usize d_model) -> HybridResidualSpine; $mtd: "forward"($self_ref, &$preg[float32] x_dl, &$static Mat[float64] ml_static_feat) -> $preg[float32]; }
$cls: "HybridExpertRouter"     { $field: $param[float32] w_gate; $field: usize num_ml_slots; $field: usize num_dl_slots; $mtd: "new"(usize d_model, usize num_ml_slots, usize num_dl_slots, usize top_k <- 2u) -> HybridExpertRouter; $mtd: "route"($self_ref, &$preg[float32] x) -> ($pslice[float32] dispatch_indices, $preg[float32] gate_probs); }
$cls: "HybridMixtureOfExpertsLayer" {
    $field: HybridExpertRouter router;
    $field: $pdict[str, DlDiffExpertSlot] dl_lane_experts;    # Prefixed "dl::*" — trainable via optimizer
    $field: $static $dict ml_lane_experts;                    # Prefixed "ml::*" — frozen $static, excluded from named_parameters()
    $field: HybridResidualSpine residual_bridge;
    $mtd: "new"(HybridExpertRouter router, &$arr[DlDiffExpertSlot] dl_experts, &$static $arr[MlStaticExpertSlot] ml_experts, HybridResidualSpine residual_bridge) -> HybridMixtureOfExpertsLayer;
    $mtd: "forward"($self_ref, &$preg[float32] x_dl, &$static Mat[float64] x_tab) -> ($preg[float32] out, $preg[float32] aux_loss);
}
$cls: "MambaSSMBlock"          { $field: $param[float32] a_log; $field: $param[float32] d_skip; $field: Linear in_proj; $field: Linear out_proj; $mtd: "new"(usize d_model, usize d_state <- 16u, usize d_conv <- 4u, usize expand <- 2u) -> MambaSSMBlock; }

# Embeddings ($pslice sparse gradients), Dropout & Noise
$cls: "Embedding"        { $field: $param[float32] weight; $mtd: "new"(usize num_embeddings, usize embedding_dim, Option[usize] padding_idx <- None, bool sparse <- false) -> Embedding; $mtd: "forward"($self_ref, &TorchTensor[i64] indices) -> $preg[float32]; }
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
$cls: "L1Loss"                        { $mtd: "new"(str reduction <- "mean") -> L1Loss; $mtd: "call"($self_ref, &$preg[float32] input, &TorchTensor[float32] target) -> $preg[float32]; }
$cls: "MSELoss"                       { $mtd: "new"(str reduction <- "mean") -> MSELoss; $mtd: "call"($self_ref, &$preg[float32] input, &TorchTensor[float32] target) -> $preg[float32]; }
$cls: "CrossEntropyLoss"              { $mtd: "new"(str reduction <- "mean", float64 label_smoothing <- 0.0) -> CrossEntropyLoss; $mtd: "call"($self_ref, &$preg[float32] input, &TorchTensor[i64] target) -> $preg[float32]; }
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

$trait: KerasInitializer { $fn:"call"(&self, &$arr[usize] shape, TensorDType dtype <- TensorDType::Float32) -> $param[float32]; }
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

$trait: KerasRegularizer      { $fn:"call"(&self, &$param[float32] x) -> $preg[float32]; }
$cls: "L1Regularizer"         { $mtd: "new"(float64 l1 <- 0.01) -> L1Regularizer; }
$cls: "L2Regularizer"         { $mtd: "new"(float64 l2 <- 0.01) -> L2Regularizer; }
$cls: "L1L2Regularizer"       { $mtd: "new"(float64 l1 <- 0.0, float64 l2 <- 0.0) -> L1L2Regularizer; }
$cls: "OrthogonalRegularizer" { $mtd: "new"(float64 factor <- 0.01, str mode <- "rows") -> OrthogonalRegularizer; }

$trait: KerasConstraint  { $fn:"call"(&self, &$param[float32] w) -> $param[float32]; }
$cls: "MaxNormConstraint"    { $mtd: "new"(float64 max_value <- 2.0, i32 axis <- 0) -> MaxNormConstraint; }
$cls: "MinMaxNormConstraint" { $mtd: "new"(float64 min_value <- 0.0, float64 max_value <- 1.0, float64 rate <- 1.0, i32 axis <- 0) -> MinMaxNormConstraint; }
$cls: "NonNegConstraint"     { $mtd: "new"() -> NonNegConstraint; }
$cls: "UnitNormConstraint"   { $mtd: "new"(i32 axis <- 0) -> UnitNormConstraint; }

$cls: "NNUtils" {
    $mtd: "clip_grad_norm_"(&$plist[$mut $param[float32]] parameters, float64 max_norm, float64 norm_type <- 2.0, bool error_if_nonfinite <- false) -> Result[float64, NonParametricContainerError];
    $mtd: "clip_grad_value_"(&$plist[$mut $param[float32]] parameters, float64 clip_value) -> Result[void, NonParametricContainerError];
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
    KerasConstraint, MaxNormConstraint, MinMaxNormConstraint, NonNegConstraint, UnitNormConstraint, NNUtils
};
```

---

# 4. REFERENCE ADDENDUM: API CONTRACTS, PARITY MAP, EDGE CASES & TEST GUIDANCE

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
| `Linear` / `Dense` | `O(B · in · out)` | `weight` / `kernel` & `bias` in `$param` | Concurrent `forward` safe; `init` mutates `$param` | `ShapeMismatchForwardError` |
| `Conv1d`–`Conv3d` / `SeparableConv*` | `O(B · C_out · C_in/g · K · spatial)` | `$param` weights; `$preg` im2col/Winograd scratch | Concurrent `forward` safe | `ShapeMismatchForwardError` |
| `BatchNorm*` / `SyncBatchNorm` | `O(N)` per forward/backward | `$param` (`gamma`/`beta`) + `$pbuf` (`running_mean`/`var`) | `eval()` thread-safe; `train()` mutates `$pbuf`; `SyncBatchNorm` all-reduces across ranks | `ShapeMismatchForwardError` |
| `MultiheadAttention` / `GroupedQueryAttention` | `O(B · H · S² · D)` (Flash SDPA `O(S)` memory) | `$param` projections; optional `StaticKVCache` in `$pbuf` | `forward` safe without KV cache; `&mut StaticKVCache` requires exclusive stream | `ShapeMismatchForwardError` |
| `Embedding` / `EmbeddingBag` | `O(B · L · D)` | `$param` table; `sparse: true` emits `$pslice` gradients | Concurrent `forward` safe; sparse scatter mutates `$param` | `ShapeMismatchForwardError` |
| `NNInit::*` | `O(numel(tensor))` | Mutates `$mut $param[float32]` in-place | Exclusive `&mut` required | `NonParametricContainerError` |
| `NNUtils::clip_grad_norm_` | `O(total_params)` | Reads/scales `$preg` slots of `$plist[$mut $param]` | Exclusive optimizer/step thread | `NonParametricContainerError`, `NanOrInfGradientOverflowError` |
| `NNUtils::fuse_conv_bn_eval` | `O(C_out · C_in · K)` | Produces a new `Conv2d` with folded `$param` | Requires `eval()` mode; not concurrent with `train()` | `ShapeMismatchForwardError` |

## 4.3 Edge Cases & Numerical Stability

1. **`Conv*` padding modes & groups**: `in_channels % groups == 0` and `out_channels % groups == 0` are checked at construction; invalid `padding` strings other than `"valid"` / `"same"` / numeric tuples fail immediately.
2. **`BatchNorm*` in `eval()` vs `train()` with `batch_size == 1`**: during `train()`, `BatchNorm*` with `batch_size == 1` cannot compute unbiased variance (`N - 1 = 0`) and raises a shape/stat error unless `eval()` is active.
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

    $mtd: "forward"($self_ref, &$preg[float16] x, Option[&mut StaticKVCache] kv_cache <- None) -> $preg[float16] {
        $var: $preg[float16] h <- x + $cslf.attn.forward($cslf.attn_norm.forward(x), kv_cache);
        $ret h + $cslf.ffn.forward($cslf.ffn_norm.forward(h));
    }
}

$fn: clip_and_check(&$plist[$mut $param[float32]] params) -> Result[float64, DlError] {
    $var: float64 norm <- NNUtils::clip_grad_norm_(params, 1.0, 2.0, true)?;
    $ret Ok(norm);
}
```

## 4.5 Performance, Platform & Test Guidance

- **Flash SDPA & TensorCore Fusion**: `GroupedQueryAttention`, `MultiHeadLatentAttention`, and `NNFunctional::scaled_dot_product_attention` dispatch to fused FlashAttention-style kernels in `$tier1_vram` SRAM on GPU and tiled AMX/AVX-512 on CPU.
- **Conv-BN Folding**: call `NNUtils::fuse_conv_bn_eval(conv, bn)` before exporting to `.vts`/ONNX/TFLite to eliminate batch-norm memory traffic during inference.
- **Testing & Benchmarks**:
  - **Shape & parity tests**: test every `Conv*`/`Pool*`/`Pad*` layer on boundary kernel sizes, dilations, and odd spatial dimensions; verify `fuse_conv_bn_eval` output matches `conv -> bn` within `1e-5` (`f32`).
  - **Gradient checks**: verify `SwiGLUFFN`, `RMSNorm`, `HuberLoss`, and `CTCLoss` backward passes via `AutogradFunctional::vjp`.
  - **Benchmarks**: report TFLOP/s for `Linear`/`Conv2d`/`scaled_dot_product_attention` across `f32`, `bf16`, and `f16` on target CPU/GPU/MPU backends.
- **Cross-links**: [`std-dl-library.md`](std-dl-library.md), [`std-dl-optimizers-schedules-library.md`](std-dl-optimizers-schedules-library.md), [`std-dl-distributed-compiler-deploy-library.md`](std-dl-distributed-compiler-deploy-library.md).

