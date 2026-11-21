# tree/fenwick_range

Fenwick additions on the table layout of `range_trees` (`fenwick_add`, `fenwick_prefix`, `fenwick_range`, entry 0 unused): `fenwick_set(t, n, i, v)` (point assignment), `fenwick_lower_bound(t, n, target)` (`lower_bound_prefix`: smallest index whose prefix sum reaches target, n when none; entries must be non-negative; binary lifting), and the two dimensional tree `fenwick2_add(t, rows, cols, r, c, d)`, `fenwick2_prefix`, `fenwick2_rect_sum(t, rows, cols, r1, c1, r2, c2, out)` (`rect_sum`, inclusive rectangle, `(rows+1)*(cols+1)` entries).

Doc method to function: `add`/`point_add` -> `fenwick_add`, `fenwick2_add`; `prefix_sum` -> `fenwick_prefix`; `point_set` -> `fenwick_set`; `lower_bound_prefix` -> `fenwick_lower_bound`; `rect_sum` -> `fenwick2_rect_sum`.
