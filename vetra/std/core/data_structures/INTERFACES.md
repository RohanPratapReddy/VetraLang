# data_structures: interfaces and conventions

Facade `vpi.vtra`, parts in this folder. Import `$import: $sc::data_structures;` (compile with `--root sc=<vetra>/std/core`). Specification: `docs/std/core/std-data-structures-library.md`. Part names are listed in `vpi.vtra`; the four groups below keep the conventions of the four modules that were merged. Names that would have collided were renamed: the closure forms of the segment tree and the disjoint set are `closure_seg_*` and `disjoint_*`, the CSR forms keep `seg_*` and `dsu_*` (range_trees).

## Foundational containers (formerly std-dsa-library)

Statuses are int64 (0 ok, else DataStructureError code of errors.vtra). Containers live over caller buffers or fixed pools (no allocator); Option[T] is a status plus out parameter.
Prefixes: dyn_ (array), dl_ (dlist), rh_ (robinhood), bh_ (heap), it_ (iterstate). Comparators are closures `fn(T, T) -> bool less`.

## Adapter, range and probabilistic containers (formerly std-dsa-containers-library)

Fixed capacity containers over int64 values (ring 32, stack 32, fenwick 64, dsu 64); statuses 0 ok, 14500 empty, 14502 full. Prefixes: stack_, ring_, queue_, mono_, fen_, seg_ (generic with a combine closure), dsu_, bloom_, cms_, hll_.

## Graph stores (formerly std-graph-tree-library)

* No generics, floats or closures at this rung: vertices and keys are `int64`, weights are `int64` (`GALGO_INF` for unreachable).
* Containers live in caller slices (`&[int64]`); counts travel as `&int64` parameters or plain `int64`; status returns are `int64` (0 success, else the registered code).
* Graph store: CSR, `off` (n+1 entries) and `cols` (one per arc), weights `w` parallel to `cols`; an undirected edge is two arcs.
* Doc spelling `Result[T, E]` maps to the status `int64` plus out parameters; `$cls` methods map to functions `prefix_verb(slices, ...)`.
* Names carry no digits; error codes are the doc codes (graph 8102..8114, 8130..8159, 8160..8179; tree 8180..8199).

## Tree containers (formerly std-trees-containers-library)


Balanced (avl_*, treap_* over stride five node tables), spatial (kd_* over px, py, idx) and generic (Option, Result, gstack_*, gsorted_*, gfold, gcount_if) parts at level eight.
