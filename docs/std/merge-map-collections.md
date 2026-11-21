# Collections and algorithms merge map

Old name to new name for the collection, iterator, heap, bisection, topological order and stack libraries merged into the two function named libraries of [`merge-map-algorithms.md`](merge-map-algorithms.md): `std/core/algorithms` (operations over slices) and `std/core/data_structures` (the containers the operations work on). Mechanics as in [`merge-map.md`](merge-map.md): parts in one module folder, one `vpi.vtra` facade (one `$export` surface), one `INTERFACES.md`, one `GAPS.md` (one section per former module, section numbers of the merged document), one document under `docs/std/core/`. In a merged document the first document keeps its section numbers; each added document becomes a new top level section (its title) followed by its former sections renumbered by a fixed offset (former section k is section offset + k).

Decision by function: `collections` and `stl_containers` are containers (same job as `data_structures`, same facade level, no clashing public name), so they became parts of `data_structures`; `stack` is a container and became two parts; the heap half of `heap_bisect` is a container and the bisection half is an algorithm, so the module and its document were split by function; `iterators_algorithms` is an algorithm library. `graphlib` is an algorithm over graph stores, but its test is a level one unit and the facade of `algorithms` is level eight (`unit level differs from the root`), so it stays a separate package `algorithms_topological`, like `advanced_math_float`.

## Library 1: algorithms (`std/core/algorithms`, `$sc::algorithms::base`)

| Old | New |
| :--- | :--- |
| `std/core/iterators_algorithms/{errors,policy,cursor,ops,numeric,generic}.vtra`, `ops.stamp` | `std/core/algorithms/{iterator_errors,execution_policy,iterator_cursor,iterator_ops,iterator_numeric,iterator_generic}.vtra`, `iterator_ops.stamp` (the instance list is the same `uint64`, `int64` list as the sort and search templates: one `stamp.list`) |
| `std/core/heap_bisect/bisect.vtra` | `std/core/algorithms/base/sorted_sequence/core.vtra` |
| bisection half of `std/core/heap_bisect/generic.vtra` | `std/core/algorithms/base/sorted_sequence/generic.vtra` |
| `bisect_left`, `bisect_right`, `bisect`, `bisect_insert_at`, `insort_left`, `insort_right`, `insort` | `sorted_sequence_left`, `sorted_sequence_right`, `sorted_sequence_point`, `sorted_sequence_insert_at`, `sorted_sequence_insert_left`, `sorted_sequence_insert_right`, `sorted_sequence_insert` (`bisect_left` is a stub name of the tree part of `data_structures`) |
| `bisect_left_by`, `bisect_right_by`, `insort_right_by` | `sorted_sequence_left_by`, `sorted_sequence_right_by`, `sorted_sequence_insert_right_by` |
| `BISECT_OK`, `BISECT_ERR_BAD_RANGE`, `BISECT_ERR_FULL` | `SORTED_SEQUENCE_OK`, `SORTED_SEQUENCE_ERR_BAD_RANGE`, `SORTED_SEQUENCE_ERR_FULL` (values unchanged) |
| `$import: $sc::iterators_algorithms;`, `$sc::heap_bisect;` (bisection names) | `$import: $sc::algorithms::base;` |
| `std/core/graphlib/sorter.vtra`, `graphlib/vpi.vtra` | `std/core/algorithms/topological/sorter.vtra`, `vpi.vtra` (level one package; `$import: $sc::algorithms::topological;`) |
| `GRAPHLIB_OK`, `GRAPHLIB_ERR_*` | `TOPOLOGICAL_OK`, `TOPOLOGICAL_ERR_*` (values unchanged) |
| `docs/std/core/std-iterators-and-algorithms-library.md` | section 37 and sections 38 to 45 of `docs/std/core/std-algorithms-library.md` (offset 37; the unnumbered `Additional source libraries` addendum keeps its title) |
| bisection sections of `docs/std/core/std-heap-bisect-library.md` (purpose, mapping 2.3, errors, decisions, examples, tests) | section 46 and sections 47 to 52 (offset 46; former 2.3 is 48.1) |
| `docs/std/core/std-graphlib-library.md` | section 53 and sections 54 to 59 (offset 53) |
| tests `iter_cursor`, `iter_ops` (suite `tests/stdlib/algo`) | `iterator_cursor`, `iterator_ops` in suite `tests/stdlib/algorithms` (helper function `add` became `plus`: a stub of the data structure tree part has the name `add`) |
| `generic_closures` (suite `tests/stdlib/algorithms`) | same name; imports only `$sc::algorithms::base` |
| `graphlib_basic` (suite `tests/stdlib/misc_modules`) | `topological_sorter_basic` (same suite, imports `$sc::algorithms::topological`) |

## Library 2: data structures (`std/core/data_structures`, `$sc::data_structures`)

| Old | New |
| :--- | :--- |
| `std/core/collections/{store,vec,deque,hashcore,hashmap,heap,ring,btreecore,btree,flat,list,bitset,strmap,ordered,containers,abstract_table,abstract_traits}.vtra` and their `.stamp` templates | same names in `std/core/data_structures/` (generated parts are expanded from one `stamp.list`: `u64`, `i64`, `u32`, `u8`) |
| `std/core/collections/{errors,adaptors,generic}.vtra` | `collection_errors`, `collection_adaptors` (with `collection_adaptors.stamp`), `collection_generic` (the names `errors` and `adaptors` already belong to the foundational and adapter parts) |
| `$import: $stdlib::collections::errors;` inside the parts | `$import: $stdlib::data_structures::collection::errors;` |
| `$import: $sc::collections;`, `$stdlib::collections` | `$import: $sc::data_structures;`, `$stdlib::data_structures` |
| `std/core/stl_containers/{static_array,span,multi,umulti,generic}.vtra` | `static_array`, `span_view`, `ordered_multi`, `unordered_multi`, `span_view_generic` |
| `stl_array_*`, `stl_sa_*`; `stl_span_*`; `stl_md_*`; `stl_omulti_*`; `stl_umulti_*`; `stl_umultistr_*`; `stl_str_hash`; `STL_DYNAMIC_EXTENT` | `static_array_*`; `span_*`; `mdspan_*`; `ordered_multi_*`; `unordered_multi_*`; `unordered_multi_str_*`; `container_str_hash`; `SPAN_DYNAMIC_EXTENT` (STL is an acronym) |
| `StlError`, `ERR_STL_*` (14080 .. 14086), `STL_E_*` | `ContainerUsageError`, `ERR_CONTAINER_USAGE_*` (numbers unchanged), `CONTAINER_E_*` |
| document-only names `$std::stl`, `state_stl_*`, `stl_iterator_invalidation_fsm` | `$std::data_structures`, `state_container_*`, `container_iterator_invalidation_fsm` |
| `std/core/stack/{header,ops}.vtra` | `stack_header.vtra`, `stack_ops.vtra` (`$import: $sc::stack;` became `$sc::data_structures`) |
| `stack_init`, `stack_push`, `stack_pop`, `stack_peek` of the int64 adaptor (`adaptors.vtra`) | `adaptor_stack_init`, `adaptor_stack_push`, `adaptor_stack_pop`, `adaptor_stack_peek` (the generic `stack_*[T]` keeps the plain names) |
| `std/core/heap_bisect/heap.vtra`, heap half of `generic.vtra` | `sequence_heap.vtra`, `sequence_heap_generic.vtra` |
| `heap_push`, `heap_pop`, `heap_push_pop`, `heap_replace`, `heapify`, the `_max` forms, `heap_merge`, `heap_select_any`, the `*_any` and `*_by` forms, `heap_before`, `heap_sift_*` | the same names with the prefix `sequence_` (`sequence_heap_push`, `sequence_heapify`, ...); `heap_push` and `heap_pop` are the d-ary heap functions of `d_ary_heap`. `n_largest`, `n_smallest`, `min_heap_*`, `MinHeap`, `HEAP_*` keep their names |
| `CountMin`, `cms_*` of `probabilistic.vtra` | `CountMinSketch` (the hash library declares a `CountMin`; the two are compiled together now) |
| stub `build` of `tree_stubs.vtra` | `tree_build_stub` (the memory library calls a function `build`; a stub without parameters cannot share a name with another function) |
| `docs/std/core/std-collections-library.md` | section 46 and sections 47 to 70 of `docs/std/core/std-data-structures-library.md` (offset 46) |
| `docs/std/core/std-stl-containers-library.md` | section 71 and sections 72 to 85 (offset 71; `$std::stl` became `$std::data_structures`) |
| heap sections of `docs/std/core/std-heap-bisect-library.md` | section 86 and sections 87 to 92 (offset 86; former 2.1 is 88.1, 2.2 is 88.2) |
| `docs/conventions/stack-container-and-operations.md` | stays the specification of the stack parts (no `std` document) |
| tests `abstract_containers`, `abstract_table`, `abstract_traits`, `rigor_abstract_containers`, `known_answers`, `error_codes`, `set_algebra`, `strmap_hist`, the generated `*_model_*` units, `gen_models.sh`, `gen_oracles.sh`, `oracle_abstract.awk`, `doc_census.sh`, `RENAMES.md`, `contract.table` (suite `tests/stdlib/collections`) | same names in suite `tests/stdlib/data/structures` (the generators emit `$lang: 9` as the committed units carry it; `doc_census.counts` keeps the same class counts, now taken over sections 46 to 70 and 71 to 85) |
| `contract_stl.table` | `contract_container_usage.table` (section ids of the merged document) |
| `mutation.table` of collections | appended to that of `data_structures` (paths relative to `vetra`, run by `selftest.sh`) |
| tests `stl_fixed`, `stl_generic` (suite `tests/stdlib/algo`) | `static_container_fixed`, `static_container_generic` in suite `tests/stdlib/data/structures` |
| tests `heap_bisect_basic`, `heap_bisect_generic`, `rigor_heap` (suite `tests/stdlib/data/utilities`) | `heap_sorted_sequence_basic`, `heap_sorted_sequence_generic`, `rigor_heap` (same suite; they import both libraries) |
| test `stack_basic` (suite `tests/stdlib/dtypes`) | same name; imports `$sc::data_structures` |

The gate of the merged suite (`tests/stdlib/data/structures/run.sh`) runs the contract layer for the collection and fixed capacity sections (46 to 85) of the merged document, the stamp drift check, both generators in check mode, the document census and every case; `run.sh --selftest` adds the mutation check.

## Registry, tables and tools

- Registry namespaces: `std/core/collections`, `std/core/stl_containers`, `std/core/stack`, `std/core/heap_bisect`, `std/core/iterators_algorithms` became `std/core/data_structures` and `std/core/algorithms` (`std/core/graphlib` became `std/core/algorithms/topological`); all numbers are unchanged (13260 .. 13269 and 13371 .. 13376 for the collection and stack words, 13280 .. 13287, 13300 .. 13311 for `IterError`, 14080 .. 14086 for the container usage band). The registry was rebuilt once (`build_registry.sh -w`), including the table of `docs/conventions/error-handling-and-diagnostics.md`.
- `doc_examples.manifest` ids of the five removed documents follow the offsets above; the hashes of the blocks whose names changed (container usage names, `$std::stl`) were refreshed, and the blocks of the heap, bisection and topological sections (which had no rows) were added. `doc_waves.table` lost the rows of `std-collections-library`, `std-iterators-and-algorithms-library` and `std-stl-containers-library` (the merged documents keep their rows); `compiler_requests.table` ids carry the merged stems and shifted section numbers.
- The scaffolding table of `docs/vetra/vetra-codebase-scaffolding.md` lost the rows of the five documents; the stack row names the two parts, and `algorithms_topological` has a row of its own (`algorithms_topological.vtra`). `layout.allow` lost the stack line.
- `vpi.vtra` surfaces were regenerated with `platform/vdk/tools/gen_vpi_exports.sh --apply std/core/algorithms std/core/data_structures std/core/algorithms/topological`.
- The shipped library table (`platform/vre/layout/shipped.vtra`) and the profile membership keep their shipping unit stems; only the links of `docs/platform/vre/4-standard-library-as-shipped.md` point to the merged documents.
- Bootstrap compiler rule met while merging: a function without parameters (every stub) cannot share its name with another function in the same compilation (`build`, `add`), and two records of one compilation cannot share a name (`CountMin`).
