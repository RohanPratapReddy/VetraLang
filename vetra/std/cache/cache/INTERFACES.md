# cache interfaces
Statuses are int64: 0 ok, else a CacheError code (errors.vtra). Prefixes: ce_ (lifecycle). maxsize 0 means unbounded.

## General and distributed caching (parts memo, policy, keys, kv, serial, http, stubs; sections 13 and up of std-cache-library.md)
Keys uint64 (strkey, hashkey build them), values int64, caller supplied clock float64; statuses 0 or CacheError codes of module cache. Prefixes: memo_, pol_ (kind PK_*), kv_ (disk and memory backend), ser_, cr_ and session_ (http), backend_.

## Model state and prompt caching (parts schema, state, presets, prompt)
Slots keep a length counter and a state version instead of tensors. Statuses 0 or CacheError codes (module cache); 14508 stands for a bad argument. Prefixes: ms_ (state), spec_ and preset_ (specs), pages_ (paged), prefix_ (prompt). Up to four layers of four slots.
