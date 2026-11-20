# DL PACKAGE MEMBER: VISION / AUDIO / TEXT OPS, BACKBONES & HIGH-LEVEL TRAINER ($std::dl::vision, audio, text, trainer)

- **NOTE (forward pass and eval mode, R3)**: the forward pass of every model class, layer, transform and `$pl`/`$ppl` stage in this document is the `$fw` special method, invoked as the direct object call `obj(x)` (never `obj.forward(x)`); the evaluation mode switch is `$eval` / `.eval()` (counterpart `train()`). Normative definition: [`std-dl-library.md` Sections 3.2 and 3.3](std-dl-library.md).
- **NOTE**: Member #6 of the **`std-dl`** Standard Library Package ([`std-dl-library.md`](std-dl-library.md), `$default` scope), providing complete **`torchvision`**, **`torchaudio`**, **`torchtext` / `keras.layers.TextVectorization`**, **`tf.keras.applications`**, and high-level **`DlTrainer`** orchestrating Vetra's 8 parametric containers (**`$param`, `$pbuf`, `$preg`, `$plist`, `$pdict`, `$pshard`, `$pslice`, `$parray`**).
- **NOTE**: Spectral/FFT/STFT/Wavelet audio math reuses [`$std::transforms`](../math/std-transforms-library.md) and [`$std::signals`](../math/std-signals-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax (`__xxx`) is strictly forbidden.

- **NOTE (round 2)**: printed `-> R` signatures are shorthand: the effective type is `Result[R, DlDomainError]` for COMPUTE calls and `$handle[Result[R, DlDomainError]]` for ASYNC calls (execution classes in Section 0.1; implicit lifting is `PENDING CONVENTION R2-E2-01`, see [`std-dl-distributed-compiler-deploy-library.md`](std-dl-distributed-compiler-deploy-library.md)). Receiver notation follows the dominant form of this file (`R2-A5-02`).

## Table of contents

0. Execution classes and errors (`DlDomainError`)
1. Vision: boxes & geometry, detection/RoI ops, transforms v2, backbones and weights
2. Audio, text/tokenizers, LLM decoding (sampling, KV cache, speculative), MoE, `DlTrainer`
3. Reference: parity map, contract matrix, edge cases, examples, tests, migration

---

# 0. EXECUTION CLASSES AND ERRORS

## 0.1 Execution classes

| Class | APIs | Rule |
| :-: | :--- | :--- |
| **COMPUTE** | every transform `$fw`, `VisionOps::*`, audio transforms/functionals, tokenizer `encode`/`decode`, `Vocab` lookups, `TopPTopKSampler::sample_logits`, `KVCacheManager::update/reset`, model `$fw` | runs on the calling `$routine`; batched tensor work is dispatched to the device stream by the tensor engine and the call returns when the *host-side enqueue* is done (device completion is observed through the output tensor's `$handle`-backed readiness, never by blocking an OS thread). |
| **ASYNC** | `DlTrainer::fit/fit_parampipeline/test`, `DecoderOnlyLLM::generate`, pretrained-weight resolution (`weights <- Some(..)`), `TextVectorization::adapt`, `Vocab::build_from_iterator` over a stream, tokenizer/model file loading | return `$handle[T]`; completion through `$intr_cycle`; `$await` parks only the awaiting routine. Streaming decode is a generator `generate_stream` returning `$iter[i64]` (`$yld` per token). |
| **SYNC-GATE** | none | the only gates touched are engine-owned (TLB commit when a KV pool is mapped, strict durability fence for `checkpoint_dir` when `durable_checkpoints` is set). |

## 0.2 Errors (`DlDomainError`, band `E6240..E6269`)

```vetra
@error_band("E6240..E6269")
$enum: DlDomainError {
    ERR_DLDOM_BOX_INVALID,            # box with x2 < x1 or y2 < y1 (XYXY), negative w/h (XYWH/CXCYWH), or NaN coordinate
    ERR_DLDOM_EMPTY_INPUT,            # zero-length batch/waveform/text where one element is required
    ERR_DLDOM_IMAGE_LAYOUT,           # wrong rank / channel count / dtype for the transform (expects [C,H,W] or [B,C,H,W])
    ERR_DLDOM_TRANSFORM_PARAM,        # parameter outside range (p not in [0,1], scale_min > scale_max, size == 0)
    ERR_DLDOM_WEIGHTS_NOT_FOUND,      # named pretrained weights unknown or not retrievable
    ERR_DLDOM_WEIGHTS_MISMATCH,       # state-dict keys/shapes incompatible with the architecture (num_classes override without head reset)
    ERR_DLDOM_AUDIO_RATE,             # sample rate <= 0 or not an integer multiple/ratio resample can realise
    ERR_DLDOM_AUDIO_LENGTH,           # waveform shorter than n_fft (center=false) or win_length > n_fft
    ERR_DLDOM_RNNT_LENGTHS,           # logit/target lengths inconsistent with tensor shapes or blank index out of range
    ERR_DLDOM_TOKENIZER_MODEL,        # model/vocab/merges file malformed or version unsupported
    ERR_DLDOM_TOKENIZER_UTF8,         # invalid UTF-8 input in strict mode
    ERR_DLDOM_VOCAB_OOV,              # token not in vocabulary and no unknown index set
    ERR_DLDOM_SEQUENCE_TOO_LONG,      # sequence exceeds max_seq_len of the cache/model
    ERR_DLDOM_KV_SHAPE,               # cache_pos / k_val / v_val shapes inconsistent with the cache geometry
    ERR_DLDOM_SAMPLER_PARAM,          # temperature <= 0, top_p not in (0,1], top_k == 0 with no top_p, min_p not in [0,1)
    ERR_DLDOM_MOE_ROUTING,            # top_k > num_experts, or capacity overflow with drop policy "error"
    ERR_DLDOM_TRAINER_CONFIG,         # inconsistent TrainerConfig (accumulation 0, strategy/precision unsupported)
    ERR_DLDOM_TRAINER_DIVERGED        # loss non-finite for more than max_nonfinite_steps consecutive steps
}
```

Numbered `E6240`..`E6257` in declaration order. Container/gradient-path violations stay in [`DlError`](std-dl-library.md) (`ShapeMismatchForwardError`, `ERR_PPL_*`); non-finite gradients detected by the engine remain `ERR_GRAD_OVERFLOW_NAN` (`E6006`).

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


## 1.1 Boxes, IoU family and detection ops: semantics

```vetra
$cls: "BoxOps" {
    $mtd: "box_area"(&TorchTensor[float32] boxes) -> TorchTensor[float32];
    $mtd: "distance_box_iou"(&TorchTensor[float32] boxes1, &TorchTensor[float32] boxes2, float64 eps <- 1e-7) -> TorchTensor[float32];
    $mtd: "clip_boxes_to_image"(&TorchTensor[float32] boxes, (usize, usize) size_hw) -> TorchTensor[float32];
    $mtd: "remove_small_boxes"(&TorchTensor[float32] boxes, float64 min_size) -> TorchTensor[i64];
    $mtd: "masks_to_boxes"(&TorchTensor[bool] masks) -> TorchTensor[float32];           # [N,H,W] -> [N,4] XYXY, empty mask -> zeros
    $mtd: "soft_nms"(&TorchTensor[float32] boxes, &TorchTensor[float32] scores, float64 sigma <- 0.5, float64 score_threshold <- 0.001) -> ($arr[i64] keep, TorchTensor[float32] new_scores);
}

$cls: "VisionBlocks" {   # torchvision.ops building blocks
    $mtd: "conv2d_norm_activation"(usize in_c, usize out_c, usize kernel <- 3usize, usize stride <- 1usize, usize groups <- 1usize, str norm <- "batch", str act <- "relu") -> Module;
    $mtd: "squeeze_excitation"(usize in_c, usize squeeze_c) -> Module;
    $mtd: "feature_pyramid_network"(&$arr[usize] in_channels, usize out_channels) -> Module;
    $mtd: "multi_scale_roi_align"(&$arr[str] featmap_names, (usize, usize) output_size, i32 sampling_ratio) -> Module;
    $mtd: "drop_block2d"(&$preg[float32] input, float64 p, usize block_size, bool training <- true) -> $preg[float32];
}
```

- **Formats**: `XYXY = (x1, y1, x2, y2)` (canonical), `XYWH = (x1, y1, w, h)`, `CXCYWH = (cx, cy, w, h)`. `box_convert` is exact in `float32` up to one rounding per coordinate. A box with `x2 < x1`/`y2 < y1` or NaN is `ERR_DLDOM_BOX_INVALID` in checked mode; degenerate boxes (`w == 0`) are legal and have area `0`.
- **IoU family** for boxes `A`, `B` with intersection `I`, union `U`, smallest enclosing box `C`, centre distance `ρ` and enclosing diagonal `c`: `IoU = I/U`; `GIoU = IoU - (|C| - U)/|C|`; `DIoU = IoU - ρ²/c²`; `CIoU = DIoU - α v`, `v = (4/π²)(atan(w_B/h_B) - atan(w_A/h_A))²`, `α = v/((1-IoU)+v)`. Ranges: IoU `[0,1]`, GIoU/DIoU/CIoU `(-1,1]`. All are pairwise `[N,M]` and `O(N M)`.
- **`nms`**: sort by score descending (stable; ties broken by lower index), keep the best box, drop boxes with `IoU > iou_threshold` (strict), repeat: `O(N²)` worst case, `O(N log N + N·K)` typical (`K` kept). `batched_nms` offsets each box by `class_id · (max_coord + 1)` so classes never overlap, then runs one NMS (identical result to per-class NMS). Output is sorted by decreasing score. `soft_nms` Gaussian-decays scores `s_i <- s_i exp(-IoU²/σ)` instead of dropping.
- **`roi_align`**: each output bin `(ph, pw)` averages `sampling_ratio²` bilinearly interpolated samples (`sampling_ratio <- -1` = `ceil(roi_size/output_size)` per axis); `aligned <- true` shifts the box by `-0.5` pixel. `roi_pool` max-pools over quantised (rounded) bins. `ps_roi_align` uses position-sensitive channel groups (`C = output_h · output_w · C_out`). Gradients flow to the feature map only (boxes are non-differentiable `TorchTensor`). Box tensor shape `[K, 5]` (`batch_idx, x1, y1, x2, y2`) or a list per image.
- **`deform_conv2d`**: sampling positions `p_0 + p_n + Δp_n` read from `offset` (`2·kh·kw·offset_groups` channels); optional modulation `mask` (DCNv2, sigmoid-activated by the caller); bilinear sampling, `O(B · C_out · C_in · kh · kw · H · W)`.
- **`sigmoid_focal_loss`**: `FL = -α_t (1 - p_t)^γ log(p_t)` with `p_t = p y + (1-p)(1-y)`; computed from logits with a numerically stable `log1p`/`softplus` form (no `sigmoid` then `log`).
- **`stochastic_depth`**: `mode <- "row"` drops whole samples with probability `p`, rescaling survivors by `1/(1-p)`; `"batch"` drops the whole residual branch; identity when `training <- false`.

## 1.2 Transforms v2: joint image / box / mask semantics

```vetra
$enum: TvKind { Image, Video, BoundingBoxes, Mask, Plain }

$struct: BoundingBoxes { TorchTensor[float32] data; BoxFormat format; (usize, usize) canvas_size_hw; }

$cls: "ImageTransformsV2Extra" {
    $mtd: "center_crop"((usize, usize) size) -> Module;
    $mtd: "pad"(&$arr[usize] padding, float64 fill <- 0.0, str padding_mode <- "constant") -> Module;
    $mtd: "random_crop"((usize, usize) size, Option[&$arr[usize]] padding <- None, bool pad_if_needed <- false) -> Module;
    $mtd: "random_vertical_flip"(float64 p <- 0.5) -> Module;
    $mtd: "random_rotation"(float64 degrees, str interpolation <- "nearest", bool expand <- false) -> Module;
    $mtd: "random_perspective"(float64 distortion_scale <- 0.5, float64 p <- 0.5) -> Module;
    $mtd: "elastic_transform"(float64 alpha <- 50.0, float64 sigma <- 5.0) -> Module;
    $mtd: "gaussian_blur"((usize, usize) kernel_size, (float64, float64) sigma <- (0.1, 2.0)) -> Module;
    $mtd: "random_grayscale"(float64 p <- 0.1) -> Module;
    $mtd: "random_invert"(float64 p <- 0.5) -> Module;
    $mtd: "random_posterize"(u32 bits, float64 p <- 0.5) -> Module;
    $mtd: "random_solarize"(float64 threshold, float64 p <- 0.5) -> Module;
    $mtd: "random_adjust_sharpness"(float64 sharpness_factor, float64 p <- 0.5) -> Module;
    $mtd: "random_autocontrast"(float64 p <- 0.5) -> Module;
    $mtd: "random_equalize"(float64 p <- 0.5) -> Module;
    $mtd: "augmix"(u32 severity <- 3u, u32 mixture_width <- 3u, i32 chain_depth <- -1, float64 alpha <- 1.0) -> Module;
    $mtd: "to_dtype"(TensorDType dtype, bool scale <- false) -> Module;                 # scale: uint8 [0,255] <-> float [0,1]
    $mtd: "sanitize_bounding_boxes"(float64 min_size <- 1.0) -> Module;
}
```

- Inputs are **tagged** (`TvKind`): geometric transforms (`resize`, crops, flips, affine, rotation, perspective, elastic, pad) apply the *same* sampled parameters to the image, `BoundingBoxes` (coordinates transformed, clipped to `canvas_size_hw`) and `Mask` (nearest interpolation always); photometric transforms (`color_jitter`, blur, solarize, ...) touch only `Image`/`Video`; `Plain` tensors pass through. `sanitize_bounding_boxes` drops boxes with `w` or `h < min_size` and their labels after geometric transforms.
- **Randomness**: each stochastic transform draws from the per-worker generator seeded `splitmix64(base_seed + worker_id + epoch)`, so a fixed `base_seed` reproduces the same augmentation stream regardless of worker count scheduling.
- **Resize**: `interpolation` in `nearest`, `nearest_exact`, `bilinear`, `bicubic`, `box`, `hamming`, `lanczos`; `antialias <- true` applies a pre-filter whose support scales with the shrink factor (required for down-scaling by more than 2x to avoid aliasing; ignored for `nearest`).
- **Normalisation**: `normalize(mean, std)` computes `(x - mean_c)/std_c` per channel and requires `float` input (`ERR_DLDOM_IMAGE_LAYOUT` on `u8`); ImageNet constants `mean = [0.485, 0.456, 0.406]`, `std = [0.229, 0.224, 0.225]`.
- **`mixup`/`cutmix`**: `λ ~ Beta(α, α)`; mixup `x = λ x_a + (1-λ) x_b`; cutmix pastes a box of area fraction `1-λ` and recomputes `λ` from the actual pasted area after clipping. Both permute the batch (`torch.roll`-style by one) and return soft targets `[B, num_classes]`; `labels` must be `i64` in `[0, num_classes)`.
- **Execution**: all transforms are COMPUTE; when the input is in `$tier1_vram` the whole chain runs as fused device kernels (one launch per fusable run), otherwise as vectorised host loops (`AVX2/AVX-512/NEON`).

## 1.3 Backbones, pretrained weights and feature extraction

| Model (Vetra factory) | Params | GFLOPs @224 | ImageNet top-1 (reference weights) |
| :--- | :-: | :-: | :-: |
| `resnet50` (`IMAGENET1K_V2`) | 25.6 M | 4.09 | 80.9 % |
| `convnext_base` | 88.6 M | 15.4 | 84.1 % |
| `efficientnet_b0` | 5.3 M | 0.39 | 77.7 % |
| `mobilenet_v3_large` | 5.5 M | 0.22 | 75.3 % |
| `vit_b_16` | 86.6 M | 17.6 | 81.1 % |
| `swin_b` | 87.8 M | 15.4 | 83.6 % |

(Figures are the upstream model-card values, approximate; they are reference points for parity tests, not guarantees of this library.)

- `weights <- Some(name)` resolves ASYNC through the model registry to a `.vts` file (SHA-256 verified; see [`std-model-format-and-serialization-library.md`](std-model-format-and-serialization-library.md)); an unknown name is `ERR_DLDOM_WEIGHTS_NOT_FOUND`. `weights <- None` gives random initialisation (Kaiming normal for conv, `trunc_normal(0.02)` for ViT/Swin linear layers, zero-init last BN gamma in residual blocks when `zero_init_residual`). The family classes (`ResNetModel`, `VGGModel`, ...) take `bool pretrained`: `pretrained <- true` is exactly `weights <- Some("DEFAULT")` of the matching `VisionBackbones` factory.
- `num_classes` different from the weights' head size: the backbone loads, the classifier head is re-initialised (never partially loaded); loading a full state dict with a mismatched head is `ERR_DLDOM_WEIGHTS_MISMATCH`.
- `create_feature_extractor(model, return_nodes)` (via FX) returns a module whose `$fw` yields a `$dict[str, $preg[float32]]` of intermediate activations by node name; used by FPN detection heads.
- Detection heads: Faster R-CNN (RPN + RoIAlign + box head), RetinaNet (focal loss, anchors), FCOS (anchor-free, centre-ness), Mask R-CNN (+ mask head), Keypoint R-CNN. Detection models take a list of images and return per-image `{boxes (XYXY), labels, scores}`, with `box_score_thresh <- 0.05`, `box_nms_thresh <- 0.5`, `detections_per_img <- 100`. Segmentation (`deeplabv3`, `fcn`, `lraspp`) returns `{"out": [B, C, H, W]}` logits at input resolution. Optical flow `raft_*` returns a list of `iters` refinement flows `[B, 2, H, W]`; `H`, `W` must be divisible by 8.
- Input contract: images are `float32` `[B, 3, H, W]` in `[0, 1]` (then normalised) unless the weights' transform says otherwise; each weights entry carries its own preprocessing (`resize`, `crop`, `mean`, `std`, `interpolation`) retrievable via `weights.transforms()`.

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

$cls: "Vocab"             { $mtd: "build_from_iterator"(&$arr[$arr[str]] tokens, u32 min_freq <- 1u, &$arr[str] specials <- ["<unk>", "<pad>"]) -> Vocab; $mtd: "lookup_indices"(&$arr[str] tokens) -> $arr[i64]; }
$cls: "BytePairEncoder"   { $mtd: "from_vocab_merges"(str vocab_json, str merges_txt) -> BytePairEncoder; $mtd: "encode"(str text) -> $arr[i64]; $mtd: "decode"(&$arr[i64] ids) -> str; }
$cls: "WordPieceTokenizer"{ $mtd: "new"(str vocab_txt, bool do_lower_case <- true) -> WordPieceTokenizer; $mtd: "encode"(str text) -> $arr[i64]; }
$cls: "TextVectorization" { $mtd: "new"(Option[usize] max_tokens <- None, str output_mode <- "int", Option[usize] output_sequence_length <- None) -> TextVectorization; $mtd: "adapt"(TfDataset[str] text_ds) -> void; $mtd: "call"(&$arr[str] inputs) -> TorchTensor[Any]; }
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
$cls: "RandomResizedCrop"     { $mtd: "new"(usize size_h, usize size_w, float64 scale_min <- 0.08, float64 scale_max <- 1.0) -> RandomResizedCrop; $mtd: $fw(TorchTensor[Any] img) -> TorchTensor[Any]; }
$cls: "RandomHorizontalFlip"  { $mtd: "new"(float64 p <- 0.5) -> RandomHorizontalFlip; $mtd: $fw(TorchTensor[Any] img) -> TorchTensor[Any]; }
$cls: "ColorJitter"           { $mtd: "new"(float64 brightness <- 0.0, float64 contrast <- 0.0, float64 saturation <- 0.0, float64 hue <- 0.0) -> ColorJitter; $mtd: $fw(TorchTensor[Any] img) -> TorchTensor[Any]; }
$cls: "RandomAffine"          { $mtd: "new"(float64 degrees, Option[$tuple[float64, float64]] translate <- None) -> RandomAffine; $mtd: $fw(TorchTensor[Any] img) -> TorchTensor[Any]; }
$cls: "RandomErasing"         { $mtd: "new"(float64 p <- 0.5, float64 scale_min <- 0.02, float64 scale_max <- 0.33) -> RandomErasing; $mtd: $fw(TorchTensor[Any] img) -> TorchTensor[Any]; }
$cls: "RandAugment"           { $mtd: "new"(usize num_ops <- 2u, usize magnitude <- 9u) -> RandAugment; $mtd: $fw(TorchTensor[Any] img) -> TorchTensor[Any]; }
$cls: "TrivialAugmentWide"    { $mtd: "new"(usize num_magnitude_bins <- 31u) -> TrivialAugmentWide; $mtd: $fw(TorchTensor[Any] img) -> TorchTensor[Any]; }
$cls: "MixUp"                 { $mtd: "new"(float64 alpha <- 1.0, usize num_classes <- 1000u) -> MixUp; $mtd: $fw(TorchTensor[float32] imgs, TorchTensor[i64] labels) -> $tuple[TorchTensor[float32], TorchTensor[float32]]; }
$cls: "CutMix"                { $mtd: "new"(float64 alpha <- 1.0, usize num_classes <- 1000u) -> CutMix; $mtd: $fw(TorchTensor[float32] imgs, TorchTensor[i64] labels) -> $tuple[TorchTensor[float32], TorchTensor[float32]]; }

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
$cls: "Spectrogram"           { $mtd: "new"(usize n_fft <- 400u, Option[usize] hop_length <- None, float64 power <- 2.0) -> Spectrogram; $mtd: $fw(TorchTensor[float32] waveform) -> TorchTensor[float32]; }
$cls: "InverseSpectrogram"    { $mtd: "new"(usize n_fft <- 400u, Option[usize] hop_length <- None) -> InverseSpectrogram; $mtd: $fw(TorchTensor[float32] complex_spec) -> TorchTensor[float32]; }
$cls: "MelScale"              { $mtd: "new"(usize n_mels <- 128u, usize sample_rate <- 16000u, usize n_stft <- 201u) -> MelScale; $mtd: $fw(TorchTensor[float32] specgram) -> TorchTensor[float32]; }
$cls: "MelSpectrogram"        { $mtd: "new"(usize sample_rate <- 16000u, usize n_fft <- 400u, usize n_mels <- 128u) -> MelSpectrogram; $mtd: $fw(TorchTensor[float32] waveform) -> TorchTensor[float32]; }
$cls: "MFCC"                  { $mtd: "new"(usize sample_rate <- 16000u, usize n_mfcc <- 40u, usize n_mels <- 128u) -> MFCC; $mtd: $fw(TorchTensor[float32] waveform) -> TorchTensor[float32]; }
$cls: "GriffinLim"            { $mtd: "new"(usize n_fft <- 400u, usize n_iter <- 32u) -> GriffinLim; $mtd: $fw(TorchTensor[float32] specgram) -> TorchTensor[float32]; }
$cls: "AmplitudeToDB"         { $mtd: "new"(str stype <- "power", Option[float64] top_db <- None) -> AmplitudeToDB; $mtd: $fw(TorchTensor[float32] x) -> TorchTensor[float32]; }
$cls: "TimeStretch"           { $mtd: "new"(Option[usize] hop_length <- None, usize n_freq <- 201u, float64 fixed_rate <- 1.0) -> TimeStretch; }
$cls: "FrequencyMasking"      { $mtd: "new"(usize freq_mask_param, bool iid_masks <- false) -> FrequencyMasking; }
$cls: "TimeMasking"           { $mtd: "new"(usize time_mask_param, bool iid_masks <- false) -> TimeMasking; }
$cls: "ResampleAudio"         { $mtd: "new"(usize orig_freq <- 16000u, usize new_freq <- 16000u) -> ResampleAudio; $mtd: $fw(TorchTensor[float32] waveform) -> TorchTensor[float32]; }
$cls: "ConformerBlock"        { $mtd: "new"(usize input_dim, usize num_heads, usize ffn_dim, usize depthwise_conv_kernel_size <- 31u) -> ConformerBlock; $mtd: $fw($preg[float32] input, TorchTensor[i64] lengths) -> $preg[float32]; }
$cls: "RNNTLoss"              { $mtd: "new"(i64 blank <- -1, str reduction <- "mean") -> RNNTLoss; $mtd: $fw($preg[float32] logits, TorchTensor[i32] targets, TorchTensor[i32] logit_lengths, TorchTensor[i32] target_lengths) -> $preg[float32]; }

# LLM Tokenizers & Foundation Model / Transformer / MoE $ppl Training & Decoding
$cls: "SentencePieceTokenizer" {
    $mtd: "load"(str model_path) -> SentencePieceTokenizer;
    $mtd: "encode"(&$static str text, bool add_bos <- true, bool add_eos <- false) -> $static $arr[i64];
    $mtd: "decode"(&$static $arr[i64] token_ids) -> $static str;
}
$cls: "TiktokenAdapter" {
    $mtd: "get_encoding"(str encoding_name <- "cl100k_base") -> TiktokenAdapter;
    $mtd: "encode"(&$static str text) -> $static $arr[i64];
    $mtd: "decode"(&$static $arr[i64] tokens) -> $static str;
}

$cls: "KVCacheManager" {
    $field: usize max_batch_size; $field: usize max_seq_len; $field: usize num_kv_heads; $field: usize head_dim;
    $mtd: "new"(usize max_batch_size, usize max_seq_len, usize num_kv_heads, usize head_dim) -> KVCacheManager;
    $mtd: "update"(usize layer_idx, TorchTensor[i64] cache_pos, &$preg[float16] k_val, &$preg[float16] v_val) -> $tuple[$preg[float16], $preg[float16]];
    $mtd: "reset"() -> void;
}

$cls: "TopPTopKSampler" {
    $mtd: "sample_logits"(TorchTensor[float32] logits, float64 temperature <- 0.8, usize top_k <- 50u, float64 top_p <- 0.95) -> TorchTensor[i64];
}

$cls: "DecoderOnlyLLM" {
    $field: $param[float16] tok_embeddings;
    $field: $param[float16] norm_weight;
    $field: $param[float16] lm_head;
    $mtd: "new"(&$static $dict cfg) -> DecoderOnlyLLM;
    $mtd: "forward_ppl"(&$static TorchTensor[i64] input_ids, &$ppl[float16] pipeline_state) -> $preg[float16];
    $mtd: "generate"(&$static TorchTensor[i64] prompt_ids, usize max_new_tokens, TopPTopKSampler sampler) -> $static $arr[i64];
}

$cls: "MoETransformerLM" {
    $field: $param[bfloat16] embed_tokens;
    $field: $ppl[bfloat16] decoder_pipeline; # Enforces $static coercion on routing metadata/configs so MoE gradients never sever
    $field: $param[bfloat16] output_proj;
    $mtd: "new"(usize vocab_size, usize hidden_dim, usize num_layers, usize num_experts, usize top_k <- 2u) -> MoETransformerLM;
    $mtd: $fw(&$static TorchTensor[i64] input_ids) -> $tuple[$preg[bfloat16], $preg[bfloat16]]; # (logits, router_aux_loss)
}

$cls: "HybridMoETransformerLM" {
    $field: $param[float32] embed_tokens;
    $field: $ppl[float32] hybrid_ppl_graph; # Strict disjoint lanes: ml::* (frozen $static ColumnTransformer + HistGBDT/PCA) | dl::* (GQA + SwiGLU) | bridge::* (STE/StopGrad)
    $field: $static Any ml_static_bundle;
    $mtd: "new"(usize vocab_size, usize d_model, &$static Any ml_static_bundle, usize num_ml_experts, usize num_dl_experts, usize top_k <- 2u) -> HybridMoETransformerLM;
    $mtd: "forward_hybrid"(&$static TorchTensor[i64] input_ids, &$static Mat[float64] tabular_features) -> ($preg[float32] logits, $preg[float32] aux_loss);
}

$cls: "DlTrainer" {
    $field: TrainerConfig config;
    $field: $plist[Callback] callbacks;
    $mtd: "new"(TrainerConfig config) -> DlTrainer;
    $mtd: "fit"(Module model, Optimizer optimizer, Option[LRScheduler] scheduler, DataLoader[Any] train_loader, Option[DataLoader[Any]] val_loader <- None) -> History;
    $mtd: "fit_parampipeline"(&$ppl[Any] ppl_model, Optimizer optimizer, Option[LRScheduler] scheduler, DataLoader[Any] train_loader, usize microbatches <- 4u) -> History;
    $mtd: "test"(Module model, DataLoader[Any] test_loader) -> $dict;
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
    TrainerConfig, DlTrainer,
    DlDomainError, BoxOps, VisionBlocks, TvKind, BoundingBoxes, ImageTransformsV2Extra,
    AudioFunctional, CTCBeamDecoder, GenerationConfig, SpeculativeDecoder, TrainerConfigExtra
};
```


## 2.1 Audio: spectral math, filters and ASR pieces

```vetra
$cls: "AudioFunctional" {   # torchaudio.functional
    $mtd: "lfilter"(&TorchTensor[float32] waveform, &TorchTensor[float32] a_coeffs, &TorchTensor[float32] b_coeffs, bool clamp <- true) -> TorchTensor[float32];
    $mtd: "biquad"(&TorchTensor[float32] waveform, float64 b0, float64 b1, float64 b2, float64 a0, float64 a1, float64 a2) -> TorchTensor[float32];
    $mtd: "lowpass_biquad"(&TorchTensor[float32] waveform, u32 sample_rate, float64 cutoff_freq, float64 q <- 0.707) -> TorchTensor[float32];
    $mtd: "highpass_biquad"(&TorchTensor[float32] waveform, u32 sample_rate, float64 cutoff_freq, float64 q <- 0.707) -> TorchTensor[float32];
    $mtd: "bandpass_biquad"(&TorchTensor[float32] waveform, u32 sample_rate, float64 central_freq, float64 q <- 0.707) -> TorchTensor[float32];
    $mtd: "equalizer_biquad"(&TorchTensor[float32] waveform, u32 sample_rate, float64 center_freq, float64 gain_db, float64 q <- 0.707) -> TorchTensor[float32];
    $mtd: "phase_vocoder"(&TorchTensor[float32] complex_specgrams, float64 rate, &TorchTensor[float32] phase_advance) -> TorchTensor[float32];
    $mtd: "compute_deltas"(&TorchTensor[float32] specgram, u32 win_length <- 5u, str mode <- "replicate") -> TorchTensor[float32];
    $mtd: "detect_pitch_frequency"(&TorchTensor[float32] waveform, u32 sample_rate, float64 frame_time <- 0.01, u32 win_length <- 30u, float64 freq_low <- 85.0, float64 freq_high <- 3400.0) -> TorchTensor[float32];
    $mtd: "loudness"(&TorchTensor[float32] waveform, u32 sample_rate) -> TorchTensor[float32];      # ITU-R BS.1770-4 integrated LUFS
    $mtd: "vad"(&TorchTensor[float32] waveform, u32 sample_rate, float64 trigger_level <- 7.0) -> TorchTensor[float32];
    $mtd: "preemphasis"(&TorchTensor[float32] waveform, float64 coeff <- 0.97) -> TorchTensor[float32];
    $mtd: "deemphasis"(&TorchTensor[float32] waveform, float64 coeff <- 0.97) -> TorchTensor[float32];
    $mtd: "pitch_shift"(&TorchTensor[float32] waveform, u32 sample_rate, i32 n_steps, u32 bins_per_octave <- 12u) -> TorchTensor[float32];
    $mtd: "speed"(&TorchTensor[float32] waveform, u32 orig_freq, float64 factor) -> ($tuple[TorchTensor[float32], TorchTensor[i64]]);
    $mtd: "sliding_window_cmn"(&TorchTensor[float32] specgram, u32 cmn_window <- 600u, bool norm_vars <- false) -> TorchTensor[float32];
    $mtd: "melscale_fbanks"(usize n_freqs, float64 f_min, float64 f_max, usize n_mels, u32 sample_rate, Option[str] norm <- None, str mel_scale <- "htk") -> TorchTensor[float32];
}

$cls: "CTCBeamDecoder" {
    $mtd: "new"(&$arr[str] tokens, Option[str] lexicon <- None, Option[str] lm_path <- None, usize nbest <- 1usize, usize beam_size <- 50usize, float64 lm_weight <- 3.23, float64 word_score <- -0.26, float64 blank_token_prob_floor <- 1e-12) -> CTCBeamDecoder;
    $mtd: "decode"(&TorchTensor[float32] emissions, Option[&TorchTensor[i32]] lengths <- None) -> $arr[$arr[$tuple[$arr[i64], float64]]];
}
```

- **STFT definition**: `X[t, k] = Σ_{n=0}^{n_fft-1} w[n] x[t·hop + n - n_fft/2] e^{-2πi k n / n_fft}`; defaults `win_length <- n_fft`, `hop_length <- n_fft/4`, `window <- hann(periodic)`, `center <- true` with `pad_mode <- "reflect"`, `power <- 2.0` (magnitude² ), `normalized <- false` (else divide by `‖w‖₂`). Frames: `1 + floor((len + 2·(n_fft/2) - n_fft)/hop)` with `center`, else `1 + floor((len - n_fft)/hop)`. `win_length > n_fft` or a waveform shorter than `n_fft` without `center` is `ERR_DLDOM_AUDIO_LENGTH`. `InverseSpectrogram` uses overlap-add with window-squared normalisation; perfect reconstruction needs NOLA (`Σ w²[n - t·hop] > 0`).
- **Mel scale**: `htk`: `m = 2595 log10(1 + f/700)`; `slaney`: linear below 1 kHz (`3f/200`) and logarithmic above (`m = 15 + 27 ln(f/1000)/ln(6.4)`), with `norm <- "slaney"` area-normalising each triangular filter by `2/(f_{m+2} - f_m)`. `n_mels` filters over `[f_min, f_max <- sr/2]`; `n_stft = n_fft/2 + 1`. A `MelScale` whose `n_stft` disagrees with the input is `ERR_DLDOM_AUDIO_LENGTH`.
- **`AmplitudeToDB`**: `stype <- "power"`: `10 log10(max(x, 1e-10))`; `"magnitude"`: `20 log10(...)`; `top_db` clamps to `max - top_db` per example. **`MFCC`**: `log-mel` (`log_mels <- false`: `AmplitudeToDB`) then DCT-II with `norm <- "ortho"`, keep `n_mfcc` coefficients (`n_mfcc <= n_mels`, else `ERR_DLDOM_TRANSFORM_PARAM`).
- **Resample**: windowed-sinc polyphase interpolation (`lowpass_filter_width <- 6`, `rolloff <- 0.99`, `sinc_interp_hann` or `sinc_interp_kaiser(beta=14.77)`); `orig/new` are reduced by their GCD; `orig_freq == new_freq` is the identity; rates `<= 0` are `ERR_DLDOM_AUDIO_RATE`. Filter kernels are cached in `$pbuf`.
- **SpecAugment**: `FrequencyMasking(F)` masks `f ~ U[0, F]` contiguous bins from `f0 ~ U[0, n_freq - f]`; `TimeMasking(T)` likewise (`p` cap available); `iid_masks <- true` samples one mask per example. `TimeStretch` operates on complex spectrograms through the phase vocoder (`phase_advance = linspace(0, π·hop, n_freq)`).
- **`RNNTLoss`**: logits `[B, T, U+1, V]`, targets `[B, U]`, `logit_lengths [B]`, `target_lengths [B]`; forward-backward lattice over `(t, u)`, memory `O(B T U V)` (use `fused_log_softmax <- true` to avoid a second `V`-sized buffer); `blank <- 0` convention in the function form, `-1` in the class form means "last class"; targets must not contain `blank`, `logit_lengths[i] <= T`, `target_lengths[i] <= U` else `ERR_DLDOM_RNNT_LENGTHS` (never silent `NaN`). `clamp <- -1` disables gradient clamping.
- **Conformer block**: `FFN/2 -> MHSA -> Conv(pointwise-GLU -> depthwise(k=31) -> BN -> SiLU -> pointwise) -> FFN/2 -> LayerNorm`, each with residual; `lengths` mask padded frames in attention and convolution.

## 2.2 Tokenizers and text pipelines

| Tokenizer | Algorithm | Specials / notes |
| :--- | :--- | :--- |
| `BytePairEncoder` | byte-level BPE: UTF-8 bytes mapped to printable code points, pre-split by a regex, merges applied by lowest rank first | `vocab.json` + `merges.txt`; unknown bytes cannot occur (byte alphabet is complete) |
| `WordPieceTokenizer` | basic tokenisation (lowercase/strip accents/split punctuation, CJK spacing) then greedy longest-match-first on the vocab; continuation pieces prefixed `##`; words longer than `max_input_chars_per_word <- 100` -> `[UNK]` | `[CLS] [SEP] [PAD] [UNK] [MASK]` |
| `SentencePieceTokenizer` | unigram LM (Viterbi, `nbest`/sampling with `alpha` for subword regularisation) or BPE; whitespace marker `▁` (U+2581); normalisation `nmt_nfkc`; `byte_fallback` | `<unk>=0, <s>=1, </s>=2` conventionally |
| `TiktokenAdapter` | regex pre-tokenisation, then BPE by merge rank over bytes; `encoding_name` in `cl100k_base`, `o200k_base`, `p50k_base`, `r50k_base` | special tokens only recognised when listed in `allowed_special` |

- `decode(encode(text)) == text` holds for byte-level BPE, SentencePiece with `byte_fallback`, and tiktoken for any valid UTF-8; WordPiece is lossy (lowercasing, whitespace). Invalid UTF-8 input is replaced by U+FFFD unless `strict <- true` (`ERR_DLDOM_TOKENIZER_UTF8`). A malformed model/vocab/merges file is `ERR_DLDOM_TOKENIZER_MODEL`.
- Complexity: BPE `O(n log n)` per pre-token with a merge heap (`O(n²)` naive); encoding of a batch is embarrassingly parallel and returned as `$static $arr[i64]` per text (discrete, non-differentiable: legal inside `$ppl`).
- `Vocab`: `build_from_iterator` counts frequencies (`min_freq`), orders by `(-count, token)` for determinism, then prepends `specials`; `set_default_index(i)` makes OOV map to `i`, otherwise lookup of an unknown token is `ERR_DLDOM_VOCAB_OOV`; `lookup_tokens(ids)` is the inverse.
- `TextVectorization`: `standardize <- "lower_and_strip_punctuation"` (or `None`/callable), `split <- "whitespace"`, `ngrams <- None`, `output_mode` in `"int"` (ids, padded/truncated to `output_sequence_length`), `"multi_hot"`, `"count"`, `"tf_idf"` (IDF learned in `adapt`, `log(1 + N/(1+df))`); `adapt` is ASYNC over a `TfDataset`. Index `0` is padding, `1` is OOV.
- `AlibiBias(num_heads)`: slopes `2^(-8 i/num_heads)` for `i = 1..num_heads` (geometric sequence; for non-power-of-two heads the closest-power-of-two scheme is interleaved), bias `-slope · |i - j|` added to attention scores.

## 2.3 Decoding: sampling, KV cache and speculative decoding

```vetra
$struct: GenerationConfig {
    usize max_new_tokens <- 256usize;
    bool do_sample <- true;
    float64 temperature <- 0.8;
    usize top_k <- 50usize;
    float64 top_p <- 0.95;
    float64 min_p <- 0.0;
    float64 repetition_penalty <- 1.0;
    usize num_beams <- 1usize;
    float64 length_penalty <- 1.0;
    Option[$arr[i64]] eos_token_ids <- None;
    Option[$arr[$arr[i64]]] stop_sequences <- None;
    Option[u64] seed <- None;
}

$cls: "SpeculativeDecoder" {
    $mtd: "new"(DecoderOnlyLLM target, DecoderOnlyLLM draft, usize lookahead <- 4usize) -> SpeculativeDecoder;
    $mtd: "generate"(&$static TorchTensor[i64] prompt_ids, &GenerationConfig cfg) -> $static $arr[i64];   # ASYNC
}
```

- **Sampler order** (`sample_logits`): (1) repetition penalty (logits of already-seen tokens divided by `penalty` if positive, multiplied if negative), (2) divide by `temperature` (`> 0`; `temperature -> 0` is greedy argmax), (3) top-k (keep `k` largest; ties by lower id), (4) softmax, (5) top-p: sort descending, keep the smallest prefix whose cumulative probability `>= top_p` (always at least one token), (6) `min_p`: drop tokens below `min_p · p_max`, (7) renormalise and draw with the `seed`-derived xoshiro stream. `top_p` outside `(0, 1]`, `temperature <= 0` with `do_sample`, or `min_p` outside `[0, 1)` is `ERR_DLDOM_SAMPLER_PARAM`.
- **Beam search** (`num_beams > 1`, `do_sample <- false`): keeps `num_beams` hypotheses by cumulative log-probability, finished beams scored `logprob / len^length_penalty`; deterministic for fixed inputs.
- **`KVCacheManager::update(layer, cache_pos, k, v)`** writes the new `new_tok` keys/values at positions `cache_pos` (shape `[new_tok]`, strictly inside `[0, max_seq_len)`; beyond that `ERR_DLDOM_SEQUENCE_TOO_LONG`) and returns views of the filled prefix; wrong head count/dim/batch is `ERR_DLDOM_KV_SHAPE`. Memory per layer: `2 · B · H_kv · max_seq_len · head_dim · sizeof(dtype)`; for paged, spilled and shared-prefix caches see `KVCacheTierRouter` in [`std-dl-distributed-compiler-deploy-library.md`](std-dl-distributed-compiler-deploy-library.md).
- **Speculative decoding**: the draft proposes `lookahead` tokens autoregressively; the target scores all in one forward pass; token `x` with draft prob `q(x)` and target prob `p(x)` is accepted with probability `min(1, p(x)/q(x))`; on the first rejection a token is drawn from `norm(max(0, p - q))` and the rest discarded; if all accepted, one bonus token is drawn from the target. The output distribution equals the target's exactly (tested by chi-square in Section 3.6). Expected tokens per target step `(1 - α^{γ+1})/(1 - α)` for acceptance rate `α` and lookahead `γ`.
- `DecoderOnlyLLM::generate` is ASYNC (`$handle`); `generate_stream` is a generator (`$iter[i64]`) so the caller consumes tokens as they are produced; cancelling the handle/dropping the iterator stops at the next token boundary and releases the sequence's KV blocks.

## 2.4 Mixture-of-Experts routing

- `MoETransformerLM` routing: router logits `h W_g` -> softmax -> top-`k` experts per token, weights renormalised over the selected `k` (`norm_topk_prob`); `top_k > num_experts` is `ERR_DLDOM_MOE_ROUTING`.
- **Load-balancing auxiliary loss** (Switch/GShard): `L_aux = N · Σ_{i=1}^{N} f_i P_i`, `f_i` = fraction of tokens dispatched to expert `i`, `P_i` = mean router probability of expert `i`; minimum `1` at perfect balance. Optional router z-loss `L_z = mean((logsumexp(logits))²)`. The second element of `$fw`'s result tuple is `α · L_aux (+ β L_z)`.
- **Capacity**: each expert processes at most `capacity = ceil(capacity_factor · k · tokens / N)` tokens; overflow policy `"drop"` (token passes through the residual path), `"reroute"`, or `"error"` (`ERR_DLDOM_MOE_ROUTING`). Dispatch/combine across devices is an all-to-all (`CollectiveOps::all_to_all_single`, expert parallelism on the `"ep"` mesh dimension).
- `HybridMoETransformerLM` keeps the lane rules of [`std-dl-library.md`](std-dl-library.md): `ml::*` experts are `$static` and frozen (`E6005` if unfrozen), only the `dl::*` lane and router receive gradients, bridged by straight-through.

## 2.5 `DlTrainer`: lifecycle, configuration and failure policy

```vetra
$struct: TrainerConfigExtra {
    str precision <- "fp32";                 # "fp32" | "bf16" | "fp16" (dynamic loss scaling) | "fp8"
    u32 val_check_interval_steps <- 0u;      # 0 = once per epoch
    u32 log_every_n_steps <- 50u;
    u64 seed <- 0u64;
    bool deterministic <- false;             # forces deterministic kernels (slower)
    u32 max_nonfinite_steps <- 3u;           # consecutive non-finite losses tolerated before ERR_DLDOM_TRAINER_DIVERGED
    Option[str] resume_from <- None;         # checkpoint to resume (model + optimizer + scheduler + RNG + loader position)
    bool durable_checkpoints <- false;       # strict durability fence on checkpoint commit
}
```

- **Step order**: `on_train_start` -> per epoch `on_epoch_start` -> per batch `on_batch_start`, forward (under the precision policy), loss, backward (scaled for `fp16`), gradient accumulation every `grad_accum_steps` micro-batches, unscale + clip (`gradient_clip_val`, global-norm), optimizer step, scheduler step (per step or per epoch per scheduler type), `on_batch_end` -> `on_validation_*` -> `on_epoch_end` (callbacks of the [`Callback`](std-dl-optimizers-schedules-library.md) trait: `ModelCheckpoint`, `EarlyStopping`, `ReduceLROnPlateauCallback`, `TerminateOnNaN`, ...) -> `on_train_end`. A callback returning a stop request ends training cleanly with the `History` so far (not an error).
- **Failure policy**: a non-finite loss skips the step (gradients zeroed, loss scale halved under `fp16`); after `max_nonfinite_steps` consecutive such steps `fit` returns `ERR_DLDOM_TRAINER_DIVERGED` carrying the last good checkpoint path. Non-finite *gradients* with finite loss are quarantined by the engine (`E6006`).
- **Strategy**: `"auto"` picks single device / `DistributedDataParallel` / FSDP from the visible `DeviceMesh`; explicit `"ddp"`, `"fsdp"`, `"mirrored"` map to [`std-dl-distributed-compiler-deploy-library.md`](std-dl-distributed-compiler-deploy-library.md). `amp_bf16 <- true` is shorthand for `precision <- "bf16"`; conflicting settings are `ERR_DLDOM_TRAINER_CONFIG` (also `grad_accum_steps == 0`, `max_epochs == 0`).
- **Reproducibility**: with a fixed `seed`, `deterministic <- true`, identical world size and data order, a resumed run is bit-identical to an uninterrupted one at every step boundary (RNG streams, loader position, optimizer/scheduler state and loss scale are all in the checkpoint).
- `fit_parampipeline` additionally enforces the `$ppl` rules (forced-`$static` non-parametric captures); `microbatches` must divide the batch size or `ERR_DLDOM_TRAINER_CONFIG`.

---

# 3. REFERENCE: PARITY MAP, CONTRACTS, EDGE CASES, EXAMPLES, TESTS & MIGRATION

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
| `MelSpectrogram` / `MFCC` | `O(T · n_fft log n_fft)` | Caches Hann window & mel filterbank in `$pbuf` | Thread-safe in `.eval()` | `ShapeMismatchForwardError` |
| `SentencePieceTokenizer` / `TiktokenAdapter` | `O(len(text))` | Returns `$static $arr[i64]` token IDs | Thread-safe read-only after load | `DlDomainError` (`ERR_DLDOM_TOKENIZER_MODEL`, `ERR_DLDOM_TOKENIZER_UTF8`) |
| `KVCacheManager::update` | `O(B · H_kv · new_tok · D)` | Mutates layer `(k_cache, v_cache)` in `$pbuf`/`$vmem` | Exclusive (mutating operation) per sequence batch | `ShapeMismatchForwardError` |
| `DlTrainer::fit` / `fit_parampipeline` | `O(epochs · steps)` | Orchestrates `$param`, `$preg`, `$pbuf`, `$ppl` | Single coordinator; multi-worker `DataLoader` + DDP/FSDP | `DlDomainError` (`ERR_DLDOM_TRAINER_*`), `NonParametricContainerError` |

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
) -> Result[TorchTensor[i64], DlDomainError] {
    # 1. Convert boxes XYWH -> XYXY and run NMS
    $var: TorchTensor[float32] boxes_xyxy <- VisionOps::box_convert(raw_boxes_xywh, BoxFormat::XYWH, BoxFormat::XYXY);
    $var: TorchTensor[i64] keep_idx <- VisionOps::nms(&boxes_xyxy, scores, 0.5);

    # 2. Extract 128-bin MelSpectrogram features (16 kHz)
    $var: MelSpectrogram mel <- MelSpectrogram::new(16000u, 400u, 128u);
    $var: TorchTensor[float32] spec <- mel(waveform);
    assert_true(spec.ndim() >= 2);
    $ret Ok(keep_idx);
}
```

## 3.5 Performance, Platform & Test Guidance

- **Fused Vision & Audio Kernels**: `ImageTransformsV2` runs batched device tensor augmentations when inputs reside in `$tier1_vram`; `MelSpectrogram` and `MFCC` reuse `$std::transforms::STFT` batched FFT plans.
- **Testing & Benchmarks**:
  - **Box & NMS tests**: verify `box_convert` round-trips (`XYXY -> CXCYWH -> XYXY`) and `nms` suppression on overlapping vs disjoint boxes.
  - **Audio parity**: compare `MelSpectrogram` and `MFCC` against reference `librosa`/`torchaudio` outputs within `1e-4` (`f32`).
  - **Tokenizer round-trip**: verify `decode(encode(text)) == text` on ASCII, Unicode, and edge whitespace inputs.
- **Cross-links**: [`std-dl-library.md`](std-dl-library.md), [`std-dl-layers-functional-library.md`](std-dl-layers-functional-library.md), [`std-dl-distributed-compiler-deploy-library.md`](std-dl-distributed-compiler-deploy-library.md).

## 3.6 Worked examples, tests and benchmarks

```vetra
$import: { $std::dl; }

# ASR front end: log-mel + SpecAugment, then a streaming greedy decode
$fn:"asr_features"(&TorchTensor[float32] waveform, u32 sr) -> Result[TorchTensor[float32], DlDomainError] {
    $var: Module resample <- ResampleAudio::new(sr as usize, 16000usize);
    $var: TorchTensor[float32] w16 <- resample(waveform)?;
    $var: MelSpectrogram mel <- MelSpectrogram::new(16000usize, 400usize, 80usize);
    $var: TorchTensor[float32] m <- AmplitudeToDB::new("power", Some(80.0))(&mel(&w16)?)?;
    $var: TorchTensor[float32] aug <- TimeMasking::new(40usize, false)(&FrequencyMasking::new(15usize, false)(&m)?)?;
    $ret Ok(aug);
}

$async $fn:"chat"(DecoderOnlyLLM llm, SentencePieceTokenizer tok, str prompt) -> Result[str, DlDomainError] {
    $var: GenerationConfig cfg <- GenerationConfig { max_new_tokens: 128usize, temperature: 0.7, top_p: 0.9, seed: Some(42u64) };
    $var: $arr[i64] ids <- tok.encode(prompt, true, false);
    $var: $arr[i64] out <- $await (llm.generate(&ids, &cfg))?;
    $ret Ok(tok.decode(&out));
}

$test: "nms_suppresses_overlap_keeps_disjoint" {
    $var: TorchTensor[float32] b <- tensor2d([[0.0, 0.0, 10.0, 10.0], [1.0, 1.0, 11.0, 11.0], [50.0, 50.0, 60.0, 60.0]]);
    $var: TorchTensor[float32] s <- tensor1d([0.9, 0.8, 0.7]);
    assert_eq(VisionOps::nms(&b, &s, 0.5).to_arr(), [0i64, 2i64]);
}

$test: "box_convert_round_trip" {
    $var: TorchTensor[float32] b <- tensor2d([[2.0, 3.0, 10.0, 9.0]]);
    $var: TorchTensor[float32] c <- VisionOps::box_convert(&VisionOps::box_convert(&b, BoxFormat::XYXY, BoxFormat::CXCYWH), BoxFormat::CXCYWH, BoxFormat::XYXY);
    assert(max_abs_diff(&b, &c) <= 1e-6);
}

$test: "sampler_top_p_always_keeps_one_token" {
    $var: TorchTensor[i64] t <- TopPTopKSampler::sample_logits(tensor1d([10.0, 0.0, 0.0]), 1.0, 3usize, 1e-6);
    assert_eq(t.item(), 0i64);
}

$test: "rnnt_rejects_bad_lengths" {
    $var: RNNTLoss l <- RNNTLoss::new(0i64, "mean");
    assert_eq(l(logits_btuv(1, 4, 3, 5), tgt(&[1, 2]), lens(&[9]), lens(&[2])), Err(DlDomainError::ERR_DLDOM_RNNT_LENGTHS));
}

$bench: "mel_spectrogram_10s_16k"(iterations: 100, warmup: 10) {
    $var: TorchTensor[float32] w <- randn_tensor(&[1usize, 160000usize], 7u64);
    black_box(MelSpectrogram::new(16000usize, 400usize, 128usize)(&w));
}
```

`tensor1d`/`tensor2d`/`randn_tensor`/`max_abs_diff`/`logits_btuv`/`tgt`/`lens` are `$std::testing` tensor-literal helpers.

## 3.7 Additional edge cases (continues 3.3)

6. **`batched_nms` and coordinate range**: the class offset trick needs `max_coord + 1` representable in `float32` without loss (`< 2^24` px); for larger canvases the implementation switches to per-class NMS (same result, slower).
7. **Mixed channel orders**: `normalize` assumes the channel order of the weights' `mean/std` (RGB); BGR input silently shifts accuracy, so `Image` tagging records the `ColorSpace` and `normalize` checks it (`ERR_DLDOM_IMAGE_LAYOUT` on mismatch).
8. **Resampling a stream in chunks** is not equivalent to resampling the whole signal (filter edge effects): use `ResampleAudio::forward_stateful` with the carried filter state for streaming ASR.
9. **Padding token and attention**: `Vocab` index of `<pad>` must be masked in attention and excluded from the loss (`ignore_index`); `TextVectorization` pads with `0`.
10. **Tokenizer determinism**: BPE merge ties are impossible (ranks are unique); SentencePiece unigram sampling is nondeterministic unless `seed` is set.
11. **KV cache position reuse**: calling `update` twice with the same `cache_pos` overwrites (used for speculative-decoding rollback); stale entries beyond the committed length are masked by the attention length, not zeroed.

## 3.8 Migration table: C / C++ / Java / Python / Rust -> Vetra

| Upstream | Vetra | Differences |
| :--- | :--- | :--- |
| `torchvision.ops.nms/batched_nms/roi_align/box_iou/generalized_box_iou` (Python, C++ ops) | `VisionOps::*` | boxes `TorchTensor[float32]`, errors typed |
| `torchvision.transforms.v2.*` + `tv_tensors.BoundingBoxes/Mask` | `ImageTransformsV2`, `ImageTransformsV2Extra`, `BoundingBoxes` | tagged joint transforms; seeds derived per worker |
| `torchvision.models.resnet50(weights=...)`, `models.detection.*` | `VisionBackbones`, `ResNetModel`, `DetectionModels` | weights fetch is ASYNC and hash-verified |
| `torchaudio.transforms.MelSpectrogram/MFCC/Resample`, `functional.*`, `models.Conformer`, `rnnt_loss` | `MelSpectrogram`, `MFCC`, `ResampleAudio`, `AudioFunctional`, `ConformerBlock`, `RNNTLoss` | length errors are typed, never `NaN` |
| `torchaudio.models.decoder.ctc_decoder` (flashlight) | `CTCBeamDecoder` | |
| `tokenizers` (Rust/HF), `sentencepiece` (C++), `tiktoken` (Rust/Python) | `BytePairEncoder`/`WordPieceTokenizer`, `SentencePieceTokenizer`, `TiktokenAdapter` | `$static` outputs |
| `keras.layers.TextVectorization` | `TextVectorization` | `adapt` ASYNC |
| `transformers.GenerationConfig`, `generate()`, assisted generation | `GenerationConfig`, `DecoderOnlyLLM::generate`, `SpeculativeDecoder` | streaming via `$iter` |
| PyTorch Lightning `Trainer`, `keras.Model.fit` | `DlTrainer` + `TrainerConfig`/`TrainerConfigExtra` | divergence is a typed error with a recovery checkpoint |
| OpenCV `dnn::NMSBoxes`, `resize`, Kaldi feature pipelines (C++) | `VisionOps::nms`, `resize`, `MelSpectrogram`/`MFCC` | |
| DJL `ImageFactory`/`Translator`, DL4J `ImagePreProcessingScaler` (Java) | `ImageTransformsV2` | |
| Rust `image`/`imageproc`, `rustfft`, `candle-transformers` | transforms, `$std::transforms`, `DecoderOnlyLLM` | |


## Additional source libraries: nlp llm (add-only mapping rows)

Libraries of the same function that were not yet named in this document. Each maps to the existing public names of this module family; no new module is created.

| Source library | What it does | Vetra equivalent |
| :--- | :--- | :--- |
| `diffusers` | diffusion model pipelines | dl domain module generative pipelines |
| `spacy` | nlp pipelines | dl domain text module (tokenize, tag, parse) |
| `gensim` | topic and embedding models | unsupervised module plus text embeddings |
| `llama-index` | retrieval and agent framework | langchain and langgraph doc (chains, retrievers) with `vector_index` |
| `litellm` | one api for many model providers | model gateway of the agent orchestrators doc |
| `sentence-transformers` | sentence embedding models | dl domain text module encoders |
| `textblob` | simple text processing | text module helpers |
| `fasttext` | word vectors and text classifiers | text embeddings plus linear models |
| `flair` | sequence tagging models | dl domain text module taggers |
| `bertopic` | topic modelling on embeddings | unsupervised module clustering over embeddings |
| `keybert` | keyword extraction with embeddings | text embeddings plus `vector_index` |
| `unsloth` | fast fine tuning of language models | training module fine tuning and quantization |
| `google-genai` | client of a hosted model api | http client plus model gateway |
| `dspy` | programs of prompts with optimizers | langchain and langgraph doc (programs of calls) |
| `pydantic-ai` | typed agents | agent orchestrators doc with `schema_rules` |
| `google-adk` | agent development kit | agent orchestrators doc |
| `langfuse` | tracing of model calls | loom observability traces |


## Additional source libraries: vision audio (add-only mapping rows)

Libraries of the same function that were not yet named in this document. Each maps to the existing public names of this module family; no new module is created.

| Source library | What it does | Vetra equivalent |
| :--- | :--- | :--- |
| `opencv-python` | image processing and computer vision | vision domain module (filters, geometry, features) |
| `albumentations` | image augmentation pipelines | vision domain module augmentations |
| `pytesseract` | text recognition | vision domain module (ocr stub) |
| `pydub` | audio editing | audio part of media formats and signals modules |
| `webrtcvad` | voice activity detection | signals module detectors |
| `faster-whisper` | speech recognition runtime | audio domain module (speech models) |
