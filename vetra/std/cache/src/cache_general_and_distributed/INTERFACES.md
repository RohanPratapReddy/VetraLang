# cache_general_and_distributed interfaces
Keys uint64 (strkey, hashkey build them), values int64, caller supplied clock float64; statuses 0 or CacheError codes of module cache. Prefixes: memo_, pol_ (kind PK_*), kv_ (disk and memory backend), ser_, cr_ and session_ (http), backend_.
