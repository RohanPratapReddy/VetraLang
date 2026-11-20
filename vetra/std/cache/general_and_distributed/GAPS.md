# cache_general_and_distributed gaps
| Section | Status |
| :--- | :--- |
| 1 memoization | subset: call with closure, no decorator syntax, uint64 to int64 only |
| 2 policy containers, keys | subset: 16 slots, six kinds, three key builders |
| 3 disk | subset: in memory model; sqlite files, transact, FanoutCache blocked (stubs) |
| 4 http | subset: expiry decisions; sessions and backends blocked |
| 5 async, serializers | subset: memory backend sync ops, json, msgpack, dcvbf; redis, memcached, pickle, async handles blocked |
Rigorous tests later: eviction order vs reference model, ttl boundaries, serializer round trip fuzz.
