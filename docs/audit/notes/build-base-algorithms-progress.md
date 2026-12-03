Builder: _base/algorithm, _base/container, _base/math. Not complete: see remaining counts.

# Written this pass

| module | content | compile check |
|---|---|---|
| algorithm/iterator (new) | lazy sources, adapters, consumers, grouping, combinatoric, merging, numeric, extras | instantiated with compl (generic methods of Peekable/Seekable/Grouping not) |
| algorithm/graph/routing_graph, tree_ops, graph_ops | Graph[V] with paths, traversals, structure, forests, matching; tree algorithms; graph operators | none |
| algorithm/sort/ordering_ops, stl_algo/numeric_helpers | keyed sorts, shell, radix by key, top_k, selection; iota, gcd, lcm, midpoint | none |
| container/string/text_methods | text methods | compiled against a copy of string.vtra with one $pl block removed |
| container/ds/linear (list_ops, list_query, cursor_list), adaptor/ring_deque, assoc_flat (index_map, sorted_map), heap/list_heap | list algorithms, cursor list, deque, indexed and sorted maps, priority list | instantiated with compl; peek_front/peek_back added afterwards unchecked |
| container/ds/collections (new) | HashMap, HashSet, BTreeMap, BTreeSet, Bound, Counter, defaultdict, ChainMap, BoundedDeque, Slab, ArrayVec, SmallVec, OrderedDict | none |
| container/ds/tree/bst_walks | in-order and constant-space walks | none |

Checks stopped after the memory incident: compl cannot map its arena under `ulimit -v 3000000`. Nothing was runtime tested beyond trivial drivers that only prove the programs build and exit.

# Remaining (ledger, heuristic by leaf name, rows include duplicate re-exports)

| module | rows | marked before | misfiled crypto | testing/benchmark | leaf name present | leaf name absent |
|---|---|---|---|---|---|---|
| algorithm | 4497 | 7 | 2520 | 360 | 724 | 886 |
| container (incl. core/data_structures) | 4423 | 150 | 2 | 0 | 2032 | 2239 |
| math | deferred | | | | | |

"present" only means a declaration of that name exists somewhere in algorithm or container; it is not verified parity.
Many absent names are language artefacts (mutable-borrow twins, allocator and raw-pointer forms, serde/parallel hooks) that were treated as covered by the base operation; the rest are genuinely unwritten.

Spec documents (docs/std/core), declared $fn names with no declaration under _base:
- std-algorithms-library.md: 39 of 532 (async variants, iterator trait members, replace_all/stream_search/reset_stream/clone_automaton, count_distinct_arrangements; most others are worked examples).
- std-data-structures-library.md: about 90 of 302 (trait members needing references or allocators, operator methods, concurrent queue members, graph file ingestion, worked examples).
- std-string-methods-library.md: not implemented as specified (sub-namespaces, shared types, C-family, difflib, unicode data, shlex, fnmatch). text_methods covers only part of the str surface under neutral names.
- std-data-structures-library.md graph/tree file formats (section 22), concurrent containers (51.4, 53), Monoid/LazyAction/SpatialIndex traits, UserDict/UserList/UserString, namedtuple, abstract interface traits (60): not written.

# Deferred or not owned

- math: stalled on owner instruction for anything derived from docs/adv-math-calc, including calculus/grad. Untracked and left uncommitted: _base/math/kernel/{real,cplx,poly,modular}.vtra (real and cplx passed compl once; poly and modular never checked). _base/math has no vpi.vtra; many empty directories there use hyphenated names.
- scipy.linalg and scalar integer method rows: not written.
- crypto rows filed under _base/algorithm belong to the crypto owner; criterion rows are benchmarking.

# Assumptions and deviations

- Names are function based; spec spellings are used where the docs declare them (defaultdict).
- Graph weights are float64 only. ArrayVec and SmallVec take capacity at run time; SmallVec has no inline buffer. BTreeMap is a height-balanced tree, not multiway pages. ChainMap owns its layers. Subgraph "views" are copies. simd_sort_f32/i32 are scalar.
- HashMap iteration follows insertion slots, not a seeded hash order.
- DashMap-style concurrency is not provided (needs the sync package).
- Existing ecosystem and polyglot files still carry language-derived prefixes; not renamed (separate queued pass).
- Much older code under algorithm and container does not compile with compl (for example heap/array_heaps.vtra); new files that import core/core.vtra depend on it compiling, which is unverified.
- Audit for fakes in algorithm and container: pattern search and unused-argument scan found none; this is not a line-by-line review. Graph[V]::with_capacity ignores its hints.
- _base/vpi.vtra: needs `$pub $module: math;` once math has a facade.
