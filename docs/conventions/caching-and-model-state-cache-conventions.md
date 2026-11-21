# VETRA EXHAUSTIVE CACHING & AI MODEL-STATE CACHE CONVENTIONS (`$std::cache`)

- **NOTE**: This convention specification defines the complete semantic, structural, eviction-policy, persistence, distributed-async, and architecture-agnostic **AI Model State Caching (`ModelStateCache`)** standards for Vetra **`$std::cache`** (combining all general-purpose caching conventions from [`cache.pdf`](../../.dmp/.oth/.docs/cache.pdf) with a fully customizable tensor-slot state framework that works uniformly across Transformers, DeepSeek MLA, Kimi Linear / DeltaNet & MoBA, Mamba / SSMs, RWKV, Diffusion / DiT, Encoder-Decoder VLMs, and arbitrary user-defined models).
- **NOTE**: All caching containers and decorators MUST strictly follow Vetra's **`$xxx`** conventions:
  - **Canonical `$struct` + `$impl` + `$cls` Composition:** Every cache structure separates storage layout (`$struct`), behavioral methods (`$impl`), and instantiable class synthesis (`$cls`).
  - **Rule `R3-1` (Implicit Receiver):** Methods inside `$impl: <CacheType>` declare **no explicit `self` parameter**; fields are accessed via the implicit `$cslf` receiver (see [`struct,classes-and-functions.md`](struct,classes-and-functions.md)).
  - **Square-Bracket Arrays & Generics:** Inline rings/blocks use `Arr[dtype:size]`; generic cache types use `Type[K, V]`.
  - **Unified `$vmem` Tier Affinity:** General caches map across `$tier0_cache` (L1/L2), `$tier2_dram` (RAM), `$tier3_cxl`, `$tier4_zram`, and `$tier5_storage` (SQLite/NVMe files), while AI model state caches bind natively to `$tier1_vram` (GPU HBM/VRAM) with asynchronous tier offloading to `$tier2_dram`.
  - **Internal Anti-Dunder Rule (`$_..._$`, `$_`, `_$`):** Python's `func.__wrapped__` bypass hook maps strictly to `func.call_unwrapped(...)` / `func.$_wrapped_$` in user/class scope; Phase-0 `__cachee_*__` dunders are restricted exclusively to top-level engine configuration.
  - **Hyper-Async Execution Taxonomy:** In-RAM `COMPUTE` cache hits execute inline with zero waits; disk/network/GPU-DMA mutations expose `ASYNC` (`*_async` -> `$handle[T]` via `$intr`) and engine-owned `SYNC-GATE` slab/WAL barriers.

---

## Table of Contents

1. [Dual Caching Taxonomy: Function/Map Memoization vs. Generalized AI Model State Cache](#1-dual-caching-taxonomy-functionmap-memoization-vs-generalized-ai-model-state-cache)
2. [Standard Function Memoization & Policy Caching (`functools` & `cachetools` Parity)](#2-standard-function-memoization--policy-caching-functools--cachetools-parity)
3. [Persistent Disk, HTTP Interception & Async Distributed Caching (`diskcache`, `requests-cache`, `aiocache` Parity)](#3-persistent-disk-http-interception--async-distributed-caching-diskcache-requests-cache-aiocache-parity)
4. [Generalized AI Model State Caching (`ModelStateCache`, `CustomArchCacheBuilder` & Multi-Architecture Presets)](#4-generalized-ai-model-state-caching-modelstatecache-customarchcachebuilder--multi-architecture-presets)
5. [Prompt & Context State Caching Patterns and Mandatory Pitfall Guards](#5-prompt--context-state-caching-patterns-and-mandatory-pitfall-guards)

---

## 1. Dual Caching Taxonomy: Function/Map Memoization vs. Generalized AI Model State Cache

Vetra strictly separates two fundamentally distinct caching paradigms:

1. **General-Purpose Function & Map Caching (`functools`, `cachetools`, `diskcache`, `requests-cache`, `aiocache`):** Hash-table lookups mapping `(input_args_or_key) -> return_value` in RAM, local SQLite/files, HTTP session stores, Redis, or Memcached.
2. **Generalized AI Model State & Tensor-Sequence Caching (`ModelStateCache`, `CustomArchCacheBuilder`, `transformers.Cache`, `vLLM` PagedAttention, `llama.cpp` / `TensorRT-LLM`):** Extensible per-layer multi-slot tensor storage (`SlotSpec` + `LayerCacheSpec` supporting any tensor rank `1D`..`8D` and arbitrary sequence, compressed latent, fast-weight delta matrix, block-sparse centroid, recurrent SSM, encoder cross-modal, or diffusion skip states) inside `$tier1_vram` (GPU VRAM), avoiding $O(N^2)$ full-prefix recomputation on DeepSeek, Kimi Linear / MoBA, Mamba / RWKV, Transformers, and custom neural models alike.

### 1.1 Side-by-Side Comparison: General Hash Cache vs. Generalized AI Model State Cache

| Operation Concept | General Cache (`functools` / `cachetools` / `diskcache`) | Generalized Model State Cache (`ModelStateCache` / `transformers.Cache`) |
| :--- | :--- | :--- |
| **Data Stored** | Arbitrary hashable/serializable return values (`V`) | Arbitrary per-layer lists of floating-point or quantized (`FP8`/`INT8`/`INT4`/`NF4`) state tensors (`SlotSpec`) across ranks `1D`..`8D` |
| **Insert / Update Step** | `$@cache` auto-stores or `cache.set(k, v)` / `cache[k] = v` | `cache.update(new_states, layer_idx)` (`ConcatAxis`, `RingOverwrite`, `InPlaceStateTransition`, `DeltaRuleUpdate`, `LowRankLatentCompress`, `BlockSparseIndex`, `WriteOnceStatic`, `EmaAccumulate`) |
| **Size / Step Check** | `func.cache_info().currsize` or `cache.len()` | `cache.get_seq_length(layer_idx <- 0)` |
| **Partial Removal / Rollback** | `del cache[k]`, `cache.pop(k)`, or LRU/LFU/TTL eviction | `cache.crop(new_len)` (tail slice `SliceAxis`, recurrent snapshot `CheckpointRingRollback`, static `NoOpStatic`) or sliding-window eviction |
| **Full Wipe / Reset** | `func.cache_clear()` or `cache.clear()` | `cache.reset()` (`StaticCache` / recurrent zeroing) or re-instantiate `DynamicCache::new()` / `ModelStateCache` |
| **Primary `$vmem` Tier** | `$tier0_cache` / `$tier2_dram` / `$tier5_storage` | `$tier1_vram` (GPU HBM), `$tier2_dram` (`OffloadedCache`), `$tier5_storage` (checkpointed `.vmst` prompt state) |

---

## 2. Standard Function Memoization & Policy Caching (`functools` & `cachetools` Parity)

### 2.1 Built-In Function & Property Memoization (`functools` Parity)

* **`$@cache`** *(Python `@functools.cache`)*: Unbounded in-memory hash cache retaining all prior call results (`maxsize = None`). Recommended solely when unique inputs are small and bounded.
* **`$@lru_cache(maxsize <- 128, typed <- false)`** *(Python `@functools.lru_cache`)*: Least Recently Used bounded cache discarding oldest unaccessed entries upon reaching `maxsize`, preventing unbounded `$vmem` growth. When `typed = true`, distinct types (e.g., `3` vs `3.0`) map to separate cache entries.
* **`$@cached_property`**: Lazily computes a read-only property on `$cslf` once and stores the result on the instance field slot.
* **Hashability Contract (`Hashable` Trait):** Cached arguments MUST satisfy `Hashable` (strings, numbers, tuples allowed; mutable lists/dicts rejected unless converted via a custom key builder).

### 2.2 Canonical 8 Standard Caching Operations

| # | Operation | Vetra API Surface | Execution Class | Semantics |
| :-: | :--- | :--- | :---: | :--- |
| 1 | **Decorate / Memoize** | `$@cache`, `$@lru_cache(maxsize, typed)`, `$@cached_property`, `$@cached`, `$@cachedmethod`, `$@memoize` | Compile-time / `COMPUTE` | Wraps `$fn` or `$mtd` so first miss computes & stores `(args_key -> val)`. |
| 2 | **Get / Lookup** | `cache.get(key, default <- None)` or calling decorated `func(*args)` | `COMPUTE` | Probes key hash (`Cache Hit` returns cached value immediately; `Cache Miss` computes & inserts). |
| 3 | **Set / Put** | `cache.set(key, val, expire <- None)` or `cache[key] = val` | `COMPUTE` / `SYNC-GATE` (disk) | Explicitly inserts `(key, val)` with optional TTL expiration (`cachetools` / `diskcache`). |
| 4 | **Inspect Stats** | `func.cache_info() -> CacheInfo` | `COMPUTE` | Returns `CacheInfo { hits: uint64, misses: uint64, maxsize: Option[uint64], currsize: uint64 }`. |
| 5 | **Inspect Parameters** | `func.cache_parameters() -> CacheParameters` | `COMPUTE` | Returns `{ maxsize: Option[uint64], typed: bool }`. |
| 6 | **Bypass** | `func.call_unwrapped(*args, **kwargs)` *(or `$_wrapped_$`)* | `COMPUTE` | Invokes original underlying `$fn` directly without reading or updating cache (Vetra equivalent of Python `func.__wrapped__(*args)`). |
| 7 | **Delete / Evict** | `cache.delete(key)` / `cache.pop(key)` / `cache.popitem()` / `cache.expire(time <- None)` | `COMPUTE` | Removes a specific key, evicts next policy victim (`popitem`), or purges expired TTL items (`expire`). |
| 8 | **Clear / Reset** | `func.cache_clear()` or `cache.clear()` | `COMPUTE` / `SYNC-GATE` (disk) | Wipes all entries in `$vmem` RAM or disk store while resetting stats cleanly. |

### 2.3 Eviction Policy Containers & Custom Key Builders (`cachetools` Parity)

* **`LRUCache[K, V](maxsize)`**, **`LFUCache[K, V](maxsize)`**, **`TTLCache[K, V](maxsize, ttl)`**, **`TLRUCache[K, V](maxsize, ttu)`** (dynamic per-item expiration), **`FIFOCache[K, V](maxsize)`**, and **`RRCache[K, V](maxsize)`** (Random Replacement), all implementing `MutableMapping[K, V]` with `expire(time <- None)` and `popitem()`.
* **`$@cached(cache, key <- keys::hashkey, lock <- None, info <- false)`** & **`$@cachedmethod(cache_getter, key <- keys::methodkey, lock <- None)`** with `RLock` support.
* **Custom Key Builders (`$std::cache::keys`):** `keys::hashkey`, `keys::methodkey` *(ignores `$cslf` / `self`)*, `keys::typedkey`.

---

## 3. Persistent Disk, HTTP Interception & Async Distributed Caching (`diskcache`, `requests-cache`, `aiocache` Parity)

* **`diskcache` (`$std::cache::disk`):** `DiskCache(directory)` & sharded `FanoutCache(directory, shards <- 8)` over `$tier5_storage` SQLite + files; `set(key, val, expire, tag, read)`, `get(key, default, expire_time, tag)`, `$@memoize(name, typed, expire, tag)`, bulk `evict(tag)`, atomic `with cache.transact():` (`incr`/`decr`), `check()`, `cull()`, `stats(enable)`, `volume()`.
* **`requests-cache` (`$std::cache::http`):** `CachedSession(name, backend, expire_after)` (`sqlite`, `redis`, `mongodb`, `filesystem`, `memory`), `install_cache()` / `uninstall_cache()`, `with session.cache_disabled():`, per-call `expire_after` & `only_if_cached <- true`, response metadata (`from_cache`, `is_expired`, `created_at`, `expires`), selective invalidation `delete(urls, expired)`.
* **`aiocache` (`$std::cache::async_dist`):** `SimpleMemoryCache` (`Cache::MEMORY`), `RedisCache` (`Cache::REDIS`), `MemcachedCache` (`Cache::MEMCACHED`); pluggable serializers (`JsonSerializer`, `PickleSerializer`, `MsgPackSerializer`, `DcvbfSerializer`); `get_async`, `set_async`, `add_async`, `delete_async`, `multi_get_async`, `multi_set_async`, `exists_async`, `expire_async`, `increment_async`, `$@async_cached`, `$@multi_cached(keys_from_attr)`.

| Library Parity | Primary Storage | Key Operations Beyond `functools` |
| :--- | :--- | :--- |
| **`cachetools`** | RAM (`$tier2_dram` / Process Memory) | `TTLCache` / `LFUCache` / `TLRUCache` / `FIFOCache` / `RRCache`, `cache.expire()`, `cache.popitem()`, `$@cached`, `$@cachedmethod`, `keys.*` |
| **`diskcache`** | Local Disk (`$tier5_storage`: SQLite + Files) | `FanoutCache`, `cache.set(..., tag=...)`, `cache.evict(tag)`, `with cache.transact():`, `cache.cull()`, `check()`, `volume()`, `stats()`, `$@memoize` |
| **`requests-cache`** | SQLite, Redis, MongoDB, File, Memory | `CachedSession()`, `install_cache()`, `with session.cache_disabled():`, `resp.from_cache`, `is_expired`, `only_if_cached`, `delete(urls=..., expired=True)` |
| **`aiocache`** | Async RAM, Redis, Memcached | `await cache.multi_get()`, `await cache.multi_set()`, `add`, `exists`, `await cache.expire()`, `increment`, `$@async_cached`, `$@multi_cached` |

---

## 4. Generalized AI Model State Caching (`ModelStateCache`, `CustomArchCacheBuilder` & Multi-Architecture Presets)

Modern AI architectures vary widely in what state each layer carries across autoregressive or iterative steps — DeepSeek models compress past sequence context into low-rank latent embeddings + decoupled rotary vectors, Kimi models mix linear gated-delta recurrent state matrices + short conv buffers + Mixture-of-Block-Attention (`MoBA`) sparse block descriptors, Mamba/RWKV models maintain fixed recurrent states, Encoder-Decoder/VLM models keep static cross-modal projections, Diffusion/DiT models cache timestep skip activations, and standard Transformers maintain multi-projection sequence tensors.

### 4.1 Universal Schema (`SlotSpec`, `LayerCacheSpec`, `ModelStateCache`, `CustomArchCacheBuilder`)

* **`SlotSpec` & `LayerCacheSpec`:** Every layer registers an arbitrary list of named tensor slots (`slot_name`, `rank` 1..8, `shape_template: Arr[int64:8]`, `seq_axis: Option[int8]`, `SlotUpdateRule`, `SlotCropRule`, `PosEncodingKind`, `QuantSpec`, and `$vmem_tier`).
* **`SlotUpdateRule`:**
  - `ConcatAxis(axis)` — grows sequence dimension in-place or in paged blocks
  - `RingOverwrite` — fixed sliding window / attention-sink / causal conv buffer
  - `InPlaceStateTransition` — replaces fixed-shape recurrent state $h_t = f(h_{t-1}, x_t)$ (`Mamba`, `RWKV`, `RetNet`)
  - `DeltaRuleUpdate` — fast-weight gated delta matrix transition $S_t = \alpha_t S_{t-1}(I - \beta_t k_t k_t^\top) + \dots$ (`Kimi Linear` / `DeltaNet`)
  - `LowRankLatentCompress` — stores compressed joint latent state $c_t$ + positional vector (`DeepSeek MLA`)
  - `BlockSparseIndex` — routes & caches block centroids / top-$k$ selected memory blocks (`Kimi MoBA` / sparse attention)
  - `WriteOnceStatic` — encoder / conditioning states written once at prefill
  - `EmaAccumulate` — smoothed activation state across steps
  - `CustomHook` — arbitrary user-supplied `$lambda` transition function.
* **`SlotCropRule`:** `SliceAxis` (tail crop on sequence axis), `CheckpointRingRollback` (`StateCheckpointRing` snapshot restore for recurrent/linear/SSM layers during speculative decoding), `NoOpStatic`, `CustomHook`.
* **`CustomArchCacheBuilder` & `$trait: CustomLayerCacheState`:** Fluent builder and trait allowing arbitrary heterogeneous layer stacks (`layer_specs: $list[LayerCacheSpec]`) and user-supplied `on_update`, `on_crop`, `on_reorder`, `on_quantize`, and `on_offload` hooks.

### 4.2 Architecture Presets Across AI Model Families

| Architecture Family | Representative Models | Canonical Cache Container / Preset | Cached State Topology & `$vmem` Tier |
| :--- | :--- | :--- | :--- |
| **Low-Rank Latent Compression** | **DeepSeek-V2**, **DeepSeek-V3**, **DeepSeek-R1** | **`LatentStateCache`** | Compressed joint latent `c_latent` `(B, S, latent_rank)` (`NoneRecurrent`) + decoupled positional vector `rope_state` `(B, 1, S, rope_dim)` (`RoPE`) in `$tier1_vram`. |
| **Linear Delta Recurrent & Block-Sparse (`MoBA`)** | **Kimi Linear (`KDA`)**, **Kimi (`MoBA`)**, **Qwen3-Next**, **DeltaNet** | **`LinearDeltaStateCache`** & **`BlockSparseStateCache`** | Fast-weight recurrent matrix state `delta_matrix` `(B, H, D, D)` (`DeltaRuleUpdate`) + rolling short conv buffer `conv_buf` + block centroid index (`MoBA`) + optional `StateCheckpointRing`. |
| **Multi-Projection Sequence Models (`MHA`/`GQA`/`MQA`)** | LLaMA, Qwen, Mistral, HF `transformers.Cache` | `DynamicCache`, `StaticCache`, `QuantizedCache` (`FP8`/`INT8`/`INT4` via `Llama.cpp` / `TensorRT-LLM`), `OffloadedCache`, `SinkCache`, `SlidingWindowCache`, `PagedStateCache` (`vLLM` PagedAttention) | Per-layer state projection tuple/list in `$tier1_vram` (`use_cache <- true`, `past_state_tensors`), async VRAM $\leftrightarrow$ DRAM offload, and zero-fragmentation COW blocks. |
| **SSMs & Linear RNNs** | **Mamba**, **Mamba-2**, S4, **RWKV**, RetNet, Griffin, xLSTM | **`SsmRecurrentCache`** | Fixed-shape recurrent hidden state `ssm_h` `(B, H, D, d_state)` (`InPlaceStateTransition`) + rolling `conv_state` `(B, conv_dim, kernel - 1)` + `StateCheckpointRing` rollback. |
| **Hybrid Multi-Mechanism** | **Jamba**, **Zamba**, **Nemotron-H**, Kimi Hybrids | **`HeterogeneousHybridCache`** | Per-layer router combining arbitrary mixtures of latent, delta-recurrent, Mamba/SSM, full sequence, and sliding-window layers in one `ModelStateCache`. |
| **Encoder-Decoder & Multimodal VLMs** | T5, Whisper, Flamingo, LLaVA, Vision-Audio LLMs | **`CrossModalStateCache`** | Dynamic decoder state (`ConcatAxis`) paired with static encoder/vision/audio conditioning buffers (`WriteOnceStatic`, `NoOpStatic` on crop). |
| **Diffusion, Flow-Matching & DiT / U-Net** | Stable Diffusion XL/3, Flux, DiT (`DeepCache`) | **`DiffusionFeatureCache`** | Timestep-indexed skip/residual feature buffers (`unet_skip`) + static `CFG` conditioning tensors. |

### 4.3 Exhaustive 10-Operation Generalized Model State Interface

1. **Initialize / Pre-allocate:** `ModelStateCache::from_specs(...)`, `CustomArchCacheBuilder::build()`, `DynamicCache::new()`, `StaticCache::with_max_shape(...)`, `PagedStateCache::new(...)`.
2. **Prefill:** Initial parallel pass over prompt/context tokens with `use_cache <- true` populating initial layer state slots.
3. **Update / Step:** `cache.update(new_states: $list[Tensor], layer_idx)` or `cache.update_slot(layer_idx, slot_name, delta)`.
4. **Query Step / Sequence Length:** `cache.get_seq_length(layer_idx <- 0) -> uint64` returns active cached step/token position.
5. **Query Max Capacity:** `cache.get_max_cache_shape() -> Option[uint64]` returns static/sliding window bound.
6. **Crop / Rollback:** `cache.crop(max_length: int64)` (including negative offsets like `crop(-3)` for speculative draft rollback; slices sequence slots via `SliceAxis`, restores recurrent/delta matrices via `CheckpointRingRollback`, and leaves static encoder slots untouched).
7. **Beam Search Reorder:** `batch_repeat_interleave(repeats)`, `batch_select_indices(indices)`, `reorder_cache(beam_idx)` across all layer slots uniformly.
8. **Device Offload / Prefetch (`ASYNC`):** `offload_layer_async(layer_idx)`, `prefetch_layer_async(layer_idx)` between `$tier1_vram` and `$tier2_dram`.
9. **Quantize / Dequantize:** Per-slot `QuantSpec` (`FP8` / `INT8` / `INT4` / `NF4`) inside `QuantizedCache` or any `SlotSpec`.
10. **Reset & Legacy Tuple Conversion:** `cache.reset()`, `DynamicCache::from_legacy_cache(...)`, `cache.to_legacy_cache()`.

---

## 5. Prompt & Context State Caching Patterns and Mandatory Pitfall Guards

### 5.1 Three Canonical Production Patterns

1. **Pattern 1 — Prefix Caching Across Independent Queries:** Prefill a heavy system prompt / context (`prefix_len` tokens) ONCE into `prompt_cache: ModelStateCache`. For sequential queries, reset via `prompt_cache.crop(prefix_len)` (which slices sequence slots, restores recurrent/delta checkpoints, and keeps static encoder states intact) before passing full `input_ids`; for concurrent requests, fork via `prompt_cache.clone()` *(Python `copy.deepcopy(prompt_cache)`)* or COW `PagedStateCache` pages.
2. **Pattern 2 — Continuous Multi-Turn Dialogue / Streaming:** Keep growing the same `chat_cache` across turns (`conversation_ids = output_ids`); neither system instructions nor prior turns are recomputed (any uncached final generated token is computed automatically on the next turn).
3. **Pattern 3 — Persistent Disk State Save / Load (`$tier5_storage`):** Save prefilled `20,000+` token context states directly to disk (`DcvbfStateSerializer::save_state(&prompt_cache, "system_prompt_state.vmst")` or `torch::save` / `torch::load(..., map_location <- model.device, weights_only <- false)`) for instant cross-process warm starts.

### 5.2 Three Mandatory Pitfalls & Architecture-Aware Compiler/Runtime Guards

1. **Pitfall 1 — Token Boundary Merging (BPE Merge Protection):** Always terminate the cached prefix with a clean delimiter token (such as `\n` or `<|im_end|>\n`) so Byte-Pair Encoding (`BPE`) never merges prefix tail characters with user query start characters (`ERR_CACHE_BPE_BOUNDARY_MERGE`).
2. **Pitfall 2 — Concurrent In-Place Mutation Race:** Because autoregressive step updates mutate state caches in-place, Vetra forbids sharing one `&mut ModelStateCache` / `&mut DynamicCache` across threads concurrently; callers MUST use `prompt_cache.clone()` (`deepcopy`), COW `PagedStateCache`, or strictly serialized `.crop(prefix_len)` (`ERR_CACHE_CONCURRENT_MUTATION`).
3. **Pitfall 3 — Positional Encoding (RoPE) & Non-Reversible State Integrity:** Never middle-slice sequence tensors with `PosEncodingKind::RoPE` without explicit RoPE re-rotation (`ERR_CACHE_ROPE_SLICE_CORRUPTION`) — always crop strictly from the tail via `.crop(max_length)`; and for non-reversible recurrent models (`DeltaRuleUpdate`, `InPlaceStateTransition` on Kimi Linear / Mamba / RWKV), configure `checkpoint_stride > 0` so `StateCheckpointRing` guarantees exact `.crop()` rollback.



---

## Compressed Model-State Caches (add-only, 2026-11-20)

KV and recurrent-state caches follow [`../platform/vvm/19-compression-llm-weights-kv-and-neural-codec.md`](../platform/vvm/19-compression-llm-weights-kv-and-neural-codec.md) Section 8: per-layer, per-head segments; keys quantized per channel across a token group, values per token; a full-precision residual window and sink tokens; live recurrent state is never lossy-compressed; slicing and eviction of rotary-encoded sequences keep the pitfall rules of this document; shared prefixes are read-only `cl_scan` frames.
