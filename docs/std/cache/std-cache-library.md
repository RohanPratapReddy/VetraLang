# STANDARD CACHING & AI MODEL-STATE CACHE LIBRARY SPECIFICATION (`std::cache` / `$std::cache`)

- **NOTE**: This master umbrella specification defines Vetra's **`std::cache`** (**`$std::cache`**) Standard Library — providing complete, hardware-accelerated native parity across **Python `functools` (`@cache`, `@lru_cache`, `@cached_property`)**, **`cachetools` (`TTLCache`, `TLRUCache`, `LFUCache`, `LRUCache`, `FIFOCache`, `RRCache`)**, **`diskcache` (`Cache`, `FanoutCache`)**, **`requests-cache` (`CachedSession`)**, **`aiocache` (`SimpleMemoryCache`, `RedisCache`, `MemcachedCache`)**, and **Architecture-Agnostic AI Model State Caching (`ModelStateCache`, `CustomArchCacheBuilder`, `DynamicCache`, `StaticCache`, `QuantizedCache`, `OffloadedCache`, `SinkCache`, `SlidingWindowCache`, `PagedStateCache`, DeepSeek Latent, Kimi Linear / MoBA, Mamba / RWKV SSM, Diffusion / DiT)** (grounded in [`cache.pdf`](../../../.dmp/.oth/cache.pdf) and generalized for every AI model family).
- **NOTE (Modular Package Split):**
  - **[`std-cache-library.md`](std-cache-library.md)** *(this document)*: Sub-namespace architecture (10 sub-namespaces), Hyper-Async execution rules, `CacheError` band (`E14600..E14699`), `CacheInfo` / `CacheParameters` structs, Side-by-Side Comparison Tables, `$stmac: "CacheEntryLifecycleFSM"`, and `$export` surface.
  - **[`std-cache-general-and-distributed-library.md`](std-cache-general-and-distributed-library.md)**: Full `$struct` + `$impl` + `$cls` specs for `functools`, `cachetools`, `diskcache`, `requests-cache`, and `aiocache` (decorators, eviction policies, disk shards, HTTP interception, and async distributed backends).
  - **[`std-cache-model-state-and-prompt-library.md`](std-cache-model-state-and-prompt-library.md)**: Full `$struct` + `$impl` + `$cls` specs for `ModelStateCache`, `CustomArchCacheBuilder`, `SlotSpec`, `LayerCacheSpec`, DeepSeek `LatentStateCache`, Kimi `LinearDeltaStateCache` & `BlockSparseStateCache` (`MoBA`), Mamba/RWKV `SsmRecurrentCache`, `HeterogeneousHybridCache`, `CrossModalStateCache`, `DiffusionFeatureCache`, HF `transformers.Cache` (`DynamicCache`/`StaticCache`/`QuantizedCache`/`OffloadedCache`/`SinkCache`/`SlidingWindowCache`), `vLLM`-style `PagedStateCache`, `FP8`/`INT8`/`INT4`/`NF4` quantized slabs, all 3 prompt/context caching patterns, and all 3 pitfall guards.
- **NOTE (Conventions & Engine):** Backed by `CacheEngine` ([`cache-engine.md`](../../engines/cache-engine.md)) and governed by [`caching-and-model-state-cache-conventions.md`](../../conventions/caching-and-model-state-cache-conventions.md). Uses Rule `R3-1` (implicit `$cslf` receiver in `$impl`), `$vmem` tier affinity (`$tier0_cache`..`$tier5_storage`), and v2 `$stmac`.

---

## 1. Sub-Namespace Architecture (`$std::cache`)

| Sub-Namespace | Responsibility | `$vmem` / Backend Target | Companion Spec |
| :--- | :--- | :--- | :--- |
| **`$std::cache::memo`** | `$@cache`, `$@lru_cache`, `$@cached_property`, `CacheInfo`, `CacheParameters`, `call_unwrapped` (`$_wrapped_$`) | `$tier0_cache` / `$tier2_dram` | [`std-cache-general-and-distributed-library.md`](std-cache-general-and-distributed-library.md) |
| **`$std::cache::policy`** | `LRUCache`, `LFUCache`, `TTLCache`, `TLRUCache`, `FIFOCache`, `RRCache`, `$@cached`, `$@cachedmethod`, `expire`, `popitem` | `$tier2_dram` | [`std-cache-general-and-distributed-library.md`](std-cache-general-and-distributed-library.md) |
| **`$std::cache::keys`** | `hashkey`, `methodkey`, `typedkey` custom key builders & `Hashable` enforcement | `$tier0_cache` / CPU regs | [`std-cache-general-and-distributed-library.md`](std-cache-general-and-distributed-library.md) |
| **`$std::cache::disk`** | `DiskCache` (`Cache`), `FanoutCache(shards <- 8)`, `$@memoize`, `evict(tag)`, `transact()` (`incr`/`decr`), `cull`, `check`, `volume` | `$tier5_storage` (SQLite WAL + files) | [`std-cache-general-and-distributed-library.md`](std-cache-general-and-distributed-library.md) |
| **`$std::cache::http`** | `CachedSession`, `install_cache`, `uninstall_cache`, `cache_disabled`, `only_if_cached`, `CachedResponseMeta`, `delete` | SQLite / Redis / MongoDB / File / Memory | [`std-cache-general-and-distributed-library.md`](std-cache-general-and-distributed-library.md) |
| **`$std::cache::async_dist`** | `SimpleMemoryCache`, `RedisCache`, `MemcachedCache`, `multi_get_async`, `multi_set_async`, `$@async_cached`, `$@multi_cached` | Async RAM / Redis / Memcached | [`std-cache-general-and-distributed-library.md`](std-cache-general-and-distributed-library.md) |
| **`$std::cache::serial`** | `JsonSerializer`, `PickleSerializer`, `MsgPackSerializer`, `DcvbfSerializer`, `DcvbfStateSerializer` | Wire / Disk bytes | [`std-cache-general-and-distributed-library.md`](std-cache-general-and-distributed-library.md) |
| **`$std::cache::state`** | `ModelStateCache`, `CustomArchCacheBuilder`, `LayerCacheSpec`, `SlotSpec`, `DynamicCache`, `StaticCache`, `QuantizedCache`, `OffloadedCache`, `SinkCache`, `SlidingWindowCache`, `LatentStateCache`, `LinearDeltaStateCache`, `BlockSparseStateCache`, `SsmRecurrentCache`, `CrossModalStateCache`, `DiffusionFeatureCache`, `HeterogeneousHybridCache`, `step_with_model_state_cache` | `$tier1_vram` (VRAM) $\leftrightarrow$ `$tier2_dram` | [`std-cache-model-state-and-prompt-library.md`](std-cache-model-state-and-prompt-library.md) |
| **`$std::cache::paged_state`** | `PagedStateCache` (`vLLM` PagedAttention virtual-memory tensor block table, COW prefix sharing) | `$tier1_vram` pages | [`std-cache-model-state-and-prompt-library.md`](std-cache-model-state-and-prompt-library.md) |
| **`$std::cache::prompt`** | Pattern 1 Prefix Caching (`crop` / `clone`), Pattern 2 Continuous Multi-Turn Chat, Pattern 3 Disk State Persistence, Pitfall Guards | `$tier1_vram` / `$tier5_storage` | [`std-cache-model-state-and-prompt-library.md`](std-cache-model-state-and-prompt-library.md) |

---

## 2. Hyper-Async Execution Model, Metadata Structs & `CacheError` (`E14600..E14699`)

### 2.1 Execution Class Matrix

| Class | Operations Covered | Semantics |
| :--- | :--- | :--- |
| **`COMPUTE`** | All in-memory hits/inserts (`$@cache`, `$@lru_cache`, `cachetools` policy lookups/evictions, `cache_info`, `cache_clear`, `ModelStateCache.update_slot`, `DynamicCache.update`, `crop`, `reset`, `get_seq_length`) | Inline zero-wait execution on calling routine / GPU kernel stream. |
| **`ASYNC`** | `aiocache` network/coroutine methods (`get_async`, `set_async`, `multi_get_async`, `multi_set_async`, `$@async_cached`), `OffloadedCache` (`offload_layer_async`, `prefetch_layer_async`), disk state `save_state_async` / `load_state_async`, `FanoutCache` large blob read streaming | Returns `$handle[Result[T, CacheError]]`; resumes via `$intr` / `$intr_cycle`. |
| **`SYNC-GATE`** | Engine-owned SQLite WAL `transact()` durability fence (`diskcache`), HTTP session backend flush, and `$tier1_vram` `StaticCache` / `PagedStateCache` initial page-table commit | Owned exclusively by `CacheEngine` / `$vmem`. |

### 2.2 Standard Diagnostics & Error Band

```vetra
$struct: CacheInfo {
    uint64         hits;
    uint64         misses;
    Option[uint64] maxsize;          # None for unbounded @cache
    uint64         currsize;
}

$impl: CacheInfo {
    $mtd: "hit_rate"() -> float64 {
        $var: uint64 total = $cslf.hits + $cslf.misses;
        $ret total == 0u64 ? 0.0f64 : (($cslf.hits $as float64) / (total $as float64));
    }
}

$cls: CacheInfo(*args, **kwargs) {
    $struct: CacheInfo;
    $impl:   CacheInfo;
}

$struct: CacheParameters {
    Option[uint64] maxsize;
    bool           typed;
}

@error_band("E14600..E14699")
$enum: CacheError : uint32 {
    ERR_CACHE_MISS                     <- 14600u32,
    ERR_CACHE_UNHASHABLE_KEY           <- 14601u32, # List/Dict passed where Hashable required
    ERR_CACHE_MISS_NETWORK_DISABLED    <- 14602u32, # requests-cache only_if_cached=True miss
    ERR_CACHE_EMPTY_POPITEM            <- 14603u32, # popitem() on empty cachetools container
    ERR_CACHE_STATIC_CAPACITY_EXCEEDED <- 14604u32, # seq_len exceeds StaticCache max_cache_shape
    ERR_CACHE_BPE_BOUNDARY_MERGE       <- 14605u32, # Prompt missing trailing \n or <|im_end|>\n delimiter
    ERR_CACHE_ROPE_SLICE_CORRUPTION    <- 14606u32, # Unsafe middle slice attempted on RoPE state tensor
    ERR_CACHE_CONCURRENT_MUTATION      <- 14607u32, # Shared ModelStateCache mutated in-place across threads
    ERR_CACHE_BACKEND_TIMEOUT          <- 14608u32, # Redis/Memcached/SQLite/DMA timeout
    ERR_CACHE_SERIALIZATION_FAILED     <- 14609u32, # Json/Pickle/MsgPack/DCVBF encode/decode failure
    ERR_CACHE_DISK_INTEGRITY           <- 14610u32, # diskcache check() integrity or I/O error
    ERR_CACHE_QUANT_UNSUPPORTED        <- 14611u32  # Unsupported state quantization bitwidth/axis
}
```

---

## 3. Unified Comparison Tables (From `cache.pdf` + Generalized AI Architecture Parity)

### 3.1 Function/Map Caching Libraries vs. Generalized AI Model State Caches

| Operation Concept | Python Library Cache (`functools` / `diskcache`) | Generalized Model State Cache (`ModelStateCache` / `transformers.Cache`) |
| :--- | :--- | :--- |
| **Data Stored** | Arbitrary return values | Per-layer arbitrary tensor slots (`1D`..`8D` floating-point or quantized `FP8`/`INT8`/`INT4`/`NF4`) |
| **Insert / Append** | `$@cache` auto-stores or `cache[k] = v` | `cache.update(new_states, layer_idx)` or `cache.update_slot(layer_idx, slot, delta)` |
| **Size / Step Check** | `func.cache_info().currsize` | `cache.get_seq_length(layer_idx <- 0)` |
| **Partial Removal / Rollback** | `del cache[k]` or LRU eviction | `cache.crop(new_len)` (tail slice or `CheckpointRingRollback`) or sliding-window eviction |
| **Full Wipe** | `func.cache_clear()` | `cache.reset()` (`StaticCache` / recurrent zeroing) or re-instantiate `DynamicCache()` / `ModelStateCache` |

### 3.2 General-Purpose Ecosystem Comparison Matrix

| Library | Primary Storage | Key Operations Beyond `functools` |
| :--- | :--- | :--- |
| **`cachetools`** | RAM (Process Memory / `$tier2_dram`) | `TTLCache` / `LFUCache` init, `cache.expire()`, `cache.popitem()`, `$@cachedmethod` |
| **`diskcache`** | Local Disk (`$tier5_storage`: SQLite + Files) | `cache.set(..., tag=...)`, `cache.evict(tag)`, `with cache.transact():`, `cache.cull()` |
| **`requests-cache`** | SQLite, Redis, File, Memory | `CachedSession()`, `with session.cache_disabled():`, `resp.from_cache`, `delete(urls=...)` |
| **`aiocache`** | Async RAM, Redis, Memcached | `await cache.multi_get()`, `await cache.multi_set()`, `await cache.expire()`, `$@multi_cached` |

---

## 4. Formal Cache Entry Lifecycle State Machine (`$stmac`)

```vetra
$stmac: "CacheEntryLifecycleFSM" {

    $state:: $struct: {
        $state_cold_miss {
            uint64 lookup_epoch;
        }
        $state_warm_hit {
            uint64 hit_counter;
            float64 expires_at_sec;       # Inf if non-TTL
        }
        $state_stale_or_expired {
            float64 expired_at_sec;
        }
        $state_evicted_or_cleared {
            uint8  reason_code;           # 0=LRU/LFU/FIFO/RR, 1=TTL, 2=TagEvict, 3=Crop, 4=Clear
        }
        $state_bypassed {
            bool is_network_live;
        }
    };

    $stdef: $n = 5;

    $stvar: {
        uint64 total_hits;
        uint64 total_misses;
        bool   ttl_enabled;
    }

    $stmtd: {
        $mtd: is_expired(now_sec: float64) -> bool {
            $ret $cslf.ttl_enabled && now_sec >= $state_warm_hit.expires_at_sec;
        }
    }

    $stev: {
        ev_store_value(ttl_sec: float64);
        ev_probe(now_sec: float64);
        ev_ttl_sweep;
        ev_evict_policy;
        ev_bypass_call(live: bool);
        ev_clear_all;
    }

    $stinit: $state_cold_miss;
    $stend:  $state_evicted_or_cleared;

    $stgph: {
        $state_cold_miss  -> $state_warm_hit           on ev_store_value;
        $state_warm_hit   -> $state_stale_or_expired   on ev_probe if ($cslf.is_expired(now_sec));
        $state_warm_hit   -> $state_warm_hit           on ev_probe else;
        $state_warm_hit   -> $state_evicted_or_cleared on ev_evict_policy;
        $state_stale_or_expired -> $state_evicted_or_cleared on ev_ttl_sweep;
        $state_cold_miss  -> $state_bypassed           on ev_bypass_call;
        $state_warm_hit   -> $state_bypassed           on ev_bypass_call;
        *                 -> $state_evicted_or_cleared on ev_clear_all;
        *                 -> *                         on ev_clear_all;
    }

    $sterr: { on_invalid_event: error(14600u32); }
}
```

---

## 5. Export Declarations (`$export`)

```vetra
$export namespace "$std::cache" {
    $export: memo, policy, keys, disk, http, async_dist, serial, state, paged_state, prompt;
    $export: cache, lru_cache, cached_property, cached, cachedmethod, memoize, async_cached, multi_cached;
    $export: CacheInfo, CacheParameters, CacheError;
    $export: LRUCache, LFUCache, TTLCache, TLRUCache, FIFOCache, RRCache;
    $export: DiskCache, FanoutCache, CachedSession;
    $export: SimpleMemoryCache, RedisCache, MemcachedCache;
    $export: ModelStateCache, CustomArchCacheBuilder, LayerCacheSpec, SlotSpec, SlotUpdateRule, SlotCropRule;
    $export: DynamicCache, StaticCache, QuantizedCache, OffloadedCache, SinkCache, SlidingWindowCache, PagedStateCache;
    $export: LatentStateCache, LinearDeltaStateCache, BlockSparseStateCache, SsmRecurrentCache, CrossModalStateCache, DiffusionFeatureCache, HeterogeneousHybridCache;
    $export: step_with_model_state_cache;
}
```
