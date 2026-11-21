# tree/search_tree

Shared node table and navigation for the binary search tree containers (doc section 33, `BinarySearchTree`).

Node layout: stride `w` fields per node, field 0 key, 1 value, 2 left, 3 right, further fields container specific. Header `st` (4 entries): root slot (-1 empty), live count, free list head, next unused slot.

| Function | Meaning |
| :--- | :--- |
| `ttab_init(st)`, `ttab_alloc(nd, st, w)`, `ttab_release(nd, st, w, slot)`, `ttab_capacity(nd, w)` | slot allocator over the caller table (alloc returns -1 when full) |
| `bst_find`, `bst_lower_bound` (least key >= k), `bst_upper_bound` (least key > k), `bst_floor` (greatest <= k), `bst_lower` (greatest < k), `bst_min`, `bst_max` | read only lookups on any table with the key/left/right layout; slot or -1 |
| `bst_key_at`, `bst_value_at`, `bst_inorder`, `bst_height`, `bst_check_order` | accessors, ordered key dump, height, order and count check |
| `bstree_init`, `bstree_insert`, `bstree_remove` | the plain unbalanced BinarySearchTree (stride 5) |

Doc method to function: `BinarySearchTree.insert` -> `bstree_insert`; `remove` -> `bstree_remove` (kv has 4 entries); `get` -> `bst_find` + `bst_value_at`; `lower_bound` -> `bst_lower_bound`; `upper_bound` -> `bst_upper_bound`; `new` -> `bstree_init`.

Lookups return a slot (>= 0) or -1, never a status code; statuses are `TREE_OK` or `ERR_TREE_*`.
