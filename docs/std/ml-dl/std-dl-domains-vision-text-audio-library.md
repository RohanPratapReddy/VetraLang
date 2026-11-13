# DL PACKAGE MEMBER: VISION / AUDIO / TEXT OPS, BACKBONES & HIGH-LEVEL TRAINER ($std::dl::vision, audio, text, trainer)

- **NOTE**: Member #6 of the **`std-dl`** Standard Library Package ([`std-dl-library.md`](std-dl-library.md), `$default` scope), providing complete **`torchvision`**, **`torchaudio`**, **`torchtext` / `keras.layers.TextVectorization`**, **`tf.keras.applications`**, and high-level **`DlTrainer`** orchestrating Vetra's 8 parametric containers (**`$param`, `$pbuf`, `$preg`, `$plist`, `$pdict`, `$pshard`, `$pslice`, `$parray`**).
- **NOTE**: Spectral/FFT/STFT/Wavelet audio math reuses [`$std::transforms`](../math/std-transforms-library.md) and [`$std::signals`](../math/std-signals-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax (`__xxx`) is strictly forbidden.

---

# 1. VISION OPS & TRANSFORMS (`torchvision.ops`, `transforms.v2`, `models` / `keras.applications`)

```vetra
$enum: BoxFormat { XYXY, XYWH, CXCYWH }

$cls: "VisionOps" { # torchvision.ops + KerasCV detection/segmentation primitives
    $mtd: "nms"(&TorchTensor[float32] boxes, &TorchTensor[float32] scores, float64 iou_threshold) -> TorchTensor[i64];
    $mtd: "batched_nms"(&TorchTensor[float32] boxes, &TorchTensor[float32] scores, &TorchTensor[i64] idxs, float64 iou_threshold) -> TorchTensor[i64];
    $mtd: "roi_align"(&$preg[float32] input, &TorchTensor[float32] boxes, (usize, usize) output_size, float64 spatial_scale <- 1.0, i32 sampling_ratio <- -1, bool aligned <- false) -> $preg[float32];
    $mtd: "roi_pool"(&$preg[float32] input, &TorchTensor[float32] boxes, (usize, usize) output_size, float64 spatial_scale <- 1.0) -> $preg[float32];
    $mtd: "ps_roi_align"(&$preg[float32] input, &TorchTensor[float32] boxes, (usize, usize) output_size, float64 spatial_scale <- 1.0) -> $preg[float32];
    $mtd: "deform_conv2d"(&$preg[float32] input, &$preg[float32] offset, &$param[float32] weight, Option[&$preg[float32]] mask <- None) -> $preg[float32];
    $mtd: "stochastic_depth"(&$preg[float32] input, float64 p, str mode <- "row", bool training <- true) -> $preg[float32];
    $mtd: "sigmoid_focal_loss"(&$preg[float32] inputs, &TorchTensor[float32] targets, float64 alpha <- 0.25, float64 gamma <- 2.0, str reduction <- "mean") -> $preg[float32];
    $mtd: "box_iou"(&TorchTensor[float32] boxes1, &TorchTensor[float32] boxes2) -> TorchTensor[float32];
    $mtd: "generalized_box_iou"(&TorchTensor[float32] boxes1, &TorchTensor[float32] boxes2) -> TorchTensor[float32];
    $mtd: "complete_box_iou"(&TorchTensor[float32] boxes1, &TorchTensor[float32] boxes2) -> TorchTensor[float32];
    $mtd: "box_convert"(&TorchTensor[float32] boxes, BoxFormat in_fmt, BoxFormat out_fmt) -> TorchTensor[float32];
}

$cls: "ImageTransformsV2" { # torchvision.transforms.v2 & Keras image preprocessing/augmentation
    $mtd: "compose"(&$arr[Module] transforms) -> Sequential;
    $mtd: "resize"((usize, usize) size, str interpolation <- "bilinear", bool antialias <- true) -> Module;
    $mtd: "random_resized_crop"((usize, usize) size, (float64, float64) scale <- (0.08, 1.0)) -> Module;
    $mtd: "random_horizontal_flip"(float64 p <- 0.5) -> Module;
    $mtd: "color_jitter"(float64 brightness <- 0.0, float64 contrast <- 0.0, float64 saturation <- 0.0, float64 hue <- 0.0) -> Module;
    $mtd: "normalize"(&$arr[float64] mean, &$arr[float64] std) -> Module;
    $mtd: "random_erasing"(float64 p <- 0.5) -> Module;
    $mtd: "mixup"(float64 alpha <- 1.0, usize num_classes <- 1000u) -> Module;
    $mtd: "cutmix"(float64 alpha <- 1.0, usize num_classes <- 1000u) -> Module;
    $mtd: "rand_augment"(u32 num_ops <- 2u, u32 magnitude <- 9u) -> Module;
    $mtd: "trivial_augment_wide"() -> Module;
}

$cls: "VisionBackbones" { # torchvision.models & tf.keras.applications factories
    $mtd: "resnet50"(Option[str] weights <- Some("IMAGENET1K_V2"), usize num_classes <- 1000u) -> Module;
    $mtd: "convnext_base"(Option[str] weights <- Some("DEFAULT"), usize num_classes <- 1000u) -> Module;
    $mtd: "efficientnet_b0"(Option[str] weights <- Some("DEFAULT"), usize num_classes <- 1000u) -> Module;
    $mtd: "mobilenet_v3_large"(Option[str] weights <- Some("DEFAULT"), usize num_classes <- 1000u) -> Module;
    $mtd: "vit_b_16"(Option[str] weights <- Some("DEFAULT"), usize num_classes <- 1000u) -> Module;
    $mtd: "swin_b"(Option[str] weights <- Some("DEFAULT"), usize num_classes <- 1000u) -> Module;
    $mtd: "fasterrcnn_resnet50_fpn_v2"(Option[str] weights <- Some("DEFAULT"), usize num_classes <- 91u) -> Module;
    $mtd: "maskrcnn_resnet50_fpn_v2"(Option[str] weights <- Some("DEFAULT"), usize num_classes <- 91u) -> Module;
    $mtd: "deeplabv3_resnet50"(Option[str] weights <- Some("DEFAULT"), usize num_classes <- 21u) -> Module;
}
```

---

# 2. AUDIO (`torchaudio`), TEXT (`torchtext` / `TextVectorization`) & `DlTrainer` ENGINE

```vetra
$cls: "AudioDlTransforms" { # torchaudio.transforms & functional backed by $std::transforms::STFT
    $mtd: "spectrogram"(usize n_fft <- 400u, Option[usize] hop_length <- None, float64 power <- 2.0) -> Module;
    $mtd: "mel_spectrogram"(u32 sample_rate <- 16000u, usize n_fft <- 400u, usize n_mels <- 128u) -> Module;
    $mtd: "mfcc"(u32 sample_rate <- 16000u, usize n_mfcc <- 40u) -> Module;
    $mtd: "inverse_mel_scale"(usize n_stft, usize n_mels <- 128u) -> Module;
    $mtd: "griffin_lim"(usize n_fft <- 400u, u32 n_iter <- 32u) -> Module;
    $mtd: "resample"(u32 orig_freq <- 16000u, u32 new_freq <- 16000u) -> Module;
    $mtd: "frequency_masking"(usize freq_mask_param) -> Module;
    $mtd: "time_masking"(usize time_mask_param) -> Module;
    $mtd: "time_stretch"(float64 fixed_rate <- 1.0) -> Module;
    $mtd: "rnnt_loss"(&$preg[float32] logits, &TorchTensor[i32] targets, &TorchTensor[i32] logit_lengths, &TorchTensor[i32] target_lengths, i32 blank <- 0) -> $preg[float32];
}

$cls: "Vocab"             { $mtd: "build_from_iterator"(&$arr[$arr[str]] tokens, u32 min_freq <- 1u, &$arr[str] specials <- ["<unk>", "<pad>"]) -> Vocab; $mtd: "lookup_indices"($self_ref, &$arr[str] tokens) -> $arr[i64]; }
$cls: "BytePairEncoder"   { $mtd: "from_vocab_merges"(str vocab_json, str merges_txt) -> BytePairEncoder; $mtd: "encode"($self_ref, str text) -> $arr[i64]; $mtd: "decode"($self_ref, &$arr[i64] ids) -> str; }
$cls: "WordPieceTokenizer"{ $mtd: "new"(str vocab_txt, bool do_lower_case <- true) -> WordPieceTokenizer; $mtd: "encode"($self_ref, str text) -> $arr[i64]; }
$cls: "TextVectorization" { $mtd: "new"(Option[usize] max_tokens <- None, str output_mode <- "int", Option[usize] output_sequence_length <- None) -> TextVectorization; $mtd: "adapt"($mut self, TfDataset[str] text_ds) -> void; $mtd: "call"($self_ref, &$arr[str] inputs) -> TorchTensor[Any]; }
$cls: "AlibiBias"         { $field: $pbuf[float32] slopes; $mtd: "new"(usize num_heads) -> AlibiBias; }

# Unified High-Level Deep Learning Trainer (PyTorch Lightning / Keras fit parity over $param/$pbuf/$preg/$pshard)
$struct: TrainerConfig {
    u32 max_epochs <- 10u;
    usize grad_accum_steps <- 1u;
    Option[float64] gradient_clip_val <- Some(1.0);
    bool amp_bf16 <- false;
    str strategy <- "auto"; # "ddp", "fsdp", "mirrored"
    Option[str] checkpoint_dir <- None;
    bool profile_flops <- false;
}

# Additional Explicit Vision Transforms & Detection/Segmentation/Optical-Flow Models
$cls: "RandomResizedCrop"     { $mtd: "new"(usize size_h, usize size_w, float64 scale_min <- 0.08, float64 scale_max <- 1.0) -> RandomResizedCrop; $mtd: "forward"($self_ref, TorchTensor[Any] img) -> TorchTensor[Any]; }
$cls: "RandomHorizontalFlip"  { $mtd: "new"(float64 p <- 0.5) -> RandomHorizontalFlip; $mtd: "forward"($self_ref, TorchTensor[Any] img) -> TorchTensor[Any]; }
$cls: "ColorJitter"           { $mtd: "new"(float64 brightness <- 0.0, float64 contrast <- 0.0, float64 saturation <- 0.0, float64 hue <- 0.0) -> ColorJitter; $mtd: "forward"($self_ref, TorchTensor[Any] img) -> TorchTensor[Any]; }
$cls: "RandomAffine"          { $mtd: "new"(float64 degrees, Option[$tuple[float64, float64]] translate <- None) -> RandomAffine; $mtd: "forward"($self_ref, TorchTensor[Any] img) -> TorchTensor[Any]; }
$cls: "RandomErasing"         { $mtd: "new"(float64 p <- 0.5, float64 scale_min <- 0.02, float64 scale_max <- 0.33) -> RandomErasing; $mtd: "forward"($self_ref, TorchTensor[Any] img) -> TorchTensor[Any]; }
$cls: "RandAugment"           { $mtd: "new"(usize num_ops <- 2u, usize magnitude <- 9u) -> RandAugment; $mtd: "forward"($self_ref, TorchTensor[Any] img) -> TorchTensor[Any]; }
$cls: "TrivialAugmentWide"    { $mtd: "new"(usize num_magnitude_bins <- 31u) -> TrivialAugmentWide; $mtd: "forward"($self_ref, TorchTensor[Any] img) -> TorchTensor[Any]; }
$cls: "MixUp"                 { $mtd: "new"(float64 alpha <- 1.0, usize num_classes <- 1000u) -> MixUp; $mtd: "forward"($self_ref, TorchTensor[float32] imgs, TorchTensor[i64] labels) -> $tuple[TorchTensor[float32], TorchTensor[float32]]; }
$cls: "CutMix"                { $mtd: "new"(float64 alpha <- 1.0, usize num_classes <- 1000u) -> CutMix; $mtd: "forward"($self_ref, TorchTensor[float32] imgs, TorchTensor[i64] labels) -> $tuple[TorchTensor[float32], TorchTensor[float32]]; }

# Explicit Vision Backbone, Detection, Segmentation & Optical-Flow Model Families
$cls: "ResNetModel"           { $mtd: "resnet18"(bool pretrained <- false) -> Module; $mtd: "resnet50"(bool pretrained <- false) -> Module; $mtd: "resnet101"(bool pretrained <- false) -> Module; $mtd: "resnet152"(bool pretrained <- false) -> Module; }
$cls: "VGGModel"              { $mtd: "vgg16"(bool pretrained <- false, bool batch_norm <- true) -> Module; $mtd: "vgg19"(bool pretrained <- false, bool batch_norm <- true) -> Module; }
$cls: "DenseNetModel"         { $mtd: "densenet121"(bool pretrained <- false) -> Module; $mtd: "densenet201"(bool pretrained <- false) -> Module; }
$cls: "InceptionV3Model"      { $mtd: "inception_v3"(bool pretrained <- false, bool aux_logits <- true) -> Module; }
$cls: "ConvNeXtModel"         { $mtd: "convnext_tiny"(bool pretrained <- false) -> Module; $mtd: "convnext_base"(bool pretrained <- false) -> Module; $mtd: "convnext_large"(bool pretrained <- false) -> Module; }
$cls: "EfficientNetModel"     { $mtd: "efficientnet_b0"(bool pretrained <- false) -> Module; $mtd: "efficientnet_b7"(bool pretrained <- false) -> Module; $mtd: "efficientnet_v2_s"(bool pretrained <- false) -> Module; }
$cls: "VisionTransformerModel" { $mtd: "vit_b_16"(bool pretrained <- false) -> Module; $mtd: "vit_l_16"(bool pretrained <- false) -> Module; $mtd: "vit_h_14"(bool pretrained <- false) -> Module; }
$cls: "SwinTransformerModel"  { $mtd: "swin_t"(bool pretrained <- false) -> Module; $mtd: "swin_s"(bool pretrained <- false) -> Module; $mtd: "swin_b"(bool pretrained <- false) -> Module; }
$cls: "DetectionModels"       { $mtd: "fasterrcnn_resnet50_fpn_v2"(bool pretrained <- false) -> Module; $mtd: "retinanet_resnet50_fpn_v2"(bool pretrained <- false) -> Module; $mtd: "fcos_resnet50_fpn"(bool pretrained <- false) -> Module; $mtd: "maskrcnn_resnet50_fpn_v2"(bool pretrained <- false) -> Module; $mtd: "keypointrcnn_resnet50_fpn"(bool pretrained <- false) -> Module; }
$cls: "SegmentationModels"    { $mtd: "deeplabv3_resnet101"(bool pretrained <- false) -> Module; $mtd: "lraspp_mobilenet_v3_large"(bool pretrained <- false) -> Module; $mtd: "fcn_resnet101"(bool pretrained <- false) -> Module; }
$cls: "OpticalFlowModels"     { $mtd: "raft_large"(bool pretrained <- false) -> Module; $mtd: "raft_small"(bool pretrained <- false) -> Module; }

# Explicit Audio Transforms (torchaudio.transforms parity)
$cls: "Spectrogram"           { $mtd: "new"(usize n_fft <- 400u, Option[usize] hop_length <- None, float64 power <- 2.0) -> Spectrogram; $mtd: "forward"($self_ref, TorchTensor[float32] waveform) -> TorchTensor[float32]; }
$cls: "InverseSpectrogram"    { $mtd: "new"(usize n_fft <- 400u, Option[usize] hop_length <- None) -> InverseSpectrogram; $mtd: "forward"($self_ref, TorchTensor[float32] complex_spec) -> TorchTensor[float32]; }
$cls: "MelScale"              { $mtd: "new"(usize n_mels <- 128u, usize sample_rate <- 16000u, usize n_stft <- 201u) -> MelScale; $mtd: "forward"($self_ref, TorchTensor[float32] specgram) -> TorchTensor[float32]; }
$cls: "MelSpectrogram"        { $mtd: "new"(usize sample_rate <- 16000u, usize n_fft <- 400u, usize n_mels <- 128u) -> MelSpectrogram; $mtd: "forward"($self_ref, TorchTensor[float32] waveform) -> TorchTensor[float32]; }
$cls: "MFCC"                  { $mtd: "new"(usize sample_rate <- 16000u, usize n_mfcc <- 40u, usize n_mels <- 128u) -> MFCC; $mtd: "forward"($self_ref, TorchTensor[float32] waveform) -> TorchTensor[float32]; }
$cls: "GriffinLim"            { $mtd: "new"(usize n_fft <- 400u, usize n_iter <- 32u) -> GriffinLim; $mtd: "forward"($self_ref, TorchTensor[float32] specgram) -> TorchTensor[float32]; }
$cls: "AmplitudeToDB"         { $mtd: "new"(str stype <- "power", Option[float64] top_db <- None) -> AmplitudeToDB; $mtd: "forward"($self_ref, TorchTensor[float32] x) -> TorchTensor[float32]; }
$cls: "TimeStretch"           { $mtd: "new"(Option[usize] hop_length <- None, usize n_freq <- 201u, float64 fixed_rate <- 1.0) -> TimeStretch; }
$cls: "FrequencyMasking"      { $mtd: "new"(usize freq_mask_param, bool iid_masks <- false) -> FrequencyMasking; }
$cls: "TimeMasking"           { $mtd: "new"(usize time_mask_param, bool iid_masks <- false) -> TimeMasking; }
$cls: "ResampleAudio"         { $mtd: "new"(usize orig_freq <- 16000u, usize new_freq <- 16000u) -> ResampleAudio; $mtd: "forward"($self_ref, TorchTensor[float32] waveform) -> TorchTensor[float32]; }
$cls: "ConformerBlock"        { $mtd: "new"(usize input_dim, usize num_heads, usize ffn_dim, usize depthwise_conv_kernel_size <- 31u) -> ConformerBlock; $mtd: "forward"($self_ref, $preg[float32] input, TorchTensor[i64] lengths) -> $preg[float32]; }
$cls: "RNNTLoss"              { $mtd: "new"(i64 blank <- -1, str reduction <- "mean") -> RNNTLoss; $mtd: "forward"($self_ref, $preg[float32] logits, TorchTensor[i32] targets, TorchTensor[i32] logit_lengths, TorchTensor[i32] target_lengths) -> $preg[float32]; }

# LLM Tokenizers & Foundation Model / Transformer / MoE $ppl Training & Decoding
$cls: "SentencePieceTokenizer" {
    $mtd: "load"(str model_path) -> SentencePieceTokenizer;
    $mtd: "encode"($self_ref, &$static str text, bool add_bos <- true, bool add_eos <- false) -> $static $arr[i64];
    $mtd: "decode"($self_ref, &$static $arr[i64] token_ids) -> $static str;
}
$cls: "TiktokenAdapter" {
    $mtd: "get_encoding"(str encoding_name <- "cl100k_base") -> TiktokenAdapter;
    $mtd: "encode"($self_ref, &$static str text) -> $static $arr[i64];
    $mtd: "decode"($self_ref, &$static $arr[i64] tokens) -> $static str;
}

$cls: "KVCacheManager" {
    $field: usize max_batch_size; $field: usize max_seq_len; $field: usize num_kv_heads; $field: usize head_dim;
    $mtd: "new"(usize max_batch_size, usize max_seq_len, usize num_kv_heads, usize head_dim) -> KVCacheManager;
    $mtd: "update"($mut self, usize layer_idx, TorchTensor[i64] cache_pos, &$preg[float16] k_val, &$preg[float16] v_val) -> $tuple[$preg[float16], $preg[float16]];
    $mtd: "reset"($mut self) -> void;
}

$cls: "TopPTopKSampler" {
    $mtd: "sample_logits"(TorchTensor[float32] logits, float64 temperature <- 0.8, usize top_k <- 50u, float64 top_p <- 0.95) -> TorchTensor[i64];
}

$cls: "DecoderOnlyLLM" {
    $field: $param[float16] tok_embeddings;
    $field: $param[float16] norm_weight;
    $field: $param[float16] lm_head;
    $mtd: "new"(&$static $dict cfg) -> DecoderOnlyLLM;
    $mtd: "forward_ppl"($self_ref, &$static TorchTensor[i64] input_ids, &$ppl[float16] pipeline_state) -> $preg[float16];
    $mtd: "generate"($self_ref, &$static TorchTensor[i64] prompt_ids, usize max_new_tokens, TopPTopKSampler sampler) -> $static $arr[i64];
}

$cls: "MoETransformerLM" {
    $field: $param[bfloat16] embed_tokens;
    $field: $ppl[bfloat16] decoder_pipeline; # Enforces $static coercion on routing metadata/configs so MoE gradients never sever
    $field: $param[bfloat16] output_proj;
    $mtd: "new"(usize vocab_size, usize hidden_dim, usize num_layers, usize num_experts, usize top_k <- 2u) -> MoETransformerLM;
    $mtd: "forward"($self_ref, &$static TorchTensor[i64] input_ids) -> $tuple[$preg[bfloat16], $preg[bfloat16]]; # (logits, router_aux_loss)
}

$cls: "HybridMoETransformerLM" {
    $field: $param[float32] embed_tokens;
    $field: $ppl[float32] hybrid_ppl_graph; # Strict disjoint lanes: ml::* (frozen $static ColumnTransformer + HistGBDT/PCA) | dl::* (GQA + SwiGLU) | bridge::* (STE/StopGrad)
    $field: $static Any ml_static_bundle;
    $mtd: "new"(usize vocab_size, usize d_model, &$static Any ml_static_bundle, usize num_ml_experts, usize num_dl_experts, usize top_k <- 2u) -> HybridMoETransformerLM;
    $mtd: "forward_hybrid"($self_ref, &$static TorchTensor[i64] input_ids, &$static Mat[float64] tabular_features) -> ($preg[float32] logits, $preg[float32] aux_loss);
}

$cls: "DlTrainer" {
    $field: TrainerConfig config;
    $field: $plist[Callback] callbacks;
    $mtd: "new"(TrainerConfig config) -> DlTrainer;
    $mtd: "fit"($mut self, Module model, Optimizer optimizer, Option[LRScheduler] scheduler, DataLoader[Any] train_loader, Option[DataLoader[Any]] val_loader <- None) -> History;
    $mtd: "fit_parampipeline"($mut self, &$ppl[Any] ppl_model, Optimizer optimizer, Option[LRScheduler] scheduler, DataLoader[Any] train_loader, usize microbatches <- 4u) -> History;
    $mtd: "test"($self_ref, Module model, DataLoader[Any] test_loader) -> $dict;
}

$export: {
    BoxFormat, VisionOps, ImageTransformsV2, VisionBackbones,
    RandomResizedCrop, RandomHorizontalFlip, ColorJitter, RandomAffine, RandomErasing,
    RandAugment, TrivialAugmentWide, MixUp, CutMix,
    ResNetModel, VGGModel, DenseNetModel, InceptionV3Model, ConvNeXtModel,
    EfficientNetModel, VisionTransformerModel, SwinTransformerModel,
    DetectionModels, SegmentationModels, OpticalFlowModels,
    AudioDlTransforms, Spectrogram, InverseSpectrogram, MelScale, MelSpectrogram, MFCC,
    GriffinLim, AmplitudeToDB, TimeStretch, FrequencyMasking, TimeMasking, ResampleAudio,
    ConformerBlock, RNNTLoss,
    Vocab, BytePairEncoder, WordPieceTokenizer, TextVectorization, AlibiBias,
    SentencePieceTokenizer, TiktokenAdapter, KVCacheManager, TopPTopKSampler,
    DecoderOnlyLLM, MoETransformerLM, HybridMoETransformerLM,
    TrainerConfig, DlTrainer
};
```

---

# 3. REFERENCE ADDENDUM: API CONTRACTS, PARITY MAP, EDGE CASES & TEST GUIDANCE

## 3.1 Cross-Language Parity Map

| Capability | C / C++ (LibTorch / OpenCV / Kaldi) | Python (torchvision / torchaudio / torchtext / Lightning) | Rust (`image` / `rustfft` / `tokenizers`) | Java (DJL / DeepLearning4J) | Vetra `$std::dl::vision` / `audio` / `text` / `trainer` |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Detection & RoI ops | `torchvision::ops::nms`, `roi_align` | `torchvision.ops.*`, `box_convert` | custom | `BoundingBox` utils | `VisionOps::nms`, `batched_nms`, `roi_align`, `generalized_box_iou`, `box_convert` |
| Image augmentation | OpenCV / DALI | `torchvision.transforms.v2`, `MixUp`, `CutMix` | `imageproc` | `ImageTransform` | `ImageTransformsV2`, `RandomResizedCrop`, `RandAugment`, `MixUp`, `CutMix` |
| Vision backbones | ONNX / TorchScript models | `torchvision.models.*`, `keras.applications.*` | `candle-transformers` | `ZooModel` | `VisionBackbones`, `ResNetModel`, `ConvNeXtModel`, `VisionTransformerModel`, `DetectionModels` |
| Audio DSP & ASR loss | Kaldi / torchaudio C++ | `torchaudio.transforms.*`, `rnnt_loss` | `rustfft` | custom | `Spectrogram`, `MelSpectrogram`, `MFCC`, `ResampleAudio`, `ConformerBlock`, `RNNTLoss` |
| Tokenizers & LLM decode | `sentencepiece`, `tiktoken` | `SentencePiece`, `tiktoken`, `TextVectorization` | `tokenizers`, `tiktoken-rs` | `HuggingFaceTokenizer` | `BytePairEncoder`, `WordPieceTokenizer`, `SentencePieceTokenizer`, `TiktokenAdapter`, `TopPTopKSampler` |
| High-level trainer | custom | PyTorch Lightning `Trainer`, `keras.Model.fit` | `burn::train::Learner` | `Trainer` (DJL) | `DlTrainer`, `TrainerConfig` |

## 3.2 Contract Matrix

| Component | Complexity | Memory Ownership (`$vmem`) | Thread-Safety | Primary Errors |
| :--- | :--- | :--- | :--- | :--- |
| `VisionOps::nms` / `batched_nms` | `O(N²)` worst-case (`N` boxes) | Returns new `TorchTensor[i64]` keep-indices | Pure; thread-safe | `ShapeMismatchForwardError` |
| `VisionOps::roi_align` | `O(R · C · H_out · W_out · S²)` | Returns `$preg[float32]` connected to input feature map | Pure; thread-safe | `ShapeMismatchForwardError` |
| `MelSpectrogram` / `MFCC` | `O(T · n_fft log n_fft)` | Caches Hann window & mel filterbank in `$pbuf` | Thread-safe in `eval()` | `ShapeMismatchForwardError` |
| `SentencePieceTokenizer` / `TiktokenAdapter` | `O(len(text))` | Returns `$static $arr[i64]` token IDs | Thread-safe read-only after load | `DlError` (invalid model path / UTF-8) |
| `KVCacheManager::update` | `O(B · H_kv · new_tok · D)` | Mutates layer `(k_cache, v_cache)` in `$pbuf`/`$vmem` | Exclusive `&mut self` per sequence batch | `ShapeMismatchForwardError` |
| `DlTrainer::fit` / `fit_parampipeline` | `O(epochs · steps)` | Orchestrates `$param`, `$preg`, `$pbuf`, `$ppl` | Single coordinator; multi-worker `DataLoader` + DDP/FSDP | `DlError`, `NonParametricContainerError` |

## 3.3 Edge Cases & Invariants

1. **`VisionOps::nms` empty boxes**: if `boxes` has shape `[0, 4]`, `nms` returns an empty `TorchTensor[i64]` of shape `[0]` without indexing faults; `boxes` must be in `XYXY` format (`x1 <= x2`, `y1 <= y2`)—convert first with `box_convert` if needed.
2. **`roi_align(aligned: true)`**: shifts sampling coordinates by `-0.5` pixel for sub-pixel alignment (Mask R-CNN / Detectron2 parity); mismatching `aligned` between training and inference degrades mAP.
3. **`MixUp` / `CutMix` label format**: outputs soft one-hot float targets `[B, num_classes]`; pair with soft-target `CrossEntropyLoss` rather than hard `i64` class indices.
4. **`RNNTLoss` blank index & lengths**: `logit_lengths` must match the time dimension of `logits`, and `targets` must be `1`-indexed or exclude `blank` (`0` or `-1` depending on convention); invalid lengths return `NaN` unless validated.
5. **`SentencePieceTokenizer` & `TiktokenAdapter` inside `$ppl`**: token IDs are returned as `$static $arr[i64]` because tokenization is discrete and non-differentiable, satisfying `$ppl` static-capture rules.

## 3.4 Worked Example — Vision Detection Ops + Audio Mel Feature + `DlTrainer`

```vetra
$import: { $std::dl; }

$fn: run_domain_pipeline(
    &TorchTensor[float32] raw_boxes_xywh,
    &TorchTensor[float32] scores,
    &TorchTensor[float32] waveform
) -> Result[TorchTensor[i64], DlError] {
    # 1. Convert boxes XYWH -> XYXY and run NMS
    $var: TorchTensor[float32] boxes_xyxy <- VisionOps::box_convert(raw_boxes_xywh, BoxFormat::XYWH, BoxFormat::XYXY);
    $var: TorchTensor[i64] keep_idx <- VisionOps::nms(&boxes_xyxy, scores, 0.5);

    # 2. Extract 128-bin MelSpectrogram features (16 kHz)
    $var: MelSpectrogram mel <- MelSpectrogram::new(16000u, 400u, 128u);
    $var: TorchTensor[float32] spec <- mel.forward(waveform);
    assert_true(spec.ndim() >= 2);
    $ret Ok(keep_idx);
}
```

## 3.5 Performance, Platform & Test Guidance

- **Fused Vision & Audio Kernels**: `ImageTransformsV2` runs batched GPU tensor augmentations when inputs reside in `$tier1_vram`; `MelSpectrogram` and `MFCC` reuse `$std::transforms::STFT` batched FFT plans.
- **Testing & Benchmarks**:
  - **Box & NMS tests**: verify `box_convert` round-trips (`XYXY -> CXCYWH -> XYXY`) and `nms` suppression on overlapping vs disjoint boxes.
  - **Audio parity**: compare `MelSpectrogram` and `MFCC` against reference `librosa`/`torchaudio` outputs within `1e-4` (`f32`).
  - **Tokenizer round-trip**: verify `decode(encode(text)) == text` on ASCII, Unicode, and edge whitespace inputs.
- **Cross-links**: [`std-dl-library.md`](std-dl-library.md), [`std-dl-layers-functional-library.md`](std-dl-layers-functional-library.md), [`std-dl-distributed-compiler-deploy-library.md`](std-dl-distributed-compiler-deploy-library.md).

