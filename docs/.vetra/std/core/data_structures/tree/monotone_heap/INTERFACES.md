# tree/monotone_heap

`RadixHeap` (doc section 36), `radix_heap.vtra`: monotone min priority queue with non-negative int64 keys and int64 payloads. Node pool `nd` (stride 3: key, value, next), state `st` (4 entries: last popped key, size, free list head, next slot), bucket heads `bh` (64 entries). Bucket 0 holds keys equal to the last popped key, bucket i keys whose xor with it has bit length i; `rheap_pop_min` redistributes the first non-empty bucket downwards. Equal keys leave last in first out.

| Function | Meaning |
| :--- | :--- |
| `rheap_init(st, bh)` | empty |
| `rheap_try_push(nd, st, bh, key, val)` | `try_push`: 0, `ERR_TREE_NOT_MONOTONE` (key below the last popped key), `ERR_TREE_INVALID_PARAM` (negative key, short bucket table), `ERR_TREE_CAPACITY_EXCEEDED` |
| `rheap_pop_min(nd, st, bh, key_out, val_out)` | `pop_min`: 0 or `ERR_TREE_EMPTY` |
| `rheap_peek_min(nd, st, bh, out)` | smallest key without moving elements |
| `rheap_verify(nd, st, bh)` | every node is in the bucket its key selects, count equals size |

The aborting `push` of the doc is not provided: the language has no trap or abort operation for a library to call, every operation reports through its status (recorded in `docs/std/language-feature-requests.md`). Names start with `rheap_` because `radix_*` belongs to the patricia tree.
