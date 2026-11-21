# tree/space_partition

QuadTree, Octree and BspTree (std-data-structures-library section 38). Source: vetra/std/core/data_structures/tree/space_partition/ (quad, octree, bsp).

## quad (QuadTree)
Closed world box, int64 payload per point, bucket leaves split until `max_depth`. Child index = (x >= mid x) + 2 (y >= mid y). A leaf that cannot split (depth limit, node table full) just grows. Insert is atomic: errors leave the tree unchanged.

| Function | Meaning |
| :--- | :--- |
| `quad_with_bounds(ni, nf, pi, pf, hdr, x0, y0, x1, y1, max_depth, bucket) -> int64` | 0, ERR_TREE_BOUNDS_INVALID (empty, reversed, non finite), ERR_TREE_INVALID_PARAM (max_depth > 60, bucket < 1), ERR_TREE_CAPACITY_EXCEEDED |
| `quad_insert(ni, nf, pi, pf, hdr, x, y, payload) -> int64` | 0 (point id = hdr[1] - 1), ERR_TREE_BOUNDS_INVALID (outside the world or NaN), ERR_TREE_CAPACITY_EXCEEDED (point table full) |
| `quad_query_rect(ni, nf, pi, pf, hdr, x0, y0, x1, y1, out, cnt) -> int64` | count inside the closed rectangle, point ids in out; ERR_TREE_CAPACITY_EXCEEDED when out is short; reversed rectangle gives ERR_TREE_BOUNDS_INVALID |
| `quad_payload(pi, id)`, `quad_point_count(hdr)`, `quad_node_count(hdr)` | accessors |

## octree (Octree)
Same rules with eight children (index = (x >= mid x) + 2 (y >= mid y) + 4 (z >= mid z)): `oct_with_bounds`, `oct_insert`, `oct_query_aabb`, `oct_payload`, `oct_point_count`, `oct_node_count`.

## bsp (BspTree)
The doc gives no semantics for `classify_point -> i8`. Implemented meaning: the planes (a, b, c, d) bound a convex solid, the region behind every plane (leaf solid BSP: each node splits by one plane, the front child is the outside leaf, the back child the next node, the last back child the solid leaf). `bsp_classify_point` returns 1 outside (in front of some plane by more than eps), 0 on the boundary (within eps of a plane and behind all others), -1 inside. Recorded in GAPS.md.

| Function | Meaning |
| :--- | :--- |
| `bsp_build_from_planes(planes, n, nodes, hdr) -> int64` | 0, ERR_TREE_INVALID_PARAM (n < 1, zero normal, NaN), ERR_TREE_DIMENSION_MISMATCH, ERR_TREE_CAPACITY_EXCEEDED |
| `bsp_classify_point(planes, nodes, hdr, x, y, z, eps) -> int64` | 1, 0, -1 as above; ERR_TREE_INVALID_PARAM for NaN or eps < 0 |

## Doc method to real function
`QuadTree.with_bounds/insert/query_rect` = `quad_with_bounds/quad_insert/quad_query_rect`; `Octree.with_bounds/insert/query_aabb` = `oct_*`; `BspTree.build_from_planes/classify_point` = `bsp_*`. Differences: `$list[T]` results are point ids in a slice (payload through `*_payload`); the payload type is int64 (no generic T table); `max_depth` has no default (pass 12).
