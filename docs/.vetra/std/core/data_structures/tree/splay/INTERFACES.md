# tree/splay

`SplayTree` (doc section 33): top down splaying (Sleator and Tarjan), amortised O(log n), over a stride 5 table (key, value, left, right, unused); header as `search_tree`.

| Function | Meaning |
| :--- | :--- |
| `splaytree_init(st)` | empty |
| `splay_top(nd, t, k)` | splay the node nearest to k to the top of subtree t |
| `splaytree_find_and_splay(nd, st, k)` | slot (also the new root) or -1; a miss still splays the last node touched |
| `splaytree_insert(nd, st, k, v)` | new key becomes the root; existing key gets the new value |
| `splaytree_erase(nd, st, k, kv)` | join of the two subtrees of the splayed node |
| `splaytree_split(nd, st, k, out)` | out[0] = root of keys < k, out[1] = root of keys >= k; the tree header is emptied |
| `splaytree_join(nd, st, a, b)` | joins roots a and b (every key of a below every key of b else `ERR_TREE_NOT_SORTED`) |
| `splay_subtree_check(nd, root)` | key order and node count of a subtree |

Doc method to function: `find_and_splay`, `insert`, `split`, `join`, `new` -> the `splaytree_*` functions above.
