# heap_bisect: interfaces

Facade `../heap_bisect.vtra`; import `$import: $sc::heap_bisect;`. Level 1, no allocation. Concrete subset: `int64` elements in a caller buffer `&[int64]` plus an explicit length (no growing list).

* Statuses: heap 0 ok, 1 `ERR_HEAP_EMPTY`, 2 full buffer; bisect 0 ok, 1 `ERR_BISECT_BAD_RANGE`, 2 full buffer. Results through `*out`, new length through `*out_len`.
* `heap`: `heap_push/pop/push_pop/replace`, `heapify`, `_max` variants, `heap_merge` (two sorted slices, stable), `n_largest/n_smallest(n, src, scratch, out)`, `MinHeap` record with `min_heap_*`.
* `bisect`: `bisect_left/right/bisect(a, x, lo, hi, *out)` (pass `a.len` for the default hi), `insort_left/right/insort(a, len, x, lo, hi, *out_len)`.

`generic` (level 8): `heap_push_by/pop_by/heapify_by/heap_sort_by/heap_sift_*_by`, `bisect_left_by/right_by`, `insort_right_by` over `[T]` with `fn(T, T) -> bool less`.
