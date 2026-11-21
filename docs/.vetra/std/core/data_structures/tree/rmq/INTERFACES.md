# tree/rmq

`argmin.vtra` - `SparseTableRmq` returning positions (leftmost minimum): `rmq_build(tab, n, vals)`, `rmq_query_index(tab, n, vals, l, r, out)`, `rmq_query_min(tab, n, vals, l, r, out)` (`query_min`), `rmq_levels`. O(n log n) build, O(1) query. The values-only table stays `sparse_build` / `sparse_min` in `range_trees`.

`cartesian.vtra` - `CartesianTree`: `cart_build(vals, n, lc, rc, par, st)` (linear stack algorithm; min heap on values, in-order equals the array order, equal values keep the leftmost as ancestor; `st[0]` receives the root), `cart_root_index(st, n)` -> `Option[int64]` (`root_index`), `cart_verify` (heap order, in-order sequence, parent links).
