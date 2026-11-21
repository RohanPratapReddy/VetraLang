# tree/weight_balanced

`AATree`, `WeightBalancedTree` and `ScapegoatTree` (doc section 33). All use stride 5 tables (key, value, left, right, aux); header as `search_tree` (4 entries; the weight balanced tree adds st[4] alpha permille, the scapegoat tree has 9 entries, see the file headers).

| Container | Functions |
| :--- | :--- |
| AATree (aux = level) | `aatree_init`, `aatree_insert`, `aatree_erase(nd, st, k, kv)`, `verify_aa_invariant` |
| WeightBalancedTree BB[alpha] (aux = size) | `wbtree_with_ratio(st, alpha)` (float64 in [0.25, 0.2929], else `ERR_TREE_INVALID_PARAM`), `wbtree_init` (0.25), `wbtree_insert`, `wbtree_erase`, `wbtree_size`, `verify_weight_balanced_invariant` |
| ScapegoatTree (aux = size) | `sgtree_with_alpha(st, alpha)` (float64 in (0.5, 1), permille resolution), `sgtree_init` (0.70), `sgtree_insert(nd, st, scr, k, v)`, `sgtree_erase(nd, st, scr, k, kv)`, `verify_scapegoat_invariant` |

`scr` is the rebuild scratch (at least table nodes + 1 entries). Weight balanced rotations use integer arithmetic derived from alpha (delta = (1 - alpha) / alpha, gamma = delta - 1); sequences of inserts and erases were checked for alpha 0.25, 0.27, 0.2857, 0.29, 0.2929.

Doc method to function: `AATree.new/insert/remove` -> `aatree_init/insert/erase`; `WeightBalancedTree.with_ratio/insert` -> `wbtree_with_ratio/insert` (+ `wbtree_erase`); `ScapegoatTree.with_alpha/insert` -> `sgtree_with_alpha/insert` (+ `sgtree_erase`).
