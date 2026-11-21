# tree/persistent_range

`persistent.vtra` - `PersistentSegmentTree` over int64 sums. Node pool (stride 3: sum, left, right; node 0 is the shared empty node), state `st` (next node, version count, n), version roots slice. `pseg_build(nd, st, roots, n, vals)` makes version 0; `pseg_update_version(nd, st, roots, base, idx, v)` -> `Result[int64,int64]` (`Ok(new version id)`, `Err(ERR_TREE_VERSION_NOT_FOUND | ERR_TREE_INDEX_OUT_OF_RANGE | ERR_TREE_CAPACITY_EXCEEDED)`, a failed update changes nothing); each update copies one path (about log2 n + 1 nodes). `pseg_query_version(nd, st, roots, version, l, r, out)` sums l..r in a version. `pseg_node_count`, `pseg_version_count`.

`kth.vtra` - online k-th smallest of a subarray: `kth_build(nd, st, roots, uq, arr, n)` sorts a copy (heap sort) into the distinct values `uq` and builds one count tree version per prefix; `kth_smallest(nd, st, roots, uq, l, r, k, out)` descends the difference of two versions (k is 1 based, minimum is k = 1), O(log n) per query.

Doc method to function: `from_slice` -> `pseg_build`; `update_version` -> `pseg_update_version`; `query_version` -> `pseg_query_version`; `kth_smallest_in_subarray` -> `kth_build` + `kth_smallest`.
