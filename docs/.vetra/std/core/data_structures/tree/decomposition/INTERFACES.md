# tree/decomposition

Both decompositions take the tree as a parent array (`parent[root] = -1`, exactly one root; any other shape gives `ERR_TREE_NOT_A_TREE`), the form of `parent_array`, because the language has no `Graph[u32, f64]` value to pass.

`hld.vtra` - `HeavyLightDecomposition`: `hld_build(h, n, parent)` (table of 11 blocks of n + 2 entries; BFS sizes, heavy child, chain heads, preorder positions with the heavy child first, two Fenwick tables for range add / range sum), `hld_lca`, `hld_path_update(h, n, u, v, delta)`, `hld_path_query(h, n, u, v, out)` (sum of vertex values), `hld_subtree_update`, `hld_subtree_query`, `hld_vertex_add`, `hld_position`. O(log^2 n) per path operation, O(log n) per subtree operation.

`centroid.vtra` - `CentroidDecomposition`: `cd_build(w, n, parent, cpar)` (iterative, O(n log n), scratch of 9 blocks of n + 2 entries) fills the centroid parent of every vertex; `cd_parent` -> `Option[int64]` (`centroid_parent`), `cd_tree_root` (`centroid_tree_root`), `cd_level` (depth in the centroid tree, at most floor(log2 n)).
