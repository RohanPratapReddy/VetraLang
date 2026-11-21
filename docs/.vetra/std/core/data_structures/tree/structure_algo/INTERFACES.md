# tree/structure_algo (doc section 40: structural algorithms)
- metrics: tree_diameter (two sweeps, non-negative float64 arc weights, ends + length), tree_centers (leaf peeling, 1 or 2 centers)
- prufer: prufer_encode (O(n)), prufer_decode (O(n)); inverse bijections
- kirchhoff: kirchhoff_spanning_tree_count: Laplacian cofactor by fraction free Bareiss with checked int64 multiplication and subtraction; overflow answers ERR_TREE_CAPACITY_EXCEEDED (the doc's u128 is not provided); disconnected graph gives 0
- isomorphism: tree_sort_values, ahu_work_len, ahu_tree_isomorphism (AHU classes through a shared hash table, shape only), canonical_hash_work_len, canonical_tree_hash (labeled, child order ignored, 62 bit)
- Doc inputs `Graph[u32, f64]` / `RoseTree[T]` are the csr and rose table forms; tree_showcase is not here: it needs LinkCutTree, WaveletTree and SuffixTree of other sections (stub kept).
