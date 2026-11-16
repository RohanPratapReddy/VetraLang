# stl_containers module: interfaces and conventions

Facade `../stl_containers.vtra`; import `$import: $sc::stl_containers;` with `--root sc` and `--root stdlib` set to `std/core/src`. Level 1. Vector, lists, ordered, unordered and flat sets and maps, adaptors and BitSet are in `collections` (see its GAPS.md); this module adds fixed capacity records over caller slices: StaticArray operations (`stl_sa_*`, uint64 and bytes), Span and rank 2 Mdspan views (`stl_span_*`, `stl_md_*`, three layouts, submdspan), `OMulti` (ordered multimap and multiset, uint64 keys, sorted arrays) and `UMulti` / `UMultiStr` (unordered multimap and multiset, chained hash, uint64 or byte string keys copied into a caller arena). Errors: StlError (14080 .. 14086, `STL_E_*`) and `COL_E_*` from `collections/errors`.

`generic` (level 8): `stl_span_first/last/subspan`, `stl_array_fill`, `stl_array_fill_by`, `stl_array_swap_with`, `stl_md_at`, `stl_md_set` over `[T]`.
