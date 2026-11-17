# STANDARD `std::cache` GENERAL, POLICY, DISK, HTTP & DISTRIBUTED CACHING LIBRARY SPECIFICATION

- **NOTE**: Member #2 of the **`std::cache`** package ([`std-cache-library.md`](std-cache-library.md)). Defines complete `$struct` + `$impl` + `$cls` types, decorator APIs, key builders, persistence transactions, HTTP session interception, and non-blocking async distributed caches providing exhaustive parity with **Python `functools`**, **`cachetools`**, **`diskcache`**, **`requests-cache`**, and **`aiocache`** (per [`cache.pdf`](../../../.dmp/.oth/cache.pdf)).
- **NOTE**: Adheres strictly to Rule `R3-1` (implicit `$cslf` receiver in `$impl` methods), `COMPUTE` / `ASYNC` / `SYNC-GATE` taxonomy, and anti-dunder convention (`call_unwrapped` / `$_wrapped_$` mapping Python's `__wrapped__`).

---

## Table of Contents

1. [Built-In Function & Property Memoization (`$std::cache::memo` — `functools` Parity)](#1-built-in-function--property-memoization-stdcachememo--functools-parity)
2. [Eviction & TTL Policy Containers + Key Builders (`$std::cache::policy`, `$std::cache::keys` — `cachetools` Parity)](#2-eviction--ttl-policy-containers--key-builders-stdcachepolicy-stdcachekeys--cachetools-parity)
3. [SQLite & File-Backed Persistent Caching (`$std::cache::disk` — `diskcache` Parity)](#3-sqlite--file-backed-persistent-caching-stdcachedisk--diskcache-parity)
4. [HTTP Response Session Caching (`$std::cache::http` — `requests-cache` Parity)](#4-http-response-session-caching-stdcachehttp--requests-cache-parity)
5. [Asyncio, Serializers & Distributed Caching (`$std::cache::async_dist`, `$std::cache::serial` — `aiocache` Parity)](#5-asyncio-serializers--distributed-caching-stdcacheasync_dist-stdcacheserial--aiocache-parity)

---

## 1. Built-In Function & Property Memoization (`$std::cache::memo` — `functools` Parity)

### 1.1 Decorators & Semantics

| Vetra Decorator | Python `functools` Equivalent | Eviction & Bounds | Hashability Requirement |
| :--- | :--- | :--- | :--- |
| **`$@cache`** | `@functools.cache` *(Python 3.9+)* | Unbounded in-memory hash map (`maxsize = None`). Best when unique input domain is small and known. | All parameters MUST implement `Hashable` (strings, numbers, tuples OK; mutable lists/dicts rejected). |
| **`$@lru_cache(maxsize <- 128, typed <- false)`** | `@functools.lru_cache` *(Python 3.2+)* | Bounded Least Recently Used (`maxsize = None` disables limit). `typed = true` caches distinct argument types separately (`3` != `3.0`). | All parameters MUST implement `Hashable`. |
| **`$@cached_property`** | `@functools.cached_property` | Lazy single-shot evaluation stored directly on `$cslf` instance field slot; subsequent reads run in $\Theta(1)$. | Bound to `$cslf` instance property. |

### 1.2 Memoized Function Control Surface (`MemoizedFn[F]`)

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

## 2. Eviction & TTL Policy Containers + Key Builders (`$std::cache::policy`, `$std::cache::keys` — `cachetools` Parity)

### 2.1 Eviction Policy Containers (`$struct` + `$impl` + `$cls`)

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

### 2.2 Decorators & Custom Key Builders (`$std::cache::keys`)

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

## 3. SQLite & File-Backed Persistent Caching (`$std::cache::disk` — `diskcache` Parity)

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
        cache.incr("login_count", delta <- 1i64);
    }
    $var: uint64 removed_count = cache.evict(tag <- "profiles");
}
```

---

## 4. HTTP Response Session Caching (`$std::cache::http` — `requests-cache` Parity)

* **`CachedSession(cache_name, backend <- "sqlite", expire_after <- 3600.0f64)`** (`sqlite`, `redis`, `mongodb`, `filesystem`, `memory`), plus global monkey-patch helpers **`install_cache(...)`** and **`uninstall_cache()`**.
* **Temporary Bypass & Per-Call Override:**
  - `with session.cache_disabled():` sends live HTTP requests without reading or writing cache.
  - Per-call `session.get(url, expire_after <- 120.0f64)` overrides session TTL; `only_if_cached <- true` strictly returns cached data without network I/O (`Err(ERR_CACHE_MISS_NETWORK_DISABLED)` on miss).
* **Response Metadata & Selective Invalidation:**
  - Every returned `CachedResponse` exposes `resp.from_cache: bool`, `resp.is_expired: bool`, `resp.created_at: Timestamp`, and `resp.expires: Option[Timestamp]`.
  - `session.cache.delete(urls <- [...], expired <- true)` purges specific URLs or all expired entries.

---

## 5. Asyncio, Serializers & Distributed Caching (`$std::cache::async_dist`, `$std::cache::serial` — `aiocache` Parity)

* **Backends (`CacheBackend` enum):** `SimpleMemoryCache` (`Cache::MEMORY`), `RedisCache` (`Cache::REDIS`), `MemcachedCache` (`Cache::MEMCACHED`).
* **Pluggable Serializers (`$std::cache::serial`):** `JsonSerializer`, `PickleSerializer`, `MsgPackSerializer`, `DcvbfSerializer` (native zero-copy binary serializer).
* **Coroutine Surface (`ASYNC` returning `$handle[Result[..., CacheError]]`):**
  - **CRUD:** `get_async(k)`, `set_async(k, v, ttl <- 60)`, `add_async(k, v)` *(insert-if-absent)*, `delete_async(k)`.
  - **Batching (Single RTT):** `multi_get_async(keys: &[$str])`, `multi_set_async(pairs: &[($str, V)], ttl <- 60)`.
  - **TTL & Atomics:** `exists_async(k)`, `expire_async(k, ttl)`, `increment_async(k, delta <- 1)`.
  - **Async Decorators:** `$@async_cached(ttl <- 60, cache <- Cache::MEMORY, serializer <- JsonSerializer::new())` and `$@multi_cached(keys_from_attr <- "ids")` (batches partial hits across list-ID async calls).
