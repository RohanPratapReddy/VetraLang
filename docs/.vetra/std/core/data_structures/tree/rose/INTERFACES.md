# tree/rose (doc section 39: RoseTree)
Parent-index node table: 6 int64 per node (parent, first child, last child, next sibling, value, has branch length) plus a float64 branch length per node. Children keep insertion order; a subtree is attached by add_child of a detached root.
- rose_init, rose_leaf (-1 when full), rose_add_child (INDEX_OUT_OF_RANGE, NOT_A_TREE for a second parent or a cycle), rose_node_count, rose_depth (edges of the longest downward path), rose_next_preorder (O(1) space, parent links), rose_parent, rose_first_child, rose_next_sibling, rose_value, rose_branch_length
- doc -> real: leaf = rose_leaf; add_child = rose_add_child; node_count = rose_node_count; depth = rose_depth.
