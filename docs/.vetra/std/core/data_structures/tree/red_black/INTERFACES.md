# tree/red_black

`RedBlackTree` (doc section 33). Node table stride 6: key, value, left, right, colour (1 red), parent. Header as `search_tree`.

| Function | Meaning |
| :--- | :--- |
| `rbtree_init(st)` | empty tree |
| `rbtree_insert(nd, st, k, v)` | CLRS insert with recolour and rotations; replaces the value of an existing key; `ERR_TREE_CAPACITY_EXCEEDED` when full |
| `rbtree_find(nd, st, k)` | slot or -1 |
| `rbtree_erase(nd, st, k, kv)` | CLRS delete; kv[0], kv[1] get the removed key and value; `ERR_TREE_KEY_NOT_FOUND` |
| `rbtree_black_height(nd, st, cnt)` | black nodes on every root to leaf path |
| `verify_red_black_invariant(nd, st, cnt)` | root black, no red node with a red child, equal black height, parent links, key order, live count |
| `rbtree_split_at(nd, st, pivot, scr, nda, sta, ndb, stb)` | keys < pivot to table a, keys >= pivot to table b; O(n) rebuild into valid balanced trees; scr needs 2n + 1 entries |
| `rbtree_join_disjoint(nda, sta, ndb, stb, scr, ndd, std)` | union of two key disjoint trees (all of a below all of b else `ERR_TREE_NOT_SORTED`) into d; O(n) |
| `rbtree_build_sorted(nd, st, keys, vals, n)` | balanced bulk build from strictly increasing keys |

Doc method to function: `insert` -> `rbtree_insert`, `remove` -> `rbtree_erase`, `split_at` -> `rbtree_split_at`, `join_disjoint` -> `rbtree_join_disjoint`, `new` -> `rbtree_init`.

Limit: the doc lists split and join as O(log n); the caller table design (no shared allocation between the result trees) makes them an O(n) rebuild here. They are exact and keep every invariant.
