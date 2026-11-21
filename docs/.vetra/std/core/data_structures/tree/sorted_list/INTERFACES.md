# tree/sorted_list

`SortedList` (doc section 41.2) as a sorted int64 slice with a one entry length header. Search O(log n), add and remove shift the tail.

Functions: `sorted_list_bisect_left`, `sorted_list_bisect_right`, `sorted_list_add`, `sorted_list_remove`, `sorted_list_at`, `sorted_list_irange(a, n, lo, hi, incl_lo, incl_hi, out)`, `sorted_list_islice(a, n, start, stop, out)`, `sorted_list_verify`.

Doc method to function: `add` -> `sorted_list_add`, `remove` -> `sorted_list_remove`, `bisect_left/right` -> `sorted_list_bisect_left/right`, `irange` -> `sorted_list_irange` (Bound Included/Excluded as flags), `islice` -> `sorted_list_islice`, `at` -> `sorted_list_at`. Bucketed load factor storage of the Python library is not modelled (documented complexity differs: O(n) moves per add).
