# tree/interval

`IntervalTree` (doc section 41.2): closed int64 intervals [lo, hi], treap balanced search tree ordered by (lo, serial) with a max hi augmentation, stride 8 table; header of 8 entries. A handle is the node slot.

Functions: `ivtree_init`, `ivtree_insert(nd, st, lo, hi, v, out)` (out[0] = handle; `ERR_TREE_BOUNDS_INVALID` when lo > hi), `ivtree_remove(nd, st, handle, out)` (`ERR_TREE_STALE_HANDLE` for released handles), `ivtree_stab(nd, st, point, out, cnt)`, `ivtree_overlapping(nd, st, lo, hi, out, cnt)`, `ivtree_any_overlap(nd, st, lo, hi, out)` (CLRS descent, `ERR_TREE_KEY_NOT_FOUND` when none), `ivtree_lo/hi/value(nd, handle)`, `verify_interval_invariant`.

Doc method to function: `new` -> `ivtree_init`, `insert` -> `ivtree_insert`, `remove` -> `ivtree_remove`, `stab` -> `ivtree_stab`, `overlapping` -> `ivtree_overlapping`, `any_overlap` -> `ivtree_any_overlap`. `stab` and `overlapping` write at most out.len handles and report the full match count in cnt[0].
