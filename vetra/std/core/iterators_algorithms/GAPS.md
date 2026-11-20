# iterators_algorithms: status of std-iterators-and-algorithms-library.md

Rigorous tests still to write: differential tests of every algorithm against awk oracles on random data, aliasing cases of copy and adjacent_difference, overflow edges, set operations on multisets with long runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2.1 iterator taxonomy | subset | category numbers and index cursors; tag structs and traits blocked (traits) |
| 2.3 to 2.5 sources, adaptors, consumers | subset | range source, size arithmetic, windows, chunks; eager closure adaptors in `generic` (map, filter, fold, any, all, count, find, for_each, zip_with, scan into caller slices); lazy adaptor chains need traits on generic instances |
| 3 execution policies | subset | policy records and chunking arithmetic; seq and unseq run inline, par and par_unseq answer ENOSYS (no worker pool) |
| 4.1 non-modifying | done | all names but `for_each_n`, `find_last_if`, `lexicographical_compare` returns -1, 0, 1 |
| 4.2 modifying | subset | copy, copy_if, fill, transform, generate, replace, remove, swap_ranges, reverse, rotate, shift, unique, is_permutation; `copy_n`, `move_range`, `sample`, `shuffle` (see algo) not here |
| 4.3 partition, sort, set, heap | subset | partition family, merge, set algebra, binary heap functions, min/max element, clamp; the sort and search functions are in algo |
| 5 numeric | subset | accumulate (checked), scans with a function pointer, adjacent_difference, inner_product, iota, gcd, lcm, midpoint; `reduce`/`transform_reduce` policies, `lerp` blocked |
| 6 state machine | blocked | `$stmac` |
| 8.2 IterError | done | numbers and names |
