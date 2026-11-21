# tree/spatial_util

Shared helpers of the spatial trees (std-data-structures-library section 38). Source: vetra/std/core/data_structures/tree/spatial_util/.

| Function | Meaning |
| :--- | :--- |
| `sp_sort_by_key(idx, key, lo, hi)` | heap sort of `idx[lo..hi)` by `key[idx[i]]`, ties by the smaller index value; no recursion, O(n log n), fully deterministic |
| `sp_less_key(key, a, b)` | the comparison of that sort |
| `sp_inf()` | pruning sentinel, about 1e308 (a function: the language has no float64 constants and float literals stop at e22) |
| `sp_list_offer(outi, outd, cnt, k, id, d)` | bounded sorted result list of a nearest neighbour query (ascending, k entries) |
| `sp_list_worst(outd, cnt, k)` | pruning bound: `sp_inf()` until k entries exist, then the k-th key |
