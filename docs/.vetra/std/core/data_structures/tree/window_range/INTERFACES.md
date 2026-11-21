# tree/window_range

FractionalCascadingRangeTree2D (std-data-structures-library section 38). Source: vetra/std/core/data_structures/tree/window_range/cascade.vtra.

Balanced tree over the points sorted by x; every node stores its points sorted by y by level, and each list position stores how many earlier entries go to the left child (the cascading bridge), so one binary search on the root list finds the y window in every canonical node: O(log n + k) per window, O(n log n) space.

| Function | Meaning |
| :--- | :--- |
| `frt_levels(n)` | 1 + ceil(log2 n); `lid` and `cl` need levels * n words |
| `frt_build(px, py, n, rk, rank, key, lid, cl, hdr) -> int64` | 0, ERR_TREE_INVALID_PARAM (n < 0, NaN), ERR_TREE_DIMENSION_MISMATCH, ERR_TREE_CAPACITY_EXCEEDED |
| `frt_report_window(px, py, rk, lid, cl, hdr, x1, x2, y1, y2, out, cnt) -> int64` | count in the closed window, point ids in out (grouped by node); ERR_TREE_BOUNDS_INVALID (reversed or NaN), ERR_TREE_CAPACITY_EXCEEDED |

Doc: `build(pts)` = `frt_build`, `report_window` = `frt_report_window`; the `(f64, f64)` list result is the id slice (coordinates in px, py).
