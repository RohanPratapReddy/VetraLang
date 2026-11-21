# tree/skip_list

`SkipList` (doc section 41.2): Pugh skip list over a stride 19 table (key, value, level, 16 forward links), slot 0 the head; header of 24 entries. Level choice: deterministic splitmix stream from the caller seed, promotion probability 1/4.

Functions: `skiplist_new(nd, st, max_level, seed)` (1 .. 16), `skiplist_insert`, `skiplist_find` (slot or -1), `skiplist_erase(nd, st, k, kv)`, `skiplist_lower_bound`, `skiplist_upper_bound`, `skiplist_first`, `skiplist_next`, `skiplist_key_at`, `skiplist_value_at`, `skiplist_inorder`, `skiplist_rank_of` (linear walk), `verify_skip_list_invariant`.

Doc method to function: `SkipList.new(max_level, p, seed)` -> `skiplist_new` (p fixed at 1/4; max level limited to 16 by the fixed link array). Not built: `ConcurrentSkipList` (needs atomics and epoch reclamation, see GAPS.md).
