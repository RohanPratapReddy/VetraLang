# iterators_algorithms module: interfaces and conventions

Facade `../iterators_algorithms.vtra`; import `$import: $sc::iterators_algorithms;`. Level 1. Algorithms work on slices (the iterator pair is a slice, a position is an index, "end" is the length); `ops.stamp` is expanded for `uint64` and `int64` (`stamp.list`), names `iter_<algorithm>_<u64|i64>`. Predicates and transforms are function pointers over the element widened to `uint64`. Statuses: IterError (13300 .. 13310, `ITER_E_*`) and `ITER_E_RANGE` 13311 for a short destination; the parallel policies answer `ITER_E_NOSYS` (-38). The sort family, binary searches, quickselect, partial sort, next permutation, shuffle and sample are in `algo`.
Parts: `errors`, `policy` (execution policy records, grain and chunk arithmetic), `cursor` (categories, index cursors, range sources, window and chunk arithmetic), `ops`, `numeric` (gcd, lcm, midpoint).

`generic` (level 8): `iter_map_into[T, U]`, `iter_filter_into`, `iter_fold[T, A]`, `iter_any_by`, `iter_all_by`, `iter_count_by`, `iter_find_by`, `iter_for_each_by`, `iter_zip_with_into`, `iter_scan_into`.
