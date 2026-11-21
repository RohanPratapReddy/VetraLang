# tree/bounding

RStarTree and BvhTree (std-data-structures-library section 38). Source: vetra/std/core/data_structures/tree/bounding/ (r_star_core, r_star_split, r_star, r_star_query, bvh).

## R*-tree (2D rectangles, float64, int64 payload)
Two caller slices `ri` (int64) and `rf` (float64) sized by `rstar_ri_len(M, maxn)` and `rstar_rf_len(M, maxn)`; M (max entries) 4 .. 16, maxn node capacity. R* behaviour: ChooseSubtree (overlap enlargement above the leaves, area enlargement elsewhere), forced reinsertion once per level per insert (the far 30 percent, closest first), R* split (axis by margin sum, distribution by overlap then area, minimum fill 40 percent). Reinsertion is skipped (immediate split) when the free nodes do not cover the worst case of one insert; an insert that cannot be guaranteed gives ERR_TREE_CAPACITY_EXCEEDED before any change.

| Function | Meaning |
| :--- | :--- |
| `rstar_init(ri, rf, m, maxn) -> int64` | 0, ERR_TREE_INVALID_PARAM, ERR_TREE_CAPACITY_EXCEEDED (slices short) |
| `rstar_insert(ri, rf, x0, y0, x1, y1, payload) -> int64` | 0, ERR_TREE_BOUNDS_INVALID (NaN or reversed rectangle), ERR_TREE_CAPACITY_EXCEEDED |
| `rstar_query_overlapping(ri, rf, x0, y0, x1, y1, out, cnt) -> int64` | count of entries whose rectangle intersects the closed query (touching counts); payloads in out |
| `rstar_nearest_k(ri, rf, x, y, k, outp, outd, cnt) -> int64` | found count (<= k); payloads nearest first, squared point to rectangle distances |
| `rstar_verify(ri, rf) -> int64` | 0 or ERR_TREE_NOT_A_TREE: exact parent rectangles, level steps, fill bounds, entry and node counts |
| `rstar_size`, `rstar_height`, `rstar_node_count` | accessors |

## BVH (SAH, 2D rectangles)
`bvh_build_sah(boxes, n, idx, key, sa, ni, nf, hdr)`: every split position on both axes (sorted by center) evaluated with cost `1 + (A_l N_l + A_r N_r) / A`, A the half perimeter; leaves of up to 4 rectangles when cheaper; zero extent nodes split in the middle. Needs `4 (2n - 1)` entries in ni and nf (else ERR_TREE_CAPACITY_EXCEEDED).
`bvh_ray_intersect_first(boxes, idx, ni, nf, hdr, ox, oy, dx, dy, outi, outt) -> int64`: 1 hit (rectangle index in outi[0], entry parameter t >= 0 in outt[0]; smallest t, ties by smaller index), 0 miss (the doc's `Option[u32]` None), ERR_TREE_INVALID_PARAM for a zero or NaN direction. `bvh_box_hit` is the slab test.

## Doc method to real function
`RStarTree.new/insert/query_overlapping/nearest_k` = `rstar_init/rstar_insert/rstar_query_overlapping/rstar_nearest_k`; `BvhTree.build_sah/ray_intersect_first` = `bvh_build_sah/bvh_ray_intersect_first`. Differences: `BoundingBox2D` and `$list` are flat float and int slices; the Option result is the status 1 or 0 plus out slices; `max_entries` has no default (pass 16); the payload is int64.
