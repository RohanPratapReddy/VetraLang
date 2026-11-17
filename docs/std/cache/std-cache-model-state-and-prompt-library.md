# STANDARD `std::cache` GENERALIZED AI MODEL STATE, PAGED MEMORY & PROMPT CACHING SPECIFICATION

- **NOTE**: Member #3 of the **`std::cache`** package ([`std-cache-library.md`](std-cache-library.md)). Defines Vetra's **fully customizable, architecture-agnostic AI Model State Cache framework (`ModelStateCache` & `CustomArchCacheBuilder`)** supporting ANY AI model architecture — including **DeepSeek compressed latent states (`MLA` / `LatentStateCache`)**, **Kimi Linear (`KDA`) & Mixture-of-Block-Attention (`MoBA` / `LinearDeltaStateCache` & `BlockSparseStateCache`)**, **State Space Models & Linear RNNs (`Mamba` / `Mamba-2` / `S4` / `RWKV` / `RetNet` / `Griffin` / `xLSTM` via `SsmRecurrentCache`)**, **Encoder-Decoder & VLM cross-modal states (`CrossModalStateCache`)**, **Diffusion / Flow-Matching / DiT U-Net skip caches (`DiffusionFeatureCache` / `DeepCache`)**, **Heterogeneous Hybrids (`Jamba` / `Zamba` / `Nemotron-H` via `HeterogeneousHybridCache`)**, and **Hugging Face `transformers.Cache` (`DynamicCache`, `StaticCache`, `QuantizedCache`, `OffloadedCache`, `SinkCache`, `SlidingWindowCache`), `vLLM`-style `PagedStateCache` (`PagedAttention`), `Llama.cpp` / `TensorRT-LLM` `FP8`/`INT8`/`INT4` quantized caches**, all **10 generalized cache operations**, all **3 Prompt/State Caching patterns**, and all **3 Pitfall Guards**.
- **NOTE**: Zero assumptions are hardcoded about head counts, tensor rank, or what a layer stores (a layer can cache 1 compressed latent tensor, a recurrent matrix + conv ring, or N arbitrary user-defined tensors). Runs natively in `$vmem.$tier1_vram` with `ASYNC` DMA offload <-> `$tier2_dram` and persistent `$tier5_storage` snapshots, adhering strictly to Rule `R3-1` (implicit `$cslf` receiver in `$impl`).

---

## Table of Contents

1. [Generalized AI Model State Architecture (`ModelStateCache` & `CustomArchCacheBuilder`)](#1-generalized-ai-model-state-architecture-modelstatecache--customarchcachebuilder)
2. [Built-In & Customizable Presets Across AI Model Families (DeepSeek, Kimi, SSM/RNN, Hybrid, Diffusion, Sequence Projections)](#2-built-in--customizable-presets-across-ai-model-families-deepseek-kimi-ssmrnn-hybrid-diffusion-sequence-projections)
3. [Autoregressive State-Cached Step $O(N^2) \to O(N)/O(1)$ & Hugging Face / `vLLM` / `llama.cpp` Specialization Classes](#3-autoregressive-state-cached-step-on2--ono1--hugging-face--vllm--llamacpp-specialization-classes)
4. [Exhaustive 10-Operation Generalized Model State Interface (`transformers.Cache` Parity)](#4-exhaustive-10-operation-generalized-model-state-interface-transformerscache-parity)
5. [Three Production Prompt & Context State Caching Patterns (Prefix, Multi-Turn Chat & Disk Save/Load)](#5-three-production-prompt--context-state-caching-patterns-prefix-multi-turn-chat--disk-saveload)
6. [Three Mandatory Prompt & State Caching Pitfalls + Architecture-Aware Guards](#6-three-mandatory-prompt--state-caching-pitfalls--architecture-aware-guards)

---

## 1. Generalized AI Model State Architecture (`ModelStateCache` & `CustomArchCacheBuilder`)

Different neural architectures store completely different intermediate representations across decoding or denoising steps:
* **DeepSeek-V2 / V3 / R1 (`MLA`):** Does NOT store standard unpacked projection matrices; instead caches a **single compressed low-rank latent vector** per token alongside a lightweight decoupled rotary positional vector.
* **Kimi Linear (`KDA`) & Kimi `MoBA`:** Combines **fast-weight gated-delta recurrent state matrices** ($S_t \in \mathbb{R}^{d \times d}$) and short causal convolution states with sparse block centroids for **Mixture-of-Block-Attention (`MoBA`)**.
* **Mamba / Mamba-2 / S4 / RWKV / RetNet / Griffin / xLSTM:** Stores fixed-size hidden recurrent tensors `ssm_h` + rolling convolutional history `conv_state` with $O(1)$ per-token memory.
* **Diffusion / DiT / U-Net (`DeepCache`):** Caches intermediate denoiser feature maps indexed by denoising timestep plus static Classifier-Free Guidance (`CFG`) conditioning projections.
* **Custom Research Architectures:** Any user-defined layer stack with `1..M` named slots per layer of any rank `1D`..`8D`.

### 1.1 Schema Enums, `SlotSpec`, `LayerCacheSpec` & `$trait: CustomLayerCacheState`

```vetra
$enum: SlotUpdateRule : uint8 {
    ConcatAxis             <- 0u8, # Append along dynamic seq_axis (sequence/latent projections)
    RingOverwrite          <- 1u8, # Fixed-capacity cyclic window overwrite (SlidingWindow, Sink, conv buffer)
    InPlaceStateTransition <- 2u8, # Fixed-shape recurrent replacement h_t = f(h_{t-1}, x_t) (Mamba, RWKV, RetNet)
    DeltaRuleUpdate        <- 3u8, # Fast-weight gated delta state transition (Kimi Linear / DeltaNet)
    LowRankLatentCompress  <- 4u8, # Compressed low-rank latent append + decoupled positional embedding (DeepSeek MLA)
    BlockSparseIndex       <- 5u8, # Centroid summary & top-k block routing table (Kimi MoBA / sparse memory)
    WriteOnceStatic        <- 6u8, # Written once on prefill / encoder pass & read-only across steps (CrossModal, CFG)
    EmaAccumulate          <- 7u8, # Exponential moving average accumulation
    CustomHook             <- 8u8  # User-supplied $lambda state transition
}

$enum: SlotCropRule : uint8 {
    SliceAxis              <- 0u8, # Tail slice on sequence axis (RoPE-safe rollback / speculative decoding)
    CheckpointRingRollback <- 1u8, # Restore fixed/delta/SSM state snapshot from StateCheckpointRing
    NoOpStatic             <- 2u8, # Static encoder / conditioning slot preserved across target rollback
    CustomHook             <- 3u8  # User-supplied $lambda crop handler
}

$enum: PosEncodingKind : uint8 {
    RoPE          <- 0u8,          # Rotary Position Embeddings (strict tail-crop invariant)
    ALiBi         <- 1u8,
    Absolute      <- 2u8,
    Relative      <- 3u8,
    NoneRecurrent <- 4u8           # Compressed latent / recurrent matrix / timestep state
}

$enum: QuantFormat : uint8 { FP32 <- 0u8, FP16 <- 1u8, BF16 <- 2u8, FP8 <- 3u8, INT8 <- 4u8, INT4 <- 5u8, NF4 <- 6u8 }

$struct: QuantSpec {
    QuantFormat format;
    uint16      group_size;        # 0 = per-tensor/head; 32/64/128 = group-wise quantization
    bool        symmetric;
}

$struct: SlotSpec {
    $str            slot_name;     # Arbitrary slot id: "c_latent", "rope_state", "delta_matrix", "ssm_h", "conv_buf", "proj_a", "proj_b", "unet_skip", ...
    uint8           rank;          # Tensor rank 1..8
    Arr[int64:8]    shape_template;# Symbolic/static dims (-1 = dynamic batch or seq dim)
    Option[int8]    seq_axis;      # Some(dim) for growing sequence axis; None for fixed recurrent/static tensors
    SlotUpdateRule  update_rule;
    SlotCropRule    crop_rule;
    PosEncodingKind pos_encoding;
    QuantSpec       quant_spec;
    $vmem_tier      tier_policy;   # $tier1_vram, $tier2_dram, $tier3_cxl, $tier4_zram, $tier5_storage
    float64         ema_beta;
}

$struct: LayerCacheSpec {
    uint32          layer_idx;
    $str            layer_kind;    # "deepseek_mla", "kimi_delta", "kimi_moba", "mamba2", "rwkv", "cross_modal", "dit_skip", "custom", ...
    $list[SlotSpec] slots;
    Option[uint64]  max_seq_cap;
    uint64          checkpoint_stride; # > 0 records snapshots for CheckpointRingRollback on recurrent/delta layers
}

$trait: CustomLayerCacheState {
    $mtd: "layer_kind"() -> &str;
    $mtd: "on_update"(uint32 layer_idx, &$str slot_name, Tensor[u8] delta) -> Result[Tensor[u8], CacheError];
    $mtd: "on_crop"(uint32 layer_idx, int64 max_length) -> Result[void, CacheError];
    $mtd: "on_reorder"(Tensor[int64] beam_idx) -> Result[void, CacheError];
    $mtd: "on_quantize"(uint32 layer_idx, QuantSpec spec) -> Result[void, CacheError];
    $mtd: "on_offload"($vmem_tier dst_tier) -> $handle[Result[void, CacheError]];
}
```

### 1.2 Core `ModelStateCache` & Fluent `CustomArchCacheBuilder`

```vetra
$struct: ModelStateCache {
    $str                        arch_name;
    uint32                      num_layers;
    $list[LayerCacheSpec]       layer_specs;       # Supports heterogeneous mixed layer stacks
    &$vmem.$tier1_vram          slot_handles_ptr;  # Layer -> Named Tensor Slots / Paged State Blocks
    Option[StateCheckpointRing] checkpoint_ring;   # Periodic snapshots enabling O(1) .crop() rollback on SSM/Delta layers
    uint64                      current_step;      # Active token/step index across decoding or denoising
}

$impl: ModelStateCache {
    $static $fn: "from_specs"($str arch_name, $list[LayerCacheSpec] specs) -> Result[ModelStateCache, CacheError];
    $mtd: "update"(uint32 layer_idx, $list[Tensor[f16]] new_states) -> Result[$list[Tensor[f16]], CacheError];
    $mtd: "update_slot"(uint32 layer_idx, &$str slot_name, Tensor[f16] delta) -> Result[Tensor[f16], CacheError];
    $mtd: "update_named"(uint32 layer_idx, $dict[$str, Tensor[f16]] named_deltas) -> Result[$dict[$str, Tensor[f16]], CacheError];
    $mtd: "get_slot"(uint32 layer_idx, &$str slot_name) -> Option[&Tensor[f16]];
    $mtd: "get_seq_length"(uint32 layer_idx <- 0u32) -> uint64;
    $mtd: "get_max_cache_shape"() -> Option[uint64];
    $mtd: "crop"(int64 max_length) -> Result[void, CacheError];
    $mtd: "batch_repeat_interleave"(uint64 repeats) -> Result[void, CacheError];
    $mtd: "batch_select_indices"(Tensor[int64] indices) -> Result[void, CacheError];
    $mtd: "reorder_cache"(Tensor[int64] beam_idx) -> Result[void, CacheError];
    $mtd: "offload_layer_async"(uint32 layer_idx, $vmem_tier dst <- $tier2_dram) -> $handle[Result[void, CacheError]];
    $mtd: "prefetch_layer_async"(uint32 layer_idx) -> $handle[Result[void, CacheError]];
    $mtd: "register_hooks"(Option[$lambda] on_update <- None, Option[$lambda] on_crop <- None, Option[$lambda] on_reorder <- None, Option[$lambda] on_quantize <- None, Option[$lambda] on_offload <- None) -> void;
    $mtd: "reset"() -> void;
    $mtd: "clone"() -> Result[ModelStateCache, CacheError];
}

$cls: ModelStateCache(*args, **kwargs) {
    $struct: ModelStateCache;
    $impl:   ModelStateCache;
}

$struct: CustomArchCacheBuilder {
    $str                  arch_name;
    $list[LayerCacheSpec] specs;
    Option[$lambda]       custom_update_hook;
    Option[$lambda]       custom_crop_hook;
}

$impl: CustomArchCacheBuilder {
    $static $fn: "new"($str arch_name) -> CustomArchCacheBuilder;
    $mtd: "add_latent_state_layer"(uint32 layer_idx, uint32 latent_rank, uint32 rope_dim, QuantFormat quant <- QuantFormat::FP8) -> &mut CustomArchCacheBuilder;
    $mtd: "add_linear_delta_layer"(uint32 layer_idx, uint32 num_heads, uint32 head_dim, uint32 conv_kernel, uint64 checkpoint_stride <- 8u64) -> &mut CustomArchCacheBuilder;
    $mtd: "add_block_sparse_layer"(uint32 layer_idx, uint32 block_size, uint32 top_k_blocks, uint32 hidden_dim) -> &mut CustomArchCacheBuilder;
    $mtd: "add_ssm_layer"(uint32 layer_idx, uint32 heads, uint32 head_dim, uint32 d_state, uint32 conv_dim, uint32 kernel_size, uint64 checkpoint_stride <- 8u64) -> &mut CustomArchCacheBuilder;
    $mtd: "add_sequence_projection_layer"(uint32 layer_idx, uint32 num_slots, uint32 num_state_groups, uint32 head_dim, Option[uint64] window <- None, PosEncodingKind pos <- PosEncodingKind::RoPE, QuantFormat quant <- QuantFormat::FP16) -> &mut CustomArchCacheBuilder;
    $mtd: "add_cross_modal_layer"(uint32 layer_idx, uint32 num_state_groups, uint32 head_dim, uint64 encoder_len) -> &mut CustomArchCacheBuilder;
    $mtd: "add_diffusion_skip_layer"(uint32 layer_idx, Arr[int64:4] spatial_shape, uint32 cache_interval_steps) -> &mut CustomArchCacheBuilder;
    $mtd: "add_custom_layer"(LayerCacheSpec spec) -> &mut CustomArchCacheBuilder;
    $mtd: "build"() -> Result[ModelStateCache, CacheError];
}

$cls: CustomArchCacheBuilder(*args, **kwargs) {
    $struct: CustomArchCacheBuilder;
    $impl:   CustomArchCacheBuilder;
}
```

---

## 2. Built-In & Customizable Presets Across AI Model Families (DeepSeek, Kimi, SSM/RNN, Hybrid, Diffusion, Sequence Projections)

| Architecture Family | Representative Models | Canonical Container / Preset | State Slot Topology & Rules |
| :--- | :--- | :--- | :--- |
| **Low-Rank Latent Compression (`MLA`)** | **DeepSeek-V2**, **DeepSeek-V3**, **DeepSeek-R1** | **`LatentStateCache`** | Caches compressed joint latent slot `c_latent` `(B, S, latent_rank)` (`LowRankLatentCompress`, `NoneRecurrent`) + decoupled positional slot `rope_state` `(B, 1, S, rope_dim)` (`RoPE`), slashing VRAM usage up to $93\%$. |
| **Linear Delta Recurrent & Block-Sparse (`MoBA`)** | **Kimi Linear (`KDA`)**, **Kimi (`MoBA`)**, **Qwen3-Next**, **DeltaNet** | **`LinearDeltaStateCache`**, **`BlockSparseStateCache`** | Fast-weight gated delta matrix `delta_matrix` `(B, H, D, D)` (`DeltaRuleUpdate`) + rolling short `conv_buf` + block centroid router (`BlockSparseIndex` for Mixture-of-Block-Attention `MoBA`) + `StateCheckpointRing` rollback. |
| **SSMs & Linear RNNs** | **Mamba**, **Mamba-2**, S4, **RWKV**, RetNet, Griffin, xLSTM | **`SsmRecurrentCache`** | Fixed-size recurrent hidden tensor `ssm_h` `(B, H, D, d_state)` (`InPlaceStateTransition`) + rolling `conv_state` `(B, conv_dim, kernel - 1)` (`RingOverwrite`) + `StateCheckpointRing`. |
| **Multi-Projection Sequence Models** | LLaMA, Qwen, Mistral (`MHA` / `GQA` / `MQA`, HF `transformers.Cache`) | `DynamicCache`, `StaticCache`, `QuantizedCache`, `OffloadedCache`, `SinkCache`, `SlidingWindowCache`, `PagedStateCache` | Variable-arity sequence projection list per layer (`ConcatAxis(2)` / `SliceAxis(2)`), supporting `FP8`/`INT8`/`INT4` quant and virtual-memory block tables. |
| **Hybrid Mixed-Mechanism** | **Jamba**, **Zamba**, **Nemotron-H**, Kimi Hybrids | **`HeterogeneousHybridCache`** | Combines arbitrary mixtures of latent, linear-delta, block-sparse, Mamba SSM, and sliding-window layers inside one unified `ModelStateCache`. |
| **Encoder-Decoder & Multimodal VLMs** | T5, Whisper, Flamingo, LLaVA, Vision-Audio LLMs | **`CrossModalStateCache`** | Dynamic decoder sequence/recurrent state paired with static encoder/image/audio conditioning slots (`WriteOnceStatic`, `NoOpStatic` on crop). |
| **Diffusion, Flow & DiT / U-Net** | Stable Diffusion XL/3, Flux, DiT (`DeepCache`) | **`DiffusionFeatureCache`** | Timestep-indexed skip/feature tensors (`unet_skip`) + static Classifier-Free Guidance (`CFG`) conditioning state. |

### 2.1 Worked Example: Defining a Custom DeepSeek Latent + Kimi Linear-Delta + Vision Cross-Modal Cache

```vetra
use std::cache::state::{ CustomArchCacheBuilder, ModelStateCache, PosEncodingKind, QuantFormat };

$var: CustomArchCacheBuilder builder = CustomArchCacheBuilder::new("DeepSeek-Kimi-VisionHybrid-32L");

for (uint32 l in 0u32 .. 32u32) {
    if ((l % 4u32) == 3u32) {
        # Every 4th layer: DeepSeek compressed low-rank latent state + decoupled RoPE state in FP8
        builder.add_latent_state_layer(l, latent_rank <- 512u32, rope_dim <- 64u32, quant <- QuantFormat::FP8);
    } else if ((l % 4u32) == 1u32) {
        # Kimi Block-Sparse (MoBA) top-k routed sequence layer w/ vision cross-modal conditioning
        builder.add_block_sparse_layer(l, block_size <- 64u32, top_k_blocks <- 8u32, hidden_dim <- 2048u32);
        builder.add_cross_modal_layer(l, num_state_groups <- 8u32, head_dim <- 128u32, encoder_len <- 576u64);
    } else {
        # Remaining layers: Kimi Linear Gated-Delta recurrent matrix + short conv buffer w/ speculative checkpoints
        builder.add_linear_delta_layer(l, num_heads <- 32u32, head_dim <- 128u32, conv_kernel <- 4u32, checkpoint_stride <- 4u64);
    }
}

$var: ModelStateCache custom_cache = builder.build()?;
```

---

## 3. Autoregressive State-Cached Step $O(N^2) \to O(N)/O(1)$ & Hugging Face / `vLLM` / `llama.cpp` Specialization Classes

During autoregressive generation, naive decoding without caching re-evaluates all prior prefix tokens at every step ($O(N^2)$ per sequence). By persisting each layer's state inside `$vmem.$tier1_vram` (`use_cache <- true`, `past_state_tensors` / Hugging Face `past_key_values` mapping):
* Sequence-appending layers project only the **single new step token** (`seq_len = 1`), append onto cached state along `seq_axis`, and score in $O(N)$ per step.
* Latent (`DeepSeek MLA`), linear-delta (`Kimi Linear`), and recurrent (`Mamba`/`RWKV`) layers reduce storage dramatically or operate in exact $O(1)$ per-token state memory.

```vetra
$fn: "step_with_model_state_cache"(
    uint32             layer_idx,
    Tensor[f16]        step_query,
    $list[Tensor[f16]] new_step_states,  # Arbitrary arity: e.g. [c_latent, rope_pos], [proj_a, proj_b], or [delta_in]
    &mut ModelStateCache state_cache
) -> Result[$list[Tensor[f16]], CacheError] {
    # Dispatches automatically according to layer_idx's LayerCacheSpec (Concat, LatentCompress, DeltaRule, SSM, or Ring)
    $var: $list[Tensor[f16]] updated_layer_states = state_cache.update(layer_idx, new_step_states)?;
    $ret Ok(updated_layer_states);
}
```

### 3.1 Built-In Concrete Cache Specializations (`transformers.Cache`, `vLLM`, `llama.cpp` / `TensorRT-LLM`)

| Concrete Container | Ecosystem Parity | Backing `$vmem` Tier & Layout | Benefit |
| :--- | :--- | :--- | :--- |
| **`DynamicCache`** | HF `transformers.DynamicCache` | Growable per-layer dynamic state lists in `$tier1_vram` (`use_cache <- true`) | Flexible dynamic-length decoding and prompt prefix caching. |
| **`StaticCache`** | HF `transformers.StaticCache` | Pre-allocated fixed-shape slab `[L, B, ...]` in `$tier1_vram` | Zero dynamic allocation for CUDA Graphs / `torch.compile` / Vetra JIT compilation. |
| **`QuantizedCache`** | HF + **`Llama.cpp` / `TensorRT-LLM`** | Quantizes appended tensor states on-the-fly (`FP8`, `INT8`, `INT4`, `NF4`), dequantizing during step computation | Fits massive context windows ($128\text{K}$–$1\text{M}$+) on consumer GPUs ($2\text{–}4\times$ compression). |
| **`OffloadedCache`** | HF `OffloadedCache` | Active layers in `$tier1_vram`, inactive layers resident in `$tier2_dram` via async DMA prefetch | Inference beyond single-GPU VRAM bounds. |
| **`SinkCache` & `SlidingWindowCache`** | HF / StreamingLLM / Mistral | Keeps fixed sink tokens + rolling cyclic window bounded by `get_max_cache_shape()` | Constant VRAM for infinite streaming generation. |
| **`PagedStateCache`** | **`vLLM` PagedAttention** | Splits any growable state tensor slot into fixed non-contiguous `$vmem.$tier1_vram` virtual pages (`Arr[uint32]` block table) | Eliminates VRAM fragmentation and enables zero-copy Copy-on-Write (`COW`) prefix sharing across concurrent requests. |

---

## 4. Exhaustive 10-Operation Generalized Model State Interface (`transformers.Cache` Parity)

All 10 operations work uniformly across `ModelStateCache`, custom architectures from `CustomArchCacheBuilder`, and every preset/concrete class above:

| # | Operation | Vetra API Surface (`$std::cache::state`) | Exec Class | Detailed Behavior |
| :-: | :--- | :--- | :---: | :--- |
| 1 | **Initialize / Pre-allocate** | `ModelStateCache::from_specs(...)`, `CustomArchCacheBuilder::build()`, `DynamicCache::new()`, `StaticCache::new(...)`, `PagedStateCache::new(...)` | `COMPUTE` / `SYNC-GATE` | Allocates named tensor slot storage, recurrent buffers, or virtual page tables in target `$vmem` tier. |
| 2 | **Prefill (Initial Forward)** | Initial pass over prompt `input_ids` with `use_cache <- true` | `COMPUTE` | Evaluates prompt in parallel and populates all layer state slots (sequence, latent, delta matrix, SSM hidden, cross-modal). |
| 3 | **Update / Step** | `cache.update(new_states, layer_idx)` / `cache.update_slot(layer_idx, slot, delta)` | `COMPUTE` | Executes the layer's `SlotUpdateRule` (`ConcatAxis`, `LowRankLatentCompress`, `DeltaRuleUpdate`, `BlockSparseIndex`, `InPlaceStateTransition`, `RingOverwrite`, `WriteOnceStatic`, `EmaAccumulate`, or custom hook). |
| 4 | **Query Step / Sequence Length** | `cache.get_seq_length(layer_idx <- 0)` | `COMPUTE` | Returns active token/step count so positional embeddings (`RoPE` / `ALiBi`) or checkpoints align accurately. |
| 5 | **Query Max Capacity** | `cache.get_max_cache_shape()` | `COMPUTE` | Returns bounded capacity (`Some(max_len)`) for `StaticCache`, `SlidingWindowCache`, and `SinkCache`. |
| 6 | **Crop / Rollback** | `cache.crop(max_length: int64)` *(incl. negative relative offset `crop(-3)`)* | `COMPUTE` | Truncates growable slots (`SliceAxis`), rolls back SSM/Delta matrices via `StateCheckpointRing` (`CheckpointRingRollback`), and preserves static conditioning slots (`NoOpStatic`) — vital for speculative decoding draft rollback and prefix reuse. |
| 7 | **Beam Search Reorder** | `batch_repeat_interleave(repeats)`, `batch_select_indices(indices)`, `reorder_cache(beam_idx)` | `COMPUTE` | Duplicates, prunes, or shuffles batch rows consistently across all registered layer slots. |
| 8 | **Device Offload / Prefetch** | `offload_layer_async(layer_idx)`, `prefetch_layer_async(layer_idx)` | `ASYNC` | Asynchronous DMA eviction (`$tier1_vram -> $tier2_dram`) and lookahead prefetch via `$handle`. |
| 9 | **Quantize / Dequantize** | `QuantizedCache.update(...)` or per-slot `QuantSpec` (`FP8` / `INT8` / `INT4` / `NF4`) | `COMPUTE` | Compresses newly stored tensor slots on write and dequantizes fused on read. |
| 10 | **Reset & Legacy Convert** | `cache.reset()`, `from_legacy_cache(legacy)`, `to_legacy_cache()` | `COMPUTE` | Zeroes pre-allocated `StaticCache` / recurrent buffers without reallocating VRAM, and converts legacy tuple-of-tuples state bundles. |

---

## 5. Three Production Prompt & Context State Caching Patterns (Prefix, Multi-Turn Chat & Disk Save/Load)

1. **Pattern 1 — Prefix Caching Across Independent Queries (`crop(prefix_len)` & `clone()`/`deepcopy`):** Prefill a heavy system prompt / reference document (`prefix_len` tokens) ONCE into `prompt_cache: ModelStateCache`. For sequential requests, reset in $O(1)$ via `prompt_cache.crop(prefix_len)` (slices sequence/latent slots, restores SSM/linear-delta checkpoints if present, preserves encoder cross-modal slots) and pass full `input_ids`; for concurrent worker requests, fork via `prompt_cache.clone()` (`copy.deepcopy`) or COW `PagedStateCache` blocks.
2. **Pattern 2 — Continuous Multi-Turn Chat (Appending Every Turn):** Reuse the same growing `chat_cache` across turns (`conversation_ids = output_ids`) so neither system instructions nor prior dialogue turns are recomputed (any final emitted token not yet committed into state is computed automatically on the next turn).
3. **Pattern 3 — Saving & Loading Precomputed State to Disk (`$tier5_storage`):** Persist massive prefilled context states (`20,000+` tokens) directly to disk (`DcvbfStateSerializer::save_state(&prompt_cache, "system_prompt_state.vmst")` or `torch::save` / `torch::load(..., map_location <- model.device, weights_only <- false)`) so warm caches survive process restarts.

---

## 6. Three Mandatory Prompt & State Caching Pitfalls + Architecture-Aware Guards

1. **Token Boundary Merging (BPE Merge Protection):** Always terminate cached prefixes with an explicit clean delimiter (`\n` or `<|im_end|>\n`) so Byte-Pair Encoding (`BPE`) does not merge the last prefix character with the first query character (`ERR_CACHE_BPE_BOUNDARY_MERGE`).
2. **In-Place Mutation Concurrency:** Because decoding mutates state caches in-place, Vetra forbids sharing one `&mut ModelStateCache` / `&mut DynamicCache` concurrently across request threads (`ERR_CACHE_CONCURRENT_MUTATION`); use `clone()` (`deepcopy`) or COW `PagedStateCache` blocks.
3. **RoPE Positional Embeddings & Non-Reversible State Integrity:** Never middle-slice sequence slots carrying `PosEncodingKind::RoPE` without explicit RoPE re-rotation (`ERR_CACHE_ROPE_SLICE_CORRUPTION`) — always crop strictly from the tail via `.crop(max_length)`; for recurrent/linear-delta layers (`DeltaRuleUpdate`, `InPlaceStateTransition` on Kimi Linear, Mamba, RWKV), set `checkpoint_stride > 0` so `StateCheckpointRing` preserves exact rollback states.

