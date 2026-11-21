# tree/order_statistic

`OrderStatisticTree` (doc section 33): a size augmented weight balanced tree (ratio 0.25) over the weight_balanced table layout.

| Function | Meaning |
| :--- | :--- |
| `ostree_init(st)`, `ostree_insert`, `ostree_erase(nd, st, k, kv)`, `ostree_size`, `verify_order_statistic_invariant` | container operations (delegate to `wbtree_*`) |
| `ostree_select_kth(nd, st, k)` | slot of the k-th smallest key (zero based) or -1; O(log n) |
| `ostree_rank_of(nd, st, key)` | number of keys strictly below key |
| `ostree_count_range(nd, st, lo, hi)` | number of keys with lo <= k <= hi (0 when lo > hi) |

`ostree_select_kth`, `ostree_rank_of` and `ostree_count_range` also work on weight balanced and scapegoat tables (same size field).

Doc method to function: `select_kth` -> `ostree_select_kth`, `rank_of` -> `ostree_rank_of`, `count_range` -> `ostree_count_range` (closed bounds), `insert` -> `ostree_insert`, `new` -> `ostree_init`.
