# heap_bisect: status

| Doc section | Status | Note |
| :--- | :--- | :--- |
| 2.1 heapq functions | subset | int64 only, no `key`; `heap_merge` takes two slices, not k iterators |
| 2.2 MinHeap | subset | record + functions; `into_sorted` drains into a slice |
| 2.3 bisect | subset | int64, no `key` |
| 3 errors | subset | local codes (band numbers pending); `ERR_HEAP_NOT_ORDERED` not built |

Rigorous tests later: 1000 item random drains, ties stability, k-way merge, bounds.
