# cache gaps
| Section | Status |
| :--- | :--- |
| 2.2 error band, CacheInfo | done |
| 3 comparison tables | docs only |
| 4 lifecycle state machine | done as a step function (no $stmac syntax) |
| 2.1 execution classes, 5 exports | blocked: compiler concept only |
Rigorous tests later: every transition and the invalid event error.

## General and distributed caching (parts memo, policy, keys, kv, serial, http, disk, wire, remote, pickle, state_file; sections 13 and up of std-cache-library.md)
| Section | Status |
| :--- | :--- |
| 1 memoization | subset: call with closure, no decorator syntax, uint64 to int64 only |
| 2 policy containers, keys | subset: 16 slots, six kinds, three key builders |
| 3 disk | done on files: `disk` (DiskCache, FanoutCache: one file per entry, CRC checked, ttl, tags, counters, add, cull by least recently used, check, lock file for writers). The store is a directory of entry files, not a SQLite database; `memoize` decorator, `transact()` as a block and the SQLite WAL file are not built |
| 4 http | subset: expiry decisions; backends memory, filesystem and redis open (`backend_open`); SQLite and MongoDB backends answer not implemented; sessions blocked |
| 5 async, serializers | subset: memory backend ops, json, msgpack, dcvbf, pickle (protocol 4 writer and safe reader, vectors from CPython); Redis client (RESP, MGET/MSET, auth, select, NX, EX; tested against a live server) and Memcached text client (codec tested on bytes, no live server run) over a blocking TCP client (IPv4 only, no TLS); aiocache key builder and the multi_cached split. Not built: `$handle` async variants, the decorators as syntax, Redis cluster/sentinel, TLS, IPv6 and name lookup |
Rigorous tests later: eviction order vs reference model, ttl boundaries, serializer round trip fuzz.

## Model state and prompt caching (parts schema, state, presets, prompt)
| Section | Status |
| :--- | :--- |
| 1.1 schema | done (names of numbered formats spell digits) |
| 1.2 ModelStateCache, builder | subset: counters, no tensors, 4 x 4 slots |
| 2 presets, 3.1 concrete caches | subset: eight presets plus paged cache; offloaded and quantized storage are flags only |
| 4 ten operations | done on the counter model; offload and prefetch move the tier of a layer's slots (`prompt_offload_layer`); the DMA of real tensors is not built |
| 5 patterns, 6 pitfalls | subset: boundary check, prefix length, mutation guard, rope guard; state saved to and loaded from a file (`prompt_state_save`, `prompt_state_load`, container record with magic, length and CRC-32) |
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
