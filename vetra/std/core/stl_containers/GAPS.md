# stl_containers: status of std-stl-containers-library.md

Rigorous tests still to write: differential tests of the multi containers against awk models, hash collision stress for UMultiStr (a hasher forced to few buckets), arena exhaustion and erase leaks (erased string bytes are not reclaimed).

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2.1, 2.3, 3 to 6, 7.1 | done in collections | see collections/GAPS.md |
| 2.2 StaticArray | subset | fill, at, front, back, swap, map, eq, cmp, hash; `to_array_ref` blocked |
| 2.4 ChunkedDeque | not-built | `Deque` covers the interface |
| 3 OrderedMultiMap, OrderedMultiSet | subset | sorted array, uint64 keys; no NodeHandle, no red-black tree |
| 4 UnorderedMultiMap, UnorderedMultiSet | subset | uint64 and byte string keys; UnorderedNodeMap not built |
| 7.2 Span, 7.3 Mdspan | subset | checked views, rank 2, three layouts |
| 8, 9, 10, 12 | blocked | traits, `$stmac`, export lists, generics |

| std-stl-containers-library#7.2 generic | done (`generic`, level 8) | `stl_span_first`, `stl_span_last`, `stl_span_subspan`, `stl_array_fill`, `stl_array_fill_by`, `stl_array_swap_with`, `stl_md_at`, `stl_md_set` over any element type |
