# cache interfaces
Statuses are int64: 0 ok, else a CacheError code (errors.vtra). Prefixes: ce_ (lifecycle). maxsize 0 means unbounded.

## General and distributed caching (parts memo, policy, keys, kv, serial, http, stubs; sections 13 and up of std-cache-library.md)
Keys uint64 (strkey, hashkey build them), values int64, caller supplied clock float64; statuses 0 or CacheError codes of module cache. Prefixes: memo_, pol_ (kind PK_*), kv_ (disk and memory backend), ser_, cr_ and session_ (http), backend_.

## Model state and prompt caching (parts schema, state, presets, prompt)
Slots keep a length counter and a state version instead of tensors. Statuses 0 or CacheError codes (module cache); 14508 stands for a bad argument. Prefixes: ms_ (state), spec_ and preset_ (specs), pages_ (paged), prefix_ (prompt). Up to four layers of four slots.

Value container mapping (part `cache_container`; status `int64`, 0 or an ERR_VALUE_CONTAINER_* code; import `$sc::value_container::base` needs `--root cr=<std/crypto>` at build):
* `cache_entry_to_container`, `cache_entry_from_container`: cache entry (key, value, ttl, expiry, hits, created) (struct record; key and value byte runs, metadata uint scalars)
* `cache_entry_tensor_to_container`, `cache_entry_tensor_from_container`: cache entry with tensor value (struct record; tensor segment (domain 0 element, rank, dims))
* `cache_kv_to_container`, `cache_kv_from_container`: Kv snapshot (all used slots as one record) (struct record; uint key, int value, expiry float64 bit pattern as uint, uint tag)
* `cache_model_state_to_container`, `cache_model_state_from_container`: ModelState snapshot (struct record; scalars plus 64 bit uint runs (counters, no tensors in this model))
