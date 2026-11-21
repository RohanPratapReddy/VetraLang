# tree/sequence_treap

`Treap.split_by_key` / `Treap.merge` on the existing key treap (`treap_*`, `balanced.vtra`, stride 5: key, value, priority, left, right) and `ImplicitTreap` (doc section 33).

Key treap (`keyed.vtra`):

| Function | Meaning |
| :--- | :--- |
| `treap_split_by_key(tp, ts, k, out)` | out[0] = root of keys < k, out[1] = keys >= k; tree header emptied |
| `treap_merge(tp, ts, a, b)` | roots a, b with all keys of a below those of b else `ERR_TREE_NOT_SORTED`; ts[0] = merged root |
| `treap_subtree_check(tp, root)` | node count after checking key order and max heap order |

Implicit treap (`implicit.vtra`): sequence by position, stride 6: value, priority, left, right, size, lazy reverse flag. Header `st` has 9 entries (root, live count, free head, next slot, priority counter, 4 scratch).

| Function | Meaning |
| :--- | :--- |
| `seqtreap_init`, `seqtreap_from_slice(nd, st, items, n)` | empty or built from items |
| `seqtreap_insert_at(nd, st, idx, v)`, `seqtreap_remove_at(nd, st, idx, out)`, `seqtreap_at(nd, st, idx, out)` | O(log n) expected |
| `seqtreap_reverse_range(nd, st, l, r)` | reverses positions [l, r) with a lazy flag |
| `seqtreap_split_at(nd, st, idx, out)`, `seqtreap_merge_with(nd, st, a, b)` | root level split and concatenation |
| `seqtreap_len`, `seqtreap_to_slice`, `seqtreap_verify` | size, ordered dump, structural check |

Doc method to function: `Treap.split_by_key` -> `treap_split_by_key`, `Treap.merge` -> `treap_merge`, `ImplicitTreap.from_slice/insert_at/reverse_range/split_at/merge_with` -> `seqtreap_from_slice/insert_at/reverse_range/split_at/merge_with`, `at` -> `seqtreap_at`.
