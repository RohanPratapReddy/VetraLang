# STANDARD CACHING & AI MODEL-STATE CACHE LIBRARY SPECIFICATION (`std::cache` / `$std::cache`)

- **NOTE**: This master umbrella specification defines Vetra's **`std::cache`** (**`$std::cache`**) Standard Library — providing complete, hardware-accelerated native parity across **Python `functools` (`@cache`, `@lru_cache`, `@cached_property`)**, **`cachetools` (`TTLCache`, `TLRUCache`, `LFUCache`, `LRUCache`, `FIFOCache`, `RRCache`)**, **`diskcache` (`Cache`, `FanoutCache`)**, **`requests-cache` (`CachedSession`)**, **`aiocache` (`SimpleMemoryCache`, `RedisCache`, `MemcachedCache`)**, and **Architecture-Agnostic AI Model State Caching (`ModelStateCache`, `CustomArchCacheBuilder`, `DynamicCache`, `StaticCache`, `QuantizedCache`, `OffloadedCache`, `SinkCache`, `SlidingWindowCache`, `PagedStateCache`, DeepSeek Latent, Kimi Linear / MoBA, Mamba / RWKV SSM, Diffusion / DiT)** (grounded in [`cache.pdf`](../../../.dmp/.oth/.docs/cache.pdf) and generalized for every AI model family).
- **NOTE (merged document):** the former separate general-caching and model-state documents are sections 6 to 11 and 12 to 18 of this document.
- **NOTE (former Modular Package Split):**
  - **[`std-cache-library.md`](std-cache-library.md)** *(this document)*: Sub-namespace architecture (10 sub-namespaces), Hyper-Async execution rules, `CacheError` band (`E14600..E14699`), `CacheInfo` / `CacheParameters` structs, Side-by-Side Comparison Tables, `$stmac: "CacheEntryLifecycleFSM"`, and `$export` surface.
  - **sections 6 to 11 of this document**: Full `$struct` + `$impl` + `$cls` specs for `functools`, `cachetools`, `diskcache`, `requests-cache`, and `aiocache` (decorators, eviction policies, disk shards, HTTP interception, and async distributed backends).
  - **sections 12 to 18 of this document**: Full `$struct` + `$impl` + `$cls` specs for `ModelStateCache`, `CustomArchCacheBuilder`, `SlotSpec`, `LayerCacheSpec`, DeepSeek `LatentStateCache`, Kimi `LinearDeltaStateCache` & `BlockSparseStateCache` (`MoBA`), Mamba/RWKV `SsmRecurrentCache`, `HeterogeneousHybridCache`, `CrossModalStateCache`, `DiffusionFeatureCache`, HF `transformers.Cache` (`DynamicCache`/`StaticCache`/`QuantizedCache`/`OffloadedCache`/`SinkCache`/`SlidingWindowCache`), `vLLM`-style `PagedStateCache`, `FP8`/`INT8`/`INT4`/`NF4` quantized slabs, all 3 prompt/context caching patterns, and all 3 pitfall guards.
- **NOTE (Conventions & Engine):** Backed by `CacheEngine` ([`cache-engine.md`](../../engines/cache-engine.md)) and governed by [`caching-and-model-state-cache-conventions.md`](../../conventions/caching-and-model-state-cache-conventions.md). Uses Rule `R3-1` (implicit `$cslf` receiver in `$impl`), `$vmem` tier affinity (`$tier0_cache`..`$tier5_storage`), and v2 `$stmac`.

---

## 1. Sub-Namespace Architecture (`$std::cache`)

| Sub-Namespace | Responsibility | `$vmem` / Backend Target | Companion Spec |
| :--- | :--- | :--- | :--- |
| **`$std::cache::memo`** | `$@cache`, `$@lru_cache`, `$@cached_property`, `CacheInfo`, `CacheParameters`, `call_unwrapped` (`$_wrapped_$`) | `$tier0_cache` / `$tier2_dram` | sections 6 to 11 of this document |
| **`$std::cache::policy`** | `LRUCache`, `LFUCache`, `TTLCache`, `TLRUCache`, `FIFOCache`, `RRCache`, `$@cached`, `$@cachedmethod`, `expire`, `popitem` | `$tier2_dram` | sections 6 to 11 of this document |
| **`$std::cache::keys`** | `hashkey`, `methodkey`, `typedkey` custom key builders & `Hashable` enforcement | `$tier0_cache` / CPU regs | sections 6 to 11 of this document |
| **`$std::cache::disk`** | `DiskCache` (`Cache`), `FanoutCache(shards <- 8)`, `$@memoize`, `evict(tag)`, `transact()` (`incr`/`decr`), `cull`, `check`, `volume` | `$tier5_storage` (SQLite WAL + files) | sections 6 to 11 of this document |
| **`$std::cache::http`** | `CachedSession`, `install_cache`, `uninstall_cache`, `cache_disabled`, `only_if_cached`, `CachedResponseMeta`, `delete` | SQLite / Redis / MongoDB / File / Memory | sections 6 to 11 of this document |
| **`$std::cache::async_dist`** | `SimpleMemoryCache`, `RedisCache`, `MemcachedCache`, `multi_get_async`, `multi_set_async`, `$@async_cached`, `$@multi_cached` | Async RAM / Redis / Memcached | sections 6 to 11 of this document |
| **`$std::cache::serial`** | `JsonSerializer`, `PickleSerializer`, `MsgPackSerializer`, `DcvbfSerializer`, `DcvbfStateSerializer` | Wire / Disk bytes | sections 6 to 11 of this document |
| **`$std::cache::state`** | `ModelStateCache`, `CustomArchCacheBuilder`, `LayerCacheSpec`, `SlotSpec`, `DynamicCache`, `StaticCache`, `QuantizedCache`, `OffloadedCache`, `SinkCache`, `SlidingWindowCache`, `LatentStateCache`, `LinearDeltaStateCache`, `BlockSparseStateCache`, `SsmRecurrentCache`, `CrossModalStateCache`, `DiffusionFeatureCache`, `HeterogeneousHybridCache`, `step_with_model_state_cache` | `$tier1_vram` (VRAM) $\leftrightarrow$ `$tier2_dram` | sections 12 to 18 of this document |
| **`$std::cache::paged_state`** | `PagedStateCache` (`vLLM` PagedAttention virtual-memory tensor block table, COW prefix sharing) | `$tier1_vram` pages | sections 12 to 18 of this document |
| **`$std::cache::prompt`** | Pattern 1 Prefix Caching (`crop` / `clone`), Pattern 2 Continuous Multi-Turn Chat, Pattern 3 Disk State Persistence, Pitfall Guards | `$tier1_vram` / `$tier5_storage` | sections 12 to 18 of this document |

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

## 6. GENERAL, POLICY, DISK, HTTP AND DISTRIBUTED CACHING

- **NOTE**: Member #2 of the **`std::cache`** package ([`std-cache-library.md`](std-cache-library.md)). Defines complete `$struct` + `$impl` + `$cls` types, decorator APIs, key builders, persistence transactions, HTTP session interception, and non-blocking async distributed caches providing exhaustive parity with **Python `functools`**, **`cachetools`**, **`diskcache`**, **`requests-cache`**, and **`aiocache`** (per [`cache.pdf`](../../../.dmp/.oth/.docs/cache.pdf)).
- **NOTE**: Adheres strictly to Rule `R3-1` (implicit `$cslf` receiver in `$impl` methods), `COMPUTE` / `ASYNC` / `SYNC-GATE` taxonomy, and anti-dunder convention (`call_unwrapped` / `$_wrapped_$` mapping Python's `__wrapped__`).

---

## 6.0 Sub-table of contents

7. [Built-In Function & Property Memoization (`$std::cache::memo` — `functools` Parity)](#1-built-in-function--property-memoization-stdcachememo--functools-parity)
8. [Eviction & TTL Policy Containers + Key Builders (`$std::cache::policy`, `$std::cache::keys` — `cachetools` Parity)](#2-eviction--ttl-policy-containers--key-builders-stdcachepolicy-stdcachekeys--cachetools-parity)
9. [SQLite & File-Backed Persistent Caching (`$std::cache::disk` — `diskcache` Parity)](#3-sqlite--file-backed-persistent-caching-stdcachedisk--diskcache-parity)
10. [HTTP Response Session Caching (`$std::cache::http` — `requests-cache` Parity)](#4-http-response-session-caching-stdcachehttp--requests-cache-parity)
11. [Asyncio, Serializers & Distributed Caching (`$std::cache::async_dist`, `$std::cache::serial` — `aiocache` Parity)](#5-asyncio-serializers--distributed-caching-stdcacheasync_dist-stdcacheserial--aiocache-parity)

---

## 7. Built-In Function & Property Memoization (`$std::cache::memo` — `functools` Parity)

### 7.1 Decorators & Semantics

| Vetra Decorator | Python `functools` Equivalent | Eviction & Bounds | Hashability Requirement |
| :--- | :--- | :--- | :--- |
| **`$@cache`** | `@functools.cache` *(Python 3.9+)* | Unbounded in-memory hash map (`maxsize = None`). Best when unique input domain is small and known. | All parameters MUST implement `Hashable` (strings, numbers, tuples OK; mutable lists/dicts rejected). |
| **`$@lru_cache(maxsize <- 128, typed <- false)`** | `@functools.lru_cache` *(Python 3.2+)* | Bounded Least Recently Used (`maxsize = None` disables limit). `typed = true` caches distinct argument types separately (`3` != `3.0`). | All parameters MUST implement `Hashable`. |
| **`$@cached_property`** | `@functools.cached_property` | Lazy single-shot evaluation stored directly on `$cslf` instance field slot; subsequent reads run in $\Theta(1)$. | Bound to `$cslf` instance property. |

### 7.2 Memoized Function Control Surface (`MemoizedFn[F]`)

Every function decorated with `$@cache` or `$@lru_cache` synthesizes a wrapper exposing:
* **`call(*args, **kwargs)`** *(COMPUTE)*: Cache Hit -> returns stored value; Cache Miss -> executes wrapped function, inserts result (evicting LRU entry if `currsize == maxsize`), updates `hits`/`misses`.
* **`cache_info() -> CacheInfo`** *(COMPUTE)*: Returns `CacheInfo { hits, misses, maxsize, currsize }`.
* **`cache_parameters() -> CacheParameters`** *(COMPUTE)*: Returns `{ maxsize, typed }`.
* **`call_unwrapped(*args, **kwargs)`** *(alias `$_wrapped_$`, COMPUTE)*: Calls original underlying function directly bypassing cache lookup/insertion (Python `__wrapped__`).
* **`cache_clear()`** *(COMPUTE)*: Clears all cached entries and resets stats to zero.

```vetra
use std::cache::memo::{ cache, lru_cache };

# Unbounded cache
$@cache
$fn: "fibonacci"(uint64 n) -> uint64 {
    if (n < 2u64) { $ret n; }
    $ret fibonacci(n - 1u64) + fibonacci(n - 2u64);
}

# Bounded LRU cache (stores up to 256 recent calls)
$@lru_cache(maxsize <- 256u64)
$fn: "fetch_user_profile"(uint64 user_id) -> $dict[$str, Value] {
    $ret $dict { "id": user_id, "name": "Alice" };
}

# Inspect, bypass, or clear anytime
$var: CacheInfo info = fetch_user_profile.cache_info();
$var: $dict[$str, Value] live = fetch_user_profile.call_unwrapped(42u64);
fetch_user_profile.cache_clear();
```

---

## 8. Eviction & TTL Policy Containers + Key Builders (`$std::cache::policy`, `$std::cache::keys` — `cachetools` Parity)

### 8.1 Eviction Policy Containers (`$struct` + `$impl` + `$cls`)

All six `cachetools` containers implement `MutableMapping[K, V]` over `DsaSlabPool` in `$vmem.$tier2_dram`:

| Container Class | Constructor Signature | Eviction Rule & Complexity | Extra Policy Methods |
| :--- | :--- | :--- | :--- |
| **`LRUCache[K, V]`** | `LRUCache::new(maxsize: uint64)` | Least Recently Used via $\Theta(1)$ hash + doubly linked sentinel list (`move_to_front`). | `get(k, default)`, `set(k, v)`, `pop(k)`, `popitem() -> (K, V)`, `clear()`, `currsize()` |
| **`LFUCache[K, V]`** | `LFUCache::new(maxsize: uint64)` | Least Frequently Used via $\Theta(1)$ min-frequency bucket list. | `get`, `set`, `pop`, `popitem()` (evicts lowest frequency key), `clear()` |
| **`TTLCache[K, V]`** | `TTLCache::new(maxsize: uint64, ttl: float64, timer <- monotonic_sec)` | Time-To-Live expiration + LRU eviction when full. | **`expire(time <- None) -> $list[(K, V)]`** manually sweeps expired entries, `get`, `set`, `popitem()` |
| **`TLRUCache[K, V]`** | `TLRUCache::new(maxsize: uint64, ttu: fn(&K, &V, float64) -> float64, timer <- monotonic_sec)` | Dynamic per-item Time-To-Use expiration function + LRU tie-break. | `expire(time <- None)`, `popitem()`, `get`, `set` |
| **`FIFOCache[K, V]`** | `FIFOCache::new(maxsize: uint64)` | Strict insertion-order First-In, First-Out ring queue. | `get`, `set`, `pop`, `popitem()`, `clear()` |
| **`RRCache[K, V]`** | `RRCache::new(maxsize: uint64, choice <- prng_idx)` | Random Replacement on capacity overflow in $\Theta(1)$. | `get`, `set`, `pop`, `popitem()`, `clear()` |

```vetra
$struct: TTLCache($_ktype, $_vtype) {
    uint64 maxsize_cap;
    float64 ttl_sec;
    uint64 curr_entries;
    &$vmem.uint8 bucket_table_ptr;
    &$vmem.uint8 timing_wheel_ptr;
}

$impl: TTLCache {
    $static $fn: "new"(uint64 maxsize, float64 ttl) -> TTLCache[$_ktype, $_vtype];
    $mtd: "get"(&$_ktype key, Option[$_vtype] default <- None) -> Option[$_vtype];
    $mtd: "set"($_ktype key, $_vtype val) -> void;
    $mtd: "pop"(&$_ktype key) -> Result[$_vtype, CacheError];
    $mtd: "popitem"() -> Result[($_ktype, $_vtype), CacheError];
    $mtd: "expire"(Option[float64] now <- None) -> $list[($_ktype, $_vtype)];
    $mtd: "clear"() -> void;
    $mtd: "currsize"() -> uint64 { $ret $cslf.curr_entries; }
}

$cls: TTLCache(*args, **kwargs) {
    $struct: TTLCache($_ktype, $_vtype);
    $impl:   TTLCache;
}
```

### 8.2 Decorators & Custom Key Builders (`$std::cache::keys`)

* **`$@cached(cache: &mut CachePolicy, key <- keys::hashkey, lock <- None, info <- false)`**: Links a `$fn` to any policy cache instance with optional re-entrant `RLock` thread safety and `cache_info()` tracking.
* **`$@cachedmethod(cache_getter: fn(&C) -> &mut CachePolicy, key <- keys::methodkey, lock <- None)`**: Links a class method `$mtd` to a cache stored on an instance or class.
* **Custom Key Functions (`$std::cache::keys`):**
  - `keys::hashkey(*args, **kwargs)` — hashes all positional and keyword arguments.
  - `keys::methodkey(*args, **kwargs)` — ignores the implicit `$cslf` / `self` first argument so different class instances share cached results.
  - `keys::typedkey(*args, **kwargs)` — includes explicit dtype tags with values (mirrors `typed = true`).

```vetra
use std::cache::policy::{ TTLCache, cached };
use std::cache::keys::hashkey;
use std::sync::RLock;

$var: TTLCache[$str, ExchangeRate] ttl_cache <- TTLCache::new(maxsize <- 100u64, ttl <- 60.0f64);
$var: RLock lock <- RLock::new();

$@cached(cache <- ttl_cache, key <- hashkey, lock <- Some(lock), info <- true)
$fn: "get_exchange_rate"($str currency) -> ExchangeRate {
    $ret ExchangeRate { currency: currency, rate: 1.08f64 };
}

get_exchange_rate("EUR");
log(get_exchange_rate.cache_info());
ttl_cache.expire(); # Manually sweep expired keys
```

---

## 9. SQLite & File-Backed Persistent Caching (`$std::cache::disk` — `diskcache` Parity)

Backed by SQLite WAL + NVMe blob storage in `$vmem.$tier5_storage`, safe across threads, processes, and restarts:

* **Constructors:**
  - `DiskCache::open(directory: $str, size_limit <- 1073741824u64)` *(single SQLite store)*
  - `FanoutCache::open(directory: $str, shards <- 8u32)` *(hash-sharded database eliminating write-lock contention under heavy concurrency)*
* **Exhaustive Methods & Decorators:**

| Method / Decorator | Exec Class | Semantics |
| :--- | :---: | :--- |
| `set(key, val, expire <- None, tag <- None, read <- false) -> Result[bool, CacheError]` | `SYNC-GATE` / `ASYNC` | Stores entry persistently with optional TTL (`expire` sec), group invalidation `tag`, or streaming large-file handle (`read = true`). |
| `get(key, default <- None, expire_time <- false, tag <- false)` | `COMPUTE` / `ASYNC` | Retrieves cached value, plus optional tuple `(val, expires_at)` / `tag` metadata. |
| `$@cache.memoize(name <- None, typed <- false, expire <- None, tag <- None)` | Compile / `SYNC-GATE` | Decorates synchronous and async `$fn` / `$fn_async` so results persist on disk across runs. |
| `evict(tag: $str) -> uint64` | `SYNC-GATE` | Bulk-deletes all entries matching `tag` in a single atomic query and returns removed count. |
| `with cache.transact():` *(+ `incr(k, delta)`, `decr(k, delta)`)* | `SYNC-GATE` | Groups multiple reads/writes/atomic counter adjustments into an atomic SQLite transaction. |
| `check()`, `cull()`, `stats(enable <- true)`, `volume() -> uint64` | `COMPUTE` / `SYNC-GATE` | `volume()` returns disk bytes; `cull()` forces size-limit pruning; `check()` validates SQLite/file integrity; `stats()` reads hits/misses. |

```vetra
use std::cache::disk::DiskCache;

with DiskCache::open("./my_disk_cache") as cache {
    cache.set("user:42", $dict { "name": "Ada" }, expire <- 300.0f64, tag <- "profiles");
    with cache.transact() {
        cache.incr("login_count", delta <- 1I64);
    }
    $var: uint64 removed_count = cache.evict(tag <- "profiles");
}
```

---

## 10. HTTP Response Session Caching (`$std::cache::http` — `requests-cache` Parity)

* **`CachedSession(cache_name, backend <- "sqlite", expire_after <- 3600.0f64)`** (`sqlite`, `redis`, `mongodb`, `filesystem`, `memory`), plus global monkey-patch helpers **`install_cache(...)`** and **`uninstall_cache()`**.
* **Temporary Bypass & Per-Call Override:**
  - `with session.cache_disabled():` sends live HTTP requests without reading or writing cache.
  - Per-call `session.get(url, expire_after <- 120.0f64)` overrides session TTL; `only_if_cached <- true` strictly returns cached data without network I/O (`Err(ERR_CACHE_MISS_NETWORK_DISABLED)` on miss).
* **Response Metadata & Selective Invalidation:**
  - Every returned `CachedResponse` exposes `resp.from_cache: bool`, `resp.is_expired: bool`, `resp.created_at: Timestamp`, and `resp.expires: Option[Timestamp]`.
  - `session.cache.delete(urls <- [...], expired <- true)` purges specific URLs or all expired entries.

---

## 11. Asyncio, Serializers & Distributed Caching (`$std::cache::async_dist`, `$std::cache::serial` — `aiocache` Parity)

* **Backends (`CacheBackend` enum):** `SimpleMemoryCache` (`Cache::MEMORY`), `RedisCache` (`Cache::REDIS`), `MemcachedCache` (`Cache::MEMCACHED`).
* **Pluggable Serializers (`$std::cache::serial`):** `JsonSerializer`, `PickleSerializer`, `MsgPackSerializer`, `DcvbfSerializer` (native zero-copy binary serializer).
* **Coroutine Surface (`ASYNC` returning `$handle[Result[..., CacheError]]`):**
  - **CRUD:** `get_async(k)`, `set_async(k, v, ttl <- 60)`, `add_async(k, v)` *(insert-if-absent)*, `delete_async(k)`.
  - **Batching (Single RTT):** `multi_get_async(keys: &[$str])`, `multi_set_async(pairs: &[($str, V)], ttl <- 60)`.
  - **TTL & Atomics:** `exists_async(k)`, `expire_async(k, ttl)`, `increment_async(k, delta <- 1)`.
  - **Async Decorators:** `$@async_cached(ttl <- 60, cache <- Cache::MEMORY, serializer <- JsonSerializer::new())` and `$@multi_cached(keys_from_attr <- "ids")` (batches partial hits across list-ID async calls).

## 12. GENERALIZED AI MODEL STATE, PAGED MEMORY AND PROMPT CACHING

- **NOTE**: Member #3 of the **`std::cache`** package ([`std-cache-library.md`](std-cache-library.md)). Defines Vetra's **fully customizable, architecture-agnostic AI Model State Cache framework (`ModelStateCache` & `CustomArchCacheBuilder`)** supporting ANY AI model architecture — including **DeepSeek compressed latent states (`MLA` / `LatentStateCache`)**, **Kimi Linear (`KDA`) & Mixture-of-Block-Attention (`MoBA` / `LinearDeltaStateCache` & `BlockSparseStateCache`)**, **State Space Models & Linear RNNs (`Mamba` / `Mamba-2` / `S4` / `RWKV` / `RetNet` / `Griffin` / `xLSTM` via `SsmRecurrentCache`)**, **Encoder-Decoder & VLM cross-modal states (`CrossModalStateCache`)**, **Diffusion / Flow-Matching / DiT U-Net skip caches (`DiffusionFeatureCache` / `DeepCache`)**, **Heterogeneous Hybrids (`Jamba` / `Zamba` / `Nemotron-H` via `HeterogeneousHybridCache`)**, and **Hugging Face `transformers.Cache` (`DynamicCache`, `StaticCache`, `QuantizedCache`, `OffloadedCache`, `SinkCache`, `SlidingWindowCache`), `vLLM`-style `PagedStateCache` (`PagedAttention`), `Llama.cpp` / `TensorRT-LLM` `FP8`/`INT8`/`INT4` quantized caches**, all **10 generalized cache operations**, all **3 Prompt/State Caching patterns**, and all **3 Pitfall Guards**.
- **NOTE**: Zero assumptions are hardcoded about head counts, tensor rank, or what a layer stores (a layer can cache 1 compressed latent tensor, a recurrent matrix + conv ring, or N arbitrary user-defined tensors). Runs natively in `$vmem.$tier1_vram` with `ASYNC` DMA offload <-> `$tier2_dram` and persistent `$tier5_storage` snapshots, adhering strictly to Rule `R3-1` (implicit `$cslf` receiver in `$impl`).

---

## 12.0 Sub-table of contents

13. [Generalized AI Model State Architecture (`ModelStateCache` & `CustomArchCacheBuilder`)](#1-generalized-ai-model-state-architecture-modelstatecache--customarchcachebuilder)
14. [Built-In & Customizable Presets Across AI Model Families (DeepSeek, Kimi, SSM/RNN, Hybrid, Diffusion, Sequence Projections)](#2-built-in--customizable-presets-across-ai-model-families-deepseek-kimi-ssmrnn-hybrid-diffusion-sequence-projections)
15. [Autoregressive State-Cached Step $O(N^2) \to O(N)/O(1)$ & Hugging Face / `vLLM` / `llama.cpp` Specialization Classes](#3-autoregressive-state-cached-step-on2--ono1--hugging-face--vllm--llamacpp-specialization-classes)
16. [Exhaustive 10-Operation Generalized Model State Interface (`transformers.Cache` Parity)](#4-exhaustive-10-operation-generalized-model-state-interface-transformerscache-parity)
17. [Three Production Prompt & Context State Caching Patterns (Prefix, Multi-Turn Chat & Disk Save/Load)](#5-three-production-prompt--context-state-caching-patterns-prefix-multi-turn-chat--disk-saveload)
18. [Three Mandatory Prompt & State Caching Pitfalls + Architecture-Aware Guards](#6-three-mandatory-prompt--state-caching-pitfalls--architecture-aware-guards)

---

## 13. Generalized AI Model State Architecture (`ModelStateCache` & `CustomArchCacheBuilder`)

Different neural architectures store completely different intermediate representations across decoding or denoising steps:
* **DeepSeek-V2 / V3 / R1 (`MLA`):** Does NOT store standard unpacked projection matrices; instead caches a **single compressed low-rank latent vector** per token alongside a lightweight decoupled rotary positional vector.
* **Kimi Linear (`KDA`) & Kimi `MoBA`:** Combines **fast-weight gated-delta recurrent state matrices** ($S_t \in \mathbb{R}^{d \times d}$) and short causal convolution states with sparse block centroids for **Mixture-of-Block-Attention (`MoBA`)**.
* **Mamba / Mamba-2 / S4 / RWKV / RetNet / Griffin / xLSTM:** Stores fixed-size hidden recurrent tensors `ssm_h` + rolling convolutional history `conv_state` with $O(1)$ per-token memory.
* **Diffusion / DiT / U-Net (`DeepCache`):** Caches intermediate denoiser feature maps indexed by denoising timestep plus static Classifier-Free Guidance (`CFG`) conditioning projections.
* **Custom Research Architectures:** Any user-defined layer stack with `1..M` named slots per layer of any rank `1D`..`8D`.

### 13.1 Schema Enums, `SlotSpec`, `LayerCacheSpec` & `$trait: CustomLayerCacheState`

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

### 13.2 Core `ModelStateCache` & Fluent `CustomArchCacheBuilder`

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

## 14. Built-In & Customizable Presets Across AI Model Families (DeepSeek, Kimi, SSM/RNN, Hybrid, Diffusion, Sequence Projections)

| Architecture Family | Representative Models | Canonical Container / Preset | State Slot Topology & Rules |
| :--- | :--- | :--- | :--- |
| **Low-Rank Latent Compression (`MLA`)** | **DeepSeek-V2**, **DeepSeek-V3**, **DeepSeek-R1** | **`LatentStateCache`** | Caches compressed joint latent slot `c_latent` `(B, S, latent_rank)` (`LowRankLatentCompress`, `NoneRecurrent`) + decoupled positional slot `rope_state` `(B, 1, S, rope_dim)` (`RoPE`), slashing VRAM usage up to $93\%$. |
| **Linear Delta Recurrent & Block-Sparse (`MoBA`)** | **Kimi Linear (`KDA`)**, **Kimi (`MoBA`)**, **Qwen3-Next**, **DeltaNet** | **`LinearDeltaStateCache`**, **`BlockSparseStateCache`** | Fast-weight gated delta matrix `delta_matrix` `(B, H, D, D)` (`DeltaRuleUpdate`) + rolling short `conv_buf` + block centroid router (`BlockSparseIndex` for Mixture-of-Block-Attention `MoBA`) + `StateCheckpointRing` rollback. |
| **SSMs & Linear RNNs** | **Mamba**, **Mamba-2**, S4, **RWKV**, RetNet, Griffin, xLSTM | **`SsmRecurrentCache`** | Fixed-size recurrent hidden tensor `ssm_h` `(B, H, D, d_state)` (`InPlaceStateTransition`) + rolling `conv_state` `(B, conv_dim, kernel - 1)` (`RingOverwrite`) + `StateCheckpointRing`. |
| **Multi-Projection Sequence Models** | LLaMA, Qwen, Mistral (`MHA` / `GQA` / `MQA`, HF `transformers.Cache`) | `DynamicCache`, `StaticCache`, `QuantizedCache`, `OffloadedCache`, `SinkCache`, `SlidingWindowCache`, `PagedStateCache` | Variable-arity sequence projection list per layer (`ConcatAxis(2)` / `SliceAxis(2)`), supporting `FP8`/`INT8`/`INT4` quant and virtual-memory block tables. |
| **Hybrid Mixed-Mechanism** | **Jamba**, **Zamba**, **Nemotron-H**, Kimi Hybrids | **`HeterogeneousHybridCache`** | Combines arbitrary mixtures of latent, linear-delta, block-sparse, Mamba SSM, and sliding-window layers inside one unified `ModelStateCache`. |
| **Encoder-Decoder & Multimodal VLMs** | T5, Whisper, Flamingo, LLaVA, Vision-Audio LLMs | **`CrossModalStateCache`** | Dynamic decoder sequence/recurrent state paired with static encoder/image/audio conditioning slots (`WriteOnceStatic`, `NoOpStatic` on crop). |
| **Diffusion, Flow & DiT / U-Net** | Stable Diffusion XL/3, Flux, DiT (`DeepCache`) | **`DiffusionFeatureCache`** | Timestep-indexed skip/feature tensors (`unet_skip`) + static Classifier-Free Guidance (`CFG`) conditioning state. |

### 14.1 Worked Example: Defining a Custom DeepSeek Latent + Kimi Linear-Delta + Vision Cross-Modal Cache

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

## 15. Autoregressive State-Cached Step $O(N^2) \to O(N)/O(1)$ & Hugging Face / `vLLM` / `llama.cpp` Specialization Classes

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

### 15.1 Built-In Concrete Cache Specializations (`transformers.Cache`, `vLLM`, `llama.cpp` / `TensorRT-LLM`)

| Concrete Container | Ecosystem Parity | Backing `$vmem` Tier & Layout | Benefit |
| :--- | :--- | :--- | :--- |
| **`DynamicCache`** | HF `transformers.DynamicCache` | Growable per-layer dynamic state lists in `$tier1_vram` (`use_cache <- true`) | Flexible dynamic-length decoding and prompt prefix caching. |
| **`StaticCache`** | HF `transformers.StaticCache` | Pre-allocated fixed-shape slab `[L, B, ...]` in `$tier1_vram` | Zero dynamic allocation for CUDA Graphs / `torch.compile` / Vetra JIT compilation. |
| **`QuantizedCache`** | HF + **`Llama.cpp` / `TensorRT-LLM`** | Quantizes appended tensor states on-the-fly (`FP8`, `INT8`, `INT4`, `NF4`), dequantizing during step computation | Fits massive context windows ($128\text{K}$–$1\text{M}$+) on consumer GPUs ($2\text{–}4\times$ compression). |
| **`OffloadedCache`** | HF `OffloadedCache` | Active layers in `$tier1_vram`, inactive layers resident in `$tier2_dram` via async DMA prefetch | Inference beyond single-GPU VRAM bounds. |
| **`SinkCache` & `SlidingWindowCache`** | HF / StreamingLLM / Mistral | Keeps fixed sink tokens + rolling cyclic window bounded by `get_max_cache_shape()` | Constant VRAM for infinite streaming generation. |
| **`PagedStateCache`** | **`vLLM` PagedAttention** | Splits any growable state tensor slot into fixed non-contiguous `$vmem.$tier1_vram` virtual pages (`Arr[uint32]` block table) | Eliminates VRAM fragmentation and enables zero-copy Copy-on-Write (`COW`) prefix sharing across concurrent requests. |

---

## 16. Exhaustive 10-Operation Generalized Model State Interface (`transformers.Cache` Parity)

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

## 17. Three Production Prompt & Context State Caching Patterns (Prefix, Multi-Turn Chat & Disk Save/Load)

1. **Pattern 1 — Prefix Caching Across Independent Queries (`crop(prefix_len)` & `clone()`/`deepcopy`):** Prefill a heavy system prompt / reference document (`prefix_len` tokens) ONCE into `prompt_cache: ModelStateCache`. For sequential requests, reset in $O(1)$ via `prompt_cache.crop(prefix_len)` (slices sequence/latent slots, restores SSM/linear-delta checkpoints if present, preserves encoder cross-modal slots) and pass full `input_ids`; for concurrent worker requests, fork via `prompt_cache.clone()` (`copy.deepcopy`) or COW `PagedStateCache` blocks.
2. **Pattern 2 — Continuous Multi-Turn Chat (Appending Every Turn):** Reuse the same growing `chat_cache` across turns (`conversation_ids = output_ids`) so neither system instructions nor prior dialogue turns are recomputed (any final emitted token not yet committed into state is computed automatically on the next turn).
3. **Pattern 3 — Saving & Loading Precomputed State to Disk (`$tier5_storage`):** Persist massive prefilled context states (`20,000+` tokens) directly to disk (`DcvbfStateSerializer::save_state(&prompt_cache, "system_prompt_state.vmst")` or `torch::save` / `torch::load(..., map_location <- model.device, weights_only <- false)`) so warm caches survive process restarts.

---

## 18. Three Mandatory Prompt & State Caching Pitfalls + Architecture-Aware Guards

1. **Token Boundary Merging (BPE Merge Protection):** Always terminate cached prefixes with an explicit clean delimiter (`\n` or `<|im_end|>\n`) so Byte-Pair Encoding (`BPE`) does not merge the last prefix character with the first query character (`ERR_CACHE_BPE_BOUNDARY_MERGE`).
2. **In-Place Mutation Concurrency:** Because decoding mutates state caches in-place, Vetra forbids sharing one `&mut ModelStateCache` / `&mut DynamicCache` concurrently across request threads (`ERR_CACHE_CONCURRENT_MUTATION`); use `clone()` (`deepcopy`) or COW `PagedStateCache` blocks.
3. **RoPE Positional Embeddings & Non-Reversible State Integrity:** Never middle-slice sequence slots carrying `PosEncodingKind::RoPE` without explicit RoPE re-rotation (`ERR_CACHE_ROPE_SLICE_CORRUPTION`) — always crop strictly from the tail via `.crop(max_length)`; for recurrent/linear-delta layers (`DeltaRuleUpdate`, `InPlaceStateTransition` on Kimi Linear, Mamba, RWKV), set `checkpoint_stride > 0` so `StateCheckpointRing` preserves exact rollback states.

## Value container mapping
The module's storage values map onto the unified value container (part `cache_container` of the library):

* cache entry (key, value, ttl, expiry, hits, created): struct record; key and value byte runs, metadata uint scalars; functions `cache_entry_to_container`, `cache_entry_from_container`.
* cache entry with tensor value: struct record; tensor segment (domain 0 element, rank, dims); functions `cache_entry_tensor_to_container`, `cache_entry_tensor_from_container`.
* Kv snapshot (all used slots as one record): struct record; uint key, int value, expiry float64 bit pattern as uint, uint tag; functions `cache_kv_to_container`, `cache_kv_from_container`.
* ModelState snapshot: struct record; scalars plus 64 bit uint runs (counters, no tensors in this model); functions `cache_model_state_to_container`, `cache_model_state_from_container`.

Not done: Memo, Policy, Lazy snapshots; disk backend files (the DiskCache sqlite file stays external); real KV tensors (ModelState has none, so tensors appear only in the entry form); engine owned entry layout is this record. Float data is passed as bit patterns; the container refuses non canonical NaN.
