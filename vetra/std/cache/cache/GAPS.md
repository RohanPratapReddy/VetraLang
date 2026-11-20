# cache gaps
| Section | Status |
| :--- | :--- |
| 2.2 error band, CacheInfo | done |
| 3 comparison tables | docs only |
| 4 lifecycle state machine | done as a step function (no $stmac syntax) |
| 2.1 execution classes, 5 exports | blocked: compiler concept only |
Rigorous tests later: every transition and the invalid event error.

## General and distributed caching (parts memo, policy, keys, kv, serial, http, stubs; sections 13 and up of std-cache-library.md)
| Section | Status |
| :--- | :--- |
| 1 memoization | subset: call with closure, no decorator syntax, uint64 to int64 only |
| 2 policy containers, keys | subset: 16 slots, six kinds, three key builders |
| 3 disk | subset: in memory model; sqlite files, transact, FanoutCache blocked (stubs) |
| 4 http | subset: expiry decisions; sessions and backends blocked |
| 5 async, serializers | subset: memory backend sync ops, json, msgpack, dcvbf; redis, memcached, pickle, async handles blocked |
Rigorous tests later: eviction order vs reference model, ttl boundaries, serializer round trip fuzz.

## Model state and prompt caching (parts schema, state, presets, prompt)
| Section | Status |
| :--- | :--- |
| 1.1 schema | done (names of numbered formats spell digits) |
| 1.2 ModelStateCache, builder | subset: counters, no tensors, 4 x 4 slots |
| 2 presets, 3.1 concrete caches | subset: eight presets plus paged cache; offloaded and quantized storage are flags only |
| 4 ten operations | done on the counter model; async offload and prefetch blocked (stubs) |
| 5 patterns, 6 pitfalls | subset: boundary check, prefix length, mutation guard, rope guard; disk save and load blocked |
Rigorous tests later: crop vs recompute equivalence, ring rollback depth, reorder permutations.

## Value container mapping
The unified value container is the storage format (docs/conventions/unified-value-container-format.md section 15); in memory values and the existing byte formats are unchanged. Part `cache_container`.

| Stored form | Domain and subtype | What remains |
| :--- | :--- | :--- |
| cache entry (key, value, ttl, expiry, hits, created) | struct record; key and value byte runs, metadata uint scalars | see note |
| cache entry with tensor value | struct record; tensor segment (domain 0 element, rank, dims) | see note |
| Kv snapshot (all used slots as one record) | struct record; uint key, int value, expiry float64 bit pattern as uint, uint tag | see note |
| ModelState snapshot | struct record; scalars plus 64 bit uint runs (counters, no tensors in this model) | see note |

Not done: Memo, Policy, Lazy snapshots; disk backend files (the DiskCache sqlite file stays external); real KV tensors (ModelState has none, so tensors appear only in the entry form); engine owned entry layout is this record.
