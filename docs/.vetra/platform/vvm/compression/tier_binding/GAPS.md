# tier_binding: gaps

Built (second gap closure round, test `cmp_tier_hooks`, 42 checks): `hooks/tiers` (host RAM, file by descriptor with pread and pwrite on an anonymous file in the test, device tier by capability probe with a registered fake backend, fault injection), `hooks/blocks` (block table over three tiers, store, load, apply of a policy decision, failed move keeps the old placement), `hooks/driver` (async_io queue: promote and transition jobs, failed jobs, queued cancel), `hooks/archive` (arena backed extraction of archive files equal to `cmp_sa_extract`, repeat reads decode nothing; works with context mixing streams). Rows cs:023, cs:030 and cs:317 stay `partial`.

* No real device or VRAM backend: this host has none; the device tier is exercised through a fake backend only. Pinned host memory and non blocking copies are a capability bit the caller's backend sets; no code issues them.
* No OS paging and no gigabyte benchmark: the tiers are caller regions (slices, a descriptor); raw length per catalog frame is still 2^26.
* The tier space is a bump log: a moved block leaves its old bytes behind until the caller rebuilds the tier (no compaction). One block table holds 64 blocks.
* A running job is not interrupted: a cancel that arrives while a job runs is honoured only when the driver looks at it before committing (the synchronous driver looks once, before the work); queued jobs cancel at once.
* The quantized zero copy codec of the PDF sorter is lossy and not planned; the cold codec of the binding is neural_ac only when a predictor is registered, else the stock zstd frame.
* The binding table is the design default; a tier specific table per deployment is a caller policy, not built. Class thresholds are not self tuning. Prefetch detects only strictly sequential access.
* The arena holds at most 16 slots of one block length; `neural_seek` is not combined (decoding goes through the router, which for context mixing sets uses the run continuation).
