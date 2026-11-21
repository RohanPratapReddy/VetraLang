# tree/traversal (doc section 40: traversals)
Rose tree table (tree/rose) or binary link table (node n keeps children at tab[n * stride + loff], tab[n * stride + roff]; fits the AVL table with stride 5, offsets 2 and 3).
- preorder_traversal, postorder_traversal (parent links only, no stack), levelorder_bfs (order + level starts), euler_tour_flatten (tin, tout, flat), inorder_traversal (explicit stack), morris_inorder_o1_space (threads and restores the right links)
- Results are node indices, status 0 / ERR_TREE_CAPACITY_EXCEEDED / ERR_TREE_INDEX_OUT_OF_RANGE, counts in cnt[0].
