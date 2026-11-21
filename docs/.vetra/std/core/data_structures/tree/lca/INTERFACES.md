# tree/lca (doc section 40: lowest common ancestors)
Trees are undirected compressed sparse row graphs (n + 1 offsets, one column per arc).
- csr_tree_bfs (rooting and tree validation, ERR_TREE_NOT_A_TREE); lca_log2
- binary_lifting_lca_build / binary_lifting_lca_query: TreeLcaTable of the doc = depth slice + up slice (up[k * n + v])
- euler_rmq_work_len, euler_rmq_lca_query: Euler tour + sparse table (reuses sparse_build / sparse_min of tree/range), O(1) per query
- tarjan_work_len, tarjan_offline_lca: one walk with a union find
