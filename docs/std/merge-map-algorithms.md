# Algorithms and data structures merge map

Old name to new name for the algorithm, data structure and graph libraries merged into two function named libraries. Rules as in [`merge-map.md`](merge-map.md): one module folder with one `vpi.vtra` facade (one `$export` surface), one `INTERFACES.md`, one `GAPS.md` (one section per former module, section numbers of the merged document) and one document under `docs/std/`. In a merged document the first document keeps its section numbers; each added document becomes a new top level section (its title) followed by its former sections renumbered by a fixed offset.

Decision by function: algorithms (operations over slices and graph stores) are one library, `algorithms`; containers, graph stores and tree containers (the things the algorithms work on) are the other, `data_structures`. Both live in `std/core` (import root `sc`); the algorithms import the data structures (CSR graph stores), never the other way. The names `dsa` and `algo` are gone as module names (`dsa` is an acronym). The `.vgr` graph and tree storage format is format specific and stays its own module, `std/graphs/vgr` (it does not use the CSR stores; it keeps the inode record form id, value, pos, parent_id).

## Library 1: algorithms (`std/core/algorithms`, `$sc::algorithms`)

| Old | New |
| :--- | :--- |
| `std/core/algo/{errors,sort,search,linear_sort,dp,text,geo,rand,generic}.vtra`, `sort.stamp`, `search.stamp`, `stamp.list` | same names in `std/core/algorithms/` (the stamp generator, `stamp.list` and the generated parts moved together) |
| `std/core/algo/tree.vtra` | `std/core/algorithms/range_tree.vtra` |
| `std/core/algo/graph.vtra` | `std/core/algorithms/graph_basic.vtra` |
| `std/dsa/algorithms/{search,sort,graph,misc}.vtra` | `std/core/algorithms/closure_{search,sort,graph,misc}.vtra` |
| `std/graphs/algorithms/errors.vtra` | `graph_errors.vtra` |
| `std/graphs/algorithms/traversal.vtra`, `paths.vtra`, `centrality.vtra`, `connectivity.vtra`, `layout.vtra`, `flow.vtra`, `structure.vtra`, `generators.vtra`, `stubs.vtra` | `graph_traversal`, `graph_paths`, `graph_centrality`, `graph_connectivity`, `graph_layout`, `graph_flow`, `graph_structure`, `graph_generators`, `graph_stubs` |
| `std/graphs/algorithms/fpaths.vtra` | `graph_float_paths.vtra` |
| `std/graphs/algorithms/tree_algo.vtra` | `graph_spanning.vtra` |
| `$import: $sc::algo;`, `$import: $sd::algorithms;`, `$import: $sg::algorithms;` | `$import: $sc::algorithms;` |
| `$import: $sg::graph_tree;` inside the graph algorithm parts and the facade | `$import: $sc::data_structures;` |
| `bellman_ford`, `floyd_warshall`, `bfs_order` of `std/dsa/algorithms/graph.vtra` (dense n * n matrix) | `dense_bellman_ford`, `dense_floyd_warshall`, `dense_bfs_order` (the CSR forms of the graph part keep the plain names) |
| `dsu_find` of `std/graphs/algorithms/tree_algo.vtra` (Kruskal helper) | `spanning_find` |
| `dsa_algorithm_stub` | `closure_algorithm_stub` |
| `docs/std/core/std-algo-library.md` | sections 1 to 13 of `docs/std/core/std-algorithms-library.md` (offset 0) |
| `docs/std/dsa/std-dsa-algorithms-library.md` | section 14 and sections 15 to 22 of `std-algorithms-library.md` (offset 14; its headings moved up one level) |
| `docs/std/graphs/std-graphs-algorithms-library.md` | section 23 and sections 24 to 36 of `std-algorithms-library.md` (offset 23); the unnumbered catalog and `graphlib` addenda keep their titles |
| tests `sort_search`, `linear_dp`, `rigor_sort`, `text`, `structures`, `generic_closures` (suite `tests/stdlib/algo`) | same names in suite `tests/stdlib/algorithms` |
| tests `algorithms`, `fuzz_algorithms`, `fuzz_sorts_search` (suite `tests/stdlib/dsa`) | `closure_algorithms`, `fuzz_closure_algorithms`, `fuzz_closure_sorts_search` in `tests/stdlib/algorithms` (helper function `add` became `plus`: a stub of the data structure tree part has the name `add`) |
| tests `graphs_algorithms`, `graph_floats`, `graph_floats_differential`, `graph_floats_rigorous`, `graphs_centrality_rigorous`, `graphs_differential_rigorous`, `graphs_rigorous`, `graphs_stubs_alpha`, `graphs_stubs_beta`, `graphs_stubs_gamma` (suite `tests/stdlib/graphs`) | same names in `tests/stdlib/algorithms` (helper function `build` became `build_case`: a stub has the name `build`) |

## Library 2: data structures (`std/core/data_structures`, `$sc::data_structures`)

| Old | New |
| :--- | :--- |
| `std/dsa/dsa/errors.vtra` | `errors.vtra` |
| `std/dsa/dsa/{array,dlist,robinhood,heap,iterstate}.vtra` | `dynamic_array`, `linked_list`, `hash_map`, `binary_heap`, `iterator_state` |
| `std/dsa/containers/{adaptors,trees,prob,stubs}.vtra` | `adaptors`, `closure_range_trees`, `probabilistic`, `container_stubs` |
| `std/graphs/graph_tree/{errors,csr,dag,algebra,formats}.vtra` | `graph_store_errors`, `graph_csr`, `graph_dag`, `graph_algebra`, `graph_formats` |
| `std/graphs/trees_containers/errors.vtra`, `heap.vtra`, `ordered.vtra`, `balanced.vtra`, `spatial.vtra`, `generic.vtra`, `range.vtra`, `trie.vtra`, `tree_algo.vtra`, `stubs.vtra` | `tree_errors`, `d_ary_heap`, `ordered_map`, `balanced_tree`, `spatial_tree`, `tree_generic`, `range_trees`, `trie`, `tree_parent_array`, `tree_stubs` |
| `$import: $sd::dsa;`, `$sd::containers;`, `$sg::graph_tree;`, `$sg::trees_containers;` | `$import: $sc::data_structures;` |
| `DsaError`, `ERR_DSA_*` (14500 .. 14599), `dsa_error_name`, `DSA_MIN_CAP`, `DsaIter`, `DsaGen` | `DataStructureError`, `ERR_DATA_STRUCTURE_*` (numbers unchanged), `data_structure_error_name`, `DATA_STRUCTURE_MIN_CAP`, `StructureIter`, `StructureGen` |
| `seg_build`, `seg_update`, `seg_query` (closure forms, `std/dsa/containers/trees.vtra`) | `closure_seg_build`, `closure_seg_update`, `closure_seg_query` (the int64 forms of `range_trees` keep `seg_*`) |
| `dsu_init`, `dsu_find`, `dsu_union` (the `Dsu` record, `std/dsa/containers/trees.vtra`) | `disjoint_init`, `disjoint_find`, `disjoint_union` (the int64 forest of `range_trees` keeps `dsu_*`) |
| stub `lower_bound` of `std/graphs/trees_containers/stubs.vtra` | removed: `lower_bound` is the real generic search of `closure_search` (`lower_bound_prefix` stays a stub) |
| `docs/std/dsa/std-dsa-library.md` | sections 1 to 6 of `docs/std/core/std-data-structures-library.md` (offset 0; its headings moved up one level) |
| `docs/std/dsa/std-dsa-containers-library.md` | section 7 and sections 8 to 16 (offset 7; headings moved up one level) |
| `docs/std/graphs/std-graph-tree-library.md` | section 17 and sections 18 to 30 (offset 17) |
| `docs/std/graphs/std-trees-containers-library.md` | section 31 and sections 32 to 45 (offset 31); the unnumbered catalog addendum keeps its title |
| tests `core`, `containers`, `fuzz_containers`, `small_exhaustive` (suite `tests/stdlib/dsa`) | `foundational_containers`, `adapter_containers`, `fuzz_containers`, `small_exhaustive` in suite `tests/stdlib/data_structures` |
| tests `graph_tree`, `trees_advanced`, `trees_containers`, `trees_rigorous` (suite `tests/stdlib/graphs`) | same names in `tests/stdlib/data_structures` |

## Kept as it was

| Item | Note |
| :--- | :--- |
| `std/graphs/vgr`, `docs/std/graphs/std-graphs-vgr-format.md`, tests `vgr_*` in `tests/stdlib/graphs` | graph and tree storage format; imports `$sg::vgr` with `--root sg=<std/graphs> --root sc=<std/core>`; the suite `tests/stdlib/graphs` keeps its `build_unit.sh` and now holds only the vgr cases |
| `std/core/iterators_algorithms`, `heap_bisect`, `graphlib`, `stack`, `stl_containers`, `collections` | overlapping container or algorithm modules, not merged in this pass: each is the module of a Python or STL style document with its own namespace (`$std::iter`, `heapq`/`bisect`, `graphlib`, the stack convention), names that collide with the merged parts (`heap_push`, `heap_pop`, `bisect_left`, `bisect_right` also exist in the tree parts of `data_structures`) and registry namespaces that other batches own. Candidates for a later pass: `heap_bisect` (heap part into `data_structures`, bisect part into `algorithms`), `graphlib` (topological sorter into `algorithms`), `stack` and `stl_containers` into `data_structures` |
| `engines/dsa`, `docs/engines/dsa-engine.md`, `docs/conventions/dsa-containers-and-algorithms-conventions.md` | the engine and its convention document are not part of `std`; only their links to the merged documents were updated |

## Registry, tables and tools

- Registry namespaces: `std/core/algo`, `std/dsa/dsa`, `std/graphs/{algorithms,graph_tree,trees_containers}` became `std/core/algorithms` and `std/core/data_structures` (all codes keep their numbers: 13380 .. 13394, 8130 .. 8159, 14500 .. 14599, 8160 .. 8179, 8180 .. 8199; the `ERR_DSA_*` constants were renamed as above). The numbers are distinct, so the merged namespaces have no clash.
- `docs/std/core/std-algo-library` ids in `doc_examples.manifest` were regenerated for the two merged documents; `doc_waves.table` has one row per merged document (`std-algorithms-library` W5, `std-data-structures-library` W6); `compiler_requests.table` ids carry the new document stem and the offset section number.
- Bootstrap compiler rule met while merging: a function without parameters (every stub) cannot share its name with another function in the same compilation, so a unit that imports the libraries must not define a function named like a stub (`add`, `build` were such names in tests).
- `vpi.vtra` surfaces were regenerated with `platform/vdk/tools/gen_vpi_exports.sh --apply std/core/algorithms std/core/data_structures`.
- The shipped library table (`platform/vre/layout/shipped.vtra`) keeps its shipping unit stems (`std-graphs-algorithms`, `std-graph-tree`, `std-trees-containers`, `std-algo`); only its links point to the merged documents, as noted in `merge-map.md`.
