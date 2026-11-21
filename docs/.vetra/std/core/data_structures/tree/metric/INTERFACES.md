# tree/metric

BallTree, VPTree and CoverTree (std-data-structures-library section 38). Source: vetra/std/core/data_structures/tree/metric/ (ball, vantage_point, cover). All tables are caller slices; results are status codes from the ERR_TREE band (tree/errors.vtra), no new codes.

## ball (BallTree)
Points are `pts[i * d + c]` (float64, row major), n points of dimension d. Node = bounding ball (center = mean, radius = farthest point, relative slack 1e-9 against rounding), split on the widest coordinate at the median.

| Function | Meaning |
| :--- | :--- |
| `ball_build(pts, n, d, leaf, idx, key, ni, nf, hdr) -> int64` | 0, ERR_TREE_INVALID_PARAM (n < 0, d < 1, leaf < 1, NaN coordinate), ERR_TREE_DIMENSION_MISMATCH, ERR_TREE_CAPACITY_EXCEEDED (node tables short; the tree is left empty). ni: 4 words per node, nf: d + 1 floats per node, hdr 4 words |
| `ball_query_knn(pts, idx, ni, nf, hdr, q, k, outi, outd, cnt) -> int64` | found count (<= k), nearest first; outd holds squared distances |
| `ball_query_radius(pts, idx, ni, nf, hdr, q, r, out, cnt) -> int64` | count within distance r (closed); ERR_TREE_BOUNDS_INVALID for r < 0 or NaN, ERR_TREE_CAPACITY_EXCEEDED when out is short |

## vantage_point (VPTree)
Any item type T with `dist: fn(T, T) -> float64` (function pointer or lambda). A negative or NaN distance gives ERR_TREE_METRIC_VIOLATION.

| Function | Meaning |
| :--- | :--- |
| `vp_build[T](items, n, idx, key, mu, dist) -> int64` | 0 or ERR_TREE_INVALID_PARAM, ERR_TREE_DIMENSION_MISMATCH, ERR_TREE_METRIC_VIOLATION |
| `vp_knn[T](items, idx, mu, n, query, k, outi, outd, cnt, dist) -> int64` | found count (<= k), nearest first, distances (not squared) |

## cover (CoverTree, simplified cover tree)
Node i holds `items[i]`; tables lvl, fc (first child), ns (next sibling), st (root, count). Covering rule: child c of p has `dist(p, c) <= 2^level(p)`; a new item that is too far from the root becomes the new root at the smallest sufficient level.

| Function | Meaning |
| :--- | :--- |
| `cover_init(st)` | empty tree |
| `cover_insert[T](items, lvl, fc, ns, st, x, dist) -> int64` | 0, ERR_TREE_CAPACITY_EXCEEDED, ERR_TREE_METRIC_VIOLATION |
| `cover_nearest[T](items, lvl, fc, ns, st, query, outi, outd, dist) -> int64` | index of the nearest item (also outi[0], distance in outd[0]) or ERR_TREE_EMPTY; exact (pruned by `dist - 2 * 2^level`) |
| `cover_pow_two(level)` | 2^level for any integer level |

## Doc method to real function
| Doc | Real |
| :--- | :--- |
| `BallTree.build`, `query_knn`, `query_radius` | `ball_build`, `ball_query_knn`, `ball_query_radius` |
| `VPTree.build`, `knn` | `vp_build`, `vp_knn` |
| `CoverTree.new`, `insert`, `nearest` | `cover_init`, `cover_insert`, `cover_nearest` |
Differences: no `Mat[f64]`, `$list` or tuple returns (status plus out slices); the distance function takes items by value; `leaf_size` has no default (pass 40).
