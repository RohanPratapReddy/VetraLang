# heap_bisect: status

| Doc section | Status | Note |
| :--- | :--- | :--- |
| 2.1 heapq functions | subset | int64 in `heap`; any element type with a `less` closure in `generic` (`heap_push_by`, `heap_pop_by`, `heapify_by`, `heap_sort_by`); `heap_merge` takes two slices, not k iterators; a closure cannot capture a closure parameter (compiler request) |
| 2.2 MinHeap | subset | record + functions; `into_sorted` drains into a slice |
| 2.3 bisect | done | int64, and any type with a `less` closure (`bisect_left_by`, `bisect_right_by`, `insort_right_by`); `key=` is folded into `less` |
| 3 errors | subset | local codes (band numbers pending); `ERR_HEAP_NOT_ORDERED` not built |

Rigorous tests later: 1000 item random drains, ties stability, k-way merge, bounds.

Compiler request noted: a closure body cannot call a captured closure parameter (`called value is not a function pointer`), so `heap_sort_by` uses a dedicated max sift.
