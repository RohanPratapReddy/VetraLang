# trees_containers: interface conventions

Facade `std/graphs/src/trees_containers.vtra`, parts in this folder. Import `$import: $sg::trees_containers;` with `--root sg=<vetra/std/graphs/src>`. Language level 1. Specification: `docs/std/graphs/std-trees-containers-library.md`.

* No generics, floats or closures at this rung: vertices and keys are `int64`, weights are `int64` (`GALGO_INF` for unreachable).
* Containers live in caller slices (`&[int64]`); counts travel as `&int64` parameters or plain `int64`; status returns are `int64` (0 success, else the registered code).
* Graph store: CSR, `off` (n+1 entries) and `cols` (one per arc), weights `w` parallel to `cols`; an undirected edge is two arcs.
* Doc spelling `Result[T, E]` maps to the status `int64` plus out parameters; `$cls` methods map to functions `prefix_verb(slices, ...)`.
* Names carry no digits; error codes are the doc codes (graph 8102..8114, 8130..8159, 8160..8179; tree 8180..8199).

Balanced (avl_*, treap_* over stride five node tables), spatial (kd_* over px, py, idx) and generic (Option, Result, gstack_*, gsorted_*, gfold, gcount_if) parts at level eight.
