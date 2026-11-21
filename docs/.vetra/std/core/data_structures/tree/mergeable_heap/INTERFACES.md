# tree/mergeable_heap

Meldable min heaps over int64 keys (doc section 36: `BinomialHeap`, `FibonacciHeap`, `PairingHeap`, `LeftistHeap`, `SkewHeap`). Every heap lives in a shared node pool (caller slice `nd`, pool state `ps`) and is named by a header `hh` of two entries (root slot or minimum slot, element count). Several headers can use one pool, which is what makes `meld` O(1) (fibonacci, pairing) or O(log n) (binomial, leftist, skew) and what the doc's `meld(other)` becomes: `*_meld(nd, hh, other)` moves every element of `other` into `hh` and empties `other`; both must use the same pool. Free slots are recycled through a free list.

Handles (fibonacci, pairing): `insert` returns `generation * 4294967296 + slot`. The generation counts reuses of the slot, so a handle of a popped element stays `ERR_TREE_STALE_HANDLE` forever, also after the slot is reused. Handles are always above the error band, so an insert result below 8200 is `ERR_TREE_CAPACITY_EXCEEDED`.

| Container | Functions |
| :--- | :--- |
| pairing (`pairing.vtra`, pool stride 6, `ps` 4 entries) | `pairing_init_pool`, `pairing_init_heap`, `pairing_insert` -> handle, `pairing_peek`, `pairing_extract_min` (two pass pairing, iterative), `pairing_decrease_key(nd, ps, hh, handle, key)` (0, `ERR_TREE_STALE_HANDLE`, `ERR_TREE_KEY_INCREASE`), `pairing_meld`, `pairing_verify` |
| fibonacci (`fibonacci.vtra`, pool stride 9, `ps` 104 entries: degree table of 96 at offset 8) | `fib_init_pool`, `fib_init_heap`, `fib_insert` -> handle, `fib_peek`, `fib_extract_min` (consolidation by degree), `fib_decrease_key` (cut and cascading cut), `fib_meld`, `fib_verify` |
| binomial (`binomial.vtra`, stride 4) | `binom_init_pool`, `binom_init_heap`, `binom_insert`, `binom_peek`, `binom_extract_min`, `binom_meld`, `binom_verify` |
| leftist (`leftist.vtra`, stride 4) | `leftist_init_pool`, `leftist_init_heap`, `leftist_insert`, `leftist_peek`, `leftist_pop_min`, `leftist_meld`, `leftist_verify` (rank, leftist property, order, count) |
| skew (`skew.vtra`, stride 3) | `skew_init_pool`, `skew_init_heap`, `skew_insert`, `skew_peek`, `skew_pop_min`, `skew_meld` (top down, no recursion), `skew_verify` |

Status codes: `insert` 0 or `ERR_TREE_CAPACITY_EXCEEDED`; `peek`, `extract_min`, `pop_min` 0 or `ERR_TREE_EMPTY` (the key comes back through the `out` slot); `*_verify` 0 or `ERR_TREE_NOT_SORTED`.

Doc method to function: `new` -> `*_init_pool` + `*_init_heap`; `insert` -> `*_insert`; `meld` -> `*_meld`; `extract_min` / `pop_min` -> `*_extract_min` / `leftist_pop_min` / `skew_pop_min`; `decrease_key` -> `fib_decrease_key` / `pairing_decrease_key`.
